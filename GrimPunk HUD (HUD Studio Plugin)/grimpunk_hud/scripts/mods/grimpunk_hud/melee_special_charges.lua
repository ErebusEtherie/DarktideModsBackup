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
	label = "Melee Special Charges",
	localizations = {},
	name = "melee_special_charges",
	nodes = {
		{
			callbacks = {
				value = {
					bg_color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
						thresholds = {
							list = {
								{
									color = {
										255,
										120,
										220,
										255,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							scale = "percent",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										164,
										228,
										255,
										225,
									},
									pct = 0,
								},
								{
									color = {
										220,
										202,
										237,
										255,
									},
									pct = 100,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "percent",
						},
					},
					current = {
						body = "--if (sources.player_1.equipment.melee_special_active) then\
    current = sources.player_1.equipment.melee_special_charges*10\
--else\
    --current = sources.player_1.equipment.progress_percent_to_melee_special_charges\
--end",
						field = "equipment.progress_percent_to_melee_special_charges",
						kind = "source",
						source = "player_1",
					},
					max = {
						field = "equipment.melee_special_thresholds_max",
						kind = "fixed",
						source = "player_1",
					},
					outline_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										157,
										152,
										175,
										141,
									},
									pct = 0,
								},
								{
									color = {
										255,
										56,
										188,
										255,
									},
									pct = 100,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "percent",
						},
					},
					segment_gap = {
						field = "equipment.melee_special_charges_max",
						kind = "fixed",
						source = "player_1",
					},
					segments = {
						field = "equipment.melee_special_thresholds_max",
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
			id = "meter",
			label = "Meter",
			offset = {
				-37,
				1,
			},
			style = {
				bg_color = {
					255,
					0,
					0,
					0,
				},
				color = {
					255,
					228,
					255,
					225,
				},
				fill_texture = "square",
				full_color_range = true,
				orientation = "curved_bottom_right",
				outline_color = {
					255,
					152,
					175,
					141,
				},
				outline_thickness = 0.02,
				rotation = 44,
				segment_gap = 7,
				segments = 1,
				shape = "curved",
				size = {
					90,
					90,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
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
										field = "equipment.progress_percent_to_melee_special_charges",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = 100,
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_special_active",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "false",
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_special_charges_max",
										kind = "source",
										source = "player_1",
									},
									op = "==",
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
			id = "activate_icon",
			label = "Activate Icon",
			offset = {
				54,
				-14,
			},
			style = {
				color = {
					255,
					255,
					152,
					9,
				},
				size = {
					40,
					40,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/generic/animated/arrows_right",
				rotation = 90,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.melee_special_charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										175,
										169,
										192,
										167,
									},
									pct = 0,
								},
								{
									color = {
										202,
										137,
										254,
										255,
									},
									pct = 100,
								},
							},
							max = {
								field = "equipment.melee_special_charges_max",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
					material = {
						field = "equipment.melee_icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.melee_id",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "dual_shivs_p1_m1",
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			id = "shivs_throwing_icon",
			label = "Shivs Throwing Icon",
			offset = {
				49,
				-19,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					50,
					50,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
			},
		},
		{
			callbacks = {
				value = {
					text = {
						field = "equipment.melee_special_charge_time_remaining_seconds",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.melee_special_charge_time_remaining_seconds",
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
										field = "equipment.melee_special_active",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "false",
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_special_charges_max",
										kind = "source",
										source = "player_1",
									},
									op = "==",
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
			id = "time",
			label = "Time",
			offset = {
				59,
				-5,
			},
			style = {
				align = "center_left",
				color = {
					255,
					211,
					221,
					210,
				},
				shadow = true,
				size = {
					81,
					23,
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
		37,
		-6,
	},
	rate_cap = "data",
	save_name = "melee_special_charges",
	script = {
		body = "",
	},
	transition = {
		fade_in = 0.29999999999999999,
		fade_out = 0.29999999999999999,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "equipment.melee_special_charges_max",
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
						field = "equipment.melee_is_equipped",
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