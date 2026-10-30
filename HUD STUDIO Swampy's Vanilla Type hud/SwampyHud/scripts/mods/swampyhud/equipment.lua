return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	export_mod = "SwampyHud",
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Equipment",
	localizations = {},
	name = "equipment",
	nodes = {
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
			id = "rect_8_copy_2_copy_2_copy",
			label = "Auspex Frame",
			offset = {
				-111,
				83,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					75,
					75,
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
								field = "pocketables.deployable_is_equipped",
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
			id = "rect_2_copy_2_copy_2",
			label = "Crate Inner Shadow",
			offset = {
				-32,
				32,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					300,
					50,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/gradients/gradient_vertical",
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
						field = "stimms.held",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_2_copy_2_copy_copy",
			label = "Stimm Icon",
			offset = {
				59,
				4,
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
						field = "pocketables.deployable_is_held",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_2_copy_2_copy_copy_2",
			label = "Crate Icon",
			offset = {
				-24,
				4,
			},
			style = {
				color = {
					255,
					209,
					232,
					206,
				},
				size = {
					75,
					75,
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
						kind = "fixed",
						thresholds = {
							current = {
								field = "equipment.ranged_is_equipped",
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
			id = "pocketable_frame",
			label = "Pocketable Frame",
			offset = {
				-32,
				20,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					300,
					60,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin_detailed_01",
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
								field = "equipment.ranged_is_equipped",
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
			id = "rect_8_copy_copy_copy_copy",
			label = "Ranged Frame",
			offset = {
				-32,
				80,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					300,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin_detailed_01",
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
								field = "equipment.ranged_is_equipped",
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
			id = "rect_2",
			label = "Ranged Inner Shadow",
			offset = {
				-32,
				80,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					300,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/inner_shadow_medium",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								field = "equipment.melee_is_equipped",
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
										255,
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
					material = {
						field = "equipment.ranged_icon",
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
			id = "ranged_icon_back_copy",
			label = "Ranged Icon Back",
			offset = {
				168,
				92,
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
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								field = "equipment.ranged_is_equipped",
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
							payload = "color",
							scale = "boolean",
						},
					},
					material = {
						field = "equipment.melee_icon",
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
										field = "equipment.ranged_is_equipped",
										kind = "source",
										source = "player_1",
									},
									op = "false",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "melee_icon",
			label = "Melee Icon",
			offset = {
				106,
				91,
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
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								field = "equipment.melee_is_equipped",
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
										255,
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
					material = {
						field = "equipment.melee_icon",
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
			id = "melee_icon_back_copy_copy",
			label = "Melee Icon Back",
			offset = {
				168,
				92,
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
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								field = "equipment.ranged_is_equipped",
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
					material = {
						field = "equipment.ranged_icon",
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
										field = "equipment.ranged_is_equipped",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy_copy_2_copy",
			label = "Ranged Icon",
			offset = {
				106,
				91,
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
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.ranged_is_equipped",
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
					material = {
						field = "equipment.ranged_icon",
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
									negate = true,
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy_copy",
			label = "Ranged Icon no ammo",
			offset = {
				-7,
				85,
			},
			style = {
				color = {
					255,
					175,
					211,
					171,
				},
				size = {
					250,
					85,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.ranged_is_equipped",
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
									pct = 100,
								},
								{
									color = {
										255,
										152,
										195,
										154,
									},
									pct = 90,
								},
								{
									color = {
										255,
										233,
										174,
										133,
									},
									pct = 70,
								},
								{
									color = {
										255,
										221,
										133,
										72,
									},
									pct = 50,
								},
								{
									color = {
										255,
										218,
										57,
										41,
									},
									pct = 30,
								},
								{
									color = {
										255,
										215,
										33,
										33,
									},
									pct = 15,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							scale = "boolean",
						},
					},
					font_size = {
						body = "",
						field = "ability.progress_percent_to_max_charges",
						kind = "fixed",
						source = "player_1",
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
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.charges",
										kind = "source",
										source = "player_1",
									},
									op = "==",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "text_1_copy",
			label = "Ranged Mag",
			offset = {
				-31,
				83,
			},
			style = {
				align = "center_center",
				font_size = 30,
				font_type = "mono_tide_bold",
				shadow = true,
				size = {
					171,
					77,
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
								field = "equipment.ranged_is_equipped",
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
			id = "ammo_reserve_frame_copy",
			label = "Ammo reserve frame",
			offset = {
				-20,
				159,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					277,
					15,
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
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "equipment.ranged_is_equipped",
								kind = "source",
								source = "player_1",
								value = true,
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
										175,
										211,
										171,
									},
									pct = 0,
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
						field = "equipment.ammo_rounds_remaining_percent",
						kind = "source",
						source = "player_1",
					},
					segments = {
						field = "equipment.ammo_mag_max",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "progress_bar_1_copy",
			label = "Ammo reserve",
			offset = {
				-19,
				160,
			},
			style = {
				color = {
					255,
					120,
					220,
					255,
				},
				segment_gap = 2,
				segments = 4,
				size = {
					275,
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
							payload = "color",
							scale = "boolean",
						},
					},
				},
			},
			id = "blitz_counter_glow",
			label = "Blitz Counter Glow",
			offset = {
				151,
				-16,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					52,
					105,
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
							current = {
								field = "blitz.progress_percent_to_next_charge",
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
									pct = 100,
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
			id = "blitz_charge_shadow",
			label = "Blitz Charge Shadow",
			offset = {
				132,
				-16,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					44,
					105,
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
			id = "rect_2_copy_2_copy_4_copy",
			label = "Blitz Inner Shadow",
			offset = {
				193,
				0,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					74,
					74,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/inner_shadow_medium",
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
			id = "rect_8_copy_2_copy_copy",
			label = "Blitz Frame",
			offset = {
				193,
				0,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					74,
					74,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin_detailed_02",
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
			id = "blitz_frame_frame",
			label = "Blitz Frame Frame",
			offset = {
				166,
				-1,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					21,
					74,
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
										175,
										211,
										171,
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
						field = "blitz.is_ready",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "progress_bar_1_copy",
			label = "Blitz Counter Bar",
			offset = {
				167,
				0,
			},
			style = {
				color = {
					255,
					245,
					180,
					55,
				},
				orientation = "bottom_top",
				segment_gap = 2,
				size = {
					20,
					74,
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
				},
			},
			id = "blitz_charge_frame_copy",
			label = "Blitz Charge Frame",
			offset = {
				147,
				-1,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					13,
					75,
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
				},
			},
			id = "progress_bar_2",
			label = "Blitz Charge Bar",
			offset = {
				148,
				0,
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
				orientation = "bottom_top",
				segment_gap = 3,
				segments = 1,
				size = {
					12,
					74,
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
										175,
										211,
										171,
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
			id = "rect_1",
			label = "Blitz Icon",
			offset = {
				195,
				3,
			},
			style = {
				color = {
					255,
					174,
					217,
					153,
				},
				size = {
					73,
					73,
				},
			},
			type = "rect",
			values = {},
		},
	},
	offset = {
		945,
		450,
	},
	scale_anchor = "bottom_right",
	screen_anchor = "bottom",
	summary = "Contains weapon, ammo, blitz, stim, and crates",
	tags = {
		"Equipment",
	},
	version = 2,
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