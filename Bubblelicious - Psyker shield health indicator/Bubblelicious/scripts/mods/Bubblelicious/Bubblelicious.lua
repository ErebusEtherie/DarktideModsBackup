local mod = get_mod("Bubblelicious")

mod:io_dofile("Bubblelicious/scripts/mods/Bubblelicious/utils/helper")
mod:io_dofile("Bubblelicious/scripts/mods/Bubblelicious/utils/colors_visuals")

---------------------------------------------------------------------------------------------------------------------------------
-- Initiate User Settings -------------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------------------------------------

mod.settings = mod:persistent_table("settings")
mod.player_unit, mod.bubble_count = nil, 0
local helper = mod.helper

mod.on_all_mods_loaded = function()
	local setting_names = {
		"show_as_non_psyker",
		"only_my_shields",
		"prioritize_closest_shield",
		"color_shift_enabled",
		"reflect_status_enabled",
		"border_pulse_enabled",
		"voiceline_enabled",
		"play_vline_universal",
		"play_vline_globally",
		"custom_colors_enabled"
	}

	for _, setting in ipairs(setting_names) do
		mod.settings[setting] = mod:get(setting)
	end

	mod.player_unit = helper.get_player_unit()
	mod.bubble_count = helper.count_bubbles(mod.ACTIVE_BUBBLES)
	mod.settings.glow_threshold  = mod:get("glow_threshold") / 100
	mod.settings.vline_threshold = mod:get("vline_threshold") / 100
	mod.settings.start_color = mod:get("start_color")
	mod.settings.mid_color = mod:get("mid_color")
	mod.settings.end_color = mod:get("end_color")
end

mod.on_setting_changed = function(setting)
	mod.settings[setting] = mod:get(setting)

	if setting:find("threshold") then
		mod.settings.glow_threshold  = mod:get("glow_threshold") / 100
		mod.settings.vline_threshold = mod:get("vline_threshold") / 100

		return
	end

	--color shifting must be enabled for outline/shield color change
	if setting == "reflect_status_enabled" then
		if mod:get("reflect_status_enabled") == true then
			mod:set("color_shift_enabled", true); mod.settings.color_shift_enabled = true; return
		end
	elseif setting == "color_shift_enabled" then
		if mod:get("color_shift_enabled") == false then
			mod:set("reflect_status_enabled", false); mod.settings.reflect_status_enabled = false; return
		end
	end

	if setting == "x_position" or setting == "y_position" or setting == "reset_to_center" then
		if mod:get("reset_to_center") then
			mod:set("x_position", 50)
			mod:set("y_position", 50)
			mod:set("reset_to_center", false)
		end

		mod.hudsettings.update_position()
	end
end

---------------------------------------------------------------------------------------------------------------------------------
-- HUD Element Registration -----------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------------------------------------

mod:register_hud_element({
	class_name = "HudElementBubblelicious",
	filename = "Bubblelicious/scripts/mods/Bubblelicious/HudElementBubblelicious",
	use_hud_scale = true,
	visibility_groups = {
		"alive",
		"communication_wheel",
		"tactical_overlay"
	}
})

---------------------------------------------------------------------------------------------------------------------------------
-- Hooks: shield state/information functions ------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------------------------------------

local psyker_talents = require("scripts/settings/talent/talent_settings_psyker")
local shield_settings = psyker_talents.psyker_3.combat_ability
local visuals, colors, settings = mod.visuals, mod.colors, mod.settings
local POLL_INTERVAL = 0.3 --time (secs) between shield hp & time updates
mod.ACTIVE_BUBBLES = mod:persistent_table("ACTIVE_BUBBLES") --for keeping track of alive/relevant shield(s)

-- bubble 'constructor'
mod:hook_safe(CLASS.PsykerForceFieldUnitExtension, "init", function(self, _ext_context, _unit, _ext_data, game_session, game_object_id)
	local show_non_psyker = false

	if not helper.player_is_psyker() then
		if settings.show_as_non_psyker then
			show_non_psyker = true --flag to skip ownership test for non-psyker
		else
			return --early exit. player is non-psyker & doesn't want to see indicator
		end
	end

	--check if bubble belongs to us
	mod.player_unit = helper.get_player_unit()
	local is_my_bubble = self.owner_unit == mod.player_unit

	if not show_non_psyker then
		if settings.only_my_shields and not is_my_bubble then return end
		--early exit. don't track this bubble (it belongs to another psyker)
	end

	colors.set_progress_colors() --update colors to default or custom colors
	local is_bubble = self:is_sphere_shield()
	local max_health = is_bubble and shield_settings.sphere_health or shield_settings.health

	mod.ACTIVE_BUBBLES[self._unit] = {
		unit			= self._unit,
		owner_unit		= self.owner_unit,
		is_bubble		= is_bubble,
		is_my_bubble	= is_my_bubble,
		current_hp		= 1, --normalized hp
		rem_health 		= max_health,
		max_health 		= max_health,
		rem_uptime		= self._max_duration,
		max_uptime 		= self._max_duration,
		position		= self._position, --stored as Vector3Box internally
		g_session 		= game_session,
		g_obj_id 		= game_object_id,
		last_poll_time 	= -math.huge,
		start_time 		= Managers.time:time("main"), --for finding latest bubble
		has_played_vo	= not settings.voiceline_enabled, --flip to quickly exit voiceline check
		vline_universal = settings.play_vline_universal,
		color			= { 255, 255, 255, 255 },
		effect_id		= self._effect_id,
		world			= self._world
	}

	if settings.color_shift_enabled and settings.reflect_status_enabled and is_bubble then
		visuals.initialize(mod.ACTIVE_BUBBLES[self._unit])
	end

	mod.bubble_count = helper.count_bubbles(mod.ACTIVE_BUBBLES)
end)

-- throttling polling to make a bit less of a performance impact
mod:hook_safe(CLASS.PsykerForceFieldUnitExtension, "fixed_update", function(self, _unit, _dt, currtime)
	local bubble = mod.ACTIVE_BUBBLES[self._unit]
	if not bubble then return end
	if (currtime - bubble.last_poll_time) <= POLL_INTERVAL then return end

	if not self._is_server then
		--FIXME: right after a shield is spawned, can return 0 for a few frames, wrongly triggering a voiceline
		bubble.rem_health = GameSession.game_object_field(bubble.g_session, bubble.g_obj_id, "health")
	else
		bubble.rem_health = self._health_extension and self._health_extension:current_health() or 1
	end

	bubble.last_poll_time = currtime
	bubble.rem_uptime = self:remaining_duration()
	bubble.current_hp = bubble.rem_health / bubble.max_health

	if settings.color_shift_enabled then
		colors.manage_colors(bubble)

		if settings.reflect_status_enabled then
			visuals.set_color(bubble)
		end
	end
end)

-- destory shield visuals & nullify its data for garbage collection
local destroy_bubble = function(unit)
	local bubble = mod.ACTIVE_BUBBLES[unit]
	if not bubble then return end

	visuals.destroy(bubble)
	mod.ACTIVE_BUBBLES[unit] = nil
	mod.bubble_count = helper.count_bubbles(mod.ACTIVE_BUBBLES)
end

mod:hook_safe(CLASS.PsykerForceFieldUnitExtension, "on_death", function(self)
	destroy_bubble(self._unit)
end)

-- clean up shields belonging to psykers that left the game
mod:hook_safe(CLASS.SessionClient, "rpc_peer_left_session", function(_self, _channel_id, peer_id)
	local is_psyker, gone_player_unit = helper.player_is_psyker(peer_id)
	if not is_psyker then return end

	for key, bubble in pairs(mod.ACTIVE_BUBBLES) do
		if bubble.owner_unit == gone_player_unit then
			destroy_bubble(key)
		end
	end
end)

-- clear bubble table & destroy visuals when the inventory is opened
-- otherwise, indicator & visuals will remain visible indefinitely
mod:hook_safe(CLASS.InventoryView, "init", function()
	visuals.destroy_all(mod.ACTIVE_BUBBLES)
	table.clear(mod.ACTIVE_BUBBLES)
	mod.bubble_count = 0
end)


mod.on_game_state_changed = function(status, state)
	if status == "enter" and state == "GameplayStateRun" then
		mod.visuals.preload()
	end

	-- clear bubble table on exiting match
	if status == "exit" and state == "GameplayStateRun" then
		table.clear(mod.ACTIVE_BUBBLES)
		mod.bubble_count = 0
	end
end