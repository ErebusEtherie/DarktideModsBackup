local mod = get_mod("PerfPatch")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "max_particles_per_frame",
				type = "numeric",
				default_value = 150,
				range = { 20, 500 },
				decimals_number = 0,
			},
			{
				setting_id = "cull_distance",
				type = "numeric",
				default_value = 0,
				range = { 0, 100 },
				decimals_number = 0,
			},
		},
	},
}
