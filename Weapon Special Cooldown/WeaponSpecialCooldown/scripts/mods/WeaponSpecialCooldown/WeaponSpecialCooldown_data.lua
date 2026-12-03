local mod = get_mod("WeaponSpecialCooldown")

mod.phase_color_defaults = {
	special_ready_color = { 255, 107, 231, 137 },
	special_activation_color = { 255, 107, 231, 137 },
	special_cooldown_color = { 255, 251, 114, 97 },
}

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "special_cooldown_style",
				type = "dropdown",
				default_value = "weapon_tile",
				tooltip = "special_cooldown_style_tooltip",
				options = {
					{ text = "special_cooldown_weapon_tile", value = "weapon_tile" },
					-- Keep the saved value for players upgrading from the standalone timer.
					{ text = "special_cooldown_icon_with_countdown", value = "numeric" },
					{ text = "special_cooldown_off", value = "off" },
				},
			},
			{
				setting_id = "show_additional_specials",
				type = "checkbox",
				default_value = true,
				tooltip = "show_additional_specials_tooltip",
			},
			{
				setting_id = "special_ready_color",
				type = "color",
				default_value = mod.phase_color_defaults.special_ready_color,
				has_alpha = false,
			},
			{
				setting_id = "special_activation_color",
				type = "color",
				default_value = mod.phase_color_defaults.special_activation_color,
				has_alpha = false,
			},
			{
				setting_id = "special_cooldown_color",
				type = "color",
				default_value = mod.phase_color_defaults.special_cooldown_color,
				has_alpha = false,
			},
			{
				setting_id = "special_icon_flash",
				type = "checkbox",
				default_value = false,
				sub_widgets = {
					{
						setting_id = "special_icon_flash_start",
						type = "numeric",
						default_value = 2,
						range = { 0.5, 10 },
						decimals_number = 1,
						step_size_value = 0.1,
					},
				},
			},
		},
	},
}
