return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " Compact Player Panel (Mirrored Vertically)",
	library_label = " Compact Player Panel (Mirrored Vertically)",
	localizations = {},
	name = "_compact_player_panel_mirrored_vertically",
	nodes = {
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_hexagon_gray_til_charge",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 4,
			id = "ability_icon",
			label = "Ability Icon",
			offset = {
				-166,
				207,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					73,
					66,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 0.80000000000000004,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame_glow",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 4,
			id = "ability_icon_shine",
			label = "Ability Icon Shine",
			offset = {
				-182,
				187,
			},
			style = {
				color = {
					255,
					195,
					215,
					195,
				},
				size = {
					105,
					106,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 1,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame_hexagon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 4,
			id = "ability_icon_frame",
			label = "Ability Icon Frame",
			offset = {
				-180,
				186,
			},
			style = {
				color = {
					77,
					255,
					255,
					255,
				},
				size = {
					103,
					108,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 0.80000000000000004,
			},
		},
		{
			callbacks = {
				value = {
					text = {
						field = "ability.cooldown_seconds_to_next_charge",
						kind = "source",
						source = "player_1",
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
									op = ">",
									rhs = {
										kind = "fixed",
										value = 0,
									},
								},
								{
									join = "and",
									lhs = {
										field = "ability.is_active",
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
			group = 4,
			id = "ability_timer",
			label = "Ability Timer",
			offset = {
				-168,
				206,
			},
			style = {
				align = "center_center",
				decimals = 0,
				font_size = 26,
				shadow = true,
				size = {
					75,
					68,
				},
			},
			type = "text",
			update_rate = "data",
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
							current = {
								field = "state.downed",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										246,
										69,
										69,
									},
									pct = 0,
								},
								{
									color = {
										255,
										216,
										229,
										207,
									},
									pct = 0,
								},
								{
									color = {
										255,
										216,
										229,
										207,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "boolean",
						},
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
				},
			},
			group = 7,
			id = "progress_bar_1_copy",
			label = "Health bar",
			offset = {
				-84,
				258,
			},
			style = {
				bg_color = {
					75,
					0,
					0,
					0,
				},
				color = {
					255,
					216,
					229,
					207,
				},
				fill_shadow_color = {
					91,
					255,
					255,
					255,
				},
				segment_gap = 4,
				size = {
					267,
					13,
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
				},
			},
			group = 7,
			id = "progress_bar_1_copy_copy",
			label = "Corruption bar",
			offset = {
				-84,
				258,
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
					227,
					108,
					238,
				},
				fill_material = "content/ui/materials/hud/backgrounds/boss_health_fill",
				fill_shadow_color = {
					91,
					174,
					81,
					220,
				},
				orientation = "right_left",
				segment_gap = 5,
				size = {
					268,
					13,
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
						field = "ability.progress_percent_to_max_charges",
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
						field = "ability.max_charges",
						kind = "source",
						source = "player_1",
					},
					thresholds = {
						kind = "fixed",
					},
				},
			},
			id = "progress_bar_3",
			label = "Ability Charge Bar",
			offset = {
				-84,
				235,
			},
			style = {
				bg_color = {
					75,
					0,
					0,
					0,
				},
				color = {
					255,
					82,
					224,
					193,
				},
				fill_shadow_color = {
					91,
					82,
					224,
					193,
				},
				segment_gap = 3,
				size = {
					268,
					5,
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
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										255,
										108,
										187,
										196,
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
					fill_shadow_color = {
						kind = "fixed",
					},
					max = {
						kind = "fixed",
					},
				},
			},
			id = "progress_bar_1",
			label = "Toughness Bar",
			offset = {
				-84,
				245,
			},
			style = {
				bg_color = {
					75,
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
				fill_shadow_color = {
					91,
					125,
					225,
					234,
				},
				size = {
					268,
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
										field = "state.seconds_until_rescuable",
										kind = "source",
										source = "player_1",
									},
									op = ">=",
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
			id = "text_4_copy",
			label = "Rescue In...",
			offset = {
				-152,
				211,
			},
			style = {
				align = "right",
				color = {
					255,
					255,
					255,
					255,
				},
				font_size = 18,
				font_type = "mono_tide_bold",
				shadow = true,
				size = {
					336,
					21,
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
						field = "pocketables.icon_small",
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
			group = 5,
			id = "rect_2_copy_2_copy",
			label = "Pocketable Icon",
			offset = {
				-85,
				210,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					216,
					229,
					207,
				},
				size = {
					19,
					19,
				},
			},
			type = "rect",
			values = {
				color_fallback = {
					100,
					216,
					229,
					207,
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
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			group = 5,
			id = "rect_2_copy_2_copy_copy",
			label = "Stimm Icon",
			offset = {
				-64,
				211,
			},
			players = {
				player_1 = {
					in_play = true,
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
					19,
				},
			},
			type = "rect",
			values = {
				color_fallback = {
					100,
					216,
					229,
					207,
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
								field = "blitz.count_percent",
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
									pct = 33,
								},
								{
									color = {
										255,
										216,
										229,
										207,
									},
									pct = 66,
								},
							},
							max = {
								kind = "fixed",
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
										field = "blitz.uses_charges",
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
			group = 5,
			id = "has_expendable_charges_blitz_icon",
			label = "[Has expendable charges] Blitz Icon",
			offset = {
				166,
				209,
			},
			players = {
				player_1 = {
					in_play = true,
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
					18,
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
					material = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "blitz.uses_charges",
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
			group = 5,
			id = "doesnt_use_charges_blitz_icon",
			label = "[Doesnt use charges] Blitz Icon",
			offset = {
				166,
				209,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					216,
					229,
					207,
				},
				size = {
					20,
					18,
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
										216,
										229,
										207,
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
						field = "equipment.ranged_uses_ammo",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 5,
			id = "rect_2",
			label = "Ammo Icon",
			offset = {
				145,
				210,
			},
			players = {
				player_1 = {
					in_play = true,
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
					18,
					16,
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
										216,
										229,
										207,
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
						field = "equipment.ammo_mag_remaining",
						kind = "source",
						source = "player_1",
					},
					text2 = {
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
			group = 5,
			id = "ammo_counter",
			label = "Ammo Counter",
			offset = {
				-36,
				206,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				align = "center_right",
				color = {
					255,
					255,
					255,
					255,
				},
				font_size = 20,
				font_type = "machine_medium",
				segment_order = {
					1,
					2,
				},
				shadow = true,
				size = {
					175,
					24,
				},
				suffix = "/",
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
						kind = "fixed",
					},
					segment_color4 = {
						field = "identity.slot_color",
						kind = "source",
						source = "player_1",
					},
					text = {
						field = "profile.total_level",
						kind = "source",
						source = "player_1",
					},
					text2 = {
						field = "profile.havoc_rank",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
					},
					text4 = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 6,
			id = "player_name_and_rank",
			label = "Player name and rank",
			offset = {
				-86,
				272,
			},
			style = {
				align = "center_left",
				color = {
					255,
					216,
					229,
					207,
				},
				font_size = 20,
				font_type = "proxima_nova_bold",
				hide_when2 = "zero",
				prefix = " ",
				prefix2 = "",
				segment_order = {
					4,
					3,
					1,
					2,
				},
				segment_size = 90,
				separator = " ",
				separator3 = " ",
				separator4 = " ",
				shadow = true,
				shrink_to_fit = true,
				size = {
					306,
					27,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				mode4 = "fixed",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					text = {
						field = "ability.name_simple",
						kind = "source",
						source = "player_1",
					},
					text4 = {
						field = "ability.name_simple",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 6,
			id = "class_-_ability",
			label = "Class - Ability",
			offset = {
				-85,
				294,
			},
			style = {
				align = "center_left",
				color = {
					227,
					216,
					229,
					207,
				},
				font_size = 17,
				font_type = "proxima_nova_bold",
				segment_order = {
					4,
				},
				shadow = true,
				shrink_to_fit = true,
				size = {
					285,
					27,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode4 = "fixed",
			},
		},
	},
	offset = {
		-20,
		-135,
	},
	save_name = "_compact_player_panel_mirrored_vertically",
	summary = "A compact player panel with an added ability charge bar and icon display.\
\
Add to canvas, reading from any Player, use `Scale` to make it larger or smaller, and reposition it to where you wish.\
\
Remember to `Duplicate` if you want to edit!",
	tags = {
		"team",
		"player_panel",
		"Templates",
	},
	version = 4,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
	},
}