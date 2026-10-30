return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	export_mod = "grimpunk_hud",
	grid_cols = 0,
	grid_rows = 0,
	label = "Subtitles",
	localizations = {},
	name = "subtitles",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
						thresholds = {
							list = {
								{
									color = {
										177,
										231,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "boolean",
						},
					},
					text = {
						field = "line_2.speaker",
						kind = "source",
						source = "subtitles",
					},
					text3 = {
						field = "line_2.text",
						kind = "source",
						source = "subtitles",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "line_2.active",
										kind = "source",
										source = "subtitles",
									},
									op = "true",
									rhs = {
										kind = "fixed",
										value = 0,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "secondary",
			label = "Secondary",
			offset = {
				-502,
				388,
			},
			style = {
				backing_color = {
					200,
					0,
					0,
					0,
				},
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 28,
				shadow = true,
				size = {
					919,
					128,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
				text = "Text",
				text2 = ": ",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
						thresholds = {
							list = {
								{
									color = {
										177,
										231,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "boolean",
						},
					},
					text = {
						field = "line_1.speaker",
						kind = "source",
						source = "subtitles",
					},
					text3 = {
						field = "line_1.text",
						kind = "source",
						source = "subtitles",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "line_1.active",
										kind = "source",
										source = "subtitles",
									},
									op = "true",
									rhs = {
										kind = "fixed",
										value = 0,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "main",
			label = "Main",
			offset = {
				374,
				35,
			},
			style = {
				backing_color = {
					200,
					0,
					0,
					0,
				},
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 28,
				shadow = true,
				size = {
					548,
					207,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
				text = "Text",
				text2 = ": ",
				value_mode = "chain",
			},
		},
	},
	offset = {
		0,
		0,
	},
	save_name = "subtitles",
	scale_anchor = "origin",
	screen_anchor = "bottom_right",
	version = 2,
}