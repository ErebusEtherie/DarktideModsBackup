-- CrypticForceFieldAuto v1.0.5 力场护盾自动开启
-- 作者：B站、抖音 josef0464
-- 反馈：Discord https://discord.gg/XQHduCapd  QQ 群 611624374
local mod = get_mod("CrypticForceFieldAuto")
return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{ setting_id = "auto_cast_enabled", type = "checkbox", default_value = true },
			{ setting_id = "combined_threshold", type = "numeric", default_value = 50, range = { 5, 95 }, decimals_number = 0 },
			{ setting_id = "combined_drop_threshold", type = "numeric", default_value = 15, range = { 1, 100 }, decimals_number = 0 },
			{
				setting_id = "keep_charges",
				type = "dropdown",
				default_value = "0",
				options = {
					{ value = "0", text = "keep_charges_0" },
					{ value = "1", text = "keep_charges_1" },
					{ value = "2", text = "keep_charges_2" },
				},
			},
			{ setting_id = "debug_log", type = "checkbox", default_value = false },
		},
	},
}
