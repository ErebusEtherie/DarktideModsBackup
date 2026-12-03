local Targeting = {}
Targeting.__index = Targeting

local TARGET_NODE = "enemy_aim_target_03"
local TORSO_NODE = "enemy_aim_target_02"
local FULL_CIRCLE = math.pi
local LOS_FILTER = "filter_interactable_line_of_sight_marker_check"
local MAX_STANDARD_PRIORITY = 5
local FIXED_PRIORITY = 6
local POXBURSTER_SAFE_DISTANCE = 10
local FIXED_BRAIN_PRIORITIES = {
	renegade_netgunner = FIXED_PRIORITY,
	renegade_radio_operator = FIXED_PRIORITY,
}
local DISTANT_FIXED_BRAIN_PRIORITIES = {
	chaos_poxwalker_bomber = FIXED_PRIORITY,
}
local DEFAULT_BRAIN_PRIORITIES = {
	chaos_armored_infected = 2,
	chaos_armored_hound = 5,
	chaos_beast_of_nurgle = 4,
	chaos_daemonhost = 4,
	chaos_hound = 5,
	chaos_hound_mutator = 5,
	chaos_lesser_mutated_poxwalker = 2,
	chaos_mutator_daemonhost = 4,
	chaos_mutator_ritualist = 4,
	chaos_mutated_poxwalker = 2,
	chaos_newly_infected = 2,
	chaos_ogryn_bulwark = 3,
	chaos_ogryn_executor = 3,
	chaos_ogryn_gunner = 4,
	chaos_ogryn_houndmaster = 4,
	chaos_plague_ogryn = 4,
	chaos_poxwalker = 2,
	chaos_spawn = 4,
	cultist_assault = 2,
	cultist_berzerker = 3,
	cultist_captain = 4,
	cultist_flamer = 4,
	cultist_grenadier = 4,
	cultist_gunner = 4,
	cultist_melee = 2,
	cultist_mutant = 5,
	cultist_mutant_mutator = 5,
	cultist_ritualist = 4,
	cultist_shocktrooper = 3,
	cultist_vanguard = 2,
	renegade_assault = 2,
	renegade_berzerker = 3,
	renegade_captain = 4,
	renegade_executor = 3,
	renegade_flamer = 4,
	renegade_flamer_mutator = 4,
	renegade_grenadier = 4,
	renegade_gunner = 4,
	renegade_melee = 2,
	renegade_plasma_gunner = 4,
	renegade_rifleman = 2,
	renegade_shocktrooper = 3,
	renegade_sniper = 5,
	renegade_twin_captain = 4,
	renegade_twin_captain_two = 4,
	renegade_vanguard = 2,
}

local function gameplay_time()
	local time_manager = Managers and Managers.time
	if not time_manager or type(time_manager.has_timer) ~= "function" or type(time_manager.time) ~= "function" then
		return 0
	end
	local timer_ok, exists = pcall(time_manager.has_timer, time_manager, "gameplay")
	if not timer_ok or not exists then
		return 0
	end
	local ok, time = pcall(time_manager.time, time_manager, "gameplay")
	return ok and type(time) == "number" and time == time and time < math.huge and time > 0 and time or 0
end

local function vector_direction_and_distance(origin, target)
	if not origin or not target then
		return nil, nil
	end

	local offset = target - origin
	local distance = Vector3.length(offset)

	if not distance or distance <= 0.001 then
		return nil, distance
	end

	return offset / distance, distance
end

local function breed_from_unit(unit)
	local unit_data = ScriptUnit and ScriptUnit.has_extension(unit, "unit_data_system")

	if not unit_data then
		return nil
	end

	if unit_data.breed then
		local ok, breed = pcall(unit_data.breed, unit_data)

		if ok then
			return breed
		end
	end

	return unit_data._breed
end

local function unit_is_alive(unit)
	if not unit then
		return false
	end

	if HEALTH_ALIVE then
		return HEALTH_ALIVE[unit] == true
	end

	return Unit and Unit.alive(unit) or false
end

local function valid_target(unit)
	if not unit_is_alive(unit) then
		return false
	end

	local breed = breed_from_unit(unit)

	if not breed or breed.is_untargetable then
		return false
	end

	if not breed.tags or not breed.tags.witch then
		return true
	end

	local blackboard = BLACKBOARDS and BLACKBOARDS[unit]
	local perception = blackboard and blackboard.perception

	return perception and perception.aggro_state == "aggroed" or false
end

local function unit_node_position(unit, node_name)
	if not unit or not Unit or not Unit.alive(unit) or not Unit.has_node(unit, node_name) then
		return nil
	end

	local node = Unit.node(unit, node_name)

	return Unit.world_position(unit, node)
end

local function clear_array(array)
	for index = #array, 1, -1 do
		array[index] = nil
	end
end

local MAX_QUERY_TARGETS = 32

function Targeting:new(_, smite_spatial_selector)
	return setmetatable({
		_results = {},
		_positions = {},
		_distances = {},
		_selected_units = {},
		_selected_scores = {},
		_smite_pool_units = {},
		_smite_pool_directions = {},
		_smite_spatial_selector = smite_spatial_selector,
		_smite_cache = { expires_at = 0, units = {}, count = 0 },
		_brain_cache = { expires_at = 0, units = {}, count = 0 },
		_los_cache = setmetatable({}, { __mode = "k" }),
		_visibility_world = nil,
		_visibility_raycast = nil,
	}, self)
end

function Targeting:clear()
	clear_array(self._results)
	clear_array(self._positions)
	clear_array(self._distances)
	clear_array(self._selected_units)
	clear_array(self._selected_scores)
	clear_array(self._smite_pool_units)
	clear_array(self._smite_pool_directions)

	if self._smite_spatial_selector then
		self._smite_spatial_selector:clear()
	end
	clear_array(self._smite_cache.units)
	clear_array(self._brain_cache.units)
	self._smite_cache.expires_at = 0
	self._smite_cache.count = 0
	self._brain_cache.expires_at = 0
	self._brain_cache.count = 0
	self._smite_cache.player_unit = nil
	self._smite_cache.extension = nil
	self._brain_cache.player_unit = nil
	self._brain_cache.extension = nil
	self._los_cache = setmetatable({}, { __mode = "k" })
	self._visibility_world = nil
	self._visibility_raycast = nil
end

function Targeting:_targeting_context(player_unit)
	local extension_manager = Managers and Managers.state and Managers.state.extension
	local broadphase_system = extension_manager and extension_manager:system("broadphase_system")
	local side_system = extension_manager and extension_manager:system("side_system")
	local side = side_system and side_system.side_by_unit and side_system.side_by_unit[player_unit]
	local enemy_side_names = side and side:relation_side_names("enemy")

	return broadphase_system and broadphase_system.broadphase, enemy_side_names
end

function Targeting:_ray_origin(player_unit)
	if not player_unit then
		return nil
	end

	local unit_data = ScriptUnit and ScriptUnit.has_extension(player_unit, "unit_data_system")
	local first_person = unit_data and unit_data:read_component("first_person")
	local position = first_person and first_person.position

	return position or POSITION_LOOKUP and POSITION_LOOKUP[player_unit]
end

function Targeting:_forward(player_unit)
	if not player_unit then
		return nil
	end

	local unit_data = ScriptUnit and ScriptUnit.has_extension(player_unit, "unit_data_system")
	local first_person = unit_data and unit_data:read_component("first_person")
	local rotation = first_person and first_person.rotation

	if not rotation then
		return Vector3.forward()
	end

	return Vector3.normalize(Quaternion.forward(rotation))
end

function Targeting:_line_of_sight(smart_targeting_extension, origin, target_position, target_unit, cache_slot)
	local physics_world = smart_targeting_extension and smart_targeting_extension._physics_world
	if physics_world ~= self._visibility_world then
		self._visibility_world = physics_world
		self._visibility_raycast = nil
		self._los_cache = setmetatable({}, { __mode = "k" })
	end
	local now = gameplay_time()
	local unit_cache = self._los_cache[target_unit]
	local cached = unit_cache and unit_cache[cache_slot]

	if cached and now <= cached.expires_at then
		return cached.visible
	end

	if self._visibility_raycast == nil and physics_world and PhysicsWorld and PhysicsWorld.make_raycast then
		local ok, raycast =
			pcall(PhysicsWorld.make_raycast, physics_world, "closest", "types", "both", "collision_filter", LOS_FILTER)
		self._visibility_raycast = ok and raycast or false
	end

	local direction, distance = vector_direction_and_distance(origin, target_position)
	local visible = false
	local resolved = false
	local raycast = smart_targeting_extension and smart_targeting_extension._visibility_raycast_object
		or self._visibility_raycast ~= false and self._visibility_raycast

	if direction and raycast and Raycast and Raycast.cast then
		local ok, hit = pcall(Raycast.cast, raycast, origin, direction, distance)

		if ok then
			visible = not hit
			resolved = true
		end
	end

	if direction and not resolved and physics_world and PhysicsWorld and PhysicsWorld.raycast then
		local ok, hit = pcall(
			PhysicsWorld.raycast,
			physics_world,
			origin,
			direction,
			distance,
			"closest",
			"collision_filter",
			LOS_FILTER
		)
		visible = ok and not hit
	end

	unit_cache = unit_cache or {}
	self._los_cache[target_unit] = unit_cache
	unit_cache[cache_slot] = cached or {}
	unit_cache[cache_slot].visible = visible
	unit_cache[cache_slot].expires_at = now + (visible and 0.025 or 0.08)

	return visible
end

function Targeting:_visible_position(smart_targeting_extension, origin, target_unit)
	local position = unit_node_position(target_unit, TARGET_NODE)

	if position and self:_line_of_sight(smart_targeting_extension, origin, position, target_unit, TARGET_NODE) then
		return position
	end

	position = unit_node_position(target_unit, TORSO_NODE)

	if position and self:_line_of_sight(smart_targeting_extension, origin, position, target_unit, TORSO_NODE) then
		return position
	end

	return nil
end

function Targeting:_priority(target_unit, distance)
	local breed = breed_from_unit(target_unit)
	local breed_name = breed and breed.name
	local fixed_priority = breed_name and FIXED_BRAIN_PRIORITIES[breed_name]

	if fixed_priority then
		return fixed_priority
	end

	local distant_priority = breed_name and DISTANT_FIXED_BRAIN_PRIORITIES[breed_name]

	if distant_priority then
		return distance and distance >= POXBURSTER_SAFE_DISTANCE and distant_priority or 0
	end

	local value = breed_name and DEFAULT_BRAIN_PRIORITIES[breed_name]

	return math.max(0, math.min(MAX_STANDARD_PRIORITY, value or 1))
end

function Targeting:is_valid_target(target_unit)
	return valid_target(target_unit)
end

function Targeting:is_valid_target_in_range(player_unit, target_unit, range)
	if not valid_target(target_unit) or type(range) ~= "number" or range <= 0 then
		return false
	end

	local origin = self:_ray_origin(player_unit)
	local target_position = POSITION_LOOKUP and POSITION_LOOKUP[target_unit]

	if not target_position then
		target_position = unit_node_position(target_unit, TARGET_NODE) or unit_node_position(target_unit, TORSO_NODE)
	end

	return origin and target_position and Vector3.distance_squared(origin, target_position) <= range * range or false
end

function Targeting:is_valid_locked_target(player_unit, smart_targeting_extension, target_unit, range)
	if not valid_target(target_unit) then
		return false
	end

	local origin = self:_ray_origin(player_unit)
	local target_position = origin and self:_visible_position(smart_targeting_extension, origin, target_unit)
	local distance = target_position and Vector3.distance(origin, target_position)

	return distance and distance <= range and self:_priority(target_unit, distance) > 0 or false
end

function Targeting:is_valid_committed_target(player_unit, target_unit, range)
	return self:is_valid_target_in_range(player_unit, target_unit, range)
		and self:priority_for_unit(player_unit, target_unit) > 0
end

function Targeting:is_visible_target_in_range(player_unit, smart_targeting_extension, target_unit, range)
	return self:is_valid_target_in_range(player_unit, target_unit, range)
		and self:_visible_position(smart_targeting_extension, self:_ray_origin(player_unit), target_unit) ~= nil
end

function Targeting:priority_for_unit(player_unit, target_unit)
	if not valid_target(target_unit) then
		return 0
	end

	local origin = self:_ray_origin(player_unit)
	local target_position = POSITION_LOOKUP and POSITION_LOOKUP[target_unit]
	local distance = origin and target_position and Vector3.distance(origin, target_position)

	return self:_priority(target_unit, distance)
end

function Targeting:_insert_candidate(target_unit, score, limit)
	local selected_units = self._selected_units
	local selected_scores = self._selected_scores
	local count = #selected_units
	local insert_at = count + 1

	for index = 1, count do
		if score < selected_scores[index] then
			insert_at = index
			break
		end
	end

	if insert_at > limit then
		return
	end

	local last = math.min(count + 1, limit)

	for index = last, insert_at + 1, -1 do
		selected_units[index] = selected_units[index - 1]
		selected_scores[index] = selected_scores[index - 1]
	end

	selected_units[insert_at] = target_unit
	selected_scores[insert_at] = score

	if #selected_units > limit then
		selected_units[limit + 1] = nil
		selected_scores[limit + 1] = nil
	end
end

function Targeting:_cache_is_valid(cache, player_unit, smart_targeting_extension, range)
	local now = gameplay_time()
	if
		now <= 0
		or now > cache.expires_at
		or now < (cache.sampled_at or 0)
		or cache.player_unit ~= player_unit
		or cache.extension ~= smart_targeting_extension
		or cache.range ~= range
	then
		return false
	end

	for index = 1, cache.count do
		if not valid_target(cache.units[index]) then
			return false
		end
	end

	return true
end

function Targeting:_cache_contains(cache, target_unit)
	for index = 1, cache.count do
		if cache.units[index] == target_unit then
			return true
		end
	end

	return false
end

function Targeting:_append_visible(cache, limit, smart_targeting_extension, origin, target_unit)
	if not target_unit or self:_cache_contains(cache, target_unit) then
		return false
	end

	if not self:_visible_position(smart_targeting_extension, origin, target_unit) then
		return false
	end

	cache.count = cache.count + 1
	cache.units[cache.count] = target_unit

	return cache.count >= limit
end

function Targeting:_fill_spatial_smite_cache(cache, limit, smart_targeting_extension, origin, forward)
	local selector = self._smite_spatial_selector

	if not selector then
		return false
	end

	local pool_units = self._smite_pool_units
	local pool_directions = self._smite_pool_directions

	clear_array(pool_units)
	clear_array(pool_directions)

	-- Include the bounded query result: a nearer front group must not hide a
	-- valid side/back root merely because it occupies the first eight slots.
	for index = 1, math.min(#self._selected_units, MAX_QUERY_TARGETS) do
		local target_unit = self._selected_units[index]
		local target_position = POSITION_LOOKUP and POSITION_LOOKUP[target_unit]
		local direction = target_position and vector_direction_and_distance(origin, target_position)

		if direction then
			pool_units[#pool_units + 1] = target_unit
			pool_directions[#pool_directions + 1] = direction
		end
	end

	local order, count = selector:select(pool_directions, #pool_directions, forward)
	-- Engine Vector3 values are temporary; only units/indices survive the scan.
	clear_array(pool_directions)

	for index = 1, count do
		if self:_append_visible(cache, limit, smart_targeting_extension, origin, pool_units[order[index]]) then
			return true
		end
	end

	-- Position lookup can be temporarily unavailable for a candidate. Fall
	-- back to the complete distance-ordered list and reuse the LOS cache.
	for index = 1, #self._selected_units do
		if self:_append_visible(cache, limit, smart_targeting_extension, origin, self._selected_units[index]) then
			return true
		end
	end

	return cache.count > 0
end

function Targeting:_scan(
	player_unit,
	smart_targeting_extension,
	range,
	scan_interval,
	limit,
	prioritize,
	cache,
	spatial
)
	if self:_cache_is_valid(cache, player_unit, smart_targeting_extension, range) then
		return cache.units, cache.count
	end

	cache.sampled_at = gameplay_time()
	cache.expires_at = cache.sampled_at + scan_interval
	cache.player_unit = player_unit
	cache.extension = smart_targeting_extension
	cache.range = range
	cache.count = 0
	clear_array(cache.units)

	if cache.sampled_at <= 0 or not unit_is_alive(player_unit) then
		return cache.units, 0
	end

	local broadphase, enemy_side_names = self:_targeting_context(player_unit)
	local origin = self:_ray_origin(player_unit)
	local forward = self:_forward(player_unit)

	if
		not broadphase
		or not enemy_side_names
		or not origin
		or not forward
		or not EngineOptimized
		or not EngineOptimized.smart_targeting_query
	then
		return cache.units, 0
	end

	clear_array(self._results)
	clear_array(self._positions)
	clear_array(self._distances)
	clear_array(self._selected_units)
	clear_array(self._selected_scores)

	local ok, count = pcall(
		EngineOptimized.smart_targeting_query,
		broadphase,
		TARGET_NODE,
		origin,
		forward,
		1,
		range,
		FULL_CIRCLE,
		0.2,
		1.8,
		MAX_QUERY_TARGETS,
		self._results,
		self._positions,
		self._distances,
		enemy_side_names
	)

	-- The returned positions contain frame-scoped engine vectors, never cache them.
	clear_array(self._positions)
	if not ok or type(count) ~= "number" or count ~= count then
		return cache.units, 0
	end
	count = math.max(0, math.min(MAX_QUERY_TARGETS, math.floor(count)))

	for index = 1, count do
		local target_unit = self._results[index]

		if target_unit and target_unit ~= player_unit and valid_target(target_unit) then
			local distance = tonumber(self._distances[index])

			if not distance then
				local target_position = POSITION_LOOKUP and POSITION_LOOKUP[target_unit]

				distance = target_position and Vector3.distance(origin, target_position)
			end

			if distance and distance >= 0 and distance <= range then
				local priority = prioritize and self:_priority(target_unit, distance) or 1

				if priority > 0 then
					local score = prioritize and distance - priority * 1000 or distance

					self:_insert_candidate(target_unit, score, count)
				end
			end
		end
	end

	if spatial and self._smite_spatial_selector then
		self:_fill_spatial_smite_cache(cache, limit, smart_targeting_extension, origin, forward)
		return cache.units, cache.count
	end

	-- Brain Rupture and non-distributed Smite fall back to distance/priority
	-- order and stop raycasts as soon as every slot is filled.
	for index = 1, #self._selected_units do
		local target_unit = self._selected_units[index]

		if self:_append_visible(cache, limit, smart_targeting_extension, origin, target_unit) then
			break
		end
	end

	return cache.units, cache.count
end

function Targeting:smite_targets(player_unit, smart_targeting_extension, range, interval)
	return self:_scan(player_unit, smart_targeting_extension, range, interval, 3, false, self._smite_cache, true)
end

function Targeting:brain_target(player_unit, smart_targeting_extension, range, interval)
	local units, count = self:_scan(player_unit, smart_targeting_extension, range, interval, 1, true, self._brain_cache)

	return count > 0 and units[1] or nil
end

return Targeting
