local mod = get_mod("Bubblelicious")

local settings = {
	{
		setting_id 	= "behavior_settings",
		type 		= "group",
		sub_widgets = {
			{
				setting_id	  = "show_as_non_psyker",
				tooltip		  = "show_as_non_psyker_tooltip",
				type		  = "checkbox",
				default_value = false
			},
			{
				setting_id	  = "only_my_shields",
				tooltip		  = "only_my_shields_tooltip",
				type		  = "checkbox",
				default_value = true
			},
			{
				setting_id	  = "prioritize_closest_shield",
				tooltip		  = "prioritize_closest_shield_tooltip",
				type		  = "checkbox",
				default_value = false
			}
		},
	},
	{
		setting_id	= "effect_settings",
		type		= "group",
		sub_widgets = {
			{
				setting_id	  = "hud_element_scale",
				tooltip		  = "hud_element_scale_tooltip",
				type		  = "numeric",
				range		  = { 30, 130 },
				default_value = 90
			},
			{
				setting_id 	  = "color_shift_enabled",
				tooltip 	  = "color_shift_enabled_tooltip",
				type 		  = "checkbox",
				default_value = true
			},
			{
				setting_id 	  = "reflect_status_enabled",
				tooltip 	  = "reflect_status_enabled_tooltip",
				type 		  = "checkbox",
				default_value = false,
				sub_widgets   = {
                    {
                        setting_id    = "reflect_status_opacity",
						tooltip 	  = "reflect_status_opacity_tooltip",
						type 		  = "numeric",
						range 		  = { 0, 100 },
						default_value = 80
                    },
					{
						setting_id	  = "intense_bubble_border",
						tooltip		  = "intense_bubble_border_tooltip",
						type		  = "checkbox",
						default_value = false
					}
                }
			},
			{
				setting_id 	  = "border_pulse_enabled",
				tooltip 	  = "border_pulse_enabled_tooltip",
				type 		  = "checkbox",
				default_value = true,
				sub_widgets   = {
					{
						setting_id    = "glow_threshold",
						tooltip 	  = "glow_threshold_tooltip",
						type 		  = "numeric",
						range 		  = { 5, 100 },
						default_value = 30
					}
				}
			}
		}
	},
	{
		setting_id	= "audio_settings",
		type		= "group",
		sub_widgets = {
			{
				setting_id	  = "voiceline_enabled",
				tooltip		  = "voiceline_enabled_tooltip",
				type		  = "checkbox",
				default_value = false
			},
			{
				setting_id	  = "play_vline_universal",
				tooltip		  = "play_vline_universal_tooltip",
				type		  = "checkbox",
				default_value = false
			},
			{
				setting_id	  = "play_vline_globally",
				tooltip		  = "play_vline_globally_tooltip",
				type		  = "checkbox",
				default_value = false
			},
			{
				setting_id	  = "vline_threshold",
				tooltip		  = "vline_threshold_tooltip",
				type		  = "numeric",
				range		  = { 5, 50 },
				default_value = 30
			}
		}
	},
	{
		setting_id  = "color_settings",
		type 		= "group",
		sub_widgets = {
			{
				setting_id	  = "custom_colors_enabled",
				type		  = "checkbox",
				default_value = false
			},
			{
				setting_id 	  = "start_color",
				type 		  = "color",
				default_value = { 255, 119, 221, 119 }, --pastel green
				has_alpha 	  = false,
			},
			{
				setting_id 	  = "mid_color",
				type		  = "color",
				default_value = { 255, 253, 253, 151 }, --pastel yellow
				has_alpha 	  = false,
			},
			{
				setting_id 	  = "end_color",
				type 		  = "color",
				default_value = { 255, 255, 105, 97 }, --pastel red
				has_alpha 	  = false,
			},
		}
	},
	{
		setting_id  = "hud_position",
		type 		= "group",
		sub_widgets = {
			{
				setting_id	  = "reset_to_center",
				type		  = "checkbox",
				default_value = false
			},
			{
				setting_id	  = "x_position",
				tooltip		  = "x_position_tooltip",
				type		  = "numeric",
				range		  = { 0, 100 },
				default_value = 22
			},
			{
				setting_id	  = "y_position",
				tooltip		  = "y_position_tooltip",
				type		  = "numeric",
				range		  = { 0, 100 },
				default_value = 16
			}
		}
	}
}

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = { widgets = settings }
}