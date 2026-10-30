return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		1920,
		1080,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "team_panel_player2",
	library_label = "team_panel_player2",
	localizations = {},
	mod_version = 2,
	name = "team_panel_player2",
	nodes = {
		{
			id = "background_gradient",
			label = "Background Gradient",
			offset = {
				-191,
				-63,
			},
			style = {
				color = {
					192,
					0,
					0,
					0,
				},
				size = {
					266,
					49,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/backgrounds/fade_horizontal",
				opacity = 0.65000000000000002,
			},
		},
		{
			callbacks = {
				value = {
					text = {
						kind = "fixed",
					},
					text3 = {
						field = "profile.havoc_rank",
						kind = "source",
						source = "player_2",
					},
				},
			},
			group = 23,
			id = "player_level",
			label = "Player level",
			offset = {
				5,
				-63,
			},
			style = {
				align = "bottom_right",
				color = {
					255,
					215,
					228,
					206,
				},
				font_size = 13,
				font_type = "proxima_nova_bold",
				prefix3 = "",
				segment_order = {
					3,
					1,
				},
				shrink_to_fit = true,
				size = {
					30,
					22,
				},
				visible = true,
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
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
						field = "profile.name",
						kind = "source",
						source = "player_2",
					},
				},
			},
			group = 23,
			id = "player_name",
			label = "Player Name",
			offset = {
				-145,
				-63,
			},
			style = {
				align = "center_left",
				color = {
					255,
					215,
					228,
					206,
				},
				font_size = 16,
				font_type = "proxima_nova_bold",
				segment_order = {
					2,
					1,
				},
				shrink_to_fit = true,
				size = {
					154,
					22,
				},
				visible = true,
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "profile.title_color",
						kind = "source",
						source = "player_2",
					},
					segment_color = {
						field = "identity.slot_color",
						kind = "source",
						source = "player_2",
					},
					text = {
						field = "profile.title",
						kind = "source",
						source = "player_2",
					},
					text2 = {
						field = "profile.name",
						kind = "source",
						source = "player_2",
					},
					text3 = {
						field = "profile.total_level",
						kind = "source",
						source = "player_2",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "profile.title",
										kind = "source",
										source = "player_2",
									},
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = "nil",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			group = 18,
			id = "hub_player_title",
			label = "[Hub] Player Title",
			offset = {
				-145,
				-41,
			},
			players = {
				player_2 = {
					in_party = true,
				},
			},
			style = {
				align = "center_left",
				color = {
					255,
					215,
					228,
					206,
				},
				font_size = 18,
				font_type = "proxima_nova_bold",
				prefix3 = " - ",
				segment_color = {
					255,
					255,
					255,
					255,
				},
				segment_order = {
					1,
					2,
					3,
				},
				separator = " ",
				size = {
					181,
					20,
				},
				suffix3 = " ",
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				text = "Text",
			},
		},
		{
			callbacks = {
				value = {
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
			group = 18,
			id = "mission_can_be_rescued_text_copy",
			label = "[Mission] Can Be Rescued Text",
			offset = {
				-145,
				-41,
			},
			players = {
				player_2 = {
					hogtied = true,
				},
			},
			style = {
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 18,
				segment_order = {
					1,
				},
				size = {
					181,
					20,
				},
			},
			type = "text",
			values = {
				text = "Can be rescued",
			},
		},
		{
			callbacks = {
				value = {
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
										field = "state.seconds_until_rescuable",
										kind = "source",
										source = "player_2",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 18,
			id = "mission_rescue_timer_text",
			label = "[Mission] Rescue Timer Text",
			offset = {
				-145,
				-41,
			},
			style = {
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 18,
				segment_order = {
					1,
					2,
				},
				size = {
					181,
					20,
				},
			},
			type = "text",
			values = {
				mode2 = "fixed",
				text = "Rescue In: ",
				value_mode = "chain",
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
										field = "state.seconds_until_rescuable",
										kind = "source",
										source = "player_2",
									},
									op = "<",
									rhs = {
										kind = "fixed",
										value = 1,
									},
								},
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 18,
			id = "mission_casualty_text_copy_copy",
			label = "[Mission] Casualty Text",
			offset = {
				-145,
				-41,
			},
			style = {
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 18,
				size = {
					181,
					20,
				},
			},
			type = "text",
			values = {
				text = "Casualty",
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
										128,
										255,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 25,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.ammo_reserve_percent",
								kind = "source",
								source = "player_2",
								value = false,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										11,
									},
									pct = 0,
								},
								{
									color = {
										255,
										111,
										133,
										100,
									},
									pct = 25,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							mirror = false,
							payload = "color",
							scale = "number",
						},
					},
					current = {
						field = "equipment.ammo_rounds_remaining_percent",
						kind = "source",
						source = "player_2",
					},
					max = {
						kind = "fixed",
					},
					segment_gap = {
						kind = "fixed",
					},
					segments = {
						kind = "fixed",
					},
					shift = {
						body = "-- Generated from the Condition Builder.\
local archetype_1 = sources.player_2 and sources.player_2.identity and sources.player_2.identity.archetype\
if (\
(tostring(archetype_1) == \"Psyker\")\
) and true or false\
then shift = {0,6}\
else shift = {0,0}\
end",
						kind = "code",
					},
					size = {
						body = "local archetype_1 = sources.player_2.identity.archetype\
if tostring(archetype_1) == \"Psyker\" then size = {36,7}\
else size = {36,13}\
end",
						kind = "code",
					},
					visible = {
						conditions = {
							rows = {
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 21,
			id = "mission_ammo_bar",
			label = "[Mission] Ammo Bar",
			offset = {
				39,
				-40,
			},
			players = {
				player_2 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					111,
					133,
					100,
				},
				segment_gap = 4,
				segments = 1,
				size = {
					36,
					13,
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
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										64,
										0,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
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
					color = {
						kind = "fixed",
					},
					current = {
						field = "status.peril_percent",
						kind = "source",
						source = "player_2",
					},
					max = {
						kind = "fixed",
					},
					segment_gap = {
						kind = "fixed",
					},
					segments = {
						kind = "fixed",
					},
					size = {
						body = "if sources.player_2.equipment.ranged_uses_ammo\
    then size = {36,6}\
    else size = {36,13}\
end",
						kind = "code",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "identity.archetype",
										kind = "source",
										source = "player_2",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 21,
			id = "mission_warp_bar",
			label = "[Mission] warp Bar",
			offset = {
				39,
				-40,
			},
			players = {
				player_2 = {
					in_play = true,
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
					128,
					255,
					0,
					255,
				},
				segment_gap = 1,
				segments = 1,
				size = {
					36,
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
						field = "blitz.color",
						kind = "source",
						source = "player_2",
					},
					material = {
						field = "blitz.icon_small",
						kind = "source",
						source = "player_2",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 21,
			id = "mission_blitz_reserve_indicator",
			label = "[Mission] Blitz Reserve Indicator",
			offset = {
				58,
				-60,
			},
			players = {
				player_2 = {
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
					15,
					16,
				},
			},
			type = "rect",
			values = {
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "pocketables.icon_small",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 21,
			id = "mission_pocketable_icon",
			label = "[Mission] Pocketable Icon",
			offset = {
				40,
				-60,
			},
			players = {
				player_2 = {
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
					16,
					16,
				},
			},
			type = "rect",
			values = {
				color_fallback = {
					100,
					255,
					0,
					0,
				},
				material_fallback = "content/ui/materials/icons/pocketables/hud/small/party_ammo_crate",
				rotation = 0,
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
										255,
										0,
										11,
										11,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 30,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "state.downed",
								kind = "source",
								source = "player_2",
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
						source = "player_2",
					},
					fill_shadow_color = {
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
										field = "state.alive",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 20,
			id = "mission_health_bar",
			label = "[Mission] Health Bar",
			offset = {
				-145,
				-31,
			},
			players = {
				player_2 = {
					in_play = true,
				},
			},
			style = {
				bg_color = {
					100,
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
				segment_gap = 4,
				size = {
					180,
					10,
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
										field = "state.alive",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 20,
			id = "mission_corruption_bar",
			label = "[Mission] Corruption Bar",
			offset = {
				-145,
				-31,
			},
			players = {
				player_2 = {
					in_play = true,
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
					93,
					181,
				},
				orientation = "right_left",
				rotation = 0,
				segment_gap = 4,
				size = {
					180,
					10,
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
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										255,
										0,
										11,
										11,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 30,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.has_golden_toughness",
								kind = "source",
								source = "player_2",
								value = false,
							},
							list = {
								{
									color = {
										255,
										255,
										185,
										14,
									},
									pct = 0,
								},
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
										108,
										187,
										196,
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
										field = "state.downed",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 20,
			id = "mission_toughness_bar",
			label = "[Mission] Toughness Bar",
			offset = {
				-145,
				-40,
			},
			players = {
				player_2 = {
					in_play = true,
				},
			},
			style = {
				bg_color = {
					100,
					0,
					0,
					0,
				},
				color = {
					255,
					108,
					187,
					196,
				},
				fill_shadow_color = {
					0,
					0,
					0,
					0,
				},
				size = {
					180,
					7,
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
								field = "state.in_coherency",
								kind = "source",
								source = "player_2",
								value = false,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 0,
								},
								{
									color = {
										255,
										249,
										197,
										87,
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
					segment_visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "identity.archetype",
										kind = "source",
										source = "player_2",
									},
									negate = true,
									op = "==",
									rhs = {
										kind = "fixed",
										value = "nil",
									},
								},
							},
						},
						kind = "conditions",
					},
					text = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_2",
					},
				},
			},
			group = 22,
			id = "text_1_copy_2_copy",
			label = "Class",
			offset = {
				-191,
				-63,
			},
			players = {
				player_2 = {
					in_party = true,
				},
			},
			style = {
				align = "center_center",
				font_size = 32,
				font_type = "rexlia",
				size = {
					47,
					48,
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
					material = {
						field = "profile.insignia",
						kind = "source",
						source = "player_2",
					},
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			group = 22,
			id = "hub_insignia",
			label = "[Hub] Insignia",
			offset = {
				-215,
				-62,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					21,
					47,
				},
			},
			type = "rect",
			values = {},
		},
	},
	offset = {
		-231,
		237,
	},
	players = {
		player_2 = {
			in_party = true,
		},
	},
	read_from = {
		subject = "player_2",
	},
	save_name = "team_panel_player2",
	scale_anchor = "origin",
	tags = {
		"team",
	},
	version = 5,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
	},
}