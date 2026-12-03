return {
	blocks = {
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Heat",
			library_label = "Heat",
			localizations = {},
			member_id = "heat",
			name = "heat",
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
												field = "equipment.ranged_overheat_percent",
												kind = "source",
												source = "player_1",
											},
											op = ">",
											rhs = {
												kind = "fixed",
												value = 0.050000000000000003,
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_copy_2",
					label = "Overheat Glow",
					offset = {
						-119,
						265,
					},
					style = {
						color = {
							222,
							236,
							133,
							60,
						},
						size = {
							233,
							48,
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
								field = "equipment.ranged_overheat_percent",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "progress_bar_2_copy",
					label = "Overheat Meater",
					offset = {
						-103,
						281,
					},
					style = {
						color = {
							222,
							236,
							133,
							60,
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
												field = "equipment.ranged_overheat_percent",
												kind = "source",
												source = "player_1",
											},
											op = ">",
											rhs = {
												kind = "fixed",
												value = 0.050000000000000003,
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "overheat_frame",
					label = "Overheat Frame",
					offset = {
						-103,
						280,
					},
					style = {
						color = {
							222,
							236,
							133,
							60,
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
												field = "equipment.ranged_overheat_percent",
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
					id = "rect_1_copy",
					label = "Overheat Symbol",
					offset = {
						-155,
						259,
					},
					style = {
						color = {
							222,
							236,
							133,
							60,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/presets/preset_20",
					},
				},
			},
			offset = {
				0,
				0,
			},
			save_name = "heat",
			scale_anchor = "origin",
			tags = {
				"Crosshair",
			},
			version = 8,
		},
		{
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
			member_id = "peril",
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
			version = 8,
		},
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			follow = {
				camera = true,
				camera_strength = 0.20000000000000001,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Mag Counter",
			library_label = "Mag Counter",
			localizations = {},
			member_id = "mag_counter",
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
						103,
					},
					style = {
						color = {
							110,
							128,
							128,
							128,
						},
						size = {
							133,
							39,
						},
						transition = {
							fade_out = 0.29999999999999999,
							linger = 0.5,
						},
						visible = false,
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
						119,
					},
					style = {
						color = {
							255,
							202,
							202,
							202,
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
						visible = false,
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
						131,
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
						visible = false,
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "A",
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
							text3 = {
								field = "equipment.ammo_mag_max",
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
					id = "mag_count_text_overall",
					label = "Mag count text Overall",
					offset = {
						-76,
						153,
					},
					style = {
						align = "center",
						font_size = 20,
						segment_order = {
							1,
							2,
							3,
						},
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
						mode3 = "fixed",
						text = "A",
						text2 = "/",
						value_mode = "chain",
					},
				},
			},
			offset = {
				0,
				0,
			},
			save_name = "mag_counter",
			scale_anchor = "origin",
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "equipment.ammo_rounds_remaining_percent",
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
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			follow = {
				camera = true,
				camera_strength = 0.20000000000000001,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Melee Speciel Overheat",
			library_label = "Melee Speciel Overheat",
			localizations = {},
			member_id = "melee_speciel_overheat",
			name = "melee_speciel_overheat",
			nodes = {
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
						-30,
						8,
					},
					style = {
						color = {
							255,
							196,
							196,
							196,
						},
						orientation = "semicircle_bottom_reversed",
						outline_color = {
							0,
							120,
							120,
							120,
						},
						rotation = 0,
						segments = 1,
						shape = "curved",
						size = {
							60,
							30,
						},
						visible = false,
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
										{
											join = "and",
											lhs = {
												field = "identity.archetype",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "==",
											rhs = {
												kind = "fixed",
												value = "Hive Scum",
											},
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
						66,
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
							100,
							100,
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
							100,
							100,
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
							100,
							100,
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
							100,
							100,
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
			version = 8,
		},
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			follow = {
				camera = true,
				camera_strength = 0.20000000000000001,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Dodge and Stamina",
			library_label = "Dodge and Stamina",
			localizations = {},
			member_id = "dodge_and_stamina",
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_2_copy",
					label = "Stamina",
					offset = {
						-76,
						61,
					},
					style = {
						bg_color = {
							255,
							101,
							101,
							101,
						},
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
							fade_out = 1,
							linger = 1,
						},
						visible = true,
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
						58,
					},
					style = {
						bg_color = {
							255,
							99,
							99,
							99,
						},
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "dodge_counter",
					label = "Dodge Counter",
					offset = {
						-101,
						58,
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
							fade_out = 1,
							linger = 1,
						},
						visible = true,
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
				-4,
			},
			save_name = "dodge_and_stamina",
			scale_anchor = "origin",
			tags = {
				"Crosshair",
			},
			transition = {
				fade_in = 0.10000000000000001,
				fade_out = 0.40000000000000002,
				linger = 2,
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "status.stamina_percent",
								kind = "source",
								source = "player_1",
							},
							op = "<",
							rhs = {
								kind = "fixed",
								value = 100,
							},
						},
						{
							join = "or",
							lhs = {
								field = "status.dodge_refresh_percent",
								kind = "source",
								source = "player_1",
							},
							op = "<",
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
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			follow = {
				camera = true,
				camera_strength = 0.20000000000000001,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Stim Meters",
			localizations = {},
			member_id = "stim_meters",
			name = "stim_meters",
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
												field = "identity.archetype",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "Hive Scum",
											},
										},
										{
											join = "and",
											lhs = {
												field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
					id = "scum_icon",
					label = "Scum Icon",
					offset = {
						-38,
						385,
					},
					style = {
						color = {
							255,
							105,
							28,
							28,
						},
						size = {
							75,
							75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe",
					},
				},
				{
					callbacks = {
						value = {
							text = {
								field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
												value = "Hive Scum",
											},
										},
										{
											join = "and",
											lhs = {
												field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
					id = "scum_timer",
					label = "Scum timer",
					offset = {
						-23,
						392,
					},
					style = {
						align = "center_center",
						font_size = 24,
						shadow = true,
						size = {
							48,
							49,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "stimms.active_percent_remaining",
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
												field = "stimms.active_seconds_remaining",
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
					id = "stim_meter_copy",
					label = "Stim Meter",
					offset = {
						-224,
						-111,
					},
					style = {
						color = {
							222,
							185,
							85,
							85,
						},
						orientation = "curved_top_left",
						outline_color = {
							255,
							97,
							97,
							97,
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
				4,
			},
			scale_anchor = "origin",
			version = 8,
		},
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			follow = {
				camera_strength = 0.20000000000000001,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Scum Knife",
			library_label = "Scum Knife",
			localizations = {},
			member_id = "scum_knife",
			name = "scum_knife",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.melee_special_charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												37,
												37,
												37,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 100,
										},
									},
									max = {
										kind = "fixed",
										value = 3,
									},
									payload = "color",
									scale = "percent",
								},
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
												value = "Hive Scum",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.melee_uses_special_charges",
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
					id = "scum_knife_r",
					label = "Scum Knife R",
					offset = {
						0,
						256,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							75,
							75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.melee_special_charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												37,
												37,
												37,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 100,
										},
									},
									max = {
										kind = "fixed",
										value = 2,
									},
									payload = "color",
									scale = "percent",
								},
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
												value = "Hive Scum",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.melee_uses_special_charges",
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
					id = "scum_knife_m",
					label = "Scum Knife M",
					offset = {
						-38,
						256,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							75,
							75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.melee_special_charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												37,
												37,
												37,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 100,
										},
									},
									max = {
										kind = "fixed",
										value = 1,
									},
									payload = "color",
									scale = "percent",
								},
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
												value = "Hive Scum",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.melee_uses_special_charges",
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
					id = "scum_knife_l",
					label = "Scum Knife L",
					offset = {
						-75,
						256,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							75,
							75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
					},
				},
			},
			offset = {
				0,
				0,
			},
			save_name = "scum_knife",
			scale_anchor = "origin",
			version = 8,
		},
		{
			design_aspect = 2.3703703703703702,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1080,
			},
			follow = {
				camera_strength = 0.5,
			},
			label = "Zealot Until Death",
			localizations = {},
			member_id = "zealot_until_death",
			name = "zealot_until_death",
			nodes = {
				{
					callbacks = {
						value = {
							current = {
								field = "talents.zealot_resist_death.cooldown_progress_percent",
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
												value = "Zealot",
											},
										},
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.cooldown_seconds",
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
					id = "until_death_bar_copy",
					label = "Until Death Bar",
					offset = {
						-50,
						412,
					},
					style = {
						color = {
							255,
							184,
							99,
							255,
						},
						orientation = "center",
						segment_gap = 0,
						segments = 1,
						size = {
							100,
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
							current = {
								field = "talents.zealot_resist_death.active_progress_percent",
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
												value = "Zealot",
											},
										},
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.active_progress_percent",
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
					id = "unkillable_bar",
					label = "Unkillable Bar",
					offset = {
						-50,
						412,
					},
					style = {
						color = {
							255,
							184,
							99,
							255,
						},
						orientation = "center",
						segment_gap = 0,
						segments = 1,
						size = {
							100,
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
							color = {
								kind = "fixed",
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
												value = "Zealot",
											},
										},
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.cooldown_seconds",
												kind = "source",
												source = "player_1",
											},
											op = ">",
											rhs = {
												kind = "fixed",
												value = 0,
											},
										},
										{
											join = "or",
											lhs = {
												field = "talents.zealot_resist_death.active_progress_percent",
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
					id = "border",
					label = "Border",
					offset = {
						-51,
						411,
					},
					style = {
						color = {
							255,
							184,
							99,
							255,
						},
						size = {
							101,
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
												field = "identity.archetype",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "Zealot",
											},
										},
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.cooldown_seconds",
												kind = "source",
												source = "player_1",
											},
											op = ">",
											rhs = {
												kind = "fixed",
												value = 0,
											},
										},
										{
											join = "or",
											lhs = {
												field = "talents.zealot_resist_death.active_progress_percent",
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
					id = "icon",
					label = "Icon",
					offset = {
						-25,
						362,
					},
					style = {
						color = {
							255,
							184,
							99,
							255,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/classes/zealot_terminal_shadow",
					},
				},
				{
					callbacks = {
						value = {
							text = {
								field = "talents.zealot_resist_death.cooldown_seconds",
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
												value = "Zealot",
											},
										},
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.cooldown_seconds",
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
					id = "cooldown",
					label = "Cooldown #",
					offset = {
						-48,
						432,
					},
					style = {
						align = "top_center",
						color = {
							255,
							228,
							195,
							255,
						},
						shadow = true,
						size = {
							100,
							26,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
					},
				},
			},
			offset = {
				0,
				0,
			},
			scale_anchor = "origin",
			version = 8,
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
								value = "Zealot",
							},
						},
					},
				},
				kind = "conditions",
			},
		},
	},
	kind = "folder",
	label = "Crosshair",
	mod_version = 4,
	tags = {
		"Stamina",
		"Dodge",
		"Mag Count",
		"Melee Speciel",
		"Overheat",
		"Peril",
	},
}