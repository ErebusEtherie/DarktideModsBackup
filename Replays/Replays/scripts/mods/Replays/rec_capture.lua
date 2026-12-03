local mod = get_mod("Replays")

local C = mod.rec.const
local W = mod.rec.writer

local Unit_alive = Unit.alive
local Unit_world_rotation = Unit.world_rotation
local Unit_world_position = Unit.world_position
local Unit_get_data = Unit.get_data
local Unit_animation_find_variable = Unit.animation_find_variable
local Unit_animation_get_variable = Unit.animation_get_variable
local Unit_animation_variable_count = Unit.animation_variable_count
local Unit_animation_get_state = Unit.animation_get_state
local Unit_animation_get_seeds = Unit.animation_get_seeds
local Unit_has_animation_state_machine = Unit.has_animation_state_machine
local Quaternion_yaw = Quaternion.yaw
local Quaternion_pitch = Quaternion.pitch
local Quaternion_roll = Quaternion.roll
local ScriptUnit_has_extension = ScriptUnit.has_extension

local math_floor = math.floor
local POS_SCALE = C.POS_SCALE
local ANGLE_SCALE = C.ANGLE_SCALE
local DELTA_LIMIT = C.DELTA_LIMIT
local ETYPE = C.ETYPE
local STRK = C.STRK

local CAP = {}

local MAX_ANIM_VARS = 8

local MINION_EXTRA_ANIM_VARIABLES = {
	"anim_move_speed",
	"move_speed",
	"lean",
}

local PLAYER_ANIM_VARIABLES = {
	"anim_move_speed",
	"aim",
	"look_delta_x",
	"look_delta_y",
	"world_look_delta_y",
	"idle_fullbody",
	"climb_time",
}

CAP.entities = {}
CAP.by_unit = {}
CAP.pending = {}
CAP.pending_n = 0
CAP.pending_units = {}
CAP.pending_anims = {}
CAP.pending_poses = {}
CAP.pending_anim_cap = 16
CAP.next_eid = 1
CAP.overflowed = false
CAP.local_player_eid = nil
CAP.player_last_eid = {}
CAP.bosses = {}
CAP.buff_has_hud = setmetatable({}, { __mode = "k" })
CAP.absent = {}
CAP.player_roster = {}

local SCRATCH = {
	eid = {}, dx = {}, dy = {}, dz = {}, yaw = {},
	var_idx = {}, var_val = {},
	aim_eid = {}, aim_x = {}, aim_y = {}, aim_z = {},
	maim_eid = {}, maim_x = {}, maim_y = {}, maim_z = {},
	abs_eid = {}, abs_x = {}, abs_y = {}, abs_z = {}, abs_yaw = {}, abs_pitch = {}, abs_roll = {},
	dead = {}, players = {},
}

CAP.sample_pass = 0
CAP.player_list = SCRATCH.players
CAP.sampled_players = 0

local breed_var_cache = {}

local function quant_pos(v)
	return math_floor(v * POS_SCALE + 0.5)
end

local function quant_angle(a)
	local q = math_floor(a * ANGLE_SCALE + 0.5)

	if q > 32767 then
		q = q - 65536
	elseif q < -32768 then
		q = q + 65536
	end

	return q
end

CAP.quant_pos = quant_pos
CAP.quant_angle = quant_angle

function CAP.wipe(t)
	for k in pairs(t) do
		t[k] = nil
	end

	return t
end

CAP.unit_looks = {}

function CAP.emit_minion_look(w, ent)
	W.game_event(w, C.GEV.MINION_LOOK, ent.eid, 0, 0, W.strid(w, STRK.MISC, ent.look))
end

function CAP.emit_pickup_type(w, ent)
	W.game_event(w, C.GEV.PICKUP_TYPE, ent.eid, 0, 0, W.strid(w, STRK.MISC, ent.pickup))
end

function CAP.shared_pickup_model(name)
	local shared = CAP.shared_pickup_models

	if not shared then
		shared = {}

		local counts = {}

		for _, data in pairs(require("scripts/settings/pickup/pickups").by_name) do
			local model = rawget(data, "unit_name")

			if type(model) == "string" then
				counts[model] = (counts[model] or 0) + 1
			end
		end

		for model, n in pairs(counts) do
			if n > 1 then
				shared[model] = true
			end
		end

		CAP.shared_pickup_models = shared
	end

	return shared[name] == true
end

function CAP.pickup_type(unit, name)
	if type(name) ~= "string" or not CAP.shared_pickup_model(name) then
		return nil
	end

	local value = Unit.has_data(unit, "pickup_type") and Unit.get_data(unit, "pickup_type")

	return type(value) == "string" and value ~= "" and value or nil
end

function CAP.reset()
	CAP.wipe(CAP.unit_looks)
	CAP.player_bind_fn = nil
	CAP.roster_restate_fn = nil
	CAP.entity_spawn_fn = nil
	CAP.seed_restate_fn = nil
	CAP.minion_after_spawn_fn = nil
	CAP.wipe(CAP.entities)
	CAP.wipe(CAP.by_unit)
	CAP.wipe(CAP.pending)
	CAP.wipe(CAP.pending_units)
	CAP.wipe(CAP.pending_anims)
	CAP.wipe(CAP.pending_poses)
	CAP.wipe(CAP.pending_links)
	CAP.pending_n = 0
	CAP.next_eid = 1
	CAP.overflowed = false
	CAP.local_player_eid = nil
	CAP.wipe(CAP.player_last_eid)
	CAP.wipe(CAP.bosses)
	CAP.wipe(CAP.absent)
	CAP.wipe(CAP.player_roster)
	breed_var_cache = {}

	CAP.reset_objectives()
end

function CAP.note_spawn(unit, game_object_id)
	if CAP.by_unit[unit] then
		return
	end

	local n = CAP.pending_n + 1

	CAP.pending_n = n
	CAP.pending[n] = unit
	CAP.pending_units[unit] = true
end

function CAP.hold_spawn_anim(unit, index, name)
	if not CAP.pending_units[unit] then
		return false
	end

	local list = CAP.pending_anims[unit]

	if not list then
		list = {}
		CAP.pending_anims[unit] = list
	end

	local pose = CAP.pending_poses[unit]
	local held = #list - (pose and pose.after or 0)

	if held >= CAP.pending_anim_cap * 2 then
		return true
	end

	list[#list + 1] = index
	list[#list + 1] = name or false

	return true
end

function CAP.hold_spawn_pose(unit, ...)
	if not CAP.pending_units[unit] then
		return
	end

	local count = select("#", ...)

	if count == 0 then
		return
	end

	local state = { ... }

	for i = 1, count do
		if type(state[i]) ~= "number" then
			return
		end
	end

	local list = CAP.pending_anims[unit]

	CAP.pending_poses[unit] = { state = state, after = list and #list or 0 }
end

CAP.no_state = {}

CAP.pending_links = {}

function CAP.hold_spawn_link(unit, particle_id, node)
	if particle_id == nil or not CAP.pending_units[unit] then
		return false
	end

	local list = CAP.pending_links[unit]

	if not list then
		list = {}
		CAP.pending_links[unit] = list
	end

	if #list >= CAP.pending_anim_cap * 2 then
		return false
	end

	list[#list + 1] = particle_id
	list[#list + 1] = type(node) == "number" and node or 1

	return true
end

function CAP.flush_spawn_links(w, unit, ent)
	local list = CAP.pending_links[unit]

	CAP.pending_links[unit] = nil

	if not list then
		return 0
	end

	local eid = ent and ent.eid or C.INVALID_ID

	for i = 1, #list, 2 do
		W.particle_link(w, list[i], 0, eid, list[i + 1])
	end

	return #list / 2
end

function CAP.emit_spawn_seeds(w, ent, unit, machine)
	ent.machine = machine

	if not Unit_has_animation_state_machine(unit) then
		return false
	end

	local seeds = Unit_animation_get_seeds(unit)

	if type(seeds) ~= "table" or #seeds == 0 then
		return false
	end

	local machine_id = machine and W.strid(w, STRK.MACHINE, machine) or 0
	local pose = CAP.pending_poses[unit]

	W.anim_state(w, ent.eid, pose and pose.state or CAP.no_state, seeds, machine_id)

	if pose then
		pose.written = true
	end

	return true
end

function CAP.flush_spawn_anims(w, unit, ent)
	local list = CAP.pending_anims[unit]
	local pose = CAP.pending_poses[unit]

	CAP.pending_anims[unit] = nil
	CAP.pending_poses[unit] = nil
	CAP.pending_units[unit] = nil

	if not list or not ent then
		return 0
	end

	local first = pose and pose.written and pose.after + 1 or 1

	for i = first, #list, 2 do
		local index, name = list[i], list[i + 1]
		local name_id = 0

		if type(name) == "string" and name ~= "" then
			name_id = W.strid(w, STRK.ANIM_EVENT, name)
		end

		W.anim_event(w, ent.eid, index, false, name_id)

		ent.last_anim = index
	end

	return (#list - first + 1) / 2
end

function CAP.census()
	local spawner = Managers.state and Managers.state.unit_spawner

	if not spawner then
		return 0
	end

	local network_units = rawget(spawner, "_network_units")

	if type(network_units) ~= "table" then
		return 0
	end

	local found = 0

	for _, unit in pairs(network_units) do
		if unit and Unit_alive(unit) and not CAP.by_unit[unit] then
			found = found + 1
			CAP.pending_n = CAP.pending_n + 1
			CAP.pending[CAP.pending_n] = unit
			CAP.pending_units[unit] = true
		end
	end

	return found
end

function CAP.forget_resolved_indices(unit)
	local ent = CAP.by_unit[unit]

	if not ent or not ent.is_player then
		return
	end

	if ent.anim_var_names then
		ent.anim_vars = nil
		ent.last_var = {}
	end
end

function CAP.eid_of(unit)
	local ent = CAP.by_unit[unit]

	return ent and ent.eid
end

local function resolve_anim_vars(unit, breed, cache_key, explicit_names)
	if not Unit_has_animation_state_machine(unit) then
		return nil
	end

	local names = explicit_names or (breed and breed.animation_variables)

	if breed then
		local merged = {}
		local seen = {}

		for i = 1, #(names or {}) do
			merged[#merged + 1] = names[i]
			seen[names[i]] = true
		end

		for i = 1, #MINION_EXTRA_ANIM_VARIABLES do
			local extra = MINION_EXTRA_ANIM_VARIABLES[i]

			if not seen[extra] then
				merged[#merged + 1] = extra
				seen[extra] = true
			end
		end

		names = merged
	end

	if not names or #names == 0 then
		return nil
	end

	local key = cache_key or (breed and breed.name)
	local cached = key and breed_var_cache[key]

	if cached then
		return cached
	end

	local list = {}
	local count = 0

	for i = 1, #names do
		if count >= MAX_ANIM_VARS then
			break
		end

		local index = Unit_animation_find_variable(unit, names[i])

		if index then
			count = count + 1
			list[count] = index
		end
	end

	if count == 0 then
		return nil
	end

	list.n = count

	if key then
		breed_var_cache[key] = list
	end

	return list
end

function CAP.owner_slot(owner)
	local slot = owner and not rawget(owner, "__deleted") and owner:slot()

	return type(slot) == "number" and slot or nil
end

function CAP.emit_companion_owner(w, ent)
	W.game_event(w, C.GEV.COMPANION_OWNER, ent.eid, ent.keeper_slot, 0, 0)
end

local function classify(unit)
	local player_spawn = Managers.state and Managers.state.player_unit_spawn
	local keeper = nil

	if player_spawn then
		local owner = player_spawn:owner(unit)

		if owner then
			if player_spawn:is_player_unit(unit) then
				return ETYPE.PLAYER, nil, owner
			end

			keeper = owner
		end
	end

	local unit_data = ScriptUnit_has_extension(unit, "unit_data_system")

	if unit_data and unit_data.breed then
		local breed = unit_data:breed()

		if breed and breed.name then
			local bt = breed.breed_type

			if bt == "companion" then
				return ETYPE.COMPANION, breed.name, nil, breed, keeper
			end

			return ETYPE.MINION, breed.name, nil, breed
		end
	end

	local unit_name = Unit_get_data(unit, "unit_name")

	if type(unit_name) == "string" and unit_name ~= "" then
		if ScriptUnit_has_extension(unit, "projectile_damage_system") or ScriptUnit_has_extension(unit, "projectile_locomotion_system") then
			return ETYPE.PROJECTILE, unit_name
		end

		if ScriptUnit_has_extension(unit, "pickup_system") then
			return ETYPE.PICKUP, unit_name
		end

		return ETYPE.PROP, unit_name
	end

	return nil
end

local NO_SLOT = "not_wielded"

local function read_wielded_slot(unit)
	local loadout = ScriptUnit_has_extension(unit, "visual_loadout_system")

	if not loadout then
		return nil
	end

	local slot

	if loadout.currently_wielded_slot then
		slot = loadout:currently_wielded_slot()
	end

	if type(slot) ~= "string" then
		slot = rawget(loadout, "_wielded_slot")
	end

	if type(slot) ~= "string" or slot == "" or slot == NO_SLOT then
		return nil
	end

	return slot
end

CAP.read_wielded_slot = read_wielded_slot

local function read_character_state(unit)
	local csm = ScriptUnit_has_extension(unit, "character_state_machine_system")

	if csm and csm.current_state_name then
		local name = csm:current_state_name()

		if type(name) == "string" and name ~= "" then
			return name
		end
	end

	local unit_data = ScriptUnit_has_extension(unit, "unit_data_system")

	if not unit_data or not unit_data.read_component then
		return nil
	end

	local component = unit_data:read_component("character_state")
	local name = component and component.state_name

	if type(name) == "string" and name ~= "" then
		return name
	end

	return nil
end

local function ext_number(unit, system, method, scale, cap)
	local ext = ScriptUnit_has_extension(unit, system)

	if not ext or not ext[method] then
		return 0
	end

	local value = ext[method](ext)

	if type(value) ~= "number" or value ~= value then
		return 0
	end

	value = math_floor(value * scale + 0.5)

	if value < 0 then
		return 0
	end

	if value > cap then
		return cap
	end

	return value
end

function CAP.ability_missing_fraction(ext)
	if not ext:uses_ability_charges("combat_ability") then
		local _, missing = ext:missing_ability_resource_until_next_charge("combat_ability")

		return type(missing) == "number" and missing or 0
	end

	local pool = ext:get_target_ability_resource_pool("combat_ability")
	local max_charges = ext:max_ability_charges(pool)
	local held = ext:remaining_ability_charges(pool)

	if max_charges <= 0 or max_charges <= held then
		return 0
	end

	local cost = ext:max_ability_resource(pool) / max_charges

	if cost <= 0 then
		return 0
	end

	local missing = 1 - (ext:remaining_ability_resource(pool) - held * cost) / cost

	if missing ~= missing or missing <= 0 then
		return 0
	end

	return missing < 1 and missing or 1
end

function CAP.ability_cooldown(ext)
	local full = ext:max_regen_time_for_ability_charge("combat_ability")

	if type(full) ~= "number" or full ~= full or full <= 0 then
		return 0, 0
	end

	local cd = math_floor(CAP.ability_missing_fraction(ext) * full * 100 + 0.5)

	full = math_floor(full * 100 + 0.5)

	return cd < 65535 and cd or 65535, full < 65535 and full or 65535
end

local function ability_numbers(unit)
	local ext = ScriptUnit_has_extension(unit, "ability_system")

	if not ext then
		return 0, 0, 0, 0
	end

	local charges, grenades = 0, 0
	local cd, full = CAP.ability_cooldown(ext)

	if ext.remaining_ability_charges then
		local value = ext:remaining_ability_charges("combat_ability")

		if type(value) == "number" then
			charges = math_floor(value)
		end

		local value2 = ext:remaining_ability_charges("grenade_ability")

		if type(value2) == "number" then
			grenades = math_floor(value2)
		end
	end

	if charges < 0 or charges > 255 then charges = 0 end
	if grenades < 0 or grenades > 255 then grenades = 0 end

	return cd, charges, grenades, full
end

local function sum_clips(clips)
	local total = 0

	if type(clips) == "userdata" or type(clips) == "table" then
		for i = 1, 4 do
			local n = clips[i]

			if type(n) == "number" then
				total = total + n
			end
		end
	end

	return total
end

local function clamp_count(value)
	if type(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end

	return math_floor(math.min(value, 65535))
end

local AMMO_SLOT = {}

for i = 1, #C.AMMO_SLOTS do
	AMMO_SLOT[C.AMMO_SLOTS[i]] = true
end

local function ammo_numbers(unit, slot)
	if not AMMO_SLOT[slot] then
		return 0, 0, 0, 0
	end

	local unit_data = ScriptUnit_has_extension(unit, "unit_data_system")

	if not unit_data or not unit_data.read_component then
		return 0, 0, 0, 0
	end

	local component = unit_data:read_component(slot)

	if not component then
		return 0, 0, 0, 0
	end

	local clip = sum_clips(component.current_ammunition_clip)
	local reserve = component.current_ammunition_reserve or 0
	local max_clip = sum_clips(component.max_ammunition_clip)
	local max_reserve = component.max_ammunition_reserve or 0

	return clamp_count(clip), clamp_count(reserve), clamp_count(max_clip), clamp_count(max_reserve)
end

function CAP.emit_player_toughness(w, ent, is_keyframe)
	local unit = ent.unit
	local max = ext_number(unit, "toughness_system", "max_toughness", C.TOUGHNESS_SCALE, 65534)

	if max <= 0 then
		return
	end

	local visual = ext_number(unit, "toughness_system", "max_toughness_visual", C.TOUGHNESS_SCALE, 65534)

	if visual <= 0 then
		visual = max
	end

	local health = ext_number(unit, "health_system", "max_health", 1, 65534)

	if not is_keyframe and ent.hud_max_toughness == max and ent.hud_max_toughness_visual == visual
		and ent.hud_max_health == health then
		return
	end

	ent.hud_max_toughness = max
	ent.hud_max_toughness_visual = visual
	ent.hud_max_health = health

	W.game_event(w, C.GEV.TOUGHNESS, ent.eid, max, visual, health)
end

local function emit_player_hud(w, ent)
	local unit = ent.unit
	local health = ext_number(unit, "health_system", "current_health_percent", 1000, 1000)
	local toughness = ext_number(unit, "toughness_system", "current_toughness_percent", 1000, 1000)
	local wounds = ext_number(unit, "health_system", "max_wounds", 1, 255)
	local clip, reserve, max_clip, max_reserve = ammo_numbers(unit, ent.wielded)
	local cd, charges, grenades, full = ability_numbers(unit)

	if ent.hud_ability_full ~= full then
		ent.hud_ability_full = full

		W.game_event(w, C.GEV.ABILITY_FULL, ent.eid, full)
	end

	if ent.hud_max_clip ~= max_clip or ent.hud_max_reserve ~= max_reserve then
		ent.hud_max_clip = max_clip
		ent.hud_max_reserve = max_reserve

		W.player_ammo(w, ent.eid, max_clip, max_reserve, max_clip > 0 or max_reserve > 0)
	end

	if ent.hud_health == health and ent.hud_toughness == toughness and ent.hud_clip == clip
		and ent.hud_reserve == reserve and ent.hud_cd == cd and ent.hud_charges == charges
		and ent.hud_grenades == grenades then
		return
	end

	ent.hud_health = health
	ent.hud_toughness = toughness
	ent.hud_clip = clip
	ent.hud_reserve = reserve
	ent.hud_cd = cd
	ent.hud_charges = charges
	ent.hud_grenades = grenades

	W.player_hud(w, ent.eid, health, toughness, wounds, clip, reserve, cd, charges, grenades)
end

local NO_RESPAWN = 65535

local function emit_respawn(w, ent, is_keyframe)
	local player = ent.player

	if not player or rawget(player, "__deleted") then
		return
	end

	local value = NO_RESPAWN
	local ready_time = Managers.state.game_mode:player_time_until_spawn(player)
	local now = ready_time and CAP.gameplay_time()

	if now then
		value = math.min(math_floor(math.max(0, ready_time - now) * 10 + 0.5), 65534)
	end

	if not is_keyframe and ent.respawn_in == value then
		return
	end

	ent.respawn_in = value

	W.respawn(w, ent.eid, value)
end

function CAP.machine_for(unit, breed_name)
	CAP.weapon_template_utils = CAP.weapon_template_utils or require("scripts/utilities/weapon/weapon_template")

	local loadout = ScriptUnit_has_extension(unit, "visual_loadout_system")

	if not loadout or not loadout.weapon_template_from_slot then
		return nil
	end

	local slot = read_wielded_slot(unit)

	if not slot then
		return nil
	end

	local template = loadout:weapon_template_from_slot(slot)

	if not template then
		return nil
	end

	local sm_3p = CAP.weapon_template_utils.state_machines(template, breed_name or "human")

	if type(sm_3p) ~= "string" or sm_3p == "" then
		return nil
	end

	return sm_3p
end

local function emit_machine(w, ent, is_keyframe)
	if not is_keyframe or not ent.machine then
		return
	end

	W.anim_machine(w, ent.eid, W.strid(w, STRK.MACHINE, ent.machine), false)
end

local function emit_absent_respawns(w, is_keyframe)
	for _, player in pairs(Managers.player:players()) do
		local eid = CAP.player_last_eid[player:unique_id()]

		if eid then
			local live = CAP.entities[eid]

			if not live or not Unit_alive(live.unit) then
				local stub = CAP.absent[eid]

				if not stub then
					stub = { eid = eid }
					CAP.absent[eid] = stub
				end

				stub.player = player

				if is_keyframe and CAP.player_roster[eid] then
					W.roster(w, C.ROSTER_OP.BIND, CAP.player_roster[eid], eid)
				end

				emit_respawn(w, stub, is_keyframe)
			elseif CAP.absent[eid] then
				CAP.absent[eid] = nil
			end
		end
	end
end

local function emit_player_corruption(w, ent)
	local corruption = ext_number(ent.unit, "health_system", "permanent_damage_taken_percent", 1000, 1000)

	if ent.hud_corruption == corruption then
		return
	end

	ent.hud_corruption = corruption

	W.player_corruption(w, ent.eid, corruption)
end

function CAP.emit_player_peril(w, ent)
	local extension = ScriptUnit_has_extension(ent.unit, "unit_data_system")
	local peril = 0

	if extension and extension.read_component then
		local component = extension:read_component("warp_charge")

		if component then
			local value = component.current_percentage

			if type(value) == "number" and value == value then
				peril = math.floor(value * 1000 + 0.5)

				if peril < 0 then
					peril = 0
				elseif peril > 65534 then
					peril = 65534
				end
			end
		end
	end

	if ent.hud_peril == peril then
		return
	end

	ent.hud_peril = peril

	W.player_peril(w, ent.eid, peril)
end

function CAP.emit_player_slot_ammo(w, ent)
	local slots = C.AMMO_SLOTS
	local held = ent.slot_ammo

	if not held then
		held = {}
		ent.slot_ammo = held
	end

	for i = 1, #slots do
		local slot = slots[i]
		local clip, reserve, max_clip, max_reserve = ammo_numbers(ent.unit, slot)
		local seen = held[slot]

		if not seen then
			seen = {}
			held[slot] = seen
		end

		if seen.clip ~= clip or seen.reserve ~= reserve then
			seen.clip = clip
			seen.reserve = reserve

			W.player_slot_ammo(w, ent.eid, W.strid(w, STRK.MISC, slot), clip, reserve)
		end

		if seen.max_clip ~= max_clip or seen.max_reserve ~= max_reserve then
			seen.max_clip = max_clip
			seen.max_reserve = max_reserve

			W.player_slot_max(w, ent.eid, W.strid(w, STRK.MISC, slot), max_clip, max_reserve)
		end
	end
end

function CAP.emit_player_carried(w, ent)
	local loadout = ScriptUnit_has_extension(ent.unit, "visual_loadout_system")
	local equipment = loadout and rawget(loadout, "_equipment")

	if type(equipment) ~= "table" then
		return
	end

	local held = ent.carried

	if not held then
		held = {}
		ent.carried = held
	end

	local slots = C.CARRY_SLOTS

	for i = 1, #slots do
		local slot = slots[i]
		local entry = equipment[slot]
		local item = type(entry) == "table" and entry.item or nil
		local name = type(item) == "table" and item.name or nil

		if type(name) ~= "string" then
			name = ""
		end

		if held[slot] ~= name then
			held[slot] = name

			W.player_carried(w, ent.eid, W.strid(w, STRK.MISC, slot),
				name ~= "" and W.strid(w, STRK.MISC, name) or 0)
		end
	end
end

function CAP.emit_player_stamina(w, ent)
	local extension = ScriptUnit_has_extension(ent.unit, "unit_data_system")

	if not extension or not extension.read_component then
		return
	end

	local permille, max_chunks, flags = 0, 0, 0
	local stamina = extension:read_component("stamina")

	if not stamina then
		return
	end

	local fraction = stamina.current_fraction

	if type(fraction) == "number" and fraction == fraction then
		permille = math_floor(fraction * 1000 + 0.5)

		if permille < 0 then
			permille = 0
		elseif permille > 65534 then
			permille = 65534
		end
	end

	CAP.stamina_util = CAP.stamina_util or require("scripts/utilities/attack/stamina")

	if extension.archetype then
		local archetype = extension:archetype()
		local template = archetype and archetype.stamina

		if template then
			local _, max = CAP.stamina_util.current_and_max_value(ent.unit, stamina, template)

			if type(max) == "number" and max == max then
				max_chunks = math_floor(max + 0.5)

				if max_chunks < 0 then
					max_chunks = 0
				elseif max_chunks > 255 then
					max_chunks = 255
				end
			end
		end
	end

	local block = extension:read_component("block")

	if block and block.is_blocking then
		flags = flags + C.STAMINA_FLAG.BLOCKING
	end

	local sprint = extension:read_component("sprint_character_state")

	if sprint and sprint.is_sprinting then
		flags = flags + C.STAMINA_FLAG.SPRINTING
	end

	if ent.hud_stamina == permille and ent.hud_stamina_max == max_chunks and ent.hud_stamina_flags == flags then
		return
	end

	ent.hud_stamina = permille
	ent.hud_stamina_max = max_chunks
	ent.hud_stamina_flags = flags

	W.player_stamina(w, ent.eid, permille, max_chunks, flags)
end

function CAP.emit_player_buffs(w, ent)
	if ent.etype ~= ETYPE.PLAYER_LOCAL then
		return
	end

	local extension = ScriptUnit_has_extension(ent.unit, "buff_system")

	if not extension or not extension.buffs then
		return
	end

	local buffs = extension:buffs()

	local live = ent.hud_buffs

	if not live then
		live = {}
		ent.hud_buffs = live
	end

	local seen = ent.hud_buffs_seen

	if not seen then
		seen = {}
		ent.hud_buffs_seen = seen
	end

	for k in pairs(seen) do
		seen[k] = nil
	end

	local BUFF_OP = C.BUFF_OP
	local BUFF_FLAG = C.BUFF_FLAG
	local restate = ent.hud_buffs_restate

	ent.hud_buffs_restate = nil

	local has_hud = CAP.buff_has_hud

	for i = 1, #buffs do
		local buff = buffs[i]

		if not rawget(buff, "__deleted") then
			local shown = has_hud[buff]

			if shown == nil then
				shown = buff:has_hud() == true
				has_hud[buff] = shown
			end

			local instance = shown and buff:instance_id()

			if type(instance) == "number" then
				instance = math_floor(instance) % 65536
				seen[instance] = true

				local stacks = buff:visual_stack_count()
				local show_stacks = buff:_hud_show_stack_count()

				if type(stacks) ~= "number" or stacks ~= stacks or stacks < 0 then
					stacks = 0
				elseif stacks > 255 then
					stacks = 255
				end

				stacks = math_floor(stacks)

				local flags = 0

				if buff:_show_in_hud() then flags = flags + BUFF_FLAG.SHOW end
				if buff:_is_hud_active() then flags = flags + BUFF_FLAG.ACTIVE end
				if buff:is_negative() then flags = flags + BUFF_FLAG.NEGATIVE end
				if buff:_force_negative_frame() then flags = flags + BUFF_FLAG.NEGATIVE_FRAME end
				if show_stacks or stacks > 1 then flags = flags + BUFF_FLAG.STACK_COUNT end

				local progress = buff:duration_progress()

				if type(progress) ~= "number" or progress ~= progress then
					progress = 1
				end

				progress = math_floor(progress * 64 + 0.5) * 4

				if progress < 0 then
					progress = 0
				elseif progress > 255 then
					progress = 255
				end

				local held = live[instance]

				if not held or restate then
					local name = buff:template_name()

					if type(name) == "string" then
						live[instance] = { stacks = stacks, flags = flags, progress = progress }

						W.buff(w, ent.eid, BUFF_OP.ADD, instance,
							W.strid(w, STRK.BUFF, name), stacks, flags, progress)
					end
				elseif held.flags ~= flags or held.stacks ~= stacks or held.progress ~= progress then
					local was_shown = bit.band(held.flags, BUFF_FLAG.SHOW) ~= 0
					local is_shown = bit.band(flags, BUFF_FLAG.SHOW) ~= 0

					held.stacks, held.flags, held.progress = stacks, flags, progress

					if was_shown or is_shown then
						W.buff(w, ent.eid, BUFF_OP.STATE, instance, 0, stacks, flags, progress)
					end
				end
			end
		end
	end

	for instance in pairs(live) do
		if not seen[instance] then
			live[instance] = nil

			W.buff(w, ent.eid, BUFF_OP.REMOVE, instance, 0, 0, 0, 0)
		end
	end
end

function CAP.emit_player_crit(w, ent)
	if ent.etype ~= ETYPE.PLAYER_LOCAL then
		return
	end

	local crit_mod = get_mod("show_crit_chance")

	if not crit_mod then
		return
	end

	local chance = rawget(crit_mod, "_current_crit_chance")

	if type(chance) ~= "number" or chance ~= chance then
		return
	end

	local value = math_floor(math.max(0, math.min(1, chance)) * 10000 + 0.5)
	local shown = rawget(crit_mod, "_is_melee") == true or rawget(crit_mod, "_is_ranged") == true

	if ent.hud_crit == value and ent.hud_crit_shown == shown then
		return
	end

	ent.hud_crit = value
	ent.hud_crit_shown = shown

	W.player_crit(w, ent.eid, value, shown)
end

function CAP.emit_player_action(w, ent)
	local extension = ScriptUnit_has_extension(ent.unit, "unit_data_system")

	if not extension or not extension.read_component then
		return
	end

	local weapon_action = extension:read_component("weapon_action")
	local template, action, flags = weapon_action.template_name, weapon_action.current_action_name, 0
	local ACTION_FLAG = C.ACTION_FLAG

	if extension:read_component("alternate_fire").is_active then
		flags = flags + ACTION_FLAG.ALT_FIRE
	end

	if extension:read_component("movement_state").is_crouching then
		flags = flags + ACTION_FLAG.CROUCHING
	end

	if type(template) ~= "string" then
		return
	end

	if type(action) ~= "string" then
		action = "none"
	end

	if ent.hud_action_template == template and ent.hud_action_name == action and ent.hud_action_flags == flags then
		return
	end

	ent.hud_action_template = template
	ent.hud_action_name = action
	ent.hud_action_flags = flags

	W.player_action(w, ent.eid, W.strid(w, STRK.MISC, template), W.strid(w, STRK.MISC, action), flags)
end

function CAP.emit_player_dodge(w, ent)
	local extension = ScriptUnit_has_extension(ent.unit, "unit_data_system")

	if not extension or not extension.read_component then
		return
	end

	local weapon_extension = ScriptUnit_has_extension(ent.unit, "weapon_system")

	if not weapon_extension then
		return
	end

	CAP.dodge_util = CAP.dodge_util
		or require("scripts/extension_systems/character_state_machine/character_states/utilities/dodge")
	CAP.fixed_frame = CAP.fixed_frame or require("scripts/utilities/fixed_frame")

	local max = CAP.dodge_util.num_effective_dodges(ent.unit, weapon_extension)
	local dodge = extension:read_component("dodge_character_state")
	local movement = extension:read_component("movement_state")
	local used = dodge.consecutive_dodges
	local method = movement.method
	local flags = 0
	local DODGE_FLAG = C.DODGE_FLAG

	if CAP.fixed_frame.get_latest_fixed_time() <= dodge.consecutive_dodges_cooldown then
		flags = flags + DODGE_FLAG.COOLDOWN
	end

	if movement.is_dodging and method ~= "vaulting" and method ~= "lunging" then
		flags = flags + DODGE_FLAG.DODGING
	end

	if method == "sliding" then
		flags = flags + DODGE_FLAG.SLIDING
	end

	max = math_floor(max)

	if max < 0 then
		max = 0
	elseif max > 255 then
		max = 255
	end

	local left = math_floor(max - used)

	if left < 0 then
		left = 0
	elseif left > 255 then
		left = 255
	end

	if ent.hud_dodge_left == left and ent.hud_dodge_max == max and ent.hud_dodge_flags == flags then
		return
	end

	ent.hud_dodge_left = left
	ent.hud_dodge_max = max
	ent.hud_dodge_flags = flags

	W.player_dodge(w, ent.eid, left, max, flags)
end

local function read_wants_third_person(unit)
	local ext = ScriptUnit_has_extension(unit, "unit_data_system")

	if not ext or not ext.read_component then
		return nil
	end

	local component = ext:read_component("first_person_mode")

	if not component then
		return nil
	end

	return component.wants_1p_camera == false
end

local function emit_view_mode(w, ent, is_keyframe)
	local third_person = read_wants_third_person(ent.unit)

	if third_person == nil then
		return
	end

	if not is_keyframe and ent.third_person == third_person then
		return
	end

	ent.third_person = third_person

	W.game_event(w, C.GEV.VIEW, ent.eid, third_person and 1 or 0, 0, 0)
end

CAP.special_slots = { "slot_primary", "slot_secondary" }

function CAP.emit_weapon_special(w, ent, is_keyframe)
	local wielded = ent.wielded
	local slots = CAP.special_slots

	for i = 1, #slots do
		if slots[i] ~= wielded then
			CAP.emit_slot_special(w, ent, slots[i], is_keyframe)
		end
	end

	if wielded == "slot_primary" or wielded == "slot_secondary" then
		CAP.emit_slot_special(w, ent, wielded, is_keyframe)
	end
end

function CAP.emit_slot_special(w, ent, slot, is_keyframe)
	local ext = ScriptUnit_has_extension(ent.unit, "unit_data_system")

	if not ext or not ext.read_component then
		return
	end

	local component = ext:read_component(slot)

	if not component then
		return
	end

	local active = component.special_active == true
	local charges = component.num_special_charges

	charges = type(charges) == "number" and math_floor(math.max(0, math.min(charges, 255))) or 0

	local heat_step, heat_state = CAP.read_slot_heat(component)
	local held = ent.hud_specials

	if not held then
		held = {}
		ent.hud_specials = held
	end

	local last = held[slot]

	if not is_keyframe and last and last.active == active and last.charges == charges
		and not CAP.heat_changed(last.heat_step, last.heat_state, heat_step, heat_state) then
		return
	end

	if not last then
		last = {}
		held[slot] = last
	end

	last.active = active
	last.charges = charges
	last.heat_step = heat_step
	last.heat_state = heat_state

	W.game_event(w, C.GEV.WEAPON_SPECIAL, ent.eid, (active and 1 or 0) + charges * 2, CAP.pack_slot_heat(heat_step, heat_state),
		W.strid(w, STRK.SLOT, slot))
end

function CAP.read_slot_heat(component)
	local heat = component.overheat_current_percentage

	if type(heat) ~= "number" or heat ~= heat then
		return nil, 0
	end

	return math_floor(math.max(0, math.min(heat, 1)) * C.OVERHEAT_STEPS + 0.5), C.OVERHEAT_STATE_INDEX[component.overheat_state] or 0
end

function CAP.heat_changed(last_step, last_state, step, state)
	if last_step == nil or step == nil then
		return last_step ~= step
	end

	if last_state ~= state then
		return true
	end

	if step == last_step then
		return false
	end

	return step == 0 or step == C.OVERHEAT_STEPS or math.abs(step - last_step) >= C.OVERHEAT_WRITE_STEP
end

function CAP.pack_slot_heat(step, state)
	if step == nil then
		return 0
	end

	return 1 + step * 2 + (state or 0) * 4096
end

function CAP.charge_step(value)
	if type(value) ~= "number" or value ~= value then
		return nil
	end

	return math_floor(math.max(0, math.min(value, 1)) * C.CHARGE_STEPS + 0.5)
end

function CAP.read_weapon_charge(unit)
	local ext = ScriptUnit_has_extension(unit, "unit_data_system")

	if not ext or not ext.read_component then
		return nil, nil
	end

	local component = ext:read_component("action_module_charge")

	if not component then
		return nil, nil
	end

	local step = CAP.charge_step(component.charge_level)

	if step == nil then
		return nil, nil
	end

	local max_step = nil

	if ext:is_local_unit() then
		max_step = CAP.charge_step(component.max_charge)
	end

	return step, max_step
end

function CAP.charge_changed(last_step, step)
	if last_step == nil then
		return true
	end

	if step == last_step then
		return false
	end

	return step == 0 or step == C.CHARGE_STEPS or math.abs(step - last_step) >= C.CHARGE_WRITE_STEP
end

function CAP.emit_weapon_charge(w, ent, is_keyframe)
	local step, max_step = CAP.read_weapon_charge(ent.unit)

	if step == nil then
		return
	end

	if not is_keyframe and ent.hud_charge_max == max_step and not CAP.charge_changed(ent.hud_charge, step) then
		return
	end

	ent.hud_charge = step
	ent.hud_charge_max = max_step

	W.game_event(w, C.GEV.WEAPON_CHARGE, ent.eid, step, max_step and (max_step + 1) or 0)
end

CAP.aim_values = {}

function CAP.spread_step(value)
	if type(value) ~= "number" or value ~= value then
		return 0
	end

	return math_floor(math.max(0, math.min(value * C.SPREAD_SCALE + 0.5, 65535)))
end

function CAP.offset_step(value)
	if type(value) ~= "number" or value ~= value then
		return 0
	end

	return math.max(-C.AIM_OFFSET_BIAS, math.min(math_floor(value * C.AIM_OFFSET_SCALE + 0.5), C.AIM_OFFSET_BIAS - 1))
end

function CAP.aim_moved(last, step, threshold)
	if last == nil then
		return true
	end

	if step == last then
		return false
	end

	return step == 0 or math.abs(step - last) >= threshold
end

function CAP.read_spread(ext, out)
	local spread = ext:read_component("spread")

	out.spread_pitch = spread.pitch
	out.spread_yaw = spread.yaw
end

function CAP.read_recoil(ext, out)
	local recoil = ext:read_component("recoil")

	out.recoil_pitch = recoil.pitch_offset
	out.recoil_yaw = recoil.yaw_offset
end

function CAP.read_sway(ext, out)
	local sway = ext:read_component("sway")

	out.sway_x = sway.offset_x
	out.sway_y = sway.offset_y
end

function CAP.read_suppression(ext, out)
	local suppression = ext:read_component("suppression")

	out.supp_pitch = suppression.spread_pitch
	out.supp_yaw = suppression.spread_yaw
	out.supp_time = suppression.time
	out.supp_decay = suppression.decay_time
end

function CAP.read_aim_templates(ext, out)
	local tweak = ext:read_component("weapon_tweak_templates")

	out.recoil_template = tweak.recoil_template_name
	out.sway_template = tweak.sway_template_name
end

function CAP.read_spread_modifier(buff)
	return buff:stat_buffs().spread_modifier
end

function CAP.spread_modifier(unit)
	local buff = ScriptUnit_has_extension(unit, "buff_system")

	if not buff or not buff.stat_buffs then
		return 1
	end

	local value = CAP.read_spread_modifier(buff)

	if type(value) ~= "number" or value ~= value then
		return 1
	end

	return value
end

function CAP.gameplay_time()
	local time = Managers.time

	if not time:has_timer("gameplay") then
		return nil
	end

	return time:time("gameplay")
end

function CAP.emit_aim_pair(w, ent, kind, x, y, is_keyframe)
	local sx, sy = CAP.offset_step(x), CAP.offset_step(y)
	local last = ent.aim_pairs

	if not last then
		last = {}
		ent.aim_pairs = last
	end

	local key = kind * 2
	local lx, ly = last[key], last[key + 1]

	if not is_keyframe and not CAP.aim_moved(lx, sx, C.AIM_OFFSET_WRITE_STEP)
		and not CAP.aim_moved(ly, sy, C.AIM_OFFSET_WRITE_STEP) then
		return
	end

	last[key], last[key + 1] = sx, sy

	W.game_event(w, kind, ent.eid, 0, (sx + C.AIM_OFFSET_BIAS) + 65536 * (sy + C.AIM_OFFSET_BIAS))
end

function CAP.emit_aim_template(w, ent, code, name, last, is_keyframe)
	if type(name) ~= "string" or (not is_keyframe and last == name) then
		return last
	end

	W.game_event(w, C.GEV.AIM_TEMPLATE, ent.eid, code, 0, W.strid(w, STRK.MISC, name))

	return name
end

function CAP.emit_suppression(w, ent, v, is_keyframe)
	local t, decay = v.supp_time, v.supp_decay

	if type(t) ~= "number" or type(decay) ~= "number" then
		return
	end

	local now = CAP.gameplay_time()
	local running = now ~= nil and decay > 0 and now < t + decay
	local changed = ent.aim_supp_time ~= t or ent.aim_supp_decay ~= decay

	ent.aim_supp_time = t
	ent.aim_supp_decay = decay

	if running and (changed or is_keyframe) then
		local age = math.max(0, math.min(math_floor((now - t) * C.SUPPRESSION_TIME_SCALE + 0.5), 65535))
		local decay_ms = math.max(1, math.min(math_floor(decay * C.SUPPRESSION_TIME_SCALE + 0.5), 65535))

		ent.aim_supp_written = true

		W.game_event(w, C.GEV.SUPPRESSION, ent.eid, age,
			CAP.spread_step(v.supp_pitch) + 65536 * CAP.spread_step(v.supp_yaw), decay_ms)
	elseif not running and changed and ent.aim_supp_written then
		ent.aim_supp_written = nil

		W.game_event(w, C.GEV.SUPPRESSION, ent.eid, 0, 0, 0)
	end
end

function CAP.look_step(value)
	if type(value) ~= "number" or value ~= value then
		return nil
	end

	return math.max(0, math.min(math_floor((value + C.LOOK_BIAS) * C.LOOK_SCALE + 0.5), 65535))
end

function CAP.read_look(ext)
	local rotation = ext:read_component("first_person").rotation

	return Quaternion_yaw(rotation), Quaternion_pitch(rotation)
end

function CAP.emit_player_look(w, ent, is_keyframe)
	if ent.etype == ETYPE.PLAYER_LOCAL then
		return
	end

	local ext = ScriptUnit_has_extension(ent.unit, "unit_data_system")

	if not ext or not ext.read_component then
		return
	end

	local yaw, pitch = CAP.read_look(ext)
	local qyaw, qpitch = CAP.look_step(yaw), CAP.look_step(pitch)

	if not qyaw or not qpitch then
		return
	end

	if not is_keyframe and qyaw == ent.look_yaw and qpitch == ent.look_pitch then
		return
	end

	ent.look_yaw = qyaw
	ent.look_pitch = qpitch

	W.game_event(w, C.GEV.PLAYER_LOOK, ent.eid, qpitch, qyaw)
end

function CAP.emit_player_aim(w, ent, is_keyframe)
	local ext = ScriptUnit_has_extension(ent.unit, "unit_data_system")

	if not ext or not ext.read_component then
		return
	end

	local v = CAP.aim_values

	for key in pairs(v) do
		v[key] = nil
	end

	CAP.read_spread(ext, v)

	local modifier = CAP.spread_modifier(ent.unit)
	local pitch = CAP.spread_step((tonumber(v.spread_pitch) or 0) * modifier)
	local yaw = CAP.spread_step((tonumber(v.spread_yaw) or 0) * modifier)

	if is_keyframe or CAP.aim_moved(ent.aim_spread_pitch, pitch, C.SPREAD_WRITE_STEP)
		or CAP.aim_moved(ent.aim_spread_yaw, yaw, C.SPREAD_WRITE_STEP) then
		ent.aim_spread_pitch = pitch
		ent.aim_spread_yaw = yaw

		W.game_event(w, C.GEV.AIM_SPREAD, ent.eid, pitch, yaw)
	end

	CAP.read_recoil(ext, v)
	CAP.emit_aim_pair(w, ent, C.GEV.AIM_RECOIL, v.recoil_pitch, v.recoil_yaw, is_keyframe)

	CAP.read_sway(ext, v)
	CAP.emit_aim_pair(w, ent, C.GEV.AIM_SWAY, v.sway_x, v.sway_y, is_keyframe)

	CAP.read_suppression(ext, v)
	CAP.emit_suppression(w, ent, v, is_keyframe)

	CAP.read_aim_templates(ext, v)

	ent.aim_recoil_template = CAP.emit_aim_template(w, ent, C.AIM_TEMPLATE_KIND.recoil, v.recoil_template,
		ent.aim_recoil_template, is_keyframe)
	ent.aim_sway_template = CAP.emit_aim_template(w, ent, C.AIM_TEMPLATE_KIND.sway, v.sway_template,
		ent.aim_sway_template, is_keyframe)
end

function CAP.read_camera_node(unit)
	local ext = ScriptUnit_has_extension(unit, "unit_data_system")

	if not ext or not ext.read_component then
		return nil
	end

	local component = ext:read_component("camera_tree")
	local tree, node = component.tree, component.node

	if type(tree) ~= "string" or type(node) ~= "string" or node == "" then
		return nil
	end

	return tree, node
end

function CAP.emit_camera_node(w, ent, is_keyframe)
	local tree, node = CAP.read_camera_node(ent.unit)
	local code = tree and C.CAMERA_TREE[tree]

	if not code then
		return
	end

	if not is_keyframe and ent.camera_node == node and ent.camera_tree == tree then
		return
	end

	ent.camera_node = node
	ent.camera_tree = tree

	W.game_event(w, C.GEV.CAMERA, ent.eid, code, 0, W.strid(w, STRK.MISC, node))
end

local function emit_player_state(w, ent)
	local state = read_character_state(ent.unit)

	if not state or ent.char_state == state then
		return
	end

	ent.char_state = state

	W.player_state(w, ent.eid, W.strid(w, STRK.MISC, state))
end

local function read_weapon_template_name(unit, slot)
	local loadout = ScriptUnit_has_extension(unit, "visual_loadout_system")

	if not loadout or not loadout.weapon_template_from_slot then
		return nil
	end

	local template = loadout:weapon_template_from_slot(slot)

	if type(template) == "table" and type(template.name) == "string" then
		return template.name
	end

	return nil
end

local function emit_wield(w, ent, slot)
	if not slot or ent.wielded == slot then
		return
	end

	ent.wielded = slot

	local template_name = read_weapon_template_name(ent.unit, slot)

	W.wield(w, ent.eid, W.strid(w, STRK.SLOT, slot), template_name and W.strid(w, STRK.ITEM, template_name) or 0)
end

local function read_pose(unit, from_unit)
	local lookup = not from_unit and POSITION_LOOKUP
	local pos = lookup and lookup[unit] or Unit_world_position(unit, 1)
	local rot = Unit_world_rotation(unit, 1)
	local x, y, z = pos.x, pos.y, pos.z
	local yaw = Quaternion_yaw(rot)

	if x ~= x or yaw ~= yaw then
		return nil
	end

	return x, y, z, yaw, Quaternion_pitch(rot), Quaternion_roll(rot)
end

local function read_position(unit, from_unit)
	local lookup = not from_unit and POSITION_LOOKUP
	local pos = lookup and lookup[unit] or Unit_world_position(unit, 1)

	return Vector3.to_elements(pos)
end

function CAP.clamp_offset(v)
	if v > DELTA_LIMIT then
		return DELTA_LIMIT
	elseif v < -DELTA_LIMIT then
		return -DELTA_LIMIT
	end

	return v
end

function CAP.read_aim_offset(ent, unit, px, py, pz)
	local idx = Unit.animation_find_constraint_target(unit, C.AIM_CONSTRAINT_TARGET)

	if not idx then
		return nil
	end

	local target = Matrix4x4.translation(Unit.animation_get_constraint_target(unit, idx))
	local tx = target.x

	if tx ~= tx then
		return nil
	end

	return tx - px, target.y - py, target.z - pz
end

function CAP.aim_session()
	return Managers.state.game_session:game_session()
end

function CAP.read_minion_aim(ent, unit, session)
	if ent.aims == nil then
		local config = type(ent.breed) == "table" and rawget(ent.breed, "aim_config")

		ent.aims = type(config) == "table"
	end

	if not ent.aims or not session then
		return nil
	end

	local id = Managers.state.unit_spawner:game_object_id(unit)

	if not id then
		return nil
	end

	if not ent.aim_field_checked then
		if not GameSession.has_game_object_field(session, id, "aim_direction") then
			ent.aims = false

			return nil
		end

		ent.aim_field_checked = true
	end

	local x, y, z = Vector3.to_elements(GameSession.game_object_field(session, id, "aim_direction"))

	if x ~= x or y ~= y or z ~= z then
		return nil
	end

	local scale = C.MINION_AIM_SCALE

	return math_floor(x * scale + 0.5), math_floor(y * scale + 0.5), math_floor(z * scale + 0.5)
end

function CAP.minion_aim_moved(ent, x, y, z)
	local last = ent.maim_x

	if not last then
		return true
	end

	local step = C.MINION_AIM_STEP

	return math.abs(x - last) >= step or math.abs(y - ent.maim_y) >= step or math.abs(z - ent.maim_z) >= step
end

function CAP.is_viewer_player(player)
	if player.remote then
		return false
	end

	return player:is_human_controlled() == true
end

function CAP.drain_pending(w, cfg)
	local n = CAP.pending_n

	if n == 0 then
		return
	end

	local pending = CAP.pending
	local entities = CAP.entities
	local by_unit = CAP.by_unit

	for i = 1, n do
		local unit = pending[i]

		pending[i] = nil

		if unit and Unit_alive(unit) and not by_unit[unit] then
			local etype, name, owner, breed, keeper = classify(unit)

			if etype and cfg.record_types[etype] then
				local eid = CAP.next_eid

				if eid >= C.MAX_ENTITIES then
					CAP.overflowed = true
				else
					CAP.next_eid = eid + 1

					local px, py, pz, pyaw, ppitch, proll = read_pose(unit, etype == ETYPE.PLAYER)

					if px then
						local is_local = false
						local slot = nil

						if etype == ETYPE.PLAYER and owner then
							slot = owner.slot and owner:slot() or nil
							is_local = CAP.is_viewer_player(owner)

							if is_local then
								etype = ETYPE.PLAYER_LOCAL
								CAP.local_player_eid = eid
							end

							CAP.player_last_eid[owner:unique_id()] = eid
						end

						local ent = {
							unit = unit,
							eid = eid,
							etype = etype,
							name = name,
							slot = slot,
							breed = breed,
							player = owner,
							keeper_slot = keeper and CAP.owner_slot(keeper) or nil,
							look = CAP.unit_looks[unit],
							pickup = (etype == ETYPE.PROP or etype == ETYPE.PICKUP) and CAP.pickup_type(unit, name) or nil,
							full_rot = etype == ETYPE.PROJECTILE or etype == ETYPE.PROP,
							static = etype == ETYPE.PROP or etype == ETYPE.PICKUP,
							anim_vars = nil,
							last_var = nil,
							x = quant_pos(px),
							y = quant_pos(py),
							z = quant_pos(pz),
							yaw = quant_angle(pyaw),
						}

						if cfg.record_anim_vars then
							if breed then
								ent.anim_vars = resolve_anim_vars(unit, breed)
							elseif etype == ETYPE.PLAYER or etype == ETYPE.PLAYER_LOCAL then
								ent.anim_var_names = PLAYER_ANIM_VARIABLES
								ent.anim_vars = resolve_anim_vars(unit, nil, nil, PLAYER_ANIM_VARIABLES)
							end

							if ent.anim_vars then
								ent.last_var = {}
							end
						end

						entities[eid] = ent
						by_unit[unit] = ent

						local name_id = 0

						if name then
							name_id = W.strid(w, etype == ETYPE.MINION and STRK.BREED or STRK.UNIT, name)
						elseif slot then
							name_id = W.strid(w, STRK.MISC, "slot" .. tostring(slot))
						end

						ent.name_id = name_id

						if etype == ETYPE.PLAYER or etype == ETYPE.PLAYER_LOCAL then
							ent.is_player = true

							if CAP.player_bind_fn and owner then
								CAP.player_bind_fn(w, ent, owner)
							end
						end

						if CAP.entity_spawn_fn then
							CAP.entity_spawn_fn(w, ent, unit, breed)
						end

						W.spawn(w, eid, etype, name_id, ent.x, ent.y, ent.z, ent.yaw, quant_angle(ppitch), quant_angle(proll))

						if ent.keeper_slot then
							CAP.emit_companion_owner(w, ent)
						end

						if ent.look then
							CAP.emit_minion_look(w, ent)
						end

						if ent.pickup then
							CAP.emit_pickup_type(w, ent)
						end

						if etype == ETYPE.MINION and breed then
							CAP.emit_spawn_seeds(w, ent, unit, breed.state_machine)

							if CAP.minion_after_spawn_fn then
								CAP.minion_after_spawn_fn(w, ent)
							end
						end

						CAP.flush_spawn_anims(w, unit, ent)
						CAP.flush_spawn_links(w, unit, ent)

						if ent.is_player then
							emit_wield(w, ent, read_wielded_slot(unit))

							local machine = CAP.machine_for(unit, owner and owner.breed_name and owner:breed_name() or nil)

							if machine then
								ent.machine = machine

								W.anim_machine(w, eid, W.strid(w, STRK.MACHINE, machine), false)
							end
						end
					end
				end
			end
		end
	end

	CAP.pending_n = 0

	for unit in pairs(CAP.pending_units) do
		CAP.flush_spawn_links(w, unit, nil)
		CAP.pending_units[unit] = nil
		CAP.pending_anims[unit] = nil
		CAP.pending_poses[unit] = nil
	end
end

function CAP.note_despawn(w, unit)
	CAP.unit_looks[unit] = nil

	local ent = CAP.by_unit[unit]

	if not ent then
		return
	end

	CAP.by_unit[unit] = nil
	CAP.entities[ent.eid] = nil

	if CAP.bosses[ent.eid] then
		CAP.bosses[ent.eid] = nil

		W.game_event(w, C.GEV.BOSS_END, ent.eid, C.INVALID_ID, 0, 0)
	end

	if CAP.local_player_eid == ent.eid then
		CAP.local_player_eid = nil
	end

	if w then
		W.despawn(w, ent.eid, 0)
	end
end

function CAP.synced_max_toughness(unit)
	local ext = ScriptUnit_has_extension(unit, "toughness_system")
	local session = ext and rawget(ext, "_game_session")
	local id = ext and rawget(ext, "_game_object_id")

	if not session or not id or not GameSession.has_game_object_field(session, id, "toughness") then
		return 0
	end

	local value = GameSession.game_object_field(session, id, "toughness")

	if type(value) ~= "number" or value ~= value or value <= 0 then
		return 0
	end

	return math.min(math_floor(value + 0.5), 65534)
end

local function boss_maximums(unit)
	local max_health = ext_number(unit, "health_system", "max_health", 1, 4294967295)
	local max_toughness = 0

	if ScriptUnit_has_extension(unit, "toughness_system") then
		max_toughness = ext_number(unit, "toughness_system", "max_toughness", 1, 65534)

		if max_toughness == 0 then
			max_toughness = CAP.synced_max_toughness(unit)
		end
	end

	return max_health, max_toughness
end

function CAP.note_boss_start(w, unit, display_text)
	local ent = CAP.by_unit[unit]

	if not ent or CAP.bosses[ent.eid] then
		return
	end

	local text_id = display_text and W.strid(w, STRK.MISC, display_text) or 0
	local max_health, max_toughness = boss_maximums(unit)

	CAP.bosses[ent.eid] = {
		eid = ent.eid,
		unit = unit,
		health = -1,
		toughness = -1,
		text_id = text_id,
		max_health = max_health,
		max_toughness = max_toughness,
	}

	W.game_event(w, C.GEV.BOSS_START, ent.eid, max_toughness, max_health, text_id)
end

function CAP.note_boss_end(w, unit)
	local ent = CAP.by_unit[unit]

	if not ent or not CAP.bosses[ent.eid] then
		return
	end

	CAP.bosses[ent.eid] = nil

	W.game_event(w, C.GEV.BOSS_END, ent.eid, C.INVALID_ID, 0, 0)
end

CAP.boss_scan_countdown = 0

function CAP.adopt_started_bosses(w)
	CAP.boss_scan_countdown = CAP.boss_scan_countdown - 1

	if CAP.boss_scan_countdown > 0 then
		return
	end

	CAP.boss_scan_countdown = 10

	local system = Managers.state.extension:system("boss_system")
	local map = system and rawget(system, "_unit_to_extension_map")

	if type(map) ~= "table" then
		return
	end

	for unit, extension in pairs(map) do
		local ent = CAP.by_unit[unit]

		if ent and not CAP.bosses[ent.eid] and type(extension) == "table"
			and rawget(extension, "_boss_encounter_started") == true then
			local text = nil

			if CAP.boss_text then
				text = CAP.boss_text(unit, extension)
			end

			CAP.note_boss_start(w, unit, text)
		end
	end
end

local function emit_bosses(w, is_keyframe)
	CAP.adopt_started_bosses(w)

	for eid, boss in pairs(CAP.bosses) do
		local unit = boss.unit

		if not Unit_alive(unit) then
			CAP.bosses[eid] = nil
		else
			if is_keyframe then
				if (boss.max_toughness or 0) == 0 then
					local _, max_toughness = boss_maximums(unit)

					boss.max_toughness = max_toughness
				end

				W.game_event(w, C.GEV.BOSS_START, eid, boss.max_toughness or 0, boss.max_health or 0, boss.text_id or 0)
			end

			local health = ext_number(unit, "health_system", "current_health_percent", 1000, 1000)
			local toughness = C.NO_VALUE
			local toughness_ext = ScriptUnit_has_extension(unit, "toughness_system")

			if toughness_ext then
				toughness = ext_number(unit, "toughness_system", "current_toughness_percent", 1000, 1000)
			end

			if is_keyframe or boss.health ~= health or boss.toughness ~= toughness then
				boss.health = health
				boss.toughness = toughness

				W.monster(w, eid, health, toughness)
			end
		end
	end
end

local OBJ = { state = {}, system = nil, looked_up = false }

function OBJ.mission_objective_system()
	if OBJ.looked_up then
		return OBJ.system
	end

	OBJ.looked_up = true

	OBJ.system = Managers.state.extension:system("mission_objective_system")

	return OBJ.system
end

OBJ.ui_keys = setmetatable({}, { __mode = "k" })

function CAP.reset_objectives()
	OBJ.state = {}
	OBJ.system = nil
	OBJ.looked_up = false
	OBJ.ui_keys = setmetatable({}, { __mode = "k" })
end

function CAP.note_objective_ui_string(system, objective_name, group_id, is_header, key)
	local group = system:_get_objective_group(group_id or 1)
	local objective = group and group.active_objectives[objective_name]

	if not objective then
		return false
	end

	local keys = OBJ.ui_keys[objective]

	if not keys then
		keys = {}
		OBJ.ui_keys[objective] = keys
	end

	if type(key) ~= "string" or key == "" then
		key = nil
	end

	if is_header then
		keys.header = key
	else
		keys.description = key
	end

	return true
end

function OBJ.mark_ref(unit)
	if type(unit) ~= "userdata" or not Unit_alive(unit) then
		return nil
	end

	local is_level, id = Managers.state.unit_spawner:game_object_id_or_level_index(unit)

	if is_level and type(id) == "number" then
		return C.OBJ_MARK.LEVEL, id
	end

	local ent = CAP.by_unit[unit]

	if ent then
		return C.OBJ_MARK.ENTITY, ent.eid
	end

	return nil
end

function OBJ.read_extra(objective)
	local flags = C.OBJ_FLAG.MARKERS

	if objective:use_hud() then
		flags = flags + C.OBJ_FLAG.SHOW_UI
	end

	if rawget(objective, "_use_counter") then
		flags = flags + C.OBJ_FLAG.COUNTER
	end

	if objective:progress_bar() then
		flags = flags + C.OBJ_FLAG.BAR
	end

	if objective:progress_timer() then
		flags = flags + C.OBJ_FLAG.TIMER
	end

	local ui_state = objective:ui_state()

	if type(ui_state) ~= "string" then
		ui_state = nil
	end

	local keys = OBJ.ui_keys[objective]
	local marks = {}
	local refs = {}
	local marked = objective:marked_units()

	if type(marked) == "table" then
		for unit in pairs(marked) do
			local kind, id = OBJ.mark_ref(unit)

			if kind then
				refs[#refs + 1] = kind * 4294967296 + id
			end
		end
	end

	table.sort(refs)

	for i = 1, math.min(#refs, C.OBJ_MARK_CAP) do
		local kind = math_floor(refs[i] / 4294967296)

		marks[#marks + 1] = kind
		marks[#marks + 1] = refs[i] - kind * 4294967296
	end

	return {
		flags = flags,
		ui_state = ui_state,
		header = keys and keys.header or nil,
		description = keys and keys.description or nil,
		marks = marks,
		signature = table.concat(refs, ",") .. "|" .. flags .. "|" .. tostring(ui_state) .. "|"
			.. tostring(keys and keys.header) .. "|" .. tostring(keys and keys.description),
	}
end

function OBJ.read(objective)
	local name = objective:name()

	if type(name) ~= "string" then
		return nil
	end

	return name,
		OBJ.number(objective:group_id(), 1),
		OBJ.number(objective:progression(), 0),
		OBJ.number(objective:second_progression(), 0),
		OBJ.number(objective:incremented_progression(), 0),
		OBJ.number(objective:max_incremented_progression(), 0),
		OBJ.number(objective:stage(), 1)
end

function OBJ.number(value, fallback)
	if type(value) ~= "number" or value ~= value then
		return fallback
	end

	return value
end

function OBJ.permille(value)
	local v = math_floor(value * 1000 + 0.5)

	if v < 0 then
		return 0
	elseif v > 65534 then
		return 65534
	end

	return v
end

function OBJ.counter(value)
	local v = math_floor(value + 0.5)

	if v < 0 then
		return 0
	elseif v > 65534 then
		return 65534
	end

	return v
end

function OBJ.emit(w, is_keyframe)
	local system = OBJ.mission_objective_system()

	if not system or not system.active_objectives then
		return
	end

	local active = system:active_objectives()

	local rows = {}
	local n = 0
	local changed = false

	for objective in pairs(active) do
		local name, group, progression, second, increment, max_increment, stage = OBJ.read(objective)

		if name then
			n = n + 1
			rows[n] = {
				name = name,
				group = OBJ.counter(group),
				progression = OBJ.permille(progression),
				second = OBJ.permille(second),
				increment = OBJ.counter(increment),
				max_increment = OBJ.counter(max_increment),
				stage = OBJ.counter(stage),
				extra = OBJ.read_extra(objective),
			}

			local key = name .. "/" .. tostring(rows[n].group)
			local previous = OBJ.state[key]

			if not previous or previous.progression ~= rows[n].progression or previous.second ~= rows[n].second
				or previous.increment ~= rows[n].increment or previous.max_increment ~= rows[n].max_increment
				or previous.stage ~= rows[n].stage or previous.extra.signature ~= rows[n].extra.signature then
				changed = true
			end

			rows[n].key = key
		end
	end

	local previous_count = 0

	for _ in pairs(OBJ.state) do
		previous_count = previous_count + 1
	end

	if previous_count ~= n then
		changed = true
	end

	if not changed and not is_keyframe then
		return
	end

	if n > 255 then
		n = 255
	end

	OBJ.state = {}

	for i = 1, n do
		local row = rows[i]
		local extra = row.extra

		row.name_id = W.strid(w, STRK.MISC, row.name)
		extra.ui_state_id = extra.ui_state and W.strid(w, STRK.MISC, extra.ui_state) or 0
		extra.header_id = extra.header and W.strid(w, STRK.MISC, extra.header) or 0
		extra.description_id = extra.description and W.strid(w, STRK.MISC, extra.description) or 0
	end

	W.objective(w, n)

	for i = 1, n do
		local row = rows[i]

		OBJ.state[row.key] = row

		W.objective_entry(w, row.name_id, row.group, row.progression, row.second,
			row.increment, row.max_increment, row.stage, row.extra)
	end
end

CAP.read_objective_extra = OBJ.read_extra

function CAP.sample(w, cfg, is_keyframe, sample_anim_vars, sample_hud)
	if sample_hud == nil then
		sample_hud = sample_anim_vars
	end

	local entities = CAP.entities
	local count = 0
	local aim_count = 0
	local maim_count = 0
	local session = CAP.aim_session()
	local abs_count = 0
	local dead_count = 0
	local player_count = 0
	local players = SCRATCH.players
	local pass = CAP.sample_pass + 1

	CAP.sample_pass = pass

	for i = 1, CAP.sampled_players do
		players[i] = nil
	end

	CAP.sampled_players = 0

	if is_keyframe and CAP.roster_restate_fn then
		CAP.roster_restate_fn(w)
	end

	for eid, ent in pairs(entities) do
		local unit = ent.unit

		if not Unit_alive(unit) then
			dead_count = dead_count + 1
			SCRATCH.dead[dead_count] = unit
		elseif not ent.resting or is_keyframe or (pass + eid) % C.RESTING_TURN_POLL == 0 then
			if ent.is_player then
				player_count = player_count + 1
				players[player_count] = ent
			end

			local px, py, pz = read_position(unit, ent.is_player)
			local nx = math_floor(px * POS_SCALE + 0.5)
			local ny = math_floor(py * POS_SCALE + 0.5)
			local nz = math_floor(pz * POS_SCALE + 0.5)
			local dx = nx - ent.x
			local dy = ny - ent.y
			local dz = nz - ent.z
			local rot, pyaw = nil, nil

			if px == px and (is_keyframe or not ent.static or dx ~= 0 or dy ~= 0 or dz ~= 0 or (pass + eid) % C.RESTING_TURN_POLL == 0) then
				rot = Unit_world_rotation(unit, 1)
				pyaw = Quaternion_yaw(rot)
			end

			if pyaw and pyaw == pyaw then
				local nyaw = quant_angle(pyaw)

				if is_keyframe then
					if ent.roster_index then
						W.roster(w, C.ROSTER_OP.BIND, ent.roster_index, eid)
					end

					if ent.minion_seed and CAP.seed_restate_fn then
						CAP.seed_restate_fn(w, ent)
					end

					W.spawn(w, eid, ent.etype, ent.name_id or 0, nx, ny, nz, nyaw, quant_angle(Quaternion_pitch(rot)), quant_angle(Quaternion_roll(rot)))

					if ent.keeper_slot then
						CAP.emit_companion_owner(w, ent)
					end

					if ent.look then
						CAP.emit_minion_look(w, ent)
					end

					if ent.pickup then
						CAP.emit_pickup_type(w, ent)
					end

					if ent.etype == ETYPE.MINION and CAP.minion_after_spawn_fn then
						CAP.minion_after_spawn_fn(w, ent)
					end
				elseif dx ~= 0 or dy ~= 0 or dz ~= 0 or nyaw ~= ent.yaw then
					if ent.full_rot or dx > DELTA_LIMIT or dx < -DELTA_LIMIT or dy > DELTA_LIMIT or dy < -DELTA_LIMIT or dz > DELTA_LIMIT or dz < -DELTA_LIMIT then
						abs_count = abs_count + 1
						SCRATCH.abs_eid[abs_count] = ent.eid
						SCRATCH.abs_x[abs_count] = nx
						SCRATCH.abs_y[abs_count] = ny
						SCRATCH.abs_z[abs_count] = nz
						SCRATCH.abs_yaw[abs_count] = nyaw
						SCRATCH.abs_pitch[abs_count] = quant_angle(Quaternion_pitch(rot))
						SCRATCH.abs_roll[abs_count] = quant_angle(Quaternion_roll(rot))
					else
						count = count + 1
						SCRATCH.eid[count] = eid
						SCRATCH.dx[count] = dx
						SCRATCH.dy[count] = dy
						SCRATCH.dz[count] = dz
						SCRATCH.yaw[count] = nyaw
					end
				end

				ent.resting = ent.static and dx == 0 and dy == 0 and dz == 0 and nyaw == ent.yaw or nil
				ent.x = nx
				ent.y = ny
				ent.z = nz
				ent.yaw = nyaw

				if ent.breed and ent.aims ~= false then
					local mx, my, mz = CAP.read_minion_aim(ent, unit, session)

					if mx and (is_keyframe or CAP.minion_aim_moved(ent, mx, my, mz)) then
						maim_count = maim_count + 1
						SCRATCH.maim_eid[maim_count] = eid
						SCRATCH.maim_x[maim_count] = mx
						SCRATCH.maim_y[maim_count] = my
						SCRATCH.maim_z[maim_count] = mz
						ent.maim_x = mx
						ent.maim_y = my
						ent.maim_z = mz
					end
				end

				if ent.is_player then
					local ax, ay, az = CAP.read_aim_offset(ent, unit, px, py, pz)

					if ax then
						local qx = CAP.clamp_offset(quant_pos(ax))
						local qy = CAP.clamp_offset(quant_pos(ay))
						local qz = CAP.clamp_offset(quant_pos(az))

						if is_keyframe or qx ~= ent.aim_x or qy ~= ent.aim_y or qz ~= ent.aim_z then
							aim_count = aim_count + 1
							SCRATCH.aim_eid[aim_count] = eid
							SCRATCH.aim_x[aim_count] = qx
							SCRATCH.aim_y[aim_count] = qy
							SCRATCH.aim_z[aim_count] = qz
							ent.aim_x = qx
							ent.aim_y = qy
							ent.aim_z = qz
						end
					end
				end
			end
		end
	end

	if maim_count > 0 then
		W.minion_aim(w, maim_count)

		for i = 1, maim_count do
			W.minion_aim_entry(w, SCRATCH.maim_eid[i], SCRATCH.maim_x[i], SCRATCH.maim_y[i], SCRATCH.maim_z[i])
		end
	end

	if aim_count > 0 then
		W.aim(w, aim_count)

		for i = 1, aim_count do
			W.aim_entry(w, SCRATCH.aim_eid[i], SCRATCH.aim_x[i], SCRATCH.aim_y[i], SCRATCH.aim_z[i])
		end
	end

	if count > 0 then
		W.begin_move(w, count)

		for i = 1, count do
			W.move_entry(w, SCRATCH.eid[i], SCRATCH.dx[i], SCRATCH.dy[i], SCRATCH.dz[i], SCRATCH.yaw[i])
		end
	end

	for i = 1, abs_count do
		W.move_abs(w, SCRATCH.abs_eid[i], SCRATCH.abs_x[i], SCRATCH.abs_y[i], SCRATCH.abs_z[i], SCRATCH.abs_yaw[i], SCRATCH.abs_pitch[i], SCRATCH.abs_roll[i])
	end

	if sample_hud then
		for i = 1, player_count do
			local ent = players[i]

			if is_keyframe then
				ent.wielded = nil
				ent.char_state = nil
				ent.hud_health = nil
				ent.hud_ability_full = nil
				ent.hud_max_clip = nil
				ent.slot_ammo = nil
				ent.carried = nil
				ent.hud_corruption = nil
				ent.hud_peril = nil
				ent.hud_stamina = nil
				ent.hud_stamina_max = nil
				ent.hud_stamina_flags = nil
				ent.hud_buffs_restate = true
				ent.hud_dodge_left = nil
				ent.hud_dodge_max = nil
				ent.hud_dodge_flags = nil
				ent.hud_action_template = nil
				ent.hud_crit = nil
				ent.third_person = nil
				ent.camera_node = nil
				ent.camera_tree = nil
				ent.hud_max_toughness = nil
				ent.hud_max_toughness_visual = nil
				ent.hud_max_health = nil
				ent.hud_specials = nil
				ent.respawn_in = nil
			end

			emit_wield(w, ent, read_wielded_slot(ent.unit))
			emit_player_state(w, ent)
			emit_player_hud(w, ent)
			emit_player_corruption(w, ent)
			local gauges = is_keyframe or (pass + ent.eid) % C.GAUGE_POLL == 0

			CAP.emit_player_peril(w, ent)

			if gauges then
				CAP.emit_player_stamina(w, ent)
				CAP.emit_player_buffs(w, ent)
				CAP.emit_player_dodge(w, ent)
			end

			CAP.emit_player_action(w, ent)

			if gauges then
				CAP.emit_player_crit(w, ent)
			end

			CAP.emit_player_carried(w, ent)
			CAP.emit_player_slot_ammo(w, ent)
			emit_respawn(w, ent, is_keyframe)
			emit_machine(w, ent, is_keyframe)
			emit_view_mode(w, ent, is_keyframe)
			CAP.emit_camera_node(w, ent, is_keyframe)

			if gauges then
				CAP.emit_player_toughness(w, ent, is_keyframe)
			end
			CAP.emit_weapon_special(w, ent, is_keyframe)
			CAP.emit_weapon_charge(w, ent, is_keyframe)
			CAP.emit_player_aim(w, ent, is_keyframe)
			CAP.emit_player_look(w, ent, is_keyframe)
		end
	end

	if sample_hud then
		emit_bosses(w, is_keyframe)
		OBJ.emit(w, is_keyframe)
		emit_absent_respawns(w, is_keyframe)
	end

	if sample_anim_vars then
		for _, ent in pairs(entities) do
			local vars = ent.anim_vars

			if not vars and ent.anim_var_names and Unit_alive(ent.unit) then
				vars = resolve_anim_vars(ent.unit, nil, nil, ent.anim_var_names)
				ent.anim_vars = vars

				if vars and not ent.last_var then
					ent.last_var = {}
				end
			end

			if vars and Unit_alive(ent.unit) then
				local unit = ent.unit
				local last = ent.last_var
				local n = 0
				local var_count = Unit_animation_variable_count(unit)

				for i = 1, vars.n do
					local index = vars[i]
					local value = index < var_count and Unit_animation_get_variable(unit, index)

					if value then
						local prev = last[index]

						if is_keyframe or prev == nil or (value - prev > 0.01 or prev - value > 0.01) then
							n = n + 1
							SCRATCH.var_idx[n] = index
							SCRATCH.var_val[n] = value
							last[index] = value
						end
					end
				end

				if n > 0 then
					W.anim_vars(w, ent.eid, SCRATCH.var_idx, SCRATCH.var_val, n)
				end
			end
		end
	end

	if is_keyframe then
		for _, ent in pairs(entities) do
			if ent.last_anim and Unit_alive(ent.unit) then
				W.anim_restate(w, ent.eid, ent.last_anim)
			end
		end

		for _, ent in pairs(entities) do
			local gibs = ent.gibs

			if gibs and Unit_alive(ent.unit) then
				for i = 1, #gibs do
					local g = gibs[i]

					W.gib(w, ent.eid, g[1], g[2], g[3], g[4], g[5], g[6])
				end
			end
		end

		for _, ent in pairs(entities) do
			if (ent.breed or ent.anim_vars) and Unit_alive(ent.unit) and Unit_has_animation_state_machine(ent.unit) then
				local state = Unit_animation_get_state(ent.unit)

				if state then
					W.anim_state(w, ent.eid, state, Unit_animation_get_seeds(ent.unit),
						ent.machine and W.strid(w, STRK.MACHINE, ent.machine) or 0)
				end
			end
		end
	end

	for i = 1, dead_count do
		CAP.note_despawn(w, SCRATCH.dead[i])

		SCRATCH.dead[i] = nil
	end

	CAP.sampled_players = player_count

	return count
end

function CAP.live_count()
	local n = 0

	for _ in pairs(CAP.entities) do
		n = n + 1
	end

	return n
end

return CAP
