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
	label = "Player 1 (You)",
	localizations = {},
	name = "player_1_you",
	nodes = {
		{
			callbacks = {
				value = {
					text = {
						field = "state.seconds_until_rescuable",
						kind = "fixed",
						source = "player_1",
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
									op = "==",
									rhs = {
										kind = "fixed",
										value = "true",
									},
								},
								{
									join = "and",
									lhs = {
										field = "state.seconds_until_rescuable",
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
						field = "state.dead",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "text_4_copy",
			label = "Rescue In...",
			offset = {
				-54,
				218,
			},
			style = {
				align = "right",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 20,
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
					text = {
						field = "state.seconds_until_rescuable",
						kind = "fixed",
						source = "player_1",
					},
					text2 = {
						field = "state.seconds_until_rescuable",
						kind = "fixed",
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
									op = "==",
									rhs = {
										kind = "fixed",
										value = 0,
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
										value = "true",
									},
								},
							},
						},
						field = "state.dead",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "needs_to_be_rescued",
			label = "Needs to be rescued",
			offset = {
				-54,
				218,
			},
			style = {
				align = "right",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 20,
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
				text = "Needs to be rescued",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
						thresholds = {
							list = {
								{
									color = {
										177,
										231,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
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
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_1",
					},
					segments = {
						body = "if \
sources.player_1.status.wounds_max",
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
						field = "ability.is_ready",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "health_bar",
			label = "Health bar",
			offset = {
				-73,
				191.25,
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
				fill_flip = "flip_x",
				segment_gap = 4,
				size = {
					280,
					17,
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
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "health_number",
			label = "Health Number",
			offset = {
				214,
				194,
			},
			style = {
				align = "center_left",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 18,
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
						source = "player_1",
					},
					max = {
						field = "status.health_max",
						kind = "fixed",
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
			id = "progress_bar_1_copy_copy",
			label = "Corruption bar",
			offset = {
				-73,
				191,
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
					280,
					17,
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
						source = "player_1",
						thresholds = {
							current = {
								body = "",
								field = "status.toughness_percent",
								kind = "source",
								source = "player_1",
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
								kind = "fixed",
								value = 100,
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
						source = "player_1",
					},
					max = {
						field = "status.toughness_regular_max",
						kind = "fixed",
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
			id = "progress_bar_1",
			label = "Toughness Bar",
			offset = {
				-73,
				172,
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
				fill_material = "content/ui/materials/hud/backgrounds/interaction_background",
				size = {
					280,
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
					color = {
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "toughness_number",
			label = "Toughness Number",
			offset = {
				214,
				172,
			},
			style = {
				align = "center_left",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 18,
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
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
						thresholds = {
							list = {
								{
									color = {
										177,
										231,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 0,
								},
								{
									color = {
										255,
										211,
										221,
										210,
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
					max = {
						field = "status.health_max",
						kind = "fixed",
						source = "player_1",
					},
					segments = {
						field = "status.wounds_max",
						kind = "fixed",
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
						source = "player_1",
					},
				},
			},
			id = "downed_health_bar",
			label = "Downed health bar",
			offset = {
				-73,
				191.25,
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
					280,
					17,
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
					material = {
						field = "profile.portrait",
						kind = "source",
						source = "player_1",
					},
					material_fallback = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
				},
			},
			id = "portrait",
			label = "Portrait",
			offset = {
				-170,
				120,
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
					color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
					},
					text = {
						field = "identity.text_icon",
						kind = "source",
						source = "player_1",
					},
					text2 = {
						field = "profile.name",
						kind = "fixed",
						source = "player_1",
					},
					text3 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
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
				-73,
				148,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 20,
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
	},
	offset = {
		-748,
		289,
	},
	rate_cap = "data",
	save_name = "player_1_you",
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
		field = "state.exists",
		kind = "source",
		source = "player_1",
	},
}