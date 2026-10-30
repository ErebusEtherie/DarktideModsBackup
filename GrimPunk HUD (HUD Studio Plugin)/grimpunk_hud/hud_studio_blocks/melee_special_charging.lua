return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	events = {
		{
			actions = {
				{
					kind = "wwise",
					sound = "wwise/events/player/play_ability_zealot_bolstering_prayer",
				},
			},
			cooldown = 2,
			when = {
				body = "when = block.state.get_meter() == block.state.get_max()",
				kind = "code",
			},
		},
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Charging",
	library_label = "Charging",
	localizations = {},
	member_id = "ranged__special_charging",
	name = "melee_special_charging",
	nodes = {
		{
			id = "rect_1",
			offset = {
				-15,
				12,
			},
			style = {
				color = {
					225,
					0,
					0,
					0,
				},
				size = {
					29,
					155,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {},
		},
		{
			callbacks = {
				value = {
					bg_color = {
						kind = "fixed",
					},
					color = {
						kind = "thresholds",
						thresholds = {
							behaviour = "gradient",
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
						body = "current = block.state.get_meter()",
						kind = "code",
					},
					max = {
						body = "max = block.state.get_max()",
						kind = "code",
					},
					segments = {
						body = "segments = block.state.get_segments()",
						kind = "code",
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
				-12,
				17,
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
					130,
				},
			},
			type = "progress_bar",
			update_rate = "data",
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
			id = "pipe",
			label = "Pipe",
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
			id = "top",
			label = "Top",
			offset = {
				-33,
				3,
			},
			style = {
				color = {
					255,
					196,
					196,
					196,
				},
				size = {
					65,
					41,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/dividers/skull_rendered_03_divider",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						kind = "fixed",
					},
					visible = {
						body = "visible = (block.state.get_meter() >= block.state.get_max())",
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
			update_rate = "data",
			values = {
				material = "content/ui/materials/bars/medium/end",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						kind = "fixed",
					},
					visible = {
						body = "visible = (block.state.get_meter() >= block.state.get_max())",
						kind = "code",
					},
				},
			},
			id = "rect_copy",
			offset = {
				-61,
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
			update_rate = "data",
			values = {
				material = "content/ui/materials/bars/medium/end",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						kind = "fixed",
					},
					visible = {
						body = "visible = (sources.player_1.combo.heavy_is_special and block.state.get_meter() >= block.state.get_max())",
						kind = "code",
					},
				},
			},
			id = "rect_copy_copy",
			offset = {
				-67,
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
			update_rate = "data",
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
--and sources.player_1.equipment.melee_is_equipped\
\
state.get_meter = function()\
    if sources.player_1.combo.heavy_is_special then\
        return sources.player_1.combo.heavy_stage\
        --return  sources.player_1.combo.heavy_max_total_time-sources.player_1.combo.heavy_max_time_remaining_seconds\
    elseif sources.player_1.equipment.charge_is_active then\
        return sources.player_1.equipment.charge_percent\
    else\
        return 0\
    end\
end\
\
state.get_max = function()\
    if sources.player_1.combo.heavy_is_special then\
        return (sources.player_1.combo.heavy_stage_max-1)\
        --return sources.player_1.combo.heavy_max_total_time\
    elseif sources.player_1.equipment.charge_is_active then\
        return 100\
    else\
        return 0\
    end\
end\
\
state.get_segments = function()\
    if sources.player_1.combo.heavy_is_special then\
        return (sources.player_1.combo.heavy_stage_max-1)\
        --return sources.player_1.combo.heavy_max_total_time\
    elseif sources.player_1.equipment.charge_is_active then\
        return 1\
    else\
        return 0\
    end\
end",
	},
	transition = {
		fade_in = 0.34999999999999998,
		fade_out = 0.34999999999999998,
	},
	version = 4,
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
				{
					join = "or",
					lhs = {
						field = "equipment.charge_is_active",
						kind = "source",
						source = "player_1",
					},
					op = "true",
				},
				{
					join = "unless",
					lhs = {
						field = "equipment.melee_id",
						kind = "source",
						source = "player_1",
					},
					op = "==",
					rhs = {
						kind = "fixed",
						value = "transonic_sword_transonic_knife_p1_m1",
					},
				},
				{
					join = "or",
					lhs = {
						field = "equipment.melee_id",
						kind = "source",
						source = "player_1",
					},
					op = "==",
					rhs = {
						kind = "fixed",
						value = "saw_p1_m1",
					},
				},
			},
		},
		kind = "conditions",
	},
}