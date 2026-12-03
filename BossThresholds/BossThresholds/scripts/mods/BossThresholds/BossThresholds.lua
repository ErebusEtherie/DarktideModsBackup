local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- BossThresholds: trigger lines for bosses, boss patrols and the havoc Twins on the route, with the live chance
-- on each, and the chance of a captain on each monster line when a captain modifier is on.
-- See specs/2026-10-03-boss-thresholds-design.md, and specs/2026-10-06-boss-thresholds-captains-twins-design.md
-- for the captains, the Twins and labels through walls. The BT log lines are the Phase 0 validation log.

-- Settings migration, RitualDangerZones' pattern (verified on a real install for RDZ 1.3.0). DMF saves
-- every setting on first load, so a new default_value never reaches an install that already ran: one that
-- ran a 0.1.0 test build has debug_log = true saved. `settings_version` is not a declared widget; mod:get
-- returns nil until it is written, which marks an install from before this schema. A value still equal to
-- the old default is the only sign it was never chosen, so it moves; one switched back on later is kept.
local SETTINGS_VERSION = 2

local function migrate_settings()
	local from = mod:get("settings_version") or 1
	if from >= SETTINGS_VERSION then
		return
	end
	if from < 2 and mod:get("debug_log") == true then
		mod:set("debug_log", false)
		mod:info("%s", "BossThresholds: the debug log is now off by default. Turn it on in Mod Options for a bug report.")
	end
	mod:set("settings_version", SETTINGS_VERSION)
end

migrate_settings()

local BASE = "BossThresholds/scripts/mods/BossThresholds/"
mod:io_dofile(BASE .. "log")
mod:io_dofile(BASE .. "settings")
mod:io_dofile(BASE .. "tier")
mod:io_dofile(BASE .. "candidates")
mod:io_dofile(BASE .. "mutators")
mod:io_dofile(BASE .. "chain")
mod:io_dofile(BASE .. "captains")
mod:io_dofile(BASE .. "twins")
mod:io_dofile(BASE .. "navgroups")
mod:io_dofile(BASE .. "progress")
mod:io_dofile(BASE .. "observe")
mod:io_dofile(BASE .. "signals")
mod:io_dofile(BASE .. "truth")
mod:io_dofile(BASE .. "report")
mod:io_dofile(BASE .. "odds")
mod:io_dofile(BASE .. "joint")
mod:io_dofile(BASE .. "board")
mod:io_dofile(BASE .. "lines")
mod:io_dofile(BASE .. "labels")

local Log = modules.Log
local Tier = modules.Tier
local Candidates = modules.Candidates
local Mutators = modules.Mutators
local Captains = modules.Captains
local Twins = modules.Twins
local NavGroups = modules.NavGroups
local Progress = modules.Progress
local Observe = modules.Observe
local Signals = modules.Signals
local Truth = modules.Truth
local Report = modules.Report
local Settings = modules.Settings
local Board = modules.Board
local Lines = modules.Lines
local Labels = modules.Labels

local function now()
	local ok, t = pcall(function()
		return Managers.time:time("gameplay")
	end)
	return ok and t or 0
end

-- Every hook body is pcall'ed: a probe that throws inside a game function breaks the game, and a hook
-- that fails quietly breaks the probe, so failures are logged instead.
--
-- Each distinct failure is logged once per mission. A renderer that fails every tick logged 1,407 identical
-- lines in one 0.1.0-test2 mission; one line says the same thing.
local reported = {}
local function guarded(name, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		local key = name .. "|" .. tostring(err)
		if not reported[key] then
			reported[key] = true
			Log.line("hook_error", { { "hook", name }, { "reason", err } })
		end
	end
	return ok
end

mod:hook_require("scripts/components/monster_spawner", function(MonsterSpawner)
	if not Log.first_hook(MonsterSpawner) then
		return
	end
	mod:hook_safe(MonsterSpawner, "init", function(self, unit, _is_server, nav_world)
		guarded("monster_spawner_init", Candidates.from_component, self, unit, nav_world)
	end)
end)

-- A level MutatorSpawner component is a Twins spot besides the template's list. Recorded as the level
-- builds its units, like the monster spawners, and placed by Twins.build at the header.
mod:hook_require("scripts/components/mutator_spawner", function(MutatorSpawnerComponent)
	if not Log.first_hook(MutatorSpawnerComponent) then
		return
	end
	mod:hook_safe(MutatorSpawnerComponent, "init", function(self, unit)
		guarded("mutator_spawner_init", Twins.record_component, self, unit)
	end)
end)

-- The mutator class the Twins modifier is an instance of. Its chosen location is kept in _locations only on
-- the server, so this is truth for a solo run; Truth.on_twins_locations ignores every other mutator using
-- the class.
mod:hook_require("scripts/managers/mutator/mutators/mutator_spawner", function(MutatorSpawner)
	if not Log.first_hook(MutatorSpawner) then
		return
	end
	mod:hook_safe(MutatorSpawner, "on_spawn_points_generated", function(self)
		guarded("mutator_spawn_points_generated", Truth.on_twins_locations, self)
	end)
end)

-- Runs for every unit with a health extension, players and hordes included, so it only records and
-- queues. Classification waits for the update.
mod:hook_require("scripts/extension_systems/health/health_system", function(HealthSystem)
	if not Log.first_hook(HealthSystem) then
		return
	end
	mod:hook_safe(HealthSystem, "on_add_extension", function(_self, _world, unit)
		guarded("health_on_add_extension", Observe.on_unit_added, unit, now())
	end)
end)

mod:hook_require("scripts/extension_systems/group/group_system", function(GroupSystem)
	if not Log.first_hook(GroupSystem) then
		return
	end
	mod:hook_safe(GroupSystem, "start_group_sfx", function(self, group_id, start_event_name)
		guarded("group_start_group_sfx", Observe.on_group_sfx, self, group_id, start_event_name, now())
	end)
end)

-- The game frees its own nav groups in MainPathManager.destroy, inside Managers.state:destroy and before
-- the nav world is destroyed (mission_cleanup_utilities). Ours are freed at the same moment. The manager
-- exists on clients too. DMF disables a togglable mod's hooks while it is off, so this hook cannot free
-- them for a mission that ends with the mod off: on_disabled frees them instead, mid-mission while the
-- nav world is alive, and the next tick after switching back on builds them again.
mod:hook_require("scripts/managers/main_path/main_path_manager", function(MainPathManager)
	if not Log.first_hook(MainPathManager) then
		return
	end
	mod:hook_safe(MainPathManager, "destroy", function()
		guarded("main_path_destroy", NavGroups.teardown)
	end)
end)

-- Server-side only. On a client in a Fatshark mission these never run.
mod:hook_require("scripts/managers/pacing/monster_pacing/monster_pacing", function(MonsterPacing)
	if not Log.first_hook(MonsterPacing) then
		return
	end
	mod:hook_safe(MonsterPacing, "_generate_spawns", function(self)
		guarded("monster_pacing_generate_spawns", Truth.on_generated, self)
	end)
	mod:hook_safe(MonsterPacing, "_spawn_monster", function(_self, monster)
		guarded("monster_pacing_spawn_monster", Truth.on_spawn_monster, monster, now())
	end)
	mod:hook_safe(MonsterPacing, "_spawn_boss_patrol", function(_self, boss_patrol, ahead_travel_distance)
		guarded("monster_pacing_spawn_boss_patrol", Truth.on_spawn_patrol, boss_patrol, ahead_travel_distance, now())
	end)
	-- A modifier's fill (captains, or monsters and daemonhosts for some) replaces that type's picks in
	-- _monsters after _generate_spawns has run; a patrol fill replaces _boss_patrols.
	mod:hook_safe(MonsterPacing, "fill_spawns_by_travel_distance", function(self, _breed_name, spawn_type)
		guarded("monster_pacing_fill_spawns", Truth.on_fill, self, spawn_type)
	end)
	mod:hook_safe(MonsterPacing, "fill_boss_patrols_by_travel_distance", function(self)
		guarded("monster_pacing_fill_patrols", Truth.on_patrol_fill, self)
	end)
end)

-- ##### Update loop ##################################################################################
-- "In gameplay" as RitualDangerZones defines it: extension systems exist and this is not the hub.
local function in_gameplay()
	local state = Managers.state
	if not (state and state.extension) then
		return false
	end
	local game_mode = state.game_mode
	if game_mode and game_mode.game_mode_name then
		local ok, name = pcall(game_mode.game_mode_name, game_mode)
		if ok and name == "hub" then
			return false
		end
	end
	return true
end

local REFRESH_INTERVAL = 0.2
-- A client whose first tick finds the mission this far along joined it in progress (hot join or
-- reconnect): its gameplay clock starts at the server's, so t is the mission's elapsed time, and the team
-- has moved. A fresh start is near zero on both.
local LATE_START_T = 60
local LATE_START_AHEAD = 50
local since_refresh = REFRESH_INTERVAL
local active = false
local header_logged = false
local header_t = nil
local track_relogged = false
local tier = nil
-- True once the board was built for this mission and there is something to draw.
local board_ready = false
local last_draw_key = nil
-- The mod was off for part of this mission, so spawns then went unseen (its hooks were off).
local missed_while_off = false
-- on_disabled freed the nav groups; the next tick rebuilds them.
local navgroups_dropped = false
-- The one-shot chat notice that captain chances are off has been shown.
local captains_notice_shown = false
-- The same per filled pool (check_fill_notice).
local fills_noticed = {}

-- One BT draw line each time the draw's health changes: package and world ready, decals spawned, decals
-- fully styled, labels confirmed by the HUD. Says where a draw that shows nothing stopped.
local function log_draw_health()
	local h = Lines.health()
	local labels, confirmed = Labels.health()
	local key = table.concat({
		h.status,
		tostring(h.failed),
		tostring(h.decals > 0),
		tostring(h.styled == h.decals),
		tostring(confirmed == labels),
	}, "|")
	if key == last_draw_key then
		return
	end
	last_draw_key = key
	Log.line("draw", {
		{ "status", h.status },
		{ "rows", h.rows },
		{ "decals", h.decals },
		{ "styled", h.styled },
		{ "failed", h.failed },
		{ "labels", labels },
		{ "confirmed", confirmed },
	})
end

-- Once per mission, after the level's units are in, so the main path and nav world are ready. Not on
-- expeditions, whose path type is not the linear one these groups reproduce.
local function build_nav_groups(current_tier)
	if current_tier and current_tier.pacing_type == "timer_based" then
		return
	end
	NavGroups.build()
	local s = NavGroups.status()
	Log.line("navgroups", {
		{ "built", s.built },
		{ "groups", s.groups },
		{ "nodes", s.nodes },
		{ "ms", s.build_ms },
		{ "layers", s.layers },
		{ "missing", s.missing },
		{ "reason", s.reason and string.gsub(s.reason, "%s+", "_") or nil },
	})
end

local function log_track_stats()
	local s = Progress.track_stats()
	Log.line("progress_track", {
		{ "players", s.players },
		{ "alive", s.alive },
		{ "positions", s.positions },
		{ "projected", s.projected },
		{ "on_route", s.on_route },
		{ "exact", s.exact },
	})
end

-- Runs ONCE, on the transition out of gameplay. Not on every non-gameplay frame: the next mission's
-- spawners register while it loads, before it counts as gameplay, and a per-frame reset would wipe them.
--
-- The nav-group handles go first and every step is guarded on its own. One step throwing must not leave the
-- next mission on handles built over a nav world the game has destroyed (a C access violation, which no
-- pcall catches), or on this mission's board.
local function leave_gameplay()
	guarded("leave_navgroups", NavGroups.teardown)
	if header_logged then
		guarded("leave_summary", Report.summary)
	end
	guarded("leave_candidates", Candidates.reset)
	guarded("leave_mutators", Mutators.reset)
	guarded("leave_twins", Twins.reset)
	guarded("leave_captains", Captains.reset)
	guarded("leave_progress", Progress.reset)
	guarded("leave_observe", Observe.reset)
	guarded("leave_signals", Signals.reset)
	guarded("leave_truth", Truth.reset)
	guarded("leave_lines", Lines.teardown)
	guarded("leave_labels", Labels.teardown)
	guarded("leave_board", Board.reset)
	board_ready = false
	last_draw_key = nil
	reported = {}
	header_logged = false
	header_t = nil
	track_relogged = false
	tier = nil
	since_refresh = REFRESH_INTERVAL
	missed_while_off = false
	navgroups_dropped = false
	captains_notice_shown = false
	fills_noticed = {}
end

-- Whether the level has finished building its units, so every MonsterSpawner has been recorded.
--
-- Being "in gameplay" is not enough. In 1.13.1 the gameplay init steps run Navigation (registers the main
-- path), then Extensions (creates Managers.state.extension, which is what in_gameplay tests), and only
-- later ExtensionUnits, which registers level units time-sliced across frames. That is where every
-- MonsterSpawner.init runs. Resolving on the first in-gameplay frame resolved an empty set and then
-- rejected every real spawner as late. The gameplay timer is registered after ExtensionUnits, and player
-- units spawn after all the init steps, so both together mean the level's units are in.
local function level_units_ready()
	local ok_timer, has_timer = pcall(function()
		return Managers.time:has_timer("gameplay")
	end)
	if not (ok_timer and has_timer) then
		return false
	end
	local players = Managers.player and Managers.player:players()
	if not players then
		return false
	end
	for _, player in pairs(players) do
		local unit = player.player_unit
		if unit then
			local ok, is_alive = pcall(Unit.alive, unit)
			if ok and is_alive then
				return true
			end
		end
	end
	return false
end

-- Whether monster spawning is off, and how that is known. The server's own gate when this machine is
-- the server, alone. Otherwise the enemy count near the server's cap of 145, which tracked the gate in
-- testing, or an active event objective: level scripts can switch pacing off during an event, no solo
-- run has shown one doing it, and holding a line only delays its rule-out (Justin, 2026-10-03).
local function spawning_paused()
	local allowed = Truth.monsters_allowed()
	if allowed ~= nil then
		return not allowed, "gate"
	end
	if Signals.crowded() then
		return true, "crowded"
	end
	if Signals.event_active() then
		return true, "event"
	end
	return false, nil
end

-- A one-shot chat line when the mission carries a captain modifier but no captain chances can be given
-- (two modifiers at once, or the model gave up): labels then look exactly like "no captain here", and the
-- README says a captain part is left out only when it would read 0%.
local function check_captains_notice()
	if captains_notice_shown or Mutators.captain_modifiers() == 0 or Captains.active() then
		return
	end
	if not (Settings.captain_chances() and Settings.layer_enabled("monster")) then
		return
	end
	captains_notice_shown = true
	Log.line("captains_off", { { "modifiers", Mutators.captain_modifiers() } })
	mod:echo("%s", mod:localize("captains_off_notice"))
end

-- The same for a pool a modifier fills along the route, once per pool: when its chain cannot give chances
-- (the gap could not be read, or the model gave up), its lines are not drawn, which looks like "nothing
-- comes here".
local FILL_KIND = { monsters = "monster", patrols = "patrol", witches = "witch" }
local function check_fill_notice()
	local off = Board.fills_off()
	for i = 1, #off do
		local pool = off[i]
		if not fills_noticed[pool] then
			fills_noticed[pool] = true
			local kind = FILL_KIND[pool]
			if Settings.layer_enabled(kind) then
				Log.line("fill_off", { { "pool", pool } })
				mod:echo("%s", mod:localize("fill_off_notice", mod:localize("label_" .. kind)))
			end
		end
	end
end

local function tick(t)
	if navgroups_dropped then
		navgroups_dropped = false
		if header_logged then
			build_nav_groups(tier)
		end
	end
	Progress.track()
	if not header_logged then
		if not level_units_ready() or not Candidates.resolve() then
			return
		end
		header_logged = true
		header_t = t
		-- Each guarded on its own: a modifier that fails to read or place must not cost the mission its
		-- monster lines. Board.build below reads what they leave (nil and no spots on a failure). The
		-- modifiers come first, since the tier takes their count overrides and challenge changes.
		guarded("mutators_read", Mutators.read)
		tier = Tier.resolve()
		Report.header(tier)
		build_nav_groups(tier)
		-- The main path and nav world are ready here, the same moment the nav groups need them.
		guarded("twins_build", Twins.build, Mutators.twins())
		-- Sampled again so the mission-start lines below read the group projection the board will use.
		Progress.track()
		Report.candidates()
		Truth.log_picks()
		guarded("truth_log_twins", Truth.log_twins)
		local rows = Progress.diagnose()
		for i = 1, #rows do
			local row = rows[i]
			Log.line("progress_diag", {
				{ "player", row.index },
				{ "unit", row.unit },
				{ "alive", row.alive },
				{ "hogtied", row.hogtied },
				{ "lookup", row.lookup },
				{ "lookup_D", row.lookup_D },
				{ "world_D", row.world_D },
				{ "used_D", row.used_D },
				{ "trusted", row.trusted },
			})
		end
		log_track_stats()
		-- Expeditions spawn on a timer, not on lines, so nothing is drawn there.
		board_ready = tier ~= nil and tier.pacing_type ~= "timer_based" and Board.build(tier)
		if board_ready then
			local ahead = Progress.ahead()
			if missed_while_off then
				Board.mark_unobserved(ahead, "mod_off")
			elseif t >= LATE_START_T and type(ahead) == "number" and ahead >= LATE_START_AHEAD then
				Board.mark_unobserved(ahead, "join")
			end
			missed_while_off = false
		end
	elseif not track_relogged and header_t and t - header_t >= 10 then
		-- Again once the team is moving, in case the model only fails after the start.
		track_relogged = true
		log_track_stats()
	end

	local filtered, raw = Progress.ahead()
	local server = Progress.server_ahead()
	local crossed = Candidates.update_crossings(filtered, t)
	for i = 1, #crossed do
		local c = crossed[i]
		Log.line("cross", {
			{ "cand", c.cand.id },
			{ "kind", c.kind },
			{ "line", c.line },
			{ "ahead", filtered },
			{ "raw", raw },
			{ "server", server },
		})
	end
	guarded("signals", Signals.update, t)
	Truth.update(t)
	Observe.update(t, tier)

	if board_ready then
		-- Switched back on mid-mission: what the team passed while the mod was off went unseen.
		if missed_while_off then
			missed_while_off = false
			Board.mark_unobserved(filtered, "mod_off")
		end
		Board.consume_events(Observe.events())
		Board.update(filtered, t, spawning_paused())
		check_captains_notice()
		check_fill_notice()
		-- Settings are read every tick, so a switch in the options menu applies on the next one.
		local rows = Board.display(
			filtered,
			Settings.draw_distance(),
			Settings.captain_chances() and Settings.layer_enabled("monster"),
			Settings.layer_enabled
		)
		-- Separately guarded: one renderer failing must not take the other down with it, which is what left
		-- 0.1.0-test2 with no labels when the decal colour call threw.
		guarded("lines", Lines.sync, rows)
		guarded("labels", Labels.sync, rows)
		guarded("draw_health", log_draw_health)
	end
end

-- Switching the mod off clears the drawing and frees the nav groups. DMF keeps calling update on a
-- disabled mod (dmf.mods_update_event runs it for every mod), so update returns early while disabled
-- instead of ending the mission: the board and the candidates stay, and switching back on mid-mission
-- redraws on the next tick. Spawns that happen while it is off are not seen, since DMF disables a
-- togglable mod's hooks, so the lines passed meanwhile become unknown (Board.mark_unobserved). A mission
-- that loads with the mod off reads its spawners from the component system once switched on.
--
-- The nav groups go here because the MainPathManager.destroy hook is off with the mod, and freeing them
-- after the mission's nav world is destroyed is a fault pcall cannot catch. Teardown does nothing when
-- nothing was built.
local function clear_drawing()
	Lines.teardown()
	Labels.teardown()
end

mod.on_disabled = function()
	guarded("on_disabled", clear_drawing)
	if NavGroups.ready() then
		navgroups_dropped = true
	end
	guarded("on_disabled_navgroups", NavGroups.teardown)
end

mod.on_unload = function()
	guarded("on_unload", clear_drawing)
	guarded("on_unload_navgroups", NavGroups.teardown)
end

mod.update = function(dt)
	if not in_gameplay() then
		if active then
			active = false
			guarded("leave_gameplay", leave_gameplay)
		end
		return
	end
	active = true
	if not mod:is_enabled() then
		missed_while_off = true
		return
	end
	since_refresh = since_refresh + (dt or 0)
	if since_refresh < REFRESH_INTERVAL then
		return
	end
	since_refresh = 0
	guarded("tick", tick, now())
end

-- ##### Commands #####################################################################################
local function status_line()
	local filtered, raw = Progress.ahead()
	local crossed = 0
	for _, spawn_type in ipairs(Candidates.types()) do
		local list = Candidates.list(spawn_type)
		for i = 1, #list do
			for _ in pairs(list[i].crossed) do
				crossed = crossed + 1
			end
		end
	end
	return Log.line("status", {
		{ "resolved", Candidates.is_resolved() },
		{ "cands_m", #Candidates.list("monsters") },
		{ "cands_w", #Candidates.list("witches") },
		{ "ahead", filtered },
		{ "raw", raw },
		{ "server", Progress.server_ahead() },
		{ "lines_crossed", crossed },
		{ "events", #Observe.events() },
		{ "picks", #Truth.picks() },
	})
end

mod:command("bt_status", "BossThresholds: candidates, team progress and spawns so far", function()
	mod:echo("%s", status_line())
end)

mod:command("bt_summary", "BossThresholds: write the per-section summary to the log now", function()
	if not Settings.debug_log() then
		mod:echo("%s", "BossThresholds: switch on the debug log in Mod Options first; the summary is written there.")
		return
	end
	Report.summary()
	mod:echo("%s", "BossThresholds: summary written to the console log.")
end)
