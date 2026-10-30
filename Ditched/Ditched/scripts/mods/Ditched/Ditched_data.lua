local mod = get_mod("Ditched")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		widgets = {
			{
				setting_id = "global_settings",
				type = "group",
				sub_widgets = {
					{
						setting_id = "confirm_first",
						type = "checkbox",
						tooltip = "confirm_first_description",
						default_value = true,
					},
					{
						setting_id = "answer_invites",
						type = "checkbox",
						tooltip = "answer_invites_description",
						default_value = true,
					},
				},
			},
		},
	},
}
