local mod = get_mod("SoloWarrior")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")
local Breeds = require("scripts/settings/breed/breeds")
local NavQueries = require("scripts/utilities/nav_queries")
local Vo = require("scripts/utilities/vo")

local PortalRituals = {}
local RITUALIST_BREED = "cultist_ritualist"
local RITUALIST_COUNT = 16
local RITUAL_RADIUS = 12
local RITUALIST_TRIGGER_DISTANCE = 96
local PORTAL_PARTICLE_SIZE = 21
local PORTAL_COLLAPSE_DURATION = 3
local PORTAL_PULL_RADIUS = 48
local PORTAL_DAMAGE_RADIUS = 1.8
local PORTAL_REARM_DISTANCE = 8
local PORTAL_PULL_INTERVAL = 0.06
local PORTAL_MUSIC_RADIUS = 50
local PORTAL_MUSIC_STATE = "twins_event"
local MONSTER_BREEDS = { "chaos_plague_ogryn", "chaos_spawn", "chaos_beast_of_nurgle", "chaos_daemonhost" }
local PORTAL_PARTICLE = "content/fx/particles/enemies/renegade_wizard/renegade_wizard_projectile_warp"
local LIGHTNING_PARTICLE = "content/fx/particles/enemies/cultist_ritualist/ritual_force_minions_heresy_01"
local LIGHTNING_TARGET_PARTICLE = "content/fx/particles/enemies/cultist_ritualist/ritual_force_minions_heresy_target_01"
local CHANT_START = "wwise/events/weapon/play_heresy_minion_ritual_force_01_start"
local CHANT_STOP = "wwise/events/weapon/play_heresy_minion_ritual_force_01_stop"

local function section_is_enabled(section_index)
	return section_index == 3
end

local function level_world()
	local worlds = Managers.world
	return worlds and worlds.world and worlds:world("level_world")
end

local function vector3(position)
	if not position then return nil end
	local ok, unboxed = pcall(function() return position:unbox() end)
	if ok and unboxed then position = unboxed end
	local x = position.x or position[1]
	local y = position.y or position[2]
	local z = position.z or position[3]
	return Vector3(x, y, z)
end

local function ritualist_alive(unit)
	if not Unit.alive(unit) then return false end
	local health = ScriptUnit.has_extension(unit, "health_system")
	if health then
		if health.health_depleted and health:health_depleted() then return false end
		if health.current_health and health:current_health() <= 0 then return false end
	end
	return true
end

local function particle(world, name, position, scale)
	local ok, id = pcall(World.create_particles, world, name, position, Quaternion.identity(), scale)
	return ok and id or nil
end

local function create_portal_particle(ritual, size)
	local ok, id = pcall(World.create_particles, ritual.world, PORTAL_PARTICLE,
		vector3(ritual.portal_position), Quaternion.identity(), nil, nil)
	if not ok or not id then return nil, nil, id end
	local ok_variable, variable = pcall(World.find_particles_variable, ritual.world, PORTAL_PARTICLE, "projectile_size")
	if not ok_variable or not variable then
		pcall(World.destroy_particles, ritual.world, id)
		return nil, nil, variable
	end
	local ok_scale, scale_error = pcall(World.set_particles_variable, ritual.world, id, variable,
		Vector3(size or PORTAL_PARTICLE_SIZE, 0, 0))
	if not ok_scale then
		pcall(World.destroy_particles, ritual.world, id)
		return nil, nil, scale_error
	end
	return id, variable
end

local function warn_portal_particle(ritual, reason)
	if ritual.portal_particle_warning_logged then return end
	ritual.portal_particle_warning_logged = true
	mod:warning("CWO warp portal particle creation failed: " .. tostring(reason))
end

local function portal_position(logic, section)
	local unit = section and section.extraction_unit
	if not unit or not Unit.alive(unit) then return nil end
	local position = vector3(Unit.world_position(unit, 1))
	local nav_world = logic._nav_world
	if not nav_world then
		local nav_mesh = Managers.state and Managers.state.nav_mesh
		nav_world = nav_mesh and nav_mesh:nav_world()
	end
	if not nav_world then return nil end
	local ok, nav_position = pcall(NavQueries.position_on_mesh, nav_world, position, 5, 5)
	if not ok or not nav_position then return nil end
	nav_position = vector3(nav_position)
	local dx, dy = nav_position.x - position.x, nav_position.y - position.y
	if dx * dx + dy * dy > 4 then return nil end
	local main_path = Managers.state and Managers.state.main_path
	if not main_path or type(main_path.travel_distance_from_position) ~= "function" then return nil end
	local ok_distance, distance = pcall(main_path.travel_distance_from_position, main_path, nav_position)
	if not ok_distance or type(distance) ~= "number" then return nil end
	return nav_position, unit, distance, nav_world
end

local function circle_positions(center, extraction, nav_world)
	center = vector3(center)
	local forward = Quaternion.forward(Unit.world_rotation(extraction, 1))
	local right = Vector3(-forward.y, forward.x, 0)
	local radii = { RITUAL_RADIUS, RITUAL_RADIUS + 4, RITUAL_RADIUS - 2 }
	local angle_offsets = { 0, math.rad(8), -math.rad(8), math.rad(16), -math.rad(16) }
	for _, radius in ipairs(radii) do
		local positions = {}
		local ring_valid = true
		for index = 1, RITUALIST_COUNT do
			local base_angle = (index - 1) * math.pi * 2 / RITUALIST_COUNT
			local selected
			for _, angle_offset in ipairs(angle_offsets) do
				local angle = base_angle + angle_offset
				local direction = forward * math.cos(angle) + right * math.sin(angle)
				local candidate = center + direction * radius
				local ok, nav_position = pcall(NavQueries.position_on_mesh, nav_world, candidate, 5, 5)
				if ok and nav_position then
					nav_position = vector3(nav_position)
					if Vector3.distance(nav_position, candidate) <= 4 then
						local clear = true
						for _, existing in ipairs(positions) do
							if Vector3.distance_squared(existing.position, nav_position) < 2.25 * 2.25 then
								clear = false
								break
							end
						end
						if clear then selected = { position = nav_position, direction = direction }; break end
					end
				end
			end
			if selected then
				positions[#positions + 1] = selected
			else
				ring_valid = false
				break
			end
		end
		if ring_valid then return positions end
	end
	return nil
end

local function stop_sound(world, sound)
	if not sound or not world then return end
	local wwise_world = Managers.world and Managers.world:wwise_world(world)
	if not wwise_world then return end
	if sound.source_id then
		pcall(WwiseWorld.trigger_resource_event, wwise_world, CHANT_STOP, sound.source_id)
		pcall(WwiseWorld.destroy_manual_source, wwise_world, sound.source_id)
	elseif sound.playing_id then
		pcall(WwiseWorld.stop_event, wwise_world, sound.playing_id)
	end
end

local function set_portal_music(ritual, active)
	if active and ritual.portal_music_active then return true end
	if not active and not ritual.portal_music_active then return true end
	if not Wwise or type(Wwise.set_state) ~= "function" then return false end
	local value = active and PORTAL_MUSIC_STATE or "None"
	local ok, err = pcall(Wwise.set_state, "music_objective", value)
	if not ok then
		if not mod._cwo_portal_music_warning_logged then
			mod._cwo_portal_music_warning_logged = true
			mod:warning("CWO portal music state failed: " .. tostring(err))
		end
		return false
	end
	ritual.portal_music_active = active
	return true
end

local function cleanup_ritual(ritual)
	set_portal_music(ritual, false)
	local world = ritual.world
	if ritual.portal_particle and world then pcall(World.destroy_particles, world, ritual.portal_particle) end
	for _, id in ipairs(ritual.particles or {}) do
		if world then pcall(World.destroy_particles, world, id) end
	end
	for _, sound in ipairs(ritual.sounds or {}) do stop_sound(world, sound) end
	local manager = Managers.state and Managers.state.minion_spawn
	if manager and manager.despawn_minion then
		for _, unit in ipairs(ritual.ritualists or {}) do
			if Unit.alive(unit) then pcall(manager.despawn_minion, manager, unit) end
		end
	end
end

local function start_chant_sound(world, unit)
	local wwise_world = Managers.world and Managers.world:wwise_world(world)
	if not wwise_world then return nil end
	local node = Unit.has_node(unit, "j_lefthand") and Unit.node(unit, "j_lefthand") or 1
	local ok_source, source = pcall(WwiseWorld.make_manual_source, wwise_world, unit, node)
	if not ok_source or not source then return nil end
	local ok_play, playing_id = pcall(WwiseWorld.trigger_resource_event, wwise_world, CHANT_START, source)
	if not ok_play then
		pcall(WwiseWorld.destroy_manual_source, wwise_world, source)
		return nil
	end
	return { source_id = source, playing_id = playing_id }
end

local function add_lightning(ritual, unit, portal, ritualist_index)
	local world = ritual.world
	local hand_node = Unit.has_node(unit, "j_lefthand") and Unit.node(unit, "j_lefthand")
		or Unit.has_node(unit, "j_righthand") and Unit.node(unit, "j_righthand") or 1
	local start = vector3(Unit.world_position(unit, hand_node))
	local direction = portal - start
	local distance = Vector3.length(direction)
	if distance < 0.1 then return end
	local beam = particle(world, LIGHTNING_PARTICLE, start)
	if not beam then return end
	local rotation = Quaternion.look(Vector3.normalize(direction))
	pcall(World.move_particles, world, beam, start, rotation)
	local ok_variable, variable = pcall(World.find_particles_variable, world, LIGHTNING_PARTICLE, "length")
	if ok_variable and variable then
		pcall(World.set_particles_variable, world, beam, variable, Vector3(distance, distance, distance))
	end
	ritual.lightning[#ritual.lightning + 1] = { unit = unit, ritualist_index = ritualist_index,
		node = hand_node, particle = beam, length_variable = variable }
	local target = particle(world, LIGHTNING_TARGET_PARTICLE, portal)
	if target then ritual.particles[#ritual.particles + 1] = target end
	if target then ritual.lightning[#ritual.lightning].target_particle = target end
end

local function remove_ritualist_lightning(ritual, unit)
	for _, beam in ipairs(ritual.lightning or {}) do
		if beam.unit == unit and not beam.removed then
			beam.removed = true
			if beam.particle then
				pcall(World.stop_spawning_particles, ritual.world, beam.particle)
				pcall(World.destroy_particles, ritual.world, beam.particle)
			end
			if beam.target_particle then
				pcall(World.stop_spawning_particles, ritual.world, beam.target_particle)
				pcall(World.destroy_particles, ritual.world, beam.target_particle)
				for index, id in ipairs(ritual.particles) do
					if id == beam.target_particle then table.remove(ritual.particles, index); break end
				end
				beam.target_particle = nil
			end
		end
	end
end

local function queue_ritualist_monster(ritual)
	local spawn = mod._queue_cwo_portal_weakened_monster
	if type(spawn) ~= "function" then return end
	local breed = MONSTER_BREEDS[math.random(#MONSTER_BREEDS)]
	local position = vector3(ritual.position)
	local ok, accepted = pcall(spawn, breed, { position.x, position.y, position.z }, ritual.section)
	if not ok or not accepted then
		mod:warning("CWO portal could not queue a weakened monstrosity after a ritualist death")
	end
end

local function record_ritualist_death(ritual, index, unit)
	if ritual.processed_ritualist_deaths[index] then return end
	ritual.processed_ritualist_deaths[index] = true
	remove_ritualist_lightning(ritual, unit)
	for sound_index = #ritual.sounds, 1, -1 do
		local sound = ritual.sounds[sound_index]
		if sound.unit == unit then
			stop_sound(ritual.world, sound)
			table.remove(ritual.sounds, sound_index)
		end
	end
	local all_dead = true
	for ritualist_index = 1, #ritual.ritualists do
		if not ritual.processed_ritualist_deaths[ritualist_index] then
			all_dead = false
			break
		end
	end
	if not all_dead and math.random() < 0.3 then queue_ritualist_monster(ritual) end
end

local function update_ritualist_voice(ritual, now)
	if now < (ritual.next_voice_at or 0) then return end
	local count = #ritual.ritualists
	for _ = 1, count do
		ritual.next_voice_index = (ritual.next_voice_index or 0) % count + 1
		local index = ritual.next_voice_index
		local unit = ritual.ritualists[index]
		if not ritual.processed_ritualist_deaths[index] and ritualist_alive(unit) then
			local dialogue = ScriptUnit.has_extension(unit, "dialogue_system")
			if dialogue then
				local ok, err = pcall(function()
					Vo.enemy_generic_vo_event(unit, "taunt", "cultist_melee")
				end)
				if not ok and not mod._cwo_ritualist_voice_warned then
					mod._cwo_ritualist_voice_warned = true
					mod:warning("CWO ritualist voice event failed: " .. tostring(err))
				end
			end
			ritual.next_voice_at = now + math.random(5, 9)
			return
		end
	end
end

local function update_lightning(ritual)
	for _, beam in ipairs(ritual.lightning or {}) do
		if not ritual.processed_ritualist_deaths[beam.ritualist_index] and ritualist_alive(beam.unit) then
			local start = vector3(Unit.world_position(beam.unit, beam.node))
			local portal = vector3(ritual.portal_position)
			local direction = portal - start
			local distance = Vector3.length(direction)
			if distance > 0.1 then
				local rotation = Quaternion.look(Vector3.normalize(direction))
				pcall(World.move_particles, ritual.world, beam.particle, start, rotation)
				if beam.length_variable then
					pcall(World.set_particles_variable, ritual.world, beam.particle, beam.length_variable,
						Vector3(distance, distance, distance))
				end
				if beam.target_particle then
					pcall(World.move_particles, ritual.world, beam.target_particle, portal, rotation)
				end
			end
		else
			record_ritualist_death(ritual, beam.ritualist_index, beam.unit)
		end
	end
end

local function update_portal_particle(ritual, now, alive_count)
	if ritual.collapsing then
		local remaining = math.max(0, 1 - (now - ritual.collapse_started_at) / PORTAL_COLLAPSE_DURATION)
		local collapse_size = (ritual.portal_collapse_start_size or PORTAL_PARTICLE_SIZE) * remaining
		if not ritual.portal_particle then
			local id, variable, err = create_portal_particle(ritual, collapse_size)
			if id then ritual.portal_particle, ritual.portal_particle_variable = id, variable
			else warn_portal_particle(ritual, err) end
		elseif ritual.portal_particle_variable then
			local ok, err = pcall(World.set_particles_variable, ritual.world, ritual.portal_particle,
				ritual.portal_particle_variable, Vector3(collapse_size, 0, 0))
			if not ok then warn_portal_particle(ritual, err) end
		end
		if remaining <= 0 then
			if ritual.portal_particle then pcall(World.destroy_particles, ritual.world, ritual.portal_particle) end
			ritual.portal_particle = nil
			ritual.portal_particle_variable = nil
			ritual.ended = true
		end
		return
	end
	local desired_size = PORTAL_PARTICLE_SIZE * math.max(0, math.min(1, (alive_count or RITUALIST_COUNT) / RITUALIST_COUNT))
	if alive_count and ritual.portal_particle_variable and ritual.portal_alive_count ~= alive_count then
		local ok, err = pcall(World.set_particles_variable, ritual.world, ritual.portal_particle,
			ritual.portal_particle_variable, Vector3(desired_size, 0, 0))
		if ok then ritual.portal_alive_count = alive_count
		else warn_portal_particle(ritual, err) end
	end
	if ritual.next_portal_particle_at and now < ritual.next_portal_particle_at then return end
	local playing = false
	if ritual.portal_particle then
		local ok, result = pcall(World.are_particles_playing, ritual.world, ritual.portal_particle)
		playing = ok and result == true
	end
	if playing then ritual.next_portal_particle_at = now + 1; return end
	if ritual.portal_particle then pcall(World.destroy_particles, ritual.world, ritual.portal_particle) end
	local portal_id, variable, err = create_portal_particle(ritual, desired_size)
	ritual.next_portal_particle_at = now + 1
	if portal_id then
		ritual.portal_particle, ritual.portal_particle_variable = portal_id, variable
	else
		warn_portal_particle(ritual, err)
	end
end

local function add_player_push_velocity(player_unit, velocity_delta)
	local data = ScriptUnit.has_extension(player_unit, "unit_data_system")
	if not data or type(data.write_component) ~= "function" then return false end
	local ok, component = pcall(data.write_component, data, "locomotion_push")
	if not ok or not component then return false end
	local current = component.new_velocity or Vector3.zero()
	local applied, err = pcall(function()
		component.new_velocity = current + velocity_delta
		component.time_to_apply = 0
	end)
	if not applied and not mod._cwo_portal_push_warning_logged then
		mod._cwo_portal_push_warning_logged = true
		mod:warning("CWO portal player push could not reach the stock locomotion push component: " .. tostring(err))
	end
	return applied
end

local function update_portal_music(ritual)
	if ritual.collapsing then
		set_portal_music(ritual, false)
		return
	end
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if not player_unit or not Unit.alive(player_unit) then
		set_portal_music(ritual, false)
		return
	end
	local player_position = vector3(Unit.world_position(player_unit, 1))
	local portal_position = vector3(ritual.position)
	set_portal_music(ritual, Vector3.distance(player_position, portal_position) <= PORTAL_MUSIC_RADIUS)
end

local function update_portal_suction(ritual, alive_count)
	if ritual.collapsing then return end
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if not player_unit or not Unit.alive(player_unit) then return end
	local player_position = vector3(Unit.world_position(player_unit, 1))
	local portal_position = vector3(ritual.position)
	local offset = player_position - portal_position
	offset.z = 0
	local distance = Vector3.length(offset)
	if ritual.portal_suction_hit and distance >= PORTAL_REARM_DISTANCE then
		ritual.portal_suction_hit = nil
	end
	if distance > PORTAL_PULL_RADIUS then return end
	if ritual.portal_suction_hit then return end
	local direction = distance > 0.05 and Vector3.normalize(offset) or Vector3(0, 0, 0)
	local proximity = 1 - math.min(distance / PORTAL_PULL_RADIUS, 1)
	local pull_strength = proximity * proximity * (3 - 2 * proximity)
	local surviving_ritualist_ratio = math.max(0, math.min(alive_count / RITUALIST_COUNT, 1))
	local pull_speed = (4 + 10 * pull_strength) * 1.5 * surviving_ritualist_ratio
	local now = Managers.time:time("gameplay")
	if now >= (ritual.next_pull_at or 0) then
		ritual.next_pull_at = now + PORTAL_PULL_INTERVAL
		local acceleration = pull_speed * PORTAL_PULL_INTERVAL
		add_player_push_velocity(player_unit, -direction * acceleration)
	end

	if distance > PORTAL_DAMAGE_RADIUS then return end
	local health = ScriptUnit.has_extension(player_unit, "health_system")
	local current_health = health and type(health.current_health) == "function" and health:current_health()
	if not current_health or current_health <= 0 then return end
	if health.is_invulnerable and health:is_invulnerable() then return end

	-- Permanent damage is the player's corruption. Apply the same amount to
	-- current damage so the hit converts exactly half of the remaining health.
	local damage = current_health * 0.5
	ritual.portal_suction_hit = true
	local ok = pcall(health.add_damage, health, damage, damage, nil, nil, nil, nil, nil)
	if not ok then
		ritual.portal_suction_hit = nil
		return
	end
	local outward = distance > 0.05 and direction or Vector3(0, 1, 0)
	add_player_push_velocity(player_unit, outward * 54)
end

local function start_ritual(logic, section_index, state, position, extraction, nav_world)
	local manager = Managers.state and Managers.state.minion_spawn
	local breed = Breeds[RITUALIST_BREED]
	if not manager or not breed or not breed.base_unit
		or not Application.can_get_resource("unit", breed.base_unit) then return false end
	local positions = circle_positions(position, extraction, nav_world)
	if not positions then
		mod:warning("CWO warp portal ritual: no clear 16-unit ring near the extraction point")
		return false
	end
	local world = level_world()
	if not world then return false end
	local portal = position + Vector3(0, 0, 3)
	local ritual = { ritualists = {}, processed_ritualist_deaths = {}, particles = {}, lightning = {}, sounds = {}, world = world, nav_world = nav_world,
		position = { position.x, position.y, position.z },
		portal_position = { portal.x, portal.y, portal.z },
		extraction = extraction, section = section_index }
	local current_time = tonumber(mod._mission_clock) or Managers.time:time("gameplay")
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if not player_unit or not Unit.alive(player_unit) then return false end
	for _, entry in ipairs(positions) do
		local facing = Quaternion.look(-entry.direction)
		local ok, unit = pcall(manager.spawn_minion, manager, RITUALIST_BREED,
			entry.position, facing, 2, {
				optional_aggro_state = "passive",
				spawn_source = "CWO warp portal ritual",
			})
		if not ok or not unit then
			mod:warning("CWO warp portal ritual: ritualist spawn failed at ring position " .. tostring(#ritual.ritualists + 1))
			cleanup_ritual(ritual)
			return false
		end
		ritual.ritualists[#ritual.ritualists + 1] = unit
		if not ScriptUnit.has_extension(unit, "dialogue_system") and not mod._cwo_ritualist_dialogue_missing_warned then
			mod._cwo_ritualist_dialogue_missing_warned = true
			mod:warning("CWO mutator ritualist has no dialogue extension; stock ritual VO cannot play")
		end
	end
	update_portal_particle(ritual, current_time)
	for index, unit in ipairs(ritual.ritualists) do
		add_lightning(ritual, unit, portal, index)
		if index == 1 or index == 5 then
			local sound = start_chant_sound(world, unit)
			if sound then sound.unit = unit; ritual.sounds[#ritual.sounds + 1] = sound end
		end
	end
	ritual.next_voice_at = current_time + math.random(2, 5)
	state.portal_ritual_sections[section_index] = ritual
	mod:info("Started CWO warp portal ritual in Expedition section " .. tostring(section_index))
	return true
end

local function update_ritual(ritual, now)
	if ritual.ended then return end
	if ritual.collapsing then
		set_portal_music(ritual, false)
		if not ritual.prime_boss_queued and now >= (ritual.next_prime_attempt_at or 0) then
			local queue = mod._queue_cwo_portal_prime_boss
			local ok, queued, reason
			if type(queue) == "function" then
				ok, queued, reason = pcall(queue, ritual.position, ritual.section)
			else
				ok, queued, reason = true, false, "Prime boss queue is unavailable"
			end
			if ok and queued then
				ritual.prime_boss_queued = true
			elseif not ritual.prime_boss_warning_logged then
				ritual.prime_boss_warning_logged = true
				mod:warning("CWO portal Prime boss is waiting to queue: " .. tostring(ok and reason or queued))
			end
			ritual.next_prime_attempt_at = now + 1
		end
		update_portal_particle(ritual, now)
		return
	end
	local alive_count = 0
	for index, unit in ipairs(ritual.ritualists) do
		if ritual.processed_ritualist_deaths[index] then
			-- Death was already recorded by MinionDeathManager.
		elseif ritualist_alive(unit) then
			alive_count = alive_count + 1
		else
			record_ritualist_death(ritual, index, unit)
		end
	end
	update_lightning(ritual)
	for index = #ritual.sounds, 1, -1 do
		local sound = ritual.sounds[index]
		if not ritualist_alive(sound.unit) then stop_sound(ritual.world, sound); table.remove(ritual.sounds, index) end
	end
	if alive_count == 0 then
		ritual.collapsing = true
		ritual.collapse_started_at = now
		ritual.portal_collapse_start_size = PORTAL_PARTICLE_SIZE / RITUALIST_COUNT
		for _, sound in ipairs(ritual.sounds) do stop_sound(ritual.world, sound) end
		ritual.sounds = {}
		update_ritual(ritual, now)
		return
	end
	update_portal_particle(ritual, now, alive_count)
	update_portal_music(ritual)
	update_portal_suction(ritual, alive_count)
	update_ritualist_voice(ritual, now)
end

function PortalRituals.update(logic, section_index)
	if not State.is_active() or not logic or not logic._is_server or not section_index then return end
	local state = State.get()
	state.portal_ritual_sections = state.portal_ritual_sections or {}
	local ritual = state.portal_ritual_sections[section_index]
	local now = tonumber(mod._mission_clock) or Managers.time:time("gameplay")
	if ritual then
		update_ritual(ritual, now)
		return
	end
	if not section_is_enabled(section_index) then return end
	local position, extraction, _, nav_world = portal_position(logic, logic._expedition and logic._expedition[section_index])
	if not position then return end
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	local player_position = player_unit and Unit.alive(player_unit) and vector3(Unit.world_position(player_unit, 1))
	if not player_position or Vector3.distance(player_position, position) > RITUALIST_TRIGGER_DISTANCE then return end
	if not start_ritual(logic, section_index, state, position, extraction, nav_world)
		and not mod._cwo_portal_ritual_spawn_warned then
		mod._cwo_portal_ritual_spawn_warned = true
		mod:warning("CWO warp portal ritual could not start; see preceding warning for the failed stage")
	end
end

mod._cwo_portal_ritual_on_ritualist_death = function(unit)
	for _, ritual in pairs(State.get().portal_ritual_sections or {}) do
		for index, ritualist in ipairs(ritual.ritualists or {}) do
			if ritualist == unit then
				record_ritualist_death(ritual, index, unit)
				return
			end
		end
	end
end

function PortalRituals.cleanup()
	local state = State.get()
	for _, ritual in pairs(state.portal_ritual_sections or {}) do cleanup_ritual(ritual) end
	state.portal_ritual_sections = {}
	mod._cwo_portal_prime_queued_sections = {}
end

mod._cwo_portal_ritual_cleanup = PortalRituals.cleanup

return PortalRituals
