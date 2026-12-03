local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- Ground truth, available only when this machine is the server: solo through SoloPlay, or a Realms host.
--
-- MonsterPacing rolls every spawn once, in _generate_spawns at gameplay post-init, and keeps them in
-- self._monsters (monsters, witches and captains, each with the line it fires at) and self._boss_patrols
-- (line plus the spawn point's own D). Reading those turns Phase 0 from inference into an exact check:
-- every pick must land on a candidate line with a delta of zero, and _spawn_boss_patrol is handed the
-- server's own ahead_travel_distance, which measures how far the client model trails it.
--
-- Two more answers come from the same place. A captain modifier fills the route with captains after
-- _generate_spawns (MonsterPacing.fill_spawns_by_travel_distance appends them to self._monsters), so
-- on_fill reads them there. The Twins mutator keeps the location it chose in its own _locations once its
-- spawn points are generated, which on_twins_locations reads.
--
-- None of these hooks fire on a client in a Fatshark-hosted mission. That is correct, not a fault.
local Truth = {}

local KIND = { monsters = "monster", witches = "witch", captains = "captain" }
local SEARCH_TYPE = { monsters = "monsters", witches = "witches" }
local TWINS_MUTATOR = "mutator_monster_havoc_twins"

local picks = {}
local monsters_allowed = nil
-- The server's Twins location: { line, section, pos (Vector3Box) }. twins_header_done is set when
-- log_twins has run, which is after Twins.build, so a location generated later is logged on arrival.
local twins_truth = nil
local twins_logged = false
local twins_header_done = false

local function model()
	local filtered, raw = modules.Progress.ahead()
	return filtered, raw
end

-- A copy of a position as a box, from a box or a bare Vector3. nil when it is neither.
local function boxed_copy(position)
	local ok, box = pcall(function()
		local unbox = position.unbox
		return Vector3Box(type(unbox) == "function" and unbox(position) or position)
	end)
	return ok and box or nil
end

function Truth.on_generated(monster_pacing)
	picks = {}
	local monsters = monster_pacing and monster_pacing._monsters
	if type(monsters) == "table" then
		for i = 1, #monsters do
			local m = monsters[i]
			-- Captains are added by the fill, after this runs, and on_fill owns them.
			if m.spawn_type ~= "captains" then
				picks[#picks + 1] = {
					kind = KIND[m.spawn_type] or tostring(m.spawn_type),
					spawn_type = m.spawn_type,
					breed = m.breed_name,
					section = m.section,
					line = m.travel_distance,
				}
			end
		end
	end
	local patrols = monster_pacing and monster_pacing._boss_patrols
	if type(patrols) == "table" then
		for i = 1, #patrols do
			local p = patrols[i]
			picks[#picks + 1] = {
				kind = "patrol",
				spawn_type = "monsters",
				section = p.section,
				line = p.travel_distance,
				D = p.spawn_point_travel_distance,
			}
		end
	end
	-- Generation and candidate resolution happen in either order depending on load timing.
	if modules.Candidates.is_resolved() then
		Truth.log_picks()
	end
end

-- A captain lands on a monster point or a captain-only spawner (both are captain points on the server), so
-- the pick is matched against both and the nearer line wins, the monster point on a tie.
local function find_captain_point(pick)
	local Candidates = modules.Candidates
	local cand, delta = Candidates.find_by_line("monsters", "line_m", pick.line, pick.section)
	local other, other_delta = Candidates.find_by_line("captains", "line_m", pick.line, pick.section)
	if other and (not cand or other_delta < delta) then
		return other, other_delta
	end
	return cand, delta
end

local function log_pick(pick)
	pick.logged = true
	local Candidates = modules.Candidates
	local cand, delta, distance_delta = nil, nil, nil
	if pick.kind == "captain" then
		if pick.line then
			cand, delta = find_captain_point(pick)
		end
		pick.cand_id = cand and cand.id
		modules.Log.line("truth_captain", {
			{ "line", pick.line },
			{ "section", pick.section },
			{ "cand", pick.cand_id },
			{ "delta", delta },
		})
		return
	end
	local search = SEARCH_TYPE[pick.spawn_type] or "monsters"
	if pick.kind == "patrol" then
		cand, distance_delta = Candidates.find_by_line(search, "D", pick.D, pick.section)
		delta = cand and cand.line_p and math.abs(cand.line_p - pick.line) or nil
	elseif pick.line then
		cand, delta = Candidates.find_by_line(search, "line_m", pick.line, pick.section)
	end
	pick.cand_id = cand and cand.id
	local fields = {
		{ "kind", pick.kind },
		{ "breed", pick.breed },
		{ "section", pick.section },
		{ "line", pick.line },
		{ "cand", pick.cand_id },
		{ "delta", delta },
	}
	if pick.kind == "patrol" then
		fields[#fields + 1] = { "dD", distance_delta }
	end
	if pick.fill then
		fields[#fields + 1] = { "fill", true }
	end
	modules.Log.line("truth_pick", fields)
end

-- Every pick not yet logged, once the candidates are resolved. Each pick is logged once.
function Truth.log_picks()
	if not modules.Candidates.is_resolved() then
		return
	end
	for i = 1, #picks do
		if not picks[i].logged then
			log_pick(picks[i])
		end
	end
end

-- The hook body for MonsterPacing.fill_spawns_by_travel_distance: the picks the fill placed, each a
-- _monsters entry of its spawn_type ("captains", or "monsters" and "witches" for the modifiers that fill
-- those). The fill deletes every rolled pick of that type first, so they replace every pick of it kept so
-- far. A non-captain fill pick is marked fill = true.
function Truth.on_fill(monster_pacing, spawn_type)
	spawn_type = spawn_type or "captains"
	local kept = {}
	for i = 1, #picks do
		if picks[i].spawn_type ~= spawn_type or picks[i].kind == "patrol" then
			kept[#kept + 1] = picks[i]
		end
	end
	picks = kept
	local monsters = monster_pacing and monster_pacing._monsters
	if type(monsters) == "table" then
		for i = 1, #monsters do
			local m = monsters[i]
			if m.spawn_type == spawn_type then
				picks[#picks + 1] = {
					kind = KIND[spawn_type] or tostring(spawn_type),
					spawn_type = m.spawn_type,
					breed = m.breed_name,
					section = m.section,
					line = m.travel_distance,
					fill = spawn_type ~= "captains" or nil,
				}
			end
		end
	end
	if modules.Candidates.is_resolved() then
		Truth.log_picks()
	end
end

-- The hook body for MonsterPacing.fill_boss_patrols_by_travel_distance: the fill clears the rolled patrols
-- and lays its own, so they replace every patrol pick.
function Truth.on_patrol_fill(monster_pacing)
	local kept = {}
	for i = 1, #picks do
		if picks[i].kind ~= "patrol" then
			kept[#kept + 1] = picks[i]
		end
	end
	picks = kept
	local patrols = monster_pacing and monster_pacing._boss_patrols
	if type(patrols) == "table" then
		for i = 1, #patrols do
			local p = patrols[i]
			picks[#picks + 1] = {
				kind = "patrol",
				spawn_type = "monsters",
				section = p.section,
				line = p.travel_distance,
				D = p.spawn_point_travel_distance,
				fill = true,
			}
		end
	end
	if modules.Candidates.is_resolved() then
		Truth.log_picks()
	end
end

-- The hook body for MutatorSpawner.on_spawn_points_generated. Only the Twins mutator's own instance counts:
-- other mutators use the same class. The server's _locations holds the chosen location with its travel
-- distance already minus the trigger distance, so line compares with a Twins spot's line directly.
function Truth.on_twins_locations(mutator_spawner)
	local manager = Managers.state and Managers.state.mutator
	if type(mutator_spawner) ~= "table" or type(manager) ~= "table" or type(manager.mutator) ~= "function" then
		return
	end
	local ok, twins = pcall(manager.mutator, manager, TWINS_MUTATOR)
	if not (ok and twins ~= nil and twins == mutator_spawner) then
		return
	end
	local locations = mutator_spawner._locations
	local location = type(locations) == "table" and locations[1] or nil
	if type(location) ~= "table" then
		return
	end
	twins_truth = {
		line = location.travel_distance,
		section = location.section,
		pos = location.position ~= nil and boxed_copy(location.position) or nil,
	}
	twins_logged = false
	-- The location can be generated after the mission header has run log_twins.
	if twins_header_done then
		Truth.log_twins()
	end
end

-- The Twins spot the server's location is on: the nearest spot to its position and the distance to it, or
-- nil with no spots built. There is no cap: a server spot the client dropped (off the mesh, say) still names
-- the nearest one, and the distance is what shows the miss.
local function twins_truth_spot()
	if not (twins_truth and twins_truth.pos) then
		return nil
	end
	local ok, position = pcall(function()
		return twins_truth.pos:unbox()
	end)
	if not (ok and position) then
		return nil
	end
	return modules.Twins.match(position)
end

-- Once, after Twins.build: the server's Twins location, the spot it matches and how far apart their lines
-- are. A later call changes nothing; a location that arrives after this ran is logged by on_twins_locations.
function Truth.log_twins()
	twins_header_done = true
	if not twins_truth or twins_logged then
		return
	end
	twins_logged = true
	local spot, distance = twins_truth_spot()
	local delta = nil
	if spot and twins_truth.line then
		delta = math.abs(spot.line - twins_truth.line)
	end
	modules.Log.line("truth_twins", {
		{ "line", twins_truth.line },
		{ "section", twins_truth.section },
		{ "spot", spot and spot.id },
		{ "dist", spot and distance },
		{ "delta", delta },
	})
end

-- The id of the spot the server's location matches and its distance in metres, for the summary. nil with no
-- location or no spots.
function Truth.twins_spot()
	local spot, distance = twins_truth_spot()
	if not spot then
		return nil
	end
	return spot.id, distance
end

function Truth.on_spawn_monster(monster, _t)
	local filtered, raw = model()
	modules.Log.line("truth_spawn", {
		{ "kind", KIND[monster.spawn_type] or "monster" },
		{ "breed", monster.breed_name },
		{ "section", monster.section },
		{ "line", monster.travel_distance },
		{ "server_ahead", modules.Progress.server_ahead() },
		{ "model_ahead", filtered },
		{ "model_raw", raw },
	})
end

function Truth.on_spawn_patrol(boss_patrol, ahead_travel_distance, _t)
	local filtered, raw = model()
	modules.Log.line("truth_spawn", {
		{ "kind", "patrol" },
		{ "breed", nil },
		{ "section", boss_patrol.section },
		{ "line", boss_patrol.travel_distance },
		{ "server_ahead", ahead_travel_distance },
		{ "model_ahead", filtered },
		{ "model_raw", raw },
	})
end

-- A crossed line fires late while monster spawning is paused: the server keeps the monster queued and
-- spawns it when the gate opens again. Each change is logged with the server's reason and what a client
-- could see at that moment (signals.lua), so a solo run shows which client signal tracks the gate.
function Truth.update(_t)
	local pacing = Managers.state and Managers.state.pacing
	if not (pacing and pacing.spawn_type_enabled) then
		return
	end
	local ok, allowed, reason = pcall(pacing.spawn_type_enabled, pacing, "monsters")
	if not ok then
		return
	end
	allowed = allowed and true or false
	if monsters_allowed ~= nil and allowed ~= monsters_allowed then
		local event_type, enemies = modules.Signals.read()
		modules.Log.line("pacing", {
			{ "monsters_allowed", allowed },
			{ "reason", reason },
			{ "event_type", event_type },
			{ "enemies", enemies },
		})
	end
	monsters_allowed = allowed
end

-- The server's monster gate as last read: true or false when this machine is the server, nil otherwise.
function Truth.monsters_allowed()
	return monsters_allowed
end

function Truth.picks()
	return picks
end

function Truth.reset()
	picks = {}
	monsters_allowed = nil
	twins_truth = nil
	twins_logged = false
	twins_header_done = false
end

modules.Truth = Truth
return Truth
