return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Mag Counter",
	library_label = "Mag Counter",
	localizations = {},
	name = "mag_counter",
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
										field = "equipment.ranged_uses_ammo",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_mag_remaining_percent",
										kind = "source",
										source = "player_1",
									},
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = 100,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_2_copy_3",
			label = "Mag Counter Glow",
			offset = {
				-68,
				149,
			},
			style = {
				color = {
					147,
					177,
					177,
					177,
				},
				size = {
					133,
					39,
				},
				transition = {
					fade_out = 0.29999999999999999,
					linger = 0.5,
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
						kind = "fixed",
					},
					color = {
						kind = "fixed",
					},
					current = {
						field = "equipment.ammo_mag_remaining_percent",
						kind = "source",
						source = "player_1",
					},
					outline_color = {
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
										150,
										255,
										255,
										255,
									},
									pct = 1,
								},
								{
									color = {
										0,
										120,
										220,
										255,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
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
										field = "equipment.ranged_uses_ammo",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_mag_remaining_percent",
										kind = "source",
										source = "player_1",
									},
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = 100,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1_copy_copy_copy",
			label = "Mag Counter",
			offset = {
				-52,
				165,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				orientation = "left_right",
				outline_color = {
					154,
					255,
					255,
					255,
				},
				segment_gap = 6,
				segments = 1,
				shape = "straight",
				size = {
					100,
					6,
				},
				transition = {
					fade_out = 0.29999999999999999,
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
					text = {
						field = "equipment.ammo_mag_remaining",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ranged_uses_ammo",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_mag_remaining_percent",
										kind = "source",
										source = "player_1",
									},
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = 100,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "text_2",
			label = "Mag count text",
			offset = {
				-76,
				177,
			},
			style = {
				align = "center",
				font_size = 20,
				shadow = true,
				size = {
					150,
					50,
				},
				transition = {
					fade_out = 0.29999999999999999,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "A",
			},
		},
	},
	offset = {
		0,
		0,
	},
	save_name = "mag_counter",
	scale_anchor = "origin",
	version = 4,
}