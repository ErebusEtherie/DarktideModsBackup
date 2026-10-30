return {
	deleted_nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.toughness_percent",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										65,
										65,
									},
									pct = 0,
								},
								{
									color = {
										255,
										100,
										190,
										216,
									},
									pct = 1,
								},
								{
									color = {
										255,
										255,
										233,
										107,
									},
									pct = 101,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "percent",
						},
					},
				},
			},
			id = "toughness_symbol_copy",
			label = "Toughness Symbol",
			offset = {
				-173,
				444,
			},
			style = {
				color = {
					255,
					100,
					190,
					216,
				},
				size = {
					35,
					35,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/cosmetics/categories/upper_body",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.toughness_percent",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										100,
										190,
										216,
									},
									pct = 1,
								},
								{
									color = {
										255,
										255,
										233,
										107,
									},
									pct = 101,
								},
								{
									color = {
										255,
										255,
										65,
										65,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "percent",
						},
					},
				},
			},
			id = "toughness_symbol",
			label = "Toughness Symbol",
			offset = {
				-181,
				436,
			},
			style = {
				color = {
					255,
					100,
					190,
					216,
				},
				size = {
					50,
					50,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/circular_frame_selected",
			},
		},
		{
			id = "rect_1_copy_copy_copy",
			label = "Health Symbol",
			offset = {
				-301,
				479,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					35,
					35,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/communication_wheel/icons/health",
			},
		},
		{
			id = "health_symbol",
			label = "Health Symbol",
			offset = {
				-309,
				472,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/circular_frame_selected",
			},
		},
	},
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	edited = true,
	export_mod = "SwampyHud",
	folder = "deleted_items_folder",
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Vitals alt",
	localizations = {},
	name = "vitals_alt",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										57,
										57,
									},
									pct = 100,
								},
								{
									color = {
										255,
										234,
										135,
										135,
									},
									pct = 10,
								},
								{
									color = {
										255,
										74,
										74,
										74,
									},
									pct = 0,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_1",
								value = 100,
							},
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
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_2_copy_copy_copy",
			label = "Skit Glow",
			offset = {
				-129,
				350,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					251,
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
						kind = "thresholds",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										57,
										57,
									},
									pct = 100,
								},
								{
									color = {
										255,
										234,
										135,
										135,
									},
									pct = 10,
								},
								{
									color = {
										255,
										74,
										74,
										74,
									},
									pct = 0,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_1",
								value = 100,
							},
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
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_2_copy_copy_copy_copy",
			label = "Skit Glow",
			offset = {
				-144,
				335,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					282,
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
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										255,
										255,
										57,
										57,
									},
									pct = 100,
								},
								{
									color = {
										255,
										234,
										135,
										135,
									},
									pct = 90,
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
						field = "ability.progress_percent_to_max_charges",
						kind = "source",
						source = "player_1",
					},
					max = {
						field = "ability.max_charges",
						kind = "fixed",
						source = "player_1",
					},
					segments = {
						field = "ability.max_charges",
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
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1_copy_copy_copy_2",
			label = "Skitari cap",
			offset = {
				-128,
				351,
			},
			style = {
				color = {
					255,
					120,
					220,
					255,
				},
				segment_gap = 2,
				segments = 2,
				size = {
					250,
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
						thresholds = {
							current = {
								field = "blitz.is_equipped",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										222,
										236,
										133,
										60,
									},
									pct = 0,
								},
								{
									color = {
										255,
										152,
										195,
										154,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "boolean",
						},
					},
				},
			},
			id = "vitals_frame",
			label = "Vitals Frame",
			offset = {
				-343,
				433,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					682,
					90,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin_detailed_02",
				rotation = 0,
			},
		},
		{
			id = "rect_1",
			offset = {
				-344,
				417,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					682,
					48,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/gradients/gradient_vertical",
				uv = "flip_none",
			},
		},
		{
			id = "rect_1_copy",
			offset = {
				-344,
				465,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					682,
					72,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/gradients/gradient_vertical",
				uv = "flip_y",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										116,
										129,
										129,
										129,
									},
									pct = 0,
								},
								{
									color = {
										156,
										239,
										115,
										115,
									},
									pct = 15,
								},
								{
									color = {
										255,
										255,
										103,
										103,
									},
									pct = 90,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_spectated",
								value = 100,
							},
							scale = "percent",
						},
					},
					material = {
						field = "ability.icon",
						kind = "fixed",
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
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_1_copy_copy_copy_2_copy_copy",
			label = "Ability Glow",
			offset = {
				-90,
				260,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					180,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/stamina_glow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 1,
								},
								{
									color = {
										158,
										91,
										91,
										91,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										180,
										120,
									},
									pct = 4,
								},
								{
									color = {
										255,
										255,
										120,
										120,
									},
									pct = 5,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "number",
						},
					},
					material = {
						field = "ability.icon",
						kind = "source",
						source = "player_spectated",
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
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_1_copy_copy",
			label = "Ability Icon",
			offset = {
				-39,
				305,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					80,
					80,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/system/page_indicator_02_idle",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 1,
								},
								{
									color = {
										158,
										91,
										91,
										91,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										180,
										120,
									},
									pct = 4,
								},
								{
									color = {
										255,
										255,
										120,
										120,
									},
									pct = 5,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "number",
						},
					},
					material = {
						field = "ability.icon_frame_glow",
						kind = "source",
						source = "player_spectated",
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
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_1_copy_copy_copy",
			label = "Ability Shine",
			offset = {
				-57,
				284,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					119,
					125,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/system/page_indicator_02_idle",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										158,
										91,
										91,
										91,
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
									pct = 1,
								},
								{
									color = {
										255,
										255,
										180,
										120,
									},
									pct = 4,
								},
								{
									color = {
										255,
										255,
										120,
										120,
									},
									pct = 5,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "number",
						},
					},
					material = {
						field = "ability.icon_frame",
						kind = "source",
						source = "player_spectated",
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
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "ability_frame",
			label = "Ability frame",
			offset = {
				-57,
				284,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					116,
					125,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/system/page_indicator_02_idle",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 99,
								},
								{
									color = {
										0,
										120,
										220,
										255,
									},
									pct = 100,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_spectated",
								value = 100,
							},
							scale = "percent",
						},
					},
					text = {
						field = "ability.cooldown_seconds_to_next_charge",
						kind = "source",
						source = "player_spectated",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.cooldown_seconds_to_next_charge",
										kind = "source",
										source = "player_1",
									},
									op = ">=",
									rhs = {
										kind = "fixed",
										value = 0.20000000000000001,
									},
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
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "text_1_copy_copy_copy",
			label = "Ability Timer",
			offset = {
				-47,
				328,
			},
			style = {
				align = "center",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 30,
				shadow = true,
				size = {
					97,
					31,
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
					text = {
						field = "ability.charges",
						kind = "source",
						source = "player_spectated",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_1",
									},
									op = ">",
									rhs = {
										kind = "fixed",
										value = 1,
									},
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
										value = "Skitarius",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "text_1",
			label = "Ability Count",
			offset = {
				-39,
				256,
			},
			style = {
				align = "center_center",
				shadow = true,
				size = {
					73,
					65,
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
						thresholds = {
							list = {
								{
									color = {
										255,
										100,
										190,
										216,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										233,
										107,
									},
									pct = 101,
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
						field = "status.toughness_percent",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_1",
					},
					segments = {
						field = "status.wounds_max",
						kind = "fixed",
						source = "player_1",
					},
				},
			},
			id = "progress_bar_1_copy_copy_2_copy_3_copy_2_copy",
			label = "Toughness Bar",
			offset = {
				-264,
				455,
			},
			style = {
				bg_color = {
					0,
					255,
					255,
					255,
				},
				color = {
					255,
					100,
					190,
					216,
				},
				fill_flip = "flip_y",
				orientation = "left_right",
				outline_color = {
					208,
					187,
					212,
					184,
				},
				rotation = 0,
				segment_gap = 3,
				segments = 1,
				shape = "straight",
				size = {
					524,
					48,
				},
				thresholds = {
					{
						color = {
							255,
							243,
							87,
							87,
						},
						pct = 0,
					},
					{
						color = {
							255,
							245,
							245,
							245,
						},
						pct = 25,
					},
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
								field = "status.toughness_percent",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										65,
										65,
									},
									pct = 0,
								},
								{
									color = {
										255,
										120,
										220,
										255,
									},
									pct = 1,
								},
								{
									color = {
										255,
										255,
										233,
										107,
									},
									pct = 101,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
				},
			},
			id = "toughness_border",
			label = "Toughness Border",
			offset = {
				-265,
				453,
			},
			style = {
				color = {
					255,
					100,
					190,
					216,
				},
				size = {
					525,
					49,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/frame_tile_1px",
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
										255,
										255,
										255,
									},
									pct = 20,
								},
								{
									color = {
										255,
										250,
										39,
										39,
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
					current = {
						field = "status.health_percent",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_1",
					},
					outline_color = {
						kind = "fixed",
						thresholds = {
							list = {
								{
									color = {
										208,
										136,
										181,
										131,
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
						field = "status.wounds_max",
						kind = "source",
						source = "player_spectated",
					},
				},
			},
			id = "progress_bar_1_copy_copy_2_copy",
			label = "Health bar",
			offset = {
				-252,
				467,
			},
			style = {
				bg_color = {
					230,
					0,
					0,
					0,
				},
				color = {
					208,
					255,
					255,
					255,
				},
				orientation = "right_left",
				outline_color = {
					208,
					136,
					181,
					131,
				},
				segment_gap = 2,
				shape = "straight",
				size = {
					500,
					24,
				},
				thresholds = {
					{
						color = {
							255,
							243,
							87,
							87,
						},
						pct = 0,
					},
					{
						color = {
							255,
							245,
							245,
							245,
						},
						pct = 25,
					},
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
						thresholds = {
							list = {
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 80,
								},
								{
									color = {
										255,
										253,
										242,
										177,
									},
									pct = 60,
								},
								{
									color = {
										255,
										240,
										139,
										41,
									},
									pct = 40,
								},
								{
									color = {
										255,
										250,
										39,
										39,
									},
									pct = 20,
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
						field = "status.corruption_percent",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_1",
					},
					outline_color = {
						kind = "fixed",
						thresholds = {
							list = {
								{
									color = {
										208,
										136,
										181,
										131,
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
						field = "status.wounds_max",
						kind = "source",
						source = "player_spectated",
					},
				},
			},
			id = "curruption_bar",
			label = "Curruption bar",
			offset = {
				-252,
				467,
			},
			style = {
				bg_color = {
					0,
					0,
					0,
					0,
				},
				color = {
					208,
					208,
					50,
					206,
				},
				fill_material = "content/ui/materials/buttons/background_selected_edge",
				orientation = "left_right",
				outline_color = {
					208,
					136,
					181,
					131,
				},
				segment_gap = 2,
				shape = "straight",
				size = {
					500,
					24,
				},
				thresholds = {
					{
						color = {
							255,
							243,
							87,
							87,
						},
						pct = 0,
					},
					{
						color = {
							255,
							245,
							245,
							245,
						},
						pct = 25,
					},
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
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										250,
										39,
										39,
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
									pct = 20,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
				},
			},
			id = "health_border",
			label = "Health Border",
			offset = {
				-252,
				466,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					501,
					25,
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
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
						thresholds = {
							current = {
								kind = "fixed",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 90,
								},
								{
									color = {
										255,
										253,
										242,
										177,
									},
									pct = 75,
								},
								{
									color = {
										255,
										240,
										139,
										41,
									},
									pct = 50,
								},
								{
									color = {
										255,
										250,
										39,
										39,
									},
									pct = 25,
								},
							},
							max = {
								body = "",
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							scale = "percent",
						},
					},
					text = {
						field = "status.health",
						kind = "source",
						source = "player_spectated",
					},
				},
			},
			id = "text_1_copy_2",
			label = "Health",
			offset = {
				-41,
				499,
			},
			style = {
				align = "center_center",
				font_size = 32,
				shadow = true,
				size = {
					85,
					31,
				},
				visible = false,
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
						thresholds = {
							list = {
								{
									color = {
										255,
										100,
										190,
										216,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										233,
										107,
									},
									pct = 101,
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
						field = "status.toughness_gold",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_1",
					},
					segments = {
						field = "status.wounds_max",
						kind = "fixed",
						source = "player_1",
					},
				},
			},
			id = "toughness_bar",
			label = "Toughness Bar",
			offset = {
				-127,
				450,
			},
			style = {
				bg_color = {
					0,
					255,
					255,
					255,
				},
				color = {
					255,
					255,
					233,
					107,
				},
				orientation = "left_right",
				outline_color = {
					208,
					187,
					212,
					184,
				},
				rotation = 0,
				segment_gap = 3,
				segments = 1,
				shape = "straight",
				size = {
					250,
					24,
				},
				thresholds = {
					{
						color = {
							255,
							243,
							87,
							87,
						},
						pct = 0,
					},
					{
						color = {
							255,
							245,
							245,
							245,
						},
						pct = 25,
					},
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
						thresholds = {
							current = {
								field = "status.toughness_percent",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										120,
										220,
										255,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										233,
										107,
									},
									pct = 101,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "percent",
						},
					},
					text = {
						field = "status.toughness",
						kind = "fixed",
						source = "player_1",
					},
					text2 = {
						field = "status.toughness_gold",
						kind = "source",
						source = "player_spectated",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "status.toughness_gold",
										kind = "source",
										source = "player_1",
									},
									op = ">",
									rhs = {
										kind = "fixed",
										value = 1,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "text_1_copy_copy_2",
			label = "Toughness Gold",
			offset = {
				6,
				413,
			},
			style = {
				align = "center_center",
				color = {
					255,
					255,
					233,
					107,
				},
				font_size = 32,
				shadow = true,
				size = {
					100,
					30,
				},
				visible = false,
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				text = "+",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "status.toughness_percent",
								kind = "source",
								source = "player_spectated",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										120,
										220,
										255,
									},
									pct = 1,
								},
								{
									color = {
										255,
										255,
										65,
										65,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
					text = {
						field = "status.toughness_regular",
						kind = "source",
						source = "player_spectated",
					},
					text2 = {
						field = "status.toughness_gold",
						kind = "fixed",
						source = "player_1",
					},
				},
			},
			id = "text_1_copy",
			label = "Toughness",
			offset = {
				-50,
				413,
			},
			style = {
				align = "center_center",
				color = {
					255,
					108,
					219,
					199,
				},
				font_size = 32,
				shadow = true,
				size = {
					100,
					30,
				},
				visible = false,
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				text = "Text",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					text = {
						field = "state.seconds_until_rescuable",
						kind = "fixed",
						source = "player_4",
					},
					text2 = {
						field = "state.seconds_until_rescuable",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.dead",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
							},
						},
						field = "state.dead",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "text_4_copy_copy",
			label = "Rescue In...",
			offset = {
				-215,
				319,
			},
			style = {
				align = "center_center",
				color = {
					255,
					180,
					196,
					181,
				},
				font_size = 48,
				font_type = "mono_tide_bold",
				size = {
					425,
					91,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				text = "Rescue: ",
				text3 = " sec",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					text = {
						field = "state.seconds_until_rescuable",
						kind = "fixed",
						source = "player_4",
					},
					text2 = {
						field = "state.seconds_until_rescuable",
						kind = "fixed",
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.hogtied",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
							},
						},
						field = "state.dead",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "text_4_copy",
			label = "Can be rescued",
			offset = {
				-214,
				317,
			},
			style = {
				align = "center_center",
				color = {
					255,
					180,
					196,
					181,
				},
				font_size = 48,
				font_type = "mono_tide_bold",
				size = {
					425,
					90,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				text = "Can be rescued",
				text3 = " ",
			},
		},
	},
	offset = {
		2,
		88,
	},
	scale_anchor = "bottom",
	summary = "Contains Health, Toughness and Ability",
	tags = {
		"Health|Toughnesss|Ability",
	},
	trashed_from = "Main Hud",
	version = 4,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
		on = false,
	},
}