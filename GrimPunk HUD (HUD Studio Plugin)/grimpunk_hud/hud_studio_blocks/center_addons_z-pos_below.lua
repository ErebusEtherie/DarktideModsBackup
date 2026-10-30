return {
	blocks = {
		{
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
			label = "Ranged & Special Charging",
			library_label = "Charging",
			localizations = {},
			member_id = "ranged__special_charging",
			name = "ranged__special_charging",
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
		},
		{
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
			label = "Heavy Charge Buffs",
			localizations = {},
			member_id = "heavy_charge_buffs",
			name = "heavy_charge_buffs",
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
			script = {
				body = "\
--and sources.player_1.equipment.melee_is_equipped\
setup({\
    is_buff_active = get_mod(\"grimpunk_hud\").is_buff_active,\
    buff_stacks = get_mod(\"grimpunk_hud\").buff_stacks,\
\
    get_meter = function()\
        local meter_number = 0\
        if block.state.is_buff_active(\"ogryn_windup\") then\
            meter_number = block.state.buff_stacks(\"ogryn_windup\")\
        end    \
        return meter_number\
    end,\
    \
    get_max = function()\
        return 4\
    end,\
    \
    get_segments = function()\
        return 4\
    end,\
})",
			},
			transition = {
				fade_in = 0.34999999999999998,
				fade_out = 0.34999999999999998,
			},
			version = 4,
			visible = {
				body = "visible = block.state.is_buff_active(\"ogryn_windup\") and sources.player_1.combo.heavy_is_charging and not sources.player_1.combo.heavy_is_special",
				kind = "code",
			},
		},
		{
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
							sound = "wwise/events/weapon/play_melee_hits_human_punch_light",
						},
					},
					edge = "changes",
					when = {
						body = "when = block.state.get_meter_number()",
						kind = "code",
					},
				},
				{
					actions = {
						{
							kind = "wwise",
							sound = "wwise/events/weapon/melee_hits_blunt_shield",
						},
					},
					when = {
						body = "when = (block.state.get_meter_number() == block.state.get_max())",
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
			label = "Aimtime Buffs (recreated)",
			localizations = {},
			member_id = "aimtime_buffs_recreated",
			name = "aimtime_buffs_recreated",
			nodes = {
				{
					group = 2,
					id = "buff_bg_copy",
					label = "Buff BG",
					offset = {
						-67,
						28,
					},
					style = {
						color = {
							100,
							255,
							255,
							255,
						},
						size = {
							159,
							75,
						},
					},
					type = "rect",
					values = {
						clip_amount = 53,
						material = "content/ui/materials/backgrounds/item_name",
						uv = "flip_none",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									behaviour = "gradient",
									current = {
										body = "current = block.state.get_meter_number()",
										kind = "code",
									},
									list = {
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 0,
										},
										{
											color = {
												255,
												223,
												166,
												11,
											},
											pct = 50,
										},
										{
											color = {
												255,
												218,
												115,
												10,
											},
											pct = 80,
										},
										{
											color = {
												255,
												198,
												40,
												40,
											},
											pct = 100,
										},
									},
									max = {
										body = "if block.state.is_buff_active(\"based_on_aim_time\") then\
    max = 10\
elseif block.state.is_buff_active(\"while_aiming\") then\
    max = 5 --Rewrite for variable buff\
else\
    max = 100\
end\
    ",
										kind = "code",
									},
									payload = "color",
									scale = "percent",
								},
							},
							text = {
								body = "if block.state.is_buff_active(\"based_on_aim_time\") then\
    text = \"Surgical\"\
elseif block.state.is_buff_active(\"while_aiming\") then\
    text = \"Pinpoint Target\"\
end",
								kind = "code",
							},
						},
					},
					group = 2,
					id = "buff",
					label = "Buff",
					offset = {
						25,
						41,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 12,
						font_type = "machine_medium",
						segment_order = {
							1,
						},
						shadow = true,
						size = {
							54,
							49,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						value_mode = "chain",
					},
				},
				{
					group = 2,
					id = "meter_bg",
					label = "Meter BG",
					offset = {
						-15,
						31,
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
					values = {},
				},
				{
					group = 2,
					id = "inner_glow_right_copy",
					label = "Inner Glow Right",
					offset = {
						23,
						38,
					},
					style = {
						color = {
							108,
							128,
							225,
							134,
						},
						size = {
							60,
							55,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					group = 2,
					id = "outer_glow_right_copy",
					label = "Outer Glow Right",
					offset = {
						16,
						31,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							75,
							69,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					group = 2,
					id = "lines_right_copy",
					label = "Lines Right",
					offset = {
						21,
						35,
					},
					style = {
						color = {
							255,
							77,
							140,
							82,
						},
						size = {
							62,
							61,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_03",
						uv = "flip_none",
					},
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
									list = {
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 0,
										},
										{
											color = {
												255,
												223,
												166,
												11,
											},
											pct = 50,
										},
										{
											color = {
												255,
												218,
												115,
												10,
											},
											pct = 80,
										},
										{
											color = {
												255,
												198,
												40,
												40,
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
								body = "current = block.state.get_meter_number()",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_max()\
    ",
								kind = "code",
							},
							segments = {
								body = "if block.state.is_buff_active(\"based_on_aim_time\") then\
    segments = 10\
elseif block.state.is_buff_active(\"while_aiming\") then\
    segments = 5 --Rewrite for variable buff\
else\
    segments = 100\
end",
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
					group = 2,
					id = "meter",
					label = "Meter",
					offset = {
						-12,
						38,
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
						segments = 10,
						shape = "straight",
						size = {
							23,
							126,
						},
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 10,
					},
				},
				{
					callbacks = {
						value = {
							material = {
								body = "",
								kind = "code",
							},
						},
					},
					group = 2,
					id = "invisible_z_order_buffer",
					label = "Invisible Z Order Buffer?!?",
					offset = {
						-45,
						-121,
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
					group = 2,
					id = "meter_pipe",
					label = "Meter Pipe",
					offset = {
						-79,
						87,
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
					group = 2,
					id = "meter_top",
					label = "Meter Top",
					offset = {
						-33,
						22,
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
			},
			offset = {
				0,
				0,
			},
			scale_anchor = "origin",
			script = {
				body = "setup({\
    is_buff_active = get_mod(\"grimpunk_hud\").is_buff_active,\
    buff_stacks = get_mod(\"grimpunk_hud\").buff_stacks,\
\
    check_buffs = function()\
        local surgical = block.state.is_buff_active(\"based_on_aim_time\")\
        local other_buffs = block.state.is_buff_active(\"while_aiming\")\
        return (surgical or other_buffs)\
    end,\
\
    get_meter_number = function()\
        local meter_number = 0\
        if block.state.is_buff_active(\"based_on_aim_time\") then\
            meter_number = math.floor(sources.player_1.status.crit_chance_percent/10)\
        elseif block.state.is_buff_active(\"while_aiming\") then\
            meter_number = block.state.buff_stacks(\"while_aiming\")\
        end    \
        return meter_number\
    end,\
    \
    get_max = function()\
        local max = 100\
        if block.state.is_buff_active(\"based_on_aim_time\") then\
            max = 10\
        elseif block.state.is_buff_active(\"while_aiming\") then\
            max = 5 --Rewrite for variable buff\
        end\
        return max\
    end,\
})",
			},
			transition = {
				fade_in = 0.34999999999999998,
				fade_out = 0.34999999999999998,
			},
			version = 4,
			visible = {
				body = "if player_1.state.aiming and (sources.player_1.equipment.ammo_mag_remaining>0) then\
    if not state.buffs_checked then\
        state.buff_found = block.state.check_buffs()\
        state.buffs_checked = true\
    end\
    visible = state.buff_found\
else\
    state.buffs_checked = false\
    visible =  false\
end",
				kind = "code",
			},
		},
	},
	kind = "folder",
	label = "Center Addons (Z-pos below)",
	mod_version = 5,
}