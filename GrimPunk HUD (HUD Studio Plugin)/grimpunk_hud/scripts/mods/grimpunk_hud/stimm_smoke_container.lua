return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	export_mod = "grimpunk_hud",
	grid_cols = 0,
	grid_rows = 0,
	label = "Stimm Smoke Container",
	localizations = {},
	name = "stimm_smoke_container",
	nodes = {
		{
			id = "rect_1_copy_2",
			offset = {
				-84,
				-400,
			},
			style = {
				color = {
					255,
					180,
					216,
					183,
				},
				size = {
					67,
					299,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/wide_upward_glow",
				rotation = 90,
				uv = "flip_xy",
			},
		},
		{
			id = "rect_1_copy_2_copy",
			offset = {
				-383,
				-400,
			},
			style = {
				color = {
					255,
					180,
					216,
					183,
				},
				size = {
					67,
					299,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/wide_upward_glow",
				rotation = 90,
				uv = "flip_x",
			},
		},
		{
			id = "rect_1",
			offset = {
				-383,
				-465,
			},
			style = {
				color = {
					255,
					180,
					216,
					183,
				},
				size = {
					67,
					299,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/wide_upward_glow",
				rotation = 90,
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
										kind = "fixed",
									},
									op = "==",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "rect_1_copy",
			offset = {
				-84,
				-465,
			},
			style = {
				color = {
					255,
					180,
					216,
					183,
				},
				size = {
					67,
					299,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/wide_upward_glow",
				rotation = 90,
				uv = "flip_y",
			},
		},
	},
	offset = {
		123,
		491,
	},
	rate_cap = "data",
	save_name = "stimm_smoke_container",
	scale_anchor = "origin",
	screen_anchor = "bottom",
	version = 2,
	visible = {
		conditions = {
			rows = {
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
						value = "true",
					},
				},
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