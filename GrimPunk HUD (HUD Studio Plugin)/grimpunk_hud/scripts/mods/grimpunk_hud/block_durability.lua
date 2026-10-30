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
	label = "Block Durability",
	localizations = {},
	name = "block_durability",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.stamina_percent",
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
									pct = 75,
								},
								{
									color = {
										146,
										0,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
				},
			},
			id = "right_2",
			label = "Right 2",
			offset = {
				40,
				-238,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					40,
					40,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/weapons/actions/defence",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.stamina_percent",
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
									pct = 50,
								},
								{
									color = {
										146,
										0,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
				},
			},
			id = "right_1_x0",
			label = "Right 1 (X=0)",
			offset = {
				0,
				-238,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					40,
					40,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/weapons/actions/defence",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.stamina_percent",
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
									pct = 25,
								},
								{
									color = {
										146,
										0,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
				},
			},
			id = "left_1_copy",
			label = "Left 1",
			offset = {
				-40,
				-238,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					40,
					40,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/weapons/actions/defence",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.stamina_percent",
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
										146,
										0,
										0,
										0,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
				},
			},
			id = "left_2",
			label = "Left 2",
			offset = {
				-80,
				-238,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					40,
					40,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/weapons/actions/defence",
			},
		},
	},
	offset = {
		0,
		55,
	},
	rate_cap = "data",
	save_name = "block_durability",
	script = {
		body = "",
	},
	transition = {
		fade_in = 0.34999999999999998,
		fade_out = 0.34999999999999998,
		linger = 0.75,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "state.blocking",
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
}