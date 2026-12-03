local mod = get_mod("Replays")

local C = mod.rec.const
local B = mod.rec.buffer
local FS = mod.rec.fs
local S = mod.rec.serialize

local OP = C.OP
local byte = string.byte
local ARG = C.ARG
local MUSIC_STATE = C.MUSIC_KIND.STATE
local R = {}

local WINDOW_BYTES = 4194304
local FRAME_PREAMBLE = 9

local function read_trailer(r)
	if r.index_offset == 0 then
		return false
	end

	local size = FS.size(r.path)

	if r.index_offset >= size then
		return false
	end

	local blob = FS.read_range(r.path, r.index_offset, size - r.index_offset)

	if not blob or #blob < 6 then
		return false
	end

	local t = B.reader(blob)
	local n_strings = B.r_u16(t)

	for _ = 1, n_strings do
		if B.r_remaining(t) < 4 then
			return false
		end

		local id = B.r_u16(t)
		local kind = B.r_u8(t)

		if B.r_remaining(t) < 1 + B.r_peek_u8(t) then
			return false
		end

		r.strings[id] = B.r_str8(t)
		r.string_kind[id] = kind
	end

	if B.r_remaining(t) < 4 then
		return false
	end

	local n_keys = B.r_u32(t)

	if B.r_remaining(t) < n_keys * 8 then
		return false
	end

	for i = 1, n_keys do
		local tick = B.r_u32(t)
		local offset = B.r_u32(t)

		r.keyframes[i] = { tick = tick, offset = offset }
	end

	if B.r_remaining(t) >= 2 and B.r_remaining(t) >= 2 + B.r_peek_u16(t) then
		r.closing_meta = S.decode(B.r_str16(t)) or {}
	end

	if r.level_object_ids and B.r_remaining(t) >= 4 then
		local n_objects = B.r_u32(t)

		if B.r_remaining(t) >= n_objects * 12 then
			for _ = 1, n_objects do
				local level_index = B.r_u32(t)

				r.level_object_ids[level_index] = { B.r_u16(t), B.r_u16(t), B.r_u16(t), B.r_u16(t) }
			end
		end
	end

	return true
end

local SCAN_BLOCK = 4194304
local MAX_PAYLOAD = 8388608

local function scan_stream(r)
	local pos = r.stream_offset
	local limit = r.index_offset > 0 and r.index_offset or FS.size(r.path)
	local last_tick = 0
	local block, block_start, block_len = nil, 0, 0

	local function byte_at(abs)
		if not block or abs < block_start or abs >= block_start + block_len then
			local want = math.min(SCAN_BLOCK, limit - abs)

			if want <= 0 then
				return nil
			end

			block = FS.read_range(r.path, abs, want)

			if not block or #block == 0 then
				block = nil

				return nil
			end

			block_start = abs
			block_len = #block
		end

		return string.byte(block, abs - block_start + 1)
	end

	local function u32_at(abs)
		local b0 = byte_at(abs)
		local b1 = byte_at(abs + 1)
		local b2 = byte_at(abs + 2)
		local b3 = byte_at(abs + 3)

		if not b3 then
			return nil
		end

		return b0 + b1 * 256 + b2 * 65536 + b3 * 16777216
	end

	while pos + FRAME_PREAMBLE <= limit do
		local mark = byte_at(pos)

		if not mark then
			break
		end

		local valid = mark == C.FRAME_NORMAL or mark == C.FRAME_KEY
		local tick, payload

		if valid then
			tick = u32_at(pos + 1)
			payload = u32_at(pos + 5)
			valid = tick ~= nil and payload ~= nil and payload <= MAX_PAYLOAD and pos + FRAME_PREAMBLE + payload <= limit
		end

		if valid then
			if mark == C.FRAME_KEY then
				r.keyframes[#r.keyframes + 1] = { tick = tick, offset = pos }
			end

			last_tick = tick
			pos = pos + FRAME_PREAMBLE + payload
		else
			local resync = nil
			local probe = pos + 1

			while probe + FRAME_PREAMBLE <= limit do
				local m = byte_at(probe)

				if not m then
					break
				end

				if m == C.FRAME_NORMAL or m == C.FRAME_KEY then
					local t = u32_at(probe + 1)
					local p = u32_at(probe + 5)

					if t and p and p <= MAX_PAYLOAD and probe + FRAME_PREAMBLE + p <= limit and t >= last_tick then
						resync = probe

						break
					end
				end

				probe = probe + 1
			end

			if not resync then
				break
			end

			pos = resync
		end
	end

	r.scanned_end = pos
	r.tick_count = math.max(r.tick_count, last_tick)

	return pos > r.stream_offset
end

function R.open(path)
	if not B or not FS.available then
		return nil, "no_io"
	end

	local head = FS.read_range(path, 0, C.HEADER_SIZE)

	if not head or #head < C.HEADER_SIZE then
		return nil, "too_small"
	end

	local h = B.reader(head)
	local magic = {}

	for i = 1, 8 do
		magic[i] = string.char(B.r_u8(h))
	end

	local magic_string = table.concat(magic)

	if magic_string ~= C.MAGIC and magic_string ~= C.LEGACY_MAGIC then
		return nil, "bad_magic"
	end

	local version = B.r_u16(h)

	if version < C.MIN_READABLE_VERSION or version > C.FORMAT_VERSION then
		return nil, "version_" .. tostring(version)
	end

	local flags = B.r_u16(h)
	local meta_len = B.r_u32(h)
	local index_offset = B.r_u32(h)
	local index_count = B.r_u32(h)
	local tick_count = B.r_u32(h)

	local meta_blob = meta_len > 0 and FS.read_range(path, C.HEADER_SIZE, meta_len) or ""
	local meta = S.decode(meta_blob or "")

	if not meta then
		return nil, "bad_meta"
	end

	local capture_version = tonumber(meta.capture_version) or 0
	local anim_names = capture_version >= 29

	if capture_version == 28 then
		local major, minor = string.match(tostring(meta.mod_version or ""), "^(%d+)%.(%d+)")

		major, minor = tonumber(major), tonumber(minor)
		anim_names = major ~= nil and minor ~= nil and (major > 1 or (major == 1 and minor >= 77))
	end

	local r = {
		path = path,
		capture_version = capture_version,
		anim_event_names = anim_names,
		flags = flags,
		finalized = bit.band(flags, 1) ~= 0,
		meta = meta,
		closing_meta = {},
		meta_len = meta_len,
		version = version,
		index_offset = index_offset,
		index_count = index_count,
		tick_count = tick_count,
		stream_offset = C.HEADER_SIZE + meta_len,
		strings = {},
		string_kind = {},
		keyframes = {},
		level_object_ids = {},
		file = nil,
		win = nil,
		win_start = 0,
		win_len = 0,
		pos = 0,
		file_size = FS.size(path),
	}

	local have_trailer = r.finalized and read_trailer(r)

	if not have_trailer then
		r.recovered = true
		scan_stream(r)
	end

	r.pos = r.stream_offset
	r.stream_end = r.index_offset > 0 and r.index_offset or (r.scanned_end or r.file_size)

	return r
end

function R.summary(path)
	if not B or not FS.available then
		return nil, "no_io"
	end

	local head = FS.read_range(path, 0, C.HEADER_SIZE)

	if not head or #head < C.HEADER_SIZE then
		return nil, "too_small"
	end

	local h = B.reader(head)
	local magic = {}

	for i = 1, 8 do
		magic[i] = string.char(B.r_u8(h))
	end

	local magic_string = table.concat(magic)

	if magic_string ~= C.MAGIC and magic_string ~= C.LEGACY_MAGIC then
		return nil, "bad_magic"
	end

	local version = B.r_u16(h)
	local flags = B.r_u16(h)
	local meta_len = B.r_u32(h)
	local index_offset = B.r_u32(h)

	B.r_u32(h)

	local tick_count = B.r_u32(h)
	local meta = S.decode(meta_len > 0 and FS.read_range(path, C.HEADER_SIZE, meta_len) or "")

	if type(meta) ~= "table" then
		return nil, "bad_meta"
	end

	local r = {
		path = path,
		index_offset = index_offset,
		strings = {},
		string_kind = {},
		keyframes = {},
		closing_meta = {},
	}
	local finalized = bit.band(flags, 1) ~= 0

	if finalized then
		read_trailer(r)
	end

	return {
		version = version,
		finalized = finalized,
		meta = meta,
		closing = r.closing_meta or {},
		tick_count = tick_count,
	}
end

function R.needs_inline_strings(r)
	return r.recovered == true
end

local function noop() end

local NULL_SINK_MT = {
	__index = function()
		return noop
	end,
}

function R.collect_strings(r)
	local resume = r.pos
	local sink = setmetatable({}, NULL_SINK_MT)
	local frames = 0

	R.seek_offset(r, r.stream_offset)

	while true do
		local tick, _, w, frame_end = R.next_frame(r)

		if not tick then
			break
		end

		R.dispatch(r, w, frame_end, sink)
		frames = frames + 1
	end

	R.seek_offset(r, resume)

	return frames
end

function R.level_objects(r)
	local strings = r.strings
	local objects = nil

	for level_index, ids in pairs(r.level_object_ids) do
		local identity = strings[ids[1]]

		if identity then
			objects = objects or {}
			objects[level_index] = { identity = identity, machine = strings[ids[2]], events = ids[3], variables = ids[4] }
		end
	end

	return objects
end

function R.ending_tick(r)
	local closing = r.closing_meta
	local reason = closing and closing.stop_reason
	local last = closing and closing.duration_ticks

	if type(reason) ~= "string" or type(last) ~= "number" or not (string.find(reason, "^outro_") or string.find(reason, "^mission_end_")) then
		return nil
	end

	local rate = r.meta and r.meta.sample_rate or C.DEFAULT_TICK_RATE

	return last - math.floor(C.OUTRO_LEAD_S * rate)
end

local function ensure_window(r, pos, need)
	if r.win and pos >= r.win_start and pos + need <= r.win_start + r.win_len then
		return true
	end

	local want = need > WINDOW_BYTES and need or WINDOW_BYTES
	local avail = r.stream_end - pos

	if avail < need then
		return false
	end

	if want > avail then
		want = avail
	end

	local data = FS.read_range(r.path, pos, want)

	if not data or #data < need then
		return false
	end

	r.win = B.reader(data)
	r.win_start = pos
	r.win_len = #data

	return true
end

function R.seek_offset(r, offset)
	r.pos = offset
	r.win = nil
	r.win_len = 0
end

function R.cursor(r, offset)
	return {
		path = r.path,
		capture_version = r.capture_version,
		anim_event_names = r.anim_event_names,
		strings = r.strings,
		string_kind = r.string_kind,
		level_object_ids = r.level_object_ids,
		level_remap = r.level_remap,
		ending_tick = r.ending_tick,
		stream_end = r.stream_end,
		win = nil,
		win_start = 0,
		win_len = 0,
		pos = offset,
	}
end

function R.tell(r)
	return r.pos
end

function R.at_end(r)
	return r.pos + FRAME_PREAMBLE > r.stream_end
end

function R.next_frame(r)
	if r.pos + FRAME_PREAMBLE > r.stream_end then
		return nil
	end

	if not ensure_window(r, r.pos, FRAME_PREAMBLE) then
		return nil
	end

	local w = r.win

	B.r_seek(w, r.pos - r.win_start)

	local mark = B.r_u8(w)
	local tick = B.r_u32(w)
	local payload = B.r_u32(w)

	if mark ~= C.FRAME_NORMAL and mark ~= C.FRAME_KEY then
		return nil
	end

	if not ensure_window(r, r.pos, FRAME_PREAMBLE + payload) then
		return nil
	end

	w = r.win

	local body_at = r.pos - r.win_start + FRAME_PREAMBLE

	B.r_seek(w, body_at)

	r.frame_tick = tick
	r.frame_is_key = mark == C.FRAME_KEY
	r.frame_end = body_at + payload
	r.pos = r.pos + FRAME_PREAMBLE + payload

	return tick, mark == C.FRAME_KEY, w, body_at + payload
end

function R.dispatch(r, w, frame_end, sink)
	local strings = r.strings
	local remap = r.level_remap
	local ending = r.ending_tick

	while w.n < frame_end do
		local op = B.r_u8(w)

		if op == OP.END then
			break
		elseif op == OP.MOVE then
			local s, n = w.s, w.n
			local count = B.r_u16(w)

			n = n + 2

			if n + count * 10 > frame_end then
				count = math.floor((frame_end - n) / 10)
			end

			for _ = 1, count do
				local e1, e2, x1, x2, y1, y2, z1, z2, a1, a2 = byte(s, n + 1, n + 10)
				local dx, dy, dz, yaw = x1 + x2 * 256, y1 + y2 * 256, z1 + z2 * 256, a1 + a2 * 256

				n = n + 10

				if dx >= 32768 then
					dx = dx - 65536
				end

				if dy >= 32768 then
					dy = dy - 65536
				end

				if dz >= 32768 then
					dz = dz - 65536
				end

				if yaw >= 32768 then
					yaw = yaw - 65536
				end

				sink:on_move(e1 + e2 * 256, dx, dy, dz, yaw)
			end

			w.n = n
		elseif op == OP.ANIM_EVENT or op == OP.ANIM_EVENT_1P then
			local eid = B.r_u16(w)
			local index = B.r_u16(w)
			local name = nil

			if r.anim_event_names then
				name = strings[B.r_u16(w)]
			end

			sink:on_anim_event(eid, index, op == OP.ANIM_EVENT_1P, name)
		elseif op == OP.ANIM_VARS then
			local eid = B.r_u16(w)
			local n = B.r_u8(w)

			for _ = 1, n do
				sink:on_anim_var(eid, B.r_u8(w), B.r_f32(w))
			end
		elseif op == OP.SPAWN then
			local eid = B.r_u16(w)
			local etype = B.r_u8(w)
			local name_id = B.r_u16(w)
			local x = B.r_i32(w)
			local y = B.r_i32(w)
			local z = B.r_i32(w)
			local yaw = B.r_i16(w)
			local pitch = B.r_i16(w)
			local roll = B.r_i16(w)

			sink:on_spawn(eid, etype, strings[name_id], x, y, z, yaw, pitch, roll)
		elseif op == OP.DESPAWN then
			sink:on_despawn(B.r_u16(w), B.r_u8(w))
		elseif op == OP.MOVE_ABS then
			local eid = B.r_u16(w)
			local x = B.r_i32(w)
			local y = B.r_i32(w)
			local z = B.r_i32(w)
			local yaw = B.r_i16(w)
			local pitch = B.r_i16(w)
			local roll = B.r_i16(w)

			sink:on_move_abs(eid, x, y, z, yaw, pitch, roll)
		elseif op == OP.POV then
			sink:on_pov(B.r_u16(w), B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w))
		elseif op == OP.DEFSTR then
			local kind = B.r_u8(w)
			local id = B.r_u16(w)
			local str = B.r_str8(w)

			strings[id] = str
			r.string_kind[id] = kind
		elseif op == OP.ANIM_STATE then
			local eid = B.r_u16(w)
			local ns = B.r_u8(w)
			local state = {}

			for i = 1, ns do
				state[i] = B.r_f32(w)
			end

			local nd = B.r_u8(w)
			local seeds = {}

			for i = 1, nd do
				seeds[i] = B.r_u32(w)
			end

			local machine = nil

			if r.capture_version >= 28 then
				machine = strings[B.r_u16(w)]
			end

			sink:on_anim_state(eid, state, seeds, machine)
		elseif op == OP.SOUND then
			local name_id = B.r_u16(w)
			local flags = B.r_u8(w)
			local playing_id = B.r_u32(w)
			local eid, x, y, z

			if bit.band(flags, C.SOUND_FLAG.UNIT) ~= 0 then
				eid = B.r_u16(w)
			end

			if bit.band(flags, C.SOUND_FLAG.POSITIONAL) ~= 0 then
				x = B.r_f32(w)
				y = B.r_f32(w)
				z = B.r_f32(w)
			end

			local source_key

			if bit.band(flags, C.SOUND_FLAG.SOURCE) ~= 0 then
				source_key = B.r_u16(w)
			end

			sink:on_sound(strings[name_id], flags, eid, x, y, z, playing_id, source_key)
		elseif op == OP.SOUND_STOP then
			sink:on_sound_stop(B.r_u32(w))
		elseif op == OP.PARTICLE then
			local pid = B.r_u32(w)
			local name_id = B.r_u16(w)

			sink:on_particle(pid, strings[name_id], B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_i16(w), B.r_i16(w), B.r_i16(w), B.r_f32(w))
		elseif op == OP.PARTICLE_LINK then
			local pid = B.r_u32(w)
			local name_id = B.r_u16(w)

			sink:on_particle_link(pid, strings[name_id], B.r_u16(w), B.r_u16(w))
		elseif op == OP.PARTICLE_STOP then
			sink:on_particle_stop(B.r_u32(w), B.r_u8(w))
		elseif op == OP.PARTICLE_MOVE then
			sink:on_particle_move(B.r_u32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_i16(w), B.r_i16(w), B.r_i16(w))
		elseif op == OP.PARTICLE_VAR then
			sink:on_particle_var(B.r_u32(w), B.r_u8(w), B.r_f32(w), B.r_f32(w), B.r_f32(w))
		elseif op == OP.WIELD then
			local eid = B.r_u16(w)
			local slot_id = B.r_u16(w)
			local item_id = B.r_u16(w)

			sink:on_wield(eid, strings[slot_id], strings[item_id])
		elseif op == OP.HEALTH then
			sink:on_health(B.r_u16(w), B.r_u16(w))
		elseif op == OP.PLAYER_STATE then
			local eid = B.r_u16(w)

			sink:on_player_state(eid, strings[B.r_u16(w)])
		elseif op == OP.PLAYER_HUD then
			sink:on_player_hud(B.r_u16(w), B.r_u16(w), B.r_u16(w), B.r_u8(w), B.r_u16(w), B.r_u16(w), B.r_u16(w), B.r_u8(w), B.r_u8(w))
		elseif op == OP.PLAYER_CORRUPT then
			sink:on_player_corruption(B.r_u16(w), B.r_u16(w))
		elseif op == OP.MONSTER then
			sink:on_monster(B.r_u16(w), B.r_u16(w), B.r_u16(w))
		elseif op == OP.PLAYER_INFO then
			local index = B.r_u16(w)
			local slot = B.r_u8(w)
			local flags = B.r_u8(w)
			local name = strings[B.r_u16(w)]
			local archetype = strings[B.r_u16(w)]
			local breed = strings[B.r_u16(w)]
			local uid = strings[B.r_u16(w)]
			local n = B.r_u8(w)
			local chunks = nil

			if n > 0 then
				chunks = {}

				for i = 1, n do
					chunks[i] = strings[B.r_u16(w)] or false
				end
			end

			sink:on_player_info(index, slot, flags, name, archetype, breed, uid, chunks)
		elseif op == OP.AIM then
			local count = B.r_u16(w)

			for _ = 1, count do
				local eid = B.r_u16(w)
				local dx = B.r_i16(w)
				local dy = B.r_i16(w)
				local dz = B.r_i16(w)

				sink:on_aim(eid, dx, dy, dz)
			end
		elseif op == OP.MINION_AIM then
			local count = B.r_u16(w)

			for _ = 1, count do
				local eid = B.r_u16(w)
				local x = B.r_i16(w)
				local y = B.r_i16(w)
				local z = B.r_i16(w)

				sink:on_minion_aim(eid, x, y, z)
			end
		elseif op == OP.OBJECTIVE then
			local count = B.r_u8(w)

			if count == 0 then
				sink:on_objective(nil, nil, nil, nil, nil, nil, nil, 0, 0)
			end

			for i = 1, count do
				local name = strings[B.r_u16(w)]
				local group = B.r_u8(w)
				local progression = B.r_u16(w)
				local second = B.r_u16(w)
				local increment = B.r_u16(w)
				local max_increment = B.r_u16(w)
				local stage = B.r_u8(w)
				local extra = nil

				if r.capture_version >= 34 then
					local flags = B.r_u8(w)
					local ui_state = B.r_u16(w)
					local header = B.r_u16(w)
					local description = B.r_u16(w)
					local n = B.r_u8(w)
					local marks = {}

					for j = 1, n do
						marks[j * 2 - 1] = B.r_u8(w)
						marks[j * 2] = B.r_u32(w)
					end

					extra = {
						flags = flags,
						ui_state = ui_state ~= 0 and strings[ui_state] or nil,
						header = header ~= 0 and strings[header] or nil,
						description = description ~= 0 and strings[description] or nil,
						marks = marks,
					}
				end

				sink:on_objective(name, group, progression, second, increment, max_increment, stage, i, count, extra)
			end
		elseif op == OP.ANIM_MACHINE then
			local eid = B.r_u16(w)
			local name = strings[B.r_u16(w)]

			sink:on_anim_machine(eid, name, B.r_u8(w) ~= 0)
		elseif op == OP.DOOR then
			local level_index = B.r_u32(w)

			if remap then
				level_index = remap(level_index)
			end

			sink:on_door(level_index, B.r_u8(w), B.r_u8(w) ~= 0)
		elseif op == OP.VO or op == OP.VO_PLACED then
			local eid = B.r_u16(w)
			local event_name = strings[B.r_u16(w)]
			local source_name = strings[B.r_u16(w)]
			local file_name = strings[B.r_u16(w)]
			local playing_id = B.r_u32(w)
			local source_key = B.r_u16(w)
			local x, y, z = nil, nil, nil

			if op == OP.VO_PLACED then
				x = B.r_f32(w)
				y = B.r_f32(w)
				z = B.r_f32(w)
			end

			sink:on_vo(eid, event_name, source_name, file_name, playing_id, source_key, x, y, z)
		elseif op == OP.INTERACT then
			local kind = B.r_u8(w)
			local unit_id = B.r_u32(w)
			local is_level_unit = B.r_u8(w) ~= 0
			local value = B.r_u8(w)

			if remap and is_level_unit then
				unit_id = remap(unit_id)
			end

			sink:on_interact(kind, unit_id, is_level_unit, value, B.r_u16(w))
		elseif op == OP.LEVEL_FLOW then
			sink:on_level_flow(B.r_u32(w), strings[B.r_u16(w)])
		elseif op == OP.ANIM_RESTATE then
			sink:on_anim_restate(B.r_u16(w), B.r_u16(w))
		elseif op == OP.PLAYER_PERIL then
			sink:on_player_peril(B.r_u16(w), B.r_u16(w))
		elseif op == OP.RESPAWN then
			sink:on_respawn(B.r_u16(w), B.r_u16(w))
		elseif op == OP.ROSTER then
			sink:on_roster(B.r_u8(w), B.r_u16(w), B.r_u16(w))
		elseif op == OP.MINION_DEATH then
			local eid = B.r_u16(w)
			local hit_zone_id = B.r_u16(w)
			local profile_id = B.r_u16(w)
			local flags = B.r_u8(w)

			local dx, dy, dz = B.r_i16(w), B.r_i16(w), B.r_i16(w)
			local speed = 0

			if r.capture_version >= 8 then
				speed = B.r_u16(w)
			end

			sink:on_minion_death(eid, strings[hit_zone_id], strings[profile_id], flags, dx, dy, dz, speed)
		elseif op == OP.GIB then
			local eid = B.r_u16(w)
			local hit_zone_id = B.r_u16(w)
			local type_id = B.r_u16(w)
			local profile_id = B.r_u16(w)

			sink:on_gib(eid, strings[hit_zone_id], strings[type_id], strings[profile_id], B.r_i16(w), B.r_i16(w), B.r_i16(w))
		elseif op == OP.PLAYER_AMMO then
			sink:on_player_ammo(B.r_u16(w), B.r_u16(w), B.r_u16(w), B.r_u8(w) == 1)
		elseif op == OP.LEVEL_ANIM then
			local level_index = B.r_u32(w)
			local event_index = B.r_u16(w)
			local name = r.capture_version >= 52 and strings[B.r_u16(w)] or nil

			if remap then
				level_index = remap(level_index)
			end

			sink:on_level_anim(level_index, event_index, name)
		elseif op == OP.SIMPLE_ANIM then
			local level_index, eid, from, to, speed, flags = B.r_u32(w), B.r_u16(w), B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_u8(w)
			local identity = r.capture_version >= 51 and strings[B.r_u16(w)] or nil

			if remap then
				level_index = remap(level_index)
			end

			sink:on_simple_anim(level_index, eid, from, to, speed, flags, identity)
		elseif op == OP.PLAYER_ACCOUNT then
			sink:on_player_account(B.r_u16(w), strings[B.r_u16(w)])
		elseif op == OP.PLAYER_CRIT then
			sink:on_player_crit(B.r_u16(w), B.r_u16(w), B.r_u8(w) == 1)
		elseif op == OP.HAZARD then
			local level_index = B.r_u32(w)
			local kind = B.r_u8(w)

			if remap then
				level_index = remap(level_index)
			end

			sink:on_hazard(level_index, kind, strings[B.r_u16(w)])
		elseif op == OP.PARTICLE_PIECE then
			local pid = B.r_u32(w)
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)

			sink:on_particle_piece(pid, eid, slot, flags, index, B.r_u16(w))
		elseif op == OP.PIECE_VISIBILITY then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local group = strings[B.r_u16(w)]

			sink:on_piece_visibility(eid, slot, flags, index, group, B.r_u8(w) == 1)
		elseif op == OP.PIECE_MATERIAL then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local material = strings[B.r_u16(w)]
			local variable = strings[B.r_u16(w)]

			sink:on_piece_material(eid, slot, flags, index, material, variable, B.r_f32(w))
		elseif op == OP.PIECE_MATERIALS then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local variable = strings[B.r_u16(w)]
			local value = B.r_f32(w)

			sink:on_piece_materials(eid, slot, flags, index, variable, value, B.r_u8(w) == 1)
		elseif op == OP.PIECE_VECTOR2 then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local material = strings[B.r_u16(w)]
			local variable = strings[B.r_u16(w)]
			local x = B.r_f32(w)

			sink:on_piece_vector2(eid, slot, flags, index, material, variable, x, B.r_f32(w))
		elseif op == OP.DECAL then
			local name = strings[B.r_u16(w)]
			local px, py, pz = B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local qx, qy, qz, qw = B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local nx, ny, nz = B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local ex, ey, ez = B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local eid = B.r_u16(w)

			sink:on_decal(name, px, py, pz, qx, qy, qz, qw, nx, ny, nz, ex, ey, ez, eid, B.r_u8(w))
		elseif op == OP.LEVEL_MSG then
			local index = B.r_u8(w)
			local n = B.r_u8(w)
			local args = {}

			for i = 1, n do
				local tag = B.r_u8(w)

				if tag == ARG.FALSE then
					args[i] = false
				elseif tag == ARG.TRUE then
					args[i] = true
				elseif tag == ARG.INT then
					args[i] = B.r_i32(w)
				elseif tag == ARG.FLOAT then
					args[i] = B.r_f32(w)
				elseif tag == ARG.VECTOR3 then
					args[i] = { B.r_f32(w), B.r_f32(w), B.r_f32(w) }
				elseif tag == ARG.STRING then
					args[i] = strings[B.r_u16(w)]
				elseif tag == ARG.ARRAY then
					local list = {}

					for j = 1, B.r_u8(w) do
						list[j] = B.r_i32(w)
					end

					args[i] = { array = list }
				end
			end

			local spec = C.LEVEL_MSG[index]

			if remap and spec and not spec.no_unit then
				local at = spec.unit_arg or 1

				if type(args[at]) == "number" then
					args[at] = remap(args[at])
				end
			end

			if not (ending and r.frame_tick >= ending and spec and spec.switch) then
				sink:on_level_msg(index, args, n)
			end
		elseif op == OP.MUSIC then
			local kind = B.r_u8(w)
			local name = strings[B.r_u16(w)]

			if kind == MUSIC_STATE then
				sink:on_music(kind, name, strings[B.r_u16(w)])
			else
				sink:on_music(kind, name, B.r_f32(w))
			end
		elseif op == OP.MOOD then
			local eid = B.r_u16(w)
			local mood = strings[B.r_u16(w)]
			local status = B.r_u8(w)

			sink:on_mood(eid, mood, status, B.r_f32(w))
		elseif op == OP.MINION_SEED then
			local eid = B.r_u16(w)
			local seed = B.r_i32(w)
			local template = strings[B.r_u16(w)]

			sink:on_minion_seed(eid, seed, template, strings[B.r_u16(w)])
		elseif op == OP.ENTITY_FLOW then
			local eid = B.r_u16(w)

			sink:on_entity_flow(eid, strings[B.r_u16(w)])
		elseif op == OP.SCAN_GLOW then
			local level_index = B.r_u32(w)

			if remap then
				level_index = remap(level_index)
			end

			sink:on_scan_glow(level_index, B.r_u8(w))
		elseif op == OP.CLOUD then
			local eid = B.r_u16(w)

			sink:on_cloud(eid, B.r_u32(w))
		elseif op == OP.ENTITY_LIGHT then
			local eid = B.r_u16(w)
			local index = B.r_u8(w)
			local kind = B.r_u8(w)
			local a, b = B.r_f32(w), B.r_f32(w)

			sink:on_entity_light(eid, index, kind, a, b, B.r_f32(w))
		elseif op == OP.PIECE_LIGHT then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local light = B.r_u8(w)
			local kind = B.r_u8(w)
			local a, b = B.r_f32(w), B.r_f32(w)

			sink:on_piece_light(eid, slot, flags, index, light, kind, a, b, B.r_f32(w))
		elseif op == OP.PARTICLE_LINK_POSE then
			local pid = B.r_u32(w)
			local tx, ty, tz = B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local qx, qy, qz, qw = B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local sx, sy, sz = B.r_f32(w), B.r_f32(w), B.r_f32(w)

			sink:on_particle_link_pose(pid, tx, ty, tz, qx, qy, qz, qw, sx, sy, sz)
		elseif op == OP.PIECE_FLOW then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)

			sink:on_piece_flow(eid, slot, flags, index, strings[B.r_u16(w)])
		elseif op == OP.LEVEL_ANIM_STATE then
			local level_index = B.r_u16(w)
			local n = B.r_u8(w)
			local state = {}

			for i = 1, n do
				state[i] = B.r_f32(w)
			end

			if remap then
				level_index = remap(level_index)
			end

			sink:on_level_anim_state(level_index, state)
		elseif op == OP.PARTICLE_MATERIAL then
			local pid = B.r_u32(w)
			local kind = B.r_u8(w)
			local cloud = strings[B.r_u16(w)]
			local variable = strings[B.r_u16(w)]
			local count = C.PARTICLE_MATERIAL_FLOATS[kind] or 0
			local a = count >= 1 and B.r_f32(w) or 0
			local b = count >= 2 and B.r_f32(w) or 0
			local c = count >= 3 and B.r_f32(w) or 0
			local d = count >= 4 and B.r_f32(w) or 0

			sink:on_particle_material(pid, kind, cloud, variable, a, b, c, d)
		elseif op == OP.PLAYER_SLOT_MAX then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local max_clip = B.r_u16(w)

			sink:on_player_slot_max(eid, slot, max_clip, B.r_u16(w))
		elseif op == OP.IMPACT then
			local name = strings[B.r_u16(w)]
			local attacker, target = B.r_u16(w), B.r_u16(w)
			local px, py, pz = B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local dx, dy, dz = B.r_f32(w), B.r_f32(w), B.r_f32(w)
			local nx, ny, nz = B.r_f32(w), B.r_f32(w), B.r_f32(w)

			sink:on_impact(name, attacker, target, px, py, pz, dx, dy, dz, nx, ny, nz, B.r_u8(w))
		elseif op == OP.ANIM_SPEED then
			local eid = B.r_u16(w)
			local first_person = B.r_u8(w) == 1
			local name = strings[B.r_u16(w)]

			sink:on_anim_speed(eid, first_person, name, B.r_f32(w))
		elseif op == OP.MINIGAME then
			local eid = B.r_u16(w)
			local level_index = B.r_u32(w)
			local active = B.r_u8(w) == 1

			if remap then
				level_index = remap(level_index)
			end

			sink:on_minigame(eid, level_index, active, B.r_f32(w))
		elseif op == OP.PIECE_VECTOR then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local kind = B.r_u8(w)
			local material = strings[B.r_u16(w)]
			local variable = strings[B.r_u16(w)]
			local x, y, z = B.r_f32(w), B.r_f32(w), B.r_f32(w)

			sink:on_piece_vector(eid, slot, flags, index, kind, material, variable, x, y, z, B.r_u8(w) == 1)
		elseif op == OP.PIECE_VECTOR4 then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]
			local flags = B.r_u8(w)
			local index = B.r_u8(w)
			local variable = strings[B.r_u16(w)]
			local x, y, z, a = B.r_f32(w), B.r_f32(w), B.r_f32(w), B.r_f32(w)

			sink:on_piece_vector4(eid, slot, flags, index, variable, x, y, z, a, B.r_u8(w) == 1)
		elseif op == OP.PLAYER_ACTION then
			local eid = B.r_u16(w)
			local template = strings[B.r_u16(w)]
			local action = strings[B.r_u16(w)]

			sink:on_player_action(eid, template, action, B.r_u8(w))
		elseif op == OP.PLAYER_EXTRA then
			local index = B.r_u16(w)
			local key = strings[B.r_u16(w)]

			sink:on_player_extra(index, key, strings[B.r_u16(w)])
		elseif op == OP.PLAYER_SLOT_AMMO then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]

			sink:on_player_slot_ammo(eid, slot, B.r_u16(w), B.r_u16(w))
		elseif op == OP.PLAYER_CARRIED then
			local eid = B.r_u16(w)
			local slot = strings[B.r_u16(w)]

			sink:on_player_carried(eid, slot, strings[B.r_u16(w)])
		elseif op == OP.SND_SWITCH then
			local key = B.r_u16(w)
			local group = strings[B.r_u16(w)]

			sink:on_sound_switch(key, group, strings[B.r_u16(w)])
		elseif op == OP.SND_PARAM then
			local key = B.r_u16(w)
			local name = strings[B.r_u16(w)]

			sink:on_sound_param(key, name, B.r_f32(w))
		elseif op == OP.OUTLINE then
			sink:on_outline(B.r_u16(w), strings[B.r_u16(w)], B.r_u8(w) == 1)
		elseif op == OP.PLAYER_STAMINA then
			sink:on_player_stamina(B.r_u16(w), B.r_u16(w), B.r_u8(w), B.r_u8(w))
		elseif op == OP.CHAT then
			local sender = strings[B.r_u16(w)]
			local text = strings[B.r_u16(w)]
			local tag = strings[B.r_u16(w)]

			sink:on_chat(sender, text, tag)
		elseif op == OP.BUFF then
			local eid = B.r_u16(w)
			local bop = B.r_u8(w)
			local instance = B.r_u16(w)
			local template = strings[B.r_u16(w)]
			local stacks = B.r_u8(w)
			local flags = B.r_u8(w)
			local progress = B.r_u8(w)

			sink:on_buff(eid, bop, instance, template, stacks, flags, progress)
		elseif op == OP.PLAYER_DODGE then
			sink:on_player_dodge(B.r_u16(w), B.r_u8(w), B.r_u8(w), B.r_u8(w))
		elseif op == OP.MATERIAL then
			local eid = B.r_u16(w)
			local name = strings[B.r_u16(w)]

			sink:on_material(eid, name, B.r_f32(w), B.r_f32(w), B.r_f32(w))
		elseif op == OP.MATERIAL_TREE then
			local eid = B.r_u16(w)
			local name = strings[B.r_u16(w)]

			sink:on_material_tree(eid, name, B.r_f32(w), B.r_f32(w), B.r_f32(w))
		elseif op == OP.AILMENT then
			local eid = B.r_u16(w)
			local name = strings[B.r_u16(w)]

			sink:on_ailment(eid, name, B.r_f32(w))
		elseif op == OP.PARTICLE_SURFACE then
			sink:on_particle_surface(B.r_u32(w), B.r_u16(w))
		elseif op == OP.TAG then
			local tag_id = B.r_u16(w)
			local mode = B.r_u8(w)

			if mode == C.TAG_OP.ADD then
				local template = strings[B.r_u16(w)]
				local tagger = B.r_u16(w)
				local target = B.r_u16(w)

				if target == C.INVALID_ID then
					sink:on_tag(tag_id, true, template, tagger, nil, B.r_i32(w), B.r_i32(w), B.r_i32(w))
				else
					sink:on_tag(tag_id, true, template, tagger, target)
				end
			else
				sink:on_tag(tag_id, false)
			end
		elseif op == OP.VISIBILITY then
			sink:on_visibility(B.r_u16(w), B.r_u8(w) == 1)
		elseif op == OP.GAME_EVENT then
			local kind = B.r_u8(w)
			local a = B.r_u16(w)
			local b = B.r_u16(w)
			local c = B.r_u32(w)
			local text_id = B.r_u16(w)

			sink:on_game_event(kind, a, b, c, strings[text_id], text_id)
		elseif op == OP.LEVEL_OBJECT then
			local level_index = B.r_u32(w)

			r.level_object_ids[level_index] = { B.r_u16(w), B.r_u16(w), B.r_u16(w), B.r_u16(w) }
		else
			return false
		end
	end

	return true
end

function R.keyframe_before(r, tick)
	local keys = r.keyframes
	local best = nil

	for i = 1, #keys do
		if keys[i].tick <= tick then
			best = keys[i]
		else
			break
		end
	end

	return best
end

function R.close(r)
	r.win = nil
end

return R
