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
	label = "Ammo",
	localizations = {},
	name = "ammo",
	nodes = {
		{
			id = "ammo_frame",
			label = "Ammo Frame",
			offset = {
				-222,
				96,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					165,
					191,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/buttons/mastery_tree/wintrack_reward_holder",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.ammo_rounds_remaining_percent",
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
										255,
										228,
										182,
										84,
									},
									pct = 25,
								},
								{
									color = {
										255,
										206,
										107,
										64,
									},
									pct = 1,
								},
								{
									color = {
										255,
										173,
										53,
										53,
									},
									pct = 0,
								},
							},
							max = {
								field = "ability.progress_percent_to_max_charges",
								kind = "fixed",
								source = "player_1",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
					material = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_reserve_max",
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
			id = "reserves_icon",
			label = "Reserves Icon",
			offset = {
				-165,
				247,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					15,
					15,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/icons/party_ammo",
				rotation = 2,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.ammo_rounds_remaining_percent",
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
										255,
										228,
										182,
										84,
									},
									pct = 25,
								},
								{
									color = {
										255,
										206,
										107,
										64,
									},
									pct = 1,
								},
								{
									color = {
										255,
										173,
										53,
										53,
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
					text = {
						field = "equipment.ammo_rounds_remaining_percent",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_reserve_max",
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
			id = "text_3",
			label = "Ammo Total Percent",
			offset = {
				-190,
				245,
			},
			style = {
				align = "right",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 15,
				shadow = true,
				size = {
					77,
					35,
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
					text = {
						field = "equipment.ammo_mag_remaining",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "equipment.ammo_mag_max",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_reserve_max",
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
			id = "text_1",
			label = "Magazine",
			offset = {
				-197,
				195,
			},
			style = {
				align = "center",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 30,
				shadow = true,
				size = {
					114,
					37,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode3 = "fixed",
				text = "Text",
				text2 = "/",
				value_mode = "chain",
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
										field = "equipment.ammo_reserve_max",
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
			id = "magazine_icon",
			label = "Magazine Icon",
			offset = {
				-166,
				148,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					50,
					50,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/presets/preset_16",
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
										field = "equipment.ammo_reserve_max",
										kind = "source",
										source = "player_1",
									},
									negate = true,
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
			id = "icon_copy_copy",
			label = "Icon",
			offset = {
				-155,
				249,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					35,
					12,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/symbols/infinite",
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
										field = "equipment.ammo_reserve_max",
										kind = "source",
										source = "player_1",
									},
									negate = true,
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
			id = "icon_copy",
			label = "Icon",
			offset = {
				-180,
				192,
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
					30,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/symbols/infinite",
			},
		},
	},
	offset = {
		766,
		221,
	},
	rate_cap = "data",
	save_name = "ammo",
	screen_anchor = "bottom",
	version = 2,
	visible = {
		conditions = {
			rows = {},
		},
		kind = "conditions",
	},
}