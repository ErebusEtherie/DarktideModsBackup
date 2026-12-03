local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- What actually spawned, seen from a client, matched back to the candidates.
--
-- New units arrive through HealthSystem.on_add_extension, which runs on clients for every husk (it is
-- what sets HEALTH_ALIVE). The position is taken right then, because a monster spawns at its spawn point
-- (MonsterPacing._spawn_monster uses monster.position, the spawner snapped to the nav mesh) and starts
-- moving straight away. The breed is read on the next update, once the unit's extensions all exist.
--
-- Boss patrols are not monsters. They are a group of elites and infantry flood-filled around the route
-- point at the spawn point's own D (_spawn_boss_patrol), which a roamer group can look like. What gives
-- them away is their start sound: only monster pacing uses the `elite_patrole` group events, and
-- GroupSystem.start_group_sfx runs on clients through rpc_start_group_sfx. Husks carry their group_id, so
-- the client's own group system holds the members.
--
-- The Twins are none of these. The mutator spawns them (twins.lua knows where), so a twin is matched to the
-- nearest Twins spot instead of a monster point. Captains come from monster points, or from a captain-only
-- spawner (a "captains" candidate), so the nearest of both sets is the point they spawned at.
local Observe = {}

local QUEUE_TIMEOUT = 5 -- seconds to wait for a unit's breed before giving up on it
local SEEN_TTL = 10 -- seconds a first-seen position is kept for patrol lookups
local PATROL_WAIT = 1 -- seconds after the sound before reading the group
local PATROL_GIVE_UP = 3 -- seconds after the sound before logging whatever is there, even nothing
-- A pacing monster spawns on its spawn point (the spawner snapped to the nav mesh), so it lands within a
-- metre or two of the candidate. The first game run had a pool breed (plague ogryn) appear 15.2m from the
-- nearest point while the server had picked three houndmasters: a spawn from elsewhere, which must not
-- count toward its section.
-- With the candidate holding the snapped point (candidates.lua), a pacing spawn lands on it, so a tight
-- rule is safe. KTLO's review of the first run asked for a metre or two.
local FROM_POINT_MAX = 2
-- A patrol spawns flood-filled around the route point at its candidate's D, so its centroid projects
-- within a few metres of D. Further than this and it is not a pacing patrol.
local PATROL_MAX_DD = 10
-- The Twins spawn on a spot (the server snapped it and spawns there), so a twin lands on it. Further than
-- this from every spot and it is some other Twins spawn, which resolves nothing.
local TWINS_MATCH_MAX = 3
-- Both twins spawn together, on the same spot. A second twin on a spot within this many seconds of the
-- first is the same spawn.
local TWINS_SAME_EVENT = 1
local TWIN_BREEDS = { renegade_twin_captain = true, renegade_twin_captain_two = true }

local seen = {} -- unit -> { t, pos (Vector3Box) }
local queue = {} -- { unit, t }
local patrols = {} -- { group_system, group_id, event, t, done }
local patrol_groups = {} -- group_id -> true once its patrol sound has been seen this mission
local events = {} -- { kind, breed, cand_id, section } or, for the Twins, { kind, breed, spot_id, matched }
local twins_seen = {} -- spot id -> the time its first twin was seen

-- The same getter the progress model uses (unbox, finite check, world position fallback).
local function now_position(unit)
	return modules.Progress.position_of(unit)
end

local function alive(unit)
	local ok, is_alive = pcall(Unit.alive, unit)
	return ok and is_alive
end

local function breed_of(unit)
	if not ScriptUnit.has_extension(unit, "unit_data_system") then
		return nil
	end
	local ok, breed = pcall(function()
		return ScriptUnit.extension(unit, "unit_data_system"):breed()
	end)
	if ok and type(breed) == "table" and breed.name then
		return breed
	end
	return nil
end

function Observe.on_unit_added(unit, t)
	local position = now_position(unit)
	if position then
		seen[unit] = { t = t, pos = Vector3Box(position) }
	end
	queue[#queue + 1] = { unit = unit, t = t }
end

-- One patrol, one entry. BtPatrolAction stops the group sound when the patrol idles at its walk point and
-- starts it again when the patrol moves on (bt_patrol_action.lua trigger_patrol_sound), and every start is
-- re-sent to clients. Without this a patrol that paused would count twice in its section.
function Observe.on_group_sfx(group_system, group_id, event_name, t)
	local is_patrol = type(event_name) == "string" and event_name:find("elite_patrole", 1, true) ~= nil
	local is_repeat = is_patrol and patrol_groups[group_id] == true
	modules.Log.line("group_sfx", {
		{ "event", event_name },
		{ "group", group_id },
		{ "patrol", is_patrol },
		{ "repeat", is_repeat },
	})
	if is_patrol and not is_repeat then
		patrol_groups[group_id] = true
		patrols[#patrols + 1] = { group_system = group_system, group_id = group_id, event = event_name, t = t }
	end
end

-- Returns (kind, listed). The active template's lists come first: they say which pool a breed was rolled
-- from, which a tag cannot (1.13's houndmaster carries the monster tag, but whether it is in the monster
-- pool depends on the challenge entry). Tags are the fallback, so a monster from somewhere else still
-- shows up with its breed name, but with listed = false: a terror-event boss or a ritual
-- (chaos_mutator_daemonhost) does not come from these spawn points, so a large `dist` on it is expected
-- and is not a failed match. The twin breeds carry the captain tag, so they are named before it.
-- A captain carries one of two tags by faction: renegade_captain has `captain`, cultist_captain has only
-- `cultist_captain` (cultist_captain_breed.lua). On a cultist mission the server's captain fill spawns the
-- cultist one (monster_pacing.lua _get_captain_faction), so both name a captain.
function Observe.classify(breed_name, tags, tier)
	if tier and tier.monster_breeds and tier.monster_breeds[breed_name] then
		return "monster", true
	end
	if tier and tier.witch_breeds and tier.witch_breeds[breed_name] then
		return "witch", true
	end
	if TWIN_BREEDS[breed_name] then
		return "twins", false
	end
	if tags and (tags.captain or tags.cultist_captain) then
		return "captain", false
	end
	if tags and tags.monster then
		return "monster", false
	end
	return nil, false
end

local function progress_pairs()
	local Progress = modules.Progress
	local filtered, raw = Progress.ahead()
	return filtered, raw, Progress.server_ahead()
end

-- A captain spawns on a monster point (the server re-registers them as captain points) or on a captain-only
-- spawner, so both sets are searched. A tie goes to the monster point.
local function nearest_candidate(kind, position)
	local Candidates = modules.Candidates
	if kind == "witch" then
		return Candidates.nearest_by_position("witches", position)
	end
	local cand, distance = Candidates.nearest_by_position("monsters", position)
	if kind == "captain" then
		local other, other_distance = Candidates.nearest_by_position("captains", position)
		if other and (not cand or other_distance < distance) then
			return other, other_distance
		end
	end
	return cand, distance
end

local function log_spawn(kind, breed_name, entry, listed)
	local line_kind = kind == "witch" and "witch" or "monster"
	local cand, distance = nil, nil
	if entry.pos then
		cand, distance = nearest_candidate(kind, entry.pos:unbox())
	end
	local crossed_at = cand and cand.crossed[line_kind]
	local from_point = distance ~= nil and distance <= FROM_POINT_MAX
	local filtered, raw, server = progress_pairs()
	modules.Log.line("spawn", {
		{ "kind", kind },
		{ "breed", breed_name },
		{ "cand", cand and cand.id },
		{ "dist", distance },
		{ "section", cand and cand.section },
		{ "line", cand and cand.line_m },
		{ "ahead", filtered },
		{ "raw", raw },
		{ "server", server },
		{ "crossed_ago", crossed_at and (entry.t - crossed_at) },
		{ "listed", listed },
		{ "from_point", from_point },
	})
	events[#events + 1] = {
		kind = kind,
		breed = breed_name,
		cand_id = cand and cand.id,
		section = cand and cand.section,
		listed = listed,
		from_point = from_point,
	}
end

-- A twin matched to a Twins spot within TWINS_MATCH_MAX resolves the Twins pool. One that is not, but stands
-- on a monster point, was injected into the monster roll (MonsterInjectionTemplates: backend_twins, and
-- single_twin for mutator_single_twin): _generate_spawns swaps one monster pick's breed for a twin, which
-- keeps the pick's point and section, so it counts as that section's monster. Anything else logs its
-- distance to the nearest spot and resolves nothing. Twins.match throws on a nil position, and a unit
-- first seen without one has none.
local function log_twins_spawn(breed_name, entry)
	local spot, distance = nil, nil
	if entry.pos then
		spot, distance = modules.Twins.match(entry.pos:unbox())
	end
	local matched = spot ~= nil and distance <= TWINS_MATCH_MAX
	if not matched and entry.pos then
		local cand, cand_distance = nearest_candidate("monster", entry.pos:unbox())
		if cand and cand_distance <= FROM_POINT_MAX then
			local key = "M:" .. tostring(cand.id)
			local first = twins_seen[key]
			if first ~= nil and entry.t - first <= TWINS_SAME_EVENT then
				return
			end
			twins_seen[key] = entry.t
			log_spawn("monster", breed_name, entry, true)
			return
		end
	end
	if matched then
		local first = twins_seen[spot.id]
		if first ~= nil and entry.t - first <= TWINS_SAME_EVENT then
			return
		end
		twins_seen[spot.id] = entry.t
		local filtered, raw, server = progress_pairs()
		modules.Log.line("twins_spawn", {
			{ "spot", spot.id },
			{ "dist", distance },
			{ "ahead", filtered },
			{ "raw", raw },
			{ "server", server },
		})
	else
		modules.Log.line("twins_unmatched", { { "dist", distance } })
	end
	events[#events + 1] = {
		kind = "twins",
		breed = breed_name,
		spot_id = matched and spot.id or nil,
		matched = matched,
	}
end

local function breed_summary(units)
	local counts, names = {}, {}
	for i = 1, #units do
		local breed = breed_of(units[i])
		local name = breed and breed.name or "unknown"
		if not counts[name] then
			counts[name] = 0
			names[#names + 1] = name
		end
		counts[name] = counts[name] + 1
	end
	table.sort(names)
	local parts = {}
	for i = 1, #names do
		parts[i] = names[i] .. ":" .. counts[names[i]]
	end
	return table.concat(parts, ",")
end

local function group_members(patrol)
	local ok, group = pcall(patrol.group_system.group_from_id, patrol.group_system, patrol.group_id)
	if ok and type(group) == "table" and type(group.members) == "table" then
		return group.members
	end
	return {}
end

local function resolve_patrol(patrol, t)
	local members = group_members(patrol)
	local age = t - patrol.t
	if #members == 0 and age < PATROL_GIVE_UP then
		return
	end
	patrol.done = true

	local sum, count, first_seen = nil, 0, nil
	for i = 1, #members do
		local unit = members[i]
		local record = seen[unit]
		local position = record and record.pos:unbox() or (alive(unit) and now_position(unit)) or nil
		if position then
			sum = sum and (sum + position) or position
			count = count + 1
		end
		if record and (not first_seen or record.t < first_seen) then
			first_seen = record.t
		end
	end

	local centroid_distance, cand, delta = nil, nil, nil
	if count > 0 then
		centroid_distance = modules.Progress.project(sum / count)
		if centroid_distance then
			cand, delta = modules.Candidates.nearest_by_distance("monsters", centroid_distance)
		end
	end
	local crossed_at = cand and cand.crossed.patrol
	local spawned_at = first_seen or patrol.t
	local from_point = delta ~= nil and delta <= PATROL_MAX_DD
	local filtered, raw, server = progress_pairs()
	local breeds = breed_summary(members)
	modules.Log.line("patrol", {
		{ "event", patrol.event },
		{ "members", #members },
		{ "breeds", breeds ~= "" and breeds or nil },
		{ "centroid_D", centroid_distance },
		{ "cand", cand and cand.id },
		{ "dD", delta },
		{ "section", cand and cand.section },
		{ "line", cand and cand.line_p },
		{ "ahead", filtered },
		{ "raw", raw },
		{ "server", server },
		{ "crossed_ago", crossed_at and (spawned_at - crossed_at) },
		{ "from_point", from_point },
	})
	-- Every point the centroid could belong to, nearest first: a fill of patrols (board.lua) takes the first
	-- one its chain can explain, since two points can sit within PATROL_MAX_DD of each other.
	local near_ids = {}
	if centroid_distance then
		local near = modules.Candidates.within_distance("monsters", centroid_distance, PATROL_MAX_DD)
		for i = 1, #near do
			near_ids[i] = near[i].cand.id
		end
	end
	events[#events + 1] = {
		kind = "patrol",
		breed = breeds,
		cand_id = cand and cand.id,
		section = cand and cand.section,
		from_point = from_point,
		near_ids = near_ids,
	}
end

function Observe.update(t, tier)
	local remaining = {}
	for i = 1, #queue do
		local entry = queue[i]
		if alive(entry.unit) then
			local breed = breed_of(entry.unit)
			if breed then
				local kind, listed = Observe.classify(breed.name, breed.tags, tier)
				if kind then
					entry.pos = seen[entry.unit] and seen[entry.unit].pos
					if kind == "twins" then
						log_twins_spawn(breed.name, entry)
					else
						log_spawn(kind, breed.name, entry, listed)
					end
				end
			elseif t - entry.t < QUEUE_TIMEOUT then
				remaining[#remaining + 1] = entry
			end
		end
	end
	queue = remaining

	for i = 1, #patrols do
		local patrol = patrols[i]
		if not patrol.done and t - patrol.t >= PATROL_WAIT then
			resolve_patrol(patrol, t)
		end
	end
	local open = {}
	for i = 1, #patrols do
		if not patrols[i].done then
			open[#open + 1] = patrols[i]
		end
	end
	patrols = open

	for unit, record in pairs(seen) do
		if t - record.t > SEEN_TTL then
			seen[unit] = nil
		end
	end
end

function Observe.events()
	return events
end

function Observe.reset()
	seen = {}
	queue = {}
	patrols = {}
	patrol_groups = {}
	events = {}
	twins_seen = {}
end

modules.Observe = Observe
return Observe
