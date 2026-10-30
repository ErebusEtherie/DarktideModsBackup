local Detection = {}

-- === Field-name verification (1.12.x "Skitarii", Aussiemon/Darktide-Source-Code @ master) ===
-- Verified against the decompiled source. Deviations from RitualZones' port are called out:
--  * is_ritual_active: CHANGED. "mutator_havoc_chaos_rituals" is NOT in the circumstances
--    whitelist (havoc_settings.lua) in the current game; it is a mutator_spawner-class entry.
--    Detect it via Managers.state.mutator:mutator("mutator_havoc_chaos_rituals"). We check that
--    first and keep the circumstances scan only as a harmless fallback. (This is likely a root
--    cause of RitualZones' "features that don't work anymore".)
--  * find_ritual_units: CONFIRMED. side_system + alive_units_by_tag("enemy","witch") + breed
--    "chaos_mutator_daemonhost" (distinct from chaos_daemonhost; both carry tag "witch"). The
--    mutator _alive_monsters cross-check now scans BOTH "mutator_monster_spawner" and the ritual
--    spawner "mutator_havoc_chaos_rituals".
--  * get_ring_defs: CONFIRMED values (far 30, close 15) but there is no reliable global
--    DaemonhostActions. We require() the settings module directly:
--    scripts/settings/breed/breed_actions/chaos/chaos_mutator_daemonhost_actions.
--    The 55m trigger ring (and its havoc_mutator_local_settings lookup) was removed: a 110m disc
--    smeared onto every wall in range and it was already off by default.
-- ==========================================================================================

-- require() a game settings module by path, cached by the engine; nil on failure (path drift).
local function safe_require(path)
	local ok, value = pcall(require, path)
	if ok then
		return value
	end
	return nil
end

-- Ritual mutator name (Havoc "Heinous Rituals"); the daemonhost spawner key, used for ritual-active
-- detection and the _alive_monsters cross-check.
local RITUAL_MUTATOR = "mutator_havoc_chaos_rituals"

-- Static settings, resolved lazily (module require is cached; retries harmlessly until loaded).
local function daemonhost_actions()
	return safe_require("scripts/settings/breed/breed_actions/chaos/chaos_mutator_daemonhost_actions")
end

local function is_finite_number(n)
	return n == n and n ~= math.huge and n ~= -math.huge
end

-- CRITICAL (spec §12a): since the Skitarii patch, positions can arrive BOXED (Vector3Box, a
-- userdata). Vector3.x/World APIs reject a box with "Vector3 expected, got userdata". Unbox
-- anything that carries an :unbox() method; pass a plain Vector3 through unchanged. All field
-- access is pcall-guarded because indexing a plain Vector3 userdata can itself error.
local function unbox_if_boxed(v)
	if v == nil then
		return nil
	end
	local ok, unbox_fn = pcall(function()
		return v.unbox
	end)
	if ok and type(unbox_fn) == "function" then
		local ok2, unboxed = pcall(unbox_fn, v)
		if ok2 and unboxed ~= nil then
			return unboxed
		end
	end
	return v
end

-- Ported from RitualZones.lua:2013 (is_finite_vector), hardened: unbox first, and pcall the
-- Vector3.x probe so a stray box/nil returns false instead of crashing the update loop.
local function is_finite_vector(vec)
	vec = unbox_if_boxed(vec)
	if not vec or not Vector3 or not Vector3.x then
		return false
	end
	local ok, x = pcall(Vector3.x, vec)
	if not ok then
		return false
	end
	return is_finite_number(x)
		and is_finite_number(Vector3.y(vec))
		and is_finite_number(Vector3.z(vec))
end

local function unit_is_alive(unit)
	return unit and Unit.alive(unit)
end

-- ##### Is the ritual over? ##########################################################################
-- The daemonhost's passive action writes its stage to a replicated game-object field
-- (GameSession.set_game_object_field(..., "stage", stage)), and clients already read it for the ambience
-- effect (chaos_daemonhost_ambience.lua). When the fill completes the stage goes to waking_up (5) and the
-- same unit, same breed, then hunts the team as aggroed (6), until it leaves or dies (7, 8). The only
-- end signal the mod had, boss_encounter_end, fires when the unit is removed, so every ritual overlay
-- stayed up for the whole boss fight. Stage 5 or higher is a finished ritual.
local DAEMONHOST_STAGES = (function()
	local ok, settings = pcall(require, "scripts/settings/monster/chaos_daemonhost_settings")
	return ok and type(settings) == "table" and settings.stages or nil
end)()
local STAGE_WAKING_UP = (DAEMONHOST_STAGES and DAEMONHOST_STAGES.waking_up) or 5

-- Only a daemonhost's network object carries "stage": both daemonhost breeds use game_object_type
-- minion_daemonhost, the type chaos_daemonhost_ambience.lua reads it from. Asking any other object for it is
-- an access violation in the engine, which no pcall catches. 1.4.1 asked every enemy its scan passed (the
-- breed check came after) and closed the game in a Heinous Rituals mission (reported 2026-10-11).
local STAGE_OBJECT_TYPE = "minion_daemonhost"

local function breed_of(unit)
	if not (unit and ScriptUnit.has_extension(unit, "unit_data_system")) then
		return nil
	end
	local unit_data_extension = ScriptUnit.extension(unit, "unit_data_system")
	return unit_data_extension and unit_data_extension:breed() or nil
end

-- The replicated stage, or nil when it cannot be read. Never asks the engine about a unit whose network
-- object has no stage field.
function Detection.ritual_stage(unit)
	local breed = breed_of(unit)
	if not (breed and breed.game_object_type == STAGE_OBJECT_TYPE) then
		return nil
	end
	local state = Managers.state
	local session_manager = state and state.game_session
	local spawner = state and state.unit_spawner
	if not (session_manager and spawner and GameSession and unit) then
		return nil
	end
	local ok, stage = pcall(function()
		local game_session = session_manager:game_session()
		local id = spawner:game_object_id(unit)
		if not (game_session and id and GameSession.game_object_exists(game_session, id)) then
			return nil
		end
		return GameSession.game_object_field(game_session, id, "stage")
	end)
	if ok and type(stage) == "number" then
		return stage
	end
	return nil
end

function Detection.ritual_finished(unit)
	local stage = Detection.ritual_stage(unit)
	return stage ~= nil and stage >= STAGE_WAKING_UP
end

-- Whether a daemonhost still counts. Killing every ritualist instakills the daemonhost: HEALTH_ALIVE
-- clears at once, but the unit stays alive and in the enemy list through a 4.7s death animation, and the
-- overlays lingered for it.
local function ritual_unit_live(unit)
	if not unit_is_alive(unit) then
		return false
	end
	if HEALTH_ALIVE and HEALTH_ALIVE[unit] == nil then
		return false
	end
	return not Detection.ritual_finished(unit)
end

-- Ported from RitualZones.lua:2022 (get_unit_position). Returns a plain (UNBOXED), finite Vector3
-- ready to hand to World.spawn_unit_ex (which is exactly how danger_zone uses POSITION_LOOKUP).
function Detection.get_unit_position(unit)
	local pos = unbox_if_boxed(POSITION_LOOKUP[unit])
	if pos and is_finite_vector(pos) then
		return pos
	end
	if Unit and Unit.world_position then
		local ok, value = pcall(Unit.world_position, unit, 1)
		if ok then
			value = unbox_if_boxed(value)
			if value and is_finite_vector(value) then
				return value
			end
		end
	end
	return nil
end

-- Ported from RitualZones.lua:2319 (get_monster_position). CRITICAL unbox guard (spec §12a):
-- monster.position may be a BOXED Vector3 (userdata); unbox before any engine call.
function Detection.get_monster_position(monster)
	if not monster then
		return nil
	end
	local position = monster.position
	if position and position.unbox then
		local ok, value = pcall(position.unbox, position)
		if ok and is_finite_vector(value) then
			return value
		end
	end
	if is_finite_vector(position) then
		return position
	end
	return nil
end

-- Whether this mission can have rituals at all. Readable on a client from mission start: the Havoc data
-- reaches every machine (DifficultyManager), and MutatorManager loads the circumstance's mutators with no
-- server gate. The rituals circumstance (mutator_havoc_chaos_rituals) loads the daemonhost spawner under
-- the name "mutator_monster_spawner" (mutator_monster_spawner_templates.lua), which is the only spawn
-- configuration for chaos_mutator_daemonhost in 1.13.0. What the spawner does is server-only; that it
-- exists is not. Before 1.4.1 this looked the mutator up by the circumstance name, which never matched,
-- and nothing called it.
local RITUAL_SPAWNER_MUTATOR = "mutator_monster_spawner"

function Detection.is_ritual_active()
	if not Managers or not Managers.state then
		return false
	end

	local mutator_manager = Managers.state.mutator
	if mutator_manager and mutator_manager.mutator then
		local ok, mutator = pcall(mutator_manager.mutator, mutator_manager, RITUAL_SPAWNER_MUTATOR)
		if ok and mutator then
			return true
		end
	end

	-- Fallback: older/other builds that surfaced it in the parsed havoc circumstances array.
	local difficulty = Managers.state.difficulty
	if difficulty and difficulty.get_parsed_havoc_data then
		local ok, havoc_data = pcall(difficulty.get_parsed_havoc_data, difficulty)
		if ok and havoc_data and havoc_data.circumstances then
			for i = 1, #havoc_data.circumstances do
				if havoc_data.circumstances[i] == RITUAL_MUTATOR then
					return true
				end
			end
		end
	end

	return false
end

-- Whether any witch-tagged enemy is a ritual daemonhost. The cheap half of find_ritual_units, used in
-- missions that cannot have rituals as a safety net for one spawned some other way: O(witches), and no
-- full enemy scan. The tag set is { size = n, [1..n] = unit } (side.lua), walked by index only.
function Detection.witch_daemonhost_present()
	local side_system = Managers.state.extension and Managers.state.extension:system("side_system")
	local player_side = side_system and side_system:get_side_from_name("heroes")
	if not (player_side and player_side.alive_units_by_tag) then
		return false
	end
	local ok, units = pcall(player_side.alive_units_by_tag, player_side, "enemy", "witch")
	if not ok or type(units) ~= "table" then
		return false
	end
	local count = units.size or #units
	for i = 1, count do
		local unit = units[i]
		if type(unit) == "userdata" and unit_is_alive(unit) and ScriptUnit.has_extension(unit, "unit_data_system") then
			local breed = ScriptUnit.extension(unit, "unit_data_system"):breed()
			if breed and breed.name == "chaos_mutator_daemonhost" then
				return true
			end
		end
	end
	return false
end

-- Ported from RitualZones.lua:3715 (find_ritual_units). Client-safe: scans the enemy side +
-- the monster-spawner mutator for live chaos_mutator_daemonhost units. No RPC, no cache.
-- A finished ritual (stage waking_up or later) and a dying daemonhost are left out: see ritual_unit_live.
function Detection.find_ritual_units()
	local side_system = Managers.state.extension and Managers.state.extension:system("side_system")
	if not side_system then
		return {}
	end
	local player_side = side_system:get_side_from_name("heroes")
	if not player_side then
		return {}
	end

	-- Read the witch-tagged enemies, then fall back to the full enemy scan when that set reads empty.
	-- Do NOT "optimize" this into "skip the fallback whenever the tag API exists": alive_units_by_tag's
	-- return shape feeds numbers into the unit iteration below, which throws
	-- "bad argument #1 to 'alive' (userdata expected, got number)" every frame. The fallback is
	-- load-bearing, not merely a no-daemonhost guard. The 0.2s update throttle already covers the
	-- per-frame cost this scan used to incur (that was the actual perf fix).
	local enemy_units = nil
	if player_side.alive_units_by_tag then
		enemy_units = player_side:alive_units_by_tag("enemy", "witch")
	end
	local count = enemy_units and (enemy_units.size or #enemy_units) or 0
	if count == 0 then
		enemy_units = player_side:relation_units("enemy") or {}
	end
	enemy_units = enemy_units or {}
	local ritual_units = {}
	local seen = {}

	-- The breed check comes before ritual_unit_live, which reads the daemonhost-only stage field.
	local function add_ritual_unit(unit, skip_breed_check)
		if not unit or seen[unit] or not unit_is_alive(unit) then
			return
		end
		if not skip_breed_check then
			local breed = breed_of(unit)
			if not (breed and breed.name == "chaos_mutator_daemonhost") then
				return
			end
		end
		if ritual_unit_live(unit) then
			ritual_units[#ritual_units + 1] = unit
			seen[unit] = true
		end
	end

	count = enemy_units.size or #enemy_units
	if count > 0 then
		for i = 1, count do
			add_ritual_unit(enemy_units[i])
		end
	else
		for key, value in pairs(enemy_units) do
			local unit = key
			if type(unit) ~= "userdata" then
				unit = value
			end
			add_ritual_unit(unit)
		end
	end

	-- Cross-check the monster-spawner mutators' _alive_monsters. Scan both the generic spawner and
	-- the ritual spawner, since the ritual daemonhosts may be tracked under either name.
	local mutator_manager = Managers.state.mutator
	if mutator_manager and mutator_manager.mutator then
		local mutator_names = { "mutator_monster_spawner", RITUAL_MUTATOR }
		for n = 1, #mutator_names do
			local ok, mutator = pcall(mutator_manager.mutator, mutator_manager, mutator_names[n])
			if ok and mutator and mutator._alive_monsters then
				for i = 1, #mutator._alive_monsters do
					local monster = mutator._alive_monsters[i]
					if monster and monster.breed_name == "chaos_mutator_daemonhost" then
						add_ritual_unit(monster.spawned_unit, true)
					end
				end
			end
		end
	end

	return ritual_units
end

-- Diagnostics only. find_ritual_units has two paths with very different costs: the witch-tagged
-- lookup, and a full enemy scan it falls back to whenever that tag set reads empty. On a mission with
-- no daemonhost the tagged set is ALWAYS empty, so the fallback is what actually runs, every refresh,
-- for the whole mission. Reporting both sizes is how a perf run can tell which path it timed.
function Detection.scan_sizes()
	local side_system = Managers.state.extension and Managers.state.extension:system("side_system")
	local player_side = side_system and side_system:get_side_from_name("heroes")
	if not player_side then
		return 0, 0
	end

	local tagged = 0
	if player_side.alive_units_by_tag then
		local ok, units = pcall(player_side.alive_units_by_tag, player_side, "enemy", "witch")
		if ok and units then
			tagged = units.size or #units
		end
	end

	local all_count = 0
	local ok, all = pcall(player_side.relation_units, player_side, "enemy")
	if ok and all then
		all_count = all.size or #all
		if all_count == 0 then
			for _ in pairs(all) do
				all_count = all_count + 1
			end
		end
	end

	return tagged, all_count
end

-- ##### Ritualists (trigger log only) ##############################################################
-- The game's third trigger, and the one no marker can show in advance: if any LIVING ritualist is at
-- 95% health or below, the ritual goes straight to full speed wherever the team is
-- (BtChaosMutatorDaemonhostPassiveAction._check_damage). A ritualist killed outright does not count,
-- since the check skips dead ones; it only slows the fill.
--
-- The game places its 8 ritualists up to 4m flat from the daemonhost (ritualist_settings.rotational_
-- values), snapped onto the nav mesh, so a 6m flat radius inside the 4m height window finds all of them
-- and nothing from a neighbouring ritual.
local RITUALIST_BREED = "chaos_mutator_ritualist"

function Detection.find_ritualists(center, max_flat, max_dz)
	local found = {}
	if not center then
		return found
	end
	local side_system = Managers.state.extension and Managers.state.extension:system("side_system")
	local player_side = side_system and side_system:get_side_from_name("heroes")
	if not player_side then
		return found
	end
	local ok, enemies = pcall(player_side.relation_units, player_side, "enemy")
	if not ok or not enemies then
		return found
	end
	local cx, cy, cz = Vector3.x(center), Vector3.y(center), Vector3.z(center)

	-- The type test comes before Unit.alive on purpose: relation_units can hand back numbers, and
	-- Unit.alive on a number throws (see find_ritual_units).
	local function consider(unit)
		if type(unit) ~= "userdata" or not unit_is_alive(unit) then
			return
		end
		if not ScriptUnit.has_extension(unit, "unit_data_system") then
			return
		end
		local breed = ScriptUnit.extension(unit, "unit_data_system"):breed()
		if not breed or breed.name ~= RITUALIST_BREED then
			return
		end
		local p = Detection.get_unit_position(unit)
		if not p then
			return
		end
		local dx, dy = Vector3.x(p) - cx, Vector3.y(p) - cy
		if dx * dx + dy * dy <= max_flat * max_flat and math.abs(Vector3.z(p) - cz) <= max_dz then
			found[#found + 1] = unit
		end
	end

	local count = enemies.size or #enemies
	if count > 0 then
		for i = 1, count do
			consider(enemies[i])
		end
	else
		for key, value in pairs(enemies) do
			consider(type(key) == "userdata" and key or value)
		end
	end
	return found
end

-- A unit's health as 0..100, or nil when unreadable. Minions on a client carry the husk health
-- extension, which reads health and damage straight from the replicated game object.
function Detection.health_percent(unit)
	if not (unit and Unit.alive(unit)) or not ScriptUnit.has_extension(unit, "health_system") then
		return nil
	end
	local health_extension = ScriptUnit.extension(unit, "health_system")
	local ok, pct = pcall(health_extension.current_health_percent, health_extension)
	if ok and type(pct) == "number" and is_finite_number(pct) then
		return pct * 100
	end
	return nil
end

-- Each daemonhost's ritualists, found once and kept: they never respawn, and dead ones simply stop
-- reading as alive. The game spawns 8 (ritualist_settings.amount) the moment the daemonhost enters its
-- ritual, but they can replicate a moment after it, so the search repeats once a second until all 8
-- are found, up to MAX_RITUALIST_SCANS times (some may already be dead by the first look).
local RITUALIST_FLAT, RITUALIST_DZ = 6, 4
local RITUALIST_COUNT = 8
Detection.RITUALIST_COUNT = RITUALIST_COUNT
local RITUALIST_RESCAN = 1
local MAX_RITUALIST_SCANS = 20
local ritualist_cache = {}

local function gameplay_now()
	local time = Managers.time
	if not (time and time.time) then
		return 0
	end
	local ok, t = pcall(time.time, time, "gameplay")
	return (ok and type(t) == "number") and t or 0
end

-- force: search now regardless of the once-a-second throttle (the trigger log uses it at the trigger).
function Detection.ritualists_for(unit, force)
	local entry = ritualist_cache[unit]
	if not entry then
		entry = { units = {}, next_scan_t = 0, scans = 0 }
		ritualist_cache[unit] = entry
	end
	local t = gameplay_now()
	if #entry.units < RITUALIST_COUNT and entry.scans < MAX_RITUALIST_SCANS and (force or t >= entry.next_scan_t) then
		entry.scans = entry.scans + 1
		entry.next_scan_t = t + RITUALIST_RESCAN
		local found = Detection.find_ritualists(Detection.get_unit_position(unit), RITUALIST_FLAT, RITUALIST_DZ)
		if #found > #entry.units then
			entry.units = found
		end
	end
	return entry.units
end

-- Lowest health among this ritual's LIVING ritualists (0..100, nil when none are alive or found) and
-- how many are alive. Living only, matching _check_damage: a ritualist killed outright does not count.
function Detection.ritualist_health(unit, force)
	local units = Detection.ritualists_for(unit, force)
	local lowest, alive = nil, 0
	for i = 1, #units do
		local pct = Detection.health_percent(units[i])
		if pct and pct > 0 then
			alive = alive + 1
			if not lowest or pct < lowest then
				lowest = pct
			end
		end
	end
	return lowest, alive
end

-- Per mission, alongside PathModel.teardown.
function Detection.teardown_ritualists()
	ritualist_cache = {}
end

-- ##### The two gates that abort the ritual check ###################################################
-- _get_closest_player bails BEFORE any distance math in two cases:
--
--   if perception_extension:is_perception_disabled() then return false end
--   if Managers.state.extension:system("perception_system"):is_untargetable(ahead_unit) then return false end
--
-- Either one means the ritual does not advance at all. Both were confirmed readable on a client by the
-- rdz_path probe on 2026-08-23 (they returned values, not "unreachable"), so they are modelled now.
--
-- Unreadable is treated as NOT gated in both cases. That is the behaviour this mod already had, so an
-- API drift degrades to the old behaviour instead of latching the warning permanently silent.

function Detection.perception_disabled(unit)
	if not (unit and Unit.alive(unit)) then
		return false
	end
	if not ScriptUnit.has_extension(unit, "perception_system") then
		return false
	end
	local ok_ext, perception = pcall(ScriptUnit.extension, unit, "perception_system")
	if not ok_ext or not perception or not perception.is_perception_disabled then
		return false
	end
	local ok, disabled = pcall(perception.is_perception_disabled, perception)
	return (ok and disabled) and true or false
end

-- The game passes its ahead_unit here. That unit is server-only, so callers pass the furthest-ahead
-- living player this mod tracks instead, which is the same player the server would have picked.
function Detection.is_untargetable(player_unit)
	if not (player_unit and Unit.alive(player_unit)) then
		return false
	end
	local system = Managers.state.extension and Managers.state.extension:system("perception_system")
	if not system or not system.is_untargetable then
		return false
	end
	local ok, untargetable = pcall(system.is_untargetable, system, player_unit)
	return (ok and untargetable) and true or false
end

-- Diagnostic view of the same two gates, reported by rdz_path. Returns strings so an unreadable call
-- stays distinguishable from a readable false.
function Detection.probe_gates(unit)
	local out = { perception_disabled = "unreachable", untargetable = "unreachable", probed_unit = "none" }

	if unit and Unit.alive(unit) and ScriptUnit.has_extension(unit, "perception_system") then
		out.perception_disabled = tostring(Detection.perception_disabled(unit))
	else
		out.perception_disabled = "no perception_system extension on the daemonhost"
	end

	local players = Managers.player
	local player = players and players.local_player and players:local_player(1)
	local player_unit = player and player.player_unit
	if player_unit and Unit.alive(player_unit) then
		out.probed_unit = "local player"
		local system = Managers.state.extension and Managers.state.extension:system("perception_system")
		if system and system.is_untargetable then
			out.untargetable = tostring(Detection.is_untargetable(player_unit))
		else
			out.untargetable = "perception_system has no is_untargetable"
		end
	end

	return out
end

-- Ported from RitualZones.lua:2345 (get_ring_defs). Radii from static settings, resolved via
-- require() (values confirmed 1.12.x: far 30, close 15). The 55m trigger ring was removed: a 110m
-- disc smeared onto every wall in range and it was already off by default.
function Detection.get_ring_defs()
	local rings = {}

	local actions = daemonhost_actions()
	local passive = (actions and actions.passive) or {}
	local far_distance = passive.far_distance_offset
	local close_distance = passive.close_distance_offset

	if far_distance and far_distance > 0 then
		rings[#rings + 1] = { id = "ritual_start", radius = far_distance, color = "orange" }
	end
	if close_distance and close_distance > 0 then
		rings[#rings + 1] = { id = "ritual_speedup", radius = close_distance, color = "yellow" }
	end

	return rings
end

return Detection
