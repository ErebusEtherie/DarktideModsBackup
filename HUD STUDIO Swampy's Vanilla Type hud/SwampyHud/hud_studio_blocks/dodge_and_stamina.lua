return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Dodge and Stamina",
	library_label = "Dodge and Stamina",
	localizations = {},
	name = "dodge_and_stamina",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					current = {
						field = "status.stamina",
						kind = "source",
						source = "player_1",
					},
					max = {
						field = "status.stamina_max",
						kind = "source",
						source = "player_1",
					},
					outline_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										141,
										234,
										90,
										90,
									},
									pct = 0,
								},
								{
									color = {
										0,
										51,
										51,
										51,
									},
									pct = 10,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "percent",
						},
					},
					segments = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "status.stamina",
										kind = "source",
										source = "player_1",
									},
									op = "<",
									rhs = {
										field = "status.stamina_max",
										kind = "source",
										source = "player_1",
										value = "",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1_copy_copy_2_copy",
			label = "Stamina",
			offset = {
				-76,
				11,
			},
			style = {
				color = {
					255,
					181,
					244,
					175,
				},
				orientation = "curved_bottom_left_reversed",
				outline_color = {
					0,
					72,
					72,
					72,
				},
				rotation = 45,
				segments = 1,
				shape = "curved",
				size = {
					75,
					75,
				},
				transition = {
					fade_in = 0.20000000000000001,
					fade_out = 0.20000000000000001,
					linger = 0.5,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										0,
										120,
										220,
										255,
									},
									pct = 100,
								},
								{
									color = {
										249,
										198,
										198,
										198,
									},
									pct = 99,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							scale = "percent",
						},
					},
					current = {
						field = "status.dodge_refresh_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						field = "status.dodges_max",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "progress_bar_1",
			label = "Dodge refill",
			offset = {
				-101,
				8,
			},
			style = {
				color = {
					158,
					255,
					255,
					255,
				},
				orientation = "curved_bottom_left_reversed",
				outline_color = {
					0,
					0,
					0,
					0,
				},
				rotation = 45,
				segment_gap = 4,
				shape = "curved",
				size = {
					100,
					100,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					current = {
						field = "status.dodges",
						kind = "source",
						source = "player_1",
					},
					max = {
						field = "status.dodges_max",
						kind = "source",
						source = "player_1",
					},
					outline_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										255,
										255,
										4,
										4,
									},
									pct = -1,
								},
								{
									color = {
										0,
										72,
										72,
										72,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "percent",
						},
					},
					segments = {
						field = "status.dodges_max",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "status.dodge_refresh_percent",
										kind = "source",
										source = "player_1",
									},
									op = "<",
									rhs = {
										kind = "fixed",
										value = 99,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "dodge_counter",
			label = "Dodge Counter",
			offset = {
				-101,
				8,
			},
			style = {
				bg_color = {
					0,
					255,
					255,
					255,
				},
				color = {
					234,
					255,
					129,
					27,
				},
				orientation = "curved_bottom_left_reversed",
				outline_color = {
					255,
					122,
					122,
					122,
				},
				rotation = 45,
				segment_gap = 4,
				shape = "curved",
				size = {
					100,
					100,
				},
				transition = {
					fade_in = 0.29999999999999999,
					fade_out = 0.29999999999999999,
					linger = 0.25,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
			},
		},
	},
	offset = {
		0,
		0,
	},
	save_name = "dodge_and_stamina",
	scale_anchor = "origin",
	tags = {
		"Crosshair",
	},
	version = 4,
}