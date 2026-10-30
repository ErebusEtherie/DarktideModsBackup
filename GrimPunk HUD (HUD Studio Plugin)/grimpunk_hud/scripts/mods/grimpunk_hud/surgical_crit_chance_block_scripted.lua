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
					file = "killimanjaro.wav",
					kind = "wwise",
					sound = "wwise/events/weapon/play_melee_hits_human_punch_light",
				},
			},
			edge = "changes",
			when = {
				body = "when = block.state.crit_ten_steps",
				conditions = {
					rows = {},
				},
				field = "ability.name",
				kind = "code",
				source = "player_1",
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
				body = "when = (block.state.crit_ten_steps == 10)",
				conditions = {
					rows = {},
				},
				kind = "code",
			},
		},
	},
	export_mod = "grimpunk_hud",
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Surgical",
	localizations = {},
	name = "surgical_crit_chance_block_scripted",
	nodes = {
		{
			id = "rect_5",
			offset = {
				21,
				15,
			},
			style = {
				color = {
					194,
					0,
					0,
					0,
				},
				size = {
					62,
					59,
				},
			},
			type = "rect",
			values = {},
		},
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
			values = {},
		},
		{
			id = "rect_3",
			offset = {
				13,
				4,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					79,
					81,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/item_name",
				rotation = 0,
				uv = "flip_none",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
						thresholds = {
							current = {
								body = "current = block.state.crit_chance()*100",
								field = "status.crit_chance_percent",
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
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "percent",
						},
					},
					text = {
						body = "text = \"Crit \" ..block.state.crit_chance()*100 ..\"%\"",
						field = "status.crit_chance_percent",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "crit_chance_copy",
			label = "Crit Chance",
			offset = {
				22,
				30,
			},
			style = {
				align = "center_center",
				color = {
					255,
					254,
					159,
					0,
				},
				font_size = 18,
				font_type = "machine_medium",
				shadow = true,
				size = {
					57,
					52,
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
			id = "rect_1_copy",
			offset = {
				34,
				17,
			},
			style = {
				color = {
					255,
					254,
					159,
					0,
				},
				size = {
					30,
					30,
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
										255,
										198,
										40,
										40,
									},
									pct = 10,
								},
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
									pct = 5,
								},
								{
									color = {
										255,
										218,
										115,
										10,
									},
									pct = 8,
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
					current = {
						body = "current = block.state.crit_ten_steps",
						field = "equipment.charge_max_percent",
						kind = "code",
						source = "player_1",
					},
					max = {
						field = "ability.charges",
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
						field = "ability.icon",
						kind = "code",
						source = "player_1",
					},
				},
			},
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
			id = "rect_4",
			offset = {
				-15,
				-11,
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
					50,
				},
			},
			type = "rect",
			values = {
				clip_amount = 17,
				material = "content/ui/materials/frames/end_of_round/currency_holder",
				rotation = 90,
			},
		},
	},
	offset = {
		0,
		19,
	},
	requires = {
		"utilitarium_gullehestii",
		"SimpleAudio",
	},
	save_name = "surgical_crit_chance_block_scripted",
	script = {
		body = "state.crit_ten_steps = math.floor(sources.player_1.status.crit_chance_percent/10)\
if not state.mod_gullehest_utilities then\
    state.mod_gullehest_utilities = get_mod(\"utilitarium_gullehestii\")\
end\
if not state.mod_gullehest_utilities then\
    echo(\"Can't find 'utilitarium_gullehestii'\") -- Debugging\
    return\
end\
state.is_buff_active = state.mod_gullehest_utilities.is_buff_active",
	},
	transition = {
		fade_in = 0.34999999999999998,
		fade_out = 0.34999999999999998,
	},
	version = 2,
	visible = {
		body = "if player_1.state.aiming then -- Is the player aiming?\
    if not state.surgical_checked then\
        --echo(\"Checking for aim related buff\")\
        state.surgical_checked = true\
        state.surgical = block.state.is_buff_active(\"based_on_aim_time\")\
    end\
    visible =  state.surgical\
else\
    state.surgical_checked = false\
    state.surgical = nil\
    visible =  false\
end",
		conditions = {
			rows = {
				{
					join = "and",
					lhs = {
						field = "state.aiming",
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
		kind = "code",
	},
}