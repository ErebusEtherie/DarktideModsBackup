local mod = get_mod("SoloWarrior")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")
local Breeds = require("scripts/settings/breed/breeds")

local DormantHosts = {}
local BREED = "chaos_daemonhost_torment"
local BUDGETS = {
	{ { 1, 3 }, { 3, 5 }, { 5, 8 } },
	{ { 3, 6 }, { 7, 11 }, { 11, 16 } },
	{ { 6, 10 }, { 12, 18 }, { 18, 25 } },
}
local SPAWN_INTERVAL = 5
local MIN_PLAYER_DISTANCE = 24
local MAX_PLAYER_DISTANCE = 85
local MIN_HOST_SPACING_SQUARED = 9 * 9

local function candidate_position(pacing, player_unit, occupied)
	local main_path = Managers.state and Managers.state.main_path
	if not main_path or not pacing or not pacing._nav_world or not player_unit
		or not Unit.alive(player_unit) or not main_path.spawn_point_positions
		or main_path.is_main_path_ready and not main_path:is_main_path_ready() then
		return nil
	end
	local origin = Unit.world_position(player_unit, 1)
	local route = pacing._path
	local project = route and route.travel_distance_from_position
	local player_route
	if project then
		local ok, distance = pcall(project, route, origin)
		if ok and type(distance) == "number" then player_route = distance end
	end
	local forward = Quaternion.forward(Unit.world_rotation(player_unit, 1))
	local candidates = {}
	for _, groups in ipairs(main_path:spawn_point_positions() or {}) do
		for _, points in ipairs(groups) do
			for _, boxed in ipairs(points) do
				local point = boxed:unbox()
				local distance = Vector3.distance(origin, point)
				if distance >= MIN_PLAYER_DISTANCE and distance <= MAX_PLAYER_DISTANCE then
					local ahead = false
					if player_route and project then
						local ok, point_route = pcall(project, route, point)
						ahead = ok and type(point_route) == "number"
							and point_route - player_route >= MIN_PLAYER_DISTANCE
							and point_route - player_route <= MAX_PLAYER_DISTANCE
					else
						local dx, dy, dz = point.x - origin.x, point.y - origin.y, point.z - origin.z
						ahead = dx * forward.x + dy * forward.y + dz * forward.z >= distance * 0.25
					end
					if ahead then
						local separated = true
						for _, used in ipairs(occupied) do
							local dx, dy, dz = point.x - used[1], point.y - used[2], point.z - used[3]
							if dx * dx + dy * dy + dz * dz < MIN_HOST_SPACING_SQUARED then
								separated = false
								break
							end
						end
						if separated then
							local altitude = GwNavQueries.triangle_from_position(pacing._nav_world, point, 1, 1)
							if type(altitude) == "number" then
								candidates[#candidates + 1] = { point.x, point.y, altitude }
							end
						end
					end
				end
			end
		end
	end
	if #candidates == 0 then return nil end
	return candidates[math.random(#candidates)]
end

function DormantHosts.update(dt, logic, section_index)
	if not State.is_active() or not logic or not logic._is_server or not section_index
		or not Breeds[BREED] then return end
	local state = State.get()
	state.dormant_host_sections = state.dormant_host_sections or {}
	local section = state.dormant_host_sections[section_index]
	if not section then
		local tier = math.max(1, math.min(3, math.floor(tonumber(mod._active_difficulty_tier) or 1)))
		local zone = math.max(1, math.min(3, section_index))
		local range = BUDGETS[tier][zone]
		section = { target = math.random(range[1], range[2]), spawned = 0, elapsed = 0, occupied = {} }
		state.dormant_host_sections[section_index] = section
		mod:info("CWO dormant Torment Daemonhosts: section " .. section_index .. ", target " .. section.target)
	end
	if section.disabled or section.spawned >= section.target then return end
	section.elapsed = section.elapsed + (tonumber(dt) or 0)
	if section.elapsed < SPAWN_INTERVAL then return end
	section.elapsed = 0
	local managers = Managers.state
	local spawn = managers and managers.minion_spawn
	local pacing = mod._pacing_manager
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if not spawn or not pacing or not player_unit then return end
	local ok_position, point = pcall(candidate_position, pacing, player_unit, section.occupied)
	if not ok_position then
		section.disabled = true
		mod:warning("CWO dormant Daemonhost placement disabled in this section: " .. tostring(point))
		return
	end
	if not point then return end
	local ok_spawn, unit = pcall(spawn.spawn_minion, spawn, BREED,
		Vector3(point[1], point[2], point[3]), Quaternion.identity(), 2,
		{ optional_aggro_state = "passive", spawn_source = "CWO dormant Daemonhost" })
	if not ok_spawn then
		section.disabled = true
		mod:warning("CWO dormant Daemonhost spawning disabled in this section: " .. tostring(unit))
		return
	end
	if unit then
		section.spawned = section.spawned + 1
		section.occupied[#section.occupied + 1] = point
	end
end

return DormantHosts
