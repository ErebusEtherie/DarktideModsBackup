return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " Vanilla Player 2..4 Panel",
	library_label = " Vanilla Player 2..4 Panel",
	localizations = {},
	mod_version = 2,
	name = "_vanilla_player_24_panel",
	nodes = {
		{
			id = "background_gradient",
			label = "Background Gradient",
			locked = true,
			offset = {
				-146,
				-61,
			},
			style = {
				color = {
					80,
					167,
					190,
					151,
				},
				size = {
					357,
					65,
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
					material = {
						field = "profile.insignia",
						kind = "source",
						source = "player_2",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mourningstar = true,
			},
			group = 18,
			id = "hub_insignia",
			label = "[Hub] Insignia",
			offset = {
				-187,
				-67,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					33,
					79,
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
				},
			},
			group = 18,
			id = "hub__mission_portrait",
			label = "[Hub & Mission] Portrait",
			offset = {
				-152,
				-70,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					74,
					82,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "state.status_icon",
						kind = "source",
						source = "player_2",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 18,
			id = "mission_portrait_status_indicator",
			label = "[Mission] Portrait Status Indicator",
			offset = {
				-152,
				-70,
			},
			style = {
				color = {
					255,
					246,
					69,
					69,
				},
				size = {
					74,
					82,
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
					segment_color = {
						field = "identity.slot_color",
						kind = "source",
						source = "player_2",
					},
					text = {
						field = "identity.archetype",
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
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			id = "hub_player_class_copy",
			label = "[Hub] Player Class",
			offset = {
				-72,
				-19,
			},
			style = {
				align = "center_left",
				color = {
					255,
					112,
					125,
					103,
				},
				font_size = 15,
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
				shadow = true,
				shrink_to_fit = true,
				size = {
					148,
					22,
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
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			id = "hub_player_title_copy",
			label = "[Hub] Player Title",
			offset = {
				-72,
				-38,
			},
			style = {
				align = "center_left",
				color = {
					255,
					215,
					228,
					206,
				},
				font_size = 17,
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
				shadow = true,
				shrink_to_fit = true,
				size = {
					149,
					22,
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
					segment_color = {
						kind = "fixed",
					},
					text = {
						field = "identity.text_icon",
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
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			id = "hub_player_name_copy",
			label = "[Hub] Player Name",
			offset = {
				-72,
				-60,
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
				segment_order = {
					1,
					2,
					3,
				},
				separator = " ",
				shadow = true,
				shrink_to_fit = true,
				size = {
					268,
					22,
				},
				suffix3 = " ",
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				text = "Text",
				value_mode = "chain",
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
			id = "mission_can_be_rescued_text_copy",
			label = "[Mission] Can Be Rescued Text",
			offset = {
				-72,
				-18,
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
				shadow = true,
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
			id = "mission_rescue_timer_text",
			label = "[Mission] Rescue Timer Text",
			offset = {
				-72,
				-18,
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
				shadow = true,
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
			id = "mission_casualty_text_copy_copy",
			label = "[Mission] Casualty Text",
			offset = {
				-72,
				-18,
			},
			style = {
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 18,
				shadow = true,
			},
			type = "text",
			values = {
				text = "Casualty",
			},
		},
		{
			callbacks = {
				value = {
					segment_color = {
						field = "identity.slot_color",
						kind = "source",
						source = "player_2",
					},
					text = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_2",
					},
					text2 = {
						field = "profile.name",
						kind = "source",
						source = "player_2",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "mission_player_name",
			label = "[Mission] Player Name",
			offset = {
				-72,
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
				segment_color = {
					255,
					255,
					255,
					255,
				},
				segment_order = {
					1,
					2,
				},
				separator = " ",
				shadow = true,
				shrink_to_fit = true,
				size = {
					263,
					22,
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
					segments = {
						body = "if sources.player_2.state.downed then\
    segments = 1\
else\
    segments = sources.player_2.status.wounds\
end",
						kind = "code",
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
			group = 16,
			id = "mission_health_bar",
			label = "[Mission] Health Bar",
			offset = {
				-72,
				-9,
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
					9,
				},
			},
			type = "progress_bar",
			update_rate = "data",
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
			group = 16,
			id = "mission_corruption_bar",
			label = "[Mission] Corruption Bar",
			locked = true,
			offset = {
				-72,
				-9,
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
				fill_material = "content/ui/materials/hud/backgrounds/player_health_fill",
				orientation = "right_left",
				rotation = 0,
				segment_gap = 4,
				size = {
					180,
					9,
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
						field = "status.toughness_color",
						kind = "source",
						source = "player_1",
					},
					current = {
						field = "status.toughness_percent",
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
			id = "mission_toughness_bar",
			label = "[Mission] Toughness Bar",
			offset = {
				-72,
				-18,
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
				size = {
					180,
					5,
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
						field = "equipment.ammo_color",
						kind = "source",
						source = "player_2",
					},
					material = {
						kind = "fixed",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 17,
			id = "ammo_reserve_indicator",
			label = "Ammo Reserve Indicator",
			offset = {
				-54,
				-39,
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
					16,
					15,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/icons/party_ammo",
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
			group = 17,
			id = "blitz_reserve_indicator",
			label = "Blitz Reserve Indicator",
			offset = {
				-72,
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
					255,
					255,
					255,
				},
				size = {
					16,
					16,
				},
			},
			type = "rect",
			values = {},
		},
	},
	offset = {
		5,
		53,
	},
	players = {
		player_2 = {
			in_party = true,
		},
	},
	read_from = {
		offer = {
			"player_1",
			"player_2",
			"player_3",
			"player_4",
		},
	},
	save_name = "_vanilla_player_24_panel",
	scale_anchor = "origin",
	summary = " Faithful 1:1 recreation of the vanilla player 2-4 panel.\
\
Add to canvas, reading from Player 2-4, use `Scale` to make it larger or smaller, and reposition it to where you wish.\
\
Remember to `Duplicate` if you want to edit!",
	tags = {
		"Player Panel",
		"Vanilla",
		"player_panel",
		"team",
	},
	version = 4,
}