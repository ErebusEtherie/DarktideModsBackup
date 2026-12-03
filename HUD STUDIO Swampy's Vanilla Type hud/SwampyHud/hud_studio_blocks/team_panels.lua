return {
	blocks = {
		{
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
			label = "Player Info Large p2",
			localizations = {},
			member_id = "player_info_large_p2",
			name = "player_info_large_p2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_2",
										value = false,
									},
									list = {
										{
											color = {
												80,
												234,
												90,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "equipment_gradient_copy",
					label = "Equipment Gradient",
					offset = {
						-1326,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							100,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_2",
										value = false,
									},
									list = {
										{
											color = {
												222,
												236,
												60,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "equipment_border",
					label = "Equipment Border ",
					offset = {
						-1324,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							30,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_02",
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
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
					id = "rect_3_copy_2_copy_copy_2_copy",
					label = "Downed warning",
					offset = {
						-1513,
						-613,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							400,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/terminal_background_team_panels",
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
												field = "state.downed",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3",
					label = "Downed warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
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
												field = "state.alive",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3_copy_2",
					label = "Disabled warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_2",
							},
						},
					},
					id = "rect_2",
					label = "Portrait",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_2",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.disabled",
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
					id = "rect_2_copy",
					label = "Portrait Warning",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							36,
							36,
							36,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							flip = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.alive",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_copy",
					label = "Trapped warning",
					offset = {
						-1588,
						-605,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
												field = "state.downed",
												kind = "source",
												source = "player_2",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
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
					id = "rect_3_copy_2_copy_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/dead",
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
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												183,
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1375,
						-654,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
										source = "player_2",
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
											pct = 0,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1378,
						-661,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							30,
							30,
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
									list = {
										{
											color = {
												255,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy",
					label = "Toughness Meter",
					offset = {
						-1375,
						-630,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						orientation = "bottom_top",
						shape = "straight",
						size = {
							24,
							200,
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
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												185,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "toughness_border",
					label = "Toughness Border",
					offset = {
						-1376,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							26,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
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
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_2",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_symbol",
					label = "Ability Symbol",
					offset = {
						-1345,
						-655,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							25,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_cohesion",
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
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_2",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_symbol_2",
					label = "Ability Symbol",
					offset = {
						-1339,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							12,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 50,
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
								field = "ability.progress_percent_to_max_charges",
								kind = "source",
								source = "player_2",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "ability.max_charges",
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy_copy_2",
					label = "Ability Meter",
					offset = {
						-1338,
						-630,
					},
					style = {
						color = {
							255,
							255,
							170,
							72,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							200,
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
										field = "ability.charges",
										kind = "source",
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_2",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_glow",
					label = "Ability Glow",
					offset = {
						-1339,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							13,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.health",
										kind = "source",
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												181,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												183,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_2",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_2",
					label = "Health Symbol",
					offset = {
						-1412,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												250,
												39,
												39,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 50,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_2",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1",
					label = "Health Meter",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_2",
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
											pct = 50,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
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
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_2",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy",
					label = "Health Symbol",
					offset = {
						-1417,
						-663,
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
						material = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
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
					id = "progress_bar_1_copy",
					label = "Health Meter Downed",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							209,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_2",
					label = "Curruption Meter",
					offset = {
						-1412,
						-630,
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
							171,
							48,
							204,
						},
						orientation = "top_bottom",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_2",
										value = 0,
									},
									list = {
										{
											color = {
												186,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												188,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_2",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "health_border",
					label = "Health Border",
					offset = {
						-1413,
						-631,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							26,
							202,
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
							material = {
								field = "pocketables.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "false",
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
						-1318,
						-503,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							84,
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
								field = "stimms.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2_copy_copy_copy",
					label = "Stimm Icon",
					offset = {
						-1318,
						-464,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
												255,
												255,
												255,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_3",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
						rotation = 360,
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
												255,
												255,
												255,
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
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_2_copy",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/small/party_non_grenade",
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
										value = false,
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
											pct = 1,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_2",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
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
					id = "text_1_copy_copy_copy_copy_copy",
					label = "Blitz Count",
					offset = {
						-1281,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2",
					label = "Ammo Icon No ammo",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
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
					id = "rect_2_copy_2_copy_2_copy",
					label = "Ammo Icon",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_2",
										value = false,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_2",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_2",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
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
					id = "text_1_copy_copy_copy_copy",
					label = "Ammo %",
					offset = {
						-1281,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
					id = "text_4_copy_copy_2",
					label = "Can be rescued",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							423,
							43,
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
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "text_4_copy_copy_copy",
					label = "Rescue In...",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							383,
							55,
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
								field = "profile.tl_display_name",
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
					id = "text_1",
					label = "Name",
					offset = {
						-1601,
						-425,
					},
					style = {
						shadow = true,
						size = {
							608,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.talking",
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
					id = "rect_4_copy_copy_copy",
					label = "VC",
					offset = {
						-1119,
						-570,
					},
					style = {
						color = {
							255,
							184,
							246,
							187,
						},
						size = {
							75,
							75,
						},
						transition = {
							fade_in = 0.20000000000000001,
							fade_out = 0.20000000000000001,
							linger = 0.75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/voice_chat_top",
					},
				},
			},
			offset = {
				232,
				249,
			},
			players = {
				player_2 = {
					in_party = true,
				},
			},
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			summary = "Large player info panel similar to Vermantide 2: NOTE may require custom hud to move some elements.",
			tags = {
				"PlayerInfoLarge",
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.spectated",
								kind = "source",
								source = "player_2",
							},
							op = "false",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player Info Large p3",
			localizations = {},
			member_id = "player_info_large_p3_2",
			name = "player_info_large_p3_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_3",
										value = false,
									},
									list = {
										{
											color = {
												80,
												234,
												90,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "equipment_gradient_copy",
					label = "Equipment Gradient",
					offset = {
						-1326,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							100,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_3",
										value = false,
									},
									list = {
										{
											color = {
												222,
												236,
												60,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "equipment_border",
					label = "Equipment Border ",
					offset = {
						-1324,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							30,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_02",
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_2_copy_copy_2_copy",
					label = "Downed warning",
					offset = {
						-1513,
						-613,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							400,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/terminal_background_team_panels",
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
												field = "state.downed",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3",
					label = "Downed warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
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
												field = "state.alive",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3_copy_2",
					label = "Disabled warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_3",
							},
						},
					},
					id = "rect_2",
					label = "Portrait",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_3",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy",
					label = "Portrait Warning",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							36,
							36,
							36,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							flip = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.alive",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_copy",
					label = "Trapped warning",
					offset = {
						-1588,
						-605,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
												field = "state.downed",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_2_copy_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/dead",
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
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												183,
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1375,
						-654,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
										source = "player_3",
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
											pct = 0,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1378,
						-661,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							30,
							30,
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
									list = {
										{
											color = {
												255,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy",
					label = "Toughness Meter",
					offset = {
						-1375,
						-630,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						orientation = "bottom_top",
						shape = "straight",
						size = {
							24,
							200,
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
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												185,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "toughness_border",
					label = "Toughness Border",
					offset = {
						-1376,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							26,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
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
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_3",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_symbol",
					label = "Ability Symbol",
					offset = {
						-1345,
						-655,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							25,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_cohesion",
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
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_3",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_symbol_2",
					label = "Ability Symbol",
					offset = {
						-1339,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							12,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 50,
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
								field = "ability.progress_percent_to_max_charges",
								kind = "source",
								source = "player_3",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "ability.max_charges",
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy_copy_2",
					label = "Ability Meter",
					offset = {
						-1338,
						-630,
					},
					style = {
						color = {
							255,
							255,
							170,
							72,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							200,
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
										field = "ability.charges",
										kind = "source",
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_3",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_glow",
					label = "Ability Glow",
					offset = {
						-1339,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							13,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.health",
										kind = "source",
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												181,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												183,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_3",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_2",
					label = "Health Symbol",
					offset = {
						-1412,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												250,
												39,
												39,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 50,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_3",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1",
					label = "Health Meter",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_3",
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
											pct = 50,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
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
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_3",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy",
					label = "Health Symbol",
					offset = {
						-1417,
						-663,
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
						material = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy",
					label = "Health Meter Downed",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							209,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_2",
					label = "Curruption Meter",
					offset = {
						-1412,
						-630,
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
							171,
							48,
							204,
						},
						orientation = "top_bottom",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_3",
										value = 0,
									},
									list = {
										{
											color = {
												186,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												188,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_3",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "health_border",
					label = "Health Border",
					offset = {
						-1413,
						-631,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							26,
							202,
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
							material = {
								field = "pocketables.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "false",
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
						-1318,
						-503,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							84,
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
								field = "stimms.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2_copy_copy_copy",
					label = "Stimm Icon",
					offset = {
						-1318,
						-464,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
												255,
												255,
												255,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_3",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
						rotation = 360,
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
												255,
												255,
												255,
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
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_2_copy",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/small/party_non_grenade",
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
										value = false,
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
											pct = 1,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_3",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_1_copy_copy_copy_copy_copy",
					label = "Blitz Count",
					offset = {
						-1281,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2",
					label = "Ammo Icon No ammo",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2_copy_2_copy",
					label = "Ammo Icon",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_3",
										value = false,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_3",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_1_copy_copy_copy_copy",
					label = "Ammo %",
					offset = {
						-1281,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy_copy_2",
					label = "Can be rescued",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							423,
							43,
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
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy_copy_copy",
					label = "Rescue In...",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							383,
							55,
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
								field = "profile.tl_display_name",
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
					id = "text_1",
					label = "Name",
					offset = {
						-1601,
						-425,
					},
					style = {
						shadow = true,
						size = {
							608,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.talking",
												kind = "source",
												source = "player_3",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_4_copy_copy_copy",
					label = "VC",
					offset = {
						-1119,
						-570,
					},
					style = {
						color = {
							255,
							184,
							246,
							187,
						},
						size = {
							75,
							75,
						},
						transition = {
							fade_in = 0.20000000000000001,
							fade_out = 0.20000000000000001,
							linger = 0.75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/voice_chat_top",
					},
				},
			},
			offset = {
				232,
				542,
			},
			players = {
				player_3 = {
					in_party = true,
				},
			},
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			summary = "Large player info panel similar to Vermantide 2: NOTE may require custom hud to move some elements.",
			tags = {
				"PlayerInfoLarge",
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.spectated",
								kind = "source",
								source = "player_3",
							},
							op = "false",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player Info Large p4",
			localizations = {},
			member_id = "player_info_large_p4_2",
			name = "player_info_large_p4_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_4",
										value = false,
									},
									list = {
										{
											color = {
												80,
												234,
												90,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "equipment_gradient_copy",
					label = "Equipment Gradient",
					offset = {
						-1326,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							100,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_4",
										value = false,
									},
									list = {
										{
											color = {
												222,
												236,
												60,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "equipment_border",
					label = "Equipment Border ",
					offset = {
						-1324,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							30,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_02",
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_2_copy_copy_2_copy",
					label = "Downed warning",
					offset = {
						-1513,
						-613,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							400,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/terminal_background_team_panels",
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
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3",
					label = "Downed warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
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
												field = "state.alive",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3_copy_2",
					label = "Disabled warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_4",
							},
						},
					},
					id = "rect_2",
					label = "Portrait",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_4",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy",
					label = "Portrait Warning",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							36,
							36,
							36,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							flip = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.alive",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "false",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_copy",
					label = "Trapped warning",
					offset = {
						-1588,
						-605,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_3_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_3_copy_2_copy_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/dead",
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
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												183,
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1375,
						-654,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
										source = "player_4",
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
											pct = 0,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1378,
						-661,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							30,
							30,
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
									list = {
										{
											color = {
												255,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy",
					label = "Toughness Meter",
					offset = {
						-1375,
						-630,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						orientation = "bottom_top",
						shape = "straight",
						size = {
							24,
							200,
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
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												185,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "toughness_border",
					label = "Toughness Border",
					offset = {
						-1376,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							26,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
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
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_4",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_symbol",
					label = "Ability Symbol",
					offset = {
						-1345,
						-655,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							25,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_cohesion",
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
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_4",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_symbol_2",
					label = "Ability Symbol",
					offset = {
						-1339,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							12,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 50,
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
								field = "ability.progress_percent_to_max_charges",
								kind = "source",
								source = "player_4",
							},
							max = {
								kind = "fixed",
							},
							segments = {
								field = "ability.max_charges",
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy_copy_2",
					label = "Ability Meter",
					offset = {
						-1338,
						-630,
					},
					style = {
						color = {
							255,
							255,
							170,
							72,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							200,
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
										field = "ability.charges",
										kind = "source",
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_4",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_glow",
					label = "Ability Glow",
					offset = {
						-1339,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							13,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.health",
										kind = "source",
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												181,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												183,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_4",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy_2",
					label = "Health Symbol",
					offset = {
						-1412,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												250,
												39,
												39,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 50,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_4",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1",
					label = "Health Meter",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_4",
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
											pct = 50,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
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
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_4",
										value = 100,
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
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_copy",
					label = "Health Symbol",
					offset = {
						-1417,
						-663,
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
						material = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy",
					label = "Health Meter Downed",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							209,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_2",
					label = "Curruption Meter",
					offset = {
						-1412,
						-630,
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
							171,
							48,
							204,
						},
						orientation = "top_bottom",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_4",
										value = 0,
									},
									list = {
										{
											color = {
												186,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												188,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_4",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "health_border",
					label = "Health Border",
					offset = {
						-1413,
						-631,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							26,
							202,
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
							material = {
								field = "pocketables.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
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
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "false",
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
						-1318,
						-503,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							84,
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
								field = "stimms.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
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
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "false",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2_copy_copy_copy",
					label = "Stimm Icon",
					offset = {
						-1318,
						-464,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
												255,
												255,
												255,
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
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_3",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
						rotation = 360,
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
												255,
												255,
												255,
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
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_2_copy",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/small/party_non_grenade",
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
										value = false,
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
											pct = 1,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							text = {
								field = "blitz.count",
								kind = "source",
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
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_1_copy_copy_copy_copy_copy",
					label = "Blitz Count",
					offset = {
						-1281,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2",
					label = "Ammo Icon No ammo",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_2_copy_2_copy",
					label = "Ammo Icon",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_4",
										value = false,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_4",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_uses_ammo",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_1_copy_copy_copy_copy",
					label = "Ammo %",
					offset = {
						-1281,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy_copy_2",
					label = "Can be rescued",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							423,
							43,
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
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "text_4_copy_copy_copy",
					label = "Rescue In...",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							383,
							55,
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
								field = "profile.tl_display_name",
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
					id = "text_1",
					label = "Name",
					offset = {
						-1601,
						-425,
					},
					style = {
						shadow = true,
						size = {
							608,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.talking",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_4_copy_copy_copy",
					label = "VC",
					offset = {
						-1119,
						-570,
					},
					style = {
						color = {
							255,
							184,
							246,
							187,
						},
						size = {
							75,
							75,
						},
						transition = {
							fade_in = 0.20000000000000001,
							fade_out = 0.20000000000000001,
							linger = 0.75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/voice_chat_top",
					},
				},
			},
			offset = {
				232,
				829,
			},
			players = {
				player_4 = {
					in_party = true,
				},
			},
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			summary = "Large player info panel similar to Vermantide 2: NOTE may require custom hud to move some elements.",
			tags = {
				"PlayerInfoLarge",
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.spectated",
								kind = "source",
								source = "player_4",
							},
							op = "false",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player Info Large p2 Spectate",
			localizations = {},
			member_id = "player_info_large_p2_copy_2",
			name = "player_info_large_p2_spectate",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												80,
												234,
												90,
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
						},
					},
					id = "equipment_gradient_copy",
					label = "Equipment Gradient",
					offset = {
						-1326,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							100,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												222,
												236,
												60,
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
						},
					},
					id = "equipment_border",
					label = "Equipment Border ",
					offset = {
						-1324,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							30,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_02",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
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
					id = "rect_3_copy_2_copy_copy_2_copy",
					label = "Downed warning",
					offset = {
						-1513,
						-613,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							400,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/terminal_background_team_panels",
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
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3",
					label = "Downed warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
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
												field = "state.alive",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.netted",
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
						},
					},
					id = "rect_3_copy_3_copy_2",
					label = "Disabled warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "rect_2",
					label = "Portrait",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_1",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.disabled",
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
					id = "rect_2_copy",
					label = "Portrait Warning",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							36,
							36,
							36,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							flip = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.alive",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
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
					id = "rect_3_copy_copy",
					label = "Trapped warning",
					offset = {
						-1588,
						-605,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
											op = "true",
										},
										{
											join = "or",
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
					id = "rect_3_copy_2_copy_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/dead",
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
												183,
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
						},
					},
					id = "rect_1_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1375,
						-654,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
						},
					},
					id = "rect_1_copy_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1378,
						-661,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							30,
							30,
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
									list = {
										{
											color = {
												255,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy",
					label = "Toughness Meter",
					offset = {
						-1375,
						-630,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						orientation = "bottom_top",
						shape = "straight",
						size = {
							24,
							200,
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
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												185,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "toughness_border",
					label = "Toughness Border",
					offset = {
						-1376,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							26,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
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
						},
					},
					id = "ability_symbol",
					label = "Ability Symbol",
					offset = {
						-1345,
						-655,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							25,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_cohesion",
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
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
						},
					},
					id = "ability_symbol_2",
					label = "Ability Symbol",
					offset = {
						-1339,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							12,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 50,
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
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy_copy_2",
					label = "Ability Meter",
					offset = {
						-1338,
						-630,
					},
					style = {
						color = {
							255,
							255,
							170,
							72,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							200,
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
										field = "ability.charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_1",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_glow",
					label = "Ability Glow",
					offset = {
						-1339,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							13,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.health",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												181,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												183,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
						},
					},
					id = "rect_1_copy_copy_2",
					label = "Health Symbol",
					offset = {
						-1412,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												250,
												39,
												39,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 50,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1",
					label = "Health Meter",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_1",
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
											pct = 50,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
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
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
						},
					},
					id = "rect_1_copy_copy",
					label = "Health Symbol",
					offset = {
						-1417,
						-663,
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
						material = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
												field = "state.downed",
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
					id = "progress_bar_1_copy",
					label = "Health Meter Downed",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							209,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_2",
					label = "Curruption Meter",
					offset = {
						-1412,
						-630,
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
							171,
							48,
							204,
						},
						orientation = "top_bottom",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												186,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												188,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "health_border",
					label = "Health Border",
					offset = {
						-1413,
						-631,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							26,
							202,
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
							material = {
								field = "pocketables.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_1",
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
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-1318,
						-503,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							84,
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
								field = "stimms.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_1",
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
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "rect_2_copy_2_copy_copy_copy",
					label = "Stimm Icon",
					offset = {
						-1318,
						-464,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
												255,
												255,
												255,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_3",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
						rotation = 360,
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
												255,
												255,
												255,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_2_copy",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/small/party_non_grenade",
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
										value = false,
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
											pct = 1,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_1",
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
											op = "false",
										},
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
					id = "text_1_copy_copy_copy_copy_copy",
					label = "Blitz Count",
					offset = {
						-1281,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
											op = "false",
										},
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
												field = "equipment.ranged_uses_ammo",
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
						},
					},
					id = "rect_2_copy_2",
					label = "Ammo Icon No ammo",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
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
					id = "rect_2_copy_2_copy_2_copy",
					label = "Ammo Icon",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = false,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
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
					id = "text_1_copy_copy_copy_copy",
					label = "Ammo %",
					offset = {
						-1281,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
					id = "text_4_copy_copy_2",
					label = "Can be rescued",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							423,
							43,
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
					id = "text_4_copy_copy_copy",
					label = "Rescue In...",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							383,
							55,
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
								field = "profile.tl_display_name",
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
					id = "text_1",
					label = "Name",
					offset = {
						-1601,
						-425,
					},
					style = {
						shadow = true,
						size = {
							608,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.talking",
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
					id = "rect_4_copy_copy_copy",
					label = "VC",
					offset = {
						-1119,
						-570,
					},
					style = {
						color = {
							255,
							184,
							246,
							187,
						},
						size = {
							75,
							75,
						},
						transition = {
							fade_in = 0.20000000000000001,
							fade_out = 0.20000000000000001,
							linger = 0.75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/voice_chat_top",
					},
				},
			},
			offset = {
				232,
				249,
			},
			players = {
				player_1 = {
					in_party = true,
				},
			},
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			summary = "Large player info panel similar to Vermantide 2: NOTE may require custom hud to move some elements.",
			tags = {
				"PlayerInfoLarge",
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.spectated",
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
			label = "Player Info Large p3 Spectate",
			localizations = {},
			member_id = "player_info_large_p3_copy",
			name = "player_info_large_p3_spectate",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												80,
												234,
												90,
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
						},
					},
					id = "equipment_gradient_copy",
					label = "Equipment Gradient",
					offset = {
						-1326,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							100,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												222,
												236,
												60,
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
						},
					},
					id = "equipment_border",
					label = "Equipment Border ",
					offset = {
						-1324,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							30,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_02",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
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
					id = "rect_3_copy_2_copy_copy_2_copy",
					label = "Downed warning",
					offset = {
						-1513,
						-613,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							400,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/terminal_background_team_panels",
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
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3",
					label = "Downed warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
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
												field = "state.alive",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.netted",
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
						},
					},
					id = "rect_3_copy_3_copy_2",
					label = "Disabled warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "rect_2",
					label = "Portrait",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_1",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.disabled",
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
					id = "rect_2_copy",
					label = "Portrait Warning",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							36,
							36,
							36,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							flip = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.alive",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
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
					id = "rect_3_copy_copy",
					label = "Trapped warning",
					offset = {
						-1588,
						-605,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
											op = "true",
										},
										{
											join = "or",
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
					id = "rect_3_copy_2_copy_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/dead",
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
												183,
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
						},
					},
					id = "rect_1_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1375,
						-654,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
						},
					},
					id = "rect_1_copy_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1378,
						-661,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							30,
							30,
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
									list = {
										{
											color = {
												255,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy",
					label = "Toughness Meter",
					offset = {
						-1375,
						-630,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						orientation = "bottom_top",
						shape = "straight",
						size = {
							24,
							200,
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
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												185,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "toughness_border",
					label = "Toughness Border",
					offset = {
						-1376,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							26,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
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
						},
					},
					id = "ability_symbol",
					label = "Ability Symbol",
					offset = {
						-1345,
						-655,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							25,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_cohesion",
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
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
						},
					},
					id = "ability_symbol_2",
					label = "Ability Symbol",
					offset = {
						-1339,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							12,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 50,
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
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy_copy_2",
					label = "Ability Meter",
					offset = {
						-1338,
						-630,
					},
					style = {
						color = {
							255,
							255,
							170,
							72,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							200,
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
										field = "ability.charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_1",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_glow",
					label = "Ability Glow",
					offset = {
						-1339,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							13,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.health",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												181,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												183,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
						},
					},
					id = "rect_1_copy_copy_2",
					label = "Health Symbol",
					offset = {
						-1412,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												250,
												39,
												39,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 50,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1",
					label = "Health Meter",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_1",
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
											pct = 50,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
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
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
						},
					},
					id = "rect_1_copy_copy",
					label = "Health Symbol",
					offset = {
						-1417,
						-663,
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
						material = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
												field = "state.downed",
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
					id = "progress_bar_1_copy",
					label = "Health Meter Downed",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							209,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_2",
					label = "Curruption Meter",
					offset = {
						-1412,
						-630,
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
							171,
							48,
							204,
						},
						orientation = "top_bottom",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												186,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												188,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "health_border",
					label = "Health Border",
					offset = {
						-1413,
						-631,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							26,
							202,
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
							material = {
								field = "pocketables.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_1",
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
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-1318,
						-503,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							84,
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
								field = "stimms.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_1",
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
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "rect_2_copy_2_copy_copy_copy",
					label = "Stimm Icon",
					offset = {
						-1318,
						-464,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
												255,
												255,
												255,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_3",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
						rotation = 360,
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
												255,
												255,
												255,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_2_copy",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/small/party_non_grenade",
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
										value = false,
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
											pct = 1,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_1",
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
											op = "false",
										},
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
					id = "text_1_copy_copy_copy_copy_copy",
					label = "Blitz Count",
					offset = {
						-1281,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
											op = "false",
										},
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
												field = "equipment.ranged_uses_ammo",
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
						},
					},
					id = "rect_2_copy_2",
					label = "Ammo Icon No ammo",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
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
					id = "rect_2_copy_2_copy_2_copy",
					label = "Ammo Icon",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = false,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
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
					id = "text_1_copy_copy_copy_copy",
					label = "Ammo %",
					offset = {
						-1281,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
					id = "text_4_copy_copy_2",
					label = "Can be rescued",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							423,
							43,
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
					id = "text_4_copy_copy_copy",
					label = "Rescue In...",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							383,
							55,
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
								field = "profile.tl_display_name",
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
					id = "text_1",
					label = "Name",
					offset = {
						-1601,
						-425,
					},
					style = {
						shadow = true,
						size = {
							608,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.talking",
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
					id = "rect_4_copy_copy_copy",
					label = "VC",
					offset = {
						-1119,
						-570,
					},
					style = {
						color = {
							255,
							184,
							246,
							187,
						},
						size = {
							75,
							75,
						},
						transition = {
							fade_in = 0.20000000000000001,
							fade_out = 0.20000000000000001,
							linger = 0.75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/voice_chat_top",
					},
				},
			},
			offset = {
				232,
				542,
			},
			players = {
				player_1 = {
					in_party = true,
				},
			},
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			summary = "Large player info panel similar to Vermantide 2: NOTE may require custom hud to move some elements.",
			tags = {
				"PlayerInfoLarge",
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.spectated",
								kind = "source",
								source = "player_3",
							},
							op = "true",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Player Info Large p4 Spectate",
			localizations = {},
			member_id = "player_info_large_p4_copy",
			name = "player_info_large_p4_spectate",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												80,
												234,
												90,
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
						},
					},
					id = "equipment_gradient_copy",
					label = "Equipment Gradient",
					offset = {
						-1326,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							100,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/fade_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												222,
												236,
												60,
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
						},
					},
					id = "equipment_border",
					label = "Equipment Border ",
					offset = {
						-1324,
						-631,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							30,
							200,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_02",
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
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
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
					id = "rect_3_copy_2_copy_copy_2_copy",
					label = "Downed warning",
					offset = {
						-1513,
						-613,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							400,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/terminal_background_team_panels",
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
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3",
					label = "Downed warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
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
												field = "state.alive",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.netted",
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
						},
					},
					id = "rect_3_copy_3_copy_2",
					label = "Disabled warning Glow",
					offset = {
						-1677,
						-695,
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							325,
							325,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "rect_2",
					label = "Portrait",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "profile.portrait",
								kind = "source",
								source = "player_1",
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
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.dead",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.disabled",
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
					id = "rect_2_copy",
					label = "Portrait Warning",
					offset = {
						-1612,
						-630,
					},
					style = {
						color = {
							255,
							36,
							36,
							36,
						},
						size = {
							200,
							200,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							flip = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.alive",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "state.hogtied",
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
					id = "rect_3_copy_copy",
					label = "Trapped warning",
					offset = {
						-1588,
						-605,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							255,
							255,
							214,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
												field = "state.downed",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.netted",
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
					id = "rect_3_copy_3_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							255,
							42,
							42,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/environment_alert",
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
											op = "true",
										},
										{
											join = "or",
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
					id = "rect_3_copy_2_copy_copy",
					label = "Downed warning",
					offset = {
						-1588,
						-605,
					},
					style = {
						color = {
							255,
							193,
							212,
							187,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/dead",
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
												183,
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
						},
					},
					id = "rect_1_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1375,
						-654,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												100,
												190,
												216,
											},
											pct = 0,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
						},
					},
					id = "rect_1_copy_copy_copy_copy",
					label = "Toughness Symbol",
					offset = {
						-1378,
						-661,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							30,
							30,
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
									list = {
										{
											color = {
												255,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												255,
												253,
												198,
												59,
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
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy",
					label = "Toughness Meter",
					offset = {
						-1375,
						-630,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						orientation = "bottom_top",
						shape = "straight",
						size = {
							24,
							200,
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
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												185,
												100,
												190,
												216,
											},
											pct = 100,
										},
										{
											color = {
												185,
												253,
												198,
												59,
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
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "toughness_border",
					label = "Toughness Border",
					offset = {
						-1376,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							26,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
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
						},
					},
					id = "ability_symbol",
					label = "Ability Symbol",
					offset = {
						-1345,
						-655,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							25,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_cohesion",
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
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
						},
					},
					id = "ability_symbol_2",
					label = "Ability Symbol",
					offset = {
						-1339,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							12,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												240,
												139,
												41,
											},
											pct = 100,
										},
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 50,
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
						},
					},
					id = "progress_bar_1_copy_copy_copy_copy_copy_2",
					label = "Ability Meter",
					offset = {
						-1338,
						-630,
					},
					style = {
						color = {
							255,
							255,
							170,
							72,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							200,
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
										field = "ability.charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												158,
												13,
												13,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 100,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_1",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_glow",
					label = "Ability Glow",
					offset = {
						-1339,
						-631,
					},
					style = {
						color = {
							255,
							100,
							190,
							216,
						},
						size = {
							13,
							202,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/frame_tile_2px",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.health",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												181,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												183,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
						},
					},
					id = "rect_1_copy_copy_2",
					label = "Health Symbol",
					offset = {
						-1412,
						-654,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							25,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_vertical",
						opacity = 0.5,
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
												250,
												39,
												39,
											},
											pct = 0,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												255,
												255,
												255,
												255,
											},
											pct = 50,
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
								field = "status.health_percent",
								kind = "source",
								source = "player_1",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1",
					label = "Health Meter",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_1",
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
											pct = 50,
										},
										{
											color = {
												255,
												240,
												139,
												41,
											},
											pct = 15,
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
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
						},
					},
					id = "rect_1_copy_copy",
					label = "Health Symbol",
					offset = {
						-1417,
						-663,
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
						material = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
												field = "state.downed",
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
					id = "progress_bar_1_copy",
					label = "Health Meter Downed",
					offset = {
						-1412,
						-630,
					},
					style = {
						color = {
							255,
							209,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "progress_bar_1_copy_2",
					label = "Curruption Meter",
					offset = {
						-1412,
						-630,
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
							171,
							48,
							204,
						},
						orientation = "top_bottom",
						segment_gap = 2,
						shape = "straight",
						size = {
							24,
							200,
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
										field = "status.health",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												186,
												255,
												255,
												255,
											},
											pct = 50,
										},
										{
											color = {
												188,
												240,
												139,
												41,
											},
											pct = 15,
										},
										{
											color = {
												185,
												250,
												39,
												39,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.health_max",
										kind = "source",
										source = "player_1",
										value = 100,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "health_border",
					label = "Health Border",
					offset = {
						-1413,
						-631,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							26,
							202,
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
							material = {
								field = "pocketables.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_1",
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
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "rect_2_copy_2_copy",
					label = "Pocketable Icon",
					offset = {
						-1318,
						-503,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							84,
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
								field = "stimms.icon",
								kind = "source",
								options = {
									variant = "simple",
								},
								source = "player_1",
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
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "state.dead",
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
					id = "rect_2_copy_2_copy_copy_copy",
					label = "Stimm Icon",
					offset = {
						-1318,
						-464,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
												255,
												255,
												255,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_3",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_throwable",
						rotation = 360,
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
												255,
												255,
												255,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_2_copy_copy_2_copy",
					label = "Blitz Icon",
					offset = {
						-1318,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/throwables/hud/small/party_non_grenade",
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
										value = false,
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
											pct = 1,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_1",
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
											op = "false",
										},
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
					id = "text_1_copy_copy_copy_copy_copy",
					label = "Blitz Count",
					offset = {
						-1281,
						-580,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
											op = "false",
										},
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
												field = "equipment.ranged_uses_ammo",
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
						},
					},
					id = "rect_2_copy_2",
					label = "Ammo Icon No ammo",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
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
					id = "rect_2_copy_2_copy_2_copy",
					label = "Ammo Icon",
					offset = {
						-1318,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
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
							30,
							30,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = false,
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
												255,
												255,
												255,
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
												field = "state.hogtied",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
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
					id = "text_1_copy_copy_copy_copy",
					label = "Ammo %",
					offset = {
						-1281,
						-620,
					},
					players = {
						player_1 = {
							alive = true,
						},
					},
					style = {
						align = "left",
						color = {
							255,
							207,
							227,
							208,
						},
						decimals = 0,
						font_size = 24,
						shadow = true,
						size = {
							84,
							36,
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
					id = "text_4_copy_copy_2",
					label = "Can be rescued",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							423,
							43,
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
					id = "text_4_copy_copy_copy",
					label = "Rescue In...",
					offset = {
						-1415,
						-545,
					},
					style = {
						align = "left",
						color = {
							255,
							180,
							196,
							181,
						},
						font_size = 36,
						font_type = "mono_tide_bold",
						size = {
							383,
							55,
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
								field = "profile.tl_display_name",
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
					id = "text_1",
					label = "Name",
					offset = {
						-1601,
						-425,
					},
					style = {
						shadow = true,
						size = {
							608,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.talking",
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
					id = "rect_4_copy_copy_copy",
					label = "VC",
					offset = {
						-1119,
						-570,
					},
					style = {
						color = {
							255,
							184,
							246,
							187,
						},
						size = {
							75,
							75,
						},
						transition = {
							fade_in = 0.20000000000000001,
							fade_out = 0.20000000000000001,
							linger = 0.75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/player_states/voice_chat_top",
					},
				},
			},
			offset = {
				232,
				829,
			},
			players = {
				player_1 = {
					in_party = true,
				},
			},
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			summary = "Large player info panel similar to Vermantide 2: NOTE may require custom hud to move some elements.",
			tags = {
				"PlayerInfoLarge",
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.spectated",
								kind = "source",
								source = "player_4",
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
	label = "Team Panels Large",
	mod_version = 4,
	tags = {
		"Player Info",
	},
}