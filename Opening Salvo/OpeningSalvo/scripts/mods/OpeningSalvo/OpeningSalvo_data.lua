local mod = get_mod("OpeningSalvo")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		widgets = {
			{
				setting_id = "enable_salvo_gate",
				type = "checkbox",
				tooltip = "enable_salvo_gate_description",
				default_value = true,
			},
		},
	},
}
