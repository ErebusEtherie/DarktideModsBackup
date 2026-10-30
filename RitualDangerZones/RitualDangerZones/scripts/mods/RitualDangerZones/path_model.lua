local mod = get_mod("RitualDangerZones")
local modules = mod:persistent_table("RitualDangerZones_modules")
local Detection = modules.Detection

local PathModel = {}

-- Client-safe main-path access. MainPathQueries goes through EngineOptimized and
-- EngineOptimized.register_main_path runs on every client with no server gate.
--
-- Do NOT reach for Managers.state.main_path here. Its ahead_unit and
-- travel_distance_from_position depend on _nav_spawn_points, which only the server builds
-- (generate_spawn_points opens with "if not self._is_server then return end"). Darktide missions
-- run on dedicated servers, so those methods return nil on every client, silently. RespawnRewind
-- 1.0.0 shipped that mistake and did nothing in live missions for its whole first version.
local MainPathQueries = nil
local function queries()
	if MainPathQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/main_path_queries")
		MainPathQueries = ok and m or false
	end
	return MainPathQueries or nil
end

-- Offsets are read from the same settings table the daemonhost behaviour tree reads
-- (far 30 = ritual starts ticking, close 15 = full speed). Detection already resolves this
-- module for the site rings; re-resolving here keeps path_model free of a load-order dependency.
local function daemonhost_offsets()
	local ok, actions = pcall(require, "scripts/settings/breed/breed_actions/chaos/chaos_mutator_daemonhost_actions")
	local passive = (ok and actions and actions.passive) or {}
	local far = passive.far_distance_offset
	local close = passive.close_distance_offset
	if type(far) ~= "number" or type(close) ~= "number" then
		return nil, nil
	end
	return far, close
end

local function is_finite_number(n)
	-- The type check is load-bearing: without it nil passes, since nil == nil and nil ~= math.huge.
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Whether a player unit is hogtied: back from the dead at a respawn beacon, tied up and waiting for a
-- teammate. The ritual check never sees these players. It takes the furthest-ahead player from
-- valid_player_units and the proximity check walks valid_enemy_player_units, and SideSystem builds both
-- with `valid = not PlayerUnitStatus.is_hogtied(character_state_component)`. Read from the replicated
-- character_state component, which every client has.
local function is_hogtied(unit)
	if not (unit and ScriptUnit.has_extension(unit, "unit_data_system")) then
		return false
	end
	local ok_ext, extension = pcall(ScriptUnit.extension, unit, "unit_data_system")
	if not (ok_ext and extension and extension.read_component) then
		return false
	end
	local ok_comp, component = pcall(extension.read_component, extension, "character_state")
	if not (ok_comp and component) then
		return false
	end
	local ok_name, name = pcall(function()
		return component.state_name
	end)
	return ok_name and name == "hogtied"
end

PathModel.is_hogtied = is_hogtied

-- The ritual check's two offsets (far 30 = half speed, close 15 = full speed), exposed so the warning
-- can apply them to the proximity half of the check too. Same numbers drive both halves in the game.
function PathModel.offsets()
	return daemonhost_offsets()
end

-- The game's ritual check begins with a safe-zone test and returns BEFORE any distance math when it
-- passes, so a ritual cannot tick while the team is still in the spawn area. We were missing it
-- entirely, which is why a ritual 25m from the start read as SPEEDING UP before the run had begun.
--
-- The flag clears the moment the team aggros anything (pacing_manager sets it false on the first
-- aggroed minion), so this only suppresses the opening window, not real play.
--
-- Unreadable is treated as NOT in the safe zone, which is the pre-existing behaviour: if this manager
-- turns out to be server-only, the mod is no worse than before rather than permanently silent.
-- Reported by rdz_path as `safe` so client-readability can be confirmed from one run.
--
-- It IS server-only, confirmed 2026-10-03: gameplay_init_step_managers.lua creates
-- Managers.state.pacing inside `if is_server`. So this gate works in solo play only; in a live
-- Fatshark mission it always reads false and the banner can warn inside the spawn area.
function PathModel.in_safe_zone()
	local pacing = Managers.state and Managers.state.pacing
	if not pacing or not pacing.get_in_safe_zone then
		return false
	end
	local ok, in_safe = pcall(pacing.get_in_safe_zone, pacing)
	return (ok and in_safe) and true or false
end

-- Ask this before EVERY engine main path query, every time, as the game's own callers do. An expedition
-- unregisters the path at each location change while gameplay carries on (ExpeditionSpawner
-- despawning_levels, then MainPathManager.reset and destroy, then EngineOptimized.unregister_main_path),
-- and until the next location registers one, closest_position, closest_position_between_nodes and
-- position_from_distance dereference a null path. That is an access violation, which pcall cannot catch.
-- Found by BossThresholds from an exp_wastes crash log (0.3.2).
function PathModel.available()
	local q = queries()
	if not q or not q.is_main_path_registered then
		return false
	end
	local ok, registered = pcall(q.is_main_path_registered)
	return (ok and registered) and true or false
end

-- Project a world position onto the main path. Returns (travel_distance, offset), where offset is how
-- far the position actually sits from its own projection. closest_position returns
-- (projected_position, travel_distance, ...), so the distance is the SECOND return value and the
-- FIRST is the point it snapped to.
--
-- The offset is the whole point. A projection says "the nearest bit of the route is here", not "you
-- have got this far", and those diverge badly the further you are from the route.
function PathModel.project(position)
	local q = queries()
	if not q or not position or not PathModel.available() then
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

-- Main-path travel distance of a world position, with no on-path check.
--
-- Correct for STATIC world objects (a daemonhost, a respawn beacon): the game projects those the same
-- way, off-path or not, so matching it is the point. Do NOT use this for player progress; see
-- PathModel.track.
function PathModel.travel_distance(position)
	local distance = PathModel.project(position)
	return distance
end

-- World position at a given path distance. Freshly built every call on purpose: an unboxed
-- Vector3 from the engine is frame-temporary, so callers must never cache the result.
function PathModel.position_at(distance)
	local q = queries()
	if not q or not is_finite_number(distance) or not PathModel.available() then
		return nil
	end
	local ok, position = pcall(q.position_from_distance, distance)
	if ok and position then
		return position
	end
	return nil
end

-- ##### Player progress ##############################################################################
-- The game reads team progress from the server's ahead_unit. Each player's number comes from
-- PathTypeLinear.update_progress_on_path: find the nav group the player stands in, then project onto
-- only the route segment that group owns. Since 1.4.0-test6 this is rebuilt on the client
-- (navgroups.lua, the server's own inputs) and credited outright, the way the server credits it.
-- Measured in a SoloPlay run against the server's own number (cm_archives Havoc, 2026-10-04): 47 of 50
-- line crossings within 0.5m, against 28 of 50 for the old method below, which was off by up to 15m.
--
-- The old method is the fallback, used only when the groups cannot be built: the nearest point on the
-- whole route, believed only within ON_PATH_MAX_OFFSET of it and otherwise held at the last trusted
-- value. The nearest point is wrong wherever the route folds back on itself, and the off-route hold
-- missed rituals where the server credited a player standing 25m from the route (hm_strain 2026-10-02,
-- cm_archives 2026-10-03). The hold was added for objective side rooms, where the nearest point runs
-- ahead of the server; the nav groups handle both cases the way the server does.

-- Fallback only. A player on the route is a few metres from the centreline even hugging a wall; a locked
-- side room is much further. Reported by rdz_path as `off`.
local ON_PATH_MAX_OFFSET = 20
PathModel.ON_PATH_MAX_OFFSET = ON_PATH_MAX_OFFSET

-- progress[player] = the player's credited route distance: the nav-group projection when the groups are
-- built, otherwise the last nearest-point value taken on the route. Keyed by the player object, which
-- survives the unit being replaced on respawn.
local progress = {}

-- groups[player] = the nav group last resolved for that player, the game's
-- previous_frame_group_index_by_unit, used when they stand in none.
local groups = {}

-- how[player] = how track() credited that player at its last run, for the trigger log's drift line:
-- step is own, mesh, snap, last or mate (the group chain step that placed them), nearest (no group, so
-- the nearest point on the route) or held (neither, so the last credited value stands).
local how = {}

local function nav_groups()
	return modules.NavGroups
end

-- One build per mission, once the level is in: the main path registered (checked by the caller), the
-- gameplay timer running and a living player. BossThresholds builds at the same point. NavGroups.build
-- makes one attempt per mission, so calling it too early would leave the fallback on for the mission.
local function ensure_nav_groups()
	local NavGroups = nav_groups()
	if not NavGroups or NavGroups.ready() then
		return
	end
	local ok_timer, has_timer = pcall(function()
		return Managers.time:has_timer("gameplay")
	end)
	if ok_timer and has_timer then
		NavGroups.build()
	end
end

-- The server's group fallback chain for one player: their own group; the group of their last position
-- on the nav mesh (the navigation extension when a client has one, a nav mesh snap otherwise); their
-- last group; any teammate's last group. Copied from BossThresholds' progress.lua. Also returns which
-- step placed them, for the drift line.
--
-- The navigation extension is the server's BotNavigationExtension, which every player unit gets on the
-- server (player_character_unit_template.lua). So it is readable in solo play only; a live client falls
-- through to the snap.
local function group_for_player(NavGroups, player, unit, position)
	local group = NavGroups.group_index(position)
	if group then
		return group, "own"
	end
	local ok_ext, latest_on_mesh = pcall(function()
		local navigation = ScriptUnit.extension(unit, "navigation_system")
		return navigation and navigation:latest_position_on_nav_mesh()
	end)
	local recovered, step = ok_ext and latest_on_mesh or nil, "mesh"
	if not recovered then
		recovered, step = NavGroups.snap(position), "snap"
	end
	if recovered then
		group = NavGroups.group_index(recovered)
		if group then
			return group, step
		end
	end
	if groups[player] then
		return groups[player], "last"
	end
	for other, other_group in pairs(groups) do
		if other ~= player then
			return other_group, "mate"
		end
	end
	return nil, "none"
end

-- The server's number for one player, or nil when the groups are not built or no group resolves. Also
-- returns the chain step, the group used, and NavGroups.distance's reason when it gave nothing.
local function group_distance(player, unit, position)
	local NavGroups = nav_groups()
	if not (NavGroups and NavGroups.ready() and position) then
		return nil, "none", nil, "groups not built"
	end
	local group, step = group_for_player(NavGroups, player, unit, position)
	if not group then
		return nil, step, nil, "no group resolved"
	end
	local distance, reason = NavGroups.distance(position, group)
	if distance then
		groups[player] = group
	end
	return distance, step, group, reason
end

-- "groups" while the server's method is in use, otherwise "nearest" and why the groups are not built.
function PathModel.progress_method()
	local NavGroups = nav_groups()
	if not NavGroups then
		return "nearest", "navgroups module missing"
	end
	if NavGroups.ready() then
		return "groups", nil
	end
	local status = NavGroups.status()
	return "nearest", status.reason or "not built yet"
end

function PathModel.nav_groups_status()
	local NavGroups = nav_groups()
	return NavGroups and NavGroups.status() or nil
end

-- ritual_distances[unit] = the ritual's main-path distance, computed once per daemonhost the way the
-- game computes it once, on entering its passive action (see PathModel.ritual_distance). Declared up
-- here, above teardown, because a function that names a local declared further down the file binds it
-- as a global instead, which is nil.
local ritual_distances = {}

-- Sample every living player. Call this every eligible tick, INCLUDING when no ritual is active:
-- progress has to be continuous, or the first sample after a ritual appears could land while someone
-- is inside an objective room and credit exactly the bad value this exists to reject.
function PathModel.track()
	local players = Managers.player and Managers.player:players()
	if not players or not PathModel.available() then
		return
	end
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit and Unit.alive(unit) then
			ensure_nav_groups()
			break
		end
	end
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit and Unit.alive(unit) then
			local position = Detection.get_unit_position(unit)
			if position then
				local exact, step, group, reason = group_distance(player, unit, position)
				if exact then
					progress[player] = exact
					how[player] = { step = step, group = group, distance = exact }
				else
					local distance, offset = PathModel.project(position)
					-- A nil offset means the projection came back without a usable point. Credit it rather
					-- than freezing: falling back to the old behaviour beats going blind.
					if distance and (not offset or offset <= ON_PATH_MAX_OFFSET) then
						progress[player] = distance
						how[player] = { step = "nearest", group = group, distance = distance, reason = reason }
					else
						how[player] = { step = "held", group = group, distance = progress[player], reason = reason }
					end
				end
			end
		end
	end
end

-- Furthest-ahead living player's path progress.
--
-- Deliberately NOT monotonic. The game's ahead_unit is the furthest-ahead player right now, not a
-- historical high-water mark, and RespawnRewind's whole hold-back mechanic depends on this number
-- falling again when the team moves back. RDZ does not need a floor here either: its stage latch
-- already prevents a warning downgrading.
--
-- Only living players count, matching the game. A dead player's last progress is ignored rather than
-- pinning the team's position to wherever they fell.
--
-- Hogtied players do not count either, also matching the game (see is_hogtied). Counting them was the
-- bug RespawnRewind 1.4.2 fixed, and it lived here too: a teammate who has just respawned lies hogtied
-- at their beacon, often ahead of the team, so they could trip a wire the game never considers tripped.
function PathModel.ahead_distance()
	local players = Managers.player and Managers.player:players()
	if not players then
		return nil
	end
	local best = nil
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit and Unit.alive(unit) and not is_hogtied(unit) then
			local value = progress[player]
			if value and (not best or best < value) then
				best = value
			end
		end
	end
	return best
end

-- The unit behind ahead_distance(): the furthest-ahead living player by credited progress. This is the
-- stand-in for the game's ahead_unit, which is server-only, and it is what the untargetable gate needs.
function PathModel.ahead_player_unit()
	local players = Managers.player and Managers.player:players()
	if not players then
		return nil
	end
	local best, best_unit = nil, nil
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit and Unit.alive(unit) and not is_hogtied(unit) then
			local value = progress[player]
			if value and (not best or best < value) then
				best, best_unit = value, unit
			end
		end
	end
	return best_unit
end

-- The server's own progress number, for the trigger log only: the ground truth the ritual check uses.
-- Readable only when this machine IS the server (solo play, SoloPlay). Managers.state.pacing exists only
-- there (see in_safe_zone), and ahead_unit needs nav spawn points only a server builds, so in a live
-- Fatshark mission this returns nil. The mod never steers by it, since online it does not exist.
-- Returns the distance, then the server's ahead unit.
function PathModel.server_ahead()
	local state = Managers.state
	local main_path = state and state.main_path
	if not (state and state.pacing and main_path and main_path.ahead_unit) then
		return nil
	end
	local ok, unit, distance = pcall(main_path.ahead_unit, main_path, 1)
	if ok and is_finite_number(distance) then
		return distance, unit
	end
	return nil
end

-- ##### Solo play: the server's own nav groups, for the trigger log ##############################
-- In solo play this machine is the server, so MainPathManager's path object holds the server's real
-- tables: _group_to_main_path_index (group to path node, built once at load) and _group_index_by_unit
-- (each player's group on the last frame, from update_progress_on_path). Both are absent online, where
-- generate_spawn_points returns before building anything. Diagnostics only: nothing steers by them.
local function server_path()
	local main_path = Managers.state and Managers.state.main_path
	local path = main_path and main_path._path
	if type(path) == "table" and type(path._group_to_main_path_index) == "table" then
		return path, main_path
	end
	return nil
end

local SpawnPointQueries = nil
local function spawn_point_queries()
	if SpawnPointQueries == nil then
		local ok, m = pcall(require, "scripts/managers/main_path/utilities/spawn_point_queries")
		SpawnPointQueries = ok and m or false
	end
	return SpawnPointQueries or nil
end

local function fmt(n)
	return n and string.format("%.1f", n) or "nil"
end

local function group_id(group)
	return group and ("g" .. tostring(group)) or "g-"
end

local function group_text(group, node)
	if not group then
		return "g-"
	end
	return string.format("%s n%s", group_id(group), node and tostring(node) or "-")
end

-- Once per mission, for the trigger log: whether RDZ's rebuilt groups map onto the route exactly as the
-- server's do. Nil until the build has been tried. Online there is no server copy, so it says so.
function PathModel.compare_nav_groups()
	local NavGroups = nav_groups()
	if not NavGroups then
		return "not built (navgroups module missing)"
	end
	if not NavGroups.ready() then
		local reason = NavGroups.status().reason
		return reason and string.format("not built (%s), progress uses the nearest point this mission", reason) or nil
	end
	local ours, num_groups = NavGroups.mapping()
	local mapped = 0
	for _ in pairs(ours) do
		mapped = mapped + 1
	end
	local text = string.format("ours %s groups, %d mapped to path nodes", num_groups and tostring(num_groups) or "?", mapped)
	local path = server_path()
	if not path then
		return text .. "; no server copy to compare (live mission)"
	end
	local theirs = path._group_to_main_path_index
	local server_mapped, differ, first = 0, 0, nil
	for group, node in pairs(theirs) do
		server_mapped = server_mapped + 1
		if ours[group] ~= node then
			differ = differ + 1
			if not first or group < first then
				first = group
			end
		end
	end
	for group in pairs(ours) do
		if theirs[group] == nil then
			differ = differ + 1
			if not first or group < first then
				first = group
			end
		end
	end
	if differ == 0 then
		return string.format("%s; server %d mapped, mapping identical", text, server_mapped)
	end
	return string.format("%s; server %d mapped, %d DIFFER (first: group %s, ours node %s, server node %s)",
		text, server_mapped, differ, tostring(first), tostring(ours[first]), tostring(theirs[first]))
end

local function player_for_unit(unit)
	local players = Managers.player and Managers.player:players()
	if not (players and unit) then
		return nil
	end
	for _, player in pairs(players) do
		if player.player_unit == unit then
			return player
		end
	end
	return nil
end

-- For the trigger log's drift line, solo play only: how track() credited this player at its last run,
-- the server's own group for them and the number it gives, and which group each side's lookup finds at
-- their position now. Separates the cases: the same group but a different node (the mapping), a
-- different group from the same position (the build), or no group of our own where the server recovered
-- one from the navigation extension (the chain).
function PathModel.drift_detail(unit)
	if not unit then
		return "no unit"
	end
	local NavGroups = nav_groups()
	local function node(group)
		return NavGroups and group and NavGroups.node(group) or nil
	end
	local parts = {}
	local player = player_for_unit(unit)
	local h = player and how[player]
	if h then
		local text = string.format("ours %s by %s", fmt(h.distance), h.step)
		if h.group then
			text = text .. " " .. group_text(h.group, node(h.group))
		end
		if h.reason then
			text = text .. " (" .. h.reason .. ")"
		end
		parts[#parts + 1] = text
	else
		parts[#parts + 1] = "ours not tracked"
	end

	local position = Detection.get_unit_position(unit)
	local path, main_path = server_path()
	if path then
		local by_unit = path._group_index_by_unit
		local server_group = type(by_unit) == "table" and by_unit[unit] or nil
		local server_node = server_group and path._group_to_main_path_index[server_group] or nil
		local server_distance = nil
		local q = queries()
		if server_node and position and q and q.closest_position_between_nodes and PathModel.available() then
			local ok, _, d = pcall(q.closest_position_between_nodes, position, server_node, server_node + 1)
			if ok and is_finite_number(d) then
				server_distance = d
			end
		end
		parts[#parts + 1] = string.format("server %s -> %s (our map n%s)", group_text(server_group, server_node),
			fmt(server_distance), tostring(server_group and node(server_group) or "-"))
	end

	if position then
		local here = "here: ours " .. group_id(NavGroups and NavGroups.group_index(position))
		local spq = spawn_point_queries()
		local nav_mesh = Managers.state and Managers.state.nav_mesh
		if main_path and spq and spq.group_from_position and nav_mesh and nav_mesh.nav_world then
			local ok, server_here = pcall(function()
				return spq.group_from_position(nav_mesh:nav_world(), main_path:nav_spawn_points(), position)
			end)
			here = here .. ", server " .. (ok and group_id(server_here) or "unreadable")
		end
		local ok_ext, latest_on_mesh = pcall(function()
			local navigation = ScriptUnit.extension(unit, "navigation_system")
			return navigation and navigation:latest_position_on_nav_mesh()
		end)
		if not ok_ext then
			here = here .. ", mesh unreadable"
		elseif not latest_on_mesh then
			here = here .. ", mesh none"
		else
			here = here .. ", mesh " .. group_id(NavGroups and NavGroups.group_index(latest_on_mesh))
		end
		parts[#parts + 1] = here
		local _, offset = PathModel.project(position)
		parts[#parts + 1] = string.format("off %s, z %s", fmt(offset), fmt(Vector3.z(position)))
	end
	return table.concat(parts, " | ")
end

-- Diagnostics for the trigger log: every player's nearest-point projection and how far they stand from
-- it, their live nav-group projection (`exact`, nil without groups), and the progress credited at the
-- last refresh. Without groups, credited differs from projected exactly when the fallback refused a
-- projection more than ON_PATH_MAX_OFFSET from the route.
function PathModel.player_rows()
	local rows = {}
	local players = Managers.player and Managers.player:players()
	if not players then
		return rows
	end
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit and Unit.alive(unit) then
			local position = Detection.get_unit_position(unit)
			local projected, offset = nil, nil
			if position then
				projected, offset = PathModel.project(position)
			end
			rows[#rows + 1] = {
				unit = unit, projected = projected, offset = offset,
				exact = group_distance(player, unit, position),
				credited = progress[player], hogtied = is_hogtied(unit),
			}
		end
	end
	return rows
end

-- How far the local player currently is from their own projection, for diagnostics. A large value
-- means the projection is not trustworthy as progress, which is the whole premise of track().
function PathModel.local_offset()
	local players = Managers.player
	local player = players and players.local_player and players:local_player(1)
	local unit = player and player.player_unit
	if not (unit and Unit.alive(unit)) then
		return nil
	end
	local position = Detection.get_unit_position(unit)
	if not position then
		return nil
	end
	local _, offset = PathModel.project(position)
	return offset
end

-- Progress is per mission. Clear it when leaving gameplay, NOT from the mod's general teardown, which
-- also runs whenever no ritual is active: wiping it there would discard the history on most ticks and
-- defeat the hold-last-trusted behaviour.
--
-- Also frees the nav groups. They are engine objects the garbage collector never frees, so this must
-- run at every mission end and on unload (RitualDangerZones.lua calls it from both). Cheap when nothing
-- was built, so running it on every frame outside gameplay is fine.
function PathModel.teardown()
	progress = {}
	groups = {}
	how = {}
	ritual_distances = {}
	local NavGroups = nav_groups()
	if NavGroups then
		NavGroups.teardown()
	end
end

-- ##### Probe: nav-mesh snap ########################################################################
-- The game does NOT project the daemonhost's raw world position onto the path. It snaps that position
-- onto the nav mesh first and projects the SNAPPED point:
--
--   local nav_mesh_position = NavQueries.position_on_mesh(nav_world, POSITION_LOOKUP[unit], 5, 5)
--   local _, monster_travel_distance = MainPathQueries.closest_position(nav_mesh_position)
--
-- We project the raw position. Wherever the daemonhost stands somewhere the nav mesh disagrees with
-- (a plinth, an alcove, up steps, which is most ritual staging) the two land on different path
-- distances, and D is what BOTH tripwires are derived from, so the markers move with it.
--
-- Diagnostic only, and now partly historical: PathModel.ritual_distance below does the snap for real,
-- as part of the 1.13.0 placement. This still reports the snap in isolation, against the old 3D
-- projection, which is useful for telling whether the snap is reachable on this client at all.
-- Returns (snapped_distance, delta_vs_raw, reason); reason names the first unreachable thing.
local NAV_MESH_ABOVE, NAV_MESH_BELOW = 5, 5

local NavQueries = nil
local function nav_queries()
	if NavQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/nav_queries")
		NavQueries = ok and m or false
	end
	return NavQueries or nil
end

function PathModel.nav_snapped_distance(unit)
	local nq = nav_queries()
	if not nq or not nq.position_on_mesh then
		return nil, nil, "nav_queries module unavailable"
	end
	if not (unit and Unit.alive(unit)) then
		return nil, nil, "unit not alive"
	end
	if not ScriptUnit.has_extension(unit, "navigation_system") then
		return nil, nil, "no navigation_system extension on this client"
	end
	local ok_ext, nav_extension = pcall(ScriptUnit.extension, unit, "navigation_system")
	if not ok_ext or not nav_extension or not nav_extension.nav_world then
		return nil, nil, "navigation extension has no nav_world"
	end
	local ok_world, nav_world = pcall(nav_extension.nav_world, nav_extension)
	if not ok_world or not nav_world then
		return nil, nil, "nav_world unreadable"
	end

	local raw = Detection.get_unit_position(unit)
	if not raw then
		return nil, nil, "no unit position"
	end
	local ok_snap, snapped = pcall(nq.position_on_mesh, nav_world, raw, NAV_MESH_ABOVE, NAV_MESH_BELOW)
	if not ok_snap or not snapped then
		return nil, nil, "position_on_mesh returned nothing (daemonhost off the mesh)"
	end

	local snapped_distance = PathModel.travel_distance(snapped)
	if not snapped_distance then
		return nil, nil, "snapped point did not project onto the path"
	end
	local raw_distance = PathModel.travel_distance(raw)
	local delta = raw_distance and (snapped_distance - raw_distance) or nil
	return snapped_distance, delta, nil
end

-- ##### Game 1.13.0: where the ritual sits on the route ###########################################
-- 1.13.0 changed how the game places a ritual on the main path. It now computes it ONCE, when the
-- daemonhost enters its passive action (BtChaosMutatorDaemonhostPassiveAction._calculate_ritual_
-- travel_distance), and it no longer takes the nearest point in 3D:
--
--   local nav_mesh_position = NavQueries.position_on_mesh(nav_world, position, 5, 5) or position
--   local travel_distance = MainPathQueries.closest_travel_distance_vertical_aware(
--       Managers.state.main_path:main_path_segments(), nav_mesh_position, 4)
--   if not travel_distance then
--       local _, closest_travel_distance = MainPathQueries.closest_position(nav_mesh_position)
--       travel_distance = closest_travel_distance
--   end
--
-- The vertical-aware query only considers path nodes within 4m of the ritual's height and measures
-- flat distance to them. On a multi-level map the old 3D nearest point could snap to a stretch of
-- route on another floor, which put both tripwires on the wrong part of the map.
--
-- Nothing here is approximated. closest_travel_distance_vertical_aware is plain Lua in the game's own
-- MainPathQueries module, so this calls Fatshark's function rather than copying it, and
-- main_path_segments() is a plain getter filled in on every client alongside register_main_path.
-- Against a game build without the function it falls back to the old nearest point, which is what
-- that build did.
local RITUAL_MAX_Z_DIFF = 4 -- MAX_TRAVEL_DISTANCE_Z_DIFF

-- The daemonhost's own nav world first, as the game reads it, then the nav mesh manager's, which is the
-- same world by another route. With neither, the position is used unsnapped, which is also what the
-- game does when the snap finds no mesh.
local function ritual_nav_world(unit)
	if ScriptUnit.has_extension(unit, "navigation_system") then
		local ok_ext, nav_extension = pcall(ScriptUnit.extension, unit, "navigation_system")
		if ok_ext and nav_extension and nav_extension.nav_world then
			local ok_world, world = pcall(nav_extension.nav_world, nav_extension)
			if ok_world and world then
				return world
			end
		end
	end
	local nav_mesh = Managers.state and Managers.state.nav_mesh
	if nav_mesh and nav_mesh.nav_world then
		local ok, world = pcall(nav_mesh.nav_world, nav_mesh)
		if ok and world then
			return world
		end
	end
	return nil
end

function PathModel.ritual_distance(unit)
	local cached = ritual_distances[unit]
	if cached then
		return cached
	end
	if not (unit and Unit.alive(unit)) or not PathModel.available() then
		return nil
	end
	local q = queries()
	if not q then
		return nil
	end
	local ok_pos, position = pcall(Unit.world_position, unit, 1)
	if not ok_pos or not position then
		position = Detection.get_unit_position(unit)
	end
	if not position then
		return nil
	end

	local snapped = position
	local nq = nav_queries()
	local world = ritual_nav_world(unit)
	if nq and nq.position_on_mesh and world then
		local ok_snap, on_mesh = pcall(nq.position_on_mesh, world, position, NAV_MESH_ABOVE, NAV_MESH_BELOW)
		if ok_snap and on_mesh then
			snapped = on_mesh
		end
	end

	local distance = nil
	local main_path = Managers.state and Managers.state.main_path
	if q.closest_travel_distance_vertical_aware and main_path and main_path.main_path_segments then
		local ok_seg, segments = pcall(main_path.main_path_segments, main_path)
		if ok_seg and segments then
			local ok_va, value = pcall(q.closest_travel_distance_vertical_aware, segments, snapped, RITUAL_MAX_Z_DIFF)
			if ok_va and is_finite_number(value) then
				distance = value
			end
		end
	end
	if not distance then
		distance = PathModel.travel_distance(snapped)
	end
	if not is_finite_number(distance) then
		return nil
	end
	-- Cached only once it is known. A daemonhost that has not settled onto the path yet is asked again
	-- next refresh instead of being pinned to a missing value for the rest of the mission.
	ritual_distances[unit] = distance
	return distance
end

-- The two tripwire path distances for one ritual unit.
--
-- Plain subtraction, as of game 1.13.0. The check is now
--   ahead_travel_distance > monster_travel_distance - offset
-- where 1.12 went round trip through position_from_distance and back through closest_position, which
-- clamped a wire that would land before the level start to roughly 0. That round trip is gone from the
-- game, so it is gone from here: a wire can now sit below 0, and a team at the start is already past
-- it, which is what the game will do. Drawing still goes through position_at, which clamps as before.
function PathModel.wires(unit)
	local monster_distance = PathModel.ritual_distance(unit)
	if not monster_distance then
		return nil
	end
	local far_offset, close_offset = daemonhost_offsets()
	if not far_offset then
		return nil
	end
	return { far = monster_distance - far_offset, close = monster_distance - close_offset }
end

-- ##### Game 1.13.0: the proximity trigger #########################################################
-- The other half of the 1.13.0 check, and the bigger change. Besides the path test, a ritual now also
-- triggers when any player is near it:
--
--   if player_position and math.abs(player_position.z - position.z) <= MAX_PLAYER_Z_DIFF then
--       local flat_distance = Vector3.distance(Vector3.flat(player_position), Vector3.flat(position))
--       closest_player_distance = math.min(closest_player_distance, flat_distance)
--   ...
--   within_close_distance = ahead > D - close_offset or closest_player_distance <= close_offset
--
-- So: within 30m flat on the same floor sends the ritual to half speed, within 15m to full speed, and
-- either half of the check is enough. The players considered are valid_enemy_player_units from the
-- daemonhost's side, which excludes hogtied players the same way valid_player_units does.
--
-- Returns the flat distance from the ritual to the nearest eligible player, or nil when nobody is on
-- the ritual's floor. "Same floor" is the game's 4m height window, not a floor as the level has it.
local PROXIMITY_MAX_Z_DIFF = 4 -- MAX_PLAYER_Z_DIFF

function PathModel.proximity(unit)
	local ritual = Detection.get_unit_position(unit)
	if not ritual then
		return nil
	end
	local players = Managers.player and Managers.player:players()
	if not players then
		return nil
	end
	local rx, ry, rz = Vector3.x(ritual), Vector3.y(ritual), Vector3.z(ritual)
	local best = nil
	for _, player in pairs(players) do
		local player_unit = player.player_unit
		if player_unit and Unit.alive(player_unit) and not is_hogtied(player_unit) then
			local p = Detection.get_unit_position(player_unit)
			if p and math.abs(Vector3.z(p) - rz) <= PROXIMITY_MAX_Z_DIFF then
				local dx, dy = Vector3.x(p) - rx, Vector3.y(p) - ry
				local flat = math.sqrt(dx * dx + dy * dy)
				if not best or flat < best then
					best = flat
				end
			end
		end
	end
	return best
end

-- The LOCAL player's own path projection, for diagnostics only.
--
-- ahead_distance() is a max over the whole team, so it cannot answer "did MY projection jump". That
-- distinction matters: nearest-point projection is not the same as distance travelled, and standing
-- next to an off-path daemonhost through a wall projects you onto the path beside IT, not where you
-- actually walked to. Comparing this against the wire distances is how that gets confirmed.
function PathModel.local_distance()
	local players = Managers.player
	local player = players and players.local_player and players:local_player(1)
	local unit = player and player.player_unit
	if not (unit and Unit.alive(unit)) then
		return nil
	end
	local position = Detection.get_unit_position(unit)
	return position and PathModel.travel_distance(position) or nil
end

modules.PathModel = PathModel
return PathModel
