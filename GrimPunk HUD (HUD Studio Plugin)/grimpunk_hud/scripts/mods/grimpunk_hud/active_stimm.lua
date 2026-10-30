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
	label = "Active Stimm",
	localizations = {},
	name = "active_stimm",
	nodes = {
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
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_seconds_remaining",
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
			id = "rect_1_copy_copy_copy",
			label = "Active Icon",
			offset = {
				-87,
				-319,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					70,
					70,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/circumstances/havoc/havoc_mutator_stimmed_minions",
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
					shadow = {
						field = "ability.is_ready",
						kind = "fixed",
						source = "player_1",
					},
					text = {
						field = "stimms.active_seconds_remaining",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_seconds_remaining",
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
			id = "text_1_copy",
			label = "Active Timer",
			offset = {
				-22,
				-298,
			},
			style = {
				align = "center",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 22,
				font_type = "proxima_nova_bold",
				shadow = true,
				size = {
					45,
					30,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
				text2 = " s",
				value_mode = "chain",
			},
		},
	},
	offset = {
		30,
		-4,
	},
	rate_cap = "data",
	save_name = "active_stimm",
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