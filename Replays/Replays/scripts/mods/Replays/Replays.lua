local mod = get_mod("Replays")

mod.version = "0.9.0"

mod.rec = mod.rec or {}

local BASE = "Replays/scripts/mods/Replays/"

mod.rec.const = mod:io_dofile(BASE .. "rec_const")
mod.rec.buffer = mod:io_dofile(BASE .. "rec_buffer")
mod.rec.fs = mod:io_dofile(BASE .. "rec_fs")
mod.rec.serialize = mod:io_dofile(BASE .. "rec_serialize")
mod.rec.debug = mod:io_dofile(BASE .. "rec_debug")

local C = mod.rec.const
local FS = mod.rec.fs

mod.rec.ready = mod.rec.buffer ~= nil and FS.available

if mod.rec.ready then
	mod.rec.writer = mod:io_dofile(BASE .. "rec_writer")
	mod.rec.reader = mod:io_dofile(BASE .. "rec_reader")
	mod.rec.capture = mod:io_dofile(BASE .. "rec_capture")
	mod.rec.hooks = mod:io_dofile(BASE .. "rec_hooks")
	mod.rec.recorder = mod:io_dofile(BASE .. "rec_recorder")
	mod.rec.puppets = mod:io_dofile(BASE .. "rec_puppets")
	mod.rec.hudlink = mod:io_dofile(BASE .. "rec_hudlink")
	mod.rec.spectate = mod:io_dofile(BASE .. "rec_spectate")
	mod.rec.world = mod:io_dofile(BASE .. "rec_world")
	mod.rec.levelstate = mod:io_dofile(BASE .. "rec_levelstate")
	mod.rec.playback = mod:io_dofile(BASE .. "rec_playback")
	mod.rec.ui = mod:io_dofile(BASE .. "rec_ui")
	mod.rec.menu = mod:io_dofile(BASE .. "rec_menu")
	mod:add_require_path(BASE .. "rec_menu_element")
	mod.rec.browser = mod:io_dofile(BASE .. "rec_browser")
	mod:add_require_path(BASE .. "rec_browser_view")
	mod.rec.compat = mod:io_dofile(BASE .. "rec_compat")
end

local REC = mod.rec.recorder
local PLAY = mod.rec.playback
local UI = mod.rec.ui
local MENU = mod.rec.menu

local settings = {}
local pending_autostart = false
local manual_stop = false
local manual_start = false
local autostart_attempts = 0
local intro_waited = 0
local in_gameplay = false

local NON_MISSION_MODES = {
	hub = true,
	prologue_hub = true,
	training_grounds = true,
	shooting_range = true,
}

local function default_dir()
	local base = FS.appdata_dir()

	if not base then
		return nil
	end

	return base .. "/" .. C.DEMO_DIR_NAME
end

local FIXED_SETTINGS = {
	record_sound = true,
	record_vfx = true,
	record_events = true,
	record_projectiles = true,
	record_props = true,
	record_anim_vars = true,
	keyframe_period = 2,
	playback_sound = true,
	playback_vfx = true,
	playback_level = true,
	play_mission_intro = false,
	playback_killfeed = true,
	anim_state_channel = true,
	playback_tags = true,
	playback_outlines = true,
	playback_pickups = true,
	playback_corpses = true,
	playback_gibs = true,
	playback_props = true,
	spectate_as_recorded = true,
	spectate_mouse = true,
	spectate_bodies = true,
	auto_delete_below = 300,
}

local function refresh_settings()
	for key, value in pairs(FIXED_SETTINGS) do
		settings[key] = value
	end

	settings.auto_record = mod:get("auto_record")
	settings.notify_record = mod:get("notify_record")
	settings.auto_delete = mod:get("auto_delete") == true
	settings.player_outlines = mod:get("player_outlines") == true
	settings.toggle_hud = mod:get("toggle_hud") ~= false
	settings.playback_menu = mod:get("playback_menu") ~= false
	settings.max_folder_mb = mod.rec.browser and mod.rec.browser.folder_cap_mb(mod:get("max_folder_size")) or 0

	local dir = mod:get("demo_dir")

	if type(dir) ~= "string" or dir == "" then
		dir = default_dir()
	else
		dir = FS.normalize(dir)
	end

	settings.dir = dir

	if REC then
		REC.configure({
			dir = dir,
			record_sound = settings.record_sound,
			record_vfx = settings.record_vfx,
			record_events = settings.record_events,
			record_projectiles = settings.record_projectiles,
			record_props = settings.record_props,
			record_anim_vars = settings.record_anim_vars,
			keyframe_period = settings.keyframe_period,
		})
	end

	if PLAY then
		PLAY.configure(settings)
	end
end

mod.settings = settings

mod.is_playback_active = function()
	if not PLAY then
		return false
	end

	return PLAY.is_active()
end

mod.is_recording = function()
	return REC ~= nil and REC.active == true
end

local function notify(msg)
	if settings.notify_record ~= false then
		mod:notify(msg)
	end
end

local function game_mode_name()
	local state = Managers.state

	if not state or not state.game_mode then
		return nil
	end

	return state.game_mode:game_mode_name()
end

local function is_recordable_mission()
	local name = game_mode_name()

	if not name then
		return false
	end

	return not NON_MISSION_MODES[name]
end

local function auto_record_filtered()
	return REC ~= nil and REC.filter_disabled(REC.current_difficulty_filter_key())
end

mod.auto_record_filtered = auto_record_filtered

local function recording_saved(ok, path, size, seconds)
	if ok and settings.auto_delete and (seconds or 0) < settings.auto_delete_below then
		local name = REC.filename or path

		FS.remove(path)

		if not FS.exists(path) then
			REC.index_remove(REC.filename)
			notify(string.format("Recording discarded (under 5 minutes): %s (%d:%02d)", tostring(name), math.floor((seconds or 0) / 60), math.floor((seconds or 0) % 60)))

			return
		end
	end

	if ok then
		local mb = size and (size / 1048576) or 0

		notify(string.format("Recording saved: %s (%.1f s, %.1f MB)", tostring(REC.filename or path), seconds or 0, mb))

		mod.trim_replays_folder(REC.filename)
	end
end

mod.trim_replays_folder = function(newest)
	local browser = mod.rec.browser
	local cap = settings.max_folder_mb or 0

	if not browser or cap <= 0 or not settings.dir then
		return 0
	end

	local keep = {}

	if type(newest) == "string" then
		keep[newest] = true
	end

	local removed = browser.enforce_folder_cap(settings.dir, cap, keep)

	for i = 1, #removed do
		REC.index_remove(removed[i])
	end

	if #removed > 0 then
		notify(string.format("Replays folder over %d MB: deleted %d old replay%s", cap, #removed, #removed == 1 and "" or "s"))
	end

	return #removed
end

local function stop_recording(reason)
	if not REC then
		return
	end

	if REC.held then
		return recording_saved(REC.finish_held(nil))
	end

	if not REC.active then
		return
	end

	return recording_saved(REC.stop(reason))
end

local function hold_recording(reason)
	if REC and REC.active then
		REC.stop(reason, true)
	end
end

local function release_recording(outcome)
	if REC and REC.held then
		recording_saved(REC.finish_held(outcome))
	end
end

mod.stop_recording = stop_recording

local function start_recording(reason)
	if not mod.rec.ready then
		mod:echo("Replays: file access unavailable, cannot record.")

		return false
	end

	if PLAY and PLAY.is_active() then
		return false
	end

	local ok, result = REC.start(reason)

	if ok then
		notify("Recording started: " .. tostring(result))
	elseif reason == "manual" then
		mod:echo("Replays: cannot start recording (" .. tostring(result) .. ")")
	end

	return ok
end

mod.start_recording = start_recording

mod.toggle_record = function()
	if not mod.rec.ready then
		mod:echo("Replays: file access unavailable.")

		return
	end

	if REC.active or REC.held then
		manual_stop = true

		stop_recording("manual")
	else
		manual_stop = false
		pending_autostart = false

		if in_gameplay then
			manual_start = true
		else
			start_recording("manual")
		end
	end
end

local function replay_keys_ready()
	return PLAY ~= nil and PLAY.keys_ready()
end

mod.playback_toggle_pause = function()
	if replay_keys_ready() then
		PLAY.toggle_pause()
	end
end

mod.playback_speed_up = function()
	if replay_keys_ready() then
		mod:notify(string.format("Speed %sx", tostring(PLAY.step_speed(1))))
	end
end

mod.playback_speed_down = function()
	if replay_keys_ready() then
		mod:notify(string.format("Speed %sx", tostring(PLAY.step_speed(-1))))
	end
end

mod.playback_forward_10 = function()
	if replay_keys_ready() then
		PLAY.skip(PLAY.key_down("sprinting") == 1 and 60 or 10)
	end
end

mod.playback_forward_60 = function()
	if replay_keys_ready() then
		PLAY.skip(60)
	end
end

mod.playback_back_10 = function()
	if replay_keys_ready() then
		PLAY.skip(PLAY.key_down("sprinting") == 1 and -60 or -10)
	end
end

mod.playback_back_60 = function()
	if replay_keys_ready() then
		PLAY.skip(-60)
	end
end

mod.playback_previous_player = function()
	if replay_keys_ready() then
		PLAY.cycle_pov(-1)
	end
end

mod.playback_next_player = function()
	if replay_keys_ready() then
		PLAY.cycle_pov(1)
	end
end

mod.flip_outlines = function()
	local on = mod:get("player_outlines") ~= true

	mod:set("player_outlines", on, true)

	return on
end

mod.playback_toggle_outlines = function()
	if not replay_keys_ready() then
		return
	end

	local on = mod.flip_outlines()

	mod:notify(on and "Outlines on" or "Outlines off")
end

mod.playback_toggle_free_cam = function()
	if not replay_keys_ready() then
		return
	end

	if MENU and PLAY.pov_mode ~= "free" then
		MENU.close_with_notice()
	end

	PLAY.toggle_free_cam()
end

mod.playback_toggle_third_person = function()
	if replay_keys_ready() then
		PLAY.cycle_view_style()
	end
end

mod.playback_free_cam_up = function(held)
	if PLAY then
		PLAY.set_free_cam_lift("up", held == true)
	end
end

mod.playback_free_cam_down = function(held)
	if PLAY then
		PLAY.set_free_cam_lift("down", held == true)
	end
end

mod.playback_toggle_hud = function()
	if UI and replay_keys_ready() then
		UI.toggle_hud()
	end
end

mod.playback_toggle_menu = function()
	if MENU and replay_keys_ready() then
		MENU.toggle()
	end
end

mod.BROWSER_VIEW = "replays_browser_view"
mod.BROWSER_MODES = {
	hub = true,
	prologue_hub = true,
	shooting_range = true,
	training_grounds = true,
}

mod.BROWSER_PACKAGES = {
	"packages/ui/views/mission_board_view/mission_board_view",
	"packages/ui/views/group_finder_view/group_finder_view",
}

mod.pin_browser_packages = function()
	local packages = Managers.package
	local pins = mod:persistent_table("replays_browser_pins")
	local held = 0

	if not packages then
		return held
	end

	for i = 1, #mod.BROWSER_PACKAGES do
		local name = mod.BROWSER_PACKAGES[i]

		if pins[name] == nil then
			pins[name] = packages:load(name, "Replays", nil)
		end

		if pins[name] ~= nil then
			held = held + 1
		end
	end

	return held
end

mod.toggle_browser = function()
	local ui = Managers.ui

	if not ui or not mod.rec.browser then
		return
	end

	if ui:view_active(mod.BROWSER_VIEW) then
		ui:close_view(mod.BROWSER_VIEW)

		return
	end

	if ui:chat_using_input() or (PLAY and PLAY.state ~= "idle") then
		return
	end

	if not mod.in_main_menu and not mod.BROWSER_MODES[game_mode_name()] then
		mod:notify(mod:localize("browser_not_here"))

		return
	end

	mod.pin_browser_packages()
	ui:open_view(mod.BROWSER_VIEW, nil, nil, nil, nil, {})
end

do
	local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
	local WwiseGameSyncSettings = require("scripts/settings/wwise_game_sync/wwise_game_sync_settings")

	mod:register_view({
		view_name = mod.BROWSER_VIEW,
		view_settings = {
			init_view_function = function()
				return true
			end,
			class = "ReplaysBrowserView",
			path = BASE .. "rec_browser_view",
			package = mod.BROWSER_PACKAGES,
			levels = {
				"content/levels/ui/mission_board_player_journey/mission_board_player_journey",
			},
			disable_game_world = true,
			state_bound = true,
			load_in_hub = true,
			use_transition_ui = true,
			enter_sound_events = {
				UISoundEvents.mission_board_enter,
			},
			exit_sound_events = {
				UISoundEvents.mission_board_exit,
			},
			wwise_states = {
				options = WwiseGameSyncSettings.state_groups.options.ingame_menu,
			},
		},
		view_transitions = {},
		view_options = {
			close_all = false,
			close_previous = false,
		},
	})
end

mod.on_all_mods_loaded = function()
	refresh_settings()

	if REC then
		REC.retire_filter_options()
		REC.filter_show_choice()
	end

	if mod.rec.ready then
		mod.rec.hooks.set_recorder(REC)
		mod.rec.hooks.install_dmf_hooks()
	end

	if PLAY and PLAY.restore_profile then
		PLAY.restore_profile()
	end

	if PLAY and PLAY.install_uptime_guard then
		PLAY.install_uptime_guard()
	end

	if PLAY and PLAY.install_crit_guard then
		PLAY.install_crit_guard()
	end

	if mod.rec.spectate and mod.rec.spectate.install_delete_hook then
		mod.rec.spectate.install_delete_hook()
	end

	if UI then
		UI.install()
		UI.install_hub_hotkeys()
	end

	if mod.rec.compat then
		mod.rec.compat.install()
		mod.rec.compat.on_all_mods_loaded()
	end
end

mod.on_setting_changed = function(setting_id)
	if REC then
		REC.filter_setting_changed(setting_id)
	end

	if setting_id == "max_folder_size" and mod.rec.browser then
		local typed = mod:get("max_folder_size")
		local shown = mod.rec.browser.folder_cap_text(typed)

		if typed ~= shown then
			mod:set("max_folder_size", shown, false)
		end
	end

	refresh_settings()
end

mod.on_enabled = function()
	refresh_settings()

	if PLAY then
		PLAY.set_replay_hooks(PLAY.is_active())
	end
end

mod.on_disabled = function()
	if REC and (REC.active or REC.held) then
		stop_recording("mod_disabled")
	end

	if PLAY and PLAY.is_active() then
		PLAY.stop("mod_disabled")
	end
end

if mod.rec.hudlink and mod.rec.hudlink.claim_panel_slots then
	mod.rec.hudlink.claim_panel_slots(mod.rec.hudlink.minimum_panel_slots)
end

mod:info("Replays %s loaded (capture %d)", tostring(mod.version), C.CAPTURE_VERSION)

mod.in_main_menu = false

mod.on_game_state_changed = function(status, state_name)
	if state_name == "StateMainMenu" then
		mod.in_main_menu = status == "enter"
	end

	if state_name ~= "GameplayStateRun" then
		return
	end

	if status == "enter" then
		in_gameplay = true
		manual_stop = false
		manual_start = false
		autostart_attempts = 0
		intro_waited = 0

		mod.rec.hooks.set_recorder(REC)
		mod.rec.hooks.arm()

		if PLAY then
			PLAY.on_gameplay_enter()
		end

		pending_autostart = settings.auto_record ~= false and not (PLAY and PLAY.is_active())

		if REC then
			REC.preroll_arm(not (PLAY and PLAY.is_active()))
		end
	elseif status == "exit" then
		in_gameplay = false
		pending_autostart = false
		manual_start = false

		if REC then
			REC.preroll_arm(false)
		end

		stop_recording("state_exit")

		if PLAY then
			PLAY.on_gameplay_exit()
		end

		mod.rec.hooks.disarm()
	end
end

if mod.rec.ready then
	mod:hook_safe(CLASS.GameplayStateRun, "post_update", function(self, main_dt, main_t)
		if REC.active then
			if REC.outro_started() then
				hold_recording("outro_" .. REC.outro_outcome())
			else
				REC.update(main_dt)
			end
		elseif manual_start then
			manual_start = false

			start_recording("manual")
		elseif pending_autostart and not manual_stop and REC.intro_pending(intro_waited) then
			intro_waited = intro_waited + (main_dt or 0)
		elseif pending_autostart and not manual_stop then
			autostart_attempts = autostart_attempts + 1

			if autostart_attempts > 900 then
				pending_autostart = false
			elseif is_recordable_mission() and not (PLAY and PLAY.is_active()) then
				if auto_record_filtered() or start_recording("auto") then
					pending_autostart = false
				end
			end
		end

		if PLAY and PLAY.is_active() then
			PLAY.update(main_dt, main_t)
		end
	end)

	mod:hook(CLASS.GameModeManager, "_set_end_conditions_met", function(func, self, outcome, ...)
		if PLAY and PLAY.is_suppressing and PLAY.is_suppressing() then
			return
		end

		if REC.held then
			release_recording(outcome)
		elseif REC.active then
			stop_recording("mission_end_" .. tostring(outcome))
		end

		pending_autostart = false

		return func(self, outcome, ...)
	end)

	mod:hook(CLASS.CinematicSceneSystem, "play_cutscene", function(func, self, cinematic_name, ...)
		if PLAY and PLAY.is_suppressing and PLAY.is_suppressing()
			and (cinematic_name == "outro_win" or cinematic_name == "outro_fail") then
			return
		end

		if REC.held and (cinematic_name == "outro_win" or cinematic_name == "outro_fail") then
			release_recording(cinematic_name == "outro_win" and "won" or "lost")
		elseif REC.active and (cinematic_name == "outro_win" or cinematic_name == "outro_fail") then
			stop_recording(cinematic_name == "outro_win" and "outro_won" or "outro_lost")
		end

		return func(self, cinematic_name, ...)
	end)
end

local function list_demos()
	local dir = settings.dir

	if not dir then
		return {}
	end

	local index = REC and REC.index_read() or { entries = {} }
	local seen = {}
	local out = {}

	for i = 1, #index.entries do
		local e = index.entries[i]

		if e.file and not seen[e.file] and FS.exists(FS.join(dir, e.file)) then
			seen[e.file] = true
			out[#out + 1] = e
		end
	end

	local files = FS.list(dir, C.DEMO_EXT)

	for i = 1, #files do
		local name = files[i].name

		if not seen[name] then
			seen[name] = true
			out[#out + 1] = { file = name, size = files[i].size }
		end
	end

	table.sort(out, function(a, b)
		return string.lower(tostring(a.file)) > string.lower(tostring(b.file))
	end)

	return out
end

mod.list_demos = list_demos

local function resolve_demo(arg)
	local demos = list_demos()

	if not arg or arg == "" then
		return demos[1], demos
	end

	local n = tonumber(arg)

	if n and demos[n] then
		return demos[n], demos
	end

	local lowered = string.lower(arg)

	for i = 1, #demos do
		local file = string.lower(demos[i].file or "")

		if file == lowered or file == lowered .. "." .. C.DEMO_EXT or string.find(file, lowered, 1, true) then
			return demos[i], demos
		end
	end

	return nil, demos
end

mod.resolve_demo = resolve_demo

mod:command("rec", "Replays: start or stop recording", function(sub)
	if not mod.rec.ready then
		mod:echo("Replays: file access unavailable (LuaJIT FFI or io missing).")

		return
	end

	if sub == "status" then
		local status = REC.status()

		if not status then
			mod:echo("Replays: not recording.")
		else
			mod:echo(string.format("Replays: %s - %.1f s, %d entities, %.2f MB", tostring(status.filename), status.seconds, status.entities, status.bytes / 1048576))

			if status.error then
				mod:echo("Replays: last write error: " .. tostring(status.error))
			end
		end

		return
	end

	if sub == "dir" then
		mod:echo("Replays folder: " .. tostring(settings.dir))

		return
	end

	if PLAY and PLAY.is_active() then
		mod:echo("Replays: cannot record during playback.")

		return
	end

	mod.toggle_record()
end)

mod:command("recs", "Replays: list recordings", function()
	local demos = list_demos()

	if #demos == 0 then
		mod:echo("Replays: no recordings in " .. tostring(settings.dir))

		return
	end

	mod:echo(string.format("Replays: %d recording(s)", #demos))

	for i = 1, math.min(#demos, 15) do
		local e = demos[i]
		local mb = (e.size or 0) / 1048576
		local extra = ""

		if e.mission_name then
			extra = string.format(" - %s", tostring(e.mission_name))
		end

		if e.duration_s then
			extra = extra .. string.format(" - %.0f s", e.duration_s)
		end

		mod:echo(string.format("%d. %s%s (%.1f MB)", i, tostring(e.file), extra, mb))
	end

	if #demos > 15 then
		mod:echo(string.format("... and %d more", #demos - 15))
	end
end)

mod:command("pov", "Replays: cycle the point of view - your eyes, each teammate, free camera", function()
	if not PLAY or PLAY.state ~= "playing" then
		mod:echo("Replays: nothing is playing.")

		return
	end

	PLAY.next_pov()
	mod:echo("Replays: " .. tostring(PLAY.pov_description and PLAY.pov_description() or PLAY.pov_mode))
end)

mod:command("play", "Replays: play a recording", function(arg)
	if not mod.rec.ready then
		mod:echo("Replays: file access unavailable.")

		return
	end

	if arg == "stop" then
		PLAY.stop("command")

		return
	end

	local entry = resolve_demo(arg)

	if not entry then
		mod:echo("Replays: no matching recording. Use /recs to list.")

		return
	end

	PLAY.request(FS.join(settings.dir, entry.file), entry.file)
end)

mod.update = function(dt)
	local pending = mod.pending_play

	if pending then
		local ui = Managers.ui
		local open = ui and (ui:view_active(mod.BROWSER_VIEW) or ui:is_view_closing(mod.BROWSER_VIEW))

		pending.frames = open and 0 or pending.frames + 1

		if pending.frames >= 10 then
			mod.pending_play = nil
			if PLAY then
				PLAY.request(pending.path, pending.file)
			end
		end
	end

	if PLAY then
		PLAY.tick_outside_gameplay(dt)
	end

	if UI then
		UI.tick(dt)
	end

	if MENU then
		MENU.tick(dt)
	end
end
