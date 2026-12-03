local mod = get_mod("Replays")

local C = mod.rec.const
local W = mod.rec.writer
local FS = mod.rec.fs
local CAP = mod.rec.capture
local H = mod.rec.hooks
local S = mod.rec.serialize
local D = mod.rec.debug

local STRK = C.STRK
local ETYPE = C.ETYPE
local GEV = C.GEV
local SOUND_FLAG = C.SOUND_FLAG

local REC = {}

REC.active = false
REC.record_sound = true
REC.record_vfx = true
REC.record_events = true
REC.hosting = false

REC.w = nil
REC.tick = 0
REC.accum = 0
REC.sample_period = 1 / 30
REC.anim_var_divisor = 1
REC.keyframe_period = C.KEYFRAME_INTERVAL_S
REC.since_keyframe = 0
REC.path = nil
REC.started_at = 0
REC.frames_written = 0
REC.stop_reason = nil

local cfg = {
	record_types = {},
	record_anim_vars = true,
}

REC.cfg = cfg

local function mission_context()
	local state = Managers.state

	if not state or not state.mission then
		return nil
	end

	local mission_name = state.mission:mission_name()

	if not mission_name then
		return nil
	end

	local loading_client = Managers.loading._loading_client
	local ctx = {
		mission_name = mission_name,
		side_mission = state.mission:side_mission_name(),
		circumstance_name = state.circumstance:circumstance_name(),
		challenge = state.difficulty:get_challenge(),
		resistance = state.difficulty:get_resistance(),
		game_mode_name = state.game_mode:game_mode_name(),
		mechanism_name = Managers.mechanism:mechanism_name(),
		level_seed = Managers.connection:session_seed(),
		mission_seed = loading_client and loading_client._shared_state and loading_client._shared_state.mission_seed,
		fixed_time_step = state.game_session.fixed_time_step,
		is_server = state.game_session:is_server() == true,
	}
	local parsed = state.difficulty:get_parsed_havoc_data()

	if parsed then
		ctx.havoc_rank = parsed.havoc_rank
		ctx.havoc_theme = parsed.theme
		ctx.havoc_faction = parsed.faction

		local circumstances = {}

		for i = 1, #(parsed.circumstances or {}) do
			circumstances[i] = parsed.circumstances[i]
		end

		ctx.havoc_circumstances = circumstances

		local modifiers = {}

		for i = 1, #(parsed.modifiers or {}) do
			local modifier = parsed.modifiers[i]

			modifiers[i] = { name = modifier.name, level = modifier.level }
		end

		ctx.havoc_modifiers = modifiers
	end

	local template = require("scripts/settings/mission/mission_templates")[mission_name]

	if template then
		ctx.level = template.level
		ctx.mission_display = template.mission_name
		ctx.zone_id = template.zone_id
	end

	return ctx
end

local function player_field(player, method)
	if type(player) ~= "table" or not player[method] then
		return nil
	end

	return player[method](player)
end

local function is_the_viewer(player)
	return CAP.is_viewer_player(player)
end

local function player_roster(skip_profiles)
	local out = {}
	local pm = Managers.player

	if not pm then
		return out
	end

	for unique_id, player in pairs(pm:players()) do
		local entry = {
			unique_id = tostring(unique_id),
			name = player:name(),
			slot = player:slot(),
			account_id = player:account_id(),
			is_human = player:is_human_controlled(),
			is_local = is_the_viewer(player),
			archetype = player:archetype_name(),
			breed = player:breed_name(),
		}
		local profile = not skip_profiles and player:profile()

		if profile then
			entry.profile_json = require("scripts/utilities/profile_utils").pack_profile(profile)
		end

		out[#out + 1] = entry
	end

	table.sort(out, function(a, b)
		return (a.slot or 99) < (b.slot or 99)
	end)

	return out
end

REC.roster = {}
REC.roster_by_uid = {}
REC.roster_present = {}
REC.squad_ring = {}
REC.squad_ring_size = 8
REC.squad_lag = 5

function REC.note_squad(t, players)
	local ring = REC.squad_ring

	ring[#ring + 1] = { t = t, players = players }

	while #ring > REC.squad_ring_size do
		table.remove(ring, 1)
	end
end

function REC.squad_at_end(now)
	local ring = REC.squad_ring
	local chosen = nil

	for i = 1, #ring do
		if ring[i].t <= now - REC.squad_lag then
			chosen = ring[i]
		end
	end

	chosen = chosen or ring[1]

	return chosen and chosen.players or nil
end

local function profile_utils()
	REC.profile_utils = REC.profile_utils or require("scripts/utilities/profile_utils")

	return REC.profile_utils
end

function REC.add_roster_entry(w, uid, player)
	local entry = {
		uid = uid,
		name = player_field(player, "name"),
		slot = player_field(player, "slot"),
		archetype = player_field(player, "archetype_name"),
		breed = player_field(player, "breed_name"),
		is_human = player_field(player, "is_human_controlled"),
		is_local = is_the_viewer(player),
		account_id = player_field(player, "account_id"),
	}

	if w then
		local json = nil
		local header = REC.meta and REC.meta.players

		if header then
			for i = 1, #header do
				if header[i].unique_id == uid then
					json = header[i].profile_json

					break
				end
			end
		end

		if not json then
			local profile = player_field(player, "profile")

			if profile then
				json = profile_utils().pack_profile(profile)
			end
		end

		entry.chunks = W.profile_chunks(w, json)
	end

	local index = #REC.roster + 1

	REC.roster[index] = entry
	REC.roster_by_uid[uid] = index
	REC.roster_present[index] = true

	if w then
		REC.emit_roster_entry(w, index)
	end

	return index
end

function REC.emit_roster_entry(w, index)
	local entry = REC.roster[index]

	if not entry then
		return
	end

	local flags = 0

	if entry.is_local then
		flags = flags + C.ROSTER_FLAG.LOCAL
	end

	if entry.is_human ~= false then
		flags = flags + C.ROSTER_FLAG.HUMAN
	end

	W.player_info(w, index, entry.slot or 0, flags,
		W.strid(w, STRK.MISC, entry.name),
		W.strid(w, STRK.MISC, entry.archetype),
		W.strid(w, STRK.MISC, entry.breed),
		W.strid(w, STRK.MISC, entry.uid),
		entry.chunks)

	if entry.account_id then
		W.player_account(w, index, W.strid(w, STRK.MISC, entry.account_id))
	end
end

function REC.emit_roster_all(w)
	for index = 1, #REC.roster do
		REC.emit_roster_entry(w, index)
	end
end

function REC.roster_index_for(w, player)
	if not player then
		return nil
	end

	local uid = player_field(player, "unique_id")

	if uid == nil then
		return nil
	end

	uid = tostring(uid)

	local index = REC.roster_by_uid[uid]

	if index then
		return index
	end

	return REC.add_roster_entry(w, uid, player)
end

function REC.bind_player_entity(w, ent, player)
	local index = REC.roster_index_for(w, player)

	if not index then
		return
	end

	ent.roster_index = index
	REC.roster_present[index] = true
	CAP.player_roster[ent.eid] = index

	W.roster(w, C.ROSTER_OP.BIND, index, ent.eid)
end

REC.own_progression = mod:persistent_table("replays_progression")
REC.presence_progression = {}

function REC.pack_progression(progression, havoc_rank)
	if type(progression) ~= "table" then
		return nil
	end

	local level = tonumber(progression.currentLevel)
	local xp = tonumber(progression.currentXp)

	if not level or not xp or level ~= level or xp ~= xp then
		return nil
	end

	return string.format("%d;%d;%d;%d;%d", level, xp, tonumber(progression.currentXpInLevel) or 0,
		tonumber(progression.neededXpForNextLevel) or 0, tonumber(havoc_rank) or 0)
end

function REC.note_progression(character_id, progression)
	if type(character_id) ~= "string" then
		return
	end

	local text = REC.pack_progression(progression, nil)

	if text then
		REC.own_progression[character_id] = text
	end
end

function REC.progression_from_presence(account_id, character_id)
	local managers = rawget(_G, "Managers")
	local presence = managers and managers.presence
	local by_account = presence and rawget(presence, "_presences_by_account_id")
	local entry = type(by_account) == "table" and by_account[account_id]
	local raw = type(entry) == "table" and rawget(entry, "_immaterium_entry")
	local key_values = type(raw) == "table" and raw.key_values
	local profile = type(key_values) == "table" and key_values.character_profile
	local value = type(profile) == "table" and profile.value

	if type(value) ~= "string" or value == "" then
		return nil
	end

	local stamp = profile.hash or #value
	local cached = REC.presence_progression[account_id]

	if not cached or cached.stamp ~= stamp then
		cached = { stamp = stamp }
		REC.presence_progression[account_id] = cached

		local codec = rawget(_G, "cjson")
		local body = codec and codec.decode(value)
		local embedded = type(body) == "table" and body._embedded
		local character = type(body) == "table" and body.character
		local rank = entry:havoc_rank_cadence_high()

		cached.character_id = type(character) == "table" and character.id or nil
		cached.text = REC.pack_progression(type(embedded) == "table" and embedded.progression, rank)
	end

	if cached.character_id == character_id then
		return cached.text
	end

	return nil
end

function REC.progression_of(account_id, character_id)
	local own = REC.own_progression[character_id]

	if own then
		return own
	end

	if account_id then
		return REC.progression_from_presence(account_id, character_id)
	end

	return nil
end

function REC.havoc_ranks_of(account_id)
	local managers = rawget(_G, "Managers")
	local presence = managers and managers.presence

	if not presence or type(account_id) ~= "string" then
		return nil
	end

	local by_account = rawget(presence, "_presences_by_account_id")
	local entry = type(by_account) == "table" and by_account[account_id] or nil

	if not entry then
		local myself = presence:presence_entry_myself()

		if myself and myself:account_id() == account_id then
			entry = myself
		end
	end

	if not entry then
		return nil
	end

	local weekly = tonumber(entry:havoc_rank_cadence_high()) or 0
	local all_time = tonumber(entry:havoc_rank_all_time_high()) or 0

	if weekly <= 0 and all_time <= 0 then
		return nil
	end

	return string.format("%d;%d", weekly, all_time)
end

function REC.player_extras(player, entry, out)
	local character_id = player_field(player, "character_id")

	if not character_id then
		local profile = player_field(player, "profile")

		character_id = profile and profile.character_id
	end

	out.character_id = type(character_id) == "string" and character_id or nil

	local account_id = entry.account_id

	if account_id then
		local info = Managers.data_service.social:get_player_info_by_account_id(account_id)
		local platform = info:platform()
		local platform_user_id = info:platform_user_id()

		if type(platform) == "string" and platform ~= "" and platform ~= "Unknown" then
			out.platform = platform
		end

		if type(platform_user_id) == "string" and platform_user_id ~= "" then
			out.platform_user_id = platform_user_id
		end

		local display_name = info:user_display_name()

		if REC.usable_account_name(display_name) then
			out.account_name = display_name
		end

		out.havoc = REC.havoc_ranks_of(account_id)
	end

	if out.character_id then
		out.progression = REC.progression_of(account_id, out.character_id)
	end

	return out
end

REC.extra_keys = { "character_id", "platform", "platform_user_id", "account_name", "havoc", "progression" }

function REC.mod_list()
	local list = {}
	local dmf = get_mod("DMF")
	local mods = dmf and rawget(dmf, "mods")

	if type(mods) ~= "table" then
		return list
	end

	for name, other in pairs(mods) do
		if type(name) == "string" and type(other) == "table" then
			if other:is_enabled() ~= false then
				local version = rawget(other, "version")

				list[name] = (type(version) == "string" or type(version) == "number") and tostring(version) or true
			end
		end
	end

	return list
end

function REC.usable_account_name(name)
	return type(name) == "string" and name ~= "" and name ~= "N/A" and not string.find(name, "[unknown]", 1, true)
end
REC.extras_scratch = {}

function REC.emit_roster_extras(w, index, player)
	local entry = REC.roster[index]

	if not entry or not player then
		return
	end

	local out = REC.extras_scratch

	for k in pairs(out) do
		out[k] = nil
	end

	REC.player_extras(player, entry, out)

	for i = 1, #REC.extra_keys do
		local key = REC.extra_keys[i]
		local value = out[key]

		if value then
			W.player_extra(w, index, W.strid(w, STRK.MISC, key), W.strid(w, STRK.MISC, value))
		end
	end
end

function REC.scan_roster(w)
	local pm = Managers.player

	if not pm then
		return
	end

	local seen = {}

	for _, player in pairs(pm:players()) do
		local index = REC.roster_index_for(w, player)

		if index then
			seen[index] = true

			local entry = REC.roster[index]
			local slot = player_field(player, "slot")

			if slot then
				entry.slot = slot
			end

			if not REC.roster_present[index] then
				REC.roster_present[index] = true

				REC.emit_roster_entry(w, index)
			end

			REC.emit_roster_extras(w, index, player)
		end
	end

	for index in pairs(REC.roster_present) do
		if not seen[index] then
			REC.roster_present[index] = nil

			W.roster(w, C.ROSTER_OP.LEAVE, index, REC.roster[index].slot or C.INVALID_ID)
		end
	end
end

local function build_filename(ctx)
	local stamp = FS.date("%Y-%m-%d_%H%M%S", FS.time())
	local name = ctx and ctx.mission_name or "unknown"

	name = string.gsub(name, "[^%w_%-]", "")

	return stamp .. "_" .. name .. "." .. C.DEMO_EXT
end

function REC.configure(options)
	cfg.record_types[ETYPE.MINION] = options.record_minions ~= false
	cfg.record_types[ETYPE.PLAYER] = true
	cfg.record_types[ETYPE.PLAYER_LOCAL] = true
	cfg.record_types[ETYPE.COMPANION] = options.record_minions ~= false
	cfg.record_types[ETYPE.PROJECTILE] = options.record_projectiles ~= false
	cfg.record_types[ETYPE.PROP] = options.record_props == true
	cfg.record_types[ETYPE.PICKUP] = options.record_props == true
	cfg.record_anim_vars = options.record_anim_vars ~= false

	REC.record_sound = options.record_sound ~= false
	REC.record_vfx = options.record_vfx ~= false
	REC.record_events = options.record_events ~= false
	REC.sample_period = 1 / C.FALLBACK_SAMPLE_RATE
	REC.anim_var_divisor = math.max(1, options.anim_var_divisor or 1)
	REC.keyframe_period = math.max(1, options.keyframe_period or C.KEYFRAME_INTERVAL_S)
	REC.dir = options.dir
end

function REC.can_record()
	if not FS.available or not mod.rec.buffer then
		return false, "io_unavailable"
	end

	local state = Managers.state

	if not state or not state.game_mode or not state.mission or not state.unit_spawner then
		return false, "not_in_mission"
	end

	local game_mode_name = state.game_mode:game_mode_name()

	if game_mode_name == "hub" or game_mode_name == "prologue_hub" then
		return false, "in_hub"
	end

	return true
end

function REC.start(reason)
	if REC.active then
		return false, "already_recording"
	end

	if REC.held then
		REC.finish_held(nil)
	end

	local ok, why = REC.can_record()

	if not ok then
		return false, why
	end

	local ctx = mission_context()

	if not ctx then
		return false, "no_mission_context"
	end

	REC.hosting = ctx.is_server == true

	local dir = REC.dir

	if not dir or dir == "" then
		return false, "no_directory"
	end

	if not FS.make_dir_recursive(dir) then
		return false, "directory_failed"
	end

	CAP.reset()
	H.clear_first_person_units()

	local meta = {
		mod_version = mod.version,
		format_version = C.FORMAT_VERSION,
		capture_version = C.CAPTURE_VERSION,
		recorded_at = FS.time(),
		recorded_at_str = FS.date("%Y-%m-%d %H:%M:%S", FS.time()),
		game_build = rawget(_G, "BUILD_IDENTIFIER"),
		start_reason = reason,
		sample_rate = 1 / REC.sample_period,
		keyframe_period = REC.keyframe_period,
		pos_scale = C.POS_SCALE,
		angle_scale = C.ANGLE_SCALE,
		mission = ctx,
		players = player_roster(),
		mods = REC.mod_list(),
		recorded_sound = REC.record_sound,
		recorded_vfx = REC.record_vfx,
		recorded_events = REC.record_events,
		start_snapshot = true,
	}

	REC.roster = {}
	REC.roster_by_uid = {}
	REC.roster_present = {}
	REC.squad_ring = {}
	REC.hazards = {}
	REC.clouds = {}
	REC.scan_glows = {}
	REC.scan_glow_dirty = {}
	REC.links = {}
	REC.particle_vars = {}
	REC.particle_vars_n = 0
	REC.particle_materials = {}
	REC.particle_materials_n = 0
	REC.pieces = {}
	REC.piece_looks = {}
	REC.music_values = {}
	REC.anim_speeds = {}
	REC.entity_lights = setmetatable({}, { __mode = "k" })
	REC.tick = 0
	REC.accum = 0
	REC.since_keyframe = 0
	REC.frames_written = 0
	REC.stop_reason = nil
	REC.started_at = FS.time()
	REC.tick_of_anim_var = 0
	REC.current_is_keyframe = true
	REC.effective_period = REC.sample_period

	local step = ctx.fixed_time_step

	if type(step) == "number" and step > 0 then
		REC.effective_period = step
	end

	meta.sample_rate = 1 / REC.effective_period
	meta.requested_sample_rate = 1 / REC.sample_period

	local filename = build_filename(ctx)
	local path = FS.join(dir, filename)
	local w, err = W.open(path, meta)

	if not w then
		return false, err or "open_failed"
	end

	w.describe_level_object = REC.describe_level_object

	REC.w = w
	REC.path = path
	REC.filename = filename
	REC.meta = meta

	REC.level_anims = 0
	REC.animated_levels = {}
	REC.platforms_watched = false
	REC.simple_anim_state = {}
	REC.simple_anim_n = 0

	D.reset()

	H.set_recorder(REC)
	H.arm()

	W.begin_frame(w, 0, true)

	REC.snd_dressing = {}
	REC.active = true
	REC.fp_registered = false

	REC.listen_for_bosses(true)

	REC.initial_census = CAP.census()

	CAP.player_bind_fn = REC.bind_player_entity
	CAP.roster_restate_fn = REC.emit_roster_all
	CAP.entity_spawn_fn = REC.on_entity_spawn
	CAP.seed_restate_fn = REC.write_minion_seed
	CAP.minion_after_spawn_fn = REC.minion_after_spawn

	REC.scan_roster(w)
	CAP.drain_pending(w, cfg)
	REC.flush_preroll()

	REC.refresh_first_person()

	return true, filename
end

local function register_unit_map(map, eid)
	if type(map) ~= "table" then
		return
	end

	for key, value in pairs(map) do
		if type(key) == "userdata" then
			H.register_sound_unit(key, eid)
		end

		if type(value) == "userdata" then
			H.register_sound_unit(value, eid)
		end
	end
end

REC.pieces = {}
REC.piece_looks = {}

function REC.note_piece(unit, eid, slot_name, first_person, index)
	if type(unit) ~= "userdata" then
		return false
	end

	REC.pieces[unit] = { eid = eid, slot = slot_name, first_person = first_person, index = index }

	return true
end

function REC.note_slot_pieces(eid, slot_name, slot)
	local n = 0

	for pass = 1, 2 do
		local first_person = pass == 1
		local base = first_person and slot.unit_1p or slot.unit_3p
		local map = first_person and slot.attachments_by_unit_1p or slot.attachments_by_unit_3p

		if REC.note_piece(base, eid, slot_name, first_person, 0) then
			n = n + 1

			local list = type(map) == "table" and map[base] or nil

			if type(list) == "table" then
				for i = 1, math.min(#list, 254) do
					if REC.note_piece(list[i], eid, slot_name, first_person, i) then
						n = n + 1
					end
				end
			end
		end
	end

	return n
end

REC.pose_epsilon = 1e-4

function REC.on_particle_link_pose(particle_id, pose)
	if not particle_id or not REC.w or pose == nil then
		return false
	end

	local tx, ty, tz = Vector3.to_elements(Matrix4x4.translation(pose))
	local qx, qy, qz, qw = Quaternion.to_elements(Matrix4x4.rotation(pose))
	local sx, sy, sz = Vector3.to_elements(Matrix4x4.scale(pose))
	local eps = REC.pose_epsilon

	if math.abs(tx) < eps and math.abs(ty) < eps and math.abs(tz) < eps and math.abs(qx) < eps and math.abs(qy) < eps
		and math.abs(qz) < eps and math.abs(math.abs(qw) - 1) < eps and math.abs(sx - 1) < eps and math.abs(sy - 1) < eps
		and math.abs(sz - 1) < eps then
		return false
	end

	W.particle_link_pose(REC.w, particle_id, tx, ty, tz, qx, qy, qz, qw, sx, sy, sz)

	return true
end

function REC.on_particle_piece(particle_id, piece, node)
	if not particle_id or type(piece) ~= "table" or not REC.w then
		return false
	end

	local w = REC.w

	W.particle_piece(w, particle_id, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0,
		piece.index, type(node) == "number" and node or 1)

	return true
end

function REC.remember_piece_look(unit, key, look)
	local looks = REC.piece_looks[unit]

	if not looks then
		looks = {}
		REC.piece_looks[unit] = looks
	end

	looks[key] = look
end

function REC.piece_look_unchanged(unit, key, look)
	local looks = REC.piece_looks[unit]
	local held = looks and looks[key]

	if not held or held.kind ~= look.kind then
		return false
	end

	if held.on ~= look.on or held.value ~= look.value or held.recursive ~= look.recursive or held.x ~= look.x or held.y ~= look.y
		or held.a ~= look.a then
		return false
	end

	return true
end

function REC.world_time_of(unit)
	return World.time(Unit.world(unit))
end

function REC.write_piece_visibility(w, piece, group, on)
	W.piece_visibility(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0,
		piece.index, W.strid(w, STRK.MISC, group), on)
end

function REC.write_piece_material(w, piece, look, now)
	local flags = piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0
	local value = look.value

	if look.time_at then
		flags = flags + C.PIECE_FLAG.TIME
		value = now and math.max(now - look.time_at, 0) or 0
	end

	W.piece_material(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), flags, piece.index, W.strid(w, STRK.MATERIAL, look.slot),
		W.strid(w, STRK.MATERIAL, look.variable), value)
end

function REC.on_piece_visibility(unit, piece, group, visible)
	if type(piece) ~= "table" or piece.index == C.PIECE_RIG or type(group) ~= "string" or group == "" or not REC.w then
		return false
	end

	local on = visible and true or false
	local key = "v" .. group
	local look = { kind = "v", group = group, on = on }

	if REC.piece_look_unchanged(unit, key, look) then
		return true
	end

	REC.write_piece_visibility(REC.w, piece, group, on)
	REC.remember_piece_look(unit, key, look)

	return true
end

function REC.on_piece_material(unit, piece, material_slot, variable, value)
	if type(piece) ~= "table" or piece.index == C.PIECE_RIG or not REC.w then
		return false
	end

	if type(material_slot) ~= "string" or material_slot == "" or type(variable) ~= "string" or variable == "" then
		return false
	end

	if type(value) ~= "number" or value ~= value then
		return false
	end

	local now = REC.world_time_of(unit)
	local is_time = now ~= nil and math.abs(value - now) < 0.001
	local look = { kind = "m", slot = material_slot, variable = variable, value = value, time_at = is_time and now or nil }
	local key = "m" .. material_slot .. "|" .. variable

	if REC.piece_look_unchanged(unit, key, look) then
		return true
	end

	REC.write_piece_material(REC.w, piece, look, now)
	REC.remember_piece_look(unit, key, look)

	return true
end

function REC.write_piece_materials(w, piece, look)
	W.piece_materials(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0,
		piece.index, W.strid(w, STRK.MATERIAL, look.variable), look.value, look.recursive)
end

function REC.write_piece_vector2(w, piece, look)
	W.piece_vector2(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0,
		piece.index, W.strid(w, STRK.MATERIAL, look.slot), W.strid(w, STRK.MATERIAL, look.variable), look.x, look.y)
end

function REC.on_piece_materials(unit, piece, variable, value, recursive)
	if type(piece) ~= "table" or piece.index == C.PIECE_RIG or not REC.w then
		return false
	end

	if type(variable) ~= "string" or variable == "" or type(value) ~= "number" or value ~= value then
		return false
	end

	local look = { kind = "p", variable = variable, value = value, recursive = recursive and true or false }
	local key = "p" .. variable

	if REC.piece_look_unchanged(unit, key, look) then
		return true
	end

	REC.write_piece_materials(REC.w, piece, look)
	REC.remember_piece_look(unit, key, look)

	return true
end

function REC.on_piece_vector2(unit, piece, material_slot, variable, vector)
	if type(piece) ~= "table" or piece.index == C.PIECE_RIG or not REC.w then
		return false
	end

	if type(material_slot) ~= "string" or material_slot == "" or type(variable) ~= "string" or variable == "" then
		return false
	end

	local x, y = vector.x, vector.y

	if x ~= x or y ~= y then
		return false
	end

	local look = { kind = "2", slot = material_slot, variable = variable, x = x, y = y }
	local key = "2" .. material_slot .. "|" .. variable

	if REC.piece_look_unchanged(unit, key, look) then
		return true
	end

	REC.write_piece_vector2(REC.w, piece, look)
	REC.remember_piece_look(unit, key, look)

	return true
end

function REC.gameplay_now()
	local time = Managers.time

	if not time:has_timer("gameplay") then
		return nil
	end

	return time:time("gameplay")
end

function REC.on_decal(name, position, rotation, normal, extents, hit_actor, hit_unit)
	if not REC.w or type(name) ~= "string" or name == "" then
		return false
	end

	local qx, qy, qz, qw = Quaternion.to_elements(rotation)
	local px, py, pz = position.x, position.y, position.z
	local nx, ny, nz = normal.x, normal.y, normal.z
	local ex, ey, ez = extents.x, extents.y, extents.z
	local eid, actor_index = C.INVALID_ID, 0
	local ent = hit_unit and CAP.by_unit[hit_unit]

	if ent and hit_actor then
		for i = 1, math.min(Unit.num_actors(hit_unit), 255) do
			if Unit.actor(hit_unit, i) == hit_actor then
				actor_index = i

				break
			end
		end

		if actor_index > 0 then
			eid = ent.eid
		end
	end

	W.decal(REC.w, W.strid(REC.w, STRK.PARTICLE, name), px, py, pz, qx, qy, qz, qw, nx, ny, nz, ex, ey, ez, eid, actor_index)

	return true
end

REC.preroll_armed = false
REC.preroll_hosting = false
REC.preroll_cap = 4000
REC.preroll = { map = {}, seq = 0, count = 0 }

function REC.preroll_arm(on)
	REC.preroll = { map = {}, seq = 0, count = 0 }
	REC.preroll_armed = on == true
	REC.preroll_hosting = false

	if REC.preroll_armed then
		REC.preroll_hosting = Managers.state.game_session:is_server() == true
	end
end

function REC.preroll_add(kind, group, rkey, entry)
	if not REC.preroll_armed or group == nil then
		return false
	end

	local p = REC.preroll
	local key = tostring(group) .. "#" .. tostring(rkey)

	if p.map[key] == nil then
		if p.count >= REC.preroll_cap then
			return false
		end

		p.count = p.count + 1
	end

	p.seq = p.seq + 1
	entry.kind = kind
	entry.seq = p.seq
	entry.at = REC.gameplay_now()
	p.map[key] = entry

	return true
end

function REC.preroll_level_msg(index, n, ...)
	local LS = mod.rec.levelstate
	local args = { ... }

	if not (LS and LS.msg_group) then
		return false
	end

	local group, rkey, class = LS.msg_group(index, args)

	return REC.preroll_add("level_msg", group, rkey, { index = index, n = n, args = args, class = class })
end

REC.preroll_writers = {
	level_msg = function(entry, now)
		local args = entry.args
		local spec = C.LEVEL_MSG[entry.index]
		local LS = mod.rec.levelstate

		if spec and spec[2] == "rpc_flow_state_story_played" and LS and type(entry.at) == "number" and type(now) == "number" then
			args[2] = LS.story_time(args[2], now - entry.at)
		end

		return REC.on_level_msg(entry.index, unpack(args, 1, entry.n))
	end,
	door = function(entry)
		return REC.on_door(entry.level_index, entry.state_id, false)
	end,
	interact = function(entry)
		return REC.on_interact(entry.op, entry.unit_id, entry.is_level_unit, entry.value)
	end,
	level_flow = function(entry)
		return REC.on_level_flow(entry.manager, entry.level_id, entry.flow_event_id)
	end,
	hazard = function(entry)
		return REC.on_hazard(entry.unit, entry.hazard_kind, entry.value)
	end,
}

function REC.flush_preroll()
	local p = REC.preroll
	local list = {}

	REC.preroll_armed = false
	REC.preroll = { map = {}, seq = 0, count = 0 }

	for _, entry in pairs(p.map) do
		list[#list + 1] = entry
	end

	table.sort(list, function(a, b)
		return a.seq < b.seq
	end)

	local now = REC.gameplay_now()
	local written = 0

	for i = 1, #list do
		local entry = list[i]
		local writer = REC.preroll_writers[entry.kind]

		if writer then
			writer(entry, now)

			written = written + 1
		end
	end

	return written
end

function REC.on_level_msg(index, ...)
	local spec = C.LEVEL_MSG[index]

	if not spec or not (REC.w or REC.preroll_armed) then
		return false
	end

	local n = select("#", ...)

	if n > 255 then
		return false
	end

	if spec.level_flag and select(spec.level_flag, ...) ~= true then
		return false
	end

	if spec.game_flag and select(spec.game_flag, ...) ~= false then
		return false
	end

	for i = 1, n do
		if not W.arg_supported((select(i, ...))) then
			return false
		end
	end

	if not REC.w then
		return REC.preroll_level_msg(index, n, ...)
	end

	if spec.frame_arg then
		local args = { ... }
		local frame = args[spec.frame_arg]
		local step = REC.fixed_step()

		if type(frame) ~= "number" or not step then
			return false
		end

		args[spec.frame_arg] = frame - math.floor((REC.gameplay_now() or 0) / step + 0.5)

		W.level_msg(REC.w, index, n, unpack(args, 1, n))
	else
		W.level_msg(REC.w, index, n, ...)
	end

	return true
end

REC.music_values = {}

function REC.fixed_step()
	return Managers.state.game_session.fixed_time_step
end

function REC.minigame_use_of(unit)
	local state = ScriptUnit.extension(unit, "unit_data_system"):read_component("minigame_character_state")
	local index = state.interface_level_unit_id

	if not state.interface_is_level_unit or index == NetworkConstants.invalid_level_unit_id then
		return nil, 0
	end

	local interface = Managers.state.unit_spawner:unit(index, true)
	local extension = interface and ScriptUnit.has_extension(interface, "minigame_system")
	local minigame = extension and extension:minigame()
	local value = minigame and type(minigame.progression) == "function" and minigame:progression()

	if type(value) == "number" and value == value then
		return index, value
	end

	return index, 0
end

function REC.sample_minigames(w, is_keyframe)
	local players = CAP.player_list

	for i = 1, CAP.sampled_players do
		local ent = players[i]

		if Unit.alive(ent.unit) then
			local index, progression = REC.minigame_use_of(ent.unit)
			local held = ent.minigame_use

			if index ~= (held and held.index) or (index and math.abs(progression - held.progression) > 0.005) then
				ent.minigame_use = index and { index = index, progression = progression } or nil

				W.minigame(w, ent.eid, index or (held and held.index) or 0, index ~= nil, progression)
			elseif is_keyframe and index then
				W.minigame(w, ent.eid, index, true, held.progression)
			end
		end
	end
end

function REC.on_music_state(group, state)
	if not REC.w or type(group) ~= "string" or type(state) ~= "string" then
		return false
	end

	local w = REC.w

	W.music(w, C.MUSIC_KIND.STATE, W.strid(w, STRK.MISC, group), W.strid(w, STRK.MISC, state))
	REC.music_values[group] = state

	return true
end

local function popup_part(value)
	return type(value) == "string" and value or ""
end

function REC.on_objective_popup(title, subtitle, sound, style)
	if not REC.w then
		return false
	end

	local w = REC.w
	local text = popup_part(title) .. "|" .. popup_part(subtitle) .. "|" .. popup_part(sound) .. "|" .. popup_part(style)

	W.game_event(w, C.GEV.POPUP, 0, 0, 0, W.strid(w, STRK.MISC, text))

	return true
end

function REC.on_music_parameter(name, value)
	if not REC.w or type(value) ~= "number" or value ~= value then
		return false
	end

	local held = REC.music_values[name]

	if type(held) == "number" and math.abs(held - value) < 0.01 then
		return false
	end

	REC.music_values[name] = value

	W.music(REC.w, C.MUSIC_KIND.PARAMETER, W.strid(REC.w, STRK.MISC, name), value)

	return true
end

function REC.music_census(w)
	for name, value in pairs(REC.music_values) do
		if type(value) == "number" then
			W.music(w, C.MUSIC_KIND.PARAMETER, W.strid(w, STRK.MISC, name), value)
		else
			W.music(w, C.MUSIC_KIND.STATE, W.strid(w, STRK.MISC, name), W.strid(w, STRK.MISC, value))
		end
	end
end

function REC.sample_moods(w, is_keyframe)
	local now = REC.gameplay_now() or 0
	local players = CAP.player_list

	for i = 1, CAP.sampled_players do
		local ent = players[i]

		if Unit.alive(ent.unit) then
			local extension = ScriptUnit.has_extension(ent.unit, "mood_system")
			local moods = extension and rawget(extension, "_moods_data")

			if type(moods) == "table" then
				local held = ent.moods

				if not held then
					held = {}
					ent.moods = held
				end

				for mood_type, data in pairs(moods) do
					local status = type(data) == "table" and C.MOOD_STATUS[data.status] or 0

					if status and (held[mood_type] or 0) ~= status then
						held[mood_type] = status

						W.mood(w, ent.eid, W.strid(w, STRK.MISC, mood_type), status, 0)
					elseif is_keyframe and status and status ~= 0 then
						local since = status == C.MOOD_STATUS.active and data.entered_t or data.removed_t
						local age = type(since) == "number" and since < math.huge and math.max(now - since, 0) or 0

						W.mood(w, ent.eid, W.strid(w, STRK.MISC, mood_type), status, age)
					end
				end
			end
		end
	end
end

function REC.minion_seed_of(unit, breed)
	local session = Managers.state.game_session:game_session()
	local go = Managers.state.unit_spawner:game_object_id(unit)

	if not session or not go or not GameSession.has_game_object_field(session, go, "random_seed") then
		return nil
	end

	local seed = GameSession.game_object_field(session, go, "random_seed")
	local template = nil

	if GameSession.has_game_object_field(session, go, "minion_attack_selection_template_id") then
		local id = GameSession.game_object_field(session, go, "minion_attack_selection_template_id")

		template = NetworkLookup.minion_attack_selection_template_names[id]
	end

	local game_mode = Managers.state.game_mode:game_mode()
	local zone = Managers.state.mission:mission().zone_id

	if breed.has_havoc_inventory_override and (game_mode:extension("havoc") or Managers.state.mutator:mutator("mutator_enable_twin_havoc_inventory")) then
		zone = breed.has_havoc_inventory_override
	end

	if game_mode:name() == "expedition" then
		zone = "dust"
	end

	if type(seed) ~= "number" then
		return nil
	end

	return { seed = seed, template = type(template) == "string" and template or nil, zone = type(zone) == "string" and zone or nil }
end

REC.havoc_filters = {
	{ 20, "havoc_1_20" },
	{ 30, "havoc_21_30" },
	{ math.huge, "havoc_31_40" },
}

function REC.difficulty_filter_key(challenge, resistance, havoc_rank, levels)
	if type(havoc_rank) == "number" and havoc_rank > 0 then
		for i = 1, #REC.havoc_filters do
			if havoc_rank <= REC.havoc_filters[i][1] then
				return REC.havoc_filters[i][2]
			end
		end
	end

	local closest = nil

	for i = 1, #(levels or {}) do
		local level = levels[i]

		if type(level) == "table" and level.challenge == challenge and type(level.name) == "string" then
			if level.resistance == resistance then
				return level.name
			end

			closest = closest or level.name
		end
	end

	return closest
end

function REC.current_difficulty_filter_key()
	local difficulty = Managers.state.difficulty
	local havoc = difficulty:get_parsed_havoc_data()
	local rank = type(havoc) == "table" and tonumber(havoc.havoc_rank) or nil
	local danger = require("scripts/settings/difficulty/danger_settings")

	return REC.difficulty_filter_key(difficulty:get_initial_challenge(), difficulty:get_initial_resistance(), rank, rawget(danger, "danger_levels"))
end

REC.filter_options = {
	choice = "difficulty_filter",
	toggle = "difficulty_filter_disabled",
	store = "difficulty_filter_settings",
}

REC.retired_filter_options = {
	"filter_uprising",
	"filter_malice",
	"filter_heresy",
	"filter_damnation",
	"filter_auric",
	"filter_havoc_1_20",
	"filter_havoc_21_30",
	"filter_havoc_31_40",
}

function REC.filter_store()
	local stored = mod:get(REC.filter_options.store)

	return type(stored) == "table" and stored or {}
end

function REC.filter_disabled(key)
	return type(key) == "string" and REC.filter_store()[key] == true
end

function REC.filter_show_choice()
	mod:set(REC.filter_options.toggle, REC.filter_disabled(mod:get(REC.filter_options.choice)), false)
end

function REC.filter_store_toggle()
	local key = mod:get(REC.filter_options.choice)

	if type(key) ~= "string" then
		return false
	end

	local stored = REC.filter_store()

	stored[key] = mod:get(REC.filter_options.toggle) == true or nil
	mod:set(REC.filter_options.store, stored, false)

	return true
end

function REC.filter_setting_changed(setting_id)
	if setting_id == REC.filter_options.choice then
		REC.filter_show_choice()
	elseif setting_id == REC.filter_options.toggle then
		REC.filter_store_toggle()
	end
end

function REC.retire_filter_options()
	local cleared = 0

	for i = 1, #REC.retired_filter_options do
		local id = REC.retired_filter_options[i]

		if mod:get(id) ~= nil then
			mod:set(id, nil, false)

			cleared = cleared + 1
		end
	end

	return cleared
end

function REC.write_minion_seed(w, ent)
	local held = ent.minion_seed

	if held then
		W.minion_seed(w, ent.eid, held.seed, W.strid(w, STRK.MISC, held.template), W.strid(w, STRK.MISC, held.zone))
	end
end

REC.entity_lights = setmetatable({}, { __mode = "k" })

function REC.note_entity_lights(unit, eid)
	local n = Unit.num_lights(unit)

	for i = 1, math.min(n, 255) do
		local light = Unit.light(unit, i)

		if light then
			local owner = REC.entity_lights[light]

			if eid and owner and owner.eid == nil and owner.unit == unit and owner.index == i then
				owner.eid = eid
				owner.unit = nil

				for kind, v in pairs(owner.values) do
					REC.write_light(REC.w, owner, kind, v[1], v[2], v[3])
				end
			else
				REC.entity_lights[light] = { eid = eid, unit = eid == nil and unit or nil, index = i, values = {} }
			end
		end
	end

	return n
end

function REC.note_minion_pieces(unit, eid)
	local extension = ScriptUnit.has_extension(unit, "visual_loadout_system")
	local slots = extension and rawget(extension, "_slots")
	local n = 0

	if type(slots) ~= "table" then
		return 0
	end

	for slot_name, entry in pairs(slots) do
		if type(entry) == "table" and type(slot_name) == "string" and REC.note_piece(entry.unit, eid, slot_name, false, 0) then
			n = n + 1

			REC.note_piece_lights(entry.unit)

			local list = entry.attachments

			if type(list) == "table" then
				for i = 1, math.min(#list, 254) do
					if REC.note_piece(list[i], eid, slot_name, false, i) then
						n = n + 1

						REC.note_piece_lights(list[i])
					end
				end
			end
		end
	end

	return n
end

function REC.note_piece_lights(unit)
	local piece = REC.pieces[unit]

	if not piece then
		return 0
	end

	local n = Unit.num_lights(unit)

	for i = 1, math.min(n, 255) do
		local light = Unit.light(unit, i)

		if light then
			REC.entity_lights[light] = { eid = piece.eid, piece = piece, piece_unit = unit, index = i, values = {} }
		end
	end

	return n
end

function REC.on_entity_spawn(w, ent, unit, breed)
	if ent.etype == ETYPE.MINION and breed then
		ent.minion_seed = REC.minion_seed_of(unit, breed)

		REC.write_minion_seed(w, ent)
		REC.note_minion_pieces(unit, ent.eid)
	end

	REC.note_entity_lights(unit, ent.eid)
	REC.note_cloud(ent, unit)

	if H and H.forget_speed_watch then
		H.forget_speed_watch(unit)
	end
end

REC.clouds = {}
REC.cloud_slack = 5

function REC.note_cloud(ent, unit)
	if ent.etype ~= ETYPE.PROP or not ScriptUnit.has_extension(unit, "smoke_fog_system") then
		return false
	end

	ent.cloud = true
	REC.clouds[ent.eid] = ent

	return true
end

function REC.cloud_fade_tick(unit)
	local extension = ScriptUnit.has_extension(unit, "smoke_fog_system")
	local now = REC.gameplay_now()

	if not extension or not now then
		return nil
	end

	local remaining = extension:remaining_duration(now)

	if type(remaining) ~= "number" or remaining ~= remaining then
		return nil
	end

	if remaining == math.huge then
		return C.CLOUD_ENDLESS
	end

	local tick = math.floor(REC.tick + remaining / (REC.effective_period or REC.sample_period) + 0.5)

	return math.max(0, math.min(tick, C.CLOUD_ENDLESS - 1))
end

function REC.cloud_census(w, is_keyframe)
	local entities = CAP.entities
	local n = 0

	for eid, ent in pairs(REC.clouds) do
		if entities[eid] ~= ent or not Unit.alive(ent.unit) then
			REC.clouds[eid] = nil
		else
			local tick = REC.cloud_fade_tick(ent.unit)

			if tick and (is_keyframe or ent.cloud_tick == nil or math.abs(tick - ent.cloud_tick) > REC.cloud_slack) then
				ent.cloud_tick = tick

				W.cloud(w, eid, tick)

				n = n + 1
			end
		end
	end

	return n
end

function REC.on_entity_flow(ent, event)
	if not REC.w or type(event) ~= "string" or event == "" or ent.etype == ETYPE.PLAYER_LOCAL then
		return false
	end

	if ent.cloud then
		return false
	end

	local now = REC.tick * (REC.effective_period or 0)

	if ent.last_flow == event and ent.last_flow_t and now - ent.last_flow_t < 0.5 then
		return false
	end

	ent.last_flow, ent.last_flow_t = event, now

	W.entity_flow(REC.w, ent.eid, W.strid(REC.w, STRK.FLOW, event))

	return true
end

function REC.on_entity_light(owner, kind, a, b, c)
	if not REC.w or type(owner) ~= "table" then
		return false
	end

	local values = owner.values
	local held = values[kind]

	if held and held[1] == a and held[2] == b and held[3] == c then
		return false
	end

	values[kind] = { a, b, c }

	if not owner.eid then
		return false
	end

	REC.write_light(REC.w, owner, kind, a, b, c)

	return true
end

function REC.write_light(w, owner, kind, a, b, c)
	local piece = owner.piece

	if piece then
		W.piece_light(w, owner.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0, piece.index, owner.index, kind, a, b, c)
	else
		W.entity_light(w, owner.eid, owner.index, kind, a, b, c)
	end
end

function REC.restate_lights(w)
	local lights = REC.entity_lights
	local entities = CAP.entities

	for light, owner in pairs(lights) do
		local eid = owner.eid

		if eid then
			local ent = entities[eid]

			if not ent or not Unit.alive(ent.unit) or owner.piece_unit and not Unit.alive(owner.piece_unit) then
				lights[light] = nil
			else
				for kind, v in pairs(owner.values) do
					REC.write_light(w, owner, kind, v[1], v[2], v[3])
				end
			end
		elseif not Unit.alive(owner.unit) then
			lights[light] = nil
		end
	end
end

function REC.on_piece_vector(unit, piece, kind, material_slot, variable, vector, recursive)
	if type(piece) ~= "table" or piece.index == C.PIECE_RIG or not REC.w then
		return false
	end

	if type(variable) ~= "string" or variable == "" or variable == "outline_color" then
		return false
	end

	if kind == C.PIECE_VECTOR_KIND.SINGLE3 and (type(material_slot) ~= "string" or material_slot == "") then
		return false
	end

	local x, y, z = vector.x, vector.y, 0

	if kind ~= C.PIECE_VECTOR_KIND.ALL2 then
		z = vector.z
	end

	local key = "w" .. kind .. (material_slot or "") .. "|" .. variable
	local look = { kind = "w", vector_kind = kind, slot = material_slot, variable = variable, x = x, y = y, value = z, recursive = recursive and true or false }

	if REC.piece_look_unchanged(unit, key, look) then
		return true
	end

	REC.write_piece_vector(REC.w, piece, look)
	REC.remember_piece_look(unit, key, look)

	return true
end

function REC.write_piece_vector(w, piece, look)
	W.piece_vector(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0, piece.index,
		look.vector_kind, W.strid(w, STRK.MATERIAL, look.slot), W.strid(w, STRK.MATERIAL, look.variable), look.x, look.y, look.value, look.recursive)
end

function REC.on_piece_vector4(unit, piece, variable, vector, recursive)
	if type(piece) ~= "table" or piece.index == C.PIECE_RIG or not REC.w then
		return false
	end

	local owner = CAP.entities[piece.eid]

	if not owner or owner.etype ~= ETYPE.MINION then
		return false
	end

	if type(variable) ~= "string" or variable == "" or Script.type_name(vector) ~= "Vector4" then
		return false
	end

	local x, y, z, a = Quaternion.to_elements(vector)

	if x ~= x or y ~= y or z ~= z or a ~= a then
		return false
	end

	local key = "4|" .. variable
	local look = { kind = "4", variable = variable, x = x, y = y, value = z, a = a, recursive = recursive and true or false }

	if REC.piece_look_unchanged(unit, key, look) then
		return true
	end

	REC.write_piece_vector4(REC.w, piece, look)
	REC.remember_piece_look(unit, key, look)

	return true
end

function REC.write_piece_vector4(w, piece, look)
	W.piece_vector4(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0, piece.index,
		W.strid(w, STRK.MATERIAL, look.variable), look.x, look.y, look.value, look.a, look.recursive)
end

function REC.piece_census(w)
	local n = 0

	for unit, looks in pairs(REC.piece_looks) do
		local piece = REC.pieces[unit]

		if piece and Unit.alive(unit) then
			local now = nil

			for _, look in pairs(looks) do
				if look.kind == "v" then
					REC.write_piece_visibility(w, piece, look.group, look.on)
				elseif look.kind == "p" then
					REC.write_piece_materials(w, piece, look)
				elseif look.kind == "2" then
					REC.write_piece_vector2(w, piece, look)
				elseif look.kind == "w" then
					REC.write_piece_vector(w, piece, look)
				elseif look.kind == "4" then
					REC.write_piece_vector4(w, piece, look)
				else
					if look.time_at and not now then
						now = REC.world_time_of(unit)
					end

					REC.write_piece_material(w, piece, look, now)
				end

				n = n + 1
			end
		else
			REC.piece_looks[unit] = nil
		end
	end

	return n
end

function REC.register_equipment_sounds(unit, eid)
	local loadout = ScriptUnit.has_extension(unit, "visual_loadout_system")
	local equipment = loadout and rawget(loadout, "_equipment")

	if type(equipment) ~= "table" then
		return
	end

	for slot_name, slot in pairs(equipment) do
		if type(slot) == "table" and type(slot_name) == "string" then
			REC.note_slot_pieces(eid, slot_name, slot)
		end

		if type(slot) == "table" then
			if type(slot.unit_1p) == "userdata" then
				H.register_sound_unit(slot.unit_1p, eid)
			end

			if type(slot.unit_3p) == "userdata" then
				H.register_sound_unit(slot.unit_3p, eid)
			end

			register_unit_map(slot.attachments_by_unit_1p, eid)
			register_unit_map(slot.attachments_by_unit_3p, eid)
		end
	end
end

function REC.register_first_person_rig(unit, eid)
	local fp = ScriptUnit.has_extension(unit, "first_person_system")

	if not fp or not fp.first_person_unit then
		return
	end

	local fp_unit = fp:first_person_unit()

	if not fp_unit then
		return false
	end

	H.register_first_person_unit(fp_unit, eid)
	REC.note_piece(fp_unit, eid, "rig", true, C.PIECE_RIG)

	return true
end

function REC.refresh_first_person()
	H.clear_first_person_units()

	REC.fp_registered = false

	local pm = Managers.player

	if not pm or not pm.players then
		return
	end

	for _, player in pairs(pm:players()) do
		local body = player.player_unit

		if body and Unit.alive(body) then
			local ent = CAP.by_unit[body]

			if ent then
				REC.register_equipment_sounds(body, ent.eid)
				REC.register_first_person_rig(body, ent.eid)
			end
		end
	end

	if not pm.local_player_safe then
		return
	end

	local player = pm:local_player_safe(1)

	if not player then
		return
	end

	local unit = player.player_unit

	if not unit or not Unit.alive(unit) then
		return
	end

	local ent = CAP.by_unit[unit]

	if not ent then
		return
	end

	if REC.register_first_person_rig(unit, ent.eid) then
		REC.fp_registered = true
	end
end

function REC.stop(reason, hold)
	if not REC.active then
		return false, "not_recording"
	end

	REC.active = false
	REC.stop_reason = reason

	local w = REC.w

	REC.listen_for_bosses(false)

	local now = REC.tick * (REC.effective_period or REC.sample_period)
	local closing = {
		squad = REC.squad_at_end(now),
		duration_ticks = REC.tick,
		duration_s = now,
		real_elapsed_s = REC.started_at and (FS.time() - REC.started_at) or nil,
		frames = REC.frames_written,
		stop_reason = reason,
		players = player_roster(true),
		roster = REC.roster,
		entity_ids_used = CAP.next_eid - 1,
		initial_census = REC.initial_census,
		level_anims = REC.level_anims,
		entity_overflow = CAP.overflowed,
		write_error = w and w.error,
		mission_result = Managers.state.game_mode and Managers.state.game_mode._end_conditions_met_outcome,
	}

	if closing.mission_result == nil and type(reason) == "string" and string.sub(reason, 1, 6) == "outro_" then
		closing.mission_result = string.sub(reason, 7)
	end

	REC.last_mode_state = nil

	if hold then
		if w then
			W.end_frame(w)
			W.flush(w, true)
		end

		REC.held = { w = w, closing = closing }
		REC.w = nil

		CAP.reset()

		return "held"
	end

	return REC.finish(w, closing)
end

function REC.finish_held(outcome)
	local held = REC.held

	if not held then
		return false, "not_held"
	end

	REC.held = nil

	if outcome == "won" or outcome == "lost" then
		held.closing.mission_result = outcome
		held.closing.stop_reason = "outro_" .. outcome
	end

	return REC.finish(held.w, held.closing)
end

function REC.finish(w, closing)
	W.close(w, closing)

	local size = FS.size(REC.path)

	REC.index_add({
		file = REC.filename,
		recorded_at = REC.started_at,
		recorded_at_str = FS.date("%Y-%m-%d %H:%M:%S", REC.started_at),
		mission_name = REC.meta and REC.meta.mission and REC.meta.mission.mission_name,
		circumstance_name = REC.meta and REC.meta.mission and REC.meta.mission.circumstance_name,
		challenge = REC.meta and REC.meta.mission and REC.meta.mission.challenge,
		duration_s = closing.duration_s,
		size = size,
		players = #(closing.players or {}),
	})

	local path = REC.path

	REC.w = nil
	CAP.reset()

	return true, path, size, closing.duration_s
end

function REC.abort(reason)
	if not REC.active then
		return
	end

	REC.active = false
	REC.stop_reason = reason

	REC.listen_for_bosses(false)
	H.disarm()
	W.abort(REC.w)

	REC.w = nil

	CAP.reset()
end

local function advance_tick(period)
	REC.frames_written = REC.frames_written + 1
	REC.tick = REC.tick + 1
	REC.since_keyframe = REC.since_keyframe + period
end

function REC.plan_steps(accum, dt, period)
	accum = accum + dt

	if accum < period then
		return 0, accum
	end

	local steps = math.floor(accum / period)

	return steps, accum - steps * period
end

function REC.update(dt)
	if not REC.active then
		return
	end

	local period = REC.effective_period or REC.sample_period
	local steps

	steps, REC.accum = REC.plan_steps(REC.accum, dt, period)

	if steps == 0 then
		return
	end

	if steps > C.MAX_CATCHUP_FRAMES then
		steps = C.MAX_CATCHUP_FRAMES
	end

	local w = REC.w

	if not w or w.closed then
		REC.active = false

		return
	end

	local is_keyframe = REC.current_is_keyframe == true

	H.clear_sound_owner()

	REC.tick_of_anim_var = REC.tick_of_anim_var + 1

	local slow_tick = is_keyframe or REC.tick_of_anim_var % REC.anim_var_divisor == 0
	local sample_vars = cfg.record_anim_vars and slow_tick

	if is_keyframe then
		REC.scan_roster(w)
		REC.restate_simple_anims()
		REC.note_squad(REC.tick * (REC.effective_period or REC.sample_period), player_roster(true))
	end

	CAP.drain_pending(w, cfg)
	REC.sample_pov(w)
	CAP.sample(w, cfg, is_keyframe, sample_vars, slow_tick)
	REC.sample_moods(w, is_keyframe)
	REC.sample_minigames(w, is_keyframe)

	if is_keyframe then
		REC.restate_materials(w, period)
		REC.restate_lights(w)
		REC.hazard_census(w)
		REC.link_census(w)
		REC.fade_census(w)
		REC.piece_census(w)
		REC.music_census(w)
		REC.anim_speed_census(w)
		REC.level_anim_census(w)
	end

	if next(REC.scan_glow_dirty) ~= nil or (is_keyframe and next(REC.scan_glows) ~= nil) then
		REC.scan_glow_census(w, is_keyframe)
	end

	if next(REC.clouds) ~= nil then
		REC.cloud_census(w, is_keyframe)
	end

	W.end_frame(w)

	advance_tick(period)

	for _ = 2, steps do
		W.begin_frame(w, REC.tick, false)
		W.end_frame(w)

		advance_tick(period)
	end

	local next_is_keyframe = REC.since_keyframe >= REC.keyframe_period

	if next_is_keyframe then
		REC.since_keyframe = 0
	end

	REC.current_is_keyframe = next_is_keyframe

	W.begin_frame(w, REC.tick, next_is_keyframe)

	if REC.fp_registered then
		if REC.tick % 600 == 0 then
			REC.refresh_first_person()
		end
	elseif REC.tick % 15 == 0 then
		REC.refresh_first_person()
	end
end

function REC.sample_pov(w)
	local eid = CAP.local_player_eid

	if not eid then
		return
	end

	local camera = Managers.state and Managers.state.camera

	if not camera then
		return
	end

	local pos = camera:camera_position("player1")
	local rot = camera:camera_rotation("player1")
	local px, py, pz = pos.x, pos.y, pos.z
	local yaw, pitch, roll = Quaternion.yaw(rot), Quaternion.pitch(rot), Quaternion.roll(rot)

	if px ~= px or yaw ~= yaw then
		return
	end

	W.pov(w, eid, px, py, pz, yaw, pitch, roll)
end

function REC.on_unit_removed(unit)
	if not REC.active then
		return
	end

	CAP.note_despawn(REC.w, unit)
end

function REC.on_anim_event(eid, index, is_first_person, name)
	if not index then
		return
	end

	local name_id = 0

	if type(name) == "string" and name ~= "" then
		name_id = W.strid(REC.w, STRK.ANIM_EVENT, name)
	end

	W.anim_event(REC.w, eid, index, is_first_person, name_id)
end

REC.simple_anim_state = {}
REC.simple_anim_n = 0

function REC.on_simple_anim(level_index, eid, from, to, speed, has_to, identity)
	if type(from) ~= "number" or from ~= from then
		return
	end

	if type(speed) ~= "number" or speed ~= speed then
		speed = 0
	end

	if type(to) ~= "number" or to ~= to then
		to = from
		has_to = false
	end

	local flags = has_to and 0 or C.SIMPLE_ANIM_FLAG.NO_TARGET

	W.simple_anim(REC.w, level_index, eid, from, to, speed, flags, identity)

	if level_index then
		local held = REC.simple_anim_state[level_index]

		if held then
			held.from = from
			held.to = to
			held.speed = speed
			held.has_to = has_to and true or false
			held.identity = identity
		elseif REC.simple_anim_n < C.MAX_SIMPLE_ANIM_UNITS then
			REC.simple_anim_n = REC.simple_anim_n + 1
			REC.simple_anim_state[level_index] = {
				from = from,
				to = to,
				speed = speed,
				has_to = has_to and true or false,
				identity = identity,
			}
		end
	end
end

function REC.restate_simple_anims()
	for level_index, held in pairs(REC.simple_anim_state) do
		W.simple_anim(REC.w, level_index, nil, held.from, held.to, held.speed,
			C.SIMPLE_ANIM_FLAG.RESTATE + (held.has_to and 0 or C.SIMPLE_ANIM_FLAG.NO_TARGET), held.identity)
	end
end

function REC.on_level_anim(level_index, event_index, name)
	if not level_index or not event_index then
		return
	end

	W.level_anim(REC.w, level_index, event_index, W.strid(REC.w, STRK.ANIM_EVENT, name))

	REC.animated_levels[level_index] = true

	REC.level_anims = (REC.level_anims or 0) + 1
end

REC.animated_levels = {}

function REC.describe_level_object(level_index)
	local spawner = Managers.state and Managers.state.unit_spawner
	local units = spawner and rawget(spawner, "_level_unit_array")
	local unit = units and units[level_index]

	if not unit or not Unit.alive(unit) then
		return nil
	end

	if not Unit.has_animation_state_machine(unit) then
		return Unit.id_string(unit), nil, 0, 0
	end

	return Unit.id_string(unit), Unit.animation_state_machine_resource_name(unit), Unit.animation_event_count(unit), Unit.animation_variable_count(unit)
end

function REC.watch_platform_anims(spawner)
	local extensions = Managers.state.extension
	local system = extensions and extensions:system("moveable_platform_system")
	local map = system and rawget(system, "_unit_to_extension_map")

	if not map then
		return false
	end

	for unit in pairs(map) do
		if Unit.alive(unit) and Unit.has_animation_state_machine(unit) then
			local level_index = spawner:level_index(unit)

			if level_index then
				REC.animated_levels[level_index] = true
			end
		end
	end

	return true
end

function REC.level_anim_census(w)
	local spawner = Managers.state and Managers.state.unit_spawner

	if not spawner then
		return 0
	end

	if not REC.platforms_watched then
		REC.platforms_watched = REC.watch_platform_anims(spawner)
	end

	local written = 0

	for level_index in pairs(REC.animated_levels) do
		local unit = spawner:unit(level_index, true)
		local state = unit and Unit.alive(unit) and Unit.animation_get_state(unit)

		if type(state) == "table" and #state > 0 then
			W.level_anim_state(w, level_index, state)

			written = written + 1
		end
	end

	return written
end

function REC.on_piece_flow(unit, piece, event)
	if not REC.w or type(piece) ~= "table" or piece.index == C.PIECE_RIG or type(event) ~= "string" or not C.PIECE_FLOW_GROUP[event] then
		return false
	end

	if piece.flow_tick == REC.tick and piece.flow_event == event then
		return false
	end

	piece.flow_tick, piece.flow_event = REC.tick, event

	local w = REC.w

	W.piece_flow(w, piece.eid, W.strid(w, STRK.SLOT, piece.slot), piece.first_person and C.PIECE_FLAG.FIRST_PERSON or 0, piece.index, W.strid(w, STRK.FLOW, event))

	return true
end

function REC.on_anim_machine(eid, machine_name, is_first_person)
	if not eid or type(machine_name) ~= "string" then
		return
	end

	local w = REC.w

	W.anim_machine(w, eid, W.strid(w, STRK.MACHINE, machine_name), is_first_person)
end

function REC.on_door(level_index, state_id, animate)
	if type(level_index) ~= "number" or type(state_id) ~= "number" then
		return
	end

	if not REC.w then
		local LS = mod.rec.levelstate

		if LS then
			local group, rkey = LS.door_group(level_index)

			REC.preroll_add("door", group, rkey, { level_index = level_index, state_id = state_id })
		end

		return
	end

	W.door(REC.w, level_index, state_id, animate)
end

function REC.on_wield(unit, slot_name)
	local ent = CAP.by_unit[unit]

	if not ent or not slot_name then
		return
	end

	CAP.forget_resolved_indices(unit)

	local w = REC.w
	local slot_id = W.strid(w, STRK.SLOT, slot_name)
	local item_id = 0

	local loadout = ScriptUnit.has_extension(unit, "visual_loadout_system")

	if loadout and loadout.item_from_slot then
		local item = loadout:item_from_slot(slot_name)

		if item and item.name then
			item_id = W.strid(w, STRK.ITEM, item.name)
		end
	end

	W.wield(w, ent.eid, slot_id, item_id)

	REC.register_equipment_sounds(unit, ent.eid)
end

REC.anim_speeds = {}
REC.impact_keys = nil

function REC.impact_key_of(impact_fx)
	local keys = REC.impact_keys

	if not keys then
		keys = setmetatable({}, { __mode = "k" })
		REC.impact_keys = keys

		for key, template in pairs(require("scripts/settings/damage/impact_effect_settings").impact_fx_templates) do
			if type(template) == "table" then
				keys[template] = key
			end
		end
	end

	return keys[impact_fx]
end

function REC.on_impact(impact_fx, position, direction, attacking_unit, target_unit, normal)
	if not REC.w or type(impact_fx) ~= "table" then
		return false
	end

	local key = REC.impact_key_of(impact_fx)

	if type(key) ~= "string" then
		return false
	end

	local px, py, pz = position.x, position.y, position.z
	local dx, dy, dz = direction.x, direction.y, direction.z
	local flags = 0
	local nx, ny, nz = 0, 0, 0

	if normal then
		nx, ny, nz = normal.x, normal.y, normal.z
		flags = flags + C.IMPACT_FLAG.NORMAL
	end

	local owner = require("scripts/utilities/attack/attacking_unit_resolver").resolve(attacking_unit) or attacking_unit

	local attacker = owner and CAP.by_unit[owner]
	local target = target_unit and CAP.by_unit[target_unit]

	W.impact(REC.w, W.strid(REC.w, STRK.MISC, key), attacker and attacker.eid or C.INVALID_ID, target and target.eid or C.INVALID_ID,
		px, py, pz, dx, dy, dz, nx, ny, nz, flags)

	return true
end

function REC.on_anim_speed(eid, first_person, name, value)
	if not REC.w or type(name) ~= "string" or type(value) ~= "number" or value ~= value then
		return false
	end

	local key = eid * 2 + (first_person and 1 or 0)
	local by_name = REC.anim_speeds[key]

	if not by_name then
		by_name = {}
		REC.anim_speeds[key] = by_name
	end

	local held = by_name[name]

	if held and held.value == value then
		return false
	end

	by_name[name] = { eid = eid, first_person = first_person, name = name, value = value }

	W.anim_speed(REC.w, eid, first_person, W.strid(REC.w, STRK.MISC, name), value)

	return true
end

function REC.anim_speed_census(w)
	for _, by_name in pairs(REC.anim_speeds) do
		for _, held in pairs(by_name) do
			if CAP.entities[held.eid] then
				W.anim_speed(w, held.eid, held.first_person, W.strid(w, STRK.MISC, held.name), held.value)
			end
		end
	end
end

function REC.on_minion_unwield(unit)
	local ent = CAP.by_unit[unit]

	if not ent or not REC.w then
		return false
	end

	W.wield(REC.w, ent.eid, W.strid(REC.w, STRK.SLOT, C.MINION_UNWIELDED), 0)

	return true
end

function REC.minion_after_spawn(w, ent)
	local loadout = ent.unit and ScriptUnit.has_extension(ent.unit, "visual_loadout_system")
	local slot = loadout and rawget(loadout, "_wielded_slot_name")

	if type(slot) == "string" and slot ~= "" then
		W.wield(w, ent.eid, W.strid(w, STRK.SLOT, slot), 0)

		return true
	end

	return false
end

function REC.on_chat(message, sender, tag)
	if type(message) ~= "string" or message == "" then
		return
	end

	local w = REC.w

	W.chat(w, W.strid(w, STRK.MISC, type(sender) == "string" and sender or "?"),
		W.strid(w, STRK.CHAT, message),
		W.strid(w, STRK.MISC, type(tag) == "string" and tag or "MISSION"))
end

function REC.on_sound(event_name, playing_id, eid, x, y, z, is_2d, source_key, exclusive)
	if not event_name then
		return
	end

	local w = REC.w
	local name_id = W.strid(w, STRK.SOUND, event_name)
	local flags = 0

	if eid then
		flags = SOUND_FLAG.UNIT

		if is_2d then
			flags = flags + SOUND_FLAG.TWO_D
		elseif x then
			flags = flags + SOUND_FLAG.POSITIONAL
		end
	elseif x then
		flags = SOUND_FLAG.POSITIONAL
	elseif is_2d then
		flags = SOUND_FLAG.TWO_D
	else
		return
	end

	if source_key then
		flags = flags + SOUND_FLAG.SOURCE
	end

	if exclusive then
		flags = flags + SOUND_FLAG.EXCLUSIVE
	end

	if eid and REC.first_person_owner(eid) then
		flags = flags + SOUND_FLAG.FIRST_PERSON
	end

	W.sound(w, name_id, flags, eid, x, y, z, playing_id, source_key)
end

REC.first_person_cache = {}

function REC.first_person_owner(eid)
	local cache = REC.first_person_cache
	local cached = cache[eid]

	if cached and cached.tick == REC.tick then
		return cached.value
	end

	local ent = CAP.entities[eid]
	local value = false

	if ent and (ent.etype == ETYPE.PLAYER or ent.etype == ETYPE.PLAYER_LOCAL) then
		local extension = ScriptUnit.has_extension(ent.unit, "first_person_system")

		value = extension and extension.is_in_first_person_mode and extension:is_in_first_person_mode() == true or false
	end

	if not cached then
		cached = {}
		cache[eid] = cached
	end

	cached.tick = REC.tick
	cached.value = value

	return value
end

function REC.on_sound_userdata(event_name, playing_id, value, owner, exclusive)
	local ent = CAP.by_unit[value]

	if ent then
		REC.on_sound(event_name, playing_id, ent.eid, nil, nil, nil, nil, nil, exclusive)

		return
	end

	local ok, x, y, z = H.read_vector(value)

	if ok then
		REC.on_sound(event_name, playing_id, owner, x, y, z, nil, nil, exclusive)

		return
	end

	local lookup = POSITION_LOOKUP
	local pos = lookup and lookup[value]

	if pos then
		local ok2, px, py, pz = H.read_vector(pos)

		if ok2 then
			REC.on_sound(event_name, playing_id, owner, px, py, pz, nil, nil, exclusive)

			return
		end
	end

	if Unit.alive(value) then
		local ok3, wx, wy, wz = H.read_vector(Unit.world_position(value, 1))

		if ok3 then
			REC.on_sound(event_name, playing_id, owner, wx, wy, wz, nil, nil, exclusive)
		end
	end
end

function REC.on_sound_stop(playing_id)
	if playing_id then
		W.sound_stop(REC.w, playing_id)
	end
end

function REC.on_vo(sound_event, sound_source, file_path, wwise_source_id, playing_id)
	if type(sound_event) ~= "string" or type(file_path) ~= "string" then
		return
	end

	local w = REC.w
	local event_id = W.strid(w, STRK.SOUND, sound_event)
	local source_id = W.strid(w, STRK.SOUND, tostring(sound_source or ""))
	local file_id = W.strid(w, STRK.SOUND, file_path)
	local unit = H.source_unit[wwise_source_id]
	local ent = unit and CAP.by_unit[unit]
	local eid = ent and ent.eid

	if not eid and unit then
		eid = H.sound_eid_for(unit)
	end

	local speaker = H.vo_unit

	if not eid and speaker then
		local owner = CAP.by_unit[speaker]

		eid = owner and owner.eid or H.sound_eid_for(speaker)
	end

	local x, y, z = nil, nil, nil

	if not eid then
		local at = H.vo_play_unit or speaker or unit

		if at and Unit.alive(at) then
			local ok, px, py, pz = H.read_vector(Unit.world_position(at, 1))

			if ok then
				x, y, z = px, py, pz
			end
		end
	end

	W.vo(w, eid, event_id, source_id, file_id, playing_id, H.source_key_of(wwise_source_id), x, y, z)
end

function REC.on_interact(kind, unit_id, is_level_unit, value, eid)
	if type(kind) ~= "number" or type(unit_id) ~= "number" then
		return
	end

	if not REC.w then
		local LS = mod.rec.levelstate

		if LS then
			local group, rkey = LS.interact_group(kind, unit_id, is_level_unit)

			REC.preroll_add("interact", group, rkey, { op = kind, unit_id = unit_id, is_level_unit = is_level_unit, value = value })
		end

		return
	end

	W.interact(REC.w, kind, unit_id, is_level_unit, type(value) == "number" and value or 0, eid)
end

function REC.on_level_flow(manager, level_id, flow_event_id)
	if type(level_id) ~= "number" then
		return
	end

	if not REC.w then
		REC.preroll_add("level_flow", "level_flow|" .. tostring(REC.preroll.seq + 1), "flow", { manager = manager, level_id = level_id, flow_event_id = flow_event_id })

		return
	end

	local lookup = manager and manager._flow_events_network_lookup
	local name = lookup and lookup[flow_event_id]

	if type(name) ~= "string" then
		return
	end

	local w = REC.w
	local name_id = W.strid(w, STRK.FLOW, name)

	W.level_flow(w, level_id, name_id)
end

REC.snd_dressing = {}

function REC.forget_source_dressing(key)
	if key and key ~= 0 then
		REC.snd_dressing[key] = nil
	end
end

function REC.on_sound_switch(key, group, state)
	if not key or key == 0 or type(group) ~= "string" or type(state) ~= "string" then
		return
	end

	local w = REC.w

	if not w then
		return
	end

	local held = REC.snd_dressing[key]

	if not held then
		held = {}
		REC.snd_dressing[key] = held
	end

	if held[group] == state then
		return
	end

	held[group] = state

	W.sound_switch(w, key, W.strid(w, STRK.MISC, group), W.strid(w, STRK.MISC, state))
end

function REC.on_sound_param(key, name, value)
	if not key or key == 0 or type(name) ~= "string" or type(value) ~= "number" then
		return
	end

	if value ~= value then
		return
	end

	local w = REC.w

	if not w then
		return
	end

	local held = REC.snd_dressing[key]

	if not held then
		held = {}
		REC.snd_dressing[key] = held
	end

	if held[name] == value then
		return
	end

	held[name] = value

	W.sound_param(w, key, W.strid(w, STRK.MISC, name), value)
end

function REC.on_outline(unit, outline_name, on)
	if not unit then
		return
	end

	local eid = CAP.eid_of(unit)

	if not eid then
		return
	end

	local w = REC.w

	if not w then
		return
	end

	local name = type(outline_name) == "string" and outline_name or ""

	W.outline(w, eid, W.strid(w, STRK.MISC, name), on)
end

REC.scan_glows = {}
REC.scan_glow_dirty = {}

function REC.on_scan_glow(unit, kind, active)
	if not REC.w or not unit or not Unit.alive(unit) then
		return false
	end

	local index = REC.hazard_level_index(unit)

	if not index then
		return false
	end

	local entry = REC.scan_glows[index]
	local on = active == true

	if (entry and entry[kind] or false) == on then
		return false
	end

	if not entry then
		entry = {}
		REC.scan_glows[index] = entry
	end

	entry[kind] = on
	REC.scan_glow_dirty[index] = true

	return true
end

function REC.scan_glow_flags(entry)
	return (entry.outline and 1 or 0) + (entry.highlight and 2 or 0)
end

function REC.scan_glow_census(w, is_keyframe)
	local glows = REC.scan_glows
	local dirty = REC.scan_glow_dirty
	local n = 0

	for index in pairs(dirty) do
		dirty[index] = nil

		local entry = glows[index]
		local flags = entry and REC.scan_glow_flags(entry) or 0

		if flags == 0 then
			glows[index] = nil
		end

		if not is_keyframe or flags == 0 then
			W.scan_glow(w, index, flags)

			n = n + 1
		end
	end

	if is_keyframe then
		for index, entry in pairs(glows) do
			W.scan_glow(w, index, REC.scan_glow_flags(entry))

			n = n + 1
		end
	end

	return n
end

function REC.on_tag_added(tag_id, template_name, tagger_unit, target_unit, target_location)
	if type(tag_id) ~= "number" or type(template_name) ~= "string" then
		return
	end

	local w = REC.w

	if not w then
		return
	end

	local tagger = tagger_unit and CAP.eid_of(tagger_unit) or C.INVALID_ID
	local target = target_unit and CAP.eid_of(target_unit) or nil

	if target then
		W.tag_added(w, tag_id, W.strid(w, STRK.MISC, template_name), tagger, target)
	else
		local x, y, z = 0, 0, 0

		if target_location then
			x, y, z = CAP.quant_pos(target_location.x), CAP.quant_pos(target_location.y), CAP.quant_pos(target_location.z)
		elseif target_unit then
			local pos = Unit.world_position(target_unit, 1)

			x, y, z = CAP.quant_pos(pos.x), CAP.quant_pos(pos.y), CAP.quant_pos(pos.z)
		end

		W.tag_added(w, tag_id, W.strid(w, STRK.MISC, template_name), tagger, nil, x, y, z)
	end
end

function REC.on_tag_removed(tag_id)
	if type(tag_id) ~= "number" then
		return
	end

	local w = REC.w

	if not w then
		return
	end

	W.tag_removed(w, tag_id)
end

function REC.on_particle(id, name, position, rotation, scale)
	if not id or not name then
		return
	end

	local ok, x, y, z = H.read_vector(position)

	if not ok then
		return
	end

	REC.forget_particle(id)

	local w = REC.w
	local yaw, pitch, roll = 0, 0, 0

	if rotation then
		yaw = CAP.quant_angle(Quaternion.yaw(rotation))
		pitch = CAP.quant_angle(Quaternion.pitch(rotation))
		roll = CAP.quant_angle(Quaternion.roll(rotation))
	end

	local s = 1

	if type(scale) == "number" then
		s = scale
	end

	W.particle(w, id, W.strid(w, STRK.PARTICLE, name), x, y, z, yaw, pitch, roll, s)
end

function REC.on_particle_link(particle_id, eid, node)
	if not particle_id then
		return
	end

	W.particle_link(REC.w, particle_id, 0, eid or C.INVALID_ID, type(node) == "number" and node or 1)
end

function REC.on_particle_surface(particle_id, eid)
	if not particle_id then
		return
	end

	W.particle_surface(REC.w, particle_id, eid or C.INVALID_ID)
end

function REC.minion_ent(unit)
	local ent = unit and CAP.by_unit[unit]

	if ent and ent.etype == ETYPE.MINION then
		return ent
	end

	return nil
end

function REC.on_unit_material(unit, name, value, tree)
	local ent = REC.minion_ent(unit)

	if not ent or type(name) ~= "string" then
		return
	end

	local ok, x, y, z = H.read_vector(value)

	if not ok or (y ~= 0 and name == C.AILMENT_MATERIAL_KEY) then
		return
	end

	local mats = ent.mats

	if x == 0 and y == 0 and z == 0 then
		if mats then
			mats[name] = nil
		end
	else
		if not mats then
			mats = {}
			ent.mats = mats
		end

		mats[name] = { x, y, z, tree }
	end

	if tree then
		W.material_tree(REC.w, ent.eid, W.strid(REC.w, STRK.MATERIAL, name), x, y, z)
	else
		W.material(REC.w, ent.eid, W.strid(REC.w, STRK.MATERIAL, name), x, y, z)
	end
end

function REC.on_ailment(unit, name)
	local ent = REC.minion_ent(unit)

	if not ent or type(name) ~= "string" then
		return
	end

	ent.ailment_name = name
	ent.ailment_tick = REC.tick

	W.ailment(REC.w, ent.eid, W.strid(REC.w, STRK.AILMENT, name), 0)
end

function REC.on_minion_look(unit, name)
	if not unit or type(name) ~= "string" or name == "" then
		return false
	end

	CAP.unit_looks[unit] = name

	local ent = CAP.by_unit[unit]

	if not ent or not REC.w then
		return false
	end

	ent.look = name

	CAP.emit_minion_look(REC.w, ent)

	return true
end

REC.hazards = {}
REC.links = {}

function REC.node_name_of(unit, index)
	if type(index) ~= "number" then
		return nil
	end

	local names = C.LINK_NODE_NAMES

	for i = 1, #names do
		local name = names[i]
		if Unit.has_node(unit, name) and Unit.node(unit, name) == index then
			return name
		end
	end

	return nil
end

function REC.write_link(w, eid, link)
	if link then
		W.game_event(w, C.GEV.PLAYER_LINK, eid, link.parent, 0, W.strid(w, STRK.MISC, link.parent_node .. "|" .. link.node))
	else
		W.game_event(w, C.GEV.PLAYER_LINK, eid, C.INVALID_ID, 0, 0)
	end
end

function REC.on_player_link(unit, parent_unit, parent_node_name, node_name)
	if not REC.active or not REC.w then
		return false
	end

	local ent = CAP.by_unit[unit]
	local parent = CAP.by_unit[parent_unit]

	if not ent then
		return false
	end

	if not parent or type(parent_node_name) ~= "string" or type(node_name) ~= "string" then
		return false
	end

	local link = { parent = parent.eid, parent_node = parent_node_name, node = node_name }

	REC.links[ent.eid] = link
	REC.write_link(REC.w, ent.eid, link)

	return true
end

function REC.on_player_link_by_index(unit, node, parent_unit, parent_node)
	return REC.on_player_link(unit, parent_unit, REC.node_name_of(parent_unit, parent_node), REC.node_name_of(unit, node))
end

function REC.on_player_unlink(unit)
	if not REC.active or not REC.w then
		return false
	end

	local ent = CAP.by_unit[unit]

	if not ent or not REC.links[ent.eid] then
		return false
	end

	REC.links[ent.eid] = nil
	REC.write_link(REC.w, ent.eid, nil)

	return true
end

function REC.link_census(w)
	local n = 0

	for eid, link in pairs(REC.links) do
		if CAP.entities[eid] and CAP.entities[link.parent] then
			REC.write_link(w, eid, link)

			n = n + 1
		else
			REC.links[eid] = nil
		end
	end

	return n
end

function REC.on_min_fade(unit, min_fade)
	if not REC.active or not REC.w then
		return false
	end

	local ent = CAP.by_unit[unit]

	if not ent or not ent.is_player or type(min_fade) ~= "number" then
		return false
	end

	local value = math.floor(math.max(0, math.min(1, min_fade)) * C.MIN_FADE_SCALE + 0.5)

	if ent.min_fade == value then
		return false
	end

	ent.min_fade = value

	W.game_event(REC.w, GEV.MIN_FADE, ent.eid, value, 0, 0)

	return true
end

function REC.fade_census(w)
	local n = 0

	for eid, ent in pairs(CAP.entities) do
		if ent.is_player then
			W.game_event(w, GEV.MIN_FADE, eid, ent.min_fade or 0, 0, 0)

			n = n + 1
		end
	end

	return n
end

function REC.hazard_level_index(unit)
	local spawner = Managers.state and Managers.state.unit_spawner

	if not spawner then
		return nil
	end

	local lookup = rawget(spawner, "_level_unit_index_lookup")
	local index = lookup and lookup[unit]

	if index or not Unit.alive(unit) then
		return index
	end

	return (spawner:level_index(unit))
end

function REC.write_hazard(w, level_index, kind, value)
	if type(value) ~= "string" or value == "undefined" then
		return false
	end

	local id = W.strid(w, STRK.MISC, value)

	W.hazard(w, level_index, kind, id)

	return true
end

function REC.on_hazard(unit, kind, value)
	if type(value) ~= "string" then
		return
	end

	if not REC.w then
		REC.preroll_add("hazard", "hazard|" .. tostring(unit), kind, { unit = unit, hazard_kind = kind, value = value })

		return
	end

	if not REC.active then
		return
	end

	local level_index = REC.hazard_level_index(unit)

	if not level_index then
		return
	end

	local entry = REC.hazards[level_index]

	if not entry then
		entry = {}
		REC.hazards[level_index] = entry
	end

	local field = kind == C.HAZARD.STATE and "state" or "content"

	if entry[field] == value then
		return
	end

	entry[field] = value

	REC.write_hazard(REC.w, level_index, kind, value)
end

function REC.hazard_census(w)
	local system = Managers.state.extension:system("hazard_prop_system")
	local map = system and rawget(system, "_unit_to_extension_map")

	if type(map) ~= "table" then
		return 0
	end

	local n = 0

	for unit, extension in pairs(map) do
		local level_index = REC.hazard_level_index(unit)

		if level_index then
			local state, content = extension:current_state(), extension:content()
			local entry = REC.hazards[level_index]

			if not entry then
				entry = {}
				REC.hazards[level_index] = entry
			end

			entry.state, entry.content = state, content

			REC.write_hazard(w, level_index, C.HAZARD.CONTENT, content)
			REC.write_hazard(w, level_index, C.HAZARD.STATE, state)

			n = n + 1
		end
	end

	return n
end

function REC.restate_materials(w, period)
	for _, ent in pairs(CAP.entities) do
		if (ent.mats or ent.ailment_name) and Unit.alive(ent.unit) then
			local mats = ent.mats

			if mats then
				for name, v in pairs(mats) do
					if v[4] then
						W.material_tree(w, ent.eid, W.strid(w, STRK.MATERIAL, name), v[1], v[2], v[3])
					else
						W.material(w, ent.eid, W.strid(w, STRK.MATERIAL, name), v[1], v[2], v[3])
					end
				end
			end

			if ent.ailment_name then
				W.ailment(w, ent.eid, W.strid(w, STRK.AILMENT, ent.ailment_name), (REC.tick - (ent.ailment_tick or REC.tick)) * period)
			end
		end
	end
end

function REC.on_particle_stop(particle_id, mode)
	if particle_id then
		W.particle_stop(REC.w, particle_id, mode)
	end
end

REC.particle_vars = {}
REC.particle_vars_n = 0
REC.particle_vars_cap = 4096

function REC.on_particle_var(particle_id, index, value)
	if type(particle_id) ~= "number" or type(index) ~= "number" or index < 0 or index > 255 or index % 1 ~= 0 then
		return false
	end

	local ok, x, y, z = H.read_vector(value)

	if not ok then
		return false
	end

	local per = REC.particle_vars[particle_id]

	if not per then
		if REC.particle_vars_n >= REC.particle_vars_cap then
			REC.particle_vars = {}
			REC.particle_vars_n = 0
		end

		per = {}
		REC.particle_vars[particle_id] = per
		REC.particle_vars_n = REC.particle_vars_n + 1
	end

	local last = per[index]

	if last and last[1] == x and last[2] == y and last[3] == z then
		return false
	end

	if not last then
		last = {}
		per[index] = last
	end

	last[1], last[2], last[3] = x, y, z

	W.particle_var(REC.w, particle_id, index, x, y, z)

	return true
end

REC.particle_materials = {}
REC.particle_materials_n = 0

function REC.forget_particle(particle_id)
	if REC.particle_vars[particle_id] then
		REC.particle_vars[particle_id] = nil
		REC.particle_vars_n = REC.particle_vars_n - 1
	end

	if REC.particle_materials[particle_id] then
		REC.particle_materials[particle_id] = nil
		REC.particle_materials_n = REC.particle_materials_n - 1
	end
end

local function read_vector4(value)
	return Quaternion.to_elements(value)
end

local function read_vector_xyz(value, kind)
	return value.x, value.y, kind == C.PARTICLE_MATERIAL_KIND.VECTOR3 and value.z or 0, 0
end

function REC.read_particle_value(kind, value)
	local KIND = C.PARTICLE_MATERIAL_KIND

	if kind == KIND.SCALAR or kind == KIND.EMIT_RATE then
		if type(value) ~= "number" or value ~= value then
			return false
		end

		return true, value, 0, 0, 0
	end

	if kind == KIND.CUSTOM_FOV then
		return true, value and 1 or 0, 0, 0, 0
	end

	if type(value) ~= "userdata" and type(value) ~= "table" then
		return false
	end

	local a, b, c, d

	if kind == KIND.VECTOR4 then
		a, b, c, d = read_vector4(value)
	else
		a, b, c, d = read_vector_xyz(value, kind)
	end

	if type(a) ~= "number" or type(b) ~= "number" or type(c) ~= "number" or type(d) ~= "number" then
		return false
	end

	if a ~= a or b ~= b or c ~= c or d ~= d then
		return false
	end

	return true, a, b, c, d
end

function REC.on_particle_material(particle_id, kind, cloud, variable, value)
	if type(particle_id) ~= "number" or not REC.w or not C.PARTICLE_MATERIAL_FLOATS[kind] then
		return false
	end

	local ok, a, b, c, d = REC.read_particle_value(kind, value)

	if not ok then
		return false
	end

	local cloud_name = type(cloud) == "string" and cloud ~= "" and cloud or nil
	local variable_name = type(variable) == "string" and variable ~= "" and variable or nil
	local per = REC.particle_materials[particle_id]

	if not per then
		if REC.particle_materials_n >= REC.particle_vars_cap then
			REC.particle_materials = {}
			REC.particle_materials_n = 0
		end

		per = {}
		REC.particle_materials[particle_id] = per
		REC.particle_materials_n = REC.particle_materials_n + 1
	end

	local key = kind .. "|" .. (cloud_name or "") .. "|" .. (variable_name or "")
	local last = per[key]

	if last and last[1] == a and last[2] == b and last[3] == c and last[4] == d then
		return false
	end

	if not last then
		last = {}
		per[key] = last
	end

	last[1], last[2], last[3], last[4] = a, b, c, d

	local w = REC.w
	local cloud_id = W.strid(w, STRK.MATERIAL, cloud_name)
	local variable_id = W.strid(w, STRK.MATERIAL, variable_name)

	W.particle_material(w, particle_id, kind, cloud_id, variable_id, a, b, c, d)

	return true
end

function REC.on_particle_move(particle_id, position, rotation)
	if not particle_id then
		return
	end

	local ok, x, y, z = H.read_vector(position)

	if not ok then
		return
	end

	local yaw, pitch, roll = 0, 0, 0

	if rotation then
		yaw = CAP.quant_angle(Quaternion.yaw(rotation))
		pitch = CAP.quant_angle(Quaternion.pitch(rotation))
		roll = CAP.quant_angle(Quaternion.roll(rotation))
	end

	W.particle_move(REC.w, particle_id, x, y, z, yaw, pitch, roll)
end

function REC.hit_detail(damage, attack_result, damage_efficiency, has_position)
	local detail = C.HIT_DETAIL_PRESENT + (C.ATTACK_RESULT_INDEX[attack_result] or 0)
		+ 16 * (C.DAMAGE_EFFICIENCY_INDEX[damage_efficiency] or 0)

	if has_position then
		detail = detail + C.HIT_DETAIL_POSITION
	end

	if type(damage) == "number" and damage > 0 then
		detail = detail + C.HIT_DETAIL_DID_DAMAGE
	end

	return detail
end

function REC.on_attack(attacked_unit, attacking_unit, damage, attack_result, hit_weakspot, is_critical_strike,
	damage_efficiency, has_position)
	local victim = CAP.by_unit[attacked_unit]

	if not victim then
		return
	end

	local attacker = attacking_unit and CAP.by_unit[attacking_unit]
	local kind = attack_result == "died" and GEV.KILL or GEV.DAMAGE

	local packed = math.floor(math.min(damage or 0, 100000) * 10)

	if hit_weakspot then
		packed = packed + 1000000
	end

	if is_critical_strike then
		packed = packed + 2000000
	end

	W.game_event(REC.w, kind, attacker and attacker.eid or C.INVALID_ID, victim.eid, packed,
		REC.hit_detail(damage, attack_result, damage_efficiency, has_position))
end

local function quant_direction(vector)
	local ok, x, y, z = H.read_vector(vector)

	if not ok then
		return 0, 0, 0, 0
	end

	local length = math.sqrt(x * x + y * y + z * z)

	if length <= 0.0001 then
		return 0, 0, 0, 0
	end

	local scale = C.DIR_SCALE / length

	return math.floor(x * scale + 0.5), math.floor(y * scale + 0.5), math.floor(z * scale + 0.5), length
end

local function death_velocity_speed(unit)
	local data = ScriptUnit.has_extension(unit, "unit_data_system")
	local breed = data and data.breed and data:breed()

	if not breed or not breed.use_death_velocity then
		return nil
	end

	local locomotion = ScriptUnit.has_extension(unit, "locomotion_system")

	if not locomotion or not locomotion.current_velocity then
		return nil
	end

	return locomotion:current_velocity()
end

function REC.on_minion_dead(unit, hit_zone_name, attack_direction, damage_profile_name, do_ragdoll_push)
	local ent = CAP.by_unit[unit]

	if not ent then
		return
	end

	local w = REC.w
	local hit_zone_id = hit_zone_name and W.strid(w, STRK.MISC, hit_zone_name) or 0
	local velocity = death_velocity_speed(unit)
	local dx, dy, dz, length = quant_direction(velocity or attack_direction)
	local speed = 0

	if velocity then
		speed = math.floor(math.min(length * 100, 65535) + 0.5)
	end

	W.minion_death(w, ent.eid, hit_zone_id, damage_profile_name and W.strid(w, STRK.MISC, damage_profile_name) or 0,
		do_ragdoll_push and 1 or 0, dx, dy, dz, speed)
end

local GibbingSettings

local function gibbing_type_of(damage_profile, override_gib_type, is_critical_strike)
	GibbingSettings = GibbingSettings or require("scripts/settings/gibbing/gibbing_settings")

	local default_type = GibbingSettings.gibbing_types.default
	local gibbing_type = override_gib_type or (damage_profile and damage_profile.gibbing_type) or default_type

	if is_critical_strike and damage_profile then
		local critical = damage_profile.critical_strike

		gibbing_type = critical and critical.gibbing_type or gibbing_type
	end

	return gibbing_type
end

function REC.on_gib(unit, hit_zone_name, attack_direction, damage_profile, override_gib_type, is_critical_strike)
	local ent = CAP.by_unit[unit]

	if not ent or not hit_zone_name then
		return
	end

	local w = REC.w
	local gibbing_type = gibbing_type_of(damage_profile, override_gib_type, is_critical_strike)
	local profile_name = type(damage_profile) == "table" and damage_profile.name or nil
	local dx, dy, dz = quant_direction(attack_direction)
	local zone_id = W.strid(w, STRK.MISC, hit_zone_name)
	local type_id = gibbing_type and W.strid(w, STRK.MISC, gibbing_type) or 0
	local profile_id = profile_name and W.strid(w, STRK.MISC, profile_name) or 0

	W.gib(w, ent.eid, zone_id, type_id, profile_id, dx, dy, dz)

	local gibs = ent.gibs

	if not gibs then
		gibs = {}
		ent.gibs = gibs
	end

	gibs[#gibs + 1] = { zone_id, type_id, profile_id, dx, dy, dz }
end

local function boss_display_text(unit, boss_extension)
	local display_name = boss_extension:display_name()
	local text = display_name and Localize(display_name) or nil

	if not text then
		return nil
	end

	local breed = ScriptUnit.extension(unit, "unit_data_system"):breed()

	if breed.ignore_weakened_boss_name then
		return text
	end

	local max_health = math.floor(ScriptUnit.extension(unit, "health_system"):max_health())
	local initial_max_health = math.floor(Managers.state.difficulty:get_minion_max_health(breed.name))
	local empowered = boss_extension:is_empowered()

	if empowered then
		return Localize(empowered, true, { breed = text })
	elseif max_health < initial_max_health then
		return Localize("loc_weakened_monster_prefix", true, { breed = text })
	end

	local havoc = Managers.state.game_mode:game_mode():extension("havoc")
	local override = havoc and havoc:get_modifier_value("modify_monster_health")

	if override and max_health < initial_max_health + initial_max_health * override then
		return Localize("loc_weakened_monster_prefix", true, { breed = text })
	end

	return text
end

CAP.boss_text = boss_display_text

function REC.on_boss_encounter_start(self, unit, boss_extension)
	if not REC.active or not REC.w or not REC.record_events then
		return
	end

	CAP.note_boss_start(REC.w, unit, boss_display_text(unit, boss_extension))
end

function REC.on_boss_encounter_end(self, unit)
	if not REC.active or not REC.w or not REC.record_events then
		return
	end

	CAP.note_boss_end(REC.w, unit)
end

function REC.listen_for_bosses(on)
	local manager = Managers.event

	if not manager then
		return
	end

	if on then
		if REC.boss_listener then
			return
		end

		REC.boss_listener = true

		manager:register(REC, "boss_encounter_start", "on_boss_encounter_start")
		manager:register(REC, "boss_encounter_end", "on_boss_encounter_end")
	elseif REC.boss_listener then
		REC.boss_listener = nil

		manager:unregister(REC, "boss_encounter_start")
		manager:unregister(REC, "boss_encounter_end")
	end
end

function REC.index_path()
	return FS.join(REC.dir or "", "index.lua")
end

function REC.index_read()
	local path = REC.index_path()
	local blob = FS.read_all(path)

	if not blob then
		return { entries = {} }
	end

    local data = S.decode(blob)

	if type(data) ~= "table" or type(data.entries) ~= "table" then
		return { entries = {} }
	end

	return data
end

function REC.index_write(data)
	local f = FS.open_write(REC.index_path())

	if not f then
		return false
	end

	f:write(S.encode(data))
	f:close()

	return true
end

function REC.index_add(entry)
	local data = REC.index_read()

	table.insert(data.entries, 1, entry)

	while #data.entries > 500 do
		table.remove(data.entries)
	end

	return REC.index_write(data)
end

REC.intro_start_window = 20
REC.intro_wait_cap = 90

function REC.intro_state()
	local cinematic = Managers.state and Managers.state.cinematic

	if cinematic and (cinematic:active_camera() ~= nil or cinematic:is_loading_cinematic_levels()) then
		return "playing"
	end

	local extension = Managers.state and Managers.state.extension
	local system = extension and extension:system("cinematic_scene_system")

	if system then
		if system:is_cinematic_active("intro_abc") then
			return "playing"
		elseif system:intro_played() == false then
			return "coming"
		end
	end

	return "none"
end

function REC.intro_pending(waited)
	waited = waited or 0

	if waited >= REC.intro_wait_cap then
		return false
	end

	local state = REC.intro_state()

	if state == "playing" then
		return true
	end

	return state == "coming" and waited < REC.intro_start_window
end

function REC.outro_started()
	local game_mode = Managers.state and Managers.state.game_mode
	local state = game_mode and game_mode:game_mode_state()

	if state == "outro_cinematic" or state == "done" then
		return true
	end

	if type(state) == "string" then
		REC.last_mode_state = state
	end

	return false
end

function REC.outro_outcome()
	local outcome = Managers.state.game_mode._end_conditions_met_outcome

	if outcome == "won" or outcome == "lost" then
		return outcome
	end

	local last = REC.last_mode_state

	if type(last) == "string" and string.find(last, "fail", 1, true) then
		return "lost"
	end

	return "won"
end

function REC.index_remove(file)
	if type(file) ~= "string" then
		return false
	end

	local data = REC.index_read()

	for i = #data.entries, 1, -1 do
		if type(data.entries[i]) == "table" and data.entries[i].file == file then
			table.remove(data.entries, i)
		end
	end

	return REC.index_write(data)
end

function REC.status()
	if not REC.active then
		return nil
	end

	return {
		filename = REC.filename,
		ticks = REC.tick,
		seconds = REC.tick * (REC.effective_period or REC.sample_period),
		entities = CAP.live_count(),
		bytes = REC.w and (REC.w.flushed + REC.w.buf.n) or 0,
		error = REC.w and REC.w.error,
	}
end

return REC
