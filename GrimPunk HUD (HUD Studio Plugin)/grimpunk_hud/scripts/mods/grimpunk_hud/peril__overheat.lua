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
	label = "Peril & Overheat",
	localizations = {},
	name = "peril__overheat",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								body = "current = player_1.status.peril_percent + player_1.equipment.ranged_overheat_percent",
								field = "ability.progress_percent_to_max_charges",
								kind = "code",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										205,
										120,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										92,
										92,
									},
									pct = 84,
								},
								{
									color = {
										255,
										225,
										31,
										31,
									},
									pct = 100,
								},
								{
									color = {
										255,
										255,
										141,
										56,
									},
									pct = 50,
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
						body = "text = player_1.status.peril_percent + player_1.equipment.ranged_overheat_percent",
						field = "status.peril_percent",
						kind = "fixed",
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
			id = "text_1",
			label = "PerilOverheat",
			offset = {
				-198,
				140,
			},
			style = {
				align = "top_left",
				color = {
					255,
					211,
					221,
					210,
				},
				font_size = 50,
				font_type = "machine_medium",
				shadow = true,
				size = {
					118,
					39,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "100",
				text2 = "%",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_1",
						thresholds = {
							current = {
								body = "current = player_1.status.peril_percent + player_1.equipment.ranged_overheat_percent",
								field = "ability.progress_percent_to_max_charges",
								kind = "code",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										255,
										205,
										120,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										92,
										92,
									},
									pct = 84,
								},
								{
									color = {
										255,
										225,
										31,
										31,
									},
									pct = 100,
								},
								{
									color = {
										255,
										255,
										141,
										56,
									},
									pct = 50,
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
					material = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
				},
			},
			id = "rect_1",
			offset = {
				-238,
				133,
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
				material = "content/ui/materials/icons/presets/preset_20",
			},
		},
	},
	offset = {
		-66,
		54,
	},
	rate_cap = "data",
	save_name = "peril__overheat",
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "status.peril_percent",
						kind = "source",
						source = "player_1",
					},
					op = ">",
					rhs = {
						kind = "fixed",
						value = 0,
					},
				},
				{
					join = "or",
					lhs = {
						field = "equipment.ranged_overheat_percent",
						kind = "source",
						source = "player_1",
					},
					op = ">",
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