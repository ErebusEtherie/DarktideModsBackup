return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " Vanilla Ability Container",
	library_label = " Vanilla Ability Container",
	localizations = {},
	mod_version = 3,
	name = "ability_container",
	nodes = {
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 3,
			id = "icon",
			label = "Icon",
			offset = {
				-6,
				-32,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					92,
					80,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 0.80000000000000004,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 3,
			id = "frame",
			label = "Frame",
			offset = {
				-25,
				-57,
			},
			style = {
				color = {
					255,
					195,
					215,
					195,
				},
				size = {
					130,
					130,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 1,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame_glow",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 3,
			id = "shine",
			label = "Shine",
			offset = {
				-25,
				-57,
			},
			style = {
				color = {
					255,
					195,
					215,
					195,
				},
				size = {
					130,
					130,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 1,
			},
		},
		{
			callbacks = {
				value = {
					text = {
						field = "ability.cooldown_seconds_to_next_charge",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.is_ready",
										kind = "source",
										source = "player_1",
									},
									op = "false",
								},
								{
									join = "and",
									lhs = {
										field = "ability.is_active",
										kind = "source",
										source = "player_1",
									},
									op = "false",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			group = 3,
			id = "timer",
			label = "Timer",
			offset = {
				-8,
				-33,
			},
			style = {
				align = "center_center",
				decimals = 0,
				font_size = 26,
				shadow = true,
				size = {
					94,
					82,
				},
			},
			type = "text",
			update_rate = "data",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			callbacks = {
				value = {
					text = {
						field = "ability.charges",
						kind = "source",
						source = "player_1",
					},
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
									op = ">",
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
			id = "charges",
			label = "Charges",
			offset = {
				-8,
				-62,
			},
			style = {
				align = "center_center",
				decimals = 0,
				font_size = 22,
				shadow = true,
				size = {
					94,
					28,
				},
			},
			type = "text",
			update_rate = "data",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
	},
	offset = {
		-38,
		-11,
	},
	rate_cap = "data",
	save_name = "ability_container",
	summary = " Faithful 1:1 recreation of the vanilla Ability Container.\
\
Add to canvas, reading from any player, use `Scale` to make it larger or smaller, and reposition it to where you wish.\
\
Remember to `Duplicate` if you want to edit!",
	tags = {
		"Vanilla",
		"Ability",
	},
	version = 4,
}