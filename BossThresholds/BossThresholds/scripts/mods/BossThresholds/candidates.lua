local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- Every MonsterSpawner the level builds, and the trigger lines each one implies.
--
-- MonsterSpawner.init runs on every client, not just the server: only add_monster_spawn_point inside it
-- is gated on is_server. So a client sees every candidate the server sees. What it cannot see is which
-- one the server rolled, so this is the full candidate set, not a prediction.
--
-- The server registers a point (monster_pacing.lua add_spawn_point) with
--     D           = MainPathQueries.closest_position(main_path_connection node), second return
--     monster at    D - spawn_distance                     (40)
--     patrol at     D - spawn_distance - boss_patrol_extra  (60), monster points only
-- and fires when line <= ahead_travel_distance. Both lines are reproduced here exactly.
local Candidates = {}

local SPAWN_DISTANCE, PATROL_EXTRA = 40, 20
do
	local ok, settings = pcall(require, "scripts/settings/monster/monster_settings")
	if ok and type(settings) == "table" then
		SPAWN_DISTANCE = tonumber(settings.spawn_distance) or SPAWN_DISTANCE
		PATROL_EXTRA = tonumber(settings.boss_patrol_extra_spawn_distance) or PATROL_EXTRA
	end
end

local PREFIX = { monsters = "M", witches = "W", captains = "C" }

-- Line kinds tracked per spawn type. Captain points are the monster points re-registered server-side,
-- so a captain spawner of its own is listed but not tracked.
local KINDS = {
	monsters = { { "monster", "line_m" }, { "patrol", "line_p" } },
	witches = { { "witch", "line_m" } },
}

local records = {}
local resolved = false
local by_type = {}

local MainPathQueries = nil
local function queries()
	if MainPathQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/main_path_queries")
		MainPathQueries = ok and m or false
	end
	return MainPathQueries or nil
end

local function is_finite_number(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Positions are boxed here because MonsterSpawner.init runs during level load, long before the main path
-- may be registered on this client, and an unboxed Vector3 does not survive the frame.
function Candidates.record(unit, spawn_type, section, connection_position, spawn_position, on_mesh)
	if resolved then
		-- The server rolls its spawns at gameplay post-init, so a spawner appearing after that can never
		-- be picked. Say so rather than silently ignoring it.
		modules.Log.line("late_spawner", { { "type", spawn_type }, { "section", section } })
		return
	end
	records[#records + 1] = {
		unit = unit,
		spawn_type = spawn_type,
		section = section,
		connection = Vector3Box(connection_position),
		spawn = Vector3Box(spawn_position),
		on_mesh = on_mesh,
	}
end

-- The hook body: read what the component itself reads. on_mesh repeats the server's own filter
-- (add_spawn_point drops a point when position_on_mesh_with_outside_position finds nothing), using the
-- nav world init was handed. nil means the check could not run, not that it failed.
--
-- The snapped point is also what the candidate keeps as its position. The server spawns a monster on the
-- snapped point, not the spawner itself, and that snap reaches up to 5m sideways (lateral 5), so matching
-- against the raw spawner position would need a loose distance rule that lets other spawns through.
function Candidates.from_component(component, unit, nav_world)
	local spawn_type = component:get_data(unit, "spawn_type")
	local section = component:get_data(unit, "section")
	local connection = Unit.world_position(unit, Unit.node(unit, "main_path_connection"))
	local spawn_position = Unit.local_position(unit, 1)
	local on_mesh, snapped_position = nil, nil
	if nav_world then
		local ok, nav = pcall(require, "scripts/utilities/nav_queries")
		if ok and nav and nav.position_on_mesh_with_outside_position then
			local ok_mesh, snapped = pcall(nav.position_on_mesh_with_outside_position, nav_world, nil, spawn_position, 1, 1, 5)
			if ok_mesh then
				on_mesh = snapped ~= nil
				snapped_position = snapped
			end
		end
	end
	Candidates.record(unit, spawn_type, section, connection, snapped_position or spawn_position, on_mesh)
end

local function alive(unit)
	local ok, is_alive = pcall(Unit.alive, unit)
	return ok and is_alive
end

local function by_distance(a, b)
	return a.D < b.D
end

-- Every { unit, component } the level holds for a component name, read from the component system. It
-- lists every unit carrying a component on a client too (ComponentSystem.on_add_extension has no server
-- gate), and its component instances are the ones init ran on, so they answer get_data like the hook's
-- self. The server's MutatorSpawner reads its spawners the same way (mutator_spawner.lua). Empty when the
-- system is not there.
function Candidates.level_components(component_name)
	local out = {}
	local state = Managers and Managers.state
	local extension = state and state.extension
	if not (extension and type(extension.system) == "function") then
		return out
	end
	local ok_system, system = pcall(extension.system, extension, "component_system")
	if not (ok_system and type(system) == "table" and type(system.get_units_from_component_name) == "function"
		and type(system.get_components) == "function") then
		return out
	end
	local ok_units, units = pcall(system.get_units_from_component_name, system, component_name)
	if not (ok_units and type(units) == "table") then
		return out
	end
	for i = 1, #units do
		local unit = units[i]
		local ok_components, components = pcall(system.get_components, system, unit, component_name)
		if ok_components and type(components) == "table" then
			for j = 1, #components do
				out[#out + 1] = { unit = unit, component = components[j] }
			end
		end
	end
	return out
end

-- The spawners the init hook did not record go through from_component now. The hook records nothing while
-- the mod is off (DMF disables a togglable mod's hooks), so a mission loaded with it off had no candidates
-- at all, and a DMF reload re-runs this file with none. Returns how many were added.
local function record_missing()
	local known = {}
	for i = 1, #records do
		known[records[i].unit] = true
	end
	local found = Candidates.level_components("MonsterSpawner")
	if #found == 0 then
		return 0
	end
	local ok_nav, nav_world = pcall(function()
		return Managers.state.nav_mesh:nav_world()
	end)
	local added = 0
	for i = 1, #found do
		local unit = found[i].unit
		if not known[unit] and alive(unit) then
			known[unit] = true
			local ok = pcall(Candidates.from_component, found[i].component, unit, ok_nav and nav_world or nil)
			if ok then
				added = added + 1
			end
		end
	end
	return added
end

function Candidates.resolve()
	if resolved then
		return true
	end
	local q = queries()
	if not (q and q.is_main_path_registered) then
		return false
	end
	local ok_registered, registered = pcall(q.is_main_path_registered)
	if not (ok_registered and registered) then
		return false
	end

	local hooked = #records
	local added = record_missing()
	if added > 0 then
		modules.Log.line("spawners_read", { { "hooked", hooked }, { "added", added } })
	end

	by_type = {}
	for i = 1, #records do
		local record = records[i]
		-- A unit from the previous mission is destroyed by now; its record is dropped here.
		if alive(record.unit) then
			local ok, _, distance = pcall(q.closest_position, record.connection:unbox())
			if ok and is_finite_number(distance) then
				local list = by_type[record.spawn_type]
				if not list then
					list = {}
					by_type[record.spawn_type] = list
				end
				list[#list + 1] = {
					spawn_type = record.spawn_type,
					section = record.section,
					D = distance,
					line_m = distance - SPAWN_DISTANCE,
					line_p = record.spawn_type == "monsters" and distance - SPAWN_DISTANCE - PATROL_EXTRA or nil,
					on_mesh = record.on_mesh,
					pos = record.spawn,
					crossed = {},
				}
			end
		end
	end
	for spawn_type, list in pairs(by_type) do
		table.sort(list, by_distance)
		local prefix = PREFIX[spawn_type] or "X"
		for i = 1, #list do
			list[i].id = prefix .. i
		end
	end
	records = {}
	resolved = true
	return true
end

function Candidates.is_resolved()
	return resolved
end

function Candidates.list(spawn_type)
	return by_type[spawn_type] or {}
end

function Candidates.types()
	local out = {}
	for spawn_type in pairs(by_type) do
		out[#out + 1] = spawn_type
	end
	table.sort(out)
	return out
end

-- Each line is reported once, the first time line <= ahead: the server's own comparison.
function Candidates.update_crossings(ahead, t)
	local crossed = {}
	if not is_finite_number(ahead) then
		return crossed
	end
	for _, spawn_type in ipairs({ "monsters", "witches" }) do
		local kinds = KINDS[spawn_type]
		local list = by_type[spawn_type] or {}
		for i = 1, #list do
			local cand = list[i]
			for k = 1, #kinds do
				local kind, field = kinds[k][1], kinds[k][2]
				local line = cand[field]
				if line and not cand.crossed[kind] and line <= ahead then
					cand.crossed[kind] = t
					crossed[#crossed + 1] = { cand = cand, kind = kind, line = line }
				end
			end
		end
	end
	return crossed
end

function Candidates.nearest_by_position(spawn_type, position)
	local best, best_distance = nil, nil
	local list = by_type[spawn_type] or {}
	for i = 1, #list do
		local d = Vector3.distance(list[i].pos:unbox(), position)
		if not best_distance or d < best_distance then
			best, best_distance = list[i], d
		end
	end
	return best, best_distance
end

function Candidates.nearest_by_distance(spawn_type, distance)
	local best, best_delta = nil, nil
	local list = by_type[spawn_type] or {}
	for i = 1, #list do
		local delta = math.abs(list[i].D - distance)
		if not best_delta or delta < best_delta then
			best, best_delta = list[i], delta
		end
	end
	return best, best_delta
end

-- Every candidate whose D is within max_delta of distance, nearest first (ties by id). A patrol is matched
-- by its centroid's distance along the route, and two points can sit that close together.
function Candidates.within_distance(spawn_type, distance, max_delta)
	local out = {}
	local list = by_type[spawn_type] or {}
	for i = 1, #list do
		local delta = math.abs(list[i].D - distance)
		if delta <= max_delta then
			out[#out + 1] = { cand = list[i], delta = delta }
		end
	end
	table.sort(out, function(a, b)
		if a.delta ~= b.delta then
			return a.delta < b.delta
		end
		return tostring(a.cand.id) < tostring(b.cand.id)
	end)
	return out
end

-- field is "line_m", "line_p" or "D". section limits the search when given.
function Candidates.find_by_line(spawn_type, field, value, section)
	local best, best_delta = nil, nil
	local list = by_type[spawn_type] or {}
	for i = 1, #list do
		local cand = list[i]
		if (section == nil or cand.section == section) and cand[field] then
			local delta = math.abs(cand[field] - value)
			if not best_delta or delta < best_delta then
				best, best_delta = cand, delta
			end
		end
	end
	return best, best_delta
end

function Candidates.reset()
	records = {}
	resolved = false
	by_type = {}
end

modules.Candidates = Candidates
return Candidates
