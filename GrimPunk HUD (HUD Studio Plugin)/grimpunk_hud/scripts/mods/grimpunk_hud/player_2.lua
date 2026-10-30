return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	export_mod = "grimpunk_hud",
	gamemodes = {
		meatgrinder = true,
		mission = true,
		mourningstar = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Player 2",
	localizations = {},
	name = "player_2",
	nodes = {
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
					current = {
						field = "status.health_percent",
						kind = "source",
						source = "player_2",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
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
						field = "ability.is_ready",
						kind = "conditions",
						source = "player_2",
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
						source = "player_2",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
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
						body = "",
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_2",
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
						body = "",
						field = "status.toughness_percent",
						kind = "source",
						source = "player_2",
					},
					max = {
						field = "status.toughness_regular_max",
						kind = "fixed",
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
				fill_material = "content/ui/materials/hud/backgrounds/interaction_background",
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
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_2",
					},
					segments = {
						field = "status.wounds_max",
						kind = "fixed",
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
									op = "==",
									rhs = {
										kind = "fixed",
										value = "true",
									},
								},
							},
						},
						field = "ability.is_ready",
						kind = "conditions",
						source = "player_2",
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
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_2",
					},
					text = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_2",
					},
					text2 = {
						field = "profile.name",
						kind = "fixed",
						source = "player_2",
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
						field = "pocketables.deployable_is_held",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_2_copy_2_copy",
			label = "Pocketable Icon",
			offset = {
				-77,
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
						field = "stimms.held",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_2_copy_2_copy_copy",
			label = "Stimm Icon",
			offset = {
				-60,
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
						field = "blitz.icon",
						kind = "fixed",
						source = "player_2",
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
						field = "blitz.is_refilling",
						kind = "conditions",
						source = "player_2",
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
						body = "",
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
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
						field = "pocketables.color",
						kind = "fixed",
						source = "player_2",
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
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
						field = "state.seconds_until_rescuable",
						kind = "fixed",
						source = "player_2",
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
						field = "state.dead",
						kind = "conditions",
						source = "player_2",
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
			callbacks = {
				value = {
					material = {
						field = "profile.portrait_unframed",
						kind = "source",
						source = "player_2",
					},
					material_fallback = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_2",
					},
				},
			},
			id = "portrait",
			label = "Portrait",
			offset = {
				-165,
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
				-162,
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
				-171,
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
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_2",
					},
					material = {
						field = "ability.icon",
						kind = "source",
						source = "player_2",
					},
					material_fallback = {
						body = "",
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
				-183,
				190,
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
			id = "ability_frame",
			label = "Ability Frame",
			offset = {
				-195,
				175,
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
					64,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/hex_frame",
			},
		},
	},
	offset = {
		-745,
		156,
	},
	rate_cap = "data",
	save_name = "player_2",
	screen_anchor = "bottom_left",
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "state.exists",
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
		field = "state.exists",
		kind = "source",
		source = "player_2",
	},
}