return {
	deleted_nodes = {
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
										field = "stimms.held",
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
			id = "available_icon",
			label = "Available Icon",
			offset = {
				-127,
				173,
			},
			style = {
				color = {
					175,
					251,
					253,
					0,
				},
				size = {
					80,
					80,
				},
				visible = false,
			},
			type = "rect",
			values = {},
		},
	},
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
	label = "Normal Stimm",
	localizations = {},
	name = "normal_stimm",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						field = "stimms.held_color",
						kind = "source",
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
										field = "stimms.held",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "available_icon_copy",
			label = "Available Icon",
			offset = {
				-127,
				173,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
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
										field = "stimms.held",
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
			id = "rect_1_copy_copy",
			label = "Cooldown Icon",
			offset = {
				-127,
				173,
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
			values = {
				material = "content/ui/materials/icons/pocketables/hud/syringe_broker",
			},
		},
	},
	offset = {
		9,
		-2,
	},
	opacity = {
		kind = "fixed",
		value = 0.90000000000000002,
	},
	rate_cap = "data",
	save_name = "normal_stimm",
	version = 2,
	visible = {
		conditions = {
			rows = {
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
						value = 0,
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