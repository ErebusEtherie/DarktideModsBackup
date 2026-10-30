return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " Vanilla Player 1 Panel",
	library_label = " Vanilla Player 1 Panel",
	localizations = {},
	name = "vanilla_player_1_panel",
	nodes = {
		{
			group = 14,
			id = "background_gradient",
			label = "Background Gradient",
			locked = true,
			offset = {
				-741,
				393,
			},
			style = {
				color = {
					80,
					167,
					190,
					151,
				},
				size = {
					350,
					80,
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
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mourningstar = true,
			},
			group = 14,
			id = "hub_insignia",
			label = "[Hub] Insignia",
			offset = {
				-807,
				383,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					42,
					100,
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
				},
			},
			group = 14,
			id = "hub__mission_portrait",
			label = "[Hub & Mission] Portrait",
			offset = {
				-766,
				383,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					90,
					100,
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
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 14,
			id = "mission_portrait_status_indicator",
			label = "[Mission] Portrait Status Indicator",
			offset = {
				-766,
				383,
			},
			style = {
				color = {
					255,
					246,
					69,
					69,
				},
				size = {
					90,
					100,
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
						source = "player_1",
					},
					text = {
						field = "identity.archetype",
						kind = "source",
						source = "player_1",
					},
					text2 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "profile.total_level",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			id = "hub_player_class",
			label = "[Hub] Player Class",
			offset = {
				-668,
				446,
			},
			style = {
				align = "center_left",
				color = {
					255,
					112,
					125,
					103,
				},
				font_size = 19,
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
					380,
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
						source = "player_1",
					},
					segment_color = {
						field = "identity.slot_color",
						kind = "source",
						source = "player_1",
					},
					text = {
						field = "profile.title",
						kind = "source",
						source = "player_1",
					},
					text2 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "profile.total_level",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			id = "hub_player_title",
			label = "[Hub] Player Title",
			offset = {
				-668,
				425,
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
				shadow = true,
				shrink_to_fit = true,
				size = {
					380,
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
						source = "player_1",
					},
					text2 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "profile.total_level",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				mourningstar = true,
			},
			id = "hub_player_name_copy",
			label = "[Hub] Player Name",
			offset = {
				-668,
				401,
			},
			style = {
				align = "center_left",
				color = {
					255,
					215,
					228,
					206,
				},
				font_size = 24,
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
					370,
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
			id = "mission_can_be_rescued_text",
			label = "[Mission] Can Be Rescued Text",
			offset = {
				-672,
				439,
			},
			players = {
				player_1 = {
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
				font_size = 20,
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "mission_rescue_timer_text",
			label = "[Mission] Rescue Timer Text",
			offset = {
				-672,
				439,
			},
			style = {
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 20,
				segment_order = {
					1,
					2,
				},
				separator = " ",
				shadow = true,
			},
			type = "text",
			values = {
				mode2 = "fixed",
				text = "Rescue in:",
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
										source = "player_1",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "mission_casualty_text_copy",
			label = "[Mission] Casualty Text",
			offset = {
				-672,
				439,
			},
			style = {
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 20,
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
						source = "player_1",
					},
					text = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_1",
					},
					text2 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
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
				-671,
				398,
			},
			style = {
				align = "center_left",
				color = {
					255,
					178,
					201,
					163,
				},
				font_size = 20,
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
					352,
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
					segments = {
						body = "if sources.player_1.state.downed then\
    segments = 1\
else\
    segments = sources.player_1.status.wounds\
end",
						kind = "code",
					},
					visible = {
						field = "state.alive",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 12,
			id = "mission_health_bar",
			label = "[Mission] Health Bar",
			offset = {
				-673,
				443,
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
					280,
					16,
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
						source = "player_1",
					},
					segments = {
						field = "status.wounds_max",
						kind = "source",
						source = "player_1",
					},
					visible = {
						field = "state.alive",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 12,
			id = "mission_corruption_bar",
			label = "[Mission] Corruption Bar",
			offset = {
				-673,
				443,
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
					280,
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
					segment_color = {
						body = "segment_color = block.state.h_1_c",
						kind = "code",
					},
					segment_color2 = {
						body = "segment_color2 = block.state.h_2_c",
						kind = "code",
					},
					segment_color3 = {
						body = "segment_color3 = block.state.h_3_c",
						kind = "code",
					},
					text = {
						body = "\
text = block.state.h_1",
						kind = "code",
					},
					text2 = {
						body = "\
text2 = block.state.h_2",
						kind = "code",
					},
					text3 = {
						body = "\
text3 = block.state.h_3",
						kind = "code",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 12,
			id = "mission_health_text",
			label = "[Mission] Health Text",
			offset = {
				-387,
				445,
			},
			style = {
				color = {
					255,
					216,
					229,
					207,
				},
				font_size = 18,
				font_type = "machine_medium",
				segment_order = {
					1,
					2,
					3,
				},
				separator = " ",
				separator2 = " ",
				shadow = true,
				size = {
					49,
					16,
				},
			},
			type = "text",
			update_rate = "data",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				value_mode = "chain",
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
						source = "player_1",
					},
					visible = {
						field = "state.alive",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 13,
			id = "mission_toughness_bar",
			label = "[Mission] Toughness Bar",
			offset = {
				-673,
				427,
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
					280,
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
					segment_color = {
						body = "segment_color = block.state.t_1_c",
						kind = "code",
					},
					segment_color2 = {
						body = "segment_color2 = block.state.t_2_c",
						kind = "code",
					},
					segment_color3 = {
						body = "segment_color3 = block.state.t_3_c",
						kind = "code",
					},
					text = {
						body = "\
text = block.state.t_1",
						kind = "code",
					},
					text2 = {
						body = "\
text2 = block.state.t_2",
						kind = "code",
					},
					text3 = {
						body = "\
text3 = block.state.t_3",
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
			group = 13,
			id = "mission_toughness_text",
			label = "[Mission] Toughness Text",
			offset = {
				-387,
				425,
			},
			style = {
				color = {
					255,
					108,
					187,
					196,
				},
				font_size = 18,
				font_type = "machine_medium",
				segment_order = {
					1,
					2,
					3,
				},
				separator = " ",
				separator2 = " ",
				shadow = true,
				size = {
					49,
					16,
				},
			},
			type = "text",
			update_rate = "data",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				mode3 = "fixed",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					segment_color = {
						kind = "fixed",
					},
					text = {
						field = "status.toughness_gold",
						kind = "source",
						source = "player_1",
					},
					visible = {
						field = "status.has_golden_toughness",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 13,
			id = "mission_gold_toughness_text",
			label = "[Mission] Gold Toughness Text",
			offset = {
				-344,
				425,
			},
			style = {
				backing_color = {
					0,
					255,
					255,
					255,
				},
				color = {
					255,
					196,
					195,
					108,
				},
				font_size = 18,
				font_type = "machine_medium",
				prefix = "+ ",
				segment_order = {
					1,
				},
				shadow = true,
				size = {
					45,
					16,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				value_mode = "chain",
			},
		},
	},
	offset = {
		548,
		-423,
	},
	rate_cap = "data",
	save_name = "vanilla_player_1_panel",
	scale_anchor = "origin",
	script = {
		body = "------------------------------------------------------------------------------------------------------------------------------\
-- The vanilla game splits health and toughness into digits, then draws it with a space\
-- in-between in digit. This script does the same thing, for both toughness and health,\
-- so that they can both do simple lookups in their text segments.\
-------------------------------------------------------------------------------------------------------------------------------\
\
-- Define our colors, only once\
if not state.t_color then\
    state.t_color = { 255, 108, 187, 196 }\
    state.t_color_dark = { 255, 64, 142, 154 }\
    state.h_color = { 255, 216, 229, 207 }\
    state.h_color_dark = { 255, 112, 125, 103 }\
end\
\
-- This runs once, then only on change, saving doing some work until we take damge/regen\
if not state.t_1 or anim.changed(state, \"t\",  sources.player_1.status.toughness_regular) then\
    local value = math.ceil(sources.player_1.status.toughness_regular)\
    \
    state.t_1 = math.floor(value / 100)\
    state.t_1_c = state.t_1 <= 0 and state.t_color_dark or state.t_color\
    state.t_2 = math.floor(value / 10) % 10\
    state.t_2_c = state.t_1 <= 0 and state.t_2 <= 0 and state.t_color_dark or state.t_color\
    state.t_3 = value % 10\
    state.t_3_c = state.t_1 <= 0 and state.t_2 <= 0 and state.t_3 <= 0 and state.t_color_dark or state.t_color\
end\
\
-- This runs once, then only on change, saving doing some work until we take damge/regen\
if not state.h_1 or anim.changed(state, \"h\",  sources.player_1.status.health) then\
    local value = math.ceil(sources.player_1.status.health)\
    \
    state.h_1 = math.floor(value / 100)\
    state.h_1_c = state.h_1 <= 0 and state.h_color_dark or state.h_color\
    state.h_2 = math.floor(value / 10) % 10\
    state.h_2_c = state.h_1 <= 0 and state.h_2 <= 0 and state.h_color_dark or state.h_color\
    state.h_3 = value % 10\
    state.h_3_c = state.h_1 <= 0 and state.h_2 <= 0 and state.h_3 <= 0 and state.h_color_dark or state.h_color\
end\
",
	},
	summary = " Faithful 1:1 recreation of the vanilla player 1 panel. Intended to be used for Player 1, as that panel is larger than teammate panels.\
\
Add to canvas, reading from Player 1, use `Scale` to make it larger or smaller, and reposition it to where you wish.\
\
Remember to `Duplicate` if you want to edit!",
	tags = {
		"Vanilla",
		"Player Panel",
	},
	version = 4,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
	},
}