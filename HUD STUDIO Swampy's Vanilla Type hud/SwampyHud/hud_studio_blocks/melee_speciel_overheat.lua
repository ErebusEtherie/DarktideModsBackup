return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Melee Speciel Overheat",
	library_label = "Melee Speciel Overheat",
	localizations = {},
	name = "melee_speciel_overheat",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										255,
										141,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										188,
										188,
										188,
									},
									pct = 1,
								},
								{
									color = {
										255,
										225,
										225,
										225,
									},
									pct = 100,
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
						field = "equipment.progress_percent_to_melee_special_charges",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					outline_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										222,
										129,
										129,
										129,
									},
									pct = 1,
								},
								{
									color = {
										255,
										141,
										0,
										0,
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
						field = "equipment.melee_special_thresholds_max",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.melee_uses_special_charges",
										kind = "source",
										source = "player_1",
									},
									op = "true",
									rhs = {
										field = "status.stamina_max",
										kind = "source",
										source = "player_1",
										value = "",
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_is_equipped",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1_copy_copy_2_copy_2",
			label = "Melee Speciel Meter",
			offset = {
				87,
				0,
			},
			style = {
				color = {
					222,
					190,
					190,
					190,
				},
				orientation = "curved_bottom_right",
				outline_color = {
					255,
					162,
					162,
					162,
				},
				rotation = 45,
				segment_gap = 2,
				segments = 23,
				shape = "curved",
				size = {
					125,
					125,
				},
				transition = {
					fade_in = 1,
					fade_out = 1,
					linger = 3,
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
					current = {
						field = "combo.progress_percent_to_heavy_max",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "combo.progress_percent_to_heavy_max",
										kind = "source",
										source = "player_1",
									},
									op = ">",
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
			id = "charge_bar",
			label = "Charge Bar",
			offset = {
				-51,
				11,
			},
			style = {
				color = {
					255,
					196,
					196,
					196,
				},
				orientation = "curved_bottom_left",
				outline_color = {
					255,
					120,
					120,
					120,
				},
				rotation = 45,
				segments = 1,
				shape = "curved",
				size = {
					50,
					50,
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
						field = "equipment.melee_overheat_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					outline_color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.melee_overheat_lockout",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										255,
										141,
										0,
										0,
									},
									pct = 100,
								},
								{
									color = {
										222,
										129,
										129,
										129,
									},
									pct = 99,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							scale = "boolean",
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
										field = "equipment.melee_overheat_percent",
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
			id = "progress_bar_1_copy_copy_4_copy",
			label = "Melee Overheat Meter Outline",
			offset = {
				87,
				0,
			},
			style = {
				color = {
					0,
					255,
					255,
					255,
				},
				orientation = "curved_bottom_right",
				outline_color = {
					255,
					162,
					162,
					162,
				},
				rotation = 45,
				shape = "curved",
				size = {
					125,
					125,
				},
				transition = {
					linger = 1,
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
							current = {
								field = "equipment.melee_overheat_lockout",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										255,
										109,
										1,
										1,
									},
									pct = 100,
								},
								{
									color = {
										222,
										240,
										240,
										240,
									},
									pct = 99,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							scale = "boolean",
						},
					},
					current = {
						field = "equipment.melee_overheat_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					outline_color = {
						kind = "fixed",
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
										field = "equipment.melee_overheat_percent",
										kind = "source",
										source = "player_1",
									},
									negate = true,
									op = "decreased",
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_overheat_percent",
										kind = "source",
										source = "player_1",
									},
									op = "increased",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1_copy_copy_4_copy_copy",
			label = "Melee Overheat Meter Active",
			offset = {
				87,
				0,
			},
			style = {
				color = {
					222,
					255,
					255,
					255,
				},
				orientation = "curved_bottom_right",
				outline_color = {
					0,
					162,
					162,
					162,
				},
				rotation = 45,
				shape = "curved",
				size = {
					125,
					125,
				},
				transition = {
					linger = 1,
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
							current = {
								field = "equipment.melee_overheat_lockout",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										141,
										0,
										0,
									},
									pct = 100,
								},
								{
									color = {
										222,
										139,
										139,
										139,
									},
									pct = 99,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							scale = "boolean",
						},
					},
					current = {
						field = "equipment.melee_overheat_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					outline_color = {
						kind = "fixed",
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
										field = "equipment.melee_overheat_percent",
										kind = "source",
										source = "player_1",
									},
									op = ">",
									rhs = {
										kind = "fixed",
										value = 0.10000000000000001,
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_overheat_percent",
										kind = "source",
										source = "player_1",
									},
									op = "decreased",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1_copy_copy_4_copy_2_copy",
			label = "Melee Overheat Meter Inactive",
			offset = {
				87,
				0,
			},
			style = {
				color = {
					255,
					89,
					89,
					89,
				},
				orientation = "curved_bottom_right",
				outline_color = {
					0,
					162,
					162,
					162,
				},
				rotation = 45,
				shape = "curved",
				size = {
					125,
					125,
				},
				transition = {
					linger = 1,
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
	save_name = "melee_speciel_overheat",
	scale_anchor = "origin",
	tags = {
		"Crosshair",
	},
	version = 4,
}