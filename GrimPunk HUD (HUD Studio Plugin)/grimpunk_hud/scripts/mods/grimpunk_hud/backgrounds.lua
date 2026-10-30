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
	label = "Backgrounds",
	localizations = {},
	name = "backgrounds",
	nodes = {
		{
			id = "right_2_copy",
			label = "Right",
			offset = {
				-121,
				111,
			},
			style = {
				color = {
					135,
					255,
					255,
					255,
				},
				size = {
					284,
					95,
				},
			},
			type = "rect",
			values = {
				clip_amount = 95,
				material = "content/ui/materials/backgrounds/item_name",
				uv = "flip_none",
			},
		},
		{
			id = "right",
			label = "Right",
			offset = {
				-16,
				135,
			},
			style = {
				color = {
					255,
					154,
					154,
					154,
				},
				size = {
					79,
					47,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/dividers/horizontal_frame_big_lower",
				rotation = -90,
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
			id = "left",
			label = "Left",
			offset = {
				-151,
				111,
			},
			style = {
				color = {
					135,
					255,
					255,
					255,
				},
				size = {
					284,
					95,
				},
			},
			type = "rect",
			values = {
				clip_amount = 95,
				material = "content/ui/materials/backgrounds/item_name",
				uv = "flip_x",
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
			id = "left_2",
			label = "Left",
			offset = {
				-67,
				135,
			},
			style = {
				color = {
					255,
					154,
					154,
					154,
				},
				size = {
					79,
					47,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/dividers/horizontal_frame_big_lower",
				rotation = -90,
				uv = "flip_y",
			},
		},
	},
	offset = {
		0,
		50,
	},
	rate_cap = "data",
	save_name = "backgrounds",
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