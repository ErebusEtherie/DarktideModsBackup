local mod = get_mod("SoloWarrior")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = { widgets = {
		{
			setting_id = "mission_menu_keybind",
			type = "keybind",
			default_value = { "f9", "left ctrl" },
			keybind_global = false,
			keybind_trigger = "pressed",
			keybind_type = "function_call",
			function_name = "toggle_mission_menu",
		},
		{
			setting_id = "boon_shop_keybind",
			type = "keybind",
			default_value = { "b" },
			keybind_global = false,
			keybind_trigger = "pressed",
			keybind_type = "function_call",
			function_name = "toggle_boon_shop",
		},
		{ setting_id = "show_progress_debug", type = "checkbox", default_value = false },
		{
			setting_id = "campaign_reset_action",
			type = "button",
			title = "campaign_reset_action",
			button_text = "campaign_reset",
			button_trigger = "held",
			button_hold_duration = 1.2,
			function_name = "reset_campaign_progress",
		},
	} },
}
