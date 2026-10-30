local mod = get_mod("RitualDangerZones")

-- ##### Settings migration ###########################################################################
-- DMF persists settings per setting_id and only consults default_value on a FIRST-EVER load. Changing
-- a default therefore does nothing for anyone who already has the mod. v1.0.0 shipped orange/yellow
-- rings at alpha 60 and projection depth 1, which is exactly the look v1.1.0 exists to fix, so without
-- this migration the release fixes nothing for a single existing user.
--
-- Only values still sitting on the EXACT v1.0.0 defaults are rewritten. Anything else is left alone: a
-- non-matching value is the only evidence we have of a deliberate choice, because DMF writes defaults
-- to disk on first load, so "has a saved value" cannot distinguish "chose it" from "never touched it".
-- The cost of that tradeoff is a user who deliberately picked the exact old default gets moved anyway.
-- Judged worth it: the old default is the thing the rework exists to remove.
--
-- Runs once, guarded by a stored schema version. `settings_version` is deliberately NOT a declared
-- widget: mod:set writes any key without validating it against the options schema, and mod:get returns
-- nil for a key never written, which is precisely the "pre-migration" signal needed. Compared with >=
-- so a future v3 does not re-run this v1->v2 pass.
local SETTINGS_VERSION = 4

-- Verified against the shipped v1.0.0 tree (git show main:...), not from memory.
local V1_DEFAULTS = {
	ring_start_color_r = 90, ring_start_color_g = 55, ring_start_color_b = 15, ring_start_color_a = 60,
	ring_speedup_color_r = 90, ring_speedup_color_g = 90, ring_speedup_color_b = 15, ring_speedup_color_a = 60,
	ring_projection_depth = 1,
}

local V2_DEFAULTS = {
	ring_start_color_r = 90, ring_start_color_g = 0, ring_start_color_b = 90, ring_start_color_a = 4,
	ring_speedup_color_r = 90, ring_speedup_color_g = 0, ring_speedup_color_b = 90, ring_speedup_color_a = 4,
	ring_projection_depth = 0.1,
}

-- The ring toggles, and why there is no longer a v2 -> v3 ring pass.
--
-- 1.3.0 shipped a v2 -> v3 pass that switched both rings off, because in game 1.12 they pictured
-- straight-line distance from the daemonhost and the game measured route distance only. Game 1.13.0
-- added straight-line distance to the rule (within 30m flat, on the daemonhost's floor, starts the
-- ritual; within 15m speeds it up), so the rings picture half of the real rule again and default on.
--
-- That leaves two kinds of existing install:
--   v3 (ran 1.3.0): the rings are off, most likely because that migration switched them off. Turned
--       back on below. "Still off" cannot tell "left off by the migration" from "switched off on
--       purpose afterwards", so a user who really does not want them has to switch them off again.
--       Logged, and the release notes say so.
--   v1 / v2 (never ran 1.3.0): the rings were never switched off by a migration, so whatever they are
--       set to is the user's own choice or the old default of on. Left alone. Running the old v3 pass
--       for them would switch rings off only for the v4 pass to switch them straight back on, logging
--       two contradicting lines, and would override a deliberate "off" as well.
local V3_RING_TOGGLES = {
	ring_start_enabled = false,
	ring_speedup_enabled = false,
}
local V4_RING_TOGGLES = {
	ring_start_enabled = true,
	ring_speedup_enabled = true,
}

local function migrate_settings()
	local from = mod:get("settings_version") or 1
	if from >= SETTINGS_VERSION then
		return
	end

	if from < 2 then
		local changed = 0
		for id, v1_value in pairs(V1_DEFAULTS) do
			if mod:get(id) == v1_value then
				mod:set(id, V2_DEFAULTS[id])
				changed = changed + 1
			end
		end
		if changed > 0 then
			mod:info("RitualDangerZones: updated " .. changed ..
				" ring setting(s) that were still on the v1.0.0 defaults. Customised values were kept.")
		end
	end

	-- Only installs that ran 1.3.0's ring-off migration. See the comment on V3_RING_TOGGLES.
	if from == 3 then
		local changed = 0
		for id, v3_value in pairs(V3_RING_TOGGLES) do
			if mod:get(id) == v3_value then
				mod:set(id, V4_RING_TOGGLES[id])
				changed = changed + 1
			end
		end
		if changed > 0 then
			mod:info("RitualDangerZones: the rings around the ritual are back on, because since the game's " ..
				"1.13.0 update a ritual also starts when anyone is within 30m of it on the same floor, " ..
				"and speeds up within 15m. The rings show exactly those two distances. Switch them off " ..
				"in Mod Options if you do not want them.")
		end
	end

	mod:set("settings_version", SETTINGS_VERSION)
end

migrate_settings()

-- Shared module registry so sub-modules can reach each other via mod:persistent_table.
local modules = mod:persistent_table("RitualDangerZones_modules")

local BASE = "RitualDangerZones/scripts/mods/RitualDangerZones/"
-- Detection must load first: ring_renderer + marker read modules.Detection at their own load time.
modules.Detection  = modules.Detection or mod:io_dofile(BASE .. "detection")
local Detection    = modules.Detection
-- Before path_model, which reads modules.NavGroups.
mod:io_dofile(BASE .. "navgroups")
local PathModel    = mod:io_dofile(BASE .. "path_model")
local RingRenderer = mod:io_dofile(BASE .. "ring_renderer")
local Timer        = mod:io_dofile(BASE .. "timer")
local Marker       = mod:io_dofile(BASE .. "marker")
local Warning      = mod:io_dofile(BASE .. "warning")
local TriggerLog   = mod:io_dofile(BASE .. "trigger_log")

-- We are "in gameplay" once the extension systems exist (mission running), not on the Mourningstar hub.
local function in_gameplay()
	if not (Managers.state and Managers.state.extension) then
		return false
	end
	local game_mode = Managers.state.game_mode
	if game_mode and game_mode.game_mode_name then
		local ok, name = pcall(game_mode.game_mode_name, game_mode)
		if ok and name == "hub" then
			return false
		end
	end
	return true
end

local function teardown_all()
	RingRenderer.teardown_all()
	Marker.teardown_all()
	Warning.teardown_all()
	Timer.teardown_all()
end

-- Teardown steps run under pcall, each on its own, so one that throws cannot stop the rest. The nav groups
-- matter most: carried into the next mission they would be handles over a nav world the game has
-- destroyed, and using them is a C access violation, which no pcall catches. A failure is logged once per
-- step and error, not on every frame. Taken from BossThresholds 0.1.0.
local teardown_errors = {}
local function guarded(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		local key = name .. "|" .. tostring(err)
		if not teardown_errors[key] then
			teardown_errors[key] = true
			mod:error("%s", mod.log_text(string.format("RDZ teardown step %s failed: %s", name, tostring(err))))
		end
	end
	return ok
end

-- Per-frame driver (DMF entry point). Throttled: the daemonhost moves slowly and the rings are
-- link_unit'd to it, so they follow at full framerate regardless of our refresh cadence. Running
-- the scan + re-style every frame was the mod's dominant CPU cost (measured 2.24 ms/frame active).
local REFRESH_INTERVAL = 0.2
local since_refresh = REFRESH_INTERVAL -- refresh on the first eligible frame

-- Whether this mission can have rituals. A client can tell from mission start (Detection.is_ritual_active:
-- the rituals circumstance loads its daemonhost spawner on every machine), so in every other mission the
-- nav-group build, progress tracking, the trigger log and the full enemy scan are skipped. Before 1.4.1
-- all of it ran in every mission, Expeditions included, holding engine handles for nothing. A daemonhost
-- showing up anyway in the witch-tag list, which costs almost nothing to read, switches everything on for
-- the rest of the mission. Re-asked each refresh until true; reset when leaving gameplay.
local ritual_mission = false

local function rituals_possible()
	if not ritual_mission and (Detection.is_ritual_active() or Detection.witch_daemonhost_present()) then
		ritual_mission = true
	end
	return ritual_mission
end

-- The phase of each ritual, for the site rings, from ground truth only: "full" once a wounded ritualist
-- or the measured fill shows full speed, "running" once the bar is live, else "idle".
local function ritual_phase(unit)
	if Warning.at_full_speed and Warning.at_full_speed(unit) then
		return "full"
	end
	if Timer.is_running and Timer.is_running(unit) then
		return "running"
	end
	return "idle"
end

mod.update = function(dt)
	if not mod:is_enabled() or not in_gameplay() then
		-- PathModel.teardown (progress and the nav groups) is deliberately NOT inside teardown_all: that
		-- also runs whenever no ritual is active, which is most ticks, and wiping player progress there
		-- would defeat the point of holding it. It goes first, so nothing that throws can keep the nav
		-- groups alive into the next mission. Normally the MainPathManager.destroy hook below has already
		-- freed them; this covers a mission that ends with the mod off, when DMF has its hooks disabled.
		guarded("path_model", PathModel.teardown)
		guarded("drawing", teardown_all)
		guarded("trigger_log", TriggerLog.teardown)
		guarded("ritualists", Detection.teardown_ritualists)
		since_refresh = REFRESH_INTERVAL
		ritual_mission = false
		return
	end

	since_refresh = since_refresh + (dt or 0)
	if since_refresh < REFRESH_INTERVAL then
		return
	end
	since_refresh = 0.0

	if not rituals_possible() then
		return
	end

	-- Sample player progress BEFORE the ritual check, so it keeps accruing while no ritual exists.
	-- If this only ran alongside a live ritual, the first sample after one appeared could land while
	-- somebody is inside a locked objective room and credit exactly the bad value it exists to reject.
	PathModel.track()
	-- Right after track(), so drift compares this refresh's numbers; before the scan, so it runs with no
	-- daemonhost alive too.
	TriggerLog.tick()

	-- Which rituals are up is read from the live daemonhost units, which are replicated to every client.
	-- What the spawner will do is server-only; only whether rituals are possible at all is readable, and
	-- that gate is above.
	local units = Detection.find_ritual_units()
	if #units == 0 then
		teardown_all()
		return
	end
	RingRenderer.sync(units, PathModel, ritual_phase)
	-- Marker.sync and Warning.sync both read Timer.update(unit); it is idempotent per tick (see
	-- timer.lua), so the two callers share one sample rather than double-sampling.
	Marker.sync(units, Timer)
	Warning.sync(units, Timer, PathModel)
	-- After Warning.sync, so a banner escalation logged this refresh is already on record.
	TriggerLog.update(units)
end

-- Boss-encounter lifecycle bounds each ritual's active window per unit
-- (ported hooks from RitualZones.lua:8153 / 8192). Breed-filtered to chaos_mutator_daemonhost.
mod:hook_safe(CLASS.HudElementBossHealth, "event_boss_encounter_start", function(_self, unit, _boss_extension)
	if not unit or not Unit.alive(unit) or not ScriptUnit.has_extension(unit, "unit_data_system") then
		return
	end
	local breed = ScriptUnit.extension(unit, "unit_data_system"):breed()
	if not breed or breed.name ~= "chaos_mutator_daemonhost" then
		return
	end
	Timer.on_encounter_start(unit)
	TriggerLog.on_trigger(unit)
end)

mod:hook_safe(CLASS.HudElementBossHealth, "event_boss_encounter_end", function(_self, unit, _boss_extension)
	TriggerLog.on_end(unit)
	Timer.on_encounter_end(unit)
	RingRenderer.teardown(unit)
	Marker.teardown(unit)
	Warning.teardown(unit)
end)

-- The game frees its own nav groups in MainPathManager.destroy, inside Managers.state:destroy() and before
-- the nav world is destroyed (mission_cleanup_utilities.lua). Ours are freed at the same moment. Until
-- 1.4.0-test9 they were freed on the next update, after the nav world was gone, which risks the access
-- violation above; nothing was seen, but it is not a risk to keep. The manager exists on clients too.
-- An expedition also destroys it at every location change, mid-gameplay, so everything taken from the
-- old path goes with it: progress, the ritual's place on the route and the nav groups (PathModel.teardown).
-- hook_require can call back more than once, so each class table is hooked once.
local main_path_hooked = setmetatable({}, { __mode = "k" })
mod:hook_require("scripts/managers/main_path/main_path_manager", function(MainPathManager)
	if main_path_hooked[MainPathManager] then
		return
	end
	main_path_hooked[MainPathManager] = true
	mod:hook_safe(MainPathManager, "destroy", function()
		guarded("main_path_destroy", PathModel.teardown)
	end)
end)

-- Tear down cleanly when settings change or the mod is toggled off.
mod.on_setting_changed = function()
	if not mod:is_enabled() then
		teardown_all()
	end
end

mod.on_unload = function()
	-- Frees the nav groups, engine objects the garbage collector never frees. First, as above.
	guarded("unload_path_model", PathModel.teardown)
	guarded("unload_drawing", teardown_all)
end

mod.on_disabled = function()
	teardown_all()
end

-- Diagnostic dump. This project has no Lua test harness, so this command is how the path numbers
-- get checked against reality: run it in a mission standing at a known spot and confirm the wire
-- distances bracket the ritual and that ahead_distance tracks the furthest teammate.
-- Registration is pcall'd so an API drift in mod:command cannot abort the rest of this file.
pcall(function()
	-- Report through both channels. Both reach the console log (echo as [ECHO], info as [INFO]) in
	-- %APPDATA%/Fatshark/Darktide/console_logs, so a run can be read after the fact rather than
	-- transcribed from chat. echo puts it on screen for the player at the same time.
	--
	-- The line goes in as an ARGUMENT, never as the first parameter. DMF runs string.format on the
	-- first parameter (dmf/modules/core/logging.lua, safe_format), so a percent sign in a finished line
	-- either drops the line with "invalid option '%' to 'format'" or, by DMF's own comment there,
	-- crashes the game. The trigger log lost every line with a percent in it to this. And the line
	-- itself must hold no percent sign either: see mod.log_text.
	local function report(line)
		line = mod.log_text(line)
		mod:echo("%s", line)
		mod:info("%s", line)
	end

	-- Phase timer. The mod's whole CPU cost lands in mod.update (a mod-performance monitor that loads
	-- after us cannot see our hooks at all, only this), and the update does four separable things, so
	-- one "the mod costs X" number cannot say which one to fix. Each phase is timed over many calls
	-- because os.clock resolves to 1 ms: a 0.05 ms phase still reads accurately across 200 of them.
	--
	-- Only read-only phases are timed. The sync calls spawn and destroy decals and world markers, so
	-- running them 200 times to get a number would be its own bug.
	local PERF_REPEATS = 200

	-- rawget on _G is the only way to ask whether the sandbox exposed a clock at all. Indexing it
	-- directly errors when it is absent, which is exactly the case this has to survive.
	-- selene: allow(global_usage)
	local function perf_clock()
		local mods_global = rawget(_G, "Mods")
		local os_lib = (mods_global and mods_global.lua and mods_global.lua.os) or rawget(_G, "os")
		return os_lib and os_lib.clock
	end

	mod:command("rdz_perf", "RitualDangerZones: time each phase of the update loop", function()
		if not in_gameplay() then
			report("RDZ perf: not in a mission. Run this while a mission is running.")
			return
		end
		local clock = perf_clock()
		if type(clock) ~= "function" then
			report("RDZ perf: os.clock is unavailable, cannot time.")
			return
		end

		local function bench(label, fn)
			pcall(fn) -- warm any lazy require so the first sample is not charged for it
			local t0 = clock()
			for _ = 1, PERF_REPEATS do
				pcall(fn)
			end
			local ms = (clock() - t0) * 1000 / PERF_REPEATS
			report(string.format("RDZ perf  %-18s %8.4f ms/call", label, ms))
			return ms
		end

		local tagged, enemies = Detection.scan_sizes()
		report(string.format(
			"RDZ perf  scan sizes: witch-tagged=%d  all-enemies=%d  (the full scan runs whenever tagged=0)",
			tagged, enemies))

		local total = 0
		total = total + bench("in_gameplay", in_gameplay)
		total = total + bench("PathModel.track", PathModel.track)
		total = total + bench("find_ritual_units", Detection.find_ritual_units)

		local units = Detection.find_ritual_units()
		report(string.format("RDZ perf  ritual units: %d", #units))
		if #units > 0 then
			total = total + bench("PathModel.wires", function()
				PathModel.wires(units[1])
			end)
		end

		report(string.format("RDZ perf  TOTAL %.4f ms per refresh, refresh runs every %.1fs", total, REFRESH_INTERVAL))
		report("RDZ perf  a per-frame monitor divides that across every frame in the interval, so it reads ~12x smaller")
	end)

	mod:command("rdz_path", "RitualDangerZones: dump main-path tripwire diagnostics", function()
		report("RDZ path available: " .. tostring(PathModel.available()) ..
			"  safe_zone: " .. tostring(PathModel.in_safe_zone()) ..
			"  (safe_zone true = the game will not tick any ritual yet)")
		-- groups = the server's own method (nav groups); nearest = the fallback, with the reason.
		local method, why = PathModel.progress_method()
		local nav = PathModel.nav_groups_status() or {}
		report(string.format("RDZ progress method: %s%s  groups=%s build_ms=%s layers=%s",
			method, why and (" (" .. why .. ")") or "", tostring(nav.groups),
			nav.build_ms and string.format("%.1f", nav.build_ms) or "nil", tostring(nav.layers)))
		local ahead = PathModel.ahead_distance()
		local local_distance = PathModel.local_distance()
		local local_offset = PathModel.local_offset()
		report("RDZ ahead distance: " .. tostring(ahead) ..
			"  server: " .. tostring(PathModel.server_ahead()) .. "  (server is readable in solo play only)")
		local units = Detection.find_ritual_units()
		report("RDZ ritual units: " .. tostring(#units))
		for i = 1, #units do
			local unit = units[i]
			local position = Detection.get_unit_position(unit)
			-- D is the game 1.13.0 placement (nav-mesh snap, then height-aware projection). old3d is the
			-- 1.12 nearest point in 3D, kept beside it so a map where the two disagree is easy to spot:
			-- that gap is exactly how far 1.3.0's tripwires were off on that ritual.
			local monster_distance = PathModel.ritual_distance(unit)
			local old_distance = position and PathModel.travel_distance(position)
			local near = PathModel.proximity(unit)
			local far_offset, close_offset = PathModel.offsets()
			local wires = PathModel.wires(unit)
			-- The proximity half of the check, reported whether or not the path half has data. near is
			-- the flat distance from the nearest non-hogtied player on the ritual's floor, or nil.
			report(string.format("RDZ ritual %d: near=%s -> %s  (proximity: ticks within %s, speeds up within %s)",
				i, near and string.format("%.1f", near) or "nobody on its floor",
				(near and close_offset and near <= close_offset and "SPEEDING")
					or (near and far_offset and near <= far_offset and "TICKING") or "not in range",
				tostring(far_offset), tostring(close_offset)))
			if wires and monster_distance and ahead then
				local tw = RingRenderer.tripwire_state(unit)
				report(string.format(
					"RDZ ritual %d: D=%.1f (old3d=%s) far_wire=%.1f close_wire=%.1f ahead=%.1f -> %s",
					i, monster_distance, old_distance and string.format("%.1f", old_distance) or "nil",
					wires.far, wires.close, ahead,
					(ahead > wires.close and "SPEEDING") or (ahead > wires.far and "TICKING") or "not tripped"))
				-- "drawn" means a live decal exists, so a wire you cannot see on the floor is a
				-- rendering problem: raise Tripwire projection depth in Mod Options. "latched" means
				-- it was crossed and is deliberately gone. "missing" means the spawn failed.
				report(string.format("RDZ ritual %d: tripwire far=%s close=%s",
					i, tw.far, tw.close))
				-- Why the banner says what it says, and whether the local player's own projection has
				-- run ahead of where they actually walked. If my_proj is up near D while you are still
				-- behind both wires on foot, nearest-point projection is the problem, not the stages.
				local w = Warning.debug(unit, PathModel, Timer)
				report(string.format("RDZ ritual %d: banner=%s from=%s (geometry=%s progressed=%s) my_proj=%s",
					i, w.shown, w.source, w.geometric, tostring(w.progressed),
					local_distance and string.format("%.1f", local_distance) or "nil"))
				-- off = how far you are from your own path projection. Large means you are off the
				-- route (a side room), so that projection is not progress and track() ignores it.
				report(string.format("RDZ ritual %d: my_off=%s (ignored above 20)",
					i, local_offset and string.format("%.1f", local_offset) or "nil"))
				-- Probe: the game snaps the daemonhost onto the nav mesh before projecting it, we do
				-- not. A non-zero delta here is a real error in D, and both wires move with D. A
				-- reason instead of a number means the snap is not reachable on a client and there is
				-- nothing to fix.
				local snapped, delta, reason = PathModel.nav_snapped_distance(unit)
				report(string.format("RDZ ritual %d: nav_snap D=%s delta=%s%s",
					i,
					snapped and string.format("%.1f", snapped) or "nil",
					delta and string.format("%+.1f", delta) or "nil",
					reason and ("  (" .. reason .. ")") or ""))
				-- Probe: the two gates that abort the ritual check outright. Values mean reachable.
				local gates = Detection.probe_gates(unit)
				report(string.format("RDZ ritual %d: perception_disabled=%s untargetable=%s (probed %s)",
					i, gates.perception_disabled, gates.untargetable, gates.probed_unit))
			else
				report(string.format("RDZ ritual %d: no path data (D=%s wires=%s)",
					i, tostring(monster_distance), tostring(wires ~= nil)))
			end
		end
	end)
end)

mod:info("RitualDangerZones loaded.")
