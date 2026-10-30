local mod = get_mod("vox-caster")

return {
	name = mod:localize("mod_title"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		widgets = {
			{
				setting_id = "group_general",
				type = "group",
				sub_widgets = {
					{
						setting_id = "conversion_enabled",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "prefab_messages_enabled",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "announce_expedition_targets",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "toggle_conversion",
						type = "keybind",
						default_value = {},
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						function_name = "toggle_conversion",
					},
				},
			},
			{
				setting_id = "group_classes",
				type = "group",
				sub_widgets = {
					{setting_id = "class_veteran", type = "checkbox", default_value = true},
					{setting_id = "class_zealot", type = "checkbox", default_value = true},
					{setting_id = "class_psyker", type = "checkbox", default_value = true},
					{setting_id = "class_ogryn", type = "checkbox", default_value = true},
					{setting_id = "class_arbites", type = "checkbox", default_value = true},
					{setting_id = "class_hive_scum", type = "checkbox", default_value = true},
					{setting_id = "class_skitarii", type = "checkbox", default_value = true},
				},
			},
			{
				setting_id = "group_presets",
				type = "group",
				sub_widgets = {
					{
						setting_id = "preset_gg",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_nt",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_hello",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_cya",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_thanks",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_affirmative",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_negative",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_apology",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_praise",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_welcome",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_afk",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_brb",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "preset_move",
						type = "checkbox",
						default_value = true,
					},
				},
			},
		},
	},
}
