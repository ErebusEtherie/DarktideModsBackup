local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The team's progress along the route, rebuilt on a client.
--
-- The server fires a line when it is <= ahead_travel_distance, from Managers.state.main_path:ahead_unit.
-- That is server-only, so a client rebuilds it: the furthest-ahead living player, hogtied players excluded.
--
-- Each player is projected the server's way when the nav groups are built (navgroups.lua): onto the route
-- segment owned by the group they stand in, borrowing their last group or a teammate's when they are in
-- none, as PathTypeLinear.update_progress_on_path does. That value is credited outright, like the server.
-- When the groups could not be built, the fallback is RitualDangerZones' path_model.lua (branch
-- rdz-1.13-proximity-trigger): the nearest point on the whole route, held at the last value taken within
-- 20m of it. That fallback jumped 70m and back within seconds where km_enforcer's route folds (0.1.0-test5).
--
-- Two numbers come out: `filtered`, which drives the board, and `raw`, the nearest-point projection with
-- no rule, logged beside it so a disagreement shows.
local Progress = {}

local ON_PATH_MAX_OFFSET = 20
local HERO_SIDE_ID = 1 -- PacingManager: side_id, target_side_id = 2, 1
-- A disagreement between the two projections is logged once when it opens past SPLIT_AT metres and once
-- when it closes under JOIN_AT, and at most SPLIT_LOG_CAP times a mission, so a player standing on a fold
-- cannot flood the log.
local SPLIT_AT, JOIN_AT, SPLIT_LOG_CAP = 15, 5, 40

local trusted = {} -- player -> the value the board uses: the group projection, or the 20m-held fallback
local stats = {} -- counters from the last track(), for the progress_track line
local latest = {} -- player -> this sample's nearest-point projection, no offset rule
local groups = {} -- player -> nav group last resolved (previous_frame_group_index_by_unit in the game)
local split = {} -- player -> true while the two projections disagree
local numbers = {} -- player -> a number for the log, in order of first sight this mission
local split_lines = 0

local MainPathQueries = nil
local function queries()
	if MainPathQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/main_path_queries")
		MainPathQueries = ok and m or false
	end
	return MainPathQueries or nil
end

-- The engine's main path queries read the registered path, and an expedition unregisters it at every
-- location change while gameplay carries on (MainPathManager.reset). Queried then, the game dies on an
-- access violation that pcall cannot catch, so ask first, as the game's own callers do.
local function path_queries()
	local q = queries()
	if not (q and q.is_main_path_registered) then
		return nil
	end
	local ok, registered = pcall(q.is_main_path_registered)
	return (ok and registered) and q or nil
end

local function is_finite_number(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- RDZ detection.lua's position getter, copied after the first game run (cm_archives, 2026-10-03). Reading
-- POSITION_LOOKUP[unit] directly left the whole progress model nil for the mission, while RDZ's projection
-- of the same players, read through this getter, matched the server to the decimal in the same second.
-- Unbox anything that carries :unbox(), accept only a finite Vector3, and fall back to the unit's own world
-- position. The progress_diag line logged at mission start shows which branch was taken and why.
local function unbox_if_boxed(value)
	if value == nil then
		return nil
	end
	local ok, unbox = pcall(function()
		return value.unbox
	end)
	if ok and type(unbox) == "function" then
		local ok_unbox, unboxed = pcall(unbox, value)
		if ok_unbox then
			return unboxed
		end
		return nil
	end
	return value
end

local function is_finite_vector(value)
	if value == nil then
		return false
	end
	local ok, x, y, z = pcall(function()
		return Vector3.x(value), Vector3.y(value), Vector3.z(value)
	end)
	return ok and is_finite_number(x) and is_finite_number(y) and is_finite_number(z)
end

local function lookup_value(unit)
	local ok, value = pcall(function()
		return POSITION_LOOKUP and POSITION_LOOKUP[unit]
	end)
	return ok and value or nil
end

function Progress.position_of(unit)
	local position = unbox_if_boxed(lookup_value(unit))
	if is_finite_vector(position) then
		return position
	end
	local ok, world = pcall(Unit.world_position, unit, 1)
	if ok then
		world = unbox_if_boxed(world)
		if is_finite_vector(world) then
			return world
		end
	end
	return nil
end

local unit_position = Progress.position_of

local function alive(unit)
	local ok, is_alive = pcall(Unit.alive, unit)
	return ok and is_alive
end

-- A hogtied player is back from the dead, tied up at a beacon. The server's ahead_unit skips them,
-- because SideSystem builds valid_player_units with `not PlayerUnitStatus.is_hogtied(...)`.
local function is_hogtied(unit)
	if not ScriptUnit.has_extension(unit, "unit_data_system") then
		return false
	end
	local ok, name = pcall(function()
		local component = ScriptUnit.extension(unit, "unit_data_system"):read_component("character_state")
		return component and component.state_name
	end)
	return ok and name == "hogtied"
end

-- Returns (travel_distance, offset from the route). closest_position returns the projected point first
-- and the distance second.
function Progress.project(position)
	local q = path_queries()
	if not (q and position) then
		return nil, nil
	end
	local ok, projected, distance = pcall(q.closest_position, position)
	if not ok or not is_finite_number(distance) then
		return nil, nil
	end
	local offset = nil
	if projected then
		local ok_offset, d = pcall(Vector3.distance, position, projected)
		if ok_offset and is_finite_number(d) then
			offset = d
		end
	end
	return distance, offset
end

-- The server's group fallback chain for one player: their own group; the group of their last position on
-- the nav mesh (the navigation extension when a client has one, a nav mesh snap otherwise); their last
-- group; any teammate's last group. The player's real position is then projected into that group's
-- segment, never onto the whole route.
local function group_for_player(NavGroups, player, unit, position)
	local group = NavGroups.group_index(position)
	if group then
		return group
	end
	local ok_ext, latest_on_mesh = pcall(function()
		local navigation = ScriptUnit.extension(unit, "navigation_system")
		return navigation and navigation:latest_position_on_nav_mesh()
	end)
	local recovered = (ok_ext and latest_on_mesh) or NavGroups.snap(position)
	if recovered then
		group = NavGroups.group_index(recovered)
		if group then
			return group
		end
	end
	if groups[player] then
		return groups[player]
	end
	for other, other_group in pairs(groups) do
		if other ~= player then
			return other_group
		end
	end
	return nil
end

local function number_of(player)
	if not numbers[player] then
		local n = 0
		for _ in pairs(numbers) do
			n = n + 1
		end
		numbers[player] = n + 1
	end
	return numbers[player]
end

local function note_split(player, exact, old)
	if old == nil then
		return
	end
	local gap = math.abs(old - exact)
	local kind = nil
	if not split[player] and gap > SPLIT_AT then
		split[player] = true
		kind = "proj_split"
	elseif split[player] and gap <= JOIN_AT then
		split[player] = nil
		kind = "proj_join"
	end
	if kind and split_lines < SPLIT_LOG_CAP then
		split_lines = split_lines + 1
		modules.Log.line(kind, { { "player", number_of(player) }, { "exact", exact }, { "old", old } })
	end
end

-- Sample every living player. Run every tick, not only near a line, so the held value is never stale.
function Progress.track()
	local players = Managers.player and Managers.player:players()
	if not players then
		return
	end
	latest = {}
	-- Counted at each step, because the first game run's model stayed nil with no error and no way to
	-- tell which step dropped the players.
	local counts = { players = 0, alive = 0, positions = 0, projected = 0, on_route = 0, exact = 0 }
	local NavGroups = modules.NavGroups
	local have_groups = NavGroups and NavGroups.ready()
	for _, player in pairs(players) do
		counts.players = counts.players + 1
		local unit = player.player_unit
		if unit and alive(unit) then
			counts.alive = counts.alive + 1
			number_of(player)
			local position = unit_position(unit)
			if position then
				counts.positions = counts.positions + 1
			end
			local distance, offset = Progress.project(position)
			local on_route = distance and (not offset or offset <= ON_PATH_MAX_OFFSET)
			if distance then
				counts.projected = counts.projected + 1
				latest[player] = distance
				if on_route then
					counts.on_route = counts.on_route + 1
				end
			end
			local exact = nil
			if have_groups and position then
				local group = group_for_player(NavGroups, player, unit, position)
				exact = group and NavGroups.distance(position, group) or nil
				if exact then
					groups[player] = group
				end
			end
			if exact then
				counts.exact = counts.exact + 1
				trusted[player] = exact
				note_split(player, exact, distance)
			elseif on_route then
				trusted[player] = distance
			end
		end
	end
	stats = counts
end

function Progress.track_stats()
	return stats
end

-- Furthest-ahead living, non-hogtied player: (filtered, raw). Not monotonic, like the server's value.
function Progress.ahead()
	local players = Managers.player and Managers.player:players()
	if not players then
		return nil, nil
	end
	local filtered, raw = nil, nil
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit and alive(unit) and not is_hogtied(unit) then
			local f, r = trusted[player], latest[player]
			if f and (not filtered or f > filtered) then
				filtered = f
			end
			if r and (not raw or r > raw) then
				raw = r
			end
		end
	end
	return filtered, raw
end

-- The server's own number, only when this machine is the server (solo, or a Realms host). The pacing
-- manager exists only there, which makes it the cheapest server test.
function Progress.server_ahead()
	local state = Managers.state
	local main_path = state and state.main_path
	if not (state and state.pacing and main_path and main_path.ahead_unit) then
		return nil
	end
	local ok, _, distance = pcall(main_path.ahead_unit, main_path, HERO_SIDE_ID)
	if ok and is_finite_number(distance) then
		return distance
	end
	return nil
end

-- What one position source projects to, or why it does not. Error text is squeezed into one token so it
-- stays a single key=value field in the log.
local function describe_projection(position)
	if not queries() then
		return "no_queries"
	end
	local q = path_queries()
	if not q then
		return "no_main_path"
	end
	if position == nil then
		return "nil_position"
	end
	local ok, projected_or_error, distance = pcall(q.closest_position, position)
	if not ok then
		return "error:" .. string.sub(string.gsub(tostring(projected_or_error), "%s+", "_"), 1, 80)
	end
	if not is_finite_number(distance) then
		return "no_distance"
	end
	return distance
end

-- One row per player, for the progress_diag line logged once per mission. The first game run's progress
-- model was nil throughout with no error anywhere, so this records each step the model depends on.
function Progress.diagnose()
	local rows = {}
	local players = Managers.player and Managers.player:players()
	if not players then
		return rows
	end
	local index = 0
	for _, player in pairs(players) do
		index = index + 1
		local unit = player.player_unit
		local row = { index = index, unit = unit ~= nil, alive = false }
		if unit and alive(unit) then
			row.alive = true
			row.hogtied = is_hogtied(unit)
			local lookup = lookup_value(unit)
			row.lookup = type(lookup)
			row.lookup_D = describe_projection(lookup)
			local ok_world, world = pcall(Unit.world_position, unit, 1)
			row.world_D = describe_projection(ok_world and world or nil)
			row.used_D = Progress.project(Progress.position_of(unit))
			row.trusted = trusted[player]
		end
		rows[#rows + 1] = row
	end
	return rows
end

function Progress.reset()
	stats = {}
	trusted = {}
	latest = {}
	groups = {}
	split = {}
	numbers = {}
	split_lines = 0
end

modules.Progress = Progress
return Progress
