local mod = get_mod("Replays")

local C = mod.rec.const
local P = mod.rec.puppets

local WL = {}

WL.suppressed = false
WL.applying_decal = false
WL.minion_seeds = {}
WL.moods = {}
WL.music_seen = false
WL.music_states = {}
WL.music_touched = nil
WL.viewer_groups = { options = true }
WL.watched_groups = { player_state = true, suppression_state = true }
WL.watched_applied = {}
WL.music_parameters = {}
WL.lights = {}
WL.debris = {}
WL.packages = {}
WL.package_waiters = {}
WL.decal_units = nil
WL.minigame_uses = {}
WL.minigame_flips = {}
WL.minigame_view = nil
WL.flow_guarded = false

local flow_persist = mod:persistent_table("replays_flow_all")

flow_persist.originals = flow_persist.originals or {}

function WL.gameplay_now()
	return Managers.time:time("gameplay")
end

function WL.level_unit(index)
	if type(index) ~= "number" then
		return nil
	end

	local units = rawget(Managers.state.unit_spawner, "_level_unit_array")
	local unit = units and units[index]

	return unit and Unit.alive(unit) and unit or nil
end

function WL.begin_level_objects(objects)
	WL.level_objects = objects
	WL.level_remap = objects and WL.level_index or nil
	WL.level_moves = {}
	WL.level_found = {}
	WL.level_fits = {}
	WL.level_by_identity = nil
end

function WL.level_index(recorded)
	local moved = WL.level_moves[recorded]

	if moved then
		return moved
	end

	local entry = WL.level_objects[recorded]

	if not entry then
		return recorded
	end

	moved = WL.find_level_object(recorded, entry.identity) or -recorded

	WL.level_moves[recorded] = moved
	WL.level_found[moved] = entry

	return moved
end

function WL.find_level_object(index, identity)
	local units = rawget(Managers.state.unit_spawner, "_level_unit_array")
	local unit = units[index]

	if unit and Unit.alive(unit) and Unit.id_string(unit) == identity then
		return index
	end

	local by_identity = WL.level_by_identity

	if not by_identity then
		by_identity = {}

		for i, other in pairs(units) do
			local id = Unit.alive(other) and Unit.id_string(other)

			if id then
				by_identity[id] = by_identity[id] == nil and i
			end
		end

		WL.level_by_identity = by_identity
	end

	return by_identity[identity] or nil
end

function WL.level_anim_fits(index)
	if not WL.level_objects then
		return true
	end

	local fit = WL.level_fits[index]

	if fit == nil then
		local entry = WL.level_found[index]
		local unit = entry and WL.level_unit(index)

		fit = not entry or unit ~= nil and Unit.has_animation_state_machine(unit)
			and Unit.animation_state_machine_resource_name(unit) == entry.machine
			and Unit.animation_event_count(unit) == entry.events
			and Unit.animation_variable_count(unit) == entry.variables

		WL.level_fits[index] = fit
	end

	return fit
end

function WL.known_decal_units()
	if WL.decal_units then
		return WL.decal_units
	end

	local set = {}

	for _, pool in pairs(require("scripts/settings/decal/decal_settings")) do
		local units = type(pool) == "table" and pool.units

		if type(units) == "table" then
			for i = 1, #units do
				set[units[i]] = true
			end
		end
	end

	WL.decal_units = set

	return set
end

function WL.unit_ready(name, on_loaded)
	if type(name) ~= "string" or name == "" then
		return false, false
	end

	if not WL.request_package(name) then
		return Application.can_get_resource("unit", name) == true, false
	end

	if Managers.package:has_loaded(name) then
		return true, false
	end

	WL.wait_for_package(name, on_loaded)

	return false, true
end

function WL.request_package(name)
	local id = WL.packages[name]

	if id == nil then
		local manager = Managers.package

		id = false

		if manager and Application.can_get_resource("package", name) then
			id = manager:load(name, "Replays", function()
				WL.on_package_loaded(name)
			end)
		end

		WL.packages[name] = id
	end

	return id
end

function WL.wait_for_package(name, on_loaded)
	if not on_loaded then
		return
	end

	local waiters = WL.package_waiters[name]

	if not waiters then
		waiters = {}
		WL.package_waiters[name] = waiters
	end

	waiters[on_loaded] = true
end

function WL.packages_ready(names, on_loaded)
	local manager = Managers.package
	local ready, unknown = true, 0

	for i = 1, #names do
		local name = names[i]

		if not WL.request_package(name) then
			unknown = unknown + 1
			ready = false
		else
			if not manager:has_loaded(name) then
				ready = false

				WL.wait_for_package(name, on_loaded)
			end
		end
	end

	return ready, unknown
end

function WL.on_package_loaded(name)
	local waiters = WL.package_waiters[name]

	WL.package_waiters[name] = nil

	if waiters then
		for waiter in pairs(waiters) do
			waiter(name)
		end
	end
end

function WL.decal_ready(name)
	local ready = WL.unit_ready(name)

	return ready
end

function WL.decal_gate()
	return WL.suppressed and not WL.applying_decal
end

function WL.on_decal(name, px, py, pz, qx, qy, qz, qw, nx, ny, nz, ex, ey, ez, eid, actor_index)
	if type(name) ~= "string" or not WL.known_decal_units()[name] then
		return false
	end

	local manager = Managers.state and Managers.state.decal

	if not manager then
		return false
	end

	if not WL.decal_ready(name) then
		return false
	end

	local hit_unit, hit_actor = nil, nil

	if eid ~= C.INVALID_ID and (actor_index or 0) > 0 then
		local unit = P.unit_of(eid)

		local actor = unit and Unit.alive(unit) and Unit.actor(unit, actor_index)

		if actor then
			hit_unit, hit_actor = unit, actor
		end

		if not hit_unit then
			return false
		end
	end

	WL.applying_decal = true

	manager:add_projection_decal(name, Vector3(px, py, pz), Quaternion.from_elements(qx, qy, qz, qw), Vector3(nx, ny, nz),
		Vector3(ex, ey, ez), hit_actor, hit_unit, WL.gameplay_now())

	WL.applying_decal = false

	return true
end

function WL.clear_decals()
	local manager = Managers.state and Managers.state.decal

	if not manager then
		return
	end

	for pool_name in pairs(require("scripts/settings/decal/decal_settings")) do
		manager:clear_all_of_type(pool_name)
	end
end

function WL.release_packages()
	local manager = Managers.package

	for name, id in pairs(WL.packages) do
		if id and manager then
			manager:release(id)
		end

		WL.packages[name] = nil
	end

	WL.package_waiters = {}
end

function WL.msg_target(spec)
	local kind = spec[3]

	if kind == "flow_state" then
		return Managers.state.networked_flow_state
	elseif kind == "component" then
		return Managers.state.extension:system("component_system")
	end

	return Managers.state.extension:system(kind)
end

function WL.flip(flips, object)
	if type(object) ~= "table" then
		return
	end

	if rawget(object, "_is_server") == true then
		rawset(object, "_is_server", false)

		flips[#flips + 1] = { object, "_is_server" }
	end

	if rawget(object, "is_server") == true then
		rawset(object, "is_server", false)

		flips[#flips + 1] = { object, "is_server" }
	end
end

function WL.client_mode_on(target, unit, spec, args)
	local flips = {}

	WL.flip(flips, target)

	if unit then
		for _, system in pairs(rawget(Managers.state.extension, "_systems")) do
			local map = type(system) == "table" and rawget(system, "_unit_to_extension_map")
			local extension = map and map[unit]

			if extension then
				WL.flip(flips, extension)
			end
		end

		if spec[3] == "component" then
			local extension = ScriptUnit.has_extension(unit, "component_system")

			WL.flip(flips, extension and extension:component(args[3]))
		end
	end

	return flips
end

function WL.client_mode_off(flips)
	for i = #flips, 1, -1 do
		rawset(flips[i][1], flips[i][2], true)
	end
end

function WL.apply_prop_variable(args)
	local unit = WL.level_unit(args[1])
	local index, value = args[4], args[5]

	if not unit or type(index) ~= "number" or type(value) ~= "number" or not Unit.has_animation_state_machine(unit) then
		return false
	end

	Unit.animation_set_variable(unit, index, value)

	return true
end

function WL.save_debris(extension)
	local info = rawget(extension, "_destruction_info")
	local actors = info and info.dynamic_actors

	if not actors or #actors == 0 or WL.debris[extension] or info.current_stage_index <= 0 then
		return
	end

	local unit = extension._unit
	local saved = {}

	for i = 1, #actors do
		local actor = ActorBox.unbox(actors[i])
		local node = Actor.node(actor)

		saved[i] = {
			node = node,
			pose = Matrix4x4Box(Unit.local_pose(unit, node)),
			world = Matrix4x4Box(Actor.pose(actor)),
		}
	end

	WL.debris[extension] = saved
end

function WL.restore_destructible(unit, args)
	local wanted = args[3]
	local extension = ScriptUnit.has_extension(unit, "destructible_system")
	local info = extension and rawget(extension, "_destruction_info")

	if not info or type(wanted) ~= "number" or wanted <= 0 or info.current_stage_index ~= 0 then
		return
	end

	local Component = require("scripts/utilities/component")
	local components = Component.get_components_by_name(unit, "Destructible")
	local enabled = components and components[1] and rawget(components[1], "_enabled")
	local initial_actor = ActorBox.unbox(info.initial_actor)

	Actor.set_collision_enabled(initial_actor, true)
	Actor.set_scene_query_enabled(initial_actor, enabled ~= false)

	for i = 1, #info.meshes do
		Unit.set_mesh_visibility(unit, info.meshes[i], false)
	end

	for i = 1, #info.static_actors do
		local actor = ActorBox.unbox(info.static_actors[i])

		Actor.set_collision_enabled(actor, false)
		Actor.set_scene_query_enabled(actor, false)
	end

	local saved = WL.debris[extension]

	for i = 1, #info.dynamic_actors do
		local actor = ActorBox.unbox(info.dynamic_actors[i])
		local rest = saved and saved[i]

		Actor.set_kinematic(actor, true)
		Actor.set_collision_enabled(actor, false)
		Actor.set_scene_query_enabled(actor, false)
		Actor.set_simulation_enabled(actor, false)

		if rest then
			Unit.set_local_pose(unit, rest.node, rest.pose:unbox())
			Actor.teleport_pose(actor, rest.world:unbox())
		end
	end

	for i = 1, #info.collision_actors do
		Actor.set_collision_enabled(info.collision_actors[i], true)
		Actor.set_scene_query_enabled(info.collision_actors[i], true)
	end

	info.current_stage_index = wanted

	extension:set_visibility(extension._visibility_info.visible)
	extension:add_to_broadphase()

	if rawget(extension, "_timer_to_despawn") ~= nil then
		extension._timer_to_despawn = nil
		extension._owner_system:disable_update_function(unit, "update")
	end

	for i = 1, components and #components or 0 do
		local stages = rawget(components[i], "_destructible_stages")
		local event = type(stages) == "table" and stages[1] and stages[1].hot_join_event_name

		if event then
			components[i]._current_stage_index = 1

			if event ~= "" then
				Unit.flow_event(unit, event)
			end
		end
	end
end

function WL.destructible_visible(unit_id)
	local unit = WL.level_unit(unit_id)
	local extension = unit and ScriptUnit.has_extension(unit, "destructible_system")
	local info = extension and rawget(extension, "_visibility_info")

	return not (type(info) == "table" and rawget(info, "visible") == false)
end

function WL.on_level_msg(index, args, n)
	local spec = C.LEVEL_MSG[index]

	if not spec then
		return false
	end

	for i = 1, n do
		local value = args[i]

		if type(value) == "table" then
			args[i] = value.array or Vector3(value[1], value[2], value[3])
		end
	end

	if spec.frame_arg then
		local step = WL.fixed_step()

		if not step or type(args[spec.frame_arg]) ~= "number" then
			return false
		end

		args[spec.frame_arg] = math.floor(WL.gameplay_now() / step + 0.5) + args[spec.frame_arg]
	end

	if spec[3] == "animation_system" and not WL.level_anim_fits(args[1]) then
		return false
	end

	if spec.variable_only then
		local ok = WL.apply_prop_variable(args)

		return ok
	end

	local target = WL.msg_target(spec)

	if not target then
		return false
	end

	local unit = nil

	if not spec.no_unit then
		unit = WL.level_unit(args[spec.unit_arg or 1])

		if not unit then
			return false
		end
	end

	if spec.minigame then
		WL.minigame_of(unit)
	end

	if spec[2] == "rpc_sync_destructible" and unit then
		WL.restore_destructible(unit, args)
	end

	local handler = spec[3] == "component" and require("scripts/utilities/component").receive_client_event or target[spec[2]]

	if type(handler) ~= "function" or not WL.handler_ready(spec, target, unit, args) then
		return false
	end

	local flips = WL.client_mode_on(target, unit, spec, args)

	handler(target, nil, unpack(args, 1, n))
	WL.client_mode_off(flips)

	return true
end

function WL.handler_ready(spec, target, unit, args)
	if spec.no_unit then
		return true
	end

	if spec[3] == "component" then
		local extension = ScriptUnit.has_extension(unit, "component_system")
		local component = extension and extension:component(args[3])
		local events = component and component.events

		return events ~= nil and events[require("scripts/utilities/component").event_lookup[args[4]]] ~= nil
	end

	if spec[3] == "flow_state" then
		local unit_states = rawget(target, "_object_states")[unit]

		return unit_states ~= nil and unit_states.states[unit_states.lookup[args[2]]] ~= nil
	end

	local map = rawget(target, "_unit_to_extension_map")
	local extension = map and map[unit]

	if not extension then
		return map == nil
	end

	return spec[3] ~= "destructible_system" or rawget(extension, "_destruction_info") ~= nil
end

WL.impact_offset = 2

function WL.impact_templates()
	if WL.impact_fx == nil then
		WL.impact_fx = require("scripts/settings/damage/impact_effect_settings").impact_fx_templates
	end

	return WL.impact_fx
end

function WL.wwise_world()
	return Managers.world:wwise_world(Managers.world:world("level_world"))
end

function WL.close_up_eid()
	local PLAY = mod.rec.playback
	local SP = mod.rec.spectate

	if not PLAY then
		return nil
	end

	if PLAY.pov_mode == "first_person" then
		return PLAY.pov and PLAY.pov.eid or nil
	end

	if PLAY.pov_mode == "follow" and SP and SP.target_eid ~= nil and SP.target_eid == PLAY.follow_eid then
		return PLAY.follow_eid
	end

	return nil
end

function WL.impact_sounds(wwise_world, events, position, facing)
	if type(events) ~= "table" or #events == 0 then
		return 0
	end

	local source = WwiseWorld.make_auto_source(wwise_world, position, Quaternion.look(facing))

	for i = 1, #events do
		C.handoff(WwiseWorld.trigger_resource_event, wwise_world, events[i], source)
	end

	return #events
end

function WL.material_switch(wwise_world, entries, position, facing)
	if type(entries) ~= "table" then
		return 0
	end

	local rotation = Quaternion.look(facing)

	for i = 1, #entries do
		local entry = entries[i]
		local source = WwiseWorld.make_auto_source(wwise_world, position, rotation)

		WwiseWorld.set_switch(wwise_world, entry.group, entry.state, source)
		C.handoff(WwiseWorld.trigger_resource_event, wwise_world, entry.event, source)
	end

	return #entries
end

function WL.on_impact(name, attacker, target, px, py, pz, dx, dy, dz, nx, ny, nz, flags)
	local PLAY = mod.rec.playback

	if not PLAY or PLAY.silent or (PLAY.settings and PLAY.settings.playback_sound == false) then
		return false
	end

	local templates = WL.impact_templates()
	local template = templates and type(name) == "string" and rawget(templates, name) or nil

	if type(template) ~= "table" then
		return false
	end

	local wwise_world = WL.wwise_world()

	if not wwise_world then
		return false
	end

	local close = WL.close_up_eid()
	local attacker_close = close ~= nil and attacker == close
	local target_close = close ~= nil and target == close
	local attacker_far = not attacker_close
	local position = Vector3(px, py, pz)
	local direction = Vector3(dx, dy, dz)
	local opposite = -direction
	local normal = bit.band(flags or 0, C.IMPACT_FLAG.NORMAL) ~= 0 and Vector3(nx, ny, nz) or nil
	local sfx = rawget(template, "sfx")

	if attacker_far and not target_close then
		sfx = rawget(template, "sfx_husk") or sfx
	end

	local played = WL.impact_sounds(wwise_world, sfx, position, normal or opposite)

	if attacker_close then
		played = played + WL.impact_sounds(wwise_world, rawget(template, "sfx_1p"), position, opposite)
	end

	if target_close then
		played = played + WL.impact_sounds(wwise_world, rawget(template, "sfx_1p_direction_interface"), position + opposite * WL.impact_offset, direction)
	else
		played = played + WL.impact_sounds(wwise_world, rawget(template, "sfx_3p"), position, opposite)
	end

	local switch = attacker_far and rawget(template, "material_switch_sfx_husk") or rawget(template, "material_switch_sfx")

	if type(switch) == "table" and normal then
		played = played + WL.material_switch(wwise_world, switch.normal_rotation, position, normal)
		played = played + WL.material_switch(wwise_world, switch.attack_rotation, position, opposite)
	end

	return played > 0
end

function WL.fixed_step()
	return Managers.state.game_session.fixed_time_step
end

function WL.minigame_of(unit)
	local extension = unit and ScriptUnit.has_extension(unit, "minigame_system")

	if not extension then
		return nil, nil
	end

	local minigame = extension:minigame()

	if type(minigame) ~= "table" then
		return extension, nil
	end

	if rawget(minigame, "_is_server") == true then
		rawset(minigame, "_is_server", false)

		WL.minigame_flips[#WL.minigame_flips + 1] = minigame
	end

	return extension, minigame
end

function WL.on_minigame(eid, level_index, active, progression, is_viewer)
	local held = WL.minigame_uses[eid]
	local was_active = held and held.active

	WL.minigame_uses[eid] = { index = level_index, active = active, progression = progression }

	if not is_viewer then
		return true
	end

	local same = was_active and held.index == level_index

	if active and same then
		return true
	end

	local ok = true

	if was_active then
		ok = WL.run_minigame(held.index, false)
	end

	if active then
		ok = WL.run_minigame(level_index, true)
	end

	return ok
end

function WL.run_minigame(level_index, start)
	local _, minigame = WL.minigame_of(WL.level_unit(level_index))

	if not minigame then
		return false
	end

	if start then
		minigame:start()
	else
		minigame:stop()
	end

	return true
end

function WL.recorded_progression(minigame)
	if not WL.suppressed then
		return nil
	end

	local id = rawget(minigame, "_minigame_unit_id")

	for _, use in pairs(WL.minigame_uses) do
		if use.active and use.index == id then
			return use.progression
		end
	end

	return nil
end

function WL.watched_device()
	local PLAY = mod.rec.playback
	local SP = mod.rec.spectate
	local pov = PLAY and PLAY.pov

	if not pov or PLAY.pov_mode ~= "first_person" then
		return nil
	end

	local body = nil

	if PLAY.local_unit and PLAY.watched_is_viewer and PLAY.watched_is_viewer() then
		body = PLAY.local_unit
	elseif SP and SP.unit_for then
		body = SP.unit_for(pov.eid)
	end

	if not body or not Unit.alive(body) then
		return nil
	end

	local device = nil
	local inventory = ScriptUnit.extension(body, "unit_data_system"):read_component("inventory")

	if inventory.wielded_slot == "slot_device" then
		local slot = rawget(ScriptUnit.extension(body, "visual_loadout_system"), "_equipment").slot_device

		device = slot and slot.unit_1p
	end

	return pov.eid, body, device
end

function WL.update_minigame_view()
	local eid, body, device = WL.watched_device()
	local use = eid and WL.minigame_uses[eid]
	local interface = use and use.active and device and WL.level_unit(use.index)
	local scanner = interface and ScriptUnit.has_extension(device, "scanner_display_system")
	local open = WL.minigame_view

	if open and not WL.view_open() then
		WL.minigame_view = nil
		open = nil
	end

	if open and (not scanner or open.device ~= device or open.interface ~= interface) then
		WL.close_minigame_view()
		open = nil
	end

	if scanner and not open and WL.minigame_of(interface) then
		scanner:activate(body, interface)

		WL.minigame_view = { device = device, interface = interface }
	end
end

function WL.view_open()
	return Managers.ui:view_active("scanner_display_view") == true
end

function WL.close_minigame_view()
	local open = WL.minigame_view

	WL.minigame_view = nil

	if open and WL.view_open() then
		Managers.ui:close_view("scanner_display_view")
	end
end

function WL.release_minigames()
	WL.close_minigame_view()

	for i = #WL.minigame_flips, 1, -1 do
		rawset(WL.minigame_flips[i], "_is_server", true)

		WL.minigame_flips[i] = nil
	end

	WL.minigame_uses = {}
end

function WL.music_manager()
	local managers = rawget(_G, "Managers")

	return managers and rawget(managers, "wwise_game_sync") or nil
end

function WL.apply_music_state(group, state)
	local manager = WL.music_manager()
	local states = manager and rawget(manager, "_wwise_state_group_states")

	if type(states) == "table" then
		states[group] = state
	end

	Wwise.set_state(group, state)

	return true
end

function WL.apply_music_parameter(name, value)
	local manager = WL.music_manager()
	local world = manager and rawget(manager, "_wwise_world")

	if not world then
		return false
	end

	WwiseWorld.set_global_parameter(world, name, value)

	return true
end

function WL.on_music(kind, name, value)
	if type(name) ~= "string" then
		return false
	end

	WL.music_seen = true

	if kind == C.MUSIC_KIND.STATE then
		if type(value) ~= "string" or WL.viewer_groups[name] then
			return false
		end

		WL.music_states[name] = value

		if WL.music_touched then
			WL.music_touched[name] = true
		end

		if WL.watched_groups[name] then
			return WL.apply_watched_group(name)
		end

		return WL.apply_music_state(name, value)
	end

	if type(value) ~= "number" or value ~= value then
		return false
	end

	WL.music_parameters[name] = value

	return WL.apply_music_parameter(name, value)
end

function WL.begin_music_catch_up()
	WL.music_touched = {}
end

function WL.end_music_catch_up()
	local touched = WL.music_touched

	WL.music_touched = nil

	if not touched then
		return 0
	end

	local reset = 0

	for group in pairs(WL.music_states) do
		if not touched[group] then
			WL.music_states[group] = nil

			if WL.watched_groups[group] then
				WL.apply_watched_group(group)
			else
				WL.apply_music_state(group, "None")
			end

			reset = reset + 1
		end
	end

	return reset
end

function WL.watched_group_state(name)
	local PLAY = mod.rec.playback

	if not PLAY then
		return WL.music_states[name] or "None"
	end

	local eid, recorder = PLAY.listening_eid()

	if recorder then
		return WL.music_states[name] or "None"
	end

	if eid and name == "player_state" then
		return PLAY.player_wwise_state(eid)
	end

	return "None"
end

function WL.apply_watched_group(name)
	local state = WL.watched_group_state(name)

	if WL.watched_applied[name] == state then
		return false
	end

	WL.watched_applied[name] = state

	return WL.apply_music_state(name, state)
end

function WL.update_watched_groups()
	for name in pairs(WL.watched_groups) do
		WL.apply_watched_group(name)
	end
end

function WL.update_viewer_groups(manager, dt, t)
	local groups = rawget(manager, "_wwise_state_groups")

	if type(groups) ~= "table" then
		return 0
	end

	local updated = 0

	for name in pairs(WL.viewer_groups) do
		local group = groups[name]

		if group then
			group:update(dt, t)
			manager:_set_state(name, group:wwise_state())
			updated = updated + 1
		end
	end

	return updated
end

function WL.peril_slider()
	local value = tonumber(Application.user_setting("interface_settings", "psyker_overload_intensity")) or 100

	return math.max(0, math.min(value, 100)) / 100
end

function WL.update_viewer_peril(world, fraction)
	if not world then
		return false
	end

	local slider = WL.peril_slider()

	fraction = tonumber(fraction) or 0

	if fraction ~= fraction then
		fraction = 0
	end

	local overload = math.min(math.max(fraction, 0), slider)

	WL.peril_written = { slider = slider, overload = overload }

	WwiseWorld.set_global_parameter(world, "options_peril_slider", slider)
	WwiseWorld.set_global_parameter(world, "psyker_overload_global", overload)

	return true
end

function WL.music_driven()
	return WL.suppressed and WL.music_seen
end

function WL.release_music()
	local manager = WL.music_manager()
	local states = manager and rawget(manager, "_wwise_state_group_states")

	if type(states) == "table" then
		for group in pairs(states) do
			states[group] = nil
		end
	end

	WL.music_seen = false
	WL.music_states = {}
	WL.watched_applied = {}
	WL.music_parameters = {}
end

function WL.mood_table()
	local moods = {}

	for mood_type in pairs(require("scripts/settings/camera/mood/mood_settings").mood_types) do
		moods[mood_type] = { status = "inactive", entered_t = math.huge, removed_t = math.huge }
	end

	return moods
end

WL.status_names = {}

for name, value in pairs(C.MOOD_STATUS) do
	WL.status_names[value] = name
end

function WL.on_mood(eid, mood_type, status, age)
	if type(mood_type) ~= "string" then
		return false
	end

	local moods = WL.moods[eid]

	if not moods then
		moods = WL.mood_table()
		WL.moods[eid] = moods
	end

	local data = moods[mood_type]

	if not data then
		return false
	end

	local name = WL.status_names[status] or "inactive"
	local since = WL.gameplay_now() - (age or 0)

	if name == "active" and data.status ~= "active" then
		data.entered_t = since
	elseif name == "removing" and data.status ~= "removing" then
		data.removed_t = since
	elseif name == "inactive" then
		data.entered_t, data.removed_t = math.huge, math.huge
	end

	data.status = name

	return true
end

function WL.mood_eid_for(unit)
	local PLAY = mod.rec.playback
	local SP = mod.rec.spectate

	if not unit then
		return nil, false
	end

	if PLAY and unit == PLAY.local_unit then
		return PLAY.pov and PLAY.pov.eid or nil, true
	end

	if SP and type(SP.bots) == "table" then
		for eid, bot in pairs(SP.bots) do
			if bot.unit == unit then
				return eid, true
			end
		end
	end

	return nil, false
end

function WL.quiet_moods()
	local quiet = WL.quiet

	if not quiet then
		quiet = WL.mood_table()
		WL.quiet = quiet
	end

	return quiet
end

function WL.recorded_moods(extension)
	if not WL.suppressed then
		return nil
	end

	local eid, ours = WL.mood_eid_for(rawget(extension, "_unit"))

	if not ours then
		return nil
	end

	if eid == nil or WL.close_up_eid() ~= eid then
		return WL.quiet_moods()
	end

	return WL.moods[eid] or WL.quiet_moods()
end

WL.mood_particle_lists = { "particle_effects_on_enter", "particle_effects_looping", "particle_effects_on_exit" }

function WL.mood_particles()
	local names = WL.mood_particle_names

	if names then
		return names
	end

	names = {}

	for _, mood in pairs(require("scripts/settings/camera/mood/mood_settings").moods) do
		for i = 1, #WL.mood_particle_lists do
			local list = rawget(mood, WL.mood_particle_lists[i])

			if type(list) == "table" then
				for j = 1, #list do
					names[list[j]] = true
				end
			end
		end
	end

	WL.mood_particle_names = names

	return names
end

function WL.on_entity_flow(eid, event)
	if type(event) ~= "string" or event == "" then
		return false
	end

	local unit = P.unit_of(eid)

	if not unit or not Unit.alive(unit) then
		return false
	end

	Unit.flow_event(unit, event)

	return true
end

function WL.light_of(unit, index)
	if index < 1 or index > Unit.num_lights(unit) then
		return nil
	end

	return Unit.light(unit, index)
end

function WL.apply_light(unit, index, kind, a, b, c)
	local light = WL.light_of(unit, index)

	if not light then
		return false
	end

	if kind == C.LIGHT_KIND.ENABLED then
		Light.set_enabled(light, a ~= 0)

		return true
	elseif kind == C.LIGHT_KIND.INTENSITY then
		Light.set_intensity(light, a)

		return true
	elseif kind == C.LIGHT_KIND.COLOR_FILTER then
		Light.set_color_filter(light, Vector3(a, b, c))

		return true
	elseif kind == C.LIGHT_KIND.FALLOFF then
		Light.set_falloff_start(light, a)
		Light.set_falloff_end(light, b)

		return true
	end

	return false
end

function WL.on_entity_light(eid, index, kind, a, b, c)
	local key = eid * 4096 + index * 8 + kind
	local held = WL.lights[key]

	if not held then
		held = {}
		WL.lights[key] = held
	end

	held.eid, held.index, held.kind, held.a, held.b, held.c = eid, index, kind, a, b, c

	local unit = P.unit_of(eid)

	if not unit or not Unit.alive(unit) then
		held.unit = nil

		return false
	end

	local ok = WL.apply_light(unit, index, kind, a, b, c)

	held.unit = ok and unit or nil

	return ok
end

function WL.update_lights()
	for _, held in pairs(WL.lights) do
		local unit = P.unit_of(held.eid)

		if unit and Unit.alive(unit) and held.unit ~= unit then
			if WL.apply_light(unit, held.index, held.kind, held.a, held.b, held.c) then
				held.unit = unit
			end
		end
	end
end

function WL.on_minion_seed(eid, seed, template, zone)
	WL.minion_seeds[eid] = { seed = seed, template = template, zone = zone }
end

function WL.seed_for(eid)
	return WL.minion_seeds[eid]
end

WL.client_flow_callbacks = {
	change_networked_flow_state = true,
	set_host_gameplay_timescale = true,
	set_host_unkillable = true,
	tutorial_display_popup_message = true,
	tutorial_hide_popup_message = true,
	cutscene_fade_in = true,
	cutscene_fade_out = true,
	clear_hostiles = true,
	add_bot = true,
	remove_bot_safe = true,
	bot_hold_position = true,
	flow_callback_trigger_dialogue_event = true,
	trigger_player_vo = true,
	trigger_random_player_vo = true,
	trigger_story_vo = true,
	trigger_on_demand_vo = true,
	trigger_start_banter_vo = true,
	trigger_enemy_generic_vo = true,
	start_vote = true,
	expedition_spawn_random_enemy = true,
	register_level_hazard = true,
	unregister_level_hazard = true,
	check_for_active_level_hazards = true,
	teleport_payload = true,
	random_player_alive = true,
	all_player_units = true,
	hook_stat_team = true,
	unlock_achievement_everyone = true,
	any_player_has_achievement_completed = true,
	aggro_all_within_radius = true,
	tag_all_within_radius = true,
	mission_buffs_send_family_selection = true,
	mission_buffs_send_family_buff_to_all = true,
	mission_buffs_send_legendary_buff_selection = true,
	hordes_mode_objective_completed = true,
}

function WL.answers_as_client(name)
	if WL.client_flow_callbacks[name] then
		return true
	end

	if name == "call_anim_event" then
		local PLAY = mod.rec.playback
		local settings = PLAY and PLAY.settings

		return settings ~= nil and settings.playback_level == true
	end

	return false
end

function WL.guard_flow_callbacks()
	local callbacks = rawget(_G, "FlowCallbacks")

	if type(callbacks) ~= "table" or #flow_persist.originals > 0 then
		return
	end

	for name, original in pairs(callbacks) do
		if type(original) == "function" and (WL.client_flow_callbacks[name] or name == "call_anim_event") then
			local wrapper = function(...)
				if WL.suppressed and WL.answers_as_client(name) then
					return nil
				end

				return original(...)
			end

			flow_persist.originals[#flow_persist.originals + 1] = { name, original, wrapper }
			callbacks[name] = wrapper
		end
	end

	WL.flow_guarded = true
end

function WL.unguard_flow_callbacks()
	local callbacks = rawget(_G, "FlowCallbacks")
	local saved = flow_persist.originals

	for i = #saved, 1, -1 do
		local entry = saved[i]

		if type(callbacks) == "table" and callbacks[entry[1]] == entry[3] then
			callbacks[entry[1]] = entry[2]
		end

		saved[i] = nil
	end

	WL.flow_guarded = false
end

function WL.begin()
	WL.suppressed = true

	local hooks = mod.rec.hooks

	if hooks then
		hooks.decal_gate = WL.decal_gate
	end

	WL.guard_flow_callbacks()
end

function WL.finish()
	WL.suppressed = false

	local hooks = mod.rec.hooks

	if hooks and hooks.decal_gate == WL.decal_gate then
		hooks.decal_gate = nil
	end

	WL.unguard_flow_callbacks()
	WL.release_music()
	WL.release_minigames()

	WL.moods = {}
	WL.lights = {}
	WL.debris = {}
end

function WL.clear_scene()
	WL.moods = {}
	WL.lights = {}
	WL.minigame_uses = {}

	WL.close_minigame_view()
	WL.clear_decals()
end

function WL.teardown()
	WL.minion_seeds = {}

	WL.release_packages()
end

WL.story_callbacks = {
	"flow_cb_play_networked_story",
	"flow_cb_stop_networked_story",
	"flow_cb_has_stopped_networked_story",
	"flow_cb_has_played_networked_story",
}

local installed = false

WL.arm_host_steps = { "activate", "deactivate", "_spawn_targets" }

function WL.destructible_component_stages(unit, from_hot_join_sync)
	local Component = require("scripts/utilities/component")
	local components = unit and Component.get_components_by_name(unit, "Destructible")
	local fired = 0

	for i = 1, components and #components or 0 do
		local component = components[i]
		local stages = rawget(component, "_destructible_stages")
		local current = rawget(component, "_current_stage_index")
		local last = type(stages) == "table" and #stages or 0

		if last > 0 and type(current) == "number" and current < last then
			local start_at = (from_hot_join_sync or rawget(component, "_skip_stages")) and last or current + 1

			for index = start_at, last do
				local stage = stages[index]
				local event = stage and (from_hot_join_sync and stage.hot_join_event_name or stage.event_name)

				if type(event) == "string" and event ~= "" then
					Unit.flow_event(unit, event)

					fired = fired + 1
				end
			end

			component._current_stage_index = last
		end
	end

	return fired
end

function WL.install()
	if installed then
		return
	end

	installed = true

	mod.rec.playback.replay_hook(CLASS.WwiseGameSyncManager, "update", function(func, self, ...)
		if WL.music_driven() then
			self._background_mute:update()
			WL.update_viewer_groups(self, ...)
			WL.update_watched_groups()

			return
		end

		return func(self, ...)
	end)

	for i = 1, #WL.arm_host_steps do
		local name = WL.arm_host_steps[i]

		mod.rec.playback.replay_hook(CLASS.CorruptorArmExtension, name, function(func, self, ...)
			if WL.suppressed then
				return
			end

			return func(self, ...)
		end)
	end

	mod.rec.playback.replay_hook(CLASS.PlayerUnitMoodExtension, "moods_data", function(func, self, ...)
		local recorded = WL.recorded_moods(self)

		if recorded then
			return recorded
		end

		return func(self, ...)
	end)

	for i = 1, #WL.story_callbacks do
		local name = WL.story_callbacks[i]

		mod.rec.playback.replay_hook(CLASS.NetworkedFlowStateManager, name, function(func, self, ...)
			if WL.suppressed then
				return nil
			end

			return func(self, ...)
		end)
	end

	mod.rec.playback.replay_hook(CLASS.MinigameBalance, "progression", function(func, self, ...)
		local recorded = WL.recorded_progression(self)

		if recorded then
			return recorded
		end

		return func(self, ...)
	end)

	mod.rec.playback.replay_hook_safe(CLASS.DestructibleExtension, "rpc_sync_destructible", function(self, current_stage_index, visible,
		from_hot_join_sync)
		if WL.suppressed and current_stage_index == 0 then
			WL.destructible_component_stages(rawget(self, "_unit"), from_hot_join_sync)
		end
	end)

	mod.rec.playback.replay_hook(CLASS.DestructibleExtension, "_dequeue_stage", function(func, self, ...)
		if WL.suppressed then
			WL.save_debris(self)
		end

		return func(self, ...)
	end)

	mod.rec.playback.replay_hook(CLASS.TriggerConditionAllRequiredPlayersInEndZone, "filter_passed", function(func, self, ...)
		if WL.in_replay() then
			return false
		end

		return func(self, ...)
	end)

	mod.rec.playback.replay_hook(CLASS.MoodHandler, "_update_sounds", function(func, self, ...)
		if WL.suppressed then
			return
		end

		return func(self, ...)
	end)

	mod.rec.playback.replay_hook(CLASS.UnitSpawnerManager, "mark_for_deletion", function(func, self, unit, ...)
		if WL.refuses_removal(unit) then
			return
		end

		return func(self, unit, ...)
	end)
end

function WL.in_replay()
	if WL.suppressed then
		return true
	end

	local PLAY = mod.rec.playback

	return PLAY ~= nil and PLAY.sealed == true
end

function WL.refuses_removal(unit)
	if not WL.in_replay() then
		return false
	end

	return unit == nil or not Unit.alive(unit)
end

return WL
