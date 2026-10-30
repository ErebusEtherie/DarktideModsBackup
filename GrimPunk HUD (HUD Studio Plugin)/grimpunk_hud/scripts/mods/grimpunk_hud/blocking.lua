return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	export_mod = "grimpunk_hud",
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 1,
	grid_rows = 0,
	label = "Blocking",
	localizations = {},
	name = "blocking",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.dodges_clamped",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 1,
								},
								{
									color = {
										177,
										0,
										42,
										231,
									},
									pct = 0,
								},
							},
							max = {
								field = "status.dodges_max",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							payload = "color",
							scale = "number",
						},
					},
				},
			},
			id = "rect_1_copy",
			label = "Dodge Icon Right",
			offset = {
				70,
				-87,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					28,
					28,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/generic/animated/arrows_right",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.dodges_clamped",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 1,
								},
								{
									color = {
										177,
										231,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								field = "status.dodges_max",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							scale = "number",
						},
					},
					text = {
						field = "status.dodges_clamped",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "status.dodges_max",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "text_1",
			label = "Number of dodges",
			offset = {
				20,
				-91,
			},
			style = {
				font_size = 31,
				shadow = true,
				size = {
					68,
					32,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
				text = "Text",
				text2 = "/",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.dodges_clamped",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 1,
								},
								{
									color = {
										177,
										0,
										42,
										231,
									},
									pct = 0,
								},
							},
							max = {
								field = "status.dodges_max",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							payload = "color",
							scale = "number",
						},
					},
				},
			},
			id = "rect_1_copy_copy",
			label = "Dodge Icon Left",
			offset = {
				-10,
				-87,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					28,
					28,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/generic/animated/arrows_right",
				uv = "flip_x",
			},
		},
	},
	offset = {
		-44,
		-46,
	},
	rate_cap = "data",
	save_name = "blocking",
	script = {
		body = "",
	},
	transition = {
		fade_in = 0.34999999999999998,
		fade_out = 0.34999999999999998,
		linger = 0.75,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "state.blocking",
						kind = "source",
						source = "player_1",
					},
					op = "==",
					rhs = {
						kind = "fixed",
						value = "true",
					},
				},
			},
		},
		kind = "conditions",
	},
}