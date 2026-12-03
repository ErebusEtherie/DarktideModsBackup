local mod = get_mod("Replays")

local C = mod.rec.const
local CAP = mod.rec.capture

local H = {}

local UI_SOUND_PREFIX = "wwise/events/ui/"

local REC = nil
local armed = false

local persist = mod:persistent_table("replays_swaps")

persist.originals = persist.originals or {}
persist.rebound = persist.rebound or {}

local originals = persist.originals
local source_unit = {}
local source_x = {}
local source_y = {}
local source_z = {}
local source_key = {}
local next_source_key = 1
local fp_units = {}
local sound_units = {}
local unit_sounds = {}

H.source_unit = source_unit

function H.set_recorder(recorder)
	REC = recorder
end

function H.register_first_person_unit(unit, eid)
	if unit then
		fp_units[unit] = eid
		H.speed_watch[unit] = nil
	end
end

H.speed_watch = setmetatable({}, { __mode = "k" })
H.impact_depth = 0

function H.finish_impact(...)
	H.impact_depth = math.max(H.impact_depth - 1, 0)

	return ...
end

function H.forget_speed_watch(unit)
	if unit then
		H.speed_watch[unit] = nil
	end
end

function H.watch_variables(unit, names, watch, eid, first_person)
	for i = 1, #names do
		local index = Unit.animation_find_variable(unit, names[i])

		if type(index) == "number" then
			watch = watch or { eid = eid, first_person = first_person }
			watch[index] = names[i]
		end
	end

	return watch
end

function H.speed_watch_for(unit)
	local eid, first_person = nil, false
	local ent = CAP.by_unit[unit]

	if ent and (ent.etype == C.ETYPE.PLAYER or ent.etype == C.ETYPE.PLAYER_LOCAL) then
		eid = ent.eid
	elseif fp_units[unit] then
		eid, first_person = fp_units[unit], true
	end

	local watch = false

	if eid then
		watch = H.watch_variables(unit, C.ANIM_SPEED_VARIABLES, watch, eid, first_person)

		if first_person then
			watch = H.watch_variables(unit, C.FIRST_PERSON_SPEED_VARIABLES, watch, eid, first_person)
		end
	end

	H.speed_watch[unit] = watch

	return watch
end

function H.sound_unit_owner(unit)
	local ent = CAP.by_unit[unit]

	if ent then
		return ent.eid
	end

	return fp_units[unit] or sound_units[unit]
end

function H.register_sound_source_id(id, unit)
	if type(id) ~= "number" or not unit then
		return
	end

	local existing = source_unit[id]

	if existing == nil then
		source_unit[id] = unit

		return
	end

	if existing == unit then
		return
	end

	local owner = H.sound_unit_owner(unit)
	local previous = H.sound_unit_owner(existing)

	if owner == nil or previous == nil or owner == previous then
		return
	end

	local old_key = source_key[id]

	if old_key and REC and REC.forget_source_dressing then
		REC.forget_source_dressing(old_key)
	end

	source_unit[id] = unit
	source_x[id], source_y[id], source_z[id] = nil, nil, nil
	source_key[id] = nil
end

function H.register_sound_unit(unit, eid)
	if unit and eid then
		sound_units[unit] = eid
	end
end

function H.clear_first_person_units()
	fp_units = {}
	sound_units = {}
end

function H.read_vector(v)
	if type(v) ~= "userdata" or Script.type_name(v) ~= "Vector3" then
		return false
	end

	return true, v.x, v.y, v.z
end

local function swap(tbl, name, wrapper)
	local orig = tbl[name]

	if type(orig) ~= "function" then
		return false
	end

	originals[#originals + 1] = { tbl, name, orig, wrapper }
	tbl[name] = wrapper

	local own = H.own_wrappers

	if own then
		own[wrapper] = true
	end

	return true
end

local function unswap()
	for i = #originals, 1, -1 do
		local entry = originals[i]

		if entry[1][entry[2]] == entry[4] then
			entry[1][entry[2]] = entry[3]
		end

		originals[i] = nil
	end

	local rebound = persist.rebound

	for i = #rebound, 1, -1 do
		local entry = rebound[i]
		local _, current = debug.getupvalue(entry[1], entry[2])

		if current == entry[4] then
			debug.setupvalue(entry[1], entry[2], entry[3])
		end

		rebound[i] = nil
	end
end

if #originals > 0 or #persist.rebound > 0 then
	unswap()
end

H.CACHED_PARTICLE_CALLS = {
	{
		"scripts/extension_systems/visual_loadout/wieldable_slot_scripts/chain_lightning_link_effects",
		{
			World_create_particles = "create_particles",
			World_move_particles = "move_particles",
			World_set_particles_variable = "set_particles_variable",
			World_stop_spawning_particles = "stop_spawning_particles",
		},
	},
	{
		"scripts/extension_systems/fx/player_unit_fx_extension",
		{
			World_set_particles_variable = "set_particles_variable",
			World_set_particles_material_scalar = "set_particles_material_scalar",
		},
	},
	{
		"scripts/extension_systems/visual_loadout/equipment_component",
		{ unit_flow_event = "flow_event" },
		"Unit",
	},
	{
		"scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout",
		{ unit_flow_event = "flow_event" },
		"Unit",
	},
	{
		"scripts/script_flow_nodes/flow_callbacks",
		{ unit_flow_event = "flow_event" },
		"Unit",
	},
	{
		"scripts/managers/level_object_set/level_object_set_manager",
		{ Unit_flow_event = "flow_event" },
		"Unit",
	},
}

function H.find_upvalues(root, wanted)
	local found = {}
	local seen = {}
	local left = 0

	for _ in pairs(wanted) do
		left = left + 1
	end

	local scan_table

	local function scan_function(fn, depth)
		if left == 0 or seen[fn] or depth > 3 then
			return
		end

		seen[fn] = true

		local i = 1

		while left > 0 do
			local name, value = debug.getupvalue(fn, i)

			if name == nil then
				break
			end

			if wanted[name] and not found[name] then
				found[name] = { fn, i, value }
				left = left - 1
			elseif type(value) == "function" then
				scan_function(value, depth + 1)
			elseif type(value) == "table" then
				scan_table(value, depth + 1)
			end

			i = i + 1
		end
	end

	scan_table = function(tbl, depth)
		if left == 0 or seen[tbl] or depth > 2 then
			return
		end

		seen[tbl] = true

		for _, value in pairs(tbl) do
			if left == 0 then
				return
			end

			if type(value) == "function" then
				scan_function(value, depth)
			end
		end
	end

	scan_table(root, 0)

	return found
end

H.own_wrappers = setmetatable({}, { __mode = "k" })

function H.rebind_cached_calls()
	local rebound = persist.rebound
	local factories = H.cached_wrappers or {}
	local own = H.own_wrappers
	local count = 0

	for _, spec in ipairs(H.CACHED_PARTICLE_CALLS) do
		local root = require(spec[1])

		if type(root) == "table" then
			local owner = spec[3] == "Unit" and Unit or World

			for upname, hit in pairs(H.find_upvalues(root, spec[2])) do
				local factory = factories[spec[2][upname]]
				local fn, index, value = hit[1], hit[2], hit[3]

				if factory and type(value) == "function" and not own[value] and value ~= rawget(owner, spec[2][upname]) then
					local wrapper = factory(value)

					own[wrapper] = true

					if debug.setupvalue(fn, index, wrapper) then
						rebound[#rebound + 1] = { fn, index, value, wrapper }
						count = count + 1
					end
				end
			end
		end
	end

	return count
end

local function reset_sources()
	unit_sounds = {}
	source_unit = {}
	source_x = {}
	source_y = {}
	source_z = {}
	source_key = {}
	next_source_key = 1
	H.source_unit = source_unit
end

local function key_of(id)
	local key = source_key[id]

	if key then
		return key
	end

	if next_source_key >= C.MAX_SOUND_SOURCES then
		return nil
	end

	key = next_source_key
	next_source_key = key + 1
	source_key[id] = key

	return key
end

function H.source_key_of(id)
	if not id then
		return 0
	end

	return key_of(id) or 0
end

function H.sound_eid_for(unit)
	return unit and (fp_units[unit] or sound_units[unit]) or nil
end

function H.get_level_lookup()
	local lookup = H.level_lookup

	if lookup then
		return lookup
	end

	lookup = rawget(Managers.state.unit_spawner, "_level_unit_index_lookup")

	H.level_lookup = lookup

	return lookup
end

function H.arm()
	if armed then
		return
	end

	if not REC then
		return
	end

	armed = true

	reset_sources()

	H.speed_watch = setmetatable({}, { __mode = "k" })

	local o_anim_event = Unit.animation_event
	local o_set_variable = Unit.animation_set_variable
	local o_anim_event_by_index = Unit.animation_event_by_index
	local o_create_particles = World.create_particles
	local o_link_particles = World.link_particles
	local o_destroy_particles = World.destroy_particles
	local o_destroy_unit = World.destroy_unit
	local o_stop_spawning = World.stop_spawning_particles
	local o_move_particles = World.move_particles
	local o_particles_variable = World.set_particles_variable
	local o_play_simple = Unit.play_simple_animation
	local o_set_state_machine = Unit.set_animation_state_machine
	local o_set_state = Unit.animation_set_state
	local o_blend_base_layer = Unit.set_animation_state_machine_blend_base_layer
	local o_trigger_event = WwiseWorld.trigger_resource_event
	local o_stop_event = WwiseWorld.stop_event
	local o_set_switch = WwiseWorld.set_switch
	local o_set_source_parameter = WwiseWorld.set_source_parameter
	local o_auto_source = WwiseWorld.make_auto_source
	local o_manual_source = WwiseWorld.make_manual_source

	H.level_lookup = nil

	local type = type
	local sub = string.sub

	local Unit_animation_event_count = Unit.animation_event_count

	local function is_missing_event(unit, index)
		local count = Unit_animation_event_count(unit)

		if type(count) == "number" and index >= count then
			return true
		end

		return false
	end

	local function note_anim(unit, index)
		local ent = CAP.by_unit[unit]

		if ent then
			if not index or is_missing_event(unit, index) then
				return
			end

			ent.last_anim = index

			REC.on_anim_event(ent.eid, index, false, H.name_for_index(unit, index))

			return
		end

		local eid = fp_units[unit]

		if eid then
			if not index or is_missing_event(unit, index) then
				return
			end

			REC.on_anim_event(eid, index, true, H.name_for_index(unit, index))

			return
		end

		local pending = CAP.pending_units

		if index and pending and pending[unit] then
			if not is_missing_event(unit, index) then
				CAP.hold_spawn_anim(unit, index, H.name_for_index(unit, index))
			end

			return
		end

		local lookup = H.get_level_lookup()

		if lookup then
			local level_index = lookup[unit]

			if level_index then
				REC.on_level_anim(level_index, index, H.name_for_index(unit, index))
			end
		end
	end

	local function note_machine(unit, machine_name)
		if type(machine_name) ~= "string" then
			return
		end

		H.speed_watch[unit] = nil

		local ent = CAP.by_unit[unit]

		if ent then
			ent.machine = machine_name

			REC.on_anim_machine(ent.eid, machine_name, false)

			return
		end

		local eid = fp_units[unit]

		if eid then
			REC.on_anim_machine(eid, machine_name, true)
		end
	end

	swap(Unit, "set_animation_state_machine", function(...)
		if REC.active then
			local unit, machine_name = ...

			note_machine(unit, machine_name)
		end

		return o_set_state_machine(...)
	end)

	swap(Unit, "set_animation_state_machine_blend_base_layer", function(...)
		if REC.active then
			local unit, machine_name = ...

			note_machine(unit, machine_name)
		end

		return o_blend_base_layer(...)
	end)

	swap(Unit, "animation_set_state", function(...)
		if REC.active then
			CAP.hold_spawn_pose(...)
		end

		return o_set_state(...)
	end)

	local named_index_unit = nil
	local named_index_value = nil
	local named_index_name = nil

	local function after_named_event(unit, name, index, ...)
		if type(name) == "string" and type(index) == "number" then
			named_index_unit = unit
			named_index_value = index
			named_index_name = name
		end

		if REC.active then
			note_anim(unit, index)
		end

		return index, ...
	end

	function H.name_for_index(unit, index)
		if named_index_unit == unit and named_index_value == index then
			return named_index_name
		end

		return nil
	end

	swap(Unit, "animation_event", function(...)
		local unit, name = ...

		return after_named_event(unit, name, o_anim_event(...))
	end)

	if o_set_variable then
		swap(Unit, "animation_set_variable", function(...)
			if REC.active then
				local unit, index, value = ...
				local watch = H.speed_watch[unit]

				if watch == nil then
					watch = H.speed_watch_for(unit)
				end

				if watch and watch[index] then
					REC.on_anim_speed(watch.eid, watch.first_person, watch[index], value)
				end
			end

			return o_set_variable(...)
		end)
	end

	swap(Unit, "animation_event_by_index", function(...)
		if REC.active then
			local unit, index = ...

			note_anim(unit, index)
		end

		return o_anim_event_by_index(...)
	end)

	local function note_simple_anim(unit, from, to, speed)
		local ent = CAP.by_unit[unit]

		if ent then
			REC.on_simple_anim(nil, ent.eid, from, to, speed, to ~= nil)

			return
		end

		local lookup = H.get_level_lookup()
		local level_index = lookup and lookup[unit]

		if level_index then
			REC.on_simple_anim(level_index, nil, from, to, speed, to ~= nil, Unit.id_string(unit))
		end
	end

	if o_play_simple then
		swap(Unit, "play_simple_animation", function(...)
			if REC.active then
				local unit, from, to, _, speed = ...

				note_simple_anim(unit, from, to, speed)
			end

			return o_play_simple(...)
		end)
	end

	local function after_create_particles(name, position, rotation, scale, id, ...)
		if REC.active and REC.record_vfx then
			REC.on_particle(id, name, position, rotation, scale)
		end

		return id, ...
	end

	local function note_unit_destroyed(unit)
		local held = unit_sounds[unit]

		if not held then
			return
		end

		unit_sounds[unit] = nil

		local stopped = 0

		for playing_id in pairs(held) do
			REC.on_sound_stop(playing_id)

			stopped = stopped + 1
		end
	end

	if o_destroy_unit then
		swap(World, "destroy_unit", function(...)
			if REC.active and REC.record_sound then
				local _, unit = ...

				note_unit_destroyed(unit)
			end

			return o_destroy_unit(...)
		end)
	end

	local cached_wrappers = {}

	H.cached_wrappers = cached_wrappers

	cached_wrappers.create_particles = function(target)
		return function(...)
			local _, name, position, rotation, scale = ...

			return after_create_particles(name, position, rotation, scale, target(...))
		end
	end

	swap(World, "create_particles", cached_wrappers.create_particles(o_create_particles))

	swap(World, "link_particles", function(...)
		if REC.active and REC.record_vfx then
			local _, particle_id, unit, node, pose = ...
			local ent = CAP.by_unit[unit]
			local eid = ent and ent.eid or nil

			REC.on_particle_link_pose(particle_id, pose)

			local pending = CAP.pending_units

			if not eid and unit ~= nil and pending and pending[unit] then
				if CAP.hold_spawn_link(unit, particle_id, node) then
					return o_link_particles(...)
				end
			end

			if not eid then
				eid = H.sound_eid_for(unit)
			end

			local piece = REC.pieces and REC.pieces[unit]

			if piece then
				REC.on_particle_piece(particle_id, piece, node)
			end

			REC.on_particle_link(particle_id, eid, node)
		end

		return o_link_particles(...)
	end)

	local o_surface_effect = World.set_particles_surface_effect

	if o_surface_effect then
		swap(World, "set_particles_surface_effect", function(...)
			if REC.active and REC.record_vfx then
				local _, particle_id, unit = ...
				local ent = CAP.by_unit[unit]
				local eid = ent and ent.eid or H.sound_eid_for(unit)

				REC.on_particle_surface(particle_id, eid)
			end

			return o_surface_effect(...)
		end)
	end

	local o_set_visibility = Unit.set_visibility
	local o_set_scalar_for_material = Unit.set_scalar_for_material

	if o_set_visibility then
		swap(Unit, "set_visibility", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, group, visible = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_visibility(unit, piece, group, visible)
				end
			end

			return o_set_visibility(...)
		end)
	end

	if o_set_scalar_for_material then
		swap(Unit, "set_scalar_for_material", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, material_slot, variable, value = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_material(unit, piece, material_slot, variable, value)
				end
			end

			return o_set_scalar_for_material(...)
		end)
	end

	local o_set_scalar_for_materials = Unit.set_scalar_for_materials
	local o_set_vector2_for_material = Unit.set_vector2_for_material

	if o_set_scalar_for_materials then
		swap(Unit, "set_scalar_for_materials", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, variable, value, recursive = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_materials(unit, piece, variable, value, recursive)
				end
			end

			return o_set_scalar_for_materials(...)
		end)
	end

	if o_set_vector2_for_material then
		swap(Unit, "set_vector2_for_material", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, material_slot, variable, vector = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_vector2(unit, piece, material_slot, variable, vector)
				end
			end

			return o_set_vector2_for_material(...)
		end)
	end

	local o_material_v3 = Unit.set_vector3_for_materials

	if o_material_v3 then
		swap(Unit, "set_vector3_for_materials", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, name, value, recursive = ...

				if REC.record_vfx and CAP.by_unit[unit] then
					REC.on_unit_material(unit, name, value)
				end

				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_vector(unit, piece, C.PIECE_VECTOR_KIND.ALL3, nil, name, value, recursive)
				end
			end

			return o_material_v3(...)
		end)
	end

	local o_material_v4 = Unit.set_vector4_for_materials

	if o_material_v4 then
		swap(Unit, "set_vector4_for_materials", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, name, value, recursive = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_vector4(unit, piece, name, value, recursive)
				end
			end

			return o_material_v4(...)
		end)
	end

	local o_material_tree = Unit.set_vector3_for_materials_in_unit_and_childs

	if o_material_tree then
		swap(Unit, "set_vector3_for_materials_in_unit_and_childs", function(...)
			if REC.active and REC.record_vfx then
				local unit, name, value = ...

				if CAP.by_unit[unit] then
					REC.on_unit_material(unit, name, value, true)
				end
			end

			return o_material_tree(...)
		end)
	end

	local o_vector3_single = Unit.set_vector3_for_material
	local o_vector2_all = Unit.set_vector2_for_materials

	if o_vector3_single then
		swap(Unit, "set_vector3_for_material", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, material_slot, variable, value = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_vector(unit, piece, C.PIECE_VECTOR_KIND.SINGLE3, material_slot, variable, value, false)
				end
			end

			return o_vector3_single(...)
		end)
	end

	if o_vector2_all then
		swap(Unit, "set_vector2_for_materials", function(...)
			local gate = H.piece_gate

			if gate then
				local unit = ...

				if gate(unit) then
					return
				end
			end

			if REC.active then
				local unit, variable, value, recursive = ...
				local piece = REC.pieces and REC.pieces[unit]

				if piece then
					REC.on_piece_vector(unit, piece, C.PIECE_VECTOR_KIND.ALL2, nil, variable, value, recursive)
				end
			end

			return o_vector2_all(...)
		end)
	end

	local o_flow_event = Unit.flow_event

	cached_wrappers.flow_event = function(target)
		return function(...)
			if REC.active then
				local unit, event = ...
				local ent = CAP.by_unit[unit]

				if ent then
					REC.on_entity_flow(ent, event)
				else
					local piece = REC.pieces and REC.pieces[unit]

					if piece then
						REC.on_piece_flow(unit, piece, event)
					end
				end
			end

			return target(...)
		end
	end

	if o_flow_event then
		swap(Unit, "flow_event", cached_wrappers.flow_event(o_flow_event))
	end

	local o_global_parameter = WwiseWorld.set_global_parameter

	if o_global_parameter then
		swap(WwiseWorld, "set_global_parameter", function(...)
			if REC.active then
				local _, name, value = ...

				if C.MUSIC_PARAMETERS[name] then
					REC.on_music_parameter(name, value)
				end
			end

			return o_global_parameter(...)
		end)
	end

	if rawget(_G, "Light") then
		local o_light_enabled = Light.set_enabled
		local o_light_intensity = Light.set_intensity
		local o_light_filter = Light.set_color_filter

		if o_light_enabled then
			swap(Light, "set_enabled", function(...)
				if REC.active then
					local light, enabled = ...
					local owner = REC.entity_lights[light]

					if owner then
						REC.on_entity_light(owner, C.LIGHT_KIND.ENABLED, enabled and 1 or 0, 0, 0)
					end
				end

				return o_light_enabled(...)
			end)
		end

		if o_light_intensity then
			swap(Light, "set_intensity", function(...)
				if REC.active then
					local light, value = ...
					local owner = REC.entity_lights[light]

					if owner and type(value) == "number" then
						REC.on_entity_light(owner, C.LIGHT_KIND.INTENSITY, value, 0, 0)
					end
				end

				return o_light_intensity(...)
			end)
		end

		if o_light_filter then
			swap(Light, "set_color_filter", function(...)
				if REC.active then
					local light, color = ...
					local owner = REC.entity_lights[light]

					if owner then
						REC.on_entity_light(owner, C.LIGHT_KIND.COLOR_FILTER, color.x, color.y, color.z)
					end
				end

				return o_light_filter(...)
			end)
		end

		local o_falloff_start = Light.set_falloff_start
		local o_falloff_end = Light.set_falloff_end

		if o_falloff_start and Light.falloff_end then
			swap(Light, "set_falloff_start", function(...)
				if REC.active then
					local light, value = ...
					local owner = REC.entity_lights[light]

					if owner and type(value) == "number" then
						REC.on_entity_light(owner, C.LIGHT_KIND.FALLOFF, value, Light.falloff_end(light), 0)
					end
				end

				return o_falloff_start(...)
			end)
		end

		if o_falloff_end and Light.falloff_start then
			swap(Light, "set_falloff_end", function(...)
				if REC.active then
					local light, value = ...
					local owner = REC.entity_lights[light]

					if owner and type(value) == "number" then
						REC.on_entity_light(owner, C.LIGHT_KIND.FALLOFF, Light.falloff_start(light), value, 0)
					end
				end

				return o_falloff_end(...)
			end)
		end
	end

	swap(World, "destroy_particles", function(...)
		if REC.active and REC.record_vfx then
			local _, particle_id = ...

			REC.on_particle_stop(particle_id, C.PARTICLE_STOP_MODE.DESTROY)
		end

		return o_destroy_particles(...)
	end)

	cached_wrappers.stop_spawning_particles = function(target)
		return function(...)
			if REC.active and REC.record_vfx then
				local _, particle_id = ...

				REC.on_particle_stop(particle_id, C.PARTICLE_STOP_MODE.STOP_SPAWNING)
			end

			return target(...)
		end
	end

	cached_wrappers.move_particles = function(target)
		return function(...)
			if REC.active and REC.record_vfx then
				local _, particle_id, position, rotation = ...

				REC.on_particle_move(particle_id, position, rotation)
			end

			return target(...)
		end
	end

	cached_wrappers.set_particles_variable = function(target)
		return function(...)
			if REC.active and REC.record_vfx then
				local _, particle_id, index, value = ...

				REC.on_particle_var(particle_id, index, value)
			end

			return target(...)
		end
	end

	swap(World, "stop_spawning_particles", cached_wrappers.stop_spawning_particles(o_stop_spawning))
	swap(World, "move_particles", cached_wrappers.move_particles(o_move_particles))

	if o_particles_variable then
		swap(World, "set_particles_variable", cached_wrappers.set_particles_variable(o_particles_variable))
	end

	local PMK = C.PARTICLE_MATERIAL_KIND

	local function wrap_particle_material(name, kind)
		local original = rawget(World, name)

		if type(original) ~= "function" then
			return
		end

		cached_wrappers[name] = function(target)
			return function(...)
				if REC.active and REC.record_vfx then
					local _, particle_id, cloud, variable, value = ...

					REC.on_particle_material(particle_id, kind, cloud, variable, value)
				end

				return target(...)
			end
		end

		swap(World, name, cached_wrappers[name](original))
	end

	wrap_particle_material("set_particles_material_scalar", PMK.SCALAR)
	wrap_particle_material("set_particles_material_vector2", PMK.VECTOR2)
	wrap_particle_material("set_particles_material_vector3", PMK.VECTOR3)
	wrap_particle_material("set_particles_material_vector4", PMK.VECTOR4)

	local o_emit_rate = World.set_particles_emit_rate_multiplier

	if o_emit_rate then
		swap(World, "set_particles_emit_rate_multiplier", function(...)
			if REC.active and REC.record_vfx then
				local _, particle_id, multiplier, cloud = ...

				REC.on_particle_material(particle_id, PMK.EMIT_RATE, cloud, nil, multiplier)
			end

			return o_emit_rate(...)
		end)
	end

	local o_custom_fov = World.set_particles_use_custom_fov

	if o_custom_fov then
		swap(World, "set_particles_use_custom_fov", function(...)
			if REC.active and REC.record_vfx then
				local _, particle_id, enabled = ...

				REC.on_particle_material(particle_id, PMK.CUSTOM_FOV, nil, nil, enabled)
			end

			return o_custom_fov(...)
		end)
	end

	H.rebind_cached_calls()

	local function remember_source(id, a)
		if not id then
			return
		end

		local existing = source_key[id]

		if existing then
			REC.forget_source_dressing(existing)
		end

		source_unit[id], source_x[id], source_y[id], source_z[id] = nil, nil, nil, nil

		if a == nil then
			return
		end

		if CAP.by_unit[a] then
			source_unit[id] = a

			return
		end

		local ok, x, y, z = H.read_vector(a)

		if ok then
			source_x[id] = x
			source_y[id] = y
			source_z[id] = z
		else
			source_unit[id] = a
		end
	end

	local function after_make_source(a, id, ...)
		if armed then
			remember_source(id, a)
		end

		return id, ...
	end

	swap(WwiseWorld, "make_auto_source", function(...)
		local _, a = ...

		return after_make_source(a, o_auto_source(...))
	end)

	swap(WwiseWorld, "make_manual_source", function(...)
		local _, a = ...

		return after_make_source(a, o_manual_source(...))
	end)

	local function unit_fallback(unit)
		local eid = fp_units[unit] or sound_units[unit]

		if eid then
			return eid
		end

		local lookup = POSITION_LOOKUP
		local pos = lookup and lookup[unit]

		if pos then
			local ok, x, y, z = H.read_vector(pos)

			if ok then
				return nil, x, y, z
			end
		end

		if Unit.alive(unit) then
			local ok, x, y, z = H.read_vector(Unit.world_position(unit, 1))

			if ok then
				return nil, x, y, z
			end
		end

		return nil
	end

	local function owner_eid()
		local owner = H.sound_owner_unit
		local ent = owner and CAP.by_unit[owner]

		if ent then
			return ent.eid
		end

		return nil
	end

	local function note_sound(event_name, playing_id, a)
		local t = type(a)
		local exclusive = H.in_exclusive == true

		if t == "number" then
			local key = key_of(a)
			local unit = source_unit[a]

			if unit then
				local ent = CAP.by_unit[unit]

				if ent then
					REC.on_sound(event_name, playing_id, ent.eid, nil, nil, nil, false, key, exclusive)
				else
					if playing_id then
						local held = unit_sounds[unit]

						if not held then
							held = {}
							unit_sounds[unit] = held
						end

						held[playing_id] = true
					end

					local eid, x, y, z = unit_fallback(unit)

					REC.on_sound(event_name, playing_id, eid or owner_eid(),
						x or source_x[a], y or source_y[a], z or source_z[a], false, key, exclusive)
				end
			else
				REC.on_sound(event_name, playing_id, owner_eid(), source_x[a], source_y[a], source_z[a], false, key,
					exclusive)
			end
		elseif t == "userdata" then
			REC.on_sound_userdata(event_name, playing_id, a, exclusive and owner_eid() or nil, exclusive)
		elseif a == nil then
			REC.on_sound(event_name, playing_id, owner_eid(), nil, nil, nil, true, nil, exclusive)
		end
	end

	local function after_trigger_event(event_name, a, playing_id, ...)
		if REC.active and REC.record_sound and H.impact_depth == 0 then
			if type(event_name) == "string" and sub(event_name, 1, 16) ~= UI_SOUND_PREFIX then
				note_sound(event_name, playing_id, a)
			end
		end

		return playing_id, ...
	end

	swap(WwiseWorld, "trigger_resource_event", function(...)
		local _, event_name, a = ...

		return after_trigger_event(event_name, a, C.handoff(o_trigger_event, ...))
	end)

	swap(WwiseWorld, "set_switch", function(...)
		if REC.active and REC.record_sound and H.impact_depth == 0 then
			local _, group, state, source = ...

			REC.on_sound_switch(H.source_key_of(source), group, state)
		end

		return o_set_switch(...)
	end)

	swap(WwiseWorld, "set_source_parameter", function(...)
		if REC.active and REC.record_sound and H.impact_depth == 0 then
			local _, source, name, value = ...

			REC.on_sound_param(H.source_key_of(source), name, value)
		end

		return o_set_source_parameter(...)
	end)

	swap(WwiseWorld, "stop_event", function(...)
		if REC.active and REC.record_sound then
			local _, playing_id = ...

			REC.on_sound_stop(playing_id)
		end

		return o_stop_event(...)
	end)
end

function H.disarm()
	if not armed then
		return
	end

	armed = false

	unswap()
	reset_sources()
	H.clear_first_person_units()
end

local OWNED_SOUND_METHODS = {
	"trigger_wwise_event",
	"trigger_wwise_event_synced",
	"trigger_wwise_event_with_source",
	"trigger_wwise_events_local_only",
	"trigger_wwise_events_local_and_husk",
	"trigger_gear_wwise_event",
	"trigger_gear_wwise_event_with_source",
	"trigger_gear_wwise_event_with_position",
	"trigger_exclusive_wwise_event",
	"trigger_exclusive_gear_wwise_event",
	"trigger_explosion_wwise_event",
	"trigger_voice_wwise_event_with_source",
	"trigger_wwise_event_non_synced",
	"rpc_play_player_sound",
	"rpc_play_player_sound_with_position",
	"rpc_player_trigger_wwise_event_synced",
	"_trigger_looping_wwise_sound_start_event",
	"_trigger_looping_wwise_sound_stop_event",
	"rpc_play_looping_player_sound",
	"rpc_stop_looping_player_sound",
}

local EXCLUSIVE_SOUND_METHOD = "trigger_exclusive_wwise_event"

function H.clear_sound_owner()
	H.sound_owner_unit = nil
	H.in_exclusive = false
end

local function after_owned_sound(previous, was_exclusive, first, ...)
	H.sound_owner_unit = previous
	H.in_exclusive = was_exclusive

	return first, ...
end

function H.exclusive_is_dropped(fx)
	local unit_data = rawget(fx, "_unit_data_extension")

	if type(unit_data) == "table" and rawget(unit_data, "is_resimulating") then
		return false
	end

	local first_person = rawget(fx, "_first_person_extension")

	if first_person == nil then
		return false
	end

	return first_person:is_camera_follow_target() == false
end

function H.note_dropped_exclusive(fx, event_name, position)
	if not (REC and REC.active and REC.record_sound) or type(event_name) ~= "string" then
		return
	end

	if not H.exclusive_is_dropped(fx) then
		return
	end

	local ent = CAP.by_unit[rawget(fx, "_unit")]

	if not ent then
		return
	end

	local ok, x, y, z = H.read_vector(position)

	if ok then
		REC.on_sound(event_name, 0, ent.eid, x, y, z, false, nil, true)
	else
		REC.on_sound(event_name, 0, ent.eid, nil, nil, nil, true, nil, true)
	end
end

H.component_rpcs = {
	"rpc_trigger_client_component_event",
	"rpc_animation_play_client",
	"rpc_networked_unique_randomize_roll",
	"rpc_prop_on_hit_physics",
	"rpc_trigger_flow_on_unit",
}

function H.interactor_eid(interactor_game_object_id)
	local unit = Managers.state.unit_spawner:unit(interactor_game_object_id)

	return unit and CAP.eid_of(unit)
end

function H.interaction_type_index(unit_id, is_level_unit)
	local unit = nil

	if is_level_unit then
		unit = mod.rec.world.level_unit(unit_id)
	else
		unit = Managers.state.unit_spawner:unit(unit_id)
	end

	local extension = unit and ScriptUnit.has_extension(unit, "interactee_system")

	return extension and C.INTERACT_TYPE_INDEX[extension:interaction_type()] or 0
end

function H.build_host_rpcs(interact)
	local map = {}

	for i = 1, #C.LEVEL_MSG do
		local spec = C.LEVEL_MSG[i]
		local index = i
		local handler = function(...)
			return REC.on_level_msg(index, ...)
		end

		if spec[1] == "Component" then
			for j = 1, #H.component_rpcs do
				map[H.component_rpcs[j]] = handler
			end
		else
			map[spec[2]] = handler
		end
	end

	map.rpc_sync_door_state = function(unit_level_index, state_lookup_id, animate)
		REC.on_door(unit_level_index, state_lookup_id, animate)
	end

	map.rpc_interaction_started = function(unit_id, is_level_unit, interactor_game_object_id)
		interact(C.INTERACT_OP.STARTED, unit_id, is_level_unit, H.interaction_type_index(unit_id, is_level_unit), H.interactor_eid(interactor_game_object_id))
	end

	map.rpc_interaction_stopped = function(unit_id, is_level_unit, interactor_game_object_id, result)
		interact(C.INTERACT_OP.STOPPED, unit_id, is_level_unit, result, H.interactor_eid(interactor_game_object_id))
	end

	map.rpc_interaction_set_active = function(unit_id, is_level_unit, state)
		interact(C.INTERACT_OP.SET_ACTIVE, unit_id, is_level_unit, state and 1 or 0)
	end

	map.rpc_interaction_set_missing_player = function(unit_id, is_level_unit, is_missing)
		interact(C.INTERACT_OP.SET_MISSING, unit_id, is_level_unit, is_missing and 1 or 0)
	end

	map.rpc_interaction_set_electrified = function(unit_id, is_level_unit, state)
		interact(C.INTERACT_OP.ELECTRIFIED, unit_id, is_level_unit, state and 1 or 0)
	end

	map.rpc_terror_event_trigger_level_flow = function(level_id, flow_event_id)
		if REC.record_events then
			REC.on_level_flow(Managers.state.terror_event, level_id, flow_event_id)
		end
	end

	return map
end

function H.host_sent(rpc_name, ...)
	if not REC then
		return
	end

	if not (REC.active and REC.hosting or not REC.active and REC.preroll_armed and REC.preroll_hosting) then
		return
	end

	local handler = H.host_rpcs and H.host_rpcs[rpc_name]

	if not handler then
		return
	end

	handler(...)
end

function H.after_vo_speaker(previous, previous_play, ...)
	H.vo_unit = previous
	H.vo_play_unit = previous_play

	return ...
end

local function after_vo(sound_event, sound_source, file_path, wwise_source_id, first, ...)
	if REC and REC.active and REC.record_sound then
		REC.on_vo(sound_event, sound_source, file_path, wwise_source_id, first)
	end

	return first, ...
end

local dmf_installed = false

function H.look_name(override_id)
	local lookup = rawget(_G, "NetworkLookup") and rawget(NetworkLookup, "mutator_minion_visual_override_settings")
	local name = type(lookup) == "table" and rawget(lookup, override_id) or nil

	return type(name) == "string" and name or nil
end

function H.observe_progression(id, request, ...)
	if type(request) == "table" and type(request.next) == "function" then
		request:next(function(progression)
			local recorder = mod.rec.recorder

			if recorder and recorder.note_progression then
				recorder.note_progression(id, progression)
			end
		end):catch(function() end)
	end

	return request, ...
end

function H.install_progression_watch()
	mod:hook(require("scripts/utilities/profile_utils"), "character_to_profile", function(func, character, gear_list, progression, ...)
		local recorder = mod.rec.recorder

		if recorder and recorder.note_progression and type(character) == "table" and progression then
			recorder.note_progression(character.id, progression)
		end

		return func(character, gear_list, progression, ...)
	end)

	mod:hook(require("scripts/backend/progression"), "get_progression", function(func, self, entity_type, id, ...)
		if entity_type ~= "character" then
			return func(self, entity_type, id, ...)
		end

		return H.observe_progression(id, func(self, entity_type, id, ...))
	end)
end

function H.install_dmf_hooks()
	if dmf_installed then
		return
	end

	dmf_installed = true

	H.install_progression_watch()

	mod:hook(CLASS.FxSystem, "play_impact_fx", function(func, self, impact_fx, hit_position, attack_direction, source_parameters, attacking_unit, target_unit, node_index, hit_normal, ...)
		if not (REC and REC.active and REC.record_sound) then
			return func(self, impact_fx, hit_position, attack_direction, source_parameters, attacking_unit, target_unit, node_index, hit_normal, ...)
		end

		if not REC.on_impact(impact_fx, hit_position, attack_direction, attacking_unit, target_unit, hit_normal) then
			return func(self, impact_fx, hit_position, attack_direction, source_parameters, attacking_unit, target_unit, node_index, hit_normal, ...)
		end

		H.impact_depth = H.impact_depth + 1

		return H.finish_impact(func(self, impact_fx, hit_position, attack_direction, source_parameters, attacking_unit, target_unit, node_index, hit_normal, ...))
	end)

	mod:hook(CLASS.DecalManager, "add_projection_decal", function(func, self, name, position, rotation, normal, extents, hit_actor, hit_unit, ...)
		local gate = H.decal_gate

		if gate and gate() then
			return
		end

		if REC and REC.active then
			REC.on_decal(name, position, rotation, normal, extents, hit_actor, hit_unit)
		end

		return func(self, name, position, rotation, normal, extents, hit_actor, hit_unit, ...)
	end)

	mod:hook(CLASS.WwiseGameSyncManager, "_set_state", function(func, self, group_name, new_state, ...)
		if REC and REC.active then
			local states = rawget(self, "_wwise_state_group_states")

			if type(states) == "table" and states[group_name] ~= new_state then
				REC.on_music_state(group_name, new_state)
			end
		end

		return func(self, group_name, new_state, ...)
	end)

	for i = 1, #C.LEVEL_MSG do
		local spec = C.LEVEL_MSG[i]
		local index = i

		if spec[1] == "Component" then
			mod:hook_safe(require("scripts/utilities/component"), spec[2], function(self, sender, ...)
				if REC and (REC.active or REC.preroll_armed) then
					REC.on_level_msg(index, ...)
				end
			end)
		else
			mod:hook_safe(CLASS[spec[1]], spec[2], function(self, channel_id, ...)
				if REC and (REC.active or REC.preroll_armed) then
					REC.on_level_msg(index, ...)
				end
			end)
		end
	end

	mod:hook_safe(CLASS.UnitSpawnerManager, "_add_network_unit", function(self, unit, game_object_id, is_husk)
		if REC and REC.active and not CAP.by_unit[unit] then
			CAP.note_spawn(unit, game_object_id)
			REC.note_entity_lights(unit, nil)
		end
	end)

	mod:hook_safe(CLASS.PlayerUnitLinker, "_link", function(self, parent_unit, parent_node_name, node_name)
		if REC and REC.active then
			REC.on_player_link(rawget(self, "_unit"), parent_unit, parent_node_name, node_name)
		end
	end)

	mod:hook_safe(CLASS.PlayerUnitLinker, "_unlink", function(self)
		if REC and REC.active then
			REC.on_player_unlink(rawget(self, "_unit"))
		end
	end)

	mod:hook_safe(CLASS.FadeSystem, "set_min_fade", function(self, unit, min_fade)
		if REC and REC.active then
			REC.on_min_fade(unit, min_fade)
		end
	end)

	mod:hook_safe(CLASS.PlayerHuskLocomotionExtension, "_link", function(self, node, parent_unit, parent_node)
		if REC and REC.active then
			REC.on_player_link_by_index(rawget(self, "_unit"), node, parent_unit, parent_node)
		end
	end)

	mod:hook_safe(CLASS.PlayerHuskLocomotionExtension, "_unlink", function(self)
		if REC and REC.active then
			REC.on_player_unlink(rawget(self, "_unit"))
		end
	end)

	mod:hook_safe(CLASS.HazardPropExtension, "set_current_state", function(self, state)
		if REC and (REC.active or REC.preroll_armed) then
			REC.on_hazard(self._unit, C.HAZARD.STATE, state)
		end
	end)

	mod:hook_safe(CLASS.HazardPropExtension, "set_content", function(self, content)
		if REC and (REC.active or REC.preroll_armed) then
			REC.on_hazard(self._unit, C.HAZARD.CONTENT, content)
		end
	end)

	mod:hook_safe(CLASS.MissionObjectiveSystem, "_change_active_objective_ui_string", function(self, objective_name, group_id, is_header, new_ui_string)
		if REC and REC.active then
			CAP.note_objective_ui_string(self, objective_name, group_id, is_header, new_ui_string)
		end
	end)

	mod:hook_safe(CLASS.HudElementMissionObjectivePopup, "on_event_show_objective_popup", function(self, title, subtitle, sound, style)
		if REC and REC.active then
			REC.on_objective_popup(title, subtitle, sound, style)
		end
	end)

	mod:hook(CLASS.UnitSpawnerManager, "_remove_network_unit", function(func, self, unit, ...)
		if REC and REC.active then
			REC.on_unit_removed(unit)
		end

		return func(self, unit, ...)
	end)

	mod:hook_safe(CLASS.PlayerUnitVisualLoadoutExtension, "wield_slot", function(self, slot_name)
		if REC and REC.active then
			REC.on_wield(self._unit, slot_name)
		end
	end)

	mod:hook_safe(CLASS.PlayerHuskVisualLoadoutExtension, "wield_slot", function(self, slot_name)
		if REC and REC.active then
			REC.on_wield(self._unit, slot_name)
		end
	end)

	mod:hook_safe(CLASS.MinionVisualLoadoutExtension, "_wield_slot", function(self, slot_name)
		if REC and REC.active then
			REC.on_wield(rawget(self, "_unit"), slot_name)
		end
	end)

	mod:hook_safe(CLASS.MinionVisualLoadoutExtension, "_unwield_slot", function(self, slot_name)
		if REC and REC.active and REC.on_minion_unwield then
			REC.on_minion_unwield(rawget(self, "_unit"))
		end
	end)

	mod:hook_safe(CLASS.MinionVisualLoadoutExtension, "set_ailment_effect", function(self, effect_template)
		if REC and REC.active and REC.record_vfx and REC.on_ailment then
			REC.on_ailment(rawget(self, "_unit"), effect_template)
		end
	end)

	mod:hook_safe(CLASS.MinionVisualLoadoutExtension, "override_slot", function(self, override_name)
		if REC and REC.active and REC.on_minion_look then
			REC.on_minion_look(rawget(self, "_unit"), override_name)
		end
	end)

	mod:hook_safe(CLASS.MinionVisualLoadoutExtension, "rpc_minion_override_slot", function(self, channel_id, go_id, override_id)
		if REC and REC.active and REC.on_minion_look then
			REC.on_minion_look(rawget(self, "_unit"), H.look_name(override_id))
		end
	end)

	mod:hook_safe(CLASS.AttackReportManager, "add_attack_result", function(self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position, hit_weakspot, damage, attack_result, attack_type, damage_efficiency, is_critical_strike)
		if REC and REC.active and REC.record_events then
			REC.on_attack(attacked_unit, attacking_unit, damage, attack_result, hit_weakspot, is_critical_strike,
				damage_efficiency, hit_world_position ~= nil)
		end
	end)

	mod:hook_safe(CLASS.MinionDeathManager, "set_dead", function(self, unit, attack_direction, hit_zone_name, damage_profile_name, do_ragdoll_push, herding_template_name)
		if REC and REC.active then
			REC.on_minion_dead(unit, hit_zone_name, attack_direction, damage_profile_name, do_ragdoll_push)
		end
	end)

	mod:hook(CLASS.MinionGibbing, "gib", function(func, self, hit_zone_name_or_nil, attack_direction, damage_profile,
		override_gib_type, optional_override_gib_forces, optional_is_critical_strike)

		if not REC or not REC.active or self.replays_gibbing then
			return func(self, hit_zone_name_or_nil, attack_direction, damage_profile, override_gib_type,
				optional_override_gib_forces, optional_is_critical_strike)
		end

		local gibs = self._gibs
		local before = nil

		if type(gibs) == "table" then
			before = {}

			for zone in pairs(gibs) do
				before[zone] = true
			end
		end

		self.replays_gibbing = true

		local result = func(self, hit_zone_name_or_nil, attack_direction, damage_profile, override_gib_type,
			optional_override_gib_forces, optional_is_critical_strike)

		self.replays_gibbing = nil

		if before then
			for zone in pairs(gibs) do
				if not before[zone] then
					REC.on_gib(self._unit, zone, attack_direction, damage_profile, override_gib_type,
						optional_is_critical_strike)
				end
			end
		end

		return result
	end)

	mod:hook_safe(CLASS.DoorSystem, "rpc_sync_door_state", function(self, channel_id, unit_level_index, state_lookup_id, animate)
		if REC and (REC.active or REC.preroll_armed) then
			REC.on_door(unit_level_index, state_lookup_id, animate)
		end
	end)

	mod:hook(CLASS.DialogueSystemWwise, "trigger_vorbis_external_event", function(func, self, sound_event, sound_source, file_path, wwise_source_id, ...)
		local play = mod.rec.playback

		if play and play.state == "playing" then
			local adopted = play.adopt_recorded_vo(file_path)

			if adopted then
				return adopted
			end

			return play.note_live_vo(file_path, C.handoff(func, self, sound_event, sound_source, file_path, wwise_source_id, ...))
		end

		return after_vo(sound_event, sound_source, file_path, wwise_source_id,
			C.handoff(func, self, sound_event, sound_source, file_path, wwise_source_id, ...))
	end)

	mod:hook(CLASS.DialogueExtension, "play_event", function(func, self, ...)
		local previous, previous_play = H.vo_unit, H.vo_play_unit

		H.vo_unit = rawget(self, "_unit")
		H.vo_play_unit = rawget(self, "_play_unit")

		return H.after_vo_speaker(previous, previous_play, func(self, ...))
	end)

	local function interact(kind, unit_id, is_level_unit, value, eid)
		if REC and (REC.active or REC.preroll_armed) and REC.record_events then
			REC.on_interact(kind, unit_id, is_level_unit, value, eid)
		end
	end

	mod:hook_safe(CLASS.InteracteeSystem, "rpc_interaction_started", function(self, channel_id, unit_id, is_level_unit, interactor_game_object_id)
		interact(C.INTERACT_OP.STARTED, unit_id, is_level_unit, H.interaction_type_index(unit_id, is_level_unit), H.interactor_eid(interactor_game_object_id))
	end)

	mod:hook_safe(CLASS.InteracteeSystem, "rpc_interaction_stopped", function(self, channel_id, unit_id, is_level_unit, interactor_game_object_id, result)
		interact(C.INTERACT_OP.STOPPED, unit_id, is_level_unit, result, H.interactor_eid(interactor_game_object_id))
	end)

	mod:hook_safe(CLASS.InteracteeSystem, "rpc_interaction_set_active", function(self, channel_id, unit_id, is_level_unit, state)
		interact(C.INTERACT_OP.SET_ACTIVE, unit_id, is_level_unit, state and 1 or 0)
	end)

	mod:hook_safe(CLASS.InteracteeSystem, "rpc_interaction_set_missing_player", function(self, channel_id, unit_id, is_level_unit, is_missing)
		interact(C.INTERACT_OP.SET_MISSING, unit_id, is_level_unit, is_missing and 1 or 0)
	end)

	mod:hook_safe(CLASS.InteracteeSystem, "rpc_interaction_set_electrified", function(self, channel_id, unit_id, is_level_unit, state)
		interact(C.INTERACT_OP.ELECTRIFIED, unit_id, is_level_unit, state and 1 or 0)
	end)

	for i = 1, #OWNED_SOUND_METHODS do
		local method = OWNED_SOUND_METHODS[i]
		local exclusive = method == EXCLUSIVE_SOUND_METHOD

		mod:hook(CLASS.PlayerUnitFxExtension, method, function(func, self, ...)
			local previous = H.sound_owner_unit
			local was_exclusive = H.in_exclusive

			if exclusive then
				H.note_dropped_exclusive(self, ...)

				H.in_exclusive = true
			end

			H.sound_owner_unit = rawget(self, "_unit")

			return after_owned_sound(previous, was_exclusive, func(self, ...))
		end)
	end

	mod:hook(CLASS.ExtensionManager, "unregister_unit", function(func, self, unit, ...)
		if unit == nil or Unit.alive(unit) then
			return func(self, unit, ...)
		end

		local extensions = rawget(self, "_extensions")
		local listed = rawget(self, "_unit_extensions_list")
		local names = listed and listed[unit]

		if names and extensions then
			for i = 1, #names do
				local by_unit = extensions[names[i]]

				if by_unit then
					by_unit[unit] = nil
				end
			end
		end

		if listed then
			listed[unit] = nil
		end

		local units = rawget(self, "_units")

		if units then
			units[unit] = nil
		end

		ScriptUnit.remove_unit(unit)
	end)

	mod:hook(CLASS.PlayerUnitFxExtension, "sound_source", function(func, self, ...)
		local id = func(self, ...)

		if armed and id ~= nil then
			H.register_sound_source_id(id, rawget(self, "_unit"))
		end

		return id
	end)

	mod:hook_safe(CLASS.ConstantElementChat, "_add_message", function(self, message, sender, channel)
		if REC and REC.active and REC.record_events then
			REC.on_chat(message, sender, channel.tag)
		end
	end)

	mod:hook_safe(CLASS.TerrorEventManager, "rpc_terror_event_trigger_level_flow", function(self, channel_id, level_id, flow_event_id)
		if REC and (REC.active or REC.preroll_armed) and REC.record_events then
			REC.on_level_flow(self, level_id, flow_event_id)
		end
	end)

	H.host_rpcs = H.build_host_rpcs(interact)

	mod:hook_safe(CLASS.GameSessionManager, "send_rpc_clients", function(self, rpc_name, ...)
		H.host_sent(rpc_name, ...)
	end)

	mod:hook_safe(CLASS.GameSessionManager, "send_rpc_clients_except", function(self, rpc_name, except_channel_id, ...)
		H.host_sent(rpc_name, ...)
	end)

	mod:hook_safe(CLASS.OutlineSystem, "add_outline", function(self, unit, outline_name)
		if REC and REC.active and REC.record_events then
			REC.on_outline(unit, outline_name, true)
		end
	end)

	mod:hook_safe(CLASS.OutlineSystem, "remove_outline", function(self, unit, outline_name)
		if REC and REC.active and REC.record_events then
			REC.on_outline(unit, outline_name, false)
		end
	end)

	mod:hook_safe(CLASS.OutlineSystem, "remove_all_outlines", function(self, unit)
		if REC and REC.active and REC.record_events then
			REC.on_outline(unit, "", false)
		end
	end)

	mod:hook_safe(CLASS.MissionObjectiveZoneScannableExtension, "set_scanning_outline", function(self, active)
		if REC and REC.active and REC.record_events then
			REC.on_scan_glow(rawget(self, "_unit"), "outline", active)
		end
	end)

	mod:hook_safe(CLASS.MissionObjectiveZoneScannableExtension, "set_scanning_highlight", function(self, active)
		if REC and REC.active and REC.record_events then
			REC.on_scan_glow(rawget(self, "_unit"), "highlight", active)
		end
	end)

	mod:hook_safe(CLASS.SmartTagSystem, "_create_tag_locally", function(self, tag_id, template_name, tagger_unit, target_unit, target_location)
		if REC and REC.active and REC.record_events then
			REC.on_tag_added(tag_id, template_name, tagger_unit, target_unit, target_location)
		end
	end)

	mod:hook_safe(CLASS.SmartTagSystem, "_remove_tag_locally", function(self, tag_id)
		if REC and REC.active and REC.record_events then
			REC.on_tag_removed(tag_id)
		end
	end)
end

return H
