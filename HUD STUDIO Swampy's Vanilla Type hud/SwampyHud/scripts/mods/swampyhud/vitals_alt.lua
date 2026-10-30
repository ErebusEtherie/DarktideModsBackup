return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Vitals alt",
	library_label = "Vitals alt",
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
				399,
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
				384,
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
						kind = "fixed",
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
				400,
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
				293,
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
				338,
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
				317,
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
				317,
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
				361,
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
			id = "ability_count",
			label = "Ability Count",
			offset = {
				-39,
				289,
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
						kind = "fixed",
					},
					outline_color = {
						kind = "fixed",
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
				-151,
				449,
			},
			style = {
				bg_color = {
					140,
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
					300,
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
					},
					current = {
						field = "status.corruption_percent",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						kind = "fixed",
					},
					outline_color = {
						kind = "fixed",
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
				-151,
				449,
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
					300,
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
						kind = "thresholds",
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
				-151,
				448,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					301,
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
						kind = "fixed",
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
				158,
				449,
			},
			style = {
				align = "center_left",
				font_size = 32,
				shadow = true,
				size = {
					85,
					24,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			id = "health_symbol",
			label = "Health Symbol",
			offset = {
				-208,
				435,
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
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					current = {
						field = "status.toughness_percent",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						kind = "fixed",
					},
				},
			},
			id = "progress_bar_1_copy_copy_2_copy_3_copy_2_copy",
			label = "Toughness Bar",
			offset = {
				-252,
				491,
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
			id = "rect_1_copy_copy_copy",
			label = "Health Symbol",
			offset = {
				-200,
				442,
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
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					current = {
						field = "status.toughness_gold",
						kind = "source",
						source = "player_spectated",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						kind = "fixed",
					},
				},
			},
			id = "toughness_bar",
			label = "Toughness Bar",
			offset = {
				-252,
				491,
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
				-309,
				477,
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
				-301,
				485,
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
						kind = "fixed",
					},
					text = {
						kind = "fixed",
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
				255,
				453,
			},
			style = {
				align = "center_left",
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
						kind = "fixed",
					},
				},
			},
			id = "text_1_copy",
			label = "Toughness",
			offset = {
				260,
				491,
			},
			style = {
				align = "center_left",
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
					24,
				},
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
				-252,
				491,
			},
			style = {
				color = {
					255,
					100,
					190,
					216,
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
					text = {
						kind = "fixed",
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
						kind = "conditions",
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
						kind = "fixed",
					},
					text2 = {
						kind = "fixed",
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
						kind = "conditions",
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
	save_name = "vitals_alt",
	scale_anchor = "bottom",
	screen_anchor = "bottom",
	summary = "Contains Health, Toughness and Ability",
	tags = {
		"Health|Toughnesss|Ability",
	},
	version = 4,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
		on = false,
	},
}