local mod = get_mod("RitualDangerZones")
local modules = mod:persistent_table("RitualDangerZones_modules")

-- Client-side rebuild of the nav groups the server projects player positions through. Ported from
-- RespawnRewind's navgroups.lua (branch respawnrewind-nav-groups), whose engine calls were verified in
-- game on 2026-09-08: 16ms for 136 groups, all six layers resolved.
--
-- The server's ahead comes from PathTypeLinear.update_progress_on_path: find the nav group the player
-- stands in (SpawnPointQueries.group_from_position), then project onto only the route segment that group
-- owns (MainPathQueries.closest_position_between_nodes). The nearest point on the whole route, which
-- this mod used before 1.4.0-test6, agrees in a corridor and disagrees wherever the route folds back on
-- itself, and RDZ's 20m off-route rule then held a player far behind the server's count.
--
-- Copied from BossThresholds' navgroups.lua as released in 0.3.2 (main, 7365c23, which checks the path
-- is registered before every projection) with only the mod and table names changed, so the two can be
-- diffed, plus node() and mapping() at the end. Measured against
-- the server's own number in a SoloPlay run (cm_archives Havoc, 2026-10-04): 47 of 50 line crossings
-- within 0.5m, against 28 of 50 for the nearest-point projection, which was off by up to 15m.
--
-- MainPathManager.generate_spawn_points returns early on a client, so nav_spawn_points() is nil there,
-- but the gate is in Lua and everything inside it is engine calls a client has. The server's expensive
-- half, spawn points inside each group, is not needed: GwNavSpawnPoints.create builds the group lookup.
--
-- THIS ALLOCATES ENGINE OBJECTS. GwNavTriangleGroup, GwNavSpawnPoints and GwNavTagLayerCostTable are
-- C-side handles the garbage collector never frees. teardown() destroys all three, as
-- MainPathManager.destroy does, and must run at every mission end and on unload.
local NavGroups = {}

-- MainPathSettings, the exact inputs generate_spawn_points gives the generator. Other values give groups
-- of a different shape from the server's.
local TRIANGLE_GROUP_DISTANCE = 10
local TRIANGLE_GROUP_CUTOFF_VALUES = { 25, 50, 75 }
local FORBIDDEN_LAYERS = {
	"bot_damage_drops",
	"bot_drops",
	"bot_jumps",
	"bot_ladders",
	"bot_leap_of_faith",
	"teleporters",
}

-- In a persistent table, so a second copy of this file can never hold handles the first one frees.
--   shared.state = { triangle_group, spawn_points, cost_table, group_to_node, num_groups, ... }
local shared = mod:persistent_table("RitualDangerZones_navgroups")

-- Read through rawget: a missing engine global should be a reason in the log, not an indexing error.
-- selene: allow(global_usage)
local function engine(name)
	return rawget(_G, name)
end

-- Cached: these are called for every player on every tick, and each require goes through DMF's hook.
local loaded = {}
local function required(path)
	local m = loaded[path]
	if m == nil then
		local ok, found = pcall(require, path)
		m = ok and found or false
		loaded[path] = m
	end
	return m or nil
end

local function spawn_point_queries()
	return required("scripts/managers/main_path/utilities/spawn_point_queries")
end

local function main_path_queries()
	return required("scripts/utilities/main_path_queries")
end

local function nav_queries()
	return required("scripts/utilities/nav_queries")
end

local function nav_world()
	local nav_mesh = Managers.state and Managers.state.nav_mesh
	if nav_mesh and nav_mesh.nav_world then
		local ok, world = pcall(nav_mesh.nav_world, nav_mesh)
		if ok and world then
			return world
		end
	end
	return nil
end

local function is_finite_number(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function destroy_cost_table(cost_table)
	local CostTable = engine("GwNavTagLayerCostTable")
	if CostTable and CostTable.destroy then
		pcall(CostTable.destroy, cost_table)
	end
end

-- Forbid the six layers the server forbids, so no group floods across a bot jump or a teleporter. A
-- mistake here fails silently: the groups reach further than the server's.
local function build_cost_table()
	local CostTable = engine("GwNavTagLayerCostTable")
	if not CostTable or not CostTable.create then
		return nil, "GwNavTagLayerCostTable is not available to mods"
	end
	local ok, cost_table = pcall(CostTable.create)
	if not ok or not cost_table then
		return nil, "GwNavTagLayerCostTable.create failed"
	end
	local nav_mesh = Managers.state and Managers.state.nav_mesh
	if not nav_mesh or not nav_mesh.nav_tag_layer_id then
		destroy_cost_table(cost_table)
		return nil, "no nav_mesh manager to resolve layer ids"
	end
	local resolved, missing = 0, {}
	for i = 1, #FORBIDDEN_LAYERS do
		local name = FORBIDDEN_LAYERS[i]
		local ok_id, id = pcall(nav_mesh.nav_tag_layer_id, nav_mesh, name)
		if ok_id and id and pcall(CostTable.forbid_layer, cost_table, id) then
			resolved = resolved + 1
		else
			missing[#missing + 1] = name
		end
	end
	return cost_table, nil, resolved, missing
end

-- One attempt per mission, made once the main path is registered. Returns true, or false and a reason,
-- having destroyed anything it allocated on the way.
function NavGroups.build()
	if shared.state then
		return true
	end
	if shared.tried then
		return false, shared.last_error
	end
	shared.tried = true
	shared.last_error = nil

	local function fail(reason)
		shared.last_error = reason
		return false, reason
	end

	local spq = spawn_point_queries()
	if not (spq and spq.generate_nav_triangle_group and spq.group_from_position) then
		return fail("spawn_point_queries module unavailable")
	end
	local SpawnPoints = engine("GwNavSpawnPoints")
	if not SpawnPoints or not SpawnPoints.create then
		return fail("GwNavSpawnPoints is not available to mods")
	end
	local TriangleGroup = engine("GwNavTriangleGroup")
	if not TriangleGroup or not TriangleGroup.destroy then
		return fail("GwNavTriangleGroup is not available to mods")
	end
	local world = nav_world()
	if not world then
		return fail("no nav world")
	end
	local mpq = main_path_queries()
	if not (mpq and mpq.is_main_path_registered and mpq.closest_position_between_nodes) then
		return fail("MainPathQueries unavailable")
	end
	local ok_reg, registered = pcall(mpq.is_main_path_registered)
	if not ok_reg or not registered then
		return fail("main path not registered")
	end

	local cost_table, cost_error, layers_resolved, layers_missing = build_cost_table()
	if not cost_table then
		return fail(cost_error)
	end

	local started = os.clock()
	local ok_group, triangle_group, _seeds, group_to_node = pcall(
		spq.generate_nav_triangle_group, world, TRIANGLE_GROUP_DISTANCE, TRIANGLE_GROUP_CUTOFF_VALUES, cost_table)
	if not ok_group or not triangle_group or type(group_to_node) ~= "table" then
		-- A triangle group that came back without a usable node map is a handle too.
		if ok_group and triangle_group then
			pcall(TriangleGroup.destroy, triangle_group)
		end
		destroy_cost_table(cost_table)
		return fail("generate_nav_triangle_group failed: " .. tostring(triangle_group))
	end
	local ok_points, spawn_points = pcall(SpawnPoints.create, world, triangle_group)
	if not ok_points or not spawn_points then
		pcall(TriangleGroup.destroy, triangle_group)
		destroy_cost_table(cost_table)
		return fail("GwNavSpawnPoints.create failed")
	end
	local build_ms = (os.clock() - started) * 1000

	local num_groups = nil
	if SpawnPoints.get_count then
		local ok_count, groups = pcall(SpawnPoints.get_count, spawn_points)
		if ok_count and type(groups) == "number" then
			num_groups = groups
		end
	end
	local nodes_mapped = 0
	for _ in pairs(group_to_node) do
		nodes_mapped = nodes_mapped + 1
	end
	shared.state = {
		triangle_group = triangle_group,
		spawn_points = spawn_points,
		cost_table = cost_table,
		group_to_node = group_to_node,
		num_groups = num_groups,
		nodes_mapped = nodes_mapped,
		build_ms = build_ms,
		layers_resolved = layers_resolved,
		layers_missing = layers_missing,
	}
	return true
end

function NavGroups.ready()
	return shared.state ~= nil
end

function NavGroups.status()
	local state = shared.state
	return {
		built = state ~= nil,
		reason = shared.last_error,
		groups = state and state.num_groups,
		nodes = state and state.nodes_mapped,
		build_ms = state and state.build_ms,
		layers = state and state.layers_resolved,
		missing = state and #state.layers_missing > 0 and table.concat(state.layers_missing, ",") or nil,
	}
end

-- Snapped onto the nav mesh, for a group lookup only: group_from_position searches 1.5m above and below
-- the position it is given.
function NavGroups.snap(position)
	local nq = nav_queries()
	local world = nav_world()
	if not (nq and nq.position_on_mesh_with_outside_position and world and position) then
		return nil
	end
	local ok, snapped = pcall(nq.position_on_mesh_with_outside_position, world, nil, position, 1, 1, 1)
	return ok and snapped or nil
end

-- The group a position falls in, or nil when it is in none.
function NavGroups.group_index(position)
	local state = shared.state
	if not (state and position) then
		return nil
	end
	local spq = spawn_point_queries()
	local world = nav_world()
	if not (spq and world) then
		return nil
	end
	local ok, group_index = pcall(spq.group_from_position, world, state.spawn_points, position)
	return ok and group_index or nil
end

-- The server's projection: position onto the segment owned by group_index. Returns the travel distance,
-- or nil plus a reason. Never falls back to the whole-route projection; the caller decides.
function NavGroups.distance(position, group_index)
	local state = shared.state
	if not state then
		return nil, "not built"
	end
	local start_index = group_index and state.group_to_node[group_index]
	if not start_index then
		return nil, "group maps to no path node"
	end
	local mpq = main_path_queries()
	if not (mpq and mpq.is_main_path_registered) then
		return nil, "MainPathQueries unavailable"
	end
	-- Asked every time, not only at build: an expedition unregisters the path at each location change,
	-- and the engine query then crashes the game outright.
	local ok_reg, registered = pcall(mpq.is_main_path_registered)
	if not (ok_reg and registered) then
		return nil, "main path not registered"
	end
	local ok, _projected, travel_distance = pcall(mpq.closest_position_between_nodes, position, start_index, start_index + 1)
	if not ok or not is_finite_number(travel_distance) then
		return nil, "projection failed"
	end
	return travel_distance
end

-- RDZ additions, not in BossThresholds' copy: read access for the trigger log's nav-group check and
-- drift line. The path node a group owns, or nil.
function NavGroups.node(group_index)
	local state = shared.state
	return state and group_index and state.group_to_node[group_index] or nil
end

-- The whole group to path node table and the group count, or nil before a build.
function NavGroups.mapping()
	local state = shared.state
	if not state then
		return nil
	end
	return state.group_to_node, state.num_groups
end

-- Destroys the engine handles and clears the one-attempt flag. Safe when nothing was built.
function NavGroups.teardown()
	local state = shared.state
	if state then
		local SpawnPoints = engine("GwNavSpawnPoints")
		local TriangleGroup = engine("GwNavTriangleGroup")
		if SpawnPoints and SpawnPoints.destroy then
			pcall(SpawnPoints.destroy, state.spawn_points)
		end
		if TriangleGroup and TriangleGroup.destroy then
			pcall(TriangleGroup.destroy, state.triangle_group)
		end
		destroy_cost_table(state.cost_table)
	end
	shared.state = nil
	shared.tried = nil
	shared.last_error = nil
end

modules.NavGroups = NavGroups
return NavGroups
