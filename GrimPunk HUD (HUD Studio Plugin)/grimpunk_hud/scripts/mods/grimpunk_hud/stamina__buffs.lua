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
	label = "Stamina + Buffs",
	localizations = {},
	name = "stamina__buffs",
	nodes = {
		{
			id = "chain",
			label = "Chain",
			offset = {
				-553,
				-213,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					330,
					29,
				},
			},
			type = "rect",
			values = {
				clip_amount = 91,
				clip_mode = "clip_top_right",
				material = "content/ui/materials/frames/end_of_round/reward_default_middle",
			},
		},
		{
			id = "buff_frame_lower",
			label = "Buff Frame Lower",
			offset = {
				-337,
				-124,
			},
			style = {
				color = {
					255,
					152,
					175,
					141,
				},
				size = {
					210,
					11,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/stamina_gauge",
				rotation = 0,
			},
		},
		{
			id = "buff_frame_upper",
			label = "Buff Frame Upper",
			offset = {
				-337,
				-165,
			},
			style = {
				color = {
					255,
					152,
					175,
					141,
				},
				size = {
					210,
					11,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/dodge_gauge",
				rotation = 0,
			},
		},
		{
			id = "background_right",
			label = "Background Right",
			offset = {
				-369,
				-194,
			},
			style = {
				color = {
					84,
					255,
					255,
					255,
				},
				size = {
					264,
					112,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/item_name",
				uv = "flip_none",
			},
		},
		{
			id = "background_left",
			label = "Background Left",
			offset = {
				-356,
				-194,
			},
			style = {
				color = {
					84,
					255,
					255,
					255,
				},
				size = {
					264,
					112,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/item_name",
				uv = "flip_x",
			},
		},
		{
			id = "rect_1",
			offset = {
				-251,
				-112,
			},
			style = {
				color = {
					255,
					254,
					159,
					0,
				},
				size = {
					20,
					20,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/presets/preset_14",
			},
		},
		{
			callbacks = {
				value = {
					text = {
						body = "text = \"Crit \" ..block.state.crit_chance()*100 ..\"%\"",
						field = "status.crit_chance_percent",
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
			id = "crit_chance",
			label = "Crit Chance",
			offset = {
				-231,
				-111,
			},
			style = {
				align = "center_left",
				color = {
					255,
					254,
					159,
					0,
				},
				decimals = 1,
				font_size = 14,
				font_type = "machine_medium",
				shadow = true,
				size = {
					84,
					17,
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
					bg_color = {
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
					},
					color = {
						field = "pocketables.color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							list = {
								{
									color = {
										255,
										192,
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
									pct = 25,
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
						field = "status.stamina",
						kind = "source",
						source = "player_1",
					},
					max = {
						field = "status.stamina_max",
						kind = "source",
						source = "player_1",
					},
					segments = {
						field = "status.stamina_max",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "stamina_bar_segmented",
			label = "Stamina bar (segmented)",
			offset = {
				-331,
				-180,
			},
			style = {
				bg_color = {
					202,
					0,
					0,
					0,
				},
				color = {
					255,
					120,
					220,
					255,
				},
				fill_fit = "reveal",
				segment_gap = 4,
				segments = 4,
				size = {
					200,
					11,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
			},
		},
		{
			id = "frame_lower",
			label = "Frame Lower",
			offset = {
				-353,
				-98,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					245,
					20,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/tab_frame_lower",
			},
		},
		{
			id = "frame_upper",
			label = "Frame Upper",
			offset = {
				-353,
				-197,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					245,
					20,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/tab_frame_upper",
			},
		},
	},
	offset = {
		232,
		458,
	},
	rate_cap = "data",
	save_name = "stamina__buffs",
	transition = {
		ease = "in_out",
		fade_in = 0.5,
		fade_out = 0.5,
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