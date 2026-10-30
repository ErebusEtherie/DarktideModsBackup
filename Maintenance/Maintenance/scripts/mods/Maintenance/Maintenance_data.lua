local mod = get_mod("Maintenance")

return {
	name = mod:localize("mod_name"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "rejoin_key",
				type = "keybind",
				default_value = { "f9" },
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "rejoin_pressed",
			},
			{
				setting_id = "abandon_key",
				type = "keybind",
				default_value = { "f10" },
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "abandon_pressed",
			},
			{
				setting_id = "disconnect_key",
				type = "keybind",
				default_value = { "f11" },
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "disconnect_pressed",
			},
			{
				setting_id = "return_to",
				type = "dropdown",
				default_value = "hub",
				options = {
					{ text = "return_to_hub", value = "hub" },
					{ text = "return_to_grinder", value = "grinder" },
				},
			},
			{
				setting_id = "replace_leave",
				type = "checkbox",
				default_value = false,
			},
		},
	},
}
