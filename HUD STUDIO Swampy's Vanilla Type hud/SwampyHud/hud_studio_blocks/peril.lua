return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Peril",
	library_label = "Peril",
	localizations = {},
	name = "peril",
	nodes = {
		{
			callbacks = {
				value = {
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
									},
									op = ">",
									rhs = {
										kind = "fixed",
										value = 0.10000000000000001,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_2_copy_copy",
			label = "Peril Glow",
			offset = {
				-119,
				265,
			},
			style = {
				color = {
					255,
					223,
					60,
					236,
				},
				size = {
					233,
					47,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/frame_glow_01",
			},
		},
		{
			callbacks = {
				value = {
					bg_color = {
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
									pct = 0,
								},
								{
									color = {
										129,
										0,
										0,
										0,
									},
									pct = 1,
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
						field = "status.peril_percent",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "identity.archetype",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Psyker",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_2",
			label = "Peril Meter",
			offset = {
				-103,
				281,
			},
			style = {
				color = {
					255,
					223,
					60,
					236,
				},
				orientation = "left_right",
				segment_gap = 2,
				segments = 4,
				shape = "straight",
				size = {
					200,
					16,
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
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
									},
									op = ">",
									rhs = {
										kind = "fixed",
										value = 0.10000000000000001,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_2_copy",
			label = "Peril Glow",
			offset = {
				-103,
				280,
			},
			style = {
				color = {
					255,
					223,
					60,
					236,
				},
				size = {
					201,
					17,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
									},
									op = ">",
									rhs = {
										kind = "fixed",
										value = 0.10000000000000001,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_1",
			label = "Peril Symbol",
			offset = {
				-155,
				260,
			},
			style = {
				color = {
					255,
					223,
					60,
					236,
				},
				size = {
					50,
					50,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/generic/danger",
			},
		},
	},
	offset = {
		0,
		0,
	},
	save_name = "peril",
	scale_anchor = "origin",
	tags = {
		"Crosshair",
	},
	version = 4,
}