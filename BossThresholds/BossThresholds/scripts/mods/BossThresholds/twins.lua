local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- Where the Twins can spawn, the trigger line of each spot, and the chance of each.
--
-- The havoc Twins modifier spawns them once per mission, at one spot out of a fixed per-map list
-- (mutator_spawner.lua on_spawn_points_generated, game 1.13.0). The server builds the list from the
-- template's spawn_locations() plus every level MutatorSpawner component, then for each location:
--     snapped = NavQueries.position_on_mesh_guaranteed(nav_world, wanted, 5, 5)
--               dropped when nil, or when snapped is more than 2m from wanted on the flat
--     travel  = MainPathQueries.closest_travel_distance_vertical_aware(segments, snapped, 4)
--               or main_path:travel_distance_from_position(snapped)
--     line    = travel - trigger_distance                                                   (55)
-- Spawning then picks a section with a surviving spot (all equally likely, a section with none gets no
-- weight), then a spot within it uniformly. With num_to_spawn == 1, which Mutators insists on, that is
--     prior = 1 / (sections with a spot) / (spots in its section).
--
-- A client has the same template, nav world and main path, so this reproduces the list exactly. What it
-- cannot see is the roll, so these are priors; a Twins spawn near a spot is what resolves them.
--
-- Level components are recorded as they initialise (a client's get_position_data returns nil, so the hook
-- body reads the unit itself) and boxed, since an unboxed Vector3 does not survive the frame.
local Twins = {}

local NAV_ABOVE, NAV_BELOW = 5, 5
local MAX_Z_DIFF = 4
local MAX_SIDEWAYS = 2

local records = {} -- level MutatorSpawner components: { unit, section, position }
local spots = {}

local function is_finite_number(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local MainPathQueries = nil
local function main_path_queries()
	if MainPathQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/main_path_queries")
		MainPathQueries = ok and m or false
	end
	return MainPathQueries or nil
end

local NavQueries = nil
local function nav_queries()
	if NavQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/nav_queries")
		NavQueries = ok and m or false
	end
	return NavQueries or nil
end

local function alive(unit)
	local ok, is_alive = pcall(Unit.alive, unit)
	return ok and is_alive
end

local function unbox(position)
	if position == nil then
		return nil
	end
	local ok, value = pcall(function()
		return position:unbox()
	end)
	return ok and value or nil
end

-- The hook body for MutatorSpawner.init. section can be missing here; build counts such a spawner as
-- dropped, since a spot with no section has no weight.
function Twins.record_component(component, unit)
	records[#records + 1] = {
		unit = unit,
		section = component:get_data(unit, "section"),
		position = Vector3Box(Unit.local_position(unit, 1)),
	}
end

-- The main path manager and its segments, read once per build. segments is nil when the manager has no
-- main_path_segments or it throws; travel_distance then uses the fallback for every spot.
local function main_path_context()
	local state = Managers and Managers.state
	local main_path = state and state.main_path
	if type(main_path) ~= "table" then
		return nil, nil
	end
	local segments = nil
	if type(main_path.main_path_segments) == "function" then
		local ok, found = pcall(main_path.main_path_segments, main_path)
		segments = ok and found or nil
	end
	return main_path, segments
end

-- The server's fallback is main_path:travel_distance_from_position, which reads the nav spawn points that
-- MainPathManager builds on the server only (generate_spawn_points returns at once on a client). On a
-- client nav_spawn_points() is nil, and the call would hand that nil to an engine function, which no pcall
-- protects against. So the engine call is made only where the spawn points exist, and a client takes the
-- same projection from this mod's own nav groups (NavGroups.group_index plus NavGroups.distance, built
-- just before the Twins). nil when neither can give a distance.
local function fallback_distance(main_path, position)
	local points = nil
	if type(main_path.nav_spawn_points) == "function" then
		local ok, found = pcall(main_path.nav_spawn_points, main_path)
		points = ok and found or nil
	end
	if points ~= nil and type(main_path.travel_distance_from_position) == "function" then
		local ok, distance = pcall(main_path.travel_distance_from_position, main_path, position)
		return ok and is_finite_number(distance) and distance or nil
	end
	local NavGroups = modules.NavGroups
	if not (NavGroups and NavGroups.ready()) then
		return nil
	end
	local distance = NavGroups.distance(position, NavGroups.group_index(position))
	return is_finite_number(distance) and distance or nil
end

-- Travel distance of a snapped position, and whether the fallback gave it. nil when neither can.
local function travel_distance(main_path, segments, position)
	if not main_path then
		return nil, false
	end
	local q = main_path_queries()
	if segments ~= nil and q and q.closest_travel_distance_vertical_aware then
		local ok, distance = pcall(q.closest_travel_distance_vertical_aware, segments, position, MAX_Z_DIFF)
		if ok and is_finite_number(distance) then
			return distance, false
		end
	end
	-- The fallback reads the engine's path, so only while one is registered (the server's MutatorSpawner
	-- asks the same before it).
	local ok_registered, registered = false, false
	if q and q.is_main_path_registered then
		ok_registered, registered = pcall(q.is_main_path_registered)
	end
	if ok_registered and registered then
		local distance = fallback_distance(main_path, position)
		if distance then
			return distance, true
		end
	end
	return nil, false
end

-- One candidate location through the server's filter: { section, line, pos } and whether the fallback
-- distance was used, or nil when the server would drop it. The third return is true for a spot that
-- passed the snap but got no travel distance here: the server keeps it, so it is counted apart.
local function place(candidate, nav, nav_world, main_path, segments, trigger_distance)
	local section = tonumber(candidate.section)
	local wanted = unbox(candidate.position)
	if not (section and wanted) then
		return nil
	end
	local ok, snapped = pcall(nav.position_on_mesh_guaranteed, nav_world, wanted, NAV_ABOVE, NAV_BELOW)
	if not (ok and snapped) then
		return nil
	end
	-- Vector3.flat does not exist in the test harness, so the flat distance comes from the components.
	local dx = Vector3.x(snapped) - Vector3.x(wanted)
	local dy = Vector3.y(snapped) - Vector3.y(wanted)
	if math.sqrt(dx * dx + dy * dy) > MAX_SIDEWAYS then
		return nil
	end
	local distance, fallback = travel_distance(main_path, segments, snapped)
	if not distance then
		return nil, false, true
	end
	return { section = section, line = distance - trigger_distance, pos = Vector3Box(snapped) }, fallback
end

local function by_line(a, b)
	if a.line ~= b.line then
		return a.line < b.line
	end
	return a.order < b.order
end

local function percent(prior)
	return math.floor(prior * 100 + 0.5) .. "%"
end

local function log_summary(count, sections, level_spots, dropped, fallback, reason, no_distance)
	local fields = {
		{ "spots", count },
		{ "sections", sections },
		{ "level_spots", level_spots },
		{ "dropped", dropped },
		{ "fallback", fallback },
	}
	if no_distance and no_distance > 0 then
		fields[#fields + 1] = { "no_distance", no_distance }
	end
	if reason then
		fields[#fields + 1] = { "reason", reason }
	end
	modules.Log.line("twins", fields)
end

-- Level spawners the init hook did not record (it records nothing while the mod is off, since DMF disables
-- a togglable mod's hooks), read from the component system the way the server reads them.
local function record_missing()
	local Candidates = modules.Candidates
	if not (Candidates and Candidates.level_components) then
		return
	end
	local known = {}
	for i = 1, #records do
		known[records[i].unit] = true
	end
	local found = Candidates.level_components("MutatorSpawner")
	for i = 1, #found do
		local unit = found[i].unit
		if not known[unit] and alive(unit) then
			known[unit] = true
			pcall(Twins.record_component, found[i].component, unit)
		end
	end
end

-- info is Mutators.twins(): { trigger_distance, num_to_spawn, spawn_locations }. Returns the number of
-- spots kept. nil (no Twins modifier) clears the spots and logs nothing. level_spots counts the live
-- level components added to the candidates, dropped every candidate the server's filter removes, and
-- no_distance (when any) the dropped spots that had no travel distance here.
function Twins.build(info)
	spots = {}
	if not info then
		return 0
	end

	-- table.clone(MutatorMonsterSpawnerSettings.default_locations[mission]), or nil for a mission with no
	-- entry. The server errors out there and spawns no Twins, level spawners included.
	local ok, locations = pcall(info.spawn_locations)
	if not (ok and type(locations) == "table") then
		log_summary(0, 0, 0, 0, 0, "no_locations")
		return 0
	end

	local candidates = {}
	for i = 1, #locations do
		local location = locations[i]
		if type(location) == "table" then
			candidates[#candidates + 1] = { section = location.section, position = location.position }
		else
			candidates[#candidates + 1] = {}
		end
	end
	record_missing()
	local level_spots = 0
	for i = 1, #records do
		local record = records[i]
		if alive(record.unit) then
			level_spots = level_spots + 1
			candidates[#candidates + 1] = record
		end
	end

	local ok_nav, nav_world = pcall(function()
		return Managers.state.nav_mesh:nav_world()
	end)
	local nav = nav_queries()
	if not (ok_nav and nav_world and nav and nav.position_on_mesh_guaranteed) then
		log_summary(0, 0, level_spots, #candidates, 0, "no_nav")
		return 0
	end

	local main_path, segments = main_path_context()
	local fallback_count, no_distance = 0, 0
	local kept = {}
	for i = 1, #candidates do
		local spot, fallback, unmeasured = place(candidates[i], nav, nav_world, main_path, segments, info.trigger_distance)
		if spot then
			spot.order = #kept + 1
			kept[#kept + 1] = spot
			if fallback then
				fallback_count = fallback_count + 1
			end
		elseif unmeasured then
			no_distance = no_distance + 1
		end
	end
	table.sort(kept, by_line)

	local per_section, sections = {}, 0
	for i = 1, #kept do
		local section = kept[i].section
		if not per_section[section] then
			per_section[section] = 0
			sections = sections + 1
		end
		per_section[section] = per_section[section] + 1
	end
	for i = 1, #kept do
		local spot = kept[i]
		spot.id = "T" .. i
		spot.prior = 1 / sections / per_section[spot.section]
		spot.order = nil
	end
	spots = kept

	log_summary(#spots, sections, level_spots, #candidates - #spots, fallback_count, nil, no_distance)
	for i = 1, #spots do
		local spot = spots[i]
		modules.Log.line("twins_spot", {
			{ "id", spot.id },
			{ "section", spot.section },
			{ "line", spot.line },
			{ "prior", percent(spot.prior) },
		})
	end
	return #spots
end

-- { { id, section, line, prior, pos = Vector3Box } }, ordered by line, ids T1..Tn.
function Twins.spots()
	return spots
end

-- The spot nearest a position by 3D distance, and that distance. The server spawns on the snapped spot, so
-- a Twins spawn lands on it; whether it is near enough to count is the caller's rule.
function Twins.match(position)
	local best, best_distance = nil, nil
	for i = 1, #spots do
		local d = Vector3.distance(spots[i].pos:unbox(), position)
		if not best_distance or d < best_distance then
			best, best_distance = spots[i], d
		end
	end
	return best, best_distance
end

function Twins.reset()
	records = {}
	spots = {}
end

modules.Twins = Twins
return Twins
