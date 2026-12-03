-- The two one-phase captain variants. All runtime effects are gated on a
-- tracked spawn in an explicitly launched Solo Warrior or CWO mission.
return function(mod, Director)
	local Breeds = require("scripts/settings/breed/breeds")
	local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
	local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
	local Lookup = require("scripts/network_lookup/network_lookup")
	local NavQueries = require("scripts/utilities/nav_queries")
	local ProjectileTemplates = require("scripts/settings/projectile/minion_projectile_templates")
	local DREG_GRENADIER_BREED = "solo_warrior_dreg_grenadier"
	local BossNameTemplates = require("scripts/settings/boss/boss_name_templates")
	local bosses = {
		solo_warrior_blight_herald = { parent = "renegade_twin_captain", key = "loc_breed_display_name_blight_herald" },
		solo_warrior_pestilent_reaver = { parent = "renegade_twin_captain_two", key = "loc_breed_display_name_pestilent_reaver" },
	}
	local vortex_name = "solo_warrior_reaver_vortex"
	local tracked = {}
	local vortices = {}
	local warned = {}
	local vortex_assets = {}
	local api = {}

	local function warn_once(key, message)
		if warned[key] then return end
		warned[key] = true
		mod:warning("[Twin bosses] " .. message)
	end

	local function register_lookup(lookup, name)
		if type(lookup) ~= "table" then return false end
		local existing = rawget(lookup, name)
		if existing then return rawget(lookup, existing) == name end
		local index = #lookup + 1
		rawset(lookup, index, name)
		rawset(lookup, name, index)
		return true
	end

	for name, definition in pairs(bosses) do
		local parent = Breeds[definition.parent]
		if parent and not Breeds[name] then
			local clone = table.clone(parent)
			clone.name = name
			clone.display_name = definition.key
			-- Use each Twin's native Havoc name pool; the boss bar supplies our title.
			clone.boss_display_name = BossNameTemplates["havoc_" .. definition.parent]
				or parent.boss_display_name
			clone.tags = table.clone(parent.tags or {})
			clone.size_variation_range = table.clone(parent.size_variation_range or { 1, 1 })
			for index, value in ipairs(clone.size_variation_range) do
				clone.size_variation_range[index] = value * 1.2
			end
			Breeds[name] = clone
		end
		local health = Difficulty.health and Difficulty.health[definition.parent]
		if type(health) == "table" then
			Difficulty.health[name] = table.clone(health)
		else
			warn_once(name .. "_health", "Stock Twin health is unavailable for " .. name)
		end
		if Difficulty.hit_mass then Difficulty.hit_mass[name] = Difficulty.hit_mass[definition.parent] end
		if Dialogue[definition.parent] then Dialogue[name] = table.clone(Dialogue[definition.parent]) end
		register_lookup(Lookup.breed_names, name)
		register_lookup(Lookup.dialogue_breed_names, name)
	end

	local sand = Breeds.sand_vortex
	if sand and not Breeds[vortex_name] then
		local clone = table.clone(sand)
		clone.name = vortex_name
		clone.behavior_tree_name = sand.behavior_tree_name
		clone.tags = table.clone(sand.tags or {})
		clone.size_variation_range = { sand.size_variation_range[1] / 2,
			sand.size_variation_range[2] / 2 }
		clone.vortex_template = table.clone(sand.vortex_template)
		for _, key in ipairs({ "inner_radius", "outer_radius", "movement_speed_debuff_radius",
			"vortex_height", "player_eject_height", "player_eject_distance",
			"player_eject_speed", "player_attract_speed", "player_ascend_speed",
			"player_rotation_speed", "player_radius_change_speed",
			"wanted_maximum_flight_height", "wanted_minimum_flight_height",
			"max_allowed_inner_radius_dist", "max_vertical_speed",
			"ai_attract_speed", "ai_ascension_speed", "ai_rotation_speed",
			"ai_radius_change_speed" }) do
			if type(clone.vortex_template[key]) == "number" then
				clone.vortex_template[key] = clone.vortex_template[key] / 2
			end
		end
		if type(clone.vortex_template.ai_eject_height) == "table" then
			clone.vortex_template.ai_eject_height = table.clone(clone.vortex_template.ai_eject_height)
			for index, value in ipairs(clone.vortex_template.ai_eject_height) do
				clone.vortex_template.ai_eject_height[index] = value / 2
			end
		end
		for _, key in ipairs({ "catapult_force", "catapult_z_force" }) do
			if type(clone.vortex_template[key]) == "table" then
				clone.vortex_template[key] = table.clone(clone.vortex_template[key])
				for category, value in pairs(clone.vortex_template[key]) do
					if type(value) == "number" then clone.vortex_template[key][category] = value / 2 end
				end
			end
		end
		clone.vortex_template.random_wander = false
		clone.vortex_template.lifetime = 20
		Breeds[vortex_name] = clone
	end
	if sand then
		if Difficulty.health and Difficulty.health.sand_vortex then
			Difficulty.health[vortex_name] = table.clone(Difficulty.health.sand_vortex)
		end
		if Difficulty.hit_mass then Difficulty.hit_mass[vortex_name] = Difficulty.hit_mass.sand_vortex end
		if Dialogue.sand_vortex then Dialogue[vortex_name] = table.clone(Dialogue.sand_vortex) end
		register_lookup(Lookup.breed_names, vortex_name)
		register_lookup(Lookup.dialogue_breed_names, vortex_name)
	end

	function api.is_boss_breed(name) return bosses[name] ~= nil end
	function api.is_active_boss(unit)
		return mod:is_enabled() and tracked[unit] or nil
	end

	function api.on_spawn(unit, name)
		if not unit or not bosses[name] then return end
		tracked[unit] = name
		local state = {}
		mod._twin_boss_visuals = mod._twin_boss_visuals or {}
		mod._twin_boss_visuals[unit] = state
		local ok, err = pcall(Director._start_rising_visuals, unit, state)
		if not ok then warn_once("visual", "Captain visuals unavailable: " .. tostring(err)) end
		if name == "solo_warrior_pestilent_reaver" then api.ensure_vortex_assets() end
	end

	function api.on_despawn(unit)
		if not unit then return end
		tracked[unit] = nil
		local vortex_state = vortices[unit]
		vortices[unit] = nil
		local state = mod._twin_boss_visuals and mod._twin_boss_visuals[unit]
		if state then Director._stop_rising_visuals(state) end
		if mod._twin_boss_visuals then mod._twin_boss_visuals[unit] = nil end
	end

	function api.clear()
		for unit in pairs(tracked) do api.on_despawn(unit) end
		for unit in pairs(vortices) do api.on_despawn(unit) end
		tracked, vortices = {}, {}
	end

	function api.ensure_vortex_assets()
		local packages = Managers.package
		if not packages or type(packages.load) ~= "function" then return false end
		if not vortex_assets.requested then
			local package = "packages/game_mode/expedition"
			local checked, loaded = pcall(packages.has_loaded, packages, package)
			if checked and loaded then
				vortex_assets.loaded = true
			else
				vortex_assets.requested = true
				local ok, id = pcall(packages.load, packages, package,
					"SoloWarrior_ReaverVortex", function() vortex_assets.loaded = true end, true)
				if not ok or not id then
					vortex_assets.requested = nil
					warn_once("vortex_package", "Expedition vortex package could not load: " .. tostring(id))
					return false
				end
				vortex_assets.package_id = id
			end
		end
		if not vortex_assets.loaded then return false end
		local ok, present = pcall(Application.can_get_resource, "unit",
			"content/characters/enemy/sand_vortex/third_person/sand_vortex")
		if not ok or not present then return false end
		if not vortex_assets.particles_ready then
			local world = Managers.world and Managers.world:world("level_world")
			if not world then return false end
			for _, particle in ipairs({
				"content/fx/particles/environment/expeditions/wastes/sand_tornado_01_startup",
				"content/fx/particles/environment/expeditions/wastes/sand_tornado_01",
			}) do
				local created, particle_id = pcall(World.create_particles, world, particle, Vector3.zero())
				if not created or not particle_id then return false end
				pcall(World.destroy_particles, world, particle_id)
			end
			vortex_assets.particles_ready = true
		end
		return true
	end

	local function rotten_reinforcement(position)
		local pacing = Managers.state and Managers.state.pacing
		local nav_manager = Managers.state and Managers.state.nav_mesh
		local nav_world = pacing and pacing._nav_world
			or nav_manager and nav_manager.nav_world and nav_manager:nav_world()
		local spawner = Managers.state and Managers.state.minion_spawn
		if not nav_world or not spawner or not position then return end
		local nav_position = NavQueries.position_on_mesh_with_outside_position(nav_world, nil, position, 2, 2, 2)
		if not nav_position then return end
		-- Mauler : Rager : Mutator : Hound : Poxburster : Crusher = 2 : 2 : 2 : 2 : 2 : 1.
		local options = { "renegade_executor", "renegade_executor",
			"renegade_berzerker", "renegade_berzerker",
			"cultist_mutant_mutator", "cultist_mutant_mutator",
			"chaos_hound_mutator", "chaos_hound_mutator",
			"chaos_poxwalker_bomber", "chaos_poxwalker_bomber",
			"chaos_ogryn_executor" }
		local breed_name = options[math.random(#options)]
		if not Breeds[breed_name] then return end
		local player = Managers.player and Managers.player:local_player_safe(1)
		local params = { spawn_source = "Solo Warrior Blight Herald mine", optional_aggro_state = "aggroed",
			optional_target_unit = player and player.player_unit }
		local ok, unit = pcall(spawner.spawn_minion, spawner, breed_name, nav_position, Quaternion.identity(), 2, params)
		if not ok or not unit then
			warn_once("mine_spawn", "Mine reinforcement could not spawn: " .. tostring(unit))
			return
		end
		local rotten_armor = breed_name == "renegade_executor"
			or breed_name == "renegade_berzerker" or breed_name == "chaos_ogryn_executor"
		local buff = rotten_armor and ScriptUnit.has_extension(unit, "buff_system")
		if buff and buff.add_externally_controlled_buff then
			local applied, err = pcall(buff.add_externally_controlled_buff, buff,
				"mutator_rotten_armor", Managers.time:time("gameplay"))
			if not applied then warn_once("rotten_buff", "Rotten Armor buff failed: " .. tostring(err)) end
		end
	end

	local function is_dreg_grenadier_mine_owner(unit)
		if not unit or not ALIVE[unit] then return false end
		local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
		return unit_data and unit_data:breed_name() == DREG_GRENADIER_BREED
	end

	mod:hook_require("scripts/extension_systems/projectile_damage/projectile_damage_extension", function(ProjectileDamage)
		if ProjectileDamage._solo_warrior_herald_mines_hooked then return end
		ProjectileDamage._solo_warrior_herald_mines_hooked = true
		mod:hook(ProjectileDamage, "fixed_update", function(func, self, unit, dt, t)
			local owner = self._owner_unit
			local template = self._projectile_template
			if (owner and mod._prophet_of_decay_units and mod._prophet_of_decay_units[owner])
				or template == ProjectileTemplates.renegade_wizard_force_ball_nurgle
				or template == ProjectileTemplates.renegade_wizard_force_ball_warp then
				self._solo_warrior_prophet_orb = true
			end
			local mine = self._is_server and self._projectile_template == ProjectileTemplates.twin_grenade
				and (self._solo_herald_mine
					or api.is_active_boss(self._owner_unit) == "solo_warrior_blight_herald"
					or is_dreg_grenadier_mine_owner(self._owner_unit))
			if not mine then return func(self, unit, dt, t) end
			self._solo_herald_mine = true
			self._solo_herald_created_at = self._solo_herald_created_at or t
			if t - self._solo_herald_created_at >= 20 and not self._marked_for_deletion
				and not self._is_killed and self._has_impacted then
				self._fuse_started = true
				self._fuse_override_time_or_nil = 0
				self._life_time = math.max(self._life_time or 0, 1)
			end
			local previously_detonated = self._marked_for_deletion
			local position = self._projectile_unit and Unit.alive(self._projectile_unit)
				and Unit.world_position(self._projectile_unit, 1)
			local result = func(self, unit, dt, t)
			if not previously_detonated and self._marked_for_deletion and not self._is_killed
				and position and not self._solo_herald_reinforcement_spawned then
				self._solo_herald_reinforcement_spawned = true
				-- Each Herald mine detonates normally, but only half spawn a reinforcement.
				if math.random() < 0.5 then
					local ok, err = pcall(rotten_reinforcement, position)
					if not ok then warn_once("mine_reinforcement", "Mine reinforcement failed: " .. tostring(err)) end
				end
			end
			return result
		end)
		mod:hook(ProjectileDamage, "on_impact", function(func, self, hit_position, hit_unit, ...)
			local template = self._projectile_template
			local is_wizard_orb = template == ProjectileTemplates.renegade_wizard_force_ball_nurgle
				or template == ProjectileTemplates.renegade_wizard_force_ball_warp
			local state = is_wizard_orb and mod._prophet_of_decay_units
				and mod._prophet_of_decay_units[hit_unit]
			if not self._is_server or not state or not state.shield_active then
				return func(self, hit_position, hit_unit, ...)
			end

			local health = ScriptUnit.has_extension(hit_unit, "health_system")
			if not health then return func(self, hit_position, hit_unit, ...) end
			state.shield_active = false
			if health.set_invulnerable then pcall(health.set_invulnerable, health, false) end
			Director._set_prophet_void_shield_visual(hit_unit, false)
			local previous_context = mod._prophet_reflected_orb_context
			local previous_no_damage = mod._prophet_reflected_orb_no_damage
			mod._prophet_reflected_orb_context = health
			mod._prophet_reflected_orb_no_damage = health
			local result = { func(self, hit_position, hit_unit, ...) }
			mod._prophet_reflected_orb_context = previous_context
			mod._prophet_reflected_orb_no_damage = previous_no_damage
			mod:info("Prophet of Decay shield broken by force-ball impact")
			return unpack(result)
		end)
	end)

	local function begin_dissipation(unit, state, t)
		if state.dissipating then return end
		local vortex = ScriptUnit.has_extension(unit, "minion_vortex_system")
		if not vortex then return end
		state.dissipating = true
		vortex._dissipate_t = t
		vortex._lifetime_end = t + 10
		local world = Managers.world and Managers.world:world("level_world")
		local wwise = world and Managers.world:wwise_world(world)
		if wwise and vortex._sfx_id then
			pcall(WwiseWorld.stop_event, wwise, vortex._sfx_id)
			pcall(WwiseWorld.trigger_resource_event, wwise, "wwise/events/world/stop_vortex_loop", vortex._sfx_source_id)
			vortex._sfx_id = nil
		end
	end

	local function spawn_reaver_vortex(unit)
		if not Breeds[vortex_name] or not api.ensure_vortex_assets() then return end
		local position = POSITION_LOOKUP[unit]
		local pacing = Managers.state and Managers.state.pacing
		local spawner = Managers.state and Managers.state.minion_spawn
		local nav_manager = Managers.state and Managers.state.nav_mesh
		local nav_world = pacing and pacing._nav_world
			or nav_manager and nav_manager.nav_world and nav_manager:nav_world()
		if not position or not spawner or not nav_world then return end
		local player = Managers.player and Managers.player:local_player_safe(1)
		local target = player and player.player_unit
		local direction = target and POSITION_LOOKUP[target] and POSITION_LOOKUP[target] - position
			or Quaternion.forward(Unit.local_rotation(unit, 1))
		direction.z = 0
		if Vector3.length_squared(direction) < 0.01 then return end
		direction = Vector3.normalize(direction)
		local origin = NavQueries.position_on_mesh_with_outside_position(nav_world, nil,
			position + direction * 2.5, 2, 2, 2)
		if not origin then return end
		local ok, vortex_unit = pcall(spawner.spawn_minion, spawner, vortex_name, origin,
			Quaternion.look(direction), 2, { spawn_source = "Solo Warrior Storm Reaver sweep" })
		if not ok or not vortex_unit then
			warn_once("vortex_spawn", "Reaver vortex could not spawn: " .. tostring(vortex_unit))
			return
		end
		vortices[vortex_unit] = { direction = Vector3Box(direction), created_at = Managers.time:time("gameplay") }
	end

	function api.after_melee_attack(unit, scratchpad, action_data, t)
		if api.is_active_boss(unit) ~= "solo_warrior_pestilent_reaver"
			or not action_data or action_data.attack_type ~= "sweep"
			or action_data.damage_type ~= "minion_powered_sharp"
			or action_data.weapon_reach ~= 3.5 or not scratchpad
			or scratchpad._solo_reaver_vortex_done
			or not scratchpad.start_sweep_t or scratchpad.start_sweep_t > t then return end
		scratchpad._solo_reaver_vortex_done = true
		local ok, err = pcall(spawn_reaver_vortex, unit)
		if not ok then warn_once("vortex_attack", "Reaver sweep vortex failed: " .. tostring(err)) end
	end

	mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_vortex_wander_action", function(VortexWander)
		if VortexWander._solo_warrior_reaver_path_hooked then return end
		VortexWander._solo_warrior_reaver_path_hooked = true
		mod:hook(VortexWander, "run", function(func, self, unit, breed, blackboard, scratchpad, action_data, dt, t)
			local state = vortices[unit]
			if not state or breed.name ~= vortex_name then
				return func(self, unit, breed, blackboard, scratchpad, action_data, dt, t)
			end
			local extension = scratchpad.minion_vortex_extension
			if not extension or not extension:is_active() or state.dissipating then return "running" end
			local position = POSITION_LOOKUP[unit]
			local nav = scratchpad.navigation_extension
			local direction = state.direction:unbox()
			if not position or not nav then return "running" end
			local world = Unit.world(unit)
			local physics = world and World.physics_world(world)
			local blocked = false
			if physics then
				local ok, hit = pcall(PhysicsWorld.raycast, physics, position + Vector3(0, 0, 0.6),
					direction, 1.5, "closest", "collision_filter", "filter_minion_line_of_sight_check")
				blocked = ok and hit or false
			end
			if blocked then
				if extension._player_units_inside and next(extension._player_units_inside) then
					state.wall_pending = true
					nav:stop()
				else
					begin_dissipation(unit, state, t)
				end
				return "running"
			end
			if state.wall_pending then return "running" end
			if not state.next_move_at or t >= state.next_move_at then
				local destination = NavQueries.position_on_mesh_with_outside_position(scratchpad.nav_world,
					nil, position + direction * 3, 1, 1, 1)
				if not destination then
					begin_dissipation(unit, state, t)
				else
					nav:move_to(destination)
					state.next_move_at = t + 0.5
				end
			end
			return "running"
		end)
	end)

	mod:hook_require("scripts/extension_systems/minion_vortex/minion_vortex_extension", function(VortexExtension)
		if VortexExtension._solo_warrior_reaver_visual_hooked then return end
		VortexExtension._solo_warrior_reaver_visual_hooked = true
		mod:hook(VortexExtension, "_update_effect_positions", function(func, self, t, dt, template)
			local result = func(self, t, dt, template)
			local state = vortices[self._unit]
			if not state or not self._vfx_id then return result end
			local world = Managers.world and Managers.world:world("level_world")
			if world then
				local particle = "content/fx/particles/environment/expeditions/wastes/sand_tornado_01"
				for variable, value in pairs({
					radius_body = Vector3(0.5 / 2, 1.8 / 2, 0),
					radius_ground = Vector3(3 / 2, 8 / 2, 0),
				}) do
					local ok, index = pcall(World.find_particles_variable, world, particle, variable)
					if ok and index then pcall(World.set_particles_variable, world, self._vfx_id, index, value) end
				end
			end
			return result
		end)
	end)

	function api.update(t)
		if not mod:is_enabled() then return end
		for unit, state in pairs(vortices) do
			if not Unit.alive(unit) then
				api.on_despawn(unit)
			else
				local vortex = ScriptUnit.has_extension(unit, "minion_vortex_system")
				if vortex and not state.dissipating then
				-- The stock idle lifetime may expire before this variant's 20-second flight.
				vortex._dissipate_t = math.max(vortex._dissipate_t or 0, state.created_at + 20)
					local held = vortex._player_units_inside and next(vortex._player_units_inside)
					if held then state.has_held_player = true end
					if (state.has_held_player or state.wall_pending or t - state.created_at >= 20)
						and not held then
						begin_dissipation(unit, state, t)
					end
				end
			end
		end
	end

	return api
end
