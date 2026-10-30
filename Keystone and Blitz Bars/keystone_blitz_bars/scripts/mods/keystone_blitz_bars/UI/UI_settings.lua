local mod = get_mod("keystone_blitz_bars")

local hud_element_blitz_bar = {
	max_glow_alpha = 130,
	center_offset = 210,
	spacing = 4,
	half_distance = 1,
	bar_size = {
		200,
		9
	},
	area_size = {
		220,
		40
	}
}

return settings("HudElementKbb", hud_element_blitz_bar)
