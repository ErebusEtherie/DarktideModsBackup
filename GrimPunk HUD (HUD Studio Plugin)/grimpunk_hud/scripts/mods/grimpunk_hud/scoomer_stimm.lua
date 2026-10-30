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
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Scoomer Stimm",
	localizations = {},
	name = "scoomer_stimm",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								field = "stimms.active",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										255,
										180,
										216,
										183,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										1,
										254,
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
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
										field = "stimms.active",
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
			id = "rect",
			offset = {
				175,
				284,
			},
			style = {
				color = {
					255,
					255,
					1,
					254,
				},
				size = {
					52,
					91,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/hud/combat_talent_glow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "stimms.held_color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "stimms.active",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										117,
										180,
										216,
										183,
									},
									pct = 0,
								},
								{
									color = {
										112,
										255,
										1,
										254,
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
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
										kind = "source",
										source = "player_1",
									},
									op = "==",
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
			offset = {
				154,
				282,
			},
			style = {
				color = {
					112,
					255,
					1,
					254,
				},
				size = {
					100,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_background_glow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "stimms.held_color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "stimms.active",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										158,
										180,
										216,
										183,
									},
									pct = 0,
								},
								{
									color = {
										158,
										255,
										1,
										254,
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
						field = "stimms.icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
										kind = "source",
										source = "player_1",
									},
									negate = true,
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
			id = "stimm_icon",
			label = "Stimm Icon",
			offset = {
				161,
				295,
			},
			style = {
				color = {
					158,
					255,
					1,
					254,
				},
				size = {
					80,
					80,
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
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								field = "stimms.active",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										107,
										180,
										216,
										183,
									},
									pct = 0,
								},
								{
									color = {
										155,
										255,
										1,
										254,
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
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
										kind = "source",
										source = "player_1",
									},
									op = "==",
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
			id = "rect_3",
			offset = {
				134,
				265,
			},
			style = {
				color = {
					191,
					255,
					1,
					254,
				},
				size = {
					130,
					130,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/premium_store/circular_glow",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "stimms.held_color",
						kind = "fixed",
						source = "player_1",
					},
					material = {
						field = "stimms.icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
			id = "rect_1_copy",
			label = "Cooldown Icon",
			offset = {
				161,
				295,
			},
			style = {
				color = {
					255,
					71,
					71,
					71,
				},
				size = {
					80,
					80,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "stimms.held_color",
						kind = "fixed",
						source = "player_1",
					},
					shadow = {
						field = "ability.is_ready",
						kind = "fixed",
						source = "player_1",
					},
					text = {
						field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
			id = "text_1",
			label = "Cooldown Timer",
			offset = {
				124,
				319,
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
				font_type = "proxima_nova_bold",
				shadow = true,
				size = {
					57,
					31,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
				text2 = "s",
				value_mode = "chain",
			},
		},
	},
	offset = {
		-279,
		-124,
	},
	opacity = {
		body = "",
		kind = "fixed",
		value = 1,
	},
	rate_cap = "data",
	save_name = "scoomer_stimm",
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "identity.id",
						kind = "source",
						source = "player_1",
					},
					op = "==",
					rhs = {
						kind = "fixed",
						value = "broker",
					},
				},
				{
					join = "and",
					lhs = {
						field = "stimms.hive_scum_max_charges",
						kind = "source",
						source = "player_1",
					},
					op = "==",
					rhs = {
						kind = "fixed",
						value = 1,
					},
				},
				{
					join = "and",
					lhs = {
						field = "device.is_equipped",
						kind = "source",
						source = "player_1",
						value = 1,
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
}