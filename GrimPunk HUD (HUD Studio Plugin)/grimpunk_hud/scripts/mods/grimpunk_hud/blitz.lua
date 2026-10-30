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
	label = "Blitz",
	localizations = {},
	name = "blitz",
	nodes = {
		{
			callbacks = {
				value = {
					current = {
						field = "blitz.progress_percent_to_next_charge",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										body = "",
										field = "blitz.is_refilling",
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
										field = "blitz.progress_percent_to_next_charge",
										kind = "source",
										source = "player_1",
									},
									op = "<",
									rhs = {
										kind = "fixed",
										value = 100,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "progress_bar_1",
			offset = {
				211,
				109,
			},
			style = {
				color = {
					255,
					162,
					222,
					51,
				},
				orientation = "bottom_top",
				segments = 4,
				shape = "straight",
				size = {
					12,
					86,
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
						field = "blitz.cooldown_seconds_to_next_charge",
						kind = "source",
						source = "player_1",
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
										value = "",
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
										field = "blitz.cooldown_seconds_to_next_charge",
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
			label = "Regen Timer",
			offset = {
				157,
				116,
			},
			style = {
				align = "center_right",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 22,
				font_type = "mono_tide_bold",
				shadow = true,
				size = {
					50,
					70,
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
										162,
										222,
										51,
									},
									pct = 1,
								},
								{
									color = {
										167,
										231,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								field = "blitz.max_count",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							scale = "number",
						},
					},
					text = {
						field = "blitz.count",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "blitz.max_count",
						kind = "source",
						source = "player_1",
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
			id = "text_1_copy",
			label = "Count",
			offset = {
				83,
				165,
			},
			style = {
				align = "center",
				color = {
					255,
					255,
					20,
					20,
				},
				font_size = 33,
				font_type = "machine_medium",
				shadow = true,
				size = {
					102,
					26,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
				text = "Text",
				text2 = "/",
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
										field = "blitz.is_equipped",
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
						kind = "conditions",
					},
				},
			},
			id = "stimm_frame_copy",
			label = "Stimm Frame",
			offset = {
				107,
				110,
			},
			style = {
				color = {
					255,
					162,
					222,
					51,
				},
				size = {
					55,
					52,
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
					color = {
						kind = "fixed",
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
										162,
										222,
										51,
									},
									pct = 1,
								},
								{
									color = {
										255,
										139,
										139,
										139,
									},
									pct = 0,
								},
							},
							max = {
								field = "blitz.max_count",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							payload = "color",
							scale = "number",
						},
					},
					material = {
						field = "blitz.icon",
						kind = "source",
						source = "player_1",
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
			id = "blitz_icon_no_charges",
			label = "Blitz Icon (no charges)",
			offset = {
				109,
				111,
			},
			style = {
				color = {
					255,
					162,
					222,
					51,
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
										139,
										139,
										139,
									},
									pct = 0,
								},
								{
									color = {
										255,
										162,
										222,
										51,
									},
									pct = 1,
								},
							},
							max = {
								field = "blitz.max_count",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							payload = "color",
							scale = "number",
						},
					},
					material = {
						field = "blitz.icon",
						kind = "source",
						source = "player_1",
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
			id = "blitz_icon_charges",
			label = "Blitz Icon (charges)",
			offset = {
				109,
				111,
			},
			style = {
				color = {
					255,
					162,
					222,
					51,
				},
				size = {
					50,
					50,
				},
			},
			type = "rect",
			values = {
				color_fallback = {
					255,
					162,
					222,
					51,
				},
				material_fallback = "content/ui/materials/hud/interactions/icons/grenade",
			},
		},
	},
	offset = {
		-30,
		87,
	},
	opacity = {
		kind = "fixed",
		value = 0.80000000000000004,
	},
	rate_cap = "data",
	save_name = "blitz",
	scale = {
		kind = "fixed",
		value = 0.80000000000000004,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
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