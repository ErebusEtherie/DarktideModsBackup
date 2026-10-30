return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " Portrait, Frame and Insignia",
	library_label = " Portrait, Frame and Insignia",
	localizations = {},
	name = "portrait_frame_and_insignia",
	nodes = {
		{
			callbacks = {
				value = {
					material = {
						field = "profile.insignia",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "rect_2",
			label = "Insignia",
			offset = {
				-182,
				147,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					40,
					94,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "profile.portrait",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "rect_1",
			label = "Portrait",
			offset = {
				-137,
				143,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					100,
					100,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "state.status_color",
						kind = "source",
						source = "player_1",
					},
					material = {
						field = "state.status_icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						field = "attack.heavy_attack",
						kind = "source",
						source = "signals_player_1",
					},
				},
			},
			id = "rect_3",
			label = "Status Indicator",
			offset = {
				-132,
				147,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					90,
					90,
				},
			},
			type = "rect",
			values = {},
		},
	},
	offset = {
		91,
		-193,
	},
	save_name = "portrait_frame_and_insignia",
	summary = "Preset portrait frame & insignia for the bound player.\
\
Remember you can scale the entire block to be slightly larger.",
	tags = {
		"personal",
		"team",
		"sample",
	},
	version = 4,
}