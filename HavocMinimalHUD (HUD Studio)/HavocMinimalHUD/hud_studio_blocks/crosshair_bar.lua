return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		1920,
		1080,
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "crosshair_bar",
	library_label = "crosshair_bar",
	localizations = {},
	mod_version = 4,
	name = "crosshair_bar",
	nodes = {
		{
			callbacks = {
				value = {
					backing_color = {
						kind = "fixed",
					},
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.crit_chance_percent",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										216,
										229,
										207,
									},
									pct = 10,
								},
								{
									color = {
										255,
										252,
										167,
										95,
									},
									pct = 30,
								},
								{
									color = {
										255,
										255,
										124,
										14,
									},
									pct = 99.900000000000006,
								},
								{
									color = {
										255,
										255,
										11,
										11,
									},
									pct = 100,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "number",
						},
					},
					text = {
						field = "status.crit_chance_percent",
						kind = "source",
						source = "player_1",
					},
					text2 = {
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "crit_chance",
			label = "crit_chance",
			offset = {
				0,
				77,
			},
			style = {
				align = "top_center",
				font_size = 20,
				font_type = "machine_medium",
				segment_order = {
					2,
					1,
				},
				segment_size2 = 100,
				shadow = true,
				size = {
					192,
					20,
				},
				suffix = "%",
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				text2 = " ",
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
								field = "equipment.ammo_reserve_percent",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										192,
										255,
										11,
										11,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										255,
										11,
									},
									pct = 1,
								},
								{
									color = {
										255,
										111,
										133,
										100,
									},
									pct = 25,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "number",
						},
					},
					segment_color = {
						kind = "fixed",
					},
					text = {
						field = "equipment.ammo_reserve",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ranged_uses_ammo",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "ammo_reserve",
			label = "ammo_reserve",
			offset = {
				100,
				49,
			},
			style = {
				align = "top_left",
				font_size = 20,
				font_type = "machine_medium",
				prefix = "/",
				segment_order = {
					1,
				},
				shadow = true,
				size = {
					56,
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
						body = "if (sources.player_1.equipment.ammo_mag_remaining == 1 and sources.player_1.equipment.ammo_mag_max ~= 1)\
    then color = {255,255,255,11} return color\
end\
\
local ammo_percent = sources.player_1.equipment.ammo_mag_remaining_percent\
if ammo_percent >75 then color = {255,111,133,100}\
elseif ammo_percent >25 then color = {255,111,133,100}\
elseif ammo_percent >0 then color = {255,255,255,11}\
else color = {255,255,0,0}\
end\
",
						kind = "code",
					},
					text = {
						field = "equipment.ammo_mag_remaining",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ranged_uses_ammo",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "ammo_in_clip",
			label = "ammo_in_clip",
			offset = {
				34,
				49,
			},
			style = {
				align = "top_right",
				font_size = 28,
				font_type = "machine_medium",
				segment_order = {
					1,
				},
				shadow = true,
				size = {
					67,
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
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										128,
										255,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 25,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.ammo_reserve_percent",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										11,
									},
									pct = 0,
								},
								{
									color = {
										255,
										111,
										133,
										100,
									},
									pct = 25,
								},
								{
									color = {
										128,
										111,
										133,
										100,
									},
									pct = 75,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							mirror = false,
							payload = "color",
							scale = "number",
						},
					},
					current = {
						field = "equipment.ammo_rounds_remaining_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					segment_gap = {
						kind = "fixed",
					},
					segments = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ranged_uses_ammo",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "amm_reserve_bar",
			label = "amm_reserve_bar",
			offset = {
				155,
				49,
			},
			style = {
				color = {
					255,
					111,
					133,
					100,
				},
				orientation = "right_left",
				segment_gap = 0,
				segments = 1,
				size = {
					36,
					14,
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
					bg_color = {
						body = "if (sources.player_1.equipment.ammo_mag_remaining == 1 and sources.player_1.equipment.ammo_mag_max ~= 1)\
    then bg_color = {64,255,0,0} return bg_color\
end\
\
local ammo_percent = sources.player_1.equipment.ammo_mag_remaining_percent\
if ammo_percent >50 then bg_color = {128,0,0,0}\
elseif ammo_percent >0.1 then bg_color = {64,255,0,0}\
else bg_color = {192,255,0,0}\
end",
						kind = "code",
					},
					color = {
						body = "if (sources.player_1.equipment.ammo_mag_remaining == 1 and sources.player_1.equipment.ammo_mag_max ~= 1)\
    then color = {255,255,255,11} return color\
end\
\
local ammo_percent = sources.player_1.equipment.ammo_mag_remaining_percent\
if ammo_percent >95 then color = {128,111,133,100}\
elseif ammo_percent >25 then color = {255,111,133,100}\
else color = {255,255,255,11}\
end",
						kind = "code",
					},
					current = {
						field = "equipment.ammo_mag_remaining_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					segment_gap = {
						body = "if ( sources.player_1.equipment.ammo_mag_max ~= nil )\
then local clip_size = tonumber(sources.player_1.equipment.ammo_mag_max)\
    if clip_size<12 then segment_gap = 4\
    elseif clip_size>48 then segment_gap = 1\
    else segment_gap = math.floor(48 / clip_size)\
    end\
end",
						kind = "code",
					},
					segments = {
						body = "if ( sources.player_1.equipment.ammo_mag_max ~= nil )\
then local clip_size = tonumber(sources.player_1.equipment.ammo_mag_max)\
    if clip_size>48 then segments = 96\
        else segments = clip_size\
    end\
end",
						kind = "code",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ranged_uses_ammo",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			id = "bar_ammo",
			label = "bar_ammo",
			offset = {
				0,
				32,
			},
			style = {
				color = {
					255,
					111,
					133,
					100,
				},
				fill_shadow_color = {
					0,
					0,
					0,
					0,
				},
				orientation = "right_left",
				segment_gap = 1,
				segments = 1,
				size = {
					191,
					14,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
				opacity = 1,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "blitz.color",
						kind = "source",
						source = "player_1",
					},
					opacity = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "blitz.count_percent",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									number = 0.5,
									pct = 0,
								},
								{
									number = 1,
									pct = 0.10000000000000001,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "number",
							scale = "number",
						},
					},
					text = {
						field = "blitz.count",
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
			id = "blitz_count",
			label = "blitz_count",
			offset = {
				17,
				49,
			},
			style = {
				decimals = 0,
				font_size = 20,
				font_type = "machine_medium",
				shadow = true,
				size = {
					20,
					22,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			callbacks = {
				value = {
					clip = {
						kind = "fixed",
					},
					color = {
						field = "blitz.color",
						kind = "source",
						source = "player_1",
					},
					material = {
						field = "blitz.icon_small",
						kind = "source",
						source = "player_1",
					},
					opacity = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "blitz.count_percent",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									number = 0.5,
									pct = 0,
								},
								{
									number = 1,
									pct = 0.10000000000000001,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "number",
							scale = "number",
						},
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
			id = "mission_blitz_reserve_indicator",
			label = "[Mission] Blitz Reserve Indicator",
			offset = {
				0,
				47,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					16,
					18,
				},
			},
			type = "rect",
			values = {
				clip_amount = 59,
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					bg_color = {
						kind = "thresholds",
						thresholds = {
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
										128,
										0,
										0,
										0,
									},
									pct = 30,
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
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "state.downed",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										246,
										69,
										69,
									},
									pct = 0,
								},
								{
									color = {
										255,
										216,
										229,
										207,
									},
									pct = 0,
								},
								{
									color = {
										255,
										216,
										229,
										207,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "boolean",
						},
					},
					current = {
						field = "status.health_percent",
						kind = "source",
						source = "player_1",
					},
					fill_shadow_color = {
						kind = "fixed",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						field = "status.wounds_max",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 7,
			id = "progress_bar_1_copy_copy_2",
			label = "Health bar",
			offset = {
				0,
				13,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				bg_color = {
					192,
					0,
					0,
					0,
				},
				color = {
					255,
					216,
					229,
					207,
				},
				fill_shadow_color = {
					0,
					0,
					0,
					0,
				},
				segment_gap = 4,
				size = {
					192,
					14,
				},
				thresholds = {
					{
						color = {
							255,
							243,
							87,
							87,
						},
						pct = 0,
					},
					{
						color = {
							255,
							245,
							245,
							245,
						},
						pct = 25,
					},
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
					color = {
						kind = "fixed",
					},
					current = {
						field = "status.corruption_percent",
						kind = "source",
						source = "player_1",
					},
					fill_shadow_color = {
						kind = "fixed",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						field = "status.wounds_max",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 7,
			id = "progress_bar_1_copy_copy_copy",
			label = "Corruption bar",
			offset = {
				0,
				13,
			},
			players = {
				player_1 = {
					in_play = true,
				},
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
					174,
					81,
					220,
				},
				fill_shadow_color = {
					0,
					0,
					0,
					0,
				},
				orientation = "right_left",
				segment_gap = 4,
				size = {
					192,
					14,
				},
				thresholds = {
					{
						color = {
							255,
							177,
							120,
							255,
						},
						pct = 0,
					},
				},
			},
			type = "progress_bar",
			values = {
				current = 68,
				max = 100,
			},
		},
		{
			callbacks = {
				value = {
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										64,
										255,
										0,
										0,
									},
									pct = 30,
								},
								{
									color = {
										192,
										0,
										0,
										0,
									},
									pct = 100,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.has_golden_toughness",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										255,
										255,
										185,
										14,
									},
									pct = 0,
								},
								{
									color = {
										255,
										167,
										251,
										251,
									},
									pct = 101,
								},
								{
									color = {
										255,
										167,
										251,
										251,
									},
									pct = 0,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							scale = "boolean",
						},
					},
					current = {
						field = "status.toughness_percent",
						kind = "source",
						source = "player_1",
					},
					fill_shadow_color = {
						kind = "fixed",
					},
					max = {
						kind = "fixed",
					},
				},
			},
			group = 7,
			id = "progress_bar_1_copy_2",
			label = "Toughness Bar",
			offset = {
				0,
				2,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				bg_color = {
					192,
					0,
					0,
					0,
				},
				color = {
					255,
					125,
					225,
					234,
				},
				fill_shadow_color = {
					0,
					125,
					225,
					234,
				},
				rotation = 0,
				size = {
					192,
					8,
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
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										192,
										255,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										64,
										255,
										0,
										0,
									},
									pct = 0.10000000000000001,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 50,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										255,
										255,
										255,
										128,
									},
									pct = 0,
								},
								{
									color = {
										255,
										192,
										192,
										192,
									},
									pct = 25,
								},
								{
									color = {
										128,
										255,
										255,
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
						field = "status.stamina_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						field = "status.stamina_max",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 7,
			id = "bar_stamina",
			label = "bar_stamina",
			offset = {
				0,
				-8,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				fill_shadow_color = {
					0,
					0,
					0,
					0,
				},
				segment_gap = 1,
				segments = 1,
				size = {
					192,
					6,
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
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "status.dodges_clamped",
								kind = "source",
								source = "player_1",
							},
							list = {
								{
									color = {
										210,
										255,
										11,
										11,
									},
									pct = 0,
								},
								{
									color = {
										128,
										255,
										11,
										11,
									},
									pct = 1,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 2,
								},
							},
							max = {
								field = "status.dodges_max",
								kind = "source",
								source = "player_1",
							},
							payload = "color",
							scale = "number",
						},
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 2,
			id = "dodge_background",
			label = "dodge_background",
			offset = {
				-32,
				-11,
			},
			style = {
				color = {
					128,
					0,
					0,
					0,
				},
				size = {
					30,
					42,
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
								field = "status.dodges_clamped",
								kind = "source",
								source = "player_1",
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										167,
										251,
										251,
									},
									pct = 1,
								},
								{
									color = {
										255,
										167,
										251,
										251,
									},
									pct = 2,
								},
							},
							max = {
								field = "status.dodges_max",
								kind = "source",
								source = "player_1",
							},
							payload = "color",
							scale = "number",
						},
					},
					text = {
						field = "status.dodges_clamped",
						kind = "source",
						source = "player_1",
					},
				},
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 2,
			id = "dodge_counter",
			label = "dodge_counter",
			offset = {
				-32,
				-11,
			},
			style = {
				align = "center_center",
				backing_color = {
					0,
					0,
					0,
					0,
				},
				color = {
					255,
					167,
					251,
					251,
				},
				font_size = 48,
				font_type = "machine_medium",
				size = {
					30,
					42,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			callbacks = {
				value = {
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										64,
										0,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 1,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										128,
										172,
										75,
										254,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										103,
										223,
									},
									pct = 70,
								},
								{
									color = {
										255,
										255,
										0,
										0,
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
						field = "equipment.ranged_overheat_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
					},
					segments = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ranged_overheats",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "equipment.ranged_overheats",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 3,
			id = "heat_bar",
			label = "heat_bar",
			offset = {
				89,
				-24,
			},
			style = {
				color = {
					192,
					255,
					0,
					255,
				},
				segment_gap = 1,
				size = {
					100,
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
			callbacks = {
				value = {
					bg_color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										64,
										0,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										128,
										0,
										0,
										0,
									},
									pct = 1,
								},
							},
							mirror = {
								current = "current",
								max = "max",
							},
							payload = "color",
							scale = "number",
						},
					},
					color = {
						kind = "thresholds",
						thresholds = {
							list = {
								{
									color = {
										128,
										254,
										75,
										255,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										0,
										255,
									},
									pct = 70,
								},
								{
									color = {
										255,
										255,
										11,
										11,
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
						field = "status.peril_percent",
						kind = "source",
						source = "player_1",
					},
					max = {
						kind = "fixed",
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
			classes = {
				psyker = true,
			},
			gamemodes = {
				meatgrinder = true,
				mission = true,
			},
			group = 3,
			id = "warp_bar",
			label = "warp_bar",
			offset = {
				89,
				-24,
			},
			style = {
				color = {
					192,
					255,
					0,
					255,
				},
				segment_gap = 1,
				size = {
					100,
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
			callbacks = {
				value = {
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
										value = 60,
									},
								},
							},
						},
						kind = "conditions",
					},
				},
			},
			group = 3,
			id = "warp_limiter",
			label = "warp_limiter",
			offset = {
				186,
				-24,
			},
			style = {
				color = {
					255,
					255,
					0,
					0,
				},
				size = {
					3,
					11,
				},
			},
			type = "rect",
			values = {},
		},
	},
	offset = {
		-96,
		103,
	},
	players = {
		player_1 = {
			in_play = true,
		},
	},
	save_name = "crosshair_bar",
	scale_anchor = "origin",
	version = 5,
	visible = {
		kind = "conditions",
	},
}