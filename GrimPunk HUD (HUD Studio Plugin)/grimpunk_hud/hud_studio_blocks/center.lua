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
			screen_anchor = "bottom",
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
			version = 5,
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
			screen_anchor = "bottom",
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
			version = 5,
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
			label = "Aimtime Buffs",
			localizations = {},
			member_id = "aimtime_buffs_recreated",
			name = "aimtime_buffs",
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
			screen_anchor = "bottom",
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
			version = 5,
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
		{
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
			label = "Background Right",
			library_label = "Backgrounds",
			localizations = {},
			member_id = "backgrounds",
			name = "background_right",
			nodes = {
				{
					id = "bg_right_copy",
					label = "BG Right",
					offset = {
						-121,
						113,
					},
					style = {
						color = {
							100,
							255,
							255,
							255,
						},
						size = {
							287,
							90,
						},
					},
					type = "rect",
					values = {
						clip_amount = 95,
						material = "content/ui/materials/backgrounds/item_name",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_right",
					label = "Outer Glow Right",
					offset = {
						28,
						116,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							136,
							84,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_right",
					label = "Inner Glow Right",
					offset = {
						35,
						123,
					},
					style = {
						color = {
							108,
							128,
							225,
							134,
						},
						size = {
							122,
							70,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "lines_right",
					label = "Lines Right",
					offset = {
						20,
						120,
					},
					style = {
						color = {
							255,
							77,
							140,
							82,
						},
						size = {
							136,
							76,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_03",
						uv = "flip_none",
					},
				},
			},
			offset = {
				0,
				50,
			},
			rate_cap = "data",
			save_name = "backgrounds",
			screen_anchor = "bottom",
			version = 5,
			visible = {
				conditions = {
					rows = {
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
		},
		{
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
			label = "Background Left",
			localizations = {},
			member_id = "background_left",
			name = "background_left",
			nodes = {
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
					id = "bg_left",
					label = "BG Left",
					offset = {
						-151,
						113,
					},
					style = {
						color = {
							100,
							255,
							255,
							255,
						},
						size = {
							284,
							89,
						},
					},
					type = "rect",
					values = {
						clip_amount = 95,
						material = "content/ui/materials/backgrounds/item_name",
						uv = "flip_x",
					},
				},
				{
					id = "outer_glow_left",
					label = "Outer Glow Left",
					offset = {
						-149,
						116,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							149,
							83,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow_left",
					label = "Inner Glow Left",
					offset = {
						-142,
						123,
					},
					style = {
						color = {
							108,
							128,
							225,
							134,
						},
						size = {
							108,
							69,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "lines_left",
					label = "Lines Left",
					offset = {
						-142,
						120,
					},
					style = {
						color = {
							255,
							77,
							140,
							82,
						},
						size = {
							122,
							75,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_03",
						uv = "flip_none",
					},
				},
			},
			offset = {
				0,
				50,
			},
			rate_cap = "data",
			screen_anchor = "bottom",
			version = 5,
			visible = {
				conditions = {
					rows = {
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
		},
		{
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
			label = "Stamina + Buffs",
			library_label = "Stamina + Buffs",
			localizations = {},
			member_id = "stamina__buffs",
			name = "stamina__buffs",
			nodes = {
				{
					id = "chain",
					label = "Chain",
					offset = {
						-241,
						-213,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							330,
							29,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/end_of_round/reward_default_middle",
						uv = "flip_x",
					},
				},
				{
					id = "buff_frame_lower_old",
					label = "Buff Frame Lower (old)",
					offset = {
						-337,
						-124,
					},
					style = {
						color = {
							255,
							152,
							175,
							141,
						},
						size = {
							210,
							11,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_gauge",
						rotation = 0,
					},
				},
				{
					id = "buff_frame_upper_old",
					label = "Buff Frame Upper (old)",
					offset = {
						-337,
						-165,
					},
					style = {
						color = {
							255,
							152,
							175,
							141,
						},
						size = {
							210,
							11,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/dodge_gauge",
						rotation = 0,
					},
				},
				{
					id = "buff_frame",
					label = "Buff Frame",
					offset = {
						-349,
						-199,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							237,
							113,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/difficulty_stepper_frame",
						rotation = 0,
					},
				},
				{
					id = "background_right",
					label = "Background Right",
					offset = {
						-369,
						-194,
					},
					style = {
						color = {
							100,
							255,
							255,
							255,
						},
						size = {
							264,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/item_name",
						uv = "flip_none",
					},
				},
				{
					id = "background_left",
					label = "Background Left",
					offset = {
						-356,
						-194,
					},
					style = {
						color = {
							100,
							255,
							255,
							255,
						},
						size = {
							264,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/item_name",
						uv = "flip_x",
					},
				},
				{
					id = "inner_glow",
					label = "Inner Glow",
					offset = {
						-347,
						-185,
					},
					style = {
						color = {
							108,
							128,
							225,
							134,
						},
						size = {
							233,
							95,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow",
					label = "Outer Glow",
					offset = {
						-354,
						-191,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							247,
							107,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
				{
					id = "edge_lines",
					label = "Edge Lines",
					offset = {
						-345,
						-182,
					},
					style = {
						color = {
							255,
							77,
							140,
							82,
						},
						size = {
							229,
							88,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						rotation = 0,
					},
				},
				{
					id = "rect_1",
					offset = {
						-251,
						-112,
					},
					style = {
						color = {
							255,
							254,
							159,
							0,
						},
						size = {
							20,
							20,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/presets/preset_14",
					},
				},
				{
					callbacks = {
						value = {
							text = {
								field = "status.crit_chance_percent",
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
					id = "crit_chance",
					label = "Crit Chance",
					offset = {
						-231,
						-111,
					},
					style = {
						align = "center_left",
						color = {
							255,
							254,
							159,
							0,
						},
						decimals = 1,
						font_size = 14,
						font_type = "machine_medium",
						shadow = true,
						size = {
							84,
							17,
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
												192,
												0,
												0,
											},
											pct = 0,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 25,
										},
									},
									mirror = {
										current = "current",
										max = "max",
									},
									scale = "percent",
								},
							},
							current = {
								field = "status.stamina",
								kind = "source",
								source = "player_1",
							},
							max = {
								field = "status.stamina_max",
								kind = "source",
								source = "player_1",
							},
							segments = {
								field = "status.stamina_max",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "stamina_bar_segmented",
					label = "Stamina bar (segmented)",
					offset = {
						-326,
						-180,
					},
					style = {
						bg_color = {
							202,
							0,
							0,
							0,
						},
						color = {
							255,
							120,
							220,
							255,
						},
						fill_fit = "reveal",
						fill_shadow_color = {
							0,
							0,
							0,
							0,
						},
						segment_gap = 4,
						segments = 4,
						size = {
							191,
							11,
						},
					},
					type = "progress_bar",
					values = {
						current = 60,
						max = 100,
					},
				},
				{
					id = "frame_lower",
					label = "Frame Lower",
					offset = {
						-353,
						-98,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							245,
							20,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/tab_frame_lower",
					},
				},
				{
					id = "frame_upper",
					label = "Frame Upper",
					offset = {
						-353,
						-197,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							245,
							20,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/tab_frame_upper",
					},
				},
			},
			offset = {
				232,
				458,
			},
			rate_cap = "data",
			save_name = "stamina__buffs",
			screen_anchor = "bottom",
			transition = {
				ease = "in_out",
				fade_in = 0.5,
				fade_out = 0.5,
			},
			version = 5,
			visible = {
				conditions = {
					rows = {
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
							kind = "audio",
						},
					},
					when = {
						conditions = {
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Normal Stimm",
			library_label = "Normal Stimm",
			localizations = {},
			member_id = "normal_stimm",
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
						-125,
						176,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							70,
							70,
						},
					},
					type = "rect",
					values = {},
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
						-125,
						176,
					},
					style = {
						color = {
							255,
							71,
							71,
							71,
						},
						size = {
							70,
							70,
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
				0,
			},
			opacity = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			rate_cap = "data",
			save_name = "normal_stimm",
			screen_anchor = "bottom",
			version = 5,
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
							every = 1,
							kind = "wwise",
							sound = "wwise/events/ui/play_ui_expeditions_menu_vote_confirmed",
						},
					},
					edge = "while",
					when = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
								{
									join = "and",
									lhs = {
										kind = "variable",
										scope = "group",
										variable = "hive_scum_stimm_sound",
									},
									op = "true",
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Scum Stimm",
			localizations = {},
			member_id = "scoomer_stimm_2",
			name = "scum_stimm",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								body = "local alpha = 255\
color = {alpha, 255, 0, 255}\
color[1] = block.state.flashing()*alpha",
								kind = "code",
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
												field = "stimms.active",
												kind = "source",
												source = "player_1",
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
						},
					},
					id = "ready_rotation",
					label = "Ready Rotation",
					offset = {
						177,
						288,
					},
					style = {
						color = {
							255,
							255,
							1,
							254,
						},
						size = {
							43,
							80,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/hud/combat_talent_glow",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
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
												field = "stimms.active",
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
					id = "active_icon",
					label = "Active Icon",
					offset = {
						163,
						298,
					},
					style = {
						color = {
							158,
							180,
							216,
							183,
						},
						size = {
							70,
							70,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "local alpha = 255\
color = {alpha, 255, 0, 255}\
color[1] = block.state.flashing()*alpha",
								kind = "code",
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
												field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
					id = "ready_icon",
					label = "Ready Icon",
					offset = {
						163,
						298,
					},
					style = {
						color = {
							158,
							255,
							1,
							254,
						},
						size = {
							70,
							70,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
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
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "active_glow",
					label = "Active Glow",
					offset = {
						132,
						264,
					},
					style = {
						color = {
							107,
							180,
							216,
							183,
						},
						size = {
							130,
							130,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "local alpha = 225\
color = {alpha, 255, 0, 255}\
color[1] = block.state.flashing()*alpha",
								kind = "code",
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ready_glow",
					label = "Ready Glow",
					offset = {
						151,
						281,
					},
					style = {
						color = {
							191,
							255,
							1,
							254,
						},
						size = {
							99,
							99,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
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
												field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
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
					id = "rect_1_copy",
					label = "Cooldown Icon",
					offset = {
						163,
						298,
					},
					style = {
						color = {
							255,
							71,
							71,
							71,
						},
						size = {
							70,
							70,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							shadow = {
								kind = "fixed",
							},
							text = {
								field = "stimms.hive_scum_cooldown_seconds_to_next_charge",
								kind = "source",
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
					label = "Cooldown Timer",
					offset = {
						124,
						314,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						shadow = true,
						size = {
							57,
							31,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "s",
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
												field = "stimms.active",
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
					group = 1,
					id = "smoke_4",
					label = "Smoke 4",
					offset = {
						315,
						215,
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
					callbacks = {
						value = {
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
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					group = 1,
					id = "smoke_3",
					label = "Smoke 3",
					offset = {
						16,
						215,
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
					callbacks = {
						value = {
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
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					group = 1,
					id = "smoke_2",
					label = "Smoke 2",
					offset = {
						16,
						150,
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
												field = "stimms.active",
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
					group = 1,
					id = "smoke_1",
					label = "Smoke 1",
					offset = {
						315,
						150,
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
				-279,
				-122,
			},
			opacity = {
				kind = "fixed",
				value = 1,
			},
			rate_cap = "data",
			screen_anchor = "bottom",
			script = {
				body = "setup({\
    stimm_magenta = { 255, 255, 0, 255 },    \
    -- glow_color = { 225, 255, 0, 255 }\
    -- },\
    -- shine_color = {\
    -- --     { 112, 255, 0, 255 },\
    -- --     { 50, 255, 0, 255 }\
    -- -- },\
    -- -- rotating_color = {\
    -- --     { 255, 255, 0, 255 },\
    -- --     { 100, 255, 0, 255 }\
    -- -- },\
    \
    flashing = function()\
        if group_vars.hive_scum_stimm_flashing then\
            return anim.osc(1, 0, 1)\
        else\
         return 1\
        end\
    end,\
})",
			},
			version = 5,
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
								value = 1,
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
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Stimm Orb (Work in progress)",
			localizations = {},
			member_id = "stimm_orb_wip",
			name = "stimm_orb_work_in_progress",
			nodes = {
				{
					id = "chain_copy",
					label = "Chain",
					offset = {
						-593,
						-352,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							330,
							29,
						},
						visible = false,
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/end_of_round/reward_default_middle",
						rotation = 0,
						uv = "flip_x",
					},
				},
				{
					id = "chain_copy_copy",
					label = "Chain",
					offset = {
						-388,
						213,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							330,
							29,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/end_of_round/reward_default_middle",
						rotation = -90,
						uv = "flip_x",
					},
				},
				{
					id = "background",
					label = "Background",
					offset = {
						-300,
						42,
					},
					style = {
						color = {
							255,
							255,
							0,
							0,
						},
						size = {
							59,
							59,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
					},
				},
				{
					id = "animation",
					label = "Animation",
					offset = {
						-302,
						40,
					},
					style = {
						color = {
							255,
							181,
							0,
							0,
						},
						size = {
							62,
							62,
						},
					},
					type = "rect",
					values = {
						clip_amount = 34,
						clip_mode = "clip_center",
						material = "content/ui/materials/backgrounds/scanner/scanner_lines",
					},
				},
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
						-302,
						44,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							60,
							60,
						},
					},
					type = "rect",
					values = {},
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
						-302,
						44,
					},
					style = {
						color = {
							255,
							71,
							71,
							71,
						},
						size = {
							60,
							60,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe_broker",
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						-329,
						13,
					},
					style = {
						color = {
							255,
							189,
							189,
							189,
						},
						size = {
							117,
							117,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
					},
				},
				{
					id = "lense",
					label = "Lense",
					offset = {
						-331,
						11,
					},
					style = {
						color = {
							171,
							255,
							255,
							255,
						},
						size = {
							121,
							121,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 41,
					},
				},
			},
			offset = {
				167,
				136,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
			version = 5,
			visible = {
				kind = "conditions",
				on = false,
			},
		},
		{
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
			label = "Blitz",
			library_label = "Blitz",
			localizations = {},
			member_id = "Blitz",
			name = "Blitz",
			nodes = {
				{
					callbacks = {
						value = {
							current = {
								field = "blitz.progress_percent_to_next_charge",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.is_refilling",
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
												field = "blitz.progress_percent_to_next_charge",
												kind = "source",
												source = "player_1",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 100,
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "regen_bar",
					label = "Regen Bar",
					offset = {
						171,
						94,
					},
					style = {
						color = {
							255,
							148,
							206,
							42,
						},
						orientation = "bottom_top",
						segments = 1,
						shape = "straight",
						size = {
							12,
							55,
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
							text = {
								field = "blitz.cooldown_seconds_to_next_charge",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.is_refilling",
												kind = "source",
												source = "player_1",
												value = "",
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
												field = "blitz.cooldown_seconds_to_next_charge",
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
					label = "Regen Timer",
					offset = {
						118,
						86,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						shadow = true,
						size = {
							50,
							70,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "s",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "blitz.count",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												167,
												231,
												0,
												0,
											},
											pct = 0,
										},
										{
											color = {
												255,
												148,
												206,
												42,
											},
											pct = 1,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									scale = "number",
								},
							},
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_1",
							},
							text3 = {
								field = "blitz.max_count",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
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
						},
					},
					id = "text_1_copy",
					label = "Count",
					offset = {
						59,
						131,
					},
					style = {
						align = "center",
						color = {
							255,
							255,
							20,
							20,
						},
						font_size = 25,
						font_type = "machine_medium",
						shadow = true,
						size = {
							102,
							26,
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
												field = "blitz.is_equipped",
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
						},
					},
					id = "stimm_frame_copy",
					label = "Stimm Frame",
					offset = {
						90,
						89,
					},
					style = {
						color = {
							255,
							162,
							222,
							51,
						},
						size = {
							40,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/hover",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "blitz.icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
												kind = "source",
												source = "player_1",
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
						},
					},
					group = 1,
					id = "blitz_icon_not_using_charges",
					label = "Blitz Icon (not using charges)",
					offset = {
						91,
						89,
					},
					style = {
						color = {
							255,
							148,
							206,
							42,
						},
						size = {
							38,
							38,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "blitz.count",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												139,
												139,
												139,
											},
											pct = 0,
										},
										{
											color = {
												255,
												148,
												206,
												42,
											},
											pct = 1,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "number",
								},
							},
							material = {
								field = "blitz.icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.uses_charges",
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
						},
					},
					group = 1,
					id = "blitz_icon_uses_charges",
					label = "Blitz Icon (uses charges)",
					offset = {
						91,
						89,
					},
					style = {
						color = {
							255,
							162,
							222,
							51,
						},
						size = {
							38,
							38,
						},
					},
					type = "rect",
					values = {
						color_fallback = {
							255,
							162,
							222,
							51,
						},
						material_fallback = "content/ui/materials/hud/interactions/icons/grenade",
					},
				},
			},
			offset = {
				-30,
				87,
			},
			rate_cap = "data",
			save_name = "blitz",
			screen_anchor = "bottom",
			version = 5,
			visible = {
				conditions = {
					rows = {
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
		},
		{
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
			label = "Side Frames",
			localizations = {},
			member_id = "side_frames",
			name = "side_frames",
			nodes = {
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
					id = "frame_right",
					label = "Frame Right",
					offset = {
						113,
						185,
					},
					style = {
						color = {
							255,
							154,
							154,
							154,
						},
						size = {
							79,
							47,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						rotation = -90,
						uv = "flip_y",
					},
				},
				{
					id = "frame_middle_right",
					label = "Frame Middle Right",
					offset = {
						-9,
						185,
					},
					style = {
						color = {
							255,
							154,
							154,
							154,
						},
						size = {
							79,
							47,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						rotation = -90,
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
					id = "frame_middle_left",
					label = "Frame Middle Left",
					offset = {
						-69,
						185,
					},
					style = {
						color = {
							255,
							154,
							154,
							154,
						},
						size = {
							79,
							47,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						rotation = -90,
						uv = "flip_y",
					},
				},
				{
					id = "frame_left",
					label = "Frame Left",
					offset = {
						-176,
						185,
					},
					style = {
						color = {
							255,
							154,
							154,
							154,
						},
						size = {
							79,
							47,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						rotation = -90,
					},
				},
			},
			offset = {
				0,
				0,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
			version = 5,
			visible = {
				conditions = {
					rows = {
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
		},
		{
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
			label = "Ability Count",
			library_label = "Ability Count",
			localizations = {},
			member_id = "ability_count",
			name = "ability_count",
			nodes = {
				{
					id = "chain_copy",
					label = "Chain",
					offset = {
						-53,
						183,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							330,
							29,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/end_of_round/reward_default_middle",
						uv = "flip_x",
					},
				},
				{
					id = "background",
					label = "Background",
					offset = {
						-59,
						153,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							30,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						-74,
						138,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							60,
							60,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
					},
				},
				{
					id = "frame_copy",
					label = "Frame",
					offset = {
						-66,
						147,
					},
					style = {
						color = {
							141,
							194,
							0,
							0,
						},
						size = {
							43,
							43,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_marker",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.charges",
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
					id = "ready_shine_copy",
					label = "Ready Shine",
					offset = {
						-69,
						143,
					},
					style = {
						color = {
							255,
							255,
							220,
							124,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/hud/combat_talent_glow",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "ability.charges",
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
											pct = 1,
										},
										{
											color = {
												177,
												231,
												0,
												0,
											},
											pct = 0,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_1",
										value = 5,
									},
									scale = "number",
								},
							},
							text = {
								field = "ability.charges",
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
					id = "counter",
					label = "Counter",
					offset = {
						-76,
						158,
					},
					style = {
						align = "center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 24,
						font_type = "machine_medium",
						shadow = true,
						size = {
							65,
							20,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
					},
				},
			},
			offset = {
				44,
				-34,
			},
			rate_cap = "data",
			save_name = "ability_count",
			scale_anchor = "origin",
			screen_anchor = "bottom",
			script = {
				body = "setup({\
    is_buff_active = get_mod(\"grimpunk_hud\").is_buff_active,\
    buff_stacks = get_mod(\"grimpunk_hud\").buff_stacks,\
})",
			},
			transition = {
				delay = 0.5,
				fade_in = 0.29999999999999999,
				fade_out = 0.14999999999999999,
			},
			version = 5,
			visible = {
				body = "-- Generated from the Condition Builder.\
local max_charges_1 = sources.player_1 and sources.player_1.ability and sources.player_1.ability.max_charges\
local charges_2 = sources.player_1 and sources.player_1.ability and sources.player_1.ability.charges\
local heavy_is_special_3 = sources.player_1 and sources.player_1.combo and sources.player_1.combo.heavy_is_special\
local charge_is_active_4 = sources.player_1 and sources.player_1.equipment and sources.player_1.equipment.charge_is_active\
local is_equipped_5 = sources.player_1 and sources.player_1.device and sources.player_1.device.is_equipped\
local aiming_6 = sources.player_1 and sources.player_1.state and sources.player_1.state.aiming\
local main = (\
    (tonumber(max_charges_1) ~= nil and tonumber(max_charges_1) >= 2)\
    and (tonumber(charges_2) ~= nil and tonumber(charges_2) >= 1)\
    and (not (heavy_is_special_3 and heavy_is_special_3 ~= 0))\
    and (not (charge_is_active_4 and charge_is_active_4 ~= 0))\
    and (not (is_equipped_5 and is_equipped_5 ~= 0))\
)\
local exception = (\
    (aiming_6 and aiming_6 ~= 0 and (block.state.is_buff_active(\"based_on_aim_time\") or block.state.is_buff_active(\"while_aiming\")))\
)\
visible = main and not exception and true or false",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 1,
			grid_rows = 0,
			label = "Ability",
			library_label = "Ability",
			localizations = {},
			member_id = "ability",
			name = "ability",
			nodes = {
				{
					callbacks = {
						value = {
							material = {
								field = "ability.icon_hexagon",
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
					id = "rect_1",
					label = "Icon",
					offset = {
						59,
						23,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							64,
							56,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							current = {
								body = "if sources.player_1.ability.active_progress_percent>0 then\
    current = sources.player_1.ability.active_progress_percent\
else \
    current = 100\
end",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_active",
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
					id = "active_duration",
					label = "Active Duration",
					offset = {
						60,
						23,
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
							178,
							134,
							15,
						},
						fill_material = "content/ui/materials/buttons/background_selected_edge",
						orientation = "bottom_top",
						shape = "straight",
						size = {
							62,
							56,
						},
					},
					type = "progress_bar",
					values = {
						current = 60,
						max = 100,
					},
				},
				{
					id = "bottom_frame",
					label = "Bottom Frame",
					offset = {
						36,
						-4,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							110,
							110,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						material = "content/ui/materials/frames/talents/hex_frame",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "ability.charges",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												0,
												0,
												0,
											},
											pct = 0,
										},
										{
											color = {
												255,
												178,
												15,
												15,
											},
											pct = 1,
										},
									},
									max = {
										field = "ability.max_charges",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									scale = "number",
								},
							},
							material = {
								field = "ability.icon_frame_hexagon",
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
					id = "rect_5",
					label = "Frame",
					offset = {
						42,
						1,
					},
					style = {
						color = {
							164,
							233,
							0,
							0,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							material = {
								field = "ability.icon_frame_hexagon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_active",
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
					id = "active_frame",
					label = "Active Frame",
					offset = {
						42,
						1,
					},
					style = {
						color = {
							255,
							178,
							134,
							15,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "ability.icon_frame_glow_hexagon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.charges",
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
					id = "ready_shine",
					label = "Ready Shine",
					offset = {
						41,
						2,
					},
					style = {
						color = {
							255,
							255,
							220,
							124,
						},
						size = {
							101,
							99,
						},
					},
					type = "rect",
					values = {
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
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_active",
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
					id = "active_shine",
					label = "Active Shine",
					offset = {
						41,
						2,
					},
					style = {
						color = {
							255,
							255,
							241,
							124,
						},
						size = {
							101,
							99,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/hud/combat_talent_glow",
						rotation = 0,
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
												field = "ability.cooldown_seconds_to_next_charge",
												kind = "source",
												source = "player_1",
											},
											op = ">=",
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
					id = "rect_3",
					offset = {
						49,
						11,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							80,
							80,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
					},
				},
				{
					callbacks = {
						value = {
							text = {
								field = "ability.cooldown_seconds_to_next_charge",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.cooldown_seconds_to_next_charge",
												kind = "source",
												source = "player_1",
											},
											op = ">=",
											rhs = {
												kind = "fixed",
												value = 1,
											},
										},
										{
											join = "unless",
											lhs = {
												field = "ability.is_active",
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
						},
					},
					id = "text_1_copy",
					label = "Ability Timer",
					offset = {
						42,
						40,
					},
					style = {
						align = "center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 28,
						font_type = "machine_medium",
						shadow = true,
						size = {
							98,
							29,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
					},
				},
			},
			offset = {
				-91,
				157,
			},
			rate_cap = "data",
			save_name = "ability",
			screen_anchor = "bottom",
			transition = {
				ease = "in_out",
				fade_in = 0.5,
				fade_out = 0.5,
			},
			version = 5,
			visible = {
				conditions = {
					rows = {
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
		},
		{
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
			label = "Ranged Overheat (Alt. version)",
			localizations = {},
			member_id = "ranged_overheat",
			name = "ranged_overheat_alt_version",
			nodes = {
				{
					id = "bar_bg",
					label = "Bar BG",
					offset = {
						-379,
						96,
					},
					style = {
						color = {
							255,
							17,
							17,
							17,
						},
						size = {
							201,
							29,
						},
					},
					type = "rect",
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
												255,
												205,
												120,
											},
											pct = 50,
										},
										{
											color = {
												255,
												255,
												147,
												66,
											},
											pct = 75,
										},
										{
											color = {
												255,
												227,
												12,
												12,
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
								body = "current = math.floor(block.state.get_overheat()/10)",
								kind = "code",
							},
							fill_shadow_color = {
								kind = "fixed",
							},
						},
					},
					id = "progress_bar",
					offset = {
						-375,
						99,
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
							120,
							220,
							255,
						},
						fill_shadow_color = {
							255,
							0,
							0,
							0,
						},
						segments = 10,
						size = {
							195,
							22,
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
					id = "pipe_copy",
					label = "Pipe",
					offset = {
						-378,
						86,
					},
					style = {
						color = {
							255,
							157,
							157,
							157,
						},
						size = {
							201,
							48,
						},
					},
					type = "rect",
					values = {
						clip_amount = 80,
						clip_mode = "clip_top",
						material = "content/ui/materials/frames/mastery_tree/wintrack_frame_progress_bar_holder",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "pipe_color_correction_copy_copy",
					label = "Pipe Color Correction",
					offset = {
						-331,
						125,
					},
					style = {
						color = {
							16,
							0,
							189,
							191,
						},
						size = {
							152,
							5,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "right",
					label = "Right",
					offset = {
						-218,
						88,
					},
					style = {
						color = {
							255,
							104,
							104,
							104,
						},
						size = {
							65,
							44,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 90,
						uv = "flip_y",
					},
				},
				{
					id = "alt_right",
					label = "Alt. right",
					offset = {
						-193,
						94,
					},
					style = {
						color = {
							255,
							104,
							104,
							104,
						},
						size = {
							53,
							32,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "left_copy_copy",
					label = "Left",
					offset = {
						-416,
						94,
					},
					style = {
						color = {
							255,
							104,
							104,
							104,
						},
						size = {
							53,
							32,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 90,
						uv = "flip_y",
					},
				},
				{
					callbacks = {
						value = {
							bg_color = {
								kind = "fixed",
							},
							color = {
								kind = "fixed",
							},
							current = {
								body = "current = math.floor(block.state.get_overheat()/10)",
								kind = "code",
							},
							fill_shadow_color = {
								kind = "thresholds",
								thresholds = {
									behaviour = "gradient",
									list = {
										{
											color = {
												100,
												211,
												221,
												210,
											},
											pct = 0,
										},
										{
											color = {
												100,
												255,
												205,
												120,
											},
											pct = 50,
										},
										{
											color = {
												100,
												255,
												147,
												66,
											},
											pct = 75,
										},
										{
											color = {
												100,
												227,
												12,
												12,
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
						},
					},
					id = "progress_bar_copy",
					offset = {
						-375,
						99,
					},
					style = {
						bg_color = {
							0,
							0,
							0,
							0,
						},
						color = {
							1,
							255,
							255,
							255,
						},
						fill_shadow_color = {
							255,
							120,
							220,
							255,
						},
						segments = 10,
						size = {
							195,
							22,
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
					id = "plate",
					label = "Plate",
					offset = {
						-347,
						138,
					},
					style = {
						color = {
							255,
							155,
							155,
							155,
						},
						size = {
							140,
							48,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
					},
				},
				{
					id = "rect_3",
					offset = {
						-349,
						130,
					},
					style = {
						color = {
							255,
							117,
							117,
							117,
						},
						size = {
							143,
							31,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_upper",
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
										body = "current = block.state.get_overheat()",
										kind = "code",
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
											pct = 0,
										},
										{
											color = {
												255,
												255,
												205,
												120,
											},
											pct = 50,
										},
										{
											color = {
												255,
												255,
												147,
												66,
											},
											pct = 75,
										},
										{
											color = {
												255,
												227,
												12,
												12,
											},
											pct = 100,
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
								body = "text = math.floor(block.state.get_overheat()) ..\"%\"",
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
					id = "percent_copy",
					label = "Percent",
					offset = {
						-343,
						144,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 30,
						font_type = "machine_medium",
						prefix = "",
						segment_order = {
							1,
						},
						shadow = true,
						size = {
							129,
							39,
						},
					},
					type = "text",
					update_rate = "data",
					values = {
						mode = "fixed",
						text = "100",
						value_mode = "chain",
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
										body = "current = block.state.get_overheat()",
										kind = "code",
										value = 0,
									},
									list = {
										{
											color = {
												50,
												211,
												221,
												210,
											},
											pct = 0,
										},
										{
											color = {
												50,
												255,
												205,
												120,
											},
											pct = 50,
										},
										{
											color = {
												50,
												255,
												147,
												66,
											},
											pct = 75,
										},
										{
											color = {
												50,
												227,
												12,
												12,
											},
											pct = 100,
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
						},
					},
					id = "rect_2",
					offset = {
						-380,
						132,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							214,
							64,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/masks/gradient_radial",
					},
				},
				{
					id = "frame_middle_right_copy",
					label = "Frame Middle Right",
					offset = {
						-200,
						88,
					},
					style = {
						color = {
							255,
							154,
							154,
							154,
						},
						size = {
							79,
							47,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						rotation = -90,
					},
				},
			},
			offset = {
				19,
				97,
			},
			rate_cap = "data",
			scale_anchor = "origin",
			screen_anchor = "bottom",
			script = {
				body = "state.get_overheat = function()\
    return my.equipment.ranged_overheat_percent\
end",
			},
			transition = {
				fade_in = 0.25,
				fade_out = 0.5,
			},
			version = 5,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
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
					},
				},
				kind = "conditions",
				on = false,
			},
		},
		{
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
			label = "Melee Special Activation",
			library_label = "Melee Special Activation",
			localizations = {},
			member_id = "melee_special_activation",
			name = "melee_special_activation",
			nodes = {
				{
					id = "motive_force_circle",
					label = "Motive Force Circle",
					offset = {
						-44,
						-44,
					},
					style = {
						color = {
							195,
							138,
							215,
							254,
						},
						size = {
							258,
							258,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/end_of_round/reward_background",
					},
				},
				{
					id = "circle_shine",
					label = "Circle Shine",
					offset = {
						34,
						34,
					},
					style = {
						color = {
							220,
							143,
							217,
							255,
						},
						size = {
							103,
							103,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/hud/combat_talent_glow",
					},
				},
				{
					id = "shine_2",
					label = "Shine",
					offset = {
						31,
						31,
					},
					style = {
						color = {
							189,
							143,
							217,
							255,
						},
						size = {
							110,
							110,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
					},
				},
				{
					callbacks = {
						value = {
							material = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "icon",
					label = "Icon",
					offset = {
						65,
						64,
					},
					style = {
						color = {
							193,
							89,
							199,
							255,
						},
						size = {
							43,
							43,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/weapons/actions/special_attack",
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
					id = "sparks",
					label = "Sparks",
					offset = {
						-32,
						-8,
					},
					style = {
						color = {
							255,
							126,
							212,
							255,
						},
						size = {
							232,
							184,
						},
					},
					type = "rect",
					values = {
						clip_amount = 75,
						clip_mode = "clip_center",
						material = "content/ui/materials/bars/heavy/frame_effect_electric",
						rotation = 0,
					},
				},
			},
			offset = {
				-77,
				-90,
			},
			save_name = "melee_special_activation",
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
			transition = {
				fade_in = 0.20000000000000001,
				fade_out = 0.20000000000000001,
			},
			version = 5,
			visible = {
				conditions = {
					rows = {
						{
							join = "or",
							lhs = {
								field = "equipment.melee_special_active",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "(Future Crosshair)",
			localizations = {},
			member_id = "crosshair",
			name = "future_crosshair",
			nodes = {},
			offset = {
				0,
				0,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
			version = 5,
		},
	},
	kind = "folder",
	label = "Center",
	mod_version = 11,
	variables = {
		{
			binding = {
				kind = "fixed",
				value = true,
			},
			exposed = true,
			id = "hive_scum_stimm_sound",
			label = "Hive Scum Stimm Sound",
			type = "bool",
		},
		{
			binding = {
				kind = "fixed",
				value = true,
			},
			exposed = true,
			id = "hive_scum_stimm_flashing",
			label = "Hive Scum Stimm Flashing",
			type = "bool",
		},
	},
}