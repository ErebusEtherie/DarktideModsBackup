local mod = get_mod("Replays")

local C = mod.rec.const
local B = mod.rec.buffer
local FS = mod.rec.fs
local S = mod.rec.serialize

local OP = C.OP

local W = {}

local FLAG_FINALIZED = 1

local function write_header(f, meta_len, index_offset, index_count, tick_count, flags)
	local h = B.writer()

	for i = 1, 8 do
		B.u8(h, string.byte(C.MAGIC, i) or 0)
	end

	B.u16(h, C.FORMAT_VERSION)
	B.u16(h, flags)
	B.u32(h, meta_len)
	B.u32(h, index_offset)
	B.u32(h, index_count)
	B.u32(h, tick_count)
	B.u32(h, 0)

	f:seek("set", 0)
	f:write(B.tostring(h))
end

function W.open(path, meta)
	if not B or not FS.available then
		return nil, "no_io"
	end

	local meta_blob = S.encode(meta)
	local f = FS.open_write(path)

	if not f then
		return nil, "open_failed"
	end

	local w = {
		path = path,
		file = f,
		buf = B.writer(),
		flushed = 0,
		stream_offset = C.HEADER_SIZE + #meta_blob,
		meta_len = #meta_blob,
		frame_start = nil,
		frame_tick = 0,
		tick_count = 0,
		flushed_tick = 0,
		flush_ticks = math.max(1, math.floor(C.WRITE_FLUSH_SECONDS * (tonumber(meta and meta.sample_rate) or 30))),
		keyframes = {},
		strings = {},
		string_kinds = {},
		pending_strings = {},
		next_string_id = 1,
		level_seen = {},
		level_objects = {},
		bytes_total = 0,
		closed = false,
		error = nil,
	}

	write_header(f, #meta_blob, 0, 0, 0, 0)
	f:seek("set", C.HEADER_SIZE)
	f:write(meta_blob)

	return w
end

local function flush(w, force)
	local buf = w.buf

	if buf.n == 0 then
		return
	end

	if not force and buf.n < C.WRITE_FLUSH_AT and w.frame_tick - w.flushed_tick < w.flush_ticks then
		B.seal(buf, C.WRITE_SEAL_AT)

		return
	end

	local ok, err = w.file:write(B.tostring(buf))

	if ok then
		ok, err = w.file:flush()
	end

	if not ok then
		w.error = tostring(err)
	end

	w.flushed = w.flushed + buf.n
	w.flushed_tick = w.frame_tick
	B.reset(buf)
end

W.flush = flush

function W.strid(w, kind, str)
	if not str or str == "" then
		return 0
	end

	if type(str) ~= "string" then
		if type(str) ~= "number" or str ~= str then
			return 0
		end

		str = tostring(str)
	end

	if #str > 255 then
		str = string.sub(str, 1, 255)
	end

	local id = w.strings[str]

	if id then
		return id
	end

	id = w.next_string_id

	if id >= 65535 then
		return 0
	end

	w.next_string_id = id + 1
	w.strings[str] = id
	w.string_kinds[id] = { kind, str }

	if w.frame_start == nil then
		local pending = w.pending_strings

		pending[#pending + 1] = id

		return id
	end

	local buf = w.buf

	B.u8(buf, OP.DEFSTR)
	B.u8(buf, kind)
	B.u16(buf, id)
	B.str8(buf, str)

	return id
end

function W.level_object(w, level_index)
	local seen = w.level_seen

	if seen[level_index] or not w.describe_level_object then
		return
	end

	seen[level_index] = true

	local identity, machine, events, variables = w.describe_level_object(level_index)
	local identity_id = W.strid(w, C.STRK.UNIT, identity)

	if identity_id == 0 then
		return
	end

	local machine_id = W.strid(w, C.STRK.MACHINE, machine)
	local buf = w.buf

	B.u8(buf, OP.LEVEL_OBJECT)
	B.u32(buf, level_index)
	B.u16(buf, identity_id)
	B.u16(buf, machine_id)
	B.u16(buf, events)
	B.u16(buf, variables)

	local objects = w.level_objects

	objects[#objects + 1] = { level_index, identity_id, machine_id, events, variables }
end

function W.begin_frame(w, tick, is_key)
	local buf = w.buf

	w.frame_start = buf.n
	w.frame_tick = tick

	B.u8(buf, is_key and C.FRAME_KEY or C.FRAME_NORMAL)
	B.u32(buf, tick)
	B.u32(buf, 0)

	w.frame_len_at = buf.n - 4

	local pending = w.pending_strings
	local n_pending = #pending

	if n_pending > 0 then
		local kinds = w.string_kinds

		for i = 1, n_pending do
			local entry = kinds[pending[i]]

			B.u8(buf, OP.DEFSTR)
			B.u8(buf, entry[1])
			B.u16(buf, pending[i])
			B.str8(buf, entry[2])

			pending[i] = nil
		end
	end

	if is_key then
		w.keyframes[#w.keyframes + 1] = { tick, w.stream_offset + w.flushed + w.frame_start }
	end
end

function W.end_frame(w)
	local buf = w.buf

	if w.frame_start == nil then
		return
	end

	B.u8(buf, OP.END)

	local payload = buf.n - (w.frame_len_at + 4)

	B.patch_u32(buf, w.frame_len_at, payload)

	w.frame_start = nil
	w.tick_count = w.frame_tick

	flush(w, false)
end

function W.spawn(w, eid, etype, name_id, x, y, z, yaw, pitch, roll)
	local buf = w.buf

	B.u8(buf, OP.SPAWN)
	B.u16(buf, eid)
	B.u8(buf, etype)
	B.u16(buf, name_id)
	B.i32(buf, x)
	B.i32(buf, y)
	B.i32(buf, z)
	B.i16(buf, yaw)
	B.i16(buf, pitch)
	B.i16(buf, roll)
end

function W.despawn(w, eid, reason)
	local buf = w.buf

	B.u8(buf, OP.DESPAWN)
	B.u16(buf, eid)
	B.u8(buf, reason or 0)
end

function W.begin_move(w, count)
	local buf = w.buf

	B.u8(buf, OP.MOVE)
	B.u16(buf, count)
end

function W.move_entry(w, eid, dx, dy, dz, yaw)
	local buf = w.buf

	B.u16(buf, eid)
	B.i16(buf, dx)
	B.i16(buf, dy)
	B.i16(buf, dz)
	B.i16(buf, yaw)
end

function W.move_abs(w, eid, x, y, z, yaw, pitch, roll)
	local buf = w.buf

	B.u8(buf, OP.MOVE_ABS)
	B.u16(buf, eid)
	B.i32(buf, x)
	B.i32(buf, y)
	B.i32(buf, z)
	B.i16(buf, yaw)
	B.i16(buf, pitch)
	B.i16(buf, roll)
end

function W.anim_event(w, eid, event_index, first_person, name_id)
	local buf = w.buf

	B.u8(buf, first_person and OP.ANIM_EVENT_1P or OP.ANIM_EVENT)
	B.u16(buf, eid)
	B.u16(buf, event_index)
	B.u16(buf, name_id or 0)
end

function W.anim_vars(w, eid, indices, values, count)
	local buf = w.buf

	B.u8(buf, OP.ANIM_VARS)
	B.u16(buf, eid)
	B.u8(buf, count)

	for i = 1, count do
		B.u8(buf, indices[i])
		B.f32(buf, values[i])
	end
end

function W.anim_state(w, eid, state, seeds, machine_id)
	local buf = w.buf
	local ns = state and #state or 0
	local nd = seeds and #seeds or 0

	B.u8(buf, OP.ANIM_STATE)
	B.u16(buf, eid)
	B.u8(buf, ns)

	for i = 1, ns do
		B.f32(buf, state[i])
	end

	B.u8(buf, nd)

	for i = 1, nd do
		B.u32(buf, seeds[i])
	end

	B.u16(buf, machine_id or 0)
end

function W.pov(w, eid, px, py, pz, yaw, pitch, roll)
	local buf = w.buf

	B.u8(buf, OP.POV)
	B.u16(buf, eid)
	B.f32(buf, px)
	B.f32(buf, py)
	B.f32(buf, pz)
	B.f32(buf, yaw)
	B.f32(buf, pitch)
	B.f32(buf, roll)
end

function W.sound(w, name_id, flags, eid, x, y, z, playing_id, source_key)
	local buf = w.buf

	B.u8(buf, OP.SOUND)
	B.u16(buf, name_id)
	B.u8(buf, flags)
	B.u32(buf, playing_id or 0)

	if bit.band(flags, C.SOUND_FLAG.UNIT) ~= 0 then
		B.u16(buf, eid or C.INVALID_ID)
	end

	if bit.band(flags, C.SOUND_FLAG.POSITIONAL) ~= 0 then
		B.f32(buf, x or 0)
		B.f32(buf, y or 0)
		B.f32(buf, z or 0)
	end

	if bit.band(flags, C.SOUND_FLAG.SOURCE) ~= 0 then
		B.u16(buf, source_key or 0)
	end
end

function W.aim(w, count)
	local buf = w.buf

	B.u8(buf, OP.AIM)
	B.u16(buf, count)
end

function W.aim_entry(w, eid, dx, dy, dz)
	local buf = w.buf

	B.u16(buf, eid)
	B.i16(buf, dx)
	B.i16(buf, dy)
	B.i16(buf, dz)
end

function W.minion_aim(w, count)
	local buf = w.buf

	B.u8(buf, OP.MINION_AIM)
	B.u16(buf, count)
end

function W.minion_aim_entry(w, eid, x, y, z)
	local buf = w.buf

	B.u16(buf, eid)
	B.i16(buf, x)
	B.i16(buf, y)
	B.i16(buf, z)
end

function W.objective(w, count)
	local buf = w.buf

	B.u8(buf, OP.OBJECTIVE)
	B.u8(buf, count)
end

function W.objective_entry(w, name_id, group, progression, second, increment, max_increment, stage, extra)
	local buf = w.buf

	B.u16(buf, name_id)
	B.u8(buf, group)
	B.u16(buf, progression)
	B.u16(buf, second)
	B.u16(buf, increment)
	B.u16(buf, max_increment)
	B.u8(buf, stage)
	B.u8(buf, extra and extra.flags or 0)
	B.u16(buf, extra and extra.ui_state_id or 0)
	B.u16(buf, extra and extra.header_id or 0)
	B.u16(buf, extra and extra.description_id or 0)

	local marks = extra and extra.marks
	local n = marks and math.floor(#marks / 2) or 0

	if n > C.OBJ_MARK_CAP then
		n = C.OBJ_MARK_CAP
	end

	B.u8(buf, n)

	for i = 1, n do
		B.u8(buf, marks[i * 2 - 1])
		B.u32(buf, marks[i * 2])
	end
end

function W.anim_machine(w, eid, name_id, is_first_person)
	local buf = w.buf

	B.u8(buf, OP.ANIM_MACHINE)
	B.u16(buf, eid)
	B.u16(buf, name_id)
	B.u8(buf, is_first_person and 1 or 0)
end

function W.door(w, level_index, state_id, animate)
	W.level_object(w, level_index)

	local buf = w.buf

	B.u8(buf, OP.DOOR)
	B.u32(buf, level_index)
	B.u8(buf, state_id)
	B.u8(buf, animate and 1 or 0)
end

function W.vo(w, eid, event_id, source_id, file_id, playing_id, source_key, x, y, z)
	local buf = w.buf
	local placed = x ~= nil and y ~= nil and z ~= nil

	B.u8(buf, placed and OP.VO_PLACED or OP.VO)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, event_id or 0)
	B.u16(buf, source_id or 0)
	B.u16(buf, file_id or 0)
	B.u32(buf, playing_id or 0)
	B.u16(buf, source_key or 0)

	if placed then
		B.f32(buf, x)
		B.f32(buf, y)
		B.f32(buf, z)
	end
end

function W.interact(w, kind, unit_id, is_level_unit, value, eid)
	if is_level_unit then
		W.level_object(w, unit_id)
	end

	local buf = w.buf

	B.u8(buf, OP.INTERACT)
	B.u8(buf, kind)
	B.u32(buf, unit_id)
	B.u8(buf, is_level_unit and 1 or 0)
	B.u8(buf, value or 0)
	B.u16(buf, eid or C.INVALID_ID)
end

function W.level_flow(w, level_id, name_id)
	local buf = w.buf

	B.u8(buf, OP.LEVEL_FLOW)
	B.u32(buf, level_id)
	B.u16(buf, name_id)
end

function W.anim_restate(w, eid, index)
	local buf = w.buf

	B.u8(buf, OP.ANIM_RESTATE)
	B.u16(buf, eid)
	B.u16(buf, index)
end

function W.respawn(w, eid, deciseconds)
	local buf = w.buf

	B.u8(buf, OP.RESPAWN)
	B.u16(buf, eid)
	B.u16(buf, deciseconds)
end

function W.sound_stop(w, playing_id)
	local buf = w.buf

	B.u8(buf, OP.SOUND_STOP)
	B.u32(buf, playing_id)
end

function W.particle(w, pid, name_id, x, y, z, yaw, pitch, roll, scale)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE)
	B.u32(buf, pid)
	B.u16(buf, name_id)
	B.f32(buf, x)
	B.f32(buf, y)
	B.f32(buf, z)
	B.i16(buf, yaw)
	B.i16(buf, pitch)
	B.i16(buf, roll)
	B.f32(buf, scale or 1)
end

function W.particle_link(w, pid, name_id, eid, node_index)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_LINK)
	B.u32(buf, pid)
	B.u16(buf, name_id)
	B.u16(buf, eid)
	B.u16(buf, node_index or 1)
end

function W.particle_stop(w, pid, mode)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_STOP)
	B.u32(buf, pid)
	B.u8(buf, mode)
end

function W.particle_move(w, pid, x, y, z, yaw, pitch, roll)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_MOVE)
	B.u32(buf, pid)
	B.f32(buf, x)
	B.f32(buf, y)
	B.f32(buf, z)
	B.i16(buf, yaw)
	B.i16(buf, pitch)
	B.i16(buf, roll)
end

function W.particle_var(w, pid, var_index, x, y, z)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_VAR)
	B.u32(buf, pid)
	B.u8(buf, var_index)
	B.f32(buf, x)
	B.f32(buf, y)
	B.f32(buf, z)
end

function W.wield(w, eid, slot_id, item_id)
	local buf = w.buf

	B.u8(buf, OP.WIELD)
	B.u16(buf, eid)
	B.u16(buf, slot_id)
	B.u16(buf, item_id)
end

function W.health(w, eid, permille)
	local buf = w.buf

	B.u8(buf, OP.HEALTH)
	B.u16(buf, eid)
	B.u16(buf, permille)
end

function W.monster(w, eid, health, toughness)
	local buf = w.buf

	B.u8(buf, OP.MONSTER)
	B.u16(buf, eid)
	B.u16(buf, health)
	B.u16(buf, toughness)
end

function W.player_state(w, eid, state_id)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_STATE)
	B.u16(buf, eid)
	B.u16(buf, state_id)
end

function W.player_hud(w, eid, health, toughness, wounds, clip, reserve, ability_cd, ability_charges, grenade_charges)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_HUD)
	B.u16(buf, eid)
	B.u16(buf, health)
	B.u16(buf, toughness)
	B.u8(buf, wounds)
	B.u16(buf, clip)
	B.u16(buf, reserve)
	B.u16(buf, ability_cd)
	B.u8(buf, ability_charges)
	B.u8(buf, grenade_charges)
end

function W.player_peril(w, eid, permille)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_PERIL)
	B.u16(buf, eid)
	B.u16(buf, permille)
end

function W.player_stamina(w, eid, permille, max_chunks, flags)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_STAMINA)
	B.u16(buf, eid)
	B.u16(buf, permille)
	B.u8(buf, max_chunks)
	B.u8(buf, flags)
end

function W.chat(w, sender_id, text_id, tag_id)
	local buf = w.buf

	B.u8(buf, OP.CHAT)
	B.u16(buf, sender_id)
	B.u16(buf, text_id)
	B.u16(buf, tag_id)
end

function W.buff(w, eid, op, instance, template_id, stacks, flags, progress)
	local buf = w.buf

	B.u8(buf, OP.BUFF)
	B.u16(buf, eid)
	B.u8(buf, op)
	B.u16(buf, instance)
	B.u16(buf, template_id or 0)
	B.u8(buf, stacks or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, progress or 255)
end

function W.player_dodge(w, eid, left, max, flags)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_DODGE)
	B.u16(buf, eid)
	B.u8(buf, left)
	B.u8(buf, max)
	B.u8(buf, flags)
end

function W.material(w, eid, name_id, x, y, z)
	local buf = w.buf

	B.u8(buf, OP.MATERIAL)
	B.u16(buf, eid)
	B.u16(buf, name_id)
	B.f32(buf, x)
	B.f32(buf, y)
	B.f32(buf, z)
end

function W.material_tree(w, eid, name_id, x, y, z)
	local buf = w.buf

	B.u8(buf, OP.MATERIAL_TREE)
	B.u16(buf, eid)
	B.u16(buf, name_id)
	B.f32(buf, x)
	B.f32(buf, y)
	B.f32(buf, z)
end

function W.ailment(w, eid, name_id, age)
	local buf = w.buf

	B.u8(buf, OP.AILMENT)
	B.u16(buf, eid)
	B.u16(buf, name_id)
	B.f32(buf, age or 0)
end

function W.particle_surface(w, pid, eid)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_SURFACE)
	B.u32(buf, pid)
	B.u16(buf, eid)
end

function W.tag_added(w, tag_id, template_id, tagger_eid, target_eid, x, y, z)
	local buf = w.buf

	B.u8(buf, OP.TAG)
	B.u16(buf, tag_id)
	B.u8(buf, C.TAG_OP.ADD)
	B.u16(buf, template_id or 0)
	B.u16(buf, tagger_eid or C.INVALID_ID)
	B.u16(buf, target_eid or C.INVALID_ID)

	if target_eid == nil or target_eid == C.INVALID_ID then
		B.i32(buf, x or 0)
		B.i32(buf, y or 0)
		B.i32(buf, z or 0)
	end
end

function W.player_slot_ammo(w, eid, slot_id, clip, reserve)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_SLOT_AMMO)
	B.u16(buf, eid)
	B.u16(buf, slot_id or 0)
	B.u16(buf, clip or 0)
	B.u16(buf, reserve or 0)
end

function W.player_carried(w, eid, slot_id, item_id)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_CARRIED)
	B.u16(buf, eid)
	B.u16(buf, slot_id or 0)
	B.u16(buf, item_id or 0)
end

function W.sound_switch(w, key, group_id, state_id)
	local buf = w.buf

	B.u8(buf, OP.SND_SWITCH)
	B.u16(buf, key)
	B.u16(buf, group_id or 0)
	B.u16(buf, state_id or 0)
end

function W.sound_param(w, key, name_id, value)
	local buf = w.buf

	B.u8(buf, OP.SND_PARAM)
	B.u16(buf, key)
	B.u16(buf, name_id or 0)
	B.f32(buf, value or 0)
end

function W.outline(w, eid, name_id, on)
	local buf = w.buf

	B.u8(buf, OP.OUTLINE)
	B.u16(buf, eid)
	B.u16(buf, name_id or 0)
	B.u8(buf, on and 1 or 0)
end

function W.tag_removed(w, tag_id)
	local buf = w.buf

	B.u8(buf, OP.TAG)
	B.u16(buf, tag_id)
	B.u8(buf, C.TAG_OP.REMOVE)
end

function W.player_corruption(w, eid, permille)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_CORRUPT)
	B.u16(buf, eid)
	B.u16(buf, permille)
end

function W.player_ammo(w, eid, max_clip, max_reserve, uses_ammo)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_AMMO)
	B.u16(buf, eid)
	B.u16(buf, max_clip)
	B.u16(buf, max_reserve)
	B.u8(buf, uses_ammo and 1 or 0)
end

function W.roster(w, kind, index, value)
	local buf = w.buf

	B.u8(buf, OP.ROSTER)
	B.u8(buf, kind)
	B.u16(buf, index)
	B.u16(buf, value or C.INVALID_ID)
end

function W.minion_death(w, eid, hit_zone_id, profile_id, flags, dx, dy, dz, speed)
	local buf = w.buf

	B.u8(buf, OP.MINION_DEATH)
	B.u16(buf, eid)
	B.u16(buf, hit_zone_id or 0)
	B.u16(buf, profile_id or 0)
	B.u8(buf, flags or 0)
	B.i16(buf, dx or 0)
	B.i16(buf, dy or 0)
	B.i16(buf, dz or 0)
	B.u16(buf, speed or 0)
end

function W.player_info(w, index, slot, flags, name_id, archetype_id, breed_id, uid_id, chunks)
	local buf = w.buf
	local n = chunks and #chunks or 0

	if n > 255 then
		n = 255
	end

	B.u8(buf, OP.PLAYER_INFO)
	B.u16(buf, index)
	B.u8(buf, slot or 0)
	B.u8(buf, flags or 0)
	B.u16(buf, name_id or 0)
	B.u16(buf, archetype_id or 0)
	B.u16(buf, breed_id or 0)
	B.u16(buf, uid_id or 0)
	B.u8(buf, n)

	for i = 1, n do
		B.u16(buf, chunks[i])
	end
end

function W.particle_piece(w, pid, eid, slot_id, flags, index, node)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_PIECE)
	B.u32(buf, pid)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, node or 1)
end

function W.piece_flow(w, eid, slot_id, flags, index, event_id)
	local buf = w.buf

	B.u8(buf, OP.PIECE_FLOW)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, event_id or 0)
end

function W.level_anim_state(w, level_index, state)
	W.level_object(w, level_index)

	local buf = w.buf
	local n = math.min(#state, 255)

	B.u8(buf, OP.LEVEL_ANIM_STATE)
	B.u16(buf, level_index)
	B.u8(buf, n)

	for i = 1, n do
		B.f32(buf, state[i])
	end
end

function W.particle_material(w, pid, kind, cloud_id, variable_id, a, b, c, d)
	local buf = w.buf
	local count = C.PARTICLE_MATERIAL_FLOATS[kind] or 0

	B.u8(buf, OP.PARTICLE_MATERIAL)
	B.u32(buf, pid)
	B.u8(buf, kind)
	B.u16(buf, cloud_id or 0)
	B.u16(buf, variable_id or 0)

	if count >= 1 then
		B.f32(buf, a or 0)
	end

	if count >= 2 then
		B.f32(buf, b or 0)
	end

	if count >= 3 then
		B.f32(buf, c or 0)
	end

	if count >= 4 then
		B.f32(buf, d or 0)
	end
end

function W.particle_link_pose(w, pid, tx, ty, tz, qx, qy, qz, qw, sx, sy, sz)
	local buf = w.buf

	B.u8(buf, OP.PARTICLE_LINK_POSE)
	B.u32(buf, pid)
	B.f32(buf, tx)
	B.f32(buf, ty)
	B.f32(buf, tz)
	B.f32(buf, qx)
	B.f32(buf, qy)
	B.f32(buf, qz)
	B.f32(buf, qw)
	B.f32(buf, sx)
	B.f32(buf, sy)
	B.f32(buf, sz)
end

function W.piece_visibility(w, eid, slot_id, flags, index, group_id, visible)
	local buf = w.buf

	B.u8(buf, OP.PIECE_VISIBILITY)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, group_id or 0)
	B.u8(buf, visible and 1 or 0)
end

function W.piece_material(w, eid, slot_id, flags, index, material_id, variable_id, value)
	local buf = w.buf

	B.u8(buf, OP.PIECE_MATERIAL)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, material_id or 0)
	B.u16(buf, variable_id or 0)
	B.f32(buf, value or 0)
end

function W.piece_materials(w, eid, slot_id, flags, index, variable_id, value, recursive)
	local buf = w.buf

	B.u8(buf, OP.PIECE_MATERIALS)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, variable_id or 0)
	B.f32(buf, value or 0)
	B.u8(buf, recursive and 1 or 0)
end

function W.piece_vector2(w, eid, slot_id, flags, index, material_id, variable_id, x, y)
	local buf = w.buf

	B.u8(buf, OP.PIECE_VECTOR2)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, material_id or 0)
	B.u16(buf, variable_id or 0)
	B.f32(buf, x or 0)
	B.f32(buf, y or 0)
end

function W.decal(w, name_id, px, py, pz, qx, qy, qz, qw, nx, ny, nz, ex, ey, ez, eid, actor)
	local buf = w.buf

	B.u8(buf, OP.DECAL)
	B.u16(buf, name_id or 0)
	B.f32(buf, px)
	B.f32(buf, py)
	B.f32(buf, pz)
	B.f32(buf, qx)
	B.f32(buf, qy)
	B.f32(buf, qz)
	B.f32(buf, qw)
	B.f32(buf, nx)
	B.f32(buf, ny)
	B.f32(buf, nz)
	B.f32(buf, ex)
	B.f32(buf, ey)
	B.f32(buf, ez)
	B.u16(buf, eid or C.INVALID_ID)
	B.u8(buf, actor or 0)
end

function W.arg(w, value, string_id)
	local buf = w.buf
	local kind = type(value)

	if value == nil then
		B.u8(buf, C.ARG.NIL)
	elseif kind == "boolean" then
		B.u8(buf, value and C.ARG.TRUE or C.ARG.FALSE)
	elseif kind == "number" then
		if value == math.floor(value) and value >= -2147483648 and value <= 2147483647 then
			B.u8(buf, C.ARG.INT)
			B.i32(buf, value)
		else
			B.u8(buf, C.ARG.FLOAT)
			B.f32(buf, value)
		end
	elseif kind == "string" then
		B.u8(buf, C.ARG.STRING)
		B.u16(buf, string_id or 0)
	elseif kind == "table" and W.int_array(value) then
		local n = #value

		B.u8(buf, C.ARG.ARRAY)
		B.u8(buf, n)

		for i = 1, n do
			B.i32(buf, value[i])
		end
	elseif Script.type_name(value) == "Vector3" then
		B.u8(buf, C.ARG.VECTOR3)
		B.f32(buf, value.x)
		B.f32(buf, value.y)
		B.f32(buf, value.z)
	else
		B.u8(buf, C.ARG.NIL)
	end
end

function W.int_array(value)
	local n = #value

	if n < 1 or n > C.ARG_ARRAY_CAP or rawget(value, "x") ~= nil then
		return false
	end

	for i = 1, n do
		local v = rawget(value, i)

		if type(v) ~= "number" or v ~= math.floor(v) or v < -2147483648 or v > 2147483647 then
			return false
		end
	end

	return true
end

function W.arg_supported(value)
	local kind = type(value)

	if value == nil or kind == "boolean" or kind == "number" or kind == "string" then
		return kind ~= "number" or value == value
	end

	if kind == "table" and W.int_array(value) then
		return true
	end

	return Script.type_name(value) == "Vector3"
end

function W.level_msg(w, index, n, ...)
	local spec = C.LEVEL_MSG[index]

	if spec and not spec.no_unit then
		local unit_id = select(spec.unit_arg or 1, ...)

		if type(unit_id) == "number" then
			W.level_object(w, unit_id)
		end
	end

	local ids = nil

	for i = 1, n do
		local value = (select(i, ...))

		if type(value) == "string" then
			ids = ids or {}
			ids[i] = W.strid(w, C.STRK.MISC, value)
		end
	end

	local buf = w.buf

	B.u8(buf, OP.LEVEL_MSG)
	B.u8(buf, index)
	B.u8(buf, n)

	for i = 1, n do
		W.arg(w, (select(i, ...)), ids and ids[i])
	end
end

function W.music(w, kind, name_id, value)
	local buf = w.buf

	B.u8(buf, OP.MUSIC)
	B.u8(buf, kind)
	B.u16(buf, name_id or 0)

	if kind == C.MUSIC_KIND.STATE then
		B.u16(buf, value or 0)
	else
		B.f32(buf, value or 0)
	end
end

function W.mood(w, eid, mood_id, status, age)
	local buf = w.buf

	B.u8(buf, OP.MOOD)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, mood_id or 0)
	B.u8(buf, status or 0)
	B.f32(buf, age or 0)
end

function W.minion_seed(w, eid, seed, template_id, zone_id)
	local buf = w.buf

	B.u8(buf, OP.MINION_SEED)
	B.u16(buf, eid or C.INVALID_ID)
	B.i32(buf, seed or 0)
	B.u16(buf, template_id or 0)
	B.u16(buf, zone_id or 0)
end

function W.entity_flow(w, eid, event_id)
	local buf = w.buf

	B.u8(buf, OP.ENTITY_FLOW)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, event_id or 0)
end

function W.scan_glow(w, level_index, flags)
	W.level_object(w, level_index)

	local buf = w.buf

	B.u8(buf, OP.SCAN_GLOW)
	B.u32(buf, level_index)
	B.u8(buf, flags)
end

function W.cloud(w, eid, fade_tick)
	local buf = w.buf

	B.u8(buf, OP.CLOUD)
	B.u16(buf, eid)
	B.u32(buf, fade_tick)
end

function W.entity_light(w, eid, index, kind, a, b, c)
	local buf = w.buf

	B.u8(buf, OP.ENTITY_LIGHT)
	B.u16(buf, eid or C.INVALID_ID)
	B.u8(buf, index or 0)
	B.u8(buf, kind or 0)
	B.f32(buf, a or 0)
	B.f32(buf, b or 0)
	B.f32(buf, c or 0)
end

function W.piece_light(w, eid, slot_id, flags, index, light, kind, a, b, c)
	local buf = w.buf

	B.u8(buf, OP.PIECE_LIGHT)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u8(buf, light or 0)
	B.u8(buf, kind or 0)
	B.f32(buf, a or 0)
	B.f32(buf, b or 0)
	B.f32(buf, c or 0)
end

function W.player_slot_max(w, eid, slot_id, max_clip, max_reserve)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_SLOT_MAX)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u16(buf, max_clip or 0)
	B.u16(buf, max_reserve or 0)
end

function W.impact(w, name_id, attacker, target, px, py, pz, dx, dy, dz, nx, ny, nz, flags)
	local buf = w.buf

	B.u8(buf, OP.IMPACT)
	B.u16(buf, name_id or 0)
	B.u16(buf, attacker or C.INVALID_ID)
	B.u16(buf, target or C.INVALID_ID)
	B.f32(buf, px)
	B.f32(buf, py)
	B.f32(buf, pz)
	B.f32(buf, dx)
	B.f32(buf, dy)
	B.f32(buf, dz)
	B.f32(buf, nx or 0)
	B.f32(buf, ny or 0)
	B.f32(buf, nz or 0)
	B.u8(buf, flags or 0)
end

function W.anim_speed(w, eid, first_person, name_id, value)
	local buf = w.buf

	B.u8(buf, OP.ANIM_SPEED)
	B.u16(buf, eid or C.INVALID_ID)
	B.u8(buf, first_person and 1 or 0)
	B.u16(buf, name_id or 0)
	B.f32(buf, value or 0)
end

function W.minigame(w, eid, level_index, active, progression)
	if active then
		W.level_object(w, level_index)
	end

	local buf = w.buf

	B.u8(buf, OP.MINIGAME)
	B.u16(buf, eid or C.INVALID_ID)
	B.u32(buf, level_index or 0)
	B.u8(buf, active and 1 or 0)
	B.f32(buf, progression or 0)
end

function W.piece_vector(w, eid, slot_id, flags, index, kind, material_id, variable_id, x, y, z, recursive)
	local buf = w.buf

	B.u8(buf, OP.PIECE_VECTOR)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u8(buf, kind or 0)
	B.u16(buf, material_id or 0)
	B.u16(buf, variable_id or 0)
	B.f32(buf, x or 0)
	B.f32(buf, y or 0)
	B.f32(buf, z or 0)
	B.u8(buf, recursive and 1 or 0)
end

function W.piece_vector4(w, eid, slot_id, flags, index, variable_id, x, y, z, a, recursive)
	local buf = w.buf

	B.u8(buf, OP.PIECE_VECTOR4)
	B.u16(buf, eid or C.INVALID_ID)
	B.u16(buf, slot_id or 0)
	B.u8(buf, flags or 0)
	B.u8(buf, index or 0)
	B.u16(buf, variable_id or 0)
	B.f32(buf, x or 0)
	B.f32(buf, y or 0)
	B.f32(buf, z or 0)
	B.f32(buf, a or 0)
	B.u8(buf, recursive and 1 or 0)
end

function W.hazard(w, level_index, kind, value_id)
	W.level_object(w, level_index)

	local buf = w.buf

	B.u8(buf, OP.HAZARD)
	B.u32(buf, level_index)
	B.u8(buf, kind)
	B.u16(buf, value_id or 0)
end

function W.player_crit(w, eid, value, shown)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_CRIT)
	B.u16(buf, eid)
	B.u16(buf, value or 0)
	B.u8(buf, shown and 1 or 0)
end

function W.player_action(w, eid, template_id, action_id, flags)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_ACTION)
	B.u16(buf, eid)
	B.u16(buf, template_id or 0)
	B.u16(buf, action_id or 0)
	B.u8(buf, flags or 0)
end

function W.player_extra(w, index, key_id, value_id)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_EXTRA)
	B.u16(buf, index)
	B.u16(buf, key_id or 0)
	B.u16(buf, value_id or 0)
end

function W.player_account(w, index, account_id_id)
	local buf = w.buf

	B.u8(buf, OP.PLAYER_ACCOUNT)
	B.u16(buf, index)
	B.u16(buf, account_id_id or 0)
end

function W.gib(w, eid, hit_zone_id, type_id, profile_id, dx, dy, dz)
	local buf = w.buf

	B.u8(buf, OP.GIB)
	B.u16(buf, eid)
	B.u16(buf, hit_zone_id or 0)
	B.u16(buf, type_id or 0)
	B.u16(buf, profile_id or 0)
	B.i16(buf, dx or 0)
	B.i16(buf, dy or 0)
	B.i16(buf, dz or 0)
end

function W.profile_chunks(w, json)
	if type(json) ~= "string" or json == "" then
		return nil
	end

	local size = C.PROFILE_CHUNK
	local ids = {}
	local at = 1
	local total = #json

	while at <= total do
		local id = W.strid(w, C.STRK.PROFILE, string.sub(json, at, at + size - 1))

		if id == 0 then
			return nil
		end

		ids[#ids + 1] = id
		at = at + size
	end

	return ids
end

function W.level_anim(w, level_index, event_index, name_id)
	W.level_object(w, level_index)

	local buf = w.buf

	B.u8(buf, OP.LEVEL_ANIM)
	B.u32(buf, level_index)
	B.u16(buf, event_index)
	B.u16(buf, name_id or 0)
end

function W.simple_anim(w, level_index, eid, from, to, speed, flags, identity)
	if level_index then
		W.level_object(w, level_index)
	end

	local identity_id = W.strid(w, C.STRK.UNIT, identity)
	local buf = w.buf

	B.u8(buf, OP.SIMPLE_ANIM)
	B.u32(buf, level_index or 0xFFFFFFFF)
	B.u16(buf, eid or C.INVALID_ID)
	B.f32(buf, from or 0)
	B.f32(buf, to or 0)
	B.f32(buf, speed or 0)
	B.u8(buf, flags or 0)
	B.u16(buf, identity_id)
end

function W.game_event(w, kind, a, b, c, text_id)
	local buf = w.buf

	B.u8(buf, OP.GAME_EVENT)
	B.u8(buf, kind)
	B.u16(buf, a or C.INVALID_ID)
	B.u16(buf, b or C.INVALID_ID)
	B.u32(buf, c or 0)
	B.u16(buf, text_id or 0)
end

function W.close(w, closing_meta)
	if w.closed then
		return
	end

	w.closed = true

	if w.frame_start ~= nil then
		W.end_frame(w)
	end

	flush(w, true)

	local index_offset = w.stream_offset + w.flushed
	local trailer = B.writer()
	local strings = w.string_kinds
	local n_strings = 0

	for _ in pairs(strings) do
		n_strings = n_strings + 1
	end

	B.u16(trailer, n_strings)

	for id = 1, w.next_string_id - 1 do
		local entry = strings[id]

		if entry then
			B.u16(trailer, id)
			B.u8(trailer, entry[1])
			B.str8(trailer, entry[2])
		end
	end

	local keys = w.keyframes

	B.u32(trailer, #keys)

	for i = 1, #keys do
		B.u32(trailer, keys[i][1])
		B.u32(trailer, keys[i][2])
	end

	local closing_blob = S.encode(closing_meta or {})

	if #closing_blob > 65535 and type(closing_meta) == "table" then
		local trimmed = closing_meta.players

		if type(trimmed) == "table" then
			for i = 1, #trimmed do
				if type(trimmed[i]) == "table" then
					trimmed[i].profile_json = nil
				end
			end

			closing_blob = S.encode(closing_meta)
		end
	end

	if #closing_blob > 65535 then
		closing_meta.roster = nil
		closing_meta.players = nil
		closing_meta.closing_overflow = true
		closing_blob = S.encode(closing_meta)

		w.error = w.error or "closing_meta_overflow"
	end

	B.str16(trailer, string.sub(closing_blob, 1, 65535))

	local objects = w.level_objects

	B.u32(trailer, #objects)

	for i = 1, #objects do
		local object = objects[i]

		B.u32(trailer, object[1])
		B.u16(trailer, object[2])
		B.u16(trailer, object[3])
		B.u16(trailer, object[4])
		B.u16(trailer, object[5])
	end

	local ok = w.file:write(B.tostring(trailer))

	if ok then
		ok = w.file:flush()
	end

	if not ok then
		w.error = w.error or "trailer_write_failed"
	end

	write_header(w.file, w.meta_len, index_offset, #keys, w.tick_count, FLAG_FINALIZED)
	w.file:flush()
	w.file:close()

	w.bytes_total = index_offset + trailer.n

	return true
end

function W.abort(w)
	if w.closed then
		return
	end

	w.closed = true

	flush(w, true)
	w.file:close()
end

W.FLAG_FINALIZED = FLAG_FINALIZED

return W
