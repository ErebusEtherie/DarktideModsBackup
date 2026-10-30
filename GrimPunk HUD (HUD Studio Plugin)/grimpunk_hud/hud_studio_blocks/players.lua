return {
	blocks = {
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 2 (showcase)",
			localizations = {},
			member_id = "player_2_showcase",
			name = "player_2_showcase",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "progress_bar_1_copy",
					label = "Health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_shadow_color = {
							139,
							217,
							255,
							213,
						},
						segment_gap = 4,
						size = {
							207,
							10,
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
								source = "player_1",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-76,
						188,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							207,
							10,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
												120,
												220,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												222,
												41,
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-76,
						179,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							125,
							225,
							234,
						},
						fill_fit = "reveal",
						size = {
							207,
							6,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							max = {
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
												field = "state.downed",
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
						},
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							207,
							10,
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
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_1",
							},
							text2 = {
								kind = "fixed",
							},
							text3 = {
								kind = "fixed",
							},
							text5 = {
								field = "profile.level",
								kind = "source",
								source = "player_1",
							},
							text7 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-77,
						159,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							400,
							18,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode5 = "fixed",
						mode7 = "fixed",
						text = "Text",
						text2 = "RimPunk",
						text4 = " - ",
						text6 = " (+",
						text8 = ")",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "pocketables.color",
								kind = "source",
								source = "player_1",
							},
							material = {
								field = "pocketables.icon_small",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-55,
						203,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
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
								field = "stimms.icon_small",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy_2_copy_copy",
					label = "Stimm Icon",
					offset = {
						-38,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_syringe_ability",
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
										field = "blitz.count",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												186,
												61,
											},
											pct = 1,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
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
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.max_count",
												kind = "source",
												source = "player_1",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 12,
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy",
					label = "Blitz Icon",
					offset = {
						61,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												228,
												182,
												84,
											},
											pct = 25,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2",
					label = "Ammo Icon",
					offset = {
						76,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ammo_rounds_remaining_percent",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "ammo_percent",
					label = "Ammo Percent",
					offset = {
						86,
						202,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "%",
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
								field = "state.seconds_until_rescuable",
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
					id = "text_4_copy",
					label = "Rescue In...",
					offset = {
						-129,
						221,
					},
					players = {
						player_1 = {
							dead = true,
						},
					},
					style = {
						align = "right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							260,
							16,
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
					id = "corner_lines_copy_copy",
					label = "Corner Lines",
					offset = {
						-82,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							227,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy_copy",
					label = "Inner Glow",
					offset = {
						-81,
						157,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							226,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy_copy",
					label = "Outer Glow",
					offset = {
						-89,
						149,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							241,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait",
					label = "Portrait",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 92,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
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
												field = "state.requires_help",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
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
						},
					},
					id = "need_help_background",
					label = "Need Help Background",
					offset = {
						-168,
						159,
					},
					style = {
						color = {
							191,
							0,
							0,
							0,
						},
						size = {
							78,
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "state.status_color",
								kind = "source",
								source = "player_1",
							},
							material = {
								field = "state.status_icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.requires_help",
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
						},
					},
					id = "need_help_icon",
					label = "Need Help Icon",
					offset = {
						-177,
						140,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							97,
							97,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "corner_lines_copy",
					label = "Corner Lines",
					offset = {
						-172,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							87,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy",
					label = "Inner Glow",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy",
					label = "Outer Glow",
					offset = {
						-179,
						148,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							101,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					label = "Ability Icon",
					offset = {
						-104,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							36,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/talents/veteran_2/veteran_2_combat",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2_copy",
					label = "Ability Frame",
					offset = {
						-110,
						197,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							54,
							49,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/hex_frame_glow",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame",
					label = "Ability Frame",
					offset = {
						-112,
						193,
					},
					style = {
						color = {
							255,
							85,
							194,
							89,
						},
						size = {
							58,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2",
					label = "Ability Frame",
					offset = {
						-105,
						202,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							44,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_combat_highlight",
					},
				},
			},
			offset = {
				-731,
				115,
			},
			rate_cap = "data",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				on = false,
				source = "player_1",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 3 (showcase)",
			localizations = {},
			member_id = "player_3_showcase",
			name = "player_3_showcase",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "progress_bar_1_copy",
					label = "Health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_shadow_color = {
							139,
							217,
							255,
							213,
						},
						segment_gap = 4,
						size = {
							207,
							10,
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
								source = "player_1",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-76,
						188,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							207,
							10,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
												120,
												220,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												222,
												41,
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-76,
						179,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							125,
							225,
							234,
						},
						fill_fit = "reveal",
						size = {
							207,
							6,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							max = {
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
												field = "state.downed",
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
						},
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							207,
							10,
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
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_1",
							},
							text2 = {
								kind = "fixed",
							},
							text3 = {
								kind = "fixed",
							},
							text5 = {
								field = "profile.level",
								kind = "source",
								source = "player_1",
							},
							text7 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-77,
						159,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							400,
							18,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode5 = "fixed",
						mode7 = "fixed",
						text = "Text",
						text2 = " StimPunk",
						text4 = " - ",
						text6 = " (+",
						text8 = ")",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "pocketables.color",
								kind = "source",
								source = "player_1",
							},
							material = {
								field = "pocketables.icon_small",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-55,
						203,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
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
								field = "stimms.icon_small",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy_2_copy_copy",
					label = "Stimm Icon",
					offset = {
						-38,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_syringe_ability",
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
										field = "blitz.count",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												186,
												61,
											},
											pct = 1,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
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
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.max_count",
												kind = "source",
												source = "player_1",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 12,
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy",
					label = "Blitz Icon",
					offset = {
						61,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												228,
												182,
												84,
											},
											pct = 25,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2",
					label = "Ammo Icon",
					offset = {
						76,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ammo_rounds_remaining_percent",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "ammo_percent",
					label = "Ammo Percent",
					offset = {
						86,
						202,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "%",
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
								field = "state.seconds_until_rescuable",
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
					id = "text_4_copy",
					label = "Rescue In...",
					offset = {
						-129,
						221,
					},
					players = {
						player_1 = {
							dead = true,
						},
					},
					style = {
						align = "right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							260,
							16,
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
					id = "corner_lines_copy_copy",
					label = "Corner Lines",
					offset = {
						-82,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							227,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy_copy",
					label = "Inner Glow",
					offset = {
						-81,
						157,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							226,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy_copy",
					label = "Outer Glow",
					offset = {
						-89,
						149,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							241,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait",
					label = "Portrait",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 92,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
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
												field = "state.requires_help",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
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
						},
					},
					id = "need_help_background",
					label = "Need Help Background",
					offset = {
						-168,
						159,
					},
					style = {
						color = {
							191,
							0,
							0,
							0,
						},
						size = {
							78,
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "state.status_color",
								kind = "source",
								source = "player_1",
							},
							material = {
								field = "state.status_icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.requires_help",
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
						},
					},
					id = "need_help_icon",
					label = "Need Help Icon",
					offset = {
						-177,
						140,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							97,
							97,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "corner_lines_copy",
					label = "Corner Lines",
					offset = {
						-172,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							87,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy",
					label = "Inner Glow",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy",
					label = "Outer Glow",
					offset = {
						-179,
						148,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							101,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					label = "Ability Icon",
					offset = {
						-104,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							36,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/talents/veteran_2/veteran_2_combat",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2_copy",
					label = "Ability Frame",
					offset = {
						-110,
						197,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							54,
							49,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/hex_frame_glow",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame",
					label = "Ability Frame",
					offset = {
						-112,
						193,
					},
					style = {
						color = {
							255,
							85,
							194,
							89,
						},
						size = {
							58,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2",
					label = "Ability Frame",
					offset = {
						-105,
						202,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							44,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_combat_highlight",
					},
				},
			},
			offset = {
				-731,
				21,
			},
			rate_cap = "data",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				on = false,
				source = "player_1",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 4 (showcase)",
			localizations = {},
			member_id = "player_4_showcase",
			name = "player_4_showcase",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "progress_bar_1_copy",
					label = "Health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_shadow_color = {
							139,
							217,
							255,
							213,
						},
						segment_gap = 4,
						size = {
							207,
							10,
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
								source = "player_1",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-76,
						188,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							207,
							10,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
												120,
												220,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												222,
												41,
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-76,
						179,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							125,
							225,
							234,
						},
						fill_fit = "reveal",
						size = {
							207,
							6,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							max = {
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
												field = "state.downed",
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
						},
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							207,
							10,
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
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_1",
							},
							text2 = {
								kind = "fixed",
							},
							text3 = {
								kind = "fixed",
							},
							text5 = {
								field = "profile.level",
								kind = "source",
								source = "player_1",
							},
							text7 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-77,
						159,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							400,
							18,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode5 = "fixed",
						mode7 = "fixed",
						text = "Text",
						text2 = " WimPunk",
						text4 = " - ",
						text6 = " (+",
						text8 = ")",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "pocketables.color",
								kind = "source",
								source = "player_1",
							},
							material = {
								field = "pocketables.icon_small",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-55,
						203,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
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
								field = "stimms.icon_small",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy_2_copy_copy",
					label = "Stimm Icon",
					offset = {
						-38,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_syringe_ability",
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
										field = "blitz.count",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												186,
												61,
											},
											pct = 1,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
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
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.max_count",
												kind = "source",
												source = "player_1",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 12,
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2_copy",
					label = "Blitz Icon",
					offset = {
						61,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												228,
												182,
												84,
											},
											pct = 25,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "rect_2",
					label = "Ammo Icon",
					offset = {
						76,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ammo_rounds_remaining_percent",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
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
					id = "ammo_percent",
					label = "Ammo Percent",
					offset = {
						86,
						202,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "%",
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
								field = "state.seconds_until_rescuable",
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
					id = "text_4_copy",
					label = "Rescue In...",
					offset = {
						-129,
						221,
					},
					players = {
						player_1 = {
							dead = true,
						},
					},
					style = {
						align = "right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							260,
							16,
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
					id = "corner_lines_copy_copy",
					label = "Corner Lines",
					offset = {
						-82,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							227,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy_copy",
					label = "Inner Glow",
					offset = {
						-81,
						157,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							226,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy_copy",
					label = "Outer Glow",
					offset = {
						-89,
						149,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							241,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait",
					label = "Portrait",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 92,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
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
												field = "state.requires_help",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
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
						},
					},
					id = "need_help_background",
					label = "Need Help Background",
					offset = {
						-168,
						159,
					},
					style = {
						color = {
							191,
							0,
							0,
							0,
						},
						size = {
							78,
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "state.status_color",
								kind = "source",
								source = "player_1",
							},
							material = {
								field = "state.status_icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.requires_help",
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
						},
					},
					id = "need_help_icon",
					label = "Need Help Icon",
					offset = {
						-177,
						140,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							97,
							97,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "corner_lines_copy",
					label = "Corner Lines",
					offset = {
						-172,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							87,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy",
					label = "Inner Glow",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy",
					label = "Outer Glow",
					offset = {
						-179,
						148,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							101,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					label = "Ability Icon",
					offset = {
						-104,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							36,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/talents/veteran_2/veteran_2_combat",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2_copy",
					label = "Ability Frame",
					offset = {
						-110,
						197,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							54,
							49,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/hex_frame_glow",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame",
					label = "Ability Frame",
					offset = {
						-112,
						193,
					},
					style = {
						color = {
							255,
							85,
							194,
							89,
						},
						size = {
							58,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2",
					label = "Ability Frame",
					offset = {
						-105,
						202,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							44,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_combat_highlight",
					},
				},
			},
			offset = {
				-731,
				-73,
			},
			rate_cap = "data",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				on = false,
				source = "player_1",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Portrait Aspect Copies",
			localizations = {},
			member_id = "portrait_aspect_copies",
			name = "portrait_aspect_copies",
			nodes = {
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait_estimated_aspect_replica",
					label = "Portrait (Estimated Aspect Replica)",
					offset = {
						-719,
						-237,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							136,
							110,
						},
					},
					type = "rect",
					values = {
						clip_amount = 100,
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait_cut_borders__sized_to_hud_portrait_frame",
					label = "Portrait (Cut Borders + Sized to HUD portrait frame))",
					offset = {
						-553,
						-143,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							138,
							111,
						},
					},
					type = "rect",
					values = {
						clip_amount = 92,
						clip_amount_y = 91,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
					},
				},
			},
			offset = {
				0,
				0,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				kind = "conditions",
				on = false,
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Side",
			localizations = {},
			member_id = "side",
			name = "side",
			nodes = {
				{
					id = "fluid",
					label = "Fluid",
					offset = {
						460,
						139,
					},
					style = {
						color = {
							255,
							93,
							255,
							255,
						},
						size = {
							28,
							332,
						},
					},
					type = "rect",
					values = {
						rotation = 90,
					},
				},
				{
					id = "frame_2",
					label = "Frame",
					offset = {
						134,
						228,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							670,
							154,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/training_grounds_upper",
						rotation = -90,
						uv = "flip_x",
					},
				},
				{
					id = "greeble",
					label = "Greeble",
					offset = {
						248,
						471,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							424,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/item_info_upper_dynamic",
						rotation = 90,
					},
				},
			},
			offset = {
				-1415,
				-75,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				conditions = {
					rows = {},
				},
				kind = "conditions",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Team Panel",
			localizations = {},
			member_id = "team_panel_2",
			name = "team_panel_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "background_tint",
					label = "Background Tint",
					offset = {
						-921,
						29,
					},
					style = {
						color = {
							179,
							31,
							54,
							31,
						},
						size = {
							201,
							290,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
						uv = "flip_none",
					},
				},
				{
					id = "background_right_copy",
					label = "Background Right",
					offset = {
						-921,
						29,
					},
					style = {
						color = {
							205,
							109,
							176,
							113,
						},
						size = {
							335,
							290,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_faded",
						uv = "flip_x",
					},
				},
				{
					id = "background_left",
					label = "Background Left",
					offset = {
						-921,
						29,
					},
					style = {
						color = {
							205,
							109,
							176,
							113,
						},
						size = {
							336,
							290,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_faded",
						uv = "flip_none",
					},
				},
				{
					id = "corner_lines",
					label = "Corner Lines",
					offset = {
						-921,
						29,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							336,
							290,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow",
					label = "Inner Glow",
					offset = {
						-921,
						29,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							336,
							290,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy",
					label = "Outer Glow",
					offset = {
						-922,
						22,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							344,
							304,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						-1149,
						226,
					},
					style = {
						color = {
							255,
							197,
							214,
							231,
						},
						size = {
							456,
							38,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/premium_store/offer_card_upper_regular",
						rotation = 90,
					},
				},
			},
			offset = {
				7,
				44,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.in_party",
								kind = "source",
								source = "player_2",
							},
							op = "true",
						},
					},
				},
				kind = "conditions",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 1 (You)",
			library_label = "Player 1 (You)",
			localizations = {},
			member_id = "player_1_you",
			name = "player_1_you",
			nodes = {
				{
					callbacks = {
						value = {
							clip = {
								kind = "fixed",
							},
						},
					},
					id = "rect_3_copy_copy_3",
					offset = {
						-214,
						127,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							124,
							189,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						material = "content/ui/materials/frames/screen/mission_board_01_lower",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							clip = {
								kind = "fixed",
							},
						},
					},
					id = "rect_3_copy_copy_3_copy",
					offset = {
						-429,
						127,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							124,
							189,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						material = "content/ui/materials/frames/screen/mission_board_01_lower",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							clip = {
								kind = "fixed",
							},
						},
					},
					id = "rect",
					offset = {
						-310,
						230,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							327,
							47,
						},
					},
					type = "rect",
					values = {
						clip_amount = 39,
						material = "content/ui/materials/frames/item_info_upper_dynamic",
						uv = "flip_x",
					},
				},
				{
					id = "bottom_filling",
					label = "Bottom Filling",
					offset = {
						-134,
						288,
					},
					style = {
						color = {
							255,
							50,
							50,
							50,
						},
						size = {
							218,
							9,
						},
					},
					type = "rect",
					values = {
						uv = "flip_none",
					},
				},
				{
					id = "greeble_under_plate_2_2",
					label = "Greeble Under Plate 2",
					offset = {
						133,
						213,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							48,
							44,
						},
					},
					type = "rect",
					values = {
						clip_amount = 10,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/item_info_upper",
						rotation = -90,
						uv = "flip_xy",
					},
				},
				{
					id = "bottom_frame_copy",
					label = "Bottom Frame",
					offset = {
						-359,
						191,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							670,
							154,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/training_grounds_upper",
						uv = "flip_none",
					},
				},
				{
					id = "health_bar_bg",
					label = "Health Bar BG",
					offset = {
						-177,
						251,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							303,
							20,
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
						},
					},
					gamemodes = {
						mourningstar = true,
					},
					id = "health_bar_substitute",
					label = "Health Bar Substitute",
					offset = {
						-183,
						252,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							318,
							20,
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
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							ghost_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "health_bar",
					label = "Health Bar",
					offset = {
						-183,
						252,
					},
					style = {
						bg_color = {
							255,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_flip = "flip_x",
						fill_shadow_color = {
							0,
							0,
							0,
							0,
						},
						ghost_color = {
							255,
							75,
							82,
							74,
						},
						segment_gap = 4,
						size = {
							318,
							20,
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
								source = "player_1",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-183,
						252,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							318,
							20,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
							},
							max = {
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
												field = "state.downed",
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
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-183,
						252,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							318,
							20,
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
					id = "health_pipe",
					label = "Health Pipe",
					offset = {
						-184,
						243,
					},
					style = {
						color = {
							209,
							255,
							255,
							255,
						},
						size = {
							320,
							29,
						},
					},
					type = "rect",
					values = {
						clip_amount = 60,
						clip_mode = "clip_top",
						material = "content/ui/materials/frames/mastery_tree/wintrack_frame_progress_bar_holder",
					},
				},
				{
					group = 2,
					id = "rect_1_copy_copy_copy",
					offset = {
						127,
						244,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							55,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					group = 2,
					id = "rect_1_copy_2",
					offset = {
						127,
						246,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							54,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
					},
				},
				{
					group = 4,
					id = "rect_1_copy_copy",
					offset = {
						-224,
						244,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							48,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					group = 4,
					id = "rect_1",
					offset = {
						-224,
						246,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							48,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
					},
				},
				{
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "number_plate_copy",
					label = "Number Plate",
					offset = {
						137,
						244,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							64,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "health_number",
					label = "Health Number",
					offset = {
						145,
						255,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 23,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						value_mode = "chain",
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
					gamemodes = {
						mourningstar = true,
					},
					id = "health_bar_substitute_copy",
					label = "Health Bar Substitute",
					offset = {
						-183,
						219,
					},
					style = {
						color = {
							255,
							112,
							228,
							255,
						},
						size = {
							317,
							18,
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
									list = {
										{
											color = {
												255,
												112,
												228,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												217,
												39,
											},
											pct = 101,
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
								field = "status.toughness_percent",
								kind = "source",
								source = "player_1",
							},
							ghost_color = {
								kind = "fixed",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-183,
						219,
					},
					style = {
						bg_color = {
							255,
							19,
							19,
							19,
						},
						color = {
							255,
							255,
							255,
							255,
						},
						fill_shadow_color = {
							0,
							0,
							0,
							0,
						},
						ghost_color = {
							255,
							172,
							189,
							193,
						},
						size = {
							317,
							18,
						},
					},
					type = "progress_bar",
					values = {
						current = 101,
						max = 100,
					},
				},
				{
					id = "toughness_pipe",
					label = "Toughness Pipe",
					offset = {
						-191,
						210,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							331,
							44,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/mastery_tree/wintrack_frame_progress_bar_holder",
					},
				},
				{
					id = "pipe_color_correction_copy",
					label = "Pipe Color Correction",
					offset = {
						-190,
						237,
					},
					style = {
						color = {
							25,
							0,
							189,
							191,
						},
						size = {
							329,
							7,
						},
					},
					type = "rect",
					values = {},
				},
				{
					group = 1,
					id = "rect_1_copy_copy_3",
					offset = {
						127,
						208,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							43,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_xy",
					},
				},
				{
					group = 1,
					id = "rect_1_copy_copy_2_copy",
					offset = {
						127,
						212,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							43,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_x",
					},
				},
				{
					group = 3,
					id = "rect_1_copy",
					offset = {
						-194,
						208,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							19,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					group = 3,
					id = "rect_1_copy_copy_2",
					offset = {
						-194,
						212,
					},
					style = {
						color = {
							255,
							181,
							207,
							213,
						},
						size = {
							19,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "number_plate",
					label = "Number Plate",
					offset = {
						137,
						209,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							64,
							35,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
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
												245,
												222,
												41,
											},
											pct = 101,
										},
									},
									max = {
										field = "status.toughness_regular_percent",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "percent",
								},
							},
							text = {
								field = "status.toughness",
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
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					id = "toughness_number",
					label = "Toughness Number",
					offset = {
						145,
						220,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 23,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						value_mode = "chain",
					},
				},
				{
					group = 9,
					id = "portrait_frame_copy",
					label = "Portrait Frame",
					offset = {
						-315,
						141,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							112,
							103,
						},
					},
					type = "rect",
					values = {
						clip_amount = 74,
						clip_amount_y = 80,
						clip_mode = "clip_bottom_center",
						material = "content/ui/materials/frames/cosmetic_slot",
						rotation = 0,
					},
				},
				{
					group = 9,
					id = "portrait_frame_copy_copy",
					label = "Portrait Frame",
					offset = {
						-316,
						125,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							113,
							18,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 10,
						clip_mode = "clip_top_center",
						material = "content/ui/materials/frames/cosmetic_slot",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_1",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					group = 9,
					id = "portrait",
					label = "Portrait",
					offset = {
						-298,
						147,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							78,
							87,
						},
					},
					type = "rect",
					values = {
						clip_amount = 68,
						clip_amount_y = 91,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								kind = "fixed",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					group = 9,
					id = "portrait_copy",
					label = "Portrait",
					offset = {
						-298,
						147,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							78,
							87,
						},
					},
					type = "rect",
					values = {
						clip_amount = 100,
						clip_amount_y = 100,
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material = "content/ui/materials/frames/inner_shadow_sharp",
						material_fallback = "content/ui/materials/icons/items/empty",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								kind = "fixed",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					group = 9,
					id = "portrait_copy_copy",
					label = "Portrait",
					offset = {
						-298,
						147,
					},
					style = {
						color = {
							173,
							0,
							0,
							0,
						},
						size = {
							78,
							87,
						},
					},
					type = "rect",
					values = {
						clip_amount = 100,
						clip_amount_y = 100,
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material = "content/ui/materials/backgrounds/hud/tactical_overlay_background",
						material_fallback = "content/ui/materials/icons/items/empty",
					},
				},
				{
					gamemodes = {
						meatgrinder = true,
						mission = true,
						mourningstar = true,
					},
					group = 7,
					id = "name_plate_2",
					label = "Name Plate",
					offset = {
						-203,
						174,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							345,
							42,
						},
					},
					type = "rect",
					values = {
						clip_amount = 87,
						material = "content/ui/materials/frames/pricetag",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							segment_color2 = {
								field = "profile.title_color",
								kind = "source",
								source = "player_1",
							},
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_1",
							},
							text2 = {
								field = "profile.title",
								kind = "source",
								source = "player_1",
							},
							text3 = {
								field = "profile.name",
								kind = "source",
								source = "player_1",
							},
							text4 = {
								field = "profile.level",
								kind = "source",
								source = "player_1",
							},
							text5 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_1",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
						mourningstar = true,
					},
					group = 7,
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-199,
						180,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "proxima_nova_bold",
						prefix3 = " ",
						prefix4 = "Lvl ",
						prefix5 = " (+",
						segment_order = {
							1,
							3,
							2,
							4,
							5,
						},
						separator2 = " - ",
						separator3 = " - ",
						shadow = true,
						shrink_to_fit = true,
						size = {
							335,
							31,
						},
						suffix5 = ")",
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode4 = "fixed",
						mode5 = "fixed",
						text = "Text",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							segment_color2 = {
								field = "profile.title_color",
								kind = "source",
								source = "player_1",
							},
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_1",
							},
							text2 = {
								field = "profile.title",
								kind = "source",
								source = "player_1",
							},
							text3 = {
								kind = "fixed",
							},
							text4 = {
								field = "profile.level",
								kind = "source",
								source = "player_1",
							},
							text5 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_1",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
						mourningstar = true,
					},
					group = 7,
					id = "class_icon__name__lvl_showcase",
					label = "Class Icon + Name + Lvl (showcase)",
					offset = {
						-199,
						180,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "proxima_nova_bold",
						prefix3 = " ",
						prefix4 = "Lvl ",
						prefix5 = " (+",
						segment_order = {
							1,
							3,
							2,
							4,
							5,
						},
						separator2 = " - ",
						separator3 = " - ",
						shadow = true,
						shrink_to_fit = true,
						size = {
							335,
							31,
						},
						suffix5 = ")",
						visible = false,
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode4 = "fixed",
						mode5 = "fixed",
						text = "Text",
						text3 = "GrimPunk",
						value_mode = "chain",
					},
				},
				{
					group = 5,
					id = "rescue_plate",
					label = "Rescue Plate",
					offset = {
						242,
						209,
					},
					players = {
						player_1 = {
							dead = true,
							hogtied = true,
						},
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							163,
							72,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					group = 5,
					id = "awaiting_rescue",
					label = "Awaiting rescue",
					offset = {
						250,
						219,
					},
					players = {
						player_1 = {
							hogtied = true,
						},
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							145,
							52,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						text = "Awaiting rescue",
						text3 = " sec",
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					gamemodes = {
						meatgrinder = true,
						mission = true,
					},
					group = 5,
					id = "may_be_rescued_in",
					label = "May be rescued in",
					offset = {
						250,
						219,
					},
					players = {
						player_1 = {
							dead = true,
						},
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 16,
						font_type = "mono_tide_bold",
						size = {
							145,
							52,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						text = " May be rescued in: ",
						text3 = " sec",
						value_mode = "chain",
					},
				},
			},
			offset = {
				-597,
				243,
			},
			rate_cap = "data",
			save_name = "player_1_you",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				source = "player_1",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 2",
			localizations = {},
			member_id = "player_2_2",
			name = "player_2_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_2",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "progress_bar_1_copy",
					label = "Health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_shadow_color = {
							139,
							217,
							255,
							213,
						},
						segment_gap = 4,
						size = {
							207,
							10,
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
								source = "player_2",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-76,
						188,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							207,
							10,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
												120,
												220,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												222,
												41,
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
								source = "player_2",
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-76,
						179,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							125,
							225,
							234,
						},
						fill_fit = "reveal",
						size = {
							207,
							6,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_2",
							},
							max = {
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
												field = "state.downed",
												kind = "source",
												source = "player_2",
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
						},
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							207,
							10,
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
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_2",
							},
							text2 = {
								kind = "fixed",
							},
							text3 = {
								field = "profile.name",
								kind = "source",
								source = "player_2",
							},
							text5 = {
								field = "profile.level",
								kind = "source",
								source = "player_2",
							},
							text7 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_2",
							},
						},
					},
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-77,
						159,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							400,
							18,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode5 = "fixed",
						mode7 = "fixed",
						text = "Text",
						text2 = " ",
						text4 = " - ",
						text6 = " (+",
						text8 = ")",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "pocketables.color",
								kind = "source",
								source = "player_2",
							},
							material = {
								field = "pocketables.icon_small",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-55,
						203,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "stimms.held_color",
								kind = "source",
								source = "player_2",
							},
							material = {
								field = "stimms.icon_small",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "rect_2_copy_2_copy_copy",
					label = "Stimm Icon",
					offset = {
						-38,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_syringe_ability",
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
										field = "blitz.count",
										kind = "source",
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												186,
												61,
											},
											pct = 1,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_2",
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
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.max_count",
												kind = "source",
												source = "player_2",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 12,
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "rect_2_copy",
					label = "Blitz Icon",
					offset = {
						61,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												228,
												182,
												84,
											},
											pct = 25,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "rect_2",
					label = "Ammo Icon",
					offset = {
						76,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ammo_rounds_remaining_percent",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_2",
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
					id = "ammo_percent",
					label = "Ammo Percent",
					offset = {
						86,
						202,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "%",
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
								field = "state.seconds_until_rescuable",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy",
					label = "Rescue In...",
					offset = {
						-129,
						221,
					},
					players = {
						player_2 = {
							dead = true,
						},
					},
					style = {
						align = "right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							260,
							16,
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
					id = "corner_lines_copy_copy",
					label = "Corner Lines",
					offset = {
						-82,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							227,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy_copy",
					label = "Inner Glow",
					offset = {
						-81,
						157,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							226,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy_copy",
					label = "Outer Glow",
					offset = {
						-89,
						149,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							241,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_2",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait",
					label = "Portrait",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 92,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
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
												field = "state.requires_help",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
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
						},
					},
					id = "need_help_background",
					label = "Need Help Background",
					offset = {
						-168,
						159,
					},
					style = {
						color = {
							191,
							0,
							0,
							0,
						},
						size = {
							78,
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "state.status_color",
								kind = "source",
								source = "player_2",
							},
							material = {
								field = "state.status_icon",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.requires_help",
												kind = "source",
												source = "player_2",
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
						},
					},
					id = "need_help_icon",
					label = "Need Help Icon",
					offset = {
						-177,
						140,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							97,
							97,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "corner_lines_copy",
					label = "Corner Lines",
					offset = {
						-172,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							87,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy",
					label = "Inner Glow",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy",
					label = "Outer Glow",
					offset = {
						-179,
						148,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							101,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon",
								kind = "source",
								source = "player_2",
							},
							material_fallback = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					label = "Ability Icon",
					offset = {
						-104,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							36,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/talents/veteran_2/veteran_2_combat",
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2_copy",
					label = "Ability Frame",
					offset = {
						-110,
						197,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							54,
							49,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/hex_frame_glow",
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame",
					label = "Ability Frame",
					offset = {
						-112,
						193,
					},
					style = {
						color = {
							255,
							85,
							194,
							89,
						},
						size = {
							58,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2",
					label = "Ability Frame",
					offset = {
						-105,
						202,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							44,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_combat_highlight",
					},
				},
			},
			offset = {
				-731,
				115,
			},
			rate_cap = "data",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				source = "player_2",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 3",
			localizations = {},
			member_id = "player_3_2",
			name = "player_3_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_3",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "progress_bar_1_copy",
					label = "Health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_shadow_color = {
							139,
							217,
							255,
							213,
						},
						segment_gap = 4,
						size = {
							207,
							10,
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
								source = "player_3",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-76,
						188,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							207,
							10,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
												120,
												220,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												222,
												41,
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
								source = "player_3",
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-76,
						179,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							125,
							225,
							234,
						},
						fill_fit = "reveal",
						size = {
							207,
							6,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_3",
							},
							max = {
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
												field = "state.downed",
												kind = "source",
												source = "player_3",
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
						},
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							207,
							10,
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
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_3",
							},
							text2 = {
								kind = "fixed",
							},
							text3 = {
								field = "profile.name",
								kind = "source",
								source = "player_3",
							},
							text5 = {
								field = "profile.level",
								kind = "source",
								source = "player_3",
							},
							text7 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_3",
							},
						},
					},
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-77,
						159,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							400,
							18,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode5 = "fixed",
						mode7 = "fixed",
						text = "Text",
						text2 = " ",
						text4 = " - ",
						text6 = " (+",
						text8 = ")",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "pocketables.color",
								kind = "source",
								source = "player_3",
							},
							material = {
								field = "pocketables.icon_small",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-55,
						203,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "stimms.held_color",
								kind = "source",
								source = "player_3",
							},
							material = {
								field = "stimms.icon_small",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "rect_2_copy_2_copy_copy",
					label = "Stimm Icon",
					offset = {
						-38,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_syringe_ability",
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
										field = "blitz.count",
										kind = "source",
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												186,
												61,
											},
											pct = 1,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_3",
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
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.max_count",
												kind = "source",
												source = "player_3",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 12,
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "rect_2_copy",
					label = "Blitz Icon",
					offset = {
						61,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												228,
												182,
												84,
											},
											pct = 25,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "rect_2",
					label = "Ammo Icon",
					offset = {
						76,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ammo_rounds_remaining_percent",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_3",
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
					id = "ammo_percent",
					label = "Ammo Percent",
					offset = {
						86,
						202,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "%",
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
								field = "state.seconds_until_rescuable",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy",
					label = "Rescue In...",
					offset = {
						-129,
						221,
					},
					players = {
						player_3 = {
							dead = true,
						},
					},
					style = {
						align = "right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							260,
							16,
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
					id = "corner_lines_copy_copy",
					label = "Corner Lines",
					offset = {
						-82,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							227,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy_copy",
					label = "Inner Glow",
					offset = {
						-81,
						157,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							226,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy_copy",
					label = "Outer Glow",
					offset = {
						-89,
						149,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							241,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_3",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait",
					label = "Portrait",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 92,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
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
												field = "state.requires_help",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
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
						},
					},
					id = "need_help_background",
					label = "Need Help Background",
					offset = {
						-168,
						159,
					},
					style = {
						color = {
							191,
							0,
							0,
							0,
						},
						size = {
							78,
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "state.status_color",
								kind = "source",
								source = "player_3",
							},
							material = {
								field = "state.status_icon",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.requires_help",
												kind = "source",
												source = "player_3",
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
						},
					},
					id = "need_help_icon",
					label = "Need Help Icon",
					offset = {
						-177,
						140,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							97,
							97,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "corner_lines_copy",
					label = "Corner Lines",
					offset = {
						-172,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							87,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy",
					label = "Inner Glow",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy",
					label = "Outer Glow",
					offset = {
						-179,
						148,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							101,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon",
								kind = "source",
								source = "player_3",
							},
							material_fallback = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					label = "Ability Icon",
					offset = {
						-104,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							36,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/talents/veteran_2/veteran_2_combat",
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2_copy",
					label = "Ability Frame",
					offset = {
						-110,
						197,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							54,
							49,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/hex_frame_glow",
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame",
					label = "Ability Frame",
					offset = {
						-112,
						193,
					},
					style = {
						color = {
							255,
							85,
							194,
							89,
						},
						size = {
							58,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2",
					label = "Ability Frame",
					offset = {
						-105,
						202,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							44,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_combat_highlight",
					},
				},
			},
			offset = {
				-731,
				21,
			},
			rate_cap = "data",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				source = "player_3",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player 4",
			localizations = {},
			member_id = "player_4_2",
			name = "player_4_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "status.health_percent",
								kind = "source",
								source = "player_4",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "progress_bar_1_copy",
					label = "Health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							211,
							221,
							210,
						},
						fill_shadow_color = {
							139,
							217,
							255,
							213,
						},
						segment_gap = 4,
						size = {
							207,
							10,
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
								source = "player_4",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "status.wounds_max",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy",
					label = "Corruption bar",
					offset = {
						-76,
						188,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							255,
							174,
							81,
							220,
						},
						orientation = "right_left",
						segment_gap = 5,
						size = {
							207,
							10,
						},
						thresholds = {
							{
								color = {
									255,
									177,
									120,
									255,
								},
								pct = 0,
							},
						},
					},
					type = "progress_bar",
					values = {
						current = 68,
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
												120,
												220,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												222,
												41,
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
								source = "player_4",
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "progress_bar_1",
					label = "Toughness Bar",
					offset = {
						-76,
						179,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							125,
							225,
							234,
						},
						fill_fit = "reveal",
						size = {
							207,
							6,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_4",
							},
							max = {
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
												field = "state.downed",
												kind = "source",
												source = "player_4",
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
						},
					},
					id = "downed_health_bar",
					label = "Downed health bar",
					offset = {
						-76,
						188.25,
					},
					style = {
						bg_color = {
							140,
							0,
							0,
							0,
						},
						color = {
							255,
							185,
							13,
							13,
						},
						segment_gap = 0,
						size = {
							207,
							10,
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
							text = {
								field = "identity.text_icon",
								kind = "source",
								source = "player_4",
							},
							text2 = {
								kind = "fixed",
							},
							text3 = {
								field = "profile.name",
								kind = "source",
								source = "player_4",
							},
							text5 = {
								field = "profile.level",
								kind = "source",
								source = "player_4",
							},
							text7 = {
								field = "profile.extra_levels",
								kind = "source",
								source = "player_4",
							},
						},
					},
					id = "class_icon__name__lvl",
					label = "Class Icon + Name + Lvl",
					offset = {
						-77,
						159,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							400,
							18,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
						mode3 = "fixed",
						mode5 = "fixed",
						mode7 = "fixed",
						text = "Text",
						text2 = " ",
						text4 = " - ",
						text6 = " (+",
						text8 = ")",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "pocketables.color",
								kind = "source",
								source = "player_4",
							},
							material = {
								field = "pocketables.icon_small",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-55,
						203,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "stimms.held_color",
								kind = "source",
								source = "player_4",
							},
							material = {
								field = "stimms.icon_small",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "rect_2_copy_2_copy_copy",
					label = "Stimm Icon",
					offset = {
						-38,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							34,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_syringe_ability",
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
										field = "blitz.count",
										kind = "source",
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												245,
												186,
												61,
											},
											pct = 1,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_4",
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
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.max_count",
												kind = "source",
												source = "player_4",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 12,
											},
										},
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "rect_2_copy",
					label = "Blitz Icon",
					offset = {
						61,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												243,
												93,
												93,
											},
											pct = 0,
										},
										{
											color = {
												255,
												228,
												182,
												84,
											},
											pct = 25,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 50,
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "rect_2",
					label = "Ammo Icon",
					offset = {
						76,
						202,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							15,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ammo_rounds_remaining_percent",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "and",
											lhs = {
												field = "status.health",
												kind = "source",
												source = "player_4",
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
					id = "ammo_percent",
					label = "Ammo Percent",
					offset = {
						86,
						202,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 17,
						font_type = "machine_medium",
						shadow = true,
						size = {
							45,
							15,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "%",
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
								field = "state.seconds_until_rescuable",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy",
					label = "Rescue In...",
					offset = {
						-129,
						221,
					},
					players = {
						player_4 = {
							dead = true,
						},
					},
					style = {
						align = "right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						size = {
							260,
							16,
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
					id = "corner_lines_copy_copy",
					label = "Corner Lines",
					offset = {
						-82,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							227,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy_copy",
					label = "Inner Glow",
					offset = {
						-81,
						157,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							226,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy_copy",
					label = "Outer Glow",
					offset = {
						-89,
						149,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							241,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait_unframed",
								kind = "source",
								source = "player_4",
							},
							material_fallback = {
								kind = "fixed",
							},
						},
					},
					id = "portrait",
					label = "Portrait",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 92,
						clip_mode = "clip_center",
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/items/empty",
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
												field = "state.requires_help",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "true",
											},
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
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
						},
					},
					id = "need_help_background",
					label = "Need Help Background",
					offset = {
						-168,
						159,
					},
					style = {
						color = {
							191,
							0,
							0,
							0,
						},
						size = {
							78,
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "state.status_color",
								kind = "source",
								source = "player_4",
							},
							material = {
								field = "state.status_icon",
								kind = "source",
								source = "player_4",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.requires_help",
												kind = "source",
												source = "player_4",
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
						},
					},
					id = "need_help_icon",
					label = "Need Help Icon",
					offset = {
						-177,
						140,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							97,
							97,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "corner_lines_copy",
					label = "Corner Lines",
					offset = {
						-172,
						155,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							87,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_copy",
					label = "Inner Glow",
					offset = {
						-171,
						155,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							85,
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy_copy",
					label = "Outer Glow",
					offset = {
						-179,
						148,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							101,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon",
								kind = "source",
								source = "player_4",
							},
							material_fallback = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					label = "Ability Icon",
					offset = {
						-104,
						203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							36,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							255,
							255,
							255,
						},
						material_fallback = "content/ui/materials/icons/talents/veteran_2/veteran_2_combat",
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2_copy",
					label = "Ability Frame",
					offset = {
						-110,
						197,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							54,
							49,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/hex_frame_glow",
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame",
					label = "Ability Frame",
					offset = {
						-112,
						193,
					},
					style = {
						color = {
							255,
							85,
							194,
							89,
						},
						size = {
							58,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_frame_copy_2",
					label = "Ability Frame",
					offset = {
						-105,
						202,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							44,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_combat_highlight",
					},
				},
			},
			offset = {
				-731,
				-73,
			},
			rate_cap = "data",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				field = "state.exists",
				kind = "source",
				source = "player_4",
			},
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Overlay",
			localizations = {},
			member_id = "overlay",
			name = "overlay",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "noise",
					label = "Noise",
					offset = {
						-914,
						41,
					},
					style = {
						color = {
							35,
							141,
							255,
							141,
						},
						size = {
							336,
							290,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_noise",
						uv = "flip_none",
					},
				},
				{
					id = "tube_light",
					label = "Tube Light",
					offset = {
						-990,
						-21,
					},
					style = {
						color = {
							37,
							0,
							191,
							244,
						},
						size = {
							102,
							467,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/medium/end",
						rotation = 0,
					},
				},
			},
			offset = {
				0,
				32,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_left",
			version = 5,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.in_party",
								kind = "source",
								source = "player_2",
							},
							op = "true",
						},
					},
				},
				kind = "conditions",
			},
		},
	},
	kind = "folder",
	label = "Players",
	mod_version = 7,
}