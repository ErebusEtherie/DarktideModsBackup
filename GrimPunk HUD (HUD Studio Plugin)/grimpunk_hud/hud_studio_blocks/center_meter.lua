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
				30,
			},
			rate_cap = "data",
			requires = {
				"SimpleAudio",
			},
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
			version = 8,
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
					id = "buff_name",
					label = "Buff Name",
					offset = {
						33,
						69,
					},
					style = {
						align = "bottom_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 9,
						font_type = "machine_medium",
						segment_order = {
							1,
						},
						shadow = true,
						size = {
							38,
							22,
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
							material = {
								body = "if block.state.is_buff_active(\"based_on_aim_time\") then\
    material = \"content/ui/textures/icons/traits/weapon_trait_104\"\
elseif block.state.is_buff_active(\"while_aiming\") then\
    material = \"content/ui/textures/icons/traits/weapon_trait_149\"\
end",
								kind = "code",
							},
						},
					},
					id = "buff_icon",
					label = "Buff Icon",
					offset = {
						27,
						35,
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
						material = "content/ui/textures/icons/traits/weapon_trait_104",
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
							fill_material = {
								kind = "fixed",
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
					id = "invisible_z_buffer_report_this",
					label = "(Invisible Z-buffer - Report this)",
					offset = {
						0,
						0,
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
					id = "meter_pipe_copy",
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
				{
					id = "rect_1",
					offset = {
						0,
						0,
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
					values = {
						material = "content/ui/textures/icons/traits/weapon_trait_149",
					},
				},
			},
			offset = {
				0,
				11,
			},
			requires = {
				"SimpleAudio",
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
			version = 8,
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
				-79,
			},
			save_name = "melee_special_activation",
			scale = {
				kind = "fixed",
				value = 0.90000000000000002,
			},
			scale_anchor = "origin",
			transition = {
				fade_in = 0.20000000000000001,
				fade_out = 0.20000000000000001,
			},
			version = 8,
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
							join = "and",
							lhs = {
								field = "device.is_equipped",
								kind = "source",
								source = "player_1",
							},
							op = "false",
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
			label = "Heavy Special Charging",
			localizations = {},
			member_id = "heavy_special_charging",
			name = "heavy_special_charging",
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
				30,
			},
			rate_cap = "data",
			requires = {
				"SimpleAudio",
			},
			script = {
				body = "\
setup({\
\
    get_meter = function()\
        if my.combo.heavy_is_special then\
            return my.combo.heavy_stage\
            --return  sources.player_1.combo.heavy_max_total_time-sources.player_1.combo.heavy_max_time_remaining_seconds\
        else\
            return 0\
        end\
    end,\
\
    get_max = function()\
        if my.combo.heavy_is_special then\
            return (sources.player_1.combo.heavy_stage_max-1)\
            --return sources.player_1.combo.heavy_max_total_time\
        else\
            return 0\
        end\
    end,\
\
    get_segments = function()\
        if my.combo.heavy_is_special then\
            return my.combo.heavy_stage_max-1\
            --return sources.player_1.combo.heavy_max_total_time\
        else\
            return 0\
        end\
    end,\
\
})",
			},
			transition = {
				fade_in = 0.34999999999999998,
				fade_out = 0.34999999999999998,
			},
			version = 8,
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
							join = "and",
							lhs = {
								field = "device.is_equipped",
								kind = "source",
								source = "player_1",
							},
							op = "false",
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
			label = "Ranged Charging",
			library_label = "Charging",
			localizations = {},
			member_id = "ranged__special_charging",
			name = "ranged_charging",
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
					id = "rect_2",
					offset = {
						0,
						-19,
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
			},
			offset = {
				0,
				30,
			},
			rate_cap = "data",
			requires = {
				"SimpleAudio",
			},
			save_name = "melee_special_charging",
			script = {
				body = "\
setup({\
\
    get_meter = function()\
        if my.equipment.charge_is_active then\
            return my.equipment.charge_percent\
        else\
            return 0\
        end\
    end,\
\
    get_max = function()\
        if my.equipment.charge_is_active then\
            return 100\
        else\
            return 0\
        end\
    end,\
\
    -- get_segments = function()\
    --     if my.equipment.charge_is_active then\
    --         return 1\
    --     else\
    --         return 0\
    --     end\
    -- end,\
\
})",
			},
			transition = {
				fade_in = 0.34999999999999998,
				fade_out = 0.34999999999999998,
				linger = 0.5,
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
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
							join = "and",
							lhs = {
								field = "device.is_equipped",
								kind = "source",
								source = "player_1",
							},
							op = "false",
						},
						{
							join = "and",
							lhs = {
								field = "ability.id",
								kind = "source",
								source = "player_1",
							},
							negate = true,
							op = "==",
							rhs = {
								kind = "fixed",
								value = "cryptic_chordclaw",
							},
						},
						{
							join = "unless",
							lhs = {
								field = "equipment.ranged_overheat_percent",
								kind = "source",
								source = "player_1",
							},
							op = ">",
							rhs = {
								kind = "fixed",
								value = 85,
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
			label = "Overheat Warning",
			library_label = "Overheat Warning",
			localizations = {},
			member_id = "overheat_warning",
			name = "overheat_warning",
			nodes = {
				{
					id = "rect_1",
					offset = {
						-15,
						31,
					},
					style = {
						color = {
							255,
							70,
							70,
							70,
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
					id = "pipe",
					label = "Pipe",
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
					id = "top_copy",
					label = "Top",
					offset = {
						-33,
						-10,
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
						uv = "flip_y",
					},
				},
				{
					id = "top",
					label = "Top",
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
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.red",
								kind = "code",
							},
							material = {
								kind = "fixed",
							},
							opacity = {
								body = "opacity = block.state.warning_flash()",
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
					id = "rect_copy",
					offset = {
						-61,
						-10,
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
							220,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/bars/medium/end",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.red_white",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.warning_flash()",
								kind = "code",
							},
						},
					},
					id = "rect_1_copy",
					offset = {
						-15,
						-15,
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
							233,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/bars/medium/end",
					},
				},
				{
					id = "warning_frame_copy",
					label = "Warning Frame",
					offset = {
						-22,
						-24,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							45,
							45,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
					},
				},
				{
					id = "reflector",
					label = "Reflector",
					offset = {
						-14,
						-15,
					},
					style = {
						color = {
							55,
							255,
							255,
							255,
						},
						size = {
							28,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
					},
				},
				{
					id = "bulb_dropshadow",
					label = "Bulb Dropshadow",
					offset = {
						-7,
						-7,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							13,
							13,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
						rotation = 0,
					},
				},
				{
					id = "bulb_reflection_2",
					label = "Bulb Reflection",
					offset = {
						-8,
						-9,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							17,
							17,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 65,
					},
				},
				{
					id = "glass_reflection",
					label = "Glass Reflection",
					offset = {
						-39,
						-42,
					},
					style = {
						color = {
							209,
							255,
							255,
							255,
						},
						size = {
							77,
							77,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 65,
					},
				},
				{
					id = "warning_frame",
					label = "Warning Frame",
					offset = {
						-40,
						-42,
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
					values = {
						material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
						rotation = 45,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.red\
",
								kind = "code",
							},
						},
					},
					id = "warning_faint_glow",
					label = "Warning Faint Glow",
					offset = {
						-45,
						-45,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							90,
							79,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						opacity = 0.20000000000000001,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.red",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.warning_flash()*0.3",
								kind = "code",
							},
						},
					},
					id = "shadow_removal",
					label = "Shadow Removal",
					offset = {
						-19,
						-21,
					},
					style = {
						color = {
							74,
							255,
							112,
							112,
						},
						size = {
							38,
							38,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.red\
",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.warning_flash()*0.88",
								kind = "code",
							},
						},
					},
					id = "warning_glow_large",
					label = "Warning Glow Large",
					offset = {
						-61,
						-61,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							120,
							120,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.red",
								kind = "code",
								scope = "group",
							},
							opacity = {
								body = "opacity = block.state.warning_flash()",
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
					id = "warning_reflector_glow",
					label = "Warning Reflector Glow",
					offset = {
						-29,
						-31,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							60,
							60,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.white",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.warning_flash()",
								kind = "code",
							},
						},
					},
					id = "warning_bulb_glow",
					label = "Warning Bulb Glow",
					offset = {
						-15,
						-15,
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
						material = "content/ui/materials/effects/premium_store/circular_glow",
						rotation = 0,
					},
				},
			},
			offset = {
				0,
				11,
			},
			save_name = "overheat_warning",
			scale_anchor = "origin",
			script = {
				body = "setup ({\
    red = { 255, 255, 40, 40 },\
    white = { 255, 255, 255, 255 },\
    red_white = { 200, 255, 200, 200 },\
    \
    copy_color = function(color)\
        local new = {}\
        new[1] = color[1]\
        new[2] = color[2]\
        new[3] = color[3]\
        new[4] = color[4]\
        return new\
    end,\
    \
    warning_flash = function()\
        return anim.osc(1, 0, 1)\
    end,\
})",
			},
			transition = {
				fade_in = 0.34999999999999998,
				fade_out = 0.34999999999999998,
				linger = 0.5,
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "or",
							lhs = {
								field = "equipment.ranged_overheat_percent",
								kind = "source",
								source = "player_1",
							},
							op = ">=",
							rhs = {
								kind = "fixed",
								value = 90,
							},
						},
						{
							join = "and",
							lhs = {
								field = "equipment.ranged_is_equipped",
								kind = "source",
								source = "player_1",
							},
							op = "true",
						},
						{
							join = "and",
							lhs = {
								field = "device.is_equipped",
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
	kind = "folder",
	label = "Center Meter",
	mod_version = 3,
	requires = {
		"SimpleAudio",
	},
	summary = "Meter appearing on top of Center element. Showing:\
Ranged charge, Plasmagun overheat, ADS blessings (Surgical, Pinpoint Target), Melee special activation, melee special heavy charge, heavy charge bonus blessings and talents (Crunch!, Thrust)",
}