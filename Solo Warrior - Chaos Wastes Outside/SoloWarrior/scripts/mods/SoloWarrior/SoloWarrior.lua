local mod = get_mod("SoloWarrior")

-- Keep routine mod logs out of player console files unless Debug Mode is enabled.
-- Preserve errors so real failures remain diagnosable for players and maintainers.
if not mod._solo_warrior_log_filter then
	local original_info = mod.info
	local original_warning = mod.warning
	local filter = {
		info = original_info,
		warning = original_warning,
	}
	mod._solo_warrior_log_filter = filter
	local function debug_logging_enabled(self)
		if type(self.get) ~= "function" then return false end
		local ok, enabled = pcall(self.get, self, "show_progress_debug")
		return ok and enabled == true
	end
	if type(original_info) == "function" then
		mod.info = function(self, ...)
			if debug_logging_enabled(self) then return filter.info(self, ...) end
		end
	end
	if type(original_warning) == "function" then
		mod.warning = function(self, ...)
			if debug_logging_enabled(self) then return filter.warning(self, ...) end
		end
	end
end

local Director = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/director")
mod._director = Director
mod._scab_grenadier_breed = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_bomber")
mod._dreg_grenadier_breed = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_dreg_grenadier")
mod._custom_enemy_variants = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_enemy_variants")
mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_minion_visual_loadout")
mod._elite_burster_breed = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_fire_burster")
mod._destructor_breed = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_destructor")
mod._elite_sniper_breed = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_elite_sniper")
mod._incinerator_breed = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/custom_incinerator")
local RealmsIntegration = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/realms_integration")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local MENU_VIEW = "solo_warrior_mission_menu"
local MENU_PATH = "SoloWarrior/scripts/mods/SoloWarrior/mission_menu_view"
local HOUND_ESCAPE_HUD_PATH = "SoloWarrior/scripts/mods/SoloWarrior/hound_escape_hud"

-- Use explicit Solo Warrior session/run markers: ordinary Solo Play can also
-- own a stock engine connection and must retain solo-only mechanics.
mod._is_multiplayer_session_active = function()
	return mod._solo_warrior_multiplayer_active == true
		or mod._solo_warrior_multiplayer_run_active == true
		or RealmsIntegration.is_active()
end
mod._solo_only_mechanics_active = function()
	return Director.solo_only_mechanics_active() == true
end

-- Add-on extension points. The base campaign remains authoritative; optional
-- mods can contribute campaign nodes and their own launch behavior.
mod._campaign_extensions = mod._campaign_extensions or {}
mod._campaign_launch_handlers = mod._campaign_launch_handlers or {}
mod._campaign_launch_result_handlers = mod._campaign_launch_result_handlers or {}
mod._menu_mode_launch_handlers = mod._menu_mode_launch_handlers or {}
mod.register_campaign_extension = function(id, extension)
	if type(id) ~= "string" or id == "" or type(extension) ~= "table" or type(extension.nodes) ~= "table" then return false end
	mod._campaign_extensions[id] = extension
	if mod._campaign_api and type(mod._campaign_api.register_extension) == "function" then
		mod._campaign_api.register_extension(id, extension)
	end
	return true
end
mod.register_campaign_launch_handler = function(id, handler)
	if type(id) ~= "string" or type(handler) ~= "function" then return false end
	mod._campaign_launch_handlers[id] = handler
	return true
end
mod.register_campaign_launch_result_handler = function(id, handler)
	if type(id) ~= "string" or type(handler) ~= "function" then return false end
	mod._campaign_launch_result_handlers[id] = handler
	return true
end
mod.register_menu_mode_launch_handler = function(id, handler)
	if type(id) ~= "string" or type(handler) ~= "function" then return false end
	mod._menu_mode_launch_handlers[id] = handler
	return true
end

-- Keep Expedition features in their own module while loading them as part of
-- the Solo Warrior mod. The base campaign and lifecycle remain authoritative.
mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/init")

mod._cwo_abort_launch = function(reason)
	if mod._cwo_on_launch_cancelled then mod._cwo_on_launch_cancelled(reason) end
	if RealmsIntegration.role() == "host" then RealmsIntegration.clear_run_context() end
	Director.restore_bot_restrictions()
	Director.reset()
	mod._chaos_wastes_outside_launch_pending = nil
	mod._solo_warrior_launch_pending = nil
end

mod:add_require_path(HOUND_ESCAPE_HUD_PATH)
mod:register_hud_element({
	class_name = "SoloWarriorHoundEscapeHud",
	filename = HOUND_ESCAPE_HUD_PATH,
	use_hud_scale = true,
	visibility_groups = { "alive", "dead", "disabled" },
})

mod:add_require_path(MENU_PATH)
mod:register_view({
	view_name = MENU_VIEW,
	view_settings = {
		init_view_function = function() return true end,
		class = "SoloWarriorMissionMenuView",
		disable_game_world = false,
		display_name = "Solo Warrior",
		game_world_blur = 1.1,
		enter_sound_events = { UISoundEvents.system_menu_enter },
		exit_sound_events = { UISoundEvents.system_menu_exit },
		load_always = true,
		load_in_hub = true,
		package = {
			"packages/ui/views/inventory_view/inventory_view",
			"packages/ui/views/mission_board_view/mission_board_view",
		},
		path = MENU_PATH,
		state_bound = true,
		use_transition_ui = false,
		allow_hud = false,
	},
	view_transitions = {},
	view_options = { close_all = false, close_previous = false },
})

mod.toggle_mission_menu = function(pressed)
	if pressed == false then return end
	if Director.is_mission_active() and not mod._is_multiplayer_session_active() then
		Director.notify_mission_options_locked()
		return
	end
	local ui = Managers.ui
	if not ui then return end
	if ui:view_active(MENU_VIEW) then
		ui:close_view(MENU_VIEW)
		return
	end
	if not get_mod("SoloPlay") then
		mod:echo(mod:localize("menu_requires_solo_play"))
		return
	end
	ui:open_view(MENU_VIEW)
end

mod.reset_campaign_progress = function()
	if Director.is_mission_active() then
		Director.notify_mission_options_locked()
		return
	end
	mod:set("campaign_progress", {})
	mod:echo(mod:localize("campaign_reset_done"))
end

local protected_settings = { "mission_menu_keybind", "difficulty_tier", "show_progress_debug" }
local safe_setting_values = {}

local function remember_safe_setting(setting_id)
	local value = mod:get(setting_id)
	safe_setting_values[setting_id] = {
		is_set = value ~= nil,
		value = type(value) == "table" and table.clone(value) or value,
	}
end

for _, setting_id in ipairs(protected_settings) do
	remember_safe_setting(setting_id)
end

mod.on_setting_changed = function(setting_id)
	local snapshot = safe_setting_values[setting_id]
	if Director.is_mission_active() and snapshot then
		local previous_value
		if snapshot.is_set then previous_value = snapshot.value end
		mod:set(setting_id, previous_value, false)
		Director.notify_mission_options_locked()
		return
	end
	if snapshot then remember_safe_setting(setting_id) end
end

mod.on_settings_reset = function()
	if not Director.is_mission_active() then
		for _, setting_id in ipairs(protected_settings) do remember_safe_setting(setting_id) end
		return
	end
	for _, setting_id in ipairs(protected_settings) do
		local snapshot = safe_setting_values[setting_id]
		if snapshot then
			local previous_value
			if snapshot.is_set then previous_value = snapshot.value end
			mod:set(setting_id, previous_value, false)
		end
	end
	Director.notify_mission_options_locked()
end

mod.on_game_state_changed = function(status, state)
	if mod._cwo_on_game_state_changed then mod._cwo_on_game_state_changed(status, state) end
	if state ~= "StateGameplay" then return end
	-- Leaving the hub also exits StateGameplay before Solo Play enters the
	-- selected mission. Track the matching gameplay entry so this first exit
	-- cannot clear the run marker or cheat restrictions prematurely.
	local mechanism = Managers.mechanism and Managers.mechanism._mechanism
	local data = mechanism and mechanism._mechanism_data
	if status == "enter" then
		mod._solo_warrior_cleanup_pending = nil
		if not Director.is_mission_active() then mod._mission_options_lock_notified = nil end
		if Director.is_mission_active() and Managers.ui then
			if Managers.ui:view_active(MENU_VIEW) then Managers.ui:close_view(MENU_VIEW) end
		end
		Director.on_solo_warrior_gameplay_enter(data and data.mission_name)
		if mod._solo_warrior_mission_id and data and data.mission_name == mod._solo_warrior_mission_id then
			mod._solo_warrior_gameplay_entered = true
			mod._solo_warrior_launch_pending = nil
			mod._solo_warrior_realms_transition_pending = nil
		end
	elseif status == "exit" then
		-- The hub exits StateGameplay while starting a mission. Preserve launch
		-- and campaign markers through that transition; clean up only after the
		-- matching mission gameplay has actually been entered (or for ordinary
		-- gameplay exits with no Solo Warrior launch in progress).
		if mod._solo_warrior_gameplay_entered and not mod._solo_warrior_realms_transition_pending
			and not mod._solo_warrior_launch_pending then
			RealmsIntegration.clear_run_context()
			if mod._solo_warrior_run_active and mod._solo_warrior_mission_id ~= "exp_wastes" then
				mod._solo_warrior_cleanup_pending = true
			end
			Director.restore_bot_restrictions()
			Director.reset()
		elseif not mod._solo_warrior_launch_pending and not mod._solo_warrior_run_active then
			Director.reset()
		end
	end
end

mod.on_disabled = function()
	mod._solo_warrior_cleanup_pending = nil
	mod._solo_warrior_realms_transition_pending = nil
	RealmsIntegration.clear_run_context()
	if mod._cwo_on_disabled then mod._cwo_on_disabled() end
	Director.restore_bot_restrictions()
	Director.restore_prologue_training_modifiers()
	Director.reset()
end

mod.update = function(dt)
	RealmsIntegration.update(dt)
	RealmsIntegration.track_campaign_players()
	if mod._nurgle_hound_update then mod._nurgle_hound_update(dt) end
	if mod._cwo_update then mod._cwo_update(dt) end
end

mod.on_all_mods_loaded = function()
	local menu_keybind = mod:get("mission_menu_keybind")
	if type(menu_keybind) == "table" and #menu_keybind == 2
		and menu_keybind[1] == "f9" and menu_keybind[2] == "left ctrl" then
		mod:set("mission_menu_keybind", { "f9" })
	end
	Director.apply_optional_cheat_restrictions()
	RealmsIntegration.on_all_mods_loaded()
end


