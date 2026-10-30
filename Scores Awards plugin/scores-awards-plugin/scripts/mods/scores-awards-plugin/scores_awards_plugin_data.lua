local mod = get_mod("scores-awards-plugin")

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
				text = "group_general",
				sub_widgets = {
					{
						setting_id = "award_announcements",
						type = "checkbox",
						default_value = true,
						tooltip_text = "award_announcements_description",
						sub_widgets = {
							{
								setting_id = "award_announcements_local_only",
								type = "checkbox",
								default_value = false,
								tooltip_text = "award_announcements_local_only_description",
							},
						},
					},
				},
			},
		},
	},
}
