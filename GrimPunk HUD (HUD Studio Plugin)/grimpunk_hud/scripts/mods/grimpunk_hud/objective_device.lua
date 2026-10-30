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
	label = "Objective Device",
	localizations = {},
	name = "objective_device",
	nodes = {
		{
			callbacks = {
				value = {
					material = {
						field = "device.icon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "device.held",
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
			id = "device_available",
			label = "Device Available",
			offset = {
				462,
				406,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					100,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/auspex_scanner",
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "device.icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "device.held",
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
			id = "device_available_copy",
			label = "Device Available",
			offset = {
				421,
				360,
			},
			style = {
				color = {
					108,
					165,
					227,
					141,
				},
				size = {
					183,
					165,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/lobby_timer/ready_fill",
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
										field = "device.is_equipped",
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
			id = "rect_1",
			offset = {
				471,
				411,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					83,
					94,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/hover",
			},
		},
	},
	offset = {
		-20,
		-20,
	},
	rate_cap = "data",
	save_name = "objective_device",
	screen_anchor = "bottom",
	version = 2,
	visible = {
		kind = "conditions",
	},
}