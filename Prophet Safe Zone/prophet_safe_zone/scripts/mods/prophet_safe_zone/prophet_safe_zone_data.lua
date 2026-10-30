local mod = get_mod("prophet_safe_zone")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "group_ring",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_ring",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "color_r",
						type = "numeric",
						default_value = 0,
						range = { 0, 255 },
					},
					{
						setting_id = "color_g",
						type = "numeric",
						default_value = 255,
						range = { 0, 255 },
					},
					{
						setting_id = "color_b",
						type = "numeric",
						default_value = 255,
						range = { 0, 255 },
					},
					{
						setting_id = "fill_opacity",
						type = "numeric",
						default_value = 35,
						range = { 5, 100 },
					},
					{
						setting_id = "height_offset_cm",
						type = "numeric",
						default_value = 8,
						range = { 1, 50 },
					},
				},
			},
			{
				setting_id = "group_pillars",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_beams",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "beam_pulse_final",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "beam_color_r",
						type = "numeric",
						default_value = 40,
						range = { 0, 255 },
					},
					{
						setting_id = "beam_color_g",
						type = "numeric",
						default_value = 120,
						range = { 0, 255 },
					},
					{
						setting_id = "beam_color_b",
						type = "numeric",
						default_value = 255,
						range = { 0, 255 },
					},
					{
						setting_id = "beam_width_cm",
						type = "numeric",
						default_value = 100,
						range = { 30, 300 },
					},
					{
						setting_id = "beam_height_m",
						type = "numeric",
						default_value = 35,
						range = { 10, 80 },
					},
					{
						setting_id = "show_pillar_arrow",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "arrow_radius",
						type = "numeric",
						default_value = 120,
						range = { 60, 400 },
					},
					{
						setting_id = "arrow_hide_distance",
						type = "numeric",
						default_value = 4,
						range = { 0, 10 },
					},
					{
						setting_id = "show_push_countdown",
						type = "checkbox",
						default_value = true,
					},
				},
			},
			{
				setting_id = "group_countdown",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_countdown",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "countdown_position",
						type = "numeric",
						default_value = 30,
						range = { 5, 50 },
					},
					{
						setting_id = "countdown_size",
						type = "numeric",
						default_value = 30,
						range = { 16, 60 },
					},
				},
			},
			{
				setting_id = "debug_log",
				type = "checkbox",
				default_value = false,
			},
		},
	},
}
