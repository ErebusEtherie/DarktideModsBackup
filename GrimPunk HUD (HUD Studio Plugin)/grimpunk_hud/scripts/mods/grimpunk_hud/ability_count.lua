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
	label = "Ability Count",
	localizations = {},
	name = "ability_count",
	nodes = {
		{
			id = "chain_copy",
			label = "Chain",
			offset = {
				-365,
				183,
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
			id = "background",
			label = "Background",
			offset = {
				-59,
				153,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					30,
					30,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
			},
		},
		{
			id = "frame",
			label = "Frame",
			offset = {
				-74,
				138,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					60,
					60,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/circular_frame",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "ability.charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										211,
										221,
										210,
									},
									pct = 1,
								},
								{
									color = {
										177,
										231,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_1",
								value = 5,
							},
							scale = "number",
						},
					},
					text = {
						field = "ability.charges",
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
			id = "counter",
			label = "Counter",
			offset = {
				-76,
				158,
			},
			style = {
				align = "center",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 24,
				font_type = "machine_medium",
				shadow = true,
				size = {
					65,
					20,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
	},
	offset = {
		44,
		-34,
	},
	save_name = "ability_count",
	scale_anchor = "origin",
	transition = {
		delay = 0.5,
		fade_in = 0.29999999999999999,
		fade_out = 0.14999999999999999,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "ability.max_charges",
						kind = "source",
						source = "player_1",
					},
					op = ">=",
					rhs = {
						kind = "fixed",
						value = 2,
					},
				},
				{
					join = "and",
					lhs = {
						field = "ability.charges",
						kind = "source",
						source = "player_1",
					},
					op = ">=",
					rhs = {
						kind = "fixed",
						value = 1,
					},
				},
				{
					join = "and",
					lhs = {
						field = "state.aiming",
						kind = "source",
						source = "player_1",
					},
					op = "false",
				},
				{
					join = "and",
					lhs = {
						field = "combo.heavy_is_special",
						kind = "source",
						source = "player_1",
					},
					op = "false",
				},
				{
					join = "and",
					lhs = {
						field = "device.is_equipped",
						kind = "source",
						source = "player_1",
						value = 1,
					},
					op = "false",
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