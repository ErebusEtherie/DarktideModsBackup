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
	label = "Equipment Compact",
	library_label = "Equipment Compact",
	localizations = {},
	member_id = "equipment_compact",
	mod_version = 3,
	name = "equipment_compact",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						field = "equipment.icon",
						kind = "source",
						options = {
							weapon = "melee",
						},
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
										field = "equipment.ranged_is_equipped",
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
			id = "melee_icon_back_copy",
			label = "Melee Icon Back",
			offset = {
				922,
				358,
			},
			style = {
				color = {
					139,
					234,
					149,
					90,
				},
				size = {
					100,
					35,
				},
			},
			type = "rect",
			values = {
				rotation = 90,
				uv = "flip_x",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						field = "equipment.icon",
						kind = "source",
						options = {
							weapon = "ranged",
						},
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
										field = "equipment.ranged_is_equipped",
										kind = "source",
										source = "player_1",
									},
									op = "false",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "ranged_icon_back",
			label = "Ranged Icon Back",
			offset = {
				922,
				358,
			},
			style = {
				color = {
					137,
					175,
					211,
					171,
				},
				size = {
					100,
					35,
				},
			},
			type = "rect",
			values = {
				rotation = 90,
				uv = "flip_x",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						field = "equipment.icon",
						kind = "source",
						options = {
							weapon = "melee",
						},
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
										field = "equipment.ranged_is_equipped",
										kind = "source",
										source = "player_1",
									},
									op = "false",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "melee_icon_copy",
			label = "Melee Icon",
			offset = {
				870,
				358,
			},
			style = {
				color = {
					255,
					175,
					211,
					171,
				},
				size = {
					161,
					60,
				},
			},
			type = "rect",
			values = {
				rotation = 90,
				uv = "flip_x",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						field = "equipment.icon",
						kind = "source",
						options = {
							weapon = "ranged",
						},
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
										field = "equipment.ranged_is_equipped",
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
			id = "rect_9_copy_copy_copy_2",
			label = "Ranged Icon",
			offset = {
				870,
				358,
			},
			style = {
				color = {
					255,
					234,
					149,
					90,
				},
				size = {
					161,
					60,
				},
			},
			type = "rect",
			values = {
				rotation = 90,
				uv = "flip_x",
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
										field = "equipment.ranged_uses_ammo",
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
			id = "rect_2",
			label = "Mag Counter Glow",
			offset = {
				740,
				317,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					182,
					43,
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
					current = {
						field = "equipment.ammo_rounds_remaining_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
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
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1",
			label = "Ammo Bar",
			offset = {
				756,
				332,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				segment_gap = 2,
				segments = 4,
				size = {
					150,
					12,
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
					text = {
						field = "equipment.ammo_mag_remaining",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "equipment.ammo_reserve",
						kind = "source",
						source = "player_1",
					},
					visible = {
						field = "equipment.ranged_uses_ammo",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "ranged_mag",
			label = "Ranged Mag",
			offset = {
				752,
				305,
			},
			style = {
				align = "center",
				font_size = 20,
				font_type = "mono_tide_bold",
				shadow = true,
				size = {
					168,
					56,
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
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "ammo_reserve_frame",
			label = "Ammo reserve frame",
			offset = {
				757,
				331,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					150,
					13,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "stimms.held_color",
						kind = "source",
						source = "player_1",
					},
					material = {
						field = "stimms.icon",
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
			id = "rect_2_copy_2_copy_copy_copy",
			label = "Stimm Icon",
			offset = {
				177,
				415,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					45,
					45,
				},
			},
			type = "rect",
			values = {
				color_fallback = {
					83,
					255,
					255,
					255,
				},
				material_fallback = "content/ui/materials/icons/pocketables/hud/syringe",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "pocketables.deployable_is_equipped",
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
										245,
										250,
										244,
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
					material = {
						field = "pocketables.icon",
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
			id = "rect_2_copy_2_copy_copy_2_copy",
			label = "Crate Icon",
			offset = {
				177,
				364,
			},
			style = {
				color = {
					255,
					209,
					232,
					206,
				},
				size = {
					45,
					45,
				},
			},
			type = "rect",
			values = {
				color_fallback = {
					84,
					251,
					251,
					251,
				},
				material_fallback = "content/ui/materials/icons/pocketables/hud/ammo_crate",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "device.is_equipped",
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
					material = {
						field = "device.icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "device.held",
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
			id = "rect_8_copy_2_copy_2_copy_copy",
			label = "Auspex Frame",
			offset = {
				533,
				256,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					65,
					65,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/auspex_scanner",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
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
										255,
										234,
										149,
										90,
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
									pct = 1,
								},
							},
							max = {
								field = "blitz.max_count",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							scale = "boolean",
						},
					},
					material = {
						field = "blitz.icon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "rect_1_copy",
			label = "Blitz Icon",
			offset = {
				177,
				311,
			},
			style = {
				color = {
					255,
					174,
					217,
					153,
				},
				size = {
					45,
					45,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					text = {
						field = "blitz.count",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "equipment.ammo_reserve",
						kind = "source",
						source = "player_1",
					},
					visible = {
						field = "equipment.ranged_uses_ammo",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "blitz_count",
			label = "Blitz Count",
			offset = {
				216,
				305,
			},
			style = {
				align = "center",
				font_size = 20,
				font_type = "mono_tide_bold",
				shadow = true,
				size = {
					168,
					56,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
				text = "Text",
				text2 = "/",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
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
										80,
										234,
										149,
										90,
									},
									pct = 0,
								},
								{
									color = {
										49,
										175,
										211,
										171,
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
			id = "rect_2_copy_2",
			label = "Blitz Inner Shadow",
			offset = {
				211,
				315,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					179,
					44,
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
										222,
										244,
										170,
										117,
									},
									pct = 0,
								},
								{
									color = {
										49,
										175,
										211,
										171,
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
						field = "blitz.progress_percent_to_next_charge",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "blitz.count",
										kind = "source",
										source = "player_1",
									},
									op = "<",
									rhs = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
									},
								},
								{
									join = "and",
									lhs = {
										field = "blitz.is_refilling",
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
			id = "progress_bar_2_copy",
			label = "Blitz Charge Bar",
			offset = {
				251,
				319,
			},
			style = {
				bg_color = {
					69,
					0,
					0,
					0,
				},
				color = {
					208,
					136,
					181,
					131,
				},
				orientation = "left_right",
				segment_gap = 3,
				segments = 2,
				size = {
					100,
					8,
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
								field = "blitz.progress_percent_to_next_charge",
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
									pct = 100,
								},
							},
							max = {
								kind = "fixed",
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
										field = "blitz.count",
										kind = "source",
										source = "player_1",
									},
									op = "<",
									rhs = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
									},
								},
								{
									join = "and",
									lhs = {
										field = "blitz.is_refilling",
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
			id = "blitz_charge_frame",
			label = "Blitz Charge Frame",
			offset = {
				250,
				318,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					101,
					9,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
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
										255,
										234,
										149,
										90,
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
									pct = 1,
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
						field = "blitz.count",
						kind = "source",
						source = "player_1",
					},
					max = {
						field = "blitz.max_count",
						kind = "source",
						source = "player_1",
					},
					segments = {
						field = "blitz.max_count",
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
			id = "progress_bar_1_copy_copy",
			label = "Blitz Counter Bar",
			offset = {
				225,
				332,
			},
			style = {
				color = {
					255,
					245,
					180,
					55,
				},
				orientation = "left_right",
				segment_gap = 2,
				segments = 2,
				size = {
					150,
					12,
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
			id = "blitz_frame_frame_copy",
			label = "Blitz Frame Frame",
			offset = {
				223,
				331,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					152,
					13,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin",
				rotation = 0,
			},
		},
	},
	offset = {
		-566,
		161,
	},
	save_name = "equipment_compact",
	screen_anchor = "bottom",
	summary = "Contains Ammo, Blitz, Crate, Stim and Weapon around the vitals",
	tags = {
		"Equipment",
	},
	version = 8,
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
					negate = true,
					op = "true",
				},
				{
					join = "and",
					lhs = {
						field = "state.hogtied",
						kind = "source",
						source = "player_1",
					},
					negate = true,
					op = "true",
				},
			},
		},
		kind = "conditions",
	},
}