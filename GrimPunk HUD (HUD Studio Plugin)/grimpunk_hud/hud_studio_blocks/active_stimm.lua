return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Active Stimm",
	library_label = "Active Stimm",
	localizations = {},
	member_id = "Active_Stimm",
	name = "active_stimm",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_id",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "syringe_broker_pocketable",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "broker_stimm",
			label = "Broker Stimm",
			offset = {
				-108,
				-330,
			},
			style = {
				color = {
					225,
					255,
					50,
					255,
				},
				size = {
					90,
					90,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/syringe_broker",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_id",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "syringe_corruption_pocketable",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "corruption_stimm",
			label = "Corruption Stimm",
			offset = {
				-108,
				-330,
			},
			style = {
				color = {
					225,
					50,
					255,
					50,
				},
				size = {
					90,
					90,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/syringe",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_id",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "syringe_speed_boost_pocketable",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "speed_stimm",
			label = "Speed Stimm",
			offset = {
				-108,
				-330,
			},
			style = {
				color = {
					225,
					50,
					50,
					255,
				},
				size = {
					90,
					90,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/syringe_speed",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_id",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "syringe_power_boost_pocketable",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "power_stimm",
			label = "Power Stimm",
			offset = {
				-108,
				-330,
			},
			style = {
				color = {
					225,
					255,
					50,
					50,
				},
				size = {
					90,
					90,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/syringe_power",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					material = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.active_id",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "syringe_ability_boost_pocketable",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "ability_stimm",
			label = "Ability Stimm",
			offset = {
				-108,
				-330,
			},
			style = {
				color = {
					225,
					255,
					255,
					50,
				},
				size = {
					90,
					90,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/pocketables/hud/syringe_ability",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					shadow = {
						kind = "fixed",
					},
					text = {
						field = "stimms.active_seconds_remaining",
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
			id = "timer",
			label = "Timer",
			offset = {
				-33,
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
		-2,
	},
	rate_cap = "data",
	save_name = "active_stimm",
	version = 4,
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