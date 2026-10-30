return {
	deleted_nodes = {
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						body = "visible = (sources.player_1.combo.heavy_stage >= (sources.player_1.combo.heavy_stage_max-1))",
						conditions = {
							rows = {},
						},
						kind = "code",
					},
				},
			},
			id = "rect_copy_2",
			offset = {
				-5,
				16,
			},
			style = {
				color = {
					193,
					0,
					167,
					252,
				},
				size = {
					10,
					133,
				},
				visible = false,
			},
			type = "rect",
			values = {
				rotation = 0,
			},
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
	label = "Melee Special Charging",
	localizations = {},
	name = "melee_special_charging",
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
						body = "",
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										220,
										211,
										221,
										210,
									},
									pct = 0,
								},
								{
									color = {
										220,
										159,
										223,
										255,
									},
									pct = 50,
								},
								{
									color = {
										220,
										76,
										194,
										254,
									},
									pct = 75,
								},
								{
									color = {
										220,
										0,
										169,
										254,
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
						body = "current = math.floor(sources.player_1.status.crit_chance_percent/10)",
						field = "combo.heavy_stage",
						kind = "source",
						source = "player_1",
					},
					max = {
						body = "max = (sources.player_1.combo.heavy_stage_max-1)",
						field = "combo.heavy_stage_max",
						kind = "code",
						source = "player_1",
					},
					segments = {
						body = "segments = (sources.player_1.combo.heavy_stage_max-1)",
						field = "combo.heavy_stage_max",
						kind = "code",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {},
						},
						field = "ability.is_active",
						kind = "conditions",
						source = "player_1",
					},
				},
			},
			id = "surgical_crit_meter_straight",
			label = "Surgical Crit Meter Straight",
			offset = {
				-12,
				19,
			},
			style = {
				bg_color = {
					0,
					0,
					0,
					0,
				},
				color = {
					255,
					211,
					221,
					210,
				},
				orientation = "bottom_top",
				outline_color = {
					255,
					211,
					221,
					210,
				},
				rotation = 0,
				segment_gap = 3,
				segments = 1,
				shape = "straight",
				size = {
					23,
					126,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
			},
		},
		{
			id = "invisible_z_order_buffer",
			label = "Invisible Z Order Buffer?!?",
			offset = {
				-45,
				-140,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					100,
					100,
				},
				visible = false,
			},
			type = "rect",
			values = {},
		},
		{
			id = "rect_2",
			offset = {
				-79,
				68,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					157,
					48,
				},
			},
			type = "rect",
			values = {
				clip_amount = 80,
				clip_mode = "clip_top",
				material = "content/ui/materials/frames/mastery_tree/wintrack_frame_progress_bar_holder",
				rotation = 90,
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
			id = "rect_6",
			offset = {
				-34,
				9,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					66,
					9,
				},
			},
			type = "rect",
			values = {
				clip_amount = 13,
				clip_mode = "clip_top",
				material = "content/ui/materials/frames/cosmetic_slot_small",
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						body = "visible = (sources.player_1.combo.heavy_stage >= (sources.player_1.combo.heavy_stage_max-1))",
						conditions = {
							rows = {},
						},
						kind = "code",
					},
				},
			},
			id = "rect",
			offset = {
				-31,
				-28,
			},
			style = {
				color = {
					114,
					0,
					144,
					218,
				},
				size = {
					62,
					223,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/bars/medium/end",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						body = "visible = (sources.player_1.combo.heavy_stage >= (sources.player_1.combo.heavy_stage_max-1))",
						conditions = {
							rows = {},
						},
						kind = "code",
					},
				},
			},
			id = "rect_copy",
			offset = {
				-68,
				-27,
			},
			style = {
				color = {
					189,
					85,
					198,
					255,
				},
				size = {
					122,
					219,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/bars/medium/end",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						body = "visible = (sources.player_1.combo.heavy_stage >= (sources.player_1.combo.heavy_stage_max-1))",
						conditions = {
							rows = {},
						},
						kind = "code",
					},
				},
			},
			id = "rect_copy_copy",
			offset = {
				-70,
				-92,
			},
			style = {
				color = {
					222,
					85,
					198,
					255,
				},
				size = {
					135,
					135,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/stamina_glow",
				rotation = 0,
			},
		},
	},
	offset = {
		0,
		19,
	},
	rate_cap = "data",
	save_name = "melee_special_charging",
	script = {
		body = "\
",
	},
	transition = {
		fade_in = 0.34999999999999998,
		fade_out = 0.34999999999999998,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "combo.heavy_is_special",
						kind = "source",
						source = "player_1",
					},
					op = "true",
				},
			},
		},
		kind = "conditions",
	},
}