return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	export_mod = "SwampyHud",
	gamemodes = {
		mourningstar = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Morning Star Info",
	localizations = {},
	name = "morning_star_info",
	nodes = {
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
						field = "state.exists",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "text_1",
			label = "Player Name",
			offset = {
				-84,
				-539,
			},
			style = {
				shadow = true,
				size = {
					514,
					45,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			id = "rect_1",
			label = "Glow",
			offset = {
				-86,
				-656,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					411,
					114,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/backgrounds/fade_horizontal",
			},
		},
		{
			id = "rect_1_copy_2",
			label = "Frame R",
			offset = {
				256,
				-656,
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
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
			},
		},
		{
			id = "rect_1_copy_3_copy",
			label = "Frame M",
			offset = {
				36,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					218,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
			},
		},
		{
			id = "rect_1_copy_3",
			label = "Frame L",
			offset = {
				-85,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					119,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
			},
		},
		{
			id = "rect_1_copy_3_copy_copy",
			label = "Frame",
			offset = {
				-84,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					412,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/frame_tile_1px",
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
							rows = {},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy",
			label = "Ranged Icon",
			offset = {
				47,
				-601,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
						field = "equipment.melee_icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy_copy",
			label = "Melee Icon",
			offset = {
				48,
				-651,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
						field = "blitz.icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy",
			label = "Blitz Icon",
			offset = {
				268,
				-594,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
						field = "ability.icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy_copy",
			label = "Ability Icon",
			offset = {
				271,
				-646,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
						field = "ability.icon_frame",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy_copy_copy",
			label = "Ability Icon frame",
			offset = {
				256,
				-658,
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
			id = "rect_1_copy",
			label = "Portrait",
			offset = {
				-75,
				-649,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					100,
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
						field = "profile.insignia",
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
			id = "rect_1_copy_copy",
			label = "Portrait",
			offset = {
				-139,
				-672,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					150,
				},
			},
			type = "rect",
			values = {},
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
			id = "rect_4_copy",
			label = "VC",
			offset = {
				-66,
				-750,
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
		{
			id = "player_1",
			label = "===PLAYER 1===",
			offset = {
				-151,
				-687,
			},
			style = {
				color = {
					0,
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
			values = {},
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
						field = "state.exists",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "text_1",
			label = "Player Name",
			offset = {
				482,
				-539,
			},
			players = {
				player_2 = {
					in_party = true,
				},
			},
			style = {
				shadow = true,
				size = {
					514,
					45,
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
			id = "rect_1",
			label = "Glow",
			offset = {
				480,
				-656,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					411,
					114,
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
			id = "rect_1_copy_2",
			label = "Frame R",
			offset = {
				822,
				-656,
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
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
			id = "rect_1_copy_3_copy",
			label = "Frame M",
			offset = {
				602,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					218,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
			id = "rect_1_copy_3",
			label = "Frame L",
			offset = {
				481,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					119,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
			id = "rect_1_copy_3_copy_copy",
			label = "Frame",
			offset = {
				482,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					412,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/frame_tile_1px",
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
								source = "player_2",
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
						source = "player_2",
					},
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_9_copy_copy",
			label = "Ranged Icon",
			offset = {
				613,
				-601,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
								source = "player_2",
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
						field = "equipment.melee_icon",
						kind = "source",
						source = "player_2",
					},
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_9_copy_copy_copy",
			label = "Melee Icon",
			offset = {
				614,
				-651,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
								source = "player_2",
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
						field = "blitz.icon",
						kind = "source",
						source = "player_2",
					},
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy",
			label = "Blitz Icon",
			offset = {
				834,
				-594,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
								source = "player_2",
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
						field = "ability.icon",
						kind = "source",
						source = "player_2",
					},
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy_copy",
			label = "Ability Icon",
			offset = {
				837,
				-646,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
								source = "player_2",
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
						field = "ability.icon_frame",
						kind = "source",
						source = "player_2",
					},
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
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_2",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy_copy_copy",
			label = "Ability Icon frame",
			offset = {
				822,
				-658,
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
			id = "rect_1_copy",
			label = "Portrait",
			offset = {
				491,
				-649,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					100,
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
						field = "profile.insignia",
						kind = "source",
						source = "player_2",
					},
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
			id = "rect_1_copy_copy",
			label = "Portrait",
			offset = {
				427,
				-672,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					150,
				},
			},
			type = "rect",
			values = {},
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
				500,
				-750,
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
		{
			id = "player_2_copy",
			label = "===PLAYER 2===",
			offset = {
				-151,
				-687,
			},
			style = {
				color = {
					0,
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
			values = {},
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
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_3",
									},
									op = "true",
								},
							},
						},
						field = "state.exists",
						kind = "conditions",
						source = "player_3",
					},
				},
			},
			id = "text_1",
			label = "Player Name",
			offset = {
				1049,
				-539,
			},
			style = {
				shadow = true,
				size = {
					514,
					45,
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
										field = "state.in_party",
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
			id = "rect_1",
			label = "Glow",
			offset = {
				1047,
				-656,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					411,
					114,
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
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_1_copy_2",
			label = "Frame R",
			offset = {
				1389,
				-656,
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
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
										field = "state.in_party",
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
			id = "rect_1_copy_3_copy",
			label = "Frame M",
			offset = {
				1169,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					218,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
										field = "state.in_party",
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
			id = "rect_1_copy_3",
			label = "Frame L",
			offset = {
				1048,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					119,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
										field = "state.in_party",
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
			id = "rect_1_copy_3_copy_copy",
			label = "Frame",
			offset = {
				1049,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					412,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/frame_tile_1px",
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
								source = "player_3",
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
						source = "player_3",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_3",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_3",
					},
				},
			},
			id = "rect_9_copy_copy",
			label = "Ranged Icon",
			offset = {
				1180,
				-601,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
								source = "player_3",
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
						field = "equipment.melee_icon",
						kind = "source",
						source = "player_3",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_3",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_3",
					},
				},
			},
			id = "rect_9_copy_copy_copy",
			label = "Melee Icon",
			offset = {
				1181,
				-651,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
								source = "player_3",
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
						field = "blitz.icon",
						kind = "source",
						source = "player_3",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_3",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_3",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy",
			label = "Blitz Icon",
			offset = {
				1401,
				-594,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
								source = "player_3",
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
						field = "ability.icon",
						kind = "source",
						source = "player_3",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_3",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_3",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy_copy",
			label = "Ability Icon",
			offset = {
				1404,
				-646,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
								source = "player_3",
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
						field = "ability.icon_frame",
						kind = "source",
						source = "player_3",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_3",
									},
									op = "true",
								},
							},
						},
						field = "equipment.ranged_uses_ammo",
						kind = "conditions",
						source = "player_3",
					},
				},
			},
			id = "rect_9_copy_copy_copy_copy_copy_copy",
			label = "Ability Icon frame",
			offset = {
				1389,
				-658,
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
										field = "state.in_party",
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
			id = "portrait",
			label = "Portrait",
			offset = {
				1058,
				-649,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					100,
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
						field = "profile.insignia",
						kind = "source",
						source = "player_3",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_1_copy_copy",
			label = "Portrait",
			offset = {
				994,
				-672,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					150,
				},
			},
			type = "rect",
			values = {},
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
			id = "rect_4_copy_copy_copy_2",
			label = "VC",
			offset = {
				1063,
				-750,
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
		{
			id = "player_3_copy",
			label = "===PLAYER 3===",
			offset = {
				-151,
				-687,
			},
			style = {
				color = {
					0,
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
			values = {},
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
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
										kind = "source",
										source = "player_4",
									},
									op = "true",
								},
							},
						},
						field = "state.exists",
						kind = "conditions",
						source = "player_4",
					},
				},
			},
			id = "text_1",
			label = "Player Name",
			offset = {
				1616,
				-539,
			},
			style = {
				shadow = true,
				size = {
					514,
					45,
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
										field = "state.in_party",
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
			id = "rect_1",
			label = "Glow",
			offset = {
				1614,
				-656,
			},
			style = {
				color = {
					49,
					175,
					211,
					171,
				},
				size = {
					411,
					114,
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
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_1_copy_2",
			label = "Frame R",
			offset = {
				1956,
				-656,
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
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
										field = "state.in_party",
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
			id = "rect_1_copy_3_copy",
			label = "Frame M",
			offset = {
				1736,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					218,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
										field = "state.in_party",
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
			id = "frame_l",
			label = "Frame L",
			offset = {
				1615,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					119,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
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
										field = "state.in_party",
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
			id = "rect_1_copy_3_copy_copy",
			label = "Frame",
			offset = {
				1616,
				-656,
			},
			style = {
				color = {
					255,
					152,
					195,
					154,
				},
				size = {
					412,
					115,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/frame_tile_1px",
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
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_9_copy_copy",
			label = "Ranged Icon",
			offset = {
				1747,
				-601,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_9_copy_copy_copy",
			label = "Melee Icon",
			offset = {
				1748,
				-651,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					180,
					50,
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
						field = "blitz.icon",
						kind = "source",
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_9_copy_copy_copy_copy",
			label = "Blitz Icon",
			offset = {
				1968,
				-594,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
						field = "ability.icon",
						kind = "source",
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_9_copy_copy_copy_copy_copy",
			label = "Ability Icon",
			offset = {
				1971,
				-646,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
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
						field = "ability.icon_frame",
						kind = "source",
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "ability_icon_frame",
			label = "Ability Icon frame",
			offset = {
				1956,
				-658,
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
										field = "state.in_party",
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
			id = "rect_1_copy",
			label = "Portrait",
			offset = {
				1625,
				-649,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					100,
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
						field = "profile.insignia",
						kind = "source",
						source = "player_4",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.in_party",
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
			id = "rect_1_copy_copy",
			label = "Portrait",
			offset = {
				1561,
				-672,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					150,
				},
			},
			type = "rect",
			values = {},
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
			id = "rect_4_copy_copy_copy_3",
			label = "VC",
			offset = {
				1630,
				-750,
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
		{
			id = "player_4",
			label = "===PLAYER 4===",
			offset = {
				-151,
				-687,
			},
			style = {
				color = {
					0,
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
			values = {},
		},
	},
	offset = {
		-1046,
		1215,
	},
	scale_anchor = "bottom",
	screen_anchor = "bottom",
	summary = "Contains info for all players in lobby while in the Morningstar Hub",
	tags = {
		"Morningstar",
	},
	version = 2,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
	},
}