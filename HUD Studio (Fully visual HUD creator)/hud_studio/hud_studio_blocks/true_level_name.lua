return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " True Level Name",
	library_label = " True Level Name",
	localizations = {},
	name = "true_level_name",
	nodes = {
		{
			callbacks = {
				value = {
					text = {
						field = "profile.tl_display_name",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "text_1",
			label = "True Level Name",
			offset = {
				44,
				19,
			},
			style = {
				shadow = true,
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
	},
	offset = {
		-325,
		-111,
	},
	requires = {
		"true_level",
	},
	save_name = "true_level_name",
	tags = {
		"team",
		"Mod",
		"Name",
	},
	version = 4,
}