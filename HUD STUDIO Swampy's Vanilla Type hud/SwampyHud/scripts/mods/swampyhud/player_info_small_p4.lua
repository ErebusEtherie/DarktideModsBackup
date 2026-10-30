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
	label = "Player Info small p4",
	localizations = {},
	name = "player_info_small_p4",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								field = "equipment.melee_is_equipped",
								kind = "source",
								source = "player_4",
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
			id = "rect_2_copy_copy",
			label = "Player Inner Shadow",
			offset = {
				-165,
				128,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					320,
					85,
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
					bg_color = {
						field = "pocketables.color",
						kind = "fixed",
						source = "player_4",
						thresholds = {
							list = {
								{
									color = {
										140,
										0,
										0,
										0,
									},
									pct = 1,
								},
								{
									color = {
										255,
										125,
										38,
										38,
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
					color = {
						body = "",
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_4",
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
						source = "player_4",
					},
					max = {
						field = "status.toughness_regular_max",
						kind = "fixed",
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
									op = "false",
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
			id = "progress_bar_1",
			label = "Toughness Bar",
			offset = {
				-76,
				180,
			},
			players = {
				player_1 = {
					alive = true,
				},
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
				size = {
					207,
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
						source = "player_4",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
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
										field = "state.downed",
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
									rhs = {
										field = "ability.charges",
										kind = "source",
										source = "player_4",
									},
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
			id = "progress_bar_1_copy_copy_2",
			label = "Health bar",
			offset = {
				-76,
				192,
			},
			players = {
				player_1 = {
					alive = true,
				},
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
					255,
					255,
					255,
				},
				segment_gap = 4,
				size = {
					207,
					12,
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
						field = "status.health_percent",
						kind = "source",
						source = "player_4",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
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
			label = "Health bar Downed",
			offset = {
				-76,
				192,
			},
			players = {
				player_1 = {
					alive = true,
				},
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
					255,
					76,
					76,
				},
				segment_gap = 4,
				size = {
					207,
					12,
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
						source = "player_4",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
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
			id = "progress_bar_1_copy_copy",
			label = "Corruption bar",
			offset = {
				-76,
				192,
			},
			players = {
				player_1 = {
					alive = true,
				},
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
					12,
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
										234,
										149,
										90,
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
						field = "ability.max_charges",
						kind = "fixed",
						source = "player_4",
					},
					segments = {
						field = "ability.max_charges",
						kind = "source",
						source = "player_4",
					},
					thresholds = {
						body = "",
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
									op = "false",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_3",
			label = "Ability Bar",
			offset = {
				-76,
				207,
			},
			players = {
				player_1 = {
					alive = true,
				},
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
					234,
					149,
					90,
				},
				rotation = 0,
				segment_gap = 3,
				segments = 4,
				size = {
					207,
					8,
				},
				thresholds = {
					{
						color = {
							255,
							248,
							80,
							63,
						},
						pct = 0,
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
					text = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_4",
					},
					text2 = {
						field = "profile.name",
						kind = "fixed",
						source = "player_4",
					},
					text3 = {
						field = "profile.tl_display_name",
						kind = "source",
						source = "player_4",
					},
					text4 = {
						field = "profile.level",
						kind = "fixed",
						source = "player_4",
					},
					text5 = {
						field = "profile.true_level",
						kind = "fixed",
						source = "player_1",
					},
					text6 = {
						body = "",
						field = "ability.charges",
						kind = "fixed",
						source = "player_4",
					},
					text7 = {
						field = "profile.tl_display_name",
						kind = "fixed",
						source = "player_4",
					},
				},
			},
			id = "text_3",
			label = "Class - Ability",
			offset = {
				-76,
				131,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				font_size = 18,
				font_type = "proxima_nova_bold",
				shadow = true,
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				mode4 = "fixed",
				mode5 = "fixed",
				mode6 = "fixed",
				mode7 = "fixed",
				text = "Text",
				text2 = " ",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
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
						field = "pocketables.deployable_is_held",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "rect_2_copy_2_copy",
			label = "Pocketable Icon",
			offset = {
				-75,
				156,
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
					20,
					20,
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
						field = "stimms.held",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "rect_2_copy_2_copy_copy",
			label = "Stimm Icon",
			offset = {
				-55,
				156,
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
					20,
					20,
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
						field = "blitz.icon",
						kind = "fixed",
						source = "player_4",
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
						field = "blitz.is_throwable",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_2_copy_copy_2",
			label = "Blitz Icon",
			offset = {
				-33,
				159,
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
					15,
					15,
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
						field = "blitz.icon",
						kind = "fixed",
						source = "player_4",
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
							},
						},
						field = "blitz.is_throwable",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_2_copy",
			label = "Blitz Icon",
			offset = {
				-33,
				159,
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
										field = "equipment.ranged_uses_ammo",
										kind = "source",
										source = "player_4",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "rect_2",
			label = "Ammo Icon",
			offset = {
				-14,
				159,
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
						kind = "thresholds",
						source = "player_4",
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
								field = "ability.max_charges",
								kind = "fixed",
								source = "player_4",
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
									op = "false",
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
			id = "text_1_copy_copy_copy",
			label = "Ammo %",
			offset = {
				4,
				157,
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
				font_size = 16,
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
										source = "player_4",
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
			id = "text_4_copy_copy_2",
			label = "Can be rescued",
			offset = {
				-75,
				164,
			},
			style = {
				align = "left",
				color = {
					255,
					180,
					196,
					181,
				},
				font_size = 25,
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
				mode3 = "fixed",
				text = "Can be rescued",
				text3 = " ",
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
						field = "state.dead",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "text_4_copy_copy_copy",
			label = "Rescue In...",
			offset = {
				-75,
				164,
			},
			style = {
				align = "left",
				color = {
					255,
					180,
					196,
					181,
				},
				font_size = 25,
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
					color = {
						body = "",
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.downed",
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
								field = "state.downed",
								kind = "conditions",
								source = "player_4",
								value = false,
							},
							list = {
								{
									color = {
										255,
										164,
										87,
										34,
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
					material = {
						field = "profile.portrait_frame",
						kind = "fixed",
						source = "player_4",
					},
				},
			},
			id = "rect_1_copy",
			label = "Player Icon",
			offset = {
				-166,
				128,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					85,
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_medium_inner_shadow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						body = "",
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "state.downed",
												kind = "source",
												source = "player_4",
											},
											op = "true",
										},
									},
								},
								field = "state.downed",
								kind = "conditions",
								source = "player_4",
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
						field = "profile.portrait_frame",
						kind = "fixed",
						source = "player_4",
					},
				},
			},
			id = "player_icon",
			label = "Player Icon",
			offset = {
				-166,
				128,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					85,
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/line_thin_detailed_01",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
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
			id = "icon_-_psyker",
			label = "Icon - Psyker",
			offset = {
				-166,
				128,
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
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/classes/psyker_terminal_shadow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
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
			id = "icon_-_skitarri_copy",
			label = "Icon - Skitarri",
			offset = {
				-166,
				128,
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
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/classes/cryptic_terminal_shadow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Veteran",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "icon_-_veteran_copy",
			label = "Icon - Veteran",
			offset = {
				-166,
				128,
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
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/classes/veteran_terminal_shadow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Arbitrator",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "icon_-_arbites_copy",
			label = "Icon - Arbites",
			offset = {
				-166,
				128,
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
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/classes/adamant_terminal_shadow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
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
			id = "icon_-_zealot_copy",
			label = "Icon - Zealot",
			offset = {
				-166,
				128,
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
					85,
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
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
									},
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
			id = "icon_-_scum_copy",
			label = "Icon - Scum",
			offset = {
				-166,
				128,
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
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/classes/broker_terminal_shadow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_4",
						thresholds = {
							current = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "state.disabled",
												kind = "source",
												source = "player_4",
												value = "",
											},
											op = "true",
										},
										{
											join = "or",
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
									},
								},
								kind = "conditions",
								value = false,
							},
							list = {
								{
									color = {
										255,
										53,
										53,
										53,
									},
									pct = 0,
								},
								{
									color = {
										255,
										184,
										246,
										187,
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
										field = "identity.archetype",
										kind = "source",
										source = "player_4",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Ogryn",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "icon_-_ogryn_copy",
			label = "Icon - Ogryn",
			offset = {
				-166,
				128,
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
					85,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/classes/ogryn_terminal_shadow",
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
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_3_copy_2_copy_copy_copy",
			label = "Downed warning",
			offset = {
				-166,
				128,
			},
			style = {
				color = {
					255,
					193,
					212,
					187,
				},
				size = {
					85,
					85,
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
					uvs = {
						body = "",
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
						field = "state.disabled",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "rect_3_copy_copy_copy",
			label = "Trapped warning",
			offset = {
				-173,
				120,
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
					100,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/player_states/incapacitated",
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
			id = "rect_3_copy",
			label = "Downed warning",
			offset = {
				-173,
				120,
			},
			style = {
				color = {
					255,
					255,
					42,
					42,
				},
				size = {
					100,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/player_states/incapacitated",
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
			id = "rect_4",
			label = "VC",
			offset = {
				140,
				145,
			},
			style = {
				color = {
					255,
					184,
					246,
					187,
				},
				size = {
					50,
					50,
				},
				transition = {
					linger = 0.5,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/player_states/voice_chat_top",
			},
		},
	},
	offset = {
		-1046,
		437,
	},
	players = {
		player_4 = {
			in_party = true,
		},
	},
	scale_anchor = "bottom_left",
	screen_anchor = "bottom",
	summary = "Small compact player info similar to vanilla info panel",
	tags = {
		"PlayerInfoSmall",
	},
	version = 2,
	visible = {
		conditions = {
			rows = {},
		},
		field = "state.alive",
		kind = "conditions",
		source = "player_4",
	},
}