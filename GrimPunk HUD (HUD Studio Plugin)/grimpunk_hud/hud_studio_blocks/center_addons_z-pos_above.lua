return {
	blocks = {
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
			label = "Active Stimm",
			library_label = "Active Stimm",
			localizations = {},
			member_id = "Active_Stimm",
			name = "Active_Stimm",
			nodes = {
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
												field = "stimms.active_id",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "syringe_broker_pocketable",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "broker_stimm",
					label = "Broker Stimm",
					offset = {
						-108,
						-330,
					},
					style = {
						color = {
							255,
							147,
							187,
							150,
						},
						size = {
							90,
							90,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe_broker",
					},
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
												field = "stimms.active_id",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "syringe_corruption_pocketable",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "corruption_stimm",
					label = "Corruption Stimm",
					offset = {
						-108,
						-330,
					},
					style = {
						color = {
							225,
							50,
							255,
							50,
						},
						size = {
							90,
							90,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe",
					},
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
												field = "stimms.active_id",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "syringe_speed_boost_pocketable",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "speed_stimm",
					label = "Speed Stimm",
					offset = {
						-108,
						-330,
					},
					style = {
						color = {
							225,
							50,
							50,
							255,
						},
						size = {
							90,
							90,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe_speed",
					},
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
												field = "stimms.active_id",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "syringe_power_boost_pocketable",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "power_stimm",
					label = "Power Stimm",
					offset = {
						-108,
						-330,
					},
					style = {
						color = {
							225,
							255,
							50,
							50,
						},
						size = {
							90,
							90,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe_power",
					},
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
												field = "stimms.active_id",
												kind = "source",
												source = "player_1",
											},
											op = "==",
											rhs = {
												kind = "fixed",
												value = "syringe_ability_boost_pocketable",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ability_stimm",
					label = "Ability Stimm",
					offset = {
						-108,
						-330,
					},
					style = {
						color = {
							225,
							255,
							255,
							50,
						},
						size = {
							90,
							90,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/syringe_ability",
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							shadow = {
								kind = "fixed",
							},
							text = {
								field = "stimms.active_seconds_remaining",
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
					id = "timer",
					label = "Timer",
					offset = {
						-33,
						-298,
					},
					style = {
						align = "center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 22,
						font_type = "proxima_nova_bold",
						shadow = true,
						size = {
							45,
							30,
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
				30,
				-51,
			},
			rate_cap = "data",
			save_name = "active_stimm",
			screen_anchor = "right",
			version = 8,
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
			label = "Melee Special Charges Pendant",
			library_label = "Melee Special Charges And Overheat",
			localizations = {},
			member_id = "melee_special_charges_pendant",
			name = "melee_special_charges_pendant",
			nodes = {
				{
					id = "background",
					label = "Background",
					offset = {
						41,
						-53,
					},
					style = {
						color = {
							61,
							255,
							255,
							255,
						},
						size = {
							120,
							120,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_background",
					label = "Overheat Background",
					offset = {
						40,
						-53,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							114,
							114,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						uv = "flip_x",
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
												228,
												255,
												225,
											},
											pct = 0,
										},
										{
											color = {
												255,
												40,
												182,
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
								body = "current = block.state.get_meter()",
								kind = "code",
							},
							max = {
								kind = "fixed",
							},
							outline_color = {
								kind = "fixed",
							},
							segment_gap = {
								kind = "fixed",
							},
							segments = {
								body = "segments = block.state.get_segments()",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_overheat_lockout",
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
					id = "meter",
					label = "Meter",
					offset = {
						101,
						-45,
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
						orientation = "semicircle_right",
						outline_color = {
							255,
							71,
							71,
							71,
						},
						outline_thickness = 0.014999999999999999,
						rotation = -1,
						segment_gap = 4,
						segments = 1,
						shape = "curved",
						size = {
							50,
							100,
						},
						thickness = 0.11,
					},
					type = "progress_bar",
					update_rate = "data",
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
									behaviour = "gradient",
									current = {
										body = "current = block.state.get_meter()",
										kind = "code",
										value = 0,
									},
									list = {
										{
											color = {
												0,
												255,
												255,
												255,
											},
											pct = 0,
										},
										{
											color = {
												150,
												255,
												255,
												255,
											},
											pct = 99,
										},
										{
											color = {
												255,
												82,
												197,
												255,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "magic",
					label = "Magic",
					offset = {
						25,
						-67,
					},
					style = {
						color = {
							255,
							14,
							174,
							255,
						},
						size = {
							143,
							143,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/effects/end_of_round/reward_background",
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
										body = "current = block.state.get_meter()",
										kind = "code",
										value = 0,
									},
									list = {
										{
											color = {
												115,
												228,
												255,
												225,
											},
											pct = 99,
										},
										{
											color = {
												115,
												79,
												196,
												255,
											},
											pct = 100,
										},
										{
											color = {
												0,
												228,
												255,
												225,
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
					id = "charged_shine",
					label = "Charged Shine",
					offset = {
						48,
						-47,
					},
					style = {
						color = {
							115,
							79,
							196,
							255,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										body = "current = block.state.get_meter()",
										kind = "code",
										value = 0,
									},
									list = {
										{
											color = {
												143,
												228,
												255,
												225,
											},
											pct = 0,
										},
										{
											color = {
												193,
												32,
												180,
												255,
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
							material = {
								body = "\
\
if true then\
material = \"content/ui/materials/icons/weapons/actions/activate\"\
end",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_has_alternate_or_special_mode",
												kind = "source",
												source = "player_1",
											},
											op = "true",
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
												field = "equipment.melee_overheat_lockout",
												kind = "source",
												source = "player_1",
											},
											op = "false",
										},
										{
											join = "and",
											lhs = {
												field = "equipment.melee_id",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "==",
											rhs = {
												kind = "fixed",
												value = "dual_shivs_p1_m1",
											},
										},
										{
											join = "unless",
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
												field = "equipment.melee_special_charges",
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
					id = "icon",
					label = "Icon",
					offset = {
						87,
						-9,
					},
					style = {
						color = {
							255,
							255,
							152,
							9,
						},
						size = {
							20,
							25,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/icons/weapons/actions/activate",
						rotation = 0,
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
								field = "equipment.melee_overheat_percent",
								kind = "source",
								source = "player_1",
							},
							max = {
								kind = "fixed",
							},
							outline_color = {
								kind = "fixed",
							},
							segment_gap = {
								kind = "fixed",
							},
							segments = {
								body = "segments = block.state.get_segments()",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_meter",
					label = "Overheat Meter",
					offset = {
						101,
						-45,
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
							205,
							0,
							0,
						},
						fill_texture = "square",
						full_color_range = true,
						orientation = "semicircle_right_reversed",
						outline_color = {
							255,
							71,
							71,
							71,
						},
						outline_thickness = 0.014999999999999999,
						rotation = -1,
						segment_gap = 4,
						segments = 1,
						shape = "curved",
						size = {
							50,
							100,
						},
						thickness = 0.11,
					},
					type = "progress_bar",
					update_rate = "data",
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
							material = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_shine",
					label = "Overheat Shine",
					offset = {
						48,
						-47,
					},
					style = {
						color = {
							156,
							176,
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
						material = "content/ui/materials/hud/stamina_glow",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_shine_2",
					label = "Overheat Shine",
					offset = {
						31,
						-62,
					},
					style = {
						color = {
							96,
							197,
							0,
							0,
						},
						size = {
							130,
							130,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_outer_glow",
					label = "Overheat Outer Glow",
					offset = {
						25,
						-70,
					},
					style = {
						color = {
							255,
							105,
							0,
							0,
						},
						size = {
							150,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						uv = "flip_x",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_inner_glow",
					label = "Overheat Inner Glow",
					offset = {
						34,
						-62,
					},
					style = {
						color = {
							255,
							203,
							221,
							99,
						},
						size = {
							130,
							130,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
						uv = "flip_x",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_symbol",
					label = "Overheat Symbol",
					offset = {
						77,
						-15,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							39,
							36,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/player_assistance/player_assistance_background",
						uv = "flip_x",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_symbol_copy_2",
					label = "Overheat Symbol",
					offset = {
						56,
						-40,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							82,
							82,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/player_assistance/player_assistance_glow",
						uv = "flip_x",
					},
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
												field = "equipment.melee_overheat_lockout",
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
					id = "overheat_symbol_copy",
					label = "Overheat Symbol",
					offset = {
						71,
						-22,
					},
					style = {
						color = {
							255,
							131,
							0,
							0,
						},
						size = {
							52,
							45,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/symbols/warning",
						uv = "flip_x",
					},
				},
				{
					id = "frame_shadow",
					label = "Frame Shadow",
					offset = {
						42,
						-51,
					},
					style = {
						color = {
							98,
							0,
							0,
							0,
						},
						size = {
							110,
							110,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						rotation = 42,
					},
				},
				{
					id = "lower_edge",
					label = "Lower edge",
					offset = {
						93,
						42,
					},
					style = {
						color = {
							255,
							201,
							201,
							201,
						},
						size = {
							8,
							22,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/scrollbars/scrollbar_metal_handle",
					},
				},
				{
					id = "upper_edge_2",
					label = "Upper edge",
					offset = {
						93,
						-54,
					},
					style = {
						color = {
							255,
							201,
							201,
							201,
						},
						size = {
							8,
							22,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/scrollbars/scrollbar_metal_handle",
					},
				},
				{
					id = "lens",
					label = "Lens",
					offset = {
						-22,
						-121,
					},
					style = {
						color = {
							85,
							255,
							255,
							255,
						},
						size = {
							240,
							240,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 42,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "chain_copy",
					label = "Chain",
					offset = {
						84,
						-92,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							489,
							31,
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
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "chain_copy_copy",
					label = "Chain",
					offset = {
						84,
						-112,
					},
					style = {
						color = {
							140,
							255,
							255,
							255,
						},
						size = {
							489,
							31,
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
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "chain_copy_copy_copy",
					label = "Chain",
					offset = {
						84,
						-132,
					},
					style = {
						color = {
							50,
							255,
							255,
							255,
						},
						size = {
							489,
							31,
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
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "chain",
					label = "Chain",
					offset = {
						83,
						-152,
					},
					style = {
						color = {
							20,
							255,
							255,
							255,
						},
						size = {
							489,
							31,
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
					id = "frame",
					label = "Frame",
					offset = {
						15,
						-78,
					},
					style = {
						color = {
							255,
							150,
							150,
							150,
						},
						size = {
							165,
							165,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_active",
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
												48,
												186,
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
								kind = "fixed",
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
						78,
						-14,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							37,
							37,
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
						55,
						-6,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 21,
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
						text2 = "s",
						value_mode = "chain",
					},
				},
			},
			offset = {
				196,
				56,
			},
			rate_cap = "data",
			save_name = "melee_special_charges",
			screen_anchor = "right",
			script = {
				body = "\
state.get_segments = function()\
    if sources.player_1.equipment.melee_special_has_thresholds then\
        return sources.player_1.equipment.melee_special_thresholds_max\
    else\
        return sources.player_1.equipment.melee_special_charges_max\
    end\
end\
\
state.get_meter = function()\
    local meter = 0\
    if sources.player_1.equipment.melee_overheat_lockout then\
        meter = 0\
    elseif sources.player_1.equipment.melee_overheats then\
        meter = (100 - sources.player_1.equipment.melee_overheat_percent)\
    elseif sources.player_1.equipment.progress_percent_to_melee_special_charges then\
        meter = sources.player_1.equipment.progress_percent_to_melee_special_charges\
    end\
    return meter\
end\
",
			},
			transition = {
				fade_in = 0.29999999999999999,
				fade_out = 0.29999999999999999,
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "equipment.melee_overheats",
								kind = "source",
								source = "player_1",
							},
							op = "true",
						},
						{
							join = "or",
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
							join = "unless",
							lhs = {
								field = "equipment.melee_is_equipped",
								kind = "source",
								source = "player_1",
							},
							op = "false",
							rhs = {
								kind = "fixed",
								value = "true",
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
								value = "powermaul_shield_p1_m1",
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
			label = "Equipment Meter (Overheat, Arbites shield)",
			library_label = "Equipment Meter (Overheat, Arbites shield)",
			localizations = {},
			member_id = "equipment_meter_overheat_arbites_shield",
			name = "equipment_meter_overheat_arbites_shield",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "dropshadow_lower_fill",
					label = "Dropshadow Lower Fill",
					offset = {
						-143,
						-12,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							144,
							11,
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
						},
					},
					id = "dropshadow_lower_copy",
					label = "Dropshadow Lower",
					offset = {
						-147,
						-104,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							155,
							110,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_heavy",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "dropshadow_upper_fill",
					label = "Dropshadow Upper Fill",
					offset = {
						-73,
						-253,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							4,
							84,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/medium/end",
						rotation = 90,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "dropshadow_top-right",
					label = "Dropshadow Top-right",
					offset = {
						-30,
						-213,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							37,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_heavy",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "dropshadow_top-left",
					label = "Dropshadow Top-left",
					offset = {
						-143,
						-120,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							40,
							15,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_heavy",
					},
				},
				{
					id = "right",
					label = "Right",
					offset = {
						-39,
						-189,
					},
					style = {
						color = {
							255,
							105,
							105,
							105,
						},
						size = {
							13,
							169,
						},
					},
					type = "rect",
					values = {
						clip_amount = 63,
						clip_mode = "clip_center",
						material = "content/ui/materials/scrollbars/scrollbar_metal_handle",
					},
				},
				{
					id = "left",
					label = "Left",
					offset = {
						-114,
						-189,
					},
					style = {
						color = {
							255,
							105,
							105,
							105,
						},
						size = {
							13,
							169,
						},
					},
					type = "rect",
					values = {
						clip_amount = 63,
						clip_mode = "clip_center",
						material = "content/ui/materials/scrollbars/scrollbar_metal_handle",
					},
				},
				{
					id = "backpanel",
					label = "Backpanel",
					offset = {
						-101,
						-188,
					},
					style = {
						color = {
							255,
							5,
							5,
							5,
						},
						size = {
							62,
							162,
						},
					},
					type = "rect",
					values = {
						clip_amount = 52,
						clip_mode = "clip_center",
					},
				},
				{
					id = "bottom_2",
					label = "Bottom",
					offset = {
						-118,
						-43,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							96,
							41,
						},
					},
					type = "rect",
					values = {
						clip_amount = 18,
						clip_amount_y = 100,
						clip_mode = "clip_center",
						material = "content/ui/materials/frames/item_info_lower",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "bottom-right",
					label = "Bottom-right",
					offset = {
						-71,
						-73,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							101,
							44,
						},
					},
					type = "rect",
					values = {
						clip_amount = 100,
						material = "content/ui/materials/frames/item_info_lower_dynamic",
						rotation = 90,
						uv = "flip_x",
					},
				},
				{
					id = "bottom-left_highlight_2",
					label = "Bottom-left Highlight",
					offset = {
						-184,
						-63,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							102,
							20,
						},
					},
					type = "rect",
					values = {
						clip_amount = 44,
						clip_amount_y = 44,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/item_info_upper_dynamic",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "bottom-left_copy",
					label = "Bottom-left",
					offset = {
						-168,
						-76,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							105,
							40,
						},
					},
					type = "rect",
					values = {
						clip_amount = 91,
						clip_amount_y = 87,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/item_info_lower_dynamic",
						rotation = 90,
						uv = "flip_xy",
					},
				},
				{
					id = "top_2",
					label = "Top",
					offset = {
						-103,
						-211,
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
							35,
						},
					},
					type = "rect",
					values = {
						clip_amount = 15,
						clip_amount_y = 100,
						clip_mode = "clip_center",
						material = "content/ui/materials/frames/item_info_upper",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "top-right",
					label = "Top-right",
					offset = {
						-76,
						-179,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							111,
							45,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/item_info_upper_dynamic",
						rotation = 90,
						uv = "flip_y",
					},
				},
				{
					id = "top-right_shadow",
					label = "Top-right Shadow",
					offset = {
						-53,
						-163,
					},
					style = {
						color = {
							235,
							255,
							255,
							255,
						},
						size = {
							103,
							5,
						},
					},
					type = "rect",
					values = {
						clip_amount = 10,
						clip_amount_y = 9,
						clip_mode = "clip_bottom_right",
						material = "content/ui/materials/frames/item_info_lower_dynamic",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "top-right_highlight",
					label = "Top-right Highlight",
					offset = {
						-42,
						-189,
					},
					style = {
						color = {
							232,
							255,
							255,
							255,
						},
						size = {
							52,
							7,
						},
					},
					type = "rect",
					values = {
						clip_amount = 41,
						clip_amount_y = 16,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/item_info_upper_dynamic",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "top-left",
					label = "Top-left",
					offset = {
						-174,
						-178,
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
							43,
						},
					},
					type = "rect",
					values = {
						clip_amount = 100,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/item_info_upper_dynamic",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "------------------------------------------------------------------",
					label = "------------------------------------------------------------------",
					offset = {
						-135,
						-203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							10,
							10,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/arrow_01",
					},
				},
				{
					callbacks = {
						value = {
							visible = {
								body = "visible = block.state.mode == 2\
",
								kind = "code",
							},
						},
					},
					id = "plate_copy",
					label = "Plate",
					offset = {
						-117,
						-21,
					},
					style = {
						color = {
							255,
							228,
							228,
							228,
						},
						size = {
							95,
							48,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
							visible = {
								body = "visible = block.state.mode == 2\
",
								kind = "code",
							},
						},
					},
					id = "thermal",
					label = "Thermal",
					offset = {
						-109,
						-9,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							18,
							26,
						},
					},
					type = "rect",
					values = {
						clip_amount = 70,
						clip_amount_y = 100,
						clip_mode = "clip_center",
						material = "content/ui/materials/icons/weapons/actions/vent",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
							segment_visible = {
								kind = "fixed",
							},
							text = {
								field = "equipment.ranged_overheat_percent",
								kind = "source",
								source = "player_1",
							},
							visible = {
								body = "visible = block.state.mode == 2\
",
								kind = "code",
							},
						},
					},
					id = "overheat",
					label = "Overheat",
					offset = {
						-91,
						-16,
					},
					style = {
						align = "center_left",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 27,
						font_type = "mono_tide_medium",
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
								body = "color = block.state.get_color(100)\
",
								kind = "code",
							},
							visible = {
								body = "visible = block.state.mode == 2\
",
								kind = "code",
							},
						},
					},
					id = "glow",
					label = "Glow",
					offset = {
						-129,
						-16,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							119,
							48,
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
							visible = {
								body = "visible = block.state.mode == 2\
",
								kind = "code",
							},
						},
					},
					id = "frame",
					label = "Frame",
					offset = {
						-117,
						-31,
					},
					style = {
						color = {
							255,
							154,
							154,
							154,
						},
						size = {
							95,
							34,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_upper",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2",
					label = "------------------------------------------------------------------",
					offset = {
						-135,
						-203,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							10,
							10,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/arrow_01",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(40)\
",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "faint_glow",
					label = "Faint glow",
					offset = {
						-138,
						-221,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							134,
							231,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_large",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "rect_1",
					offset = {
						-94,
						-178,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							47,
							146,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_medium",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "rect_4",
					offset = {
						-95,
						-179,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							49,
							148,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/plain_thin_line",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "rect_2",
					offset = {
						-96,
						-180,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							52,
							150,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_lines",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
							current = {
								body = "current = block.state.get_current()",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_segments()",
								kind = "code",
							},
							segments = {
								body = "segments = block.state.get_segments()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "progress_bar_1",
					offset = {
						-89,
						-172,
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
							0,
							57,
							169,
							57,
						},
						orientation = "bottom_top",
						segment_gap = 3,
						segments = 14,
						size = {
							37,
							134,
						},
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 14,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
							current = {
								body = "current = block.state.get_current()",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_segments()",
								kind = "code",
							},
							segments = {
								kind = "fixed",
							},
						},
					},
					group = 1,
					id = "progress_bar_1_copy",
					offset = {
						-89,
						-173,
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
						fill_material = "content/ui/materials/backgrounds/scanner/scanner_lines",
						fill_shadow_color = {
							0,
							0,
							0,
							0,
						},
						orientation = "bottom_top",
						segment_gap = 3,
						segments = 1,
						size = {
							37,
							134,
						},
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 14,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "inner_glow",
					label = "Inner glow",
					offset = {
						-91,
						-175,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							41,
							140,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(200)\
",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "outer_glow",
					label = "Outer glow",
					offset = {
						-101,
						-186,
					},
					style = {
						color = {
							255,
							120,
							220,
							255,
						},
						size = {
							61,
							161,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_heavy",
					},
				},
			},
			offset = {
				287,
				475,
			},
			rate_cap = "data",
			save_name = "equipment_meter_overheat_arbites_shield",
			scale_anchor = "origin",
			screen_anchor = "right",
			script = {
				body = "setup ({\
    green = { 255, 70, 255, 70 },\
    yellow = { 255, 200, 200, 40 },\
    orange = { 255, 255, 100, 40 }, \
    red = { 255, 255, 40, 40 },\
    \
    mode = 2,\
\
    shield_conditions = function()\
        local conditions = false\
        if my.equipment.melee_is_equipped then\
            if not my.state.blocking or sources.actions.special.since_pressed<2 then\
               conditions = true\
            end\
        end\
        return conditions\
    end,\
    \
    set_mode = function()\
        if my.equipment.melee_id==\"powermaul_shield_p1_m1\" then\
            block.state.mode = 1\
        else\
            block.state.mode = 2\
        end\
    end,\
    \
    get_visible = function()\
        local visible = false\
        block.state.set_mode()\
        if block.state.mode == 1 and block.state.shield_conditions() then\
            visible = true\
        elseif my.equipment.ranged_overheat_percent>0 then\
            visible = true\
        end\
        return visible\
    end,\
    \
    get_segments = function()\
        if block.state.mode == 1 then\
            return 14\
        else\
            return 10\
        end\
    end,\
    \
    get_current = function()\
        local current = 0\
        if block.state.mode == 1 then\
            current = my.equipment.progress_percent_to_melee_special_charges\
        elseif block.state.mode == 2 then\
            current = my.equipment.ranged_overheat_percent\
        end\
        return math.floor(current/(100/block.state.get_segments()))\
    end, \
    \
    -- copy_color = function(color)\
    --     local new = {}\
    --     new[1] = color[1]\
    --     new[2] = color[2]\
    --     new[3] = color[3]\
    --     new[4] = color[4]\
    --     return new\
    -- end,\
    \
    get_shield_color = function()\
        if my.equipment.melee_special_charges >= my.equipment.melee_special_charges_max/2 then\
            return block.state.green\
        else\
            return block.state.red\
        end\
    end,\
    \
    get_overheat_color = function()\
        if my.equipment.ranged_overheat_percent>=85 then\
            return block.state.red\
        elseif my.equipment.ranged_overheat_percent>=65 then\
            return block.state.orange\
        elseif my.equipment.ranged_overheat_percent>=25 then\
            return block.state.yellow\
        else\
            return block.state.green\
        end\
    end,\
        \
    get_color = function(alpha)\
        local template\
        local color\
        if block.state.mode==1 then\
            template = block.state.get_shield_color()\
        elseif block.state.mode==2 then\
            template = block.state.get_overheat_color()\
        end\
        color = workspace.copy_color(template)\
        if alpha then\
            color[1] = alpha\
        end\
        return color\
    end,\
})\
",
			},
			transition = {
				fade_in = 0.25,
				fade_out = 0.25,
			},
			version = 8,
			visible = {
				body = "visible = block.state.get_visible()",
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
			label = "Blocking",
			library_label = "Blocking",
			localizations = {},
			member_id = "Blocking",
			name = "Blocking",
			nodes = {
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
												0,
												42,
												231,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.dodges_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "number",
								},
							},
						},
					},
					id = "rect_1_copy",
					label = "Dodge Icon Right",
					offset = {
						70,
						-87,
					},
					style = {
						color = {
							255,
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
						material = "content/ui/materials/icons/generic/animated/arrows_right",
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
										field = "status.dodges_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									scale = "number",
								},
							},
							text = {
								field = "status.dodges_clamped",
								kind = "source",
								source = "player_1",
							},
							text3 = {
								field = "status.dodges_max",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "text_1",
					label = "Number of dodges",
					offset = {
						20,
						-91,
					},
					style = {
						font_size = 31,
						shadow = true,
						size = {
							68,
							32,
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
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.dodges_clamped",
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
												0,
												42,
												231,
											},
											pct = 0,
										},
									},
									max = {
										field = "status.dodges_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "number",
								},
							},
						},
					},
					id = "rect_1_copy_copy",
					label = "Dodge Icon Left",
					offset = {
						-10,
						-87,
					},
					style = {
						color = {
							255,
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
						material = "content/ui/materials/icons/generic/animated/arrows_right",
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.stamina_percent",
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
											pct = 75,
										},
										{
											color = {
												146,
												0,
												0,
												0,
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
						},
					},
					group = 1,
					id = "durability_right_2",
					label = "Durability Right 2",
					offset = {
						84,
						-137,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							40,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/weapons/actions/defence",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.stamina_percent",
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
												146,
												0,
												0,
												0,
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
						},
					},
					group = 1,
					id = "durability_right_1_x0",
					label = "Durability Right 1 (X=0)",
					offset = {
						44,
						-137,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							40,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/weapons/actions/defence",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.stamina_percent",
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
											pct = 25,
										},
										{
											color = {
												146,
												0,
												0,
												0,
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
						},
					},
					group = 1,
					id = "durability_left_1",
					label = "Durability Left 1",
					offset = {
						4,
						-137,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							40,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/weapons/actions/defence",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "status.stamina_percent",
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
												146,
												0,
												0,
												0,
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
						},
					},
					group = 1,
					id = "durability_left_2",
					label = "Durability Left 2",
					offset = {
						-36,
						-137,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							40,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/weapons/actions/defence",
					},
				},
			},
			offset = {
				-44,
				-46,
			},
			rate_cap = "data",
			save_name = "blocking",
			screen_anchor = "right",
			transition = {
				fade_in = 0.34999999999999998,
				fade_out = 0.34999999999999998,
				linger = 0.75,
			},
			version = 8,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "state.blocking",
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
			label = "Peril",
			library_label = "Peril",
			localizations = {},
			member_id = "peril",
			name = "peril",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									behaviour = "gradient",
									current = {
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												46,
												255,
												255,
												255,
											},
											pct = 0,
										},
										{
											color = {
												114,
												255,
												205,
												120,
											},
											pct = 50,
										},
										{
											color = {
												173,
												255,
												109,
												0,
											},
											pct = 75,
										},
										{
											color = {
												255,
												244,
												0,
												252,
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
					id = "glow_copy",
					label = "Glow",
					offset = {
						-335,
						-99,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							238,
							238,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						opacity = 0.69999999999999996,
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
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												0,
												255,
												255,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
						},
					},
					id = "warp_lines_1",
					label = "Warp Lines 1",
					offset = {
						-387,
						-106,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							359,
							240,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/effects/crafting_recipe_background",
						opacity = 0.59999999999999998,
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
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												90,
												255,
												255,
												255,
											},
											pct = 0,
										},
										{
											color = {
												175,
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
												109,
												0,
											},
											pct = 75,
										},
										{
											color = {
												255,
												244,
												0,
												252,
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
					id = "motive_force",
					label = "Motive Force",
					offset = {
						-304,
						-77,
					},
					style = {
						color = {
							220,
							243,
							251,
							255,
						},
						size = {
							190,
							190,
						},
					},
					type = "rect",
					update_rate = "data",
					values = {
						material = "content/ui/materials/effects/end_of_round/reward_background",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
						},
					},
					id = "rect_1",
					offset = {
						-240,
						-12,
					},
					style = {
						color = {
							135,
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
						material = "content/ui/materials/masks/gradient_radial_invert",
						opacity = 0.90000000000000002,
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
										field = "status.peril_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												0,
												255,
												255,
												255,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												255,
												255,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy",
					offset = {
						-248,
						-24,
					},
					style = {
						color = {
							190,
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
					update_rate = "data",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
						opacity = 0.69999999999999996,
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
										field = "status.peril_percent",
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
												186,
												10,
												192,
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
								body = "text = math.floor(player_1.status.peril_percent)",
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
					id = "percent",
					label = "Percent",
					offset = {
						-267,
						-1,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 20,
						font_type = "machine_medium",
						segment_order = {
							1,
						},
						shadow = true,
						size = {
							118,
							39,
						},
						suffix = "%",
					},
					type = "text",
					update_rate = "data",
					values = {
						mode = "fixed",
						text = "100",
						value_mode = "chain",
					},
				},
			},
			offset = {
				-89.942397435892161,
				182.05760256410781,
			},
			rate_cap = "data",
			save_name = "peril__overheat",
			scale = {
				body = "scale = (1+player_1.status.peril_percent*0.008)",
				kind = "code",
				value = 1,
			},
			scale_anchor = "center",
			screen_anchor = "right",
			shift = {
				body = "state.shift = anim.shake(((my.status.peril_percent / 100) - 0.5) * 5, state.shift or {})\
state.shift = state.shift \
shift = state.shift",
				kind = "code",
			},
			version = 8,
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
			label = "Reload",
			localizations = {},
			member_id = "single_shot_reload",
			name = "reload",
			nodes = {
				{
					callbacks = {
						value = {
							current = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_mag_remaining",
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
					group = 2,
					id = "filler_right",
					label = "Filler Right",
					offset = {
						1,
						-45,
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
						fill_texture = "square",
						orientation = "semicircle_right_reversed",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = -2,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							50,
							95,
						},
						thickness = 0.035000000000000003,
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 1,
						max = 1,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								kind = "fixed",
							},
							max = {
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_mag_remaining",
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
					group = 2,
					id = "filler_left",
					label = "Filler Left",
					offset = {
						-51,
						-45,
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
						orientation = "semicircle_left",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = 2,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							50,
							95,
						},
						thickness = 0.035000000000000003,
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 1,
						max = 1,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								body = "\
current = block.state.get_full_current()-block.state.get_full_max()/2",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_full_max()/2",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_mag_remaining",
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
					group = 1,
					id = "full_right",
					label = "Full Right",
					offset = {
						1,
						-45,
					},
					style = {
						bg_color = {
							0,
							211,
							221,
							210,
						},
						color = {
							255,
							215,
							0,
							0,
						},
						fill_texture = "square",
						orientation = "semicircle_right",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = -2,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							50,
							95,
						},
						thickness = 0.035000000000000003,
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 50,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								body = "local total_current = 0\
\
current = block.state.get_full_current()",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_full_max()/2\
\
",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_mag_remaining",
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
					group = 1,
					id = "full_left",
					label = "Full Left",
					offset = {
						-51,
						-45,
					},
					style = {
						bg_color = {
							0,
							211,
							221,
							210,
						},
						color = {
							255,
							215,
							0,
							0,
						},
						orientation = "semicircle_left_reversed",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = 2,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							50,
							95,
						},
						thickness = 0.035000000000000003,
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 50,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_mag_remaining",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												193,
												27,
												27,
											},
											pct = 0,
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
												228,
												182,
												84,
											},
											pct = 26,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 51,
										},
									},
									max = {
										field = "equipment.ammo_mag_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									mirror = false,
									payload = "color",
									scale = "percent",
								},
							},
							current = {
								body = "current = block.state.get_single_current()\
",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_single_max()",
								kind = "code",
							},
							visible = {
								body = "visible = my.equipment.ammo_mag_remaining>0",
								kind = "code",
							},
						},
					},
					group = 3,
					id = "single_round_right",
					label = "Single Round Right",
					offset = {
						1,
						-46,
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
						fill_texture = "square",
						orientation = "semicircle_right_reversed",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = -2,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							50,
							95,
						},
						thickness = 0.035000000000000003,
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 50,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_mag_remaining",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												193,
												27,
												27,
											},
											pct = 0,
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
												228,
												182,
												84,
											},
											pct = 26,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 51,
										},
									},
									max = {
										field = "equipment.ammo_mag_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									mirror = false,
									payload = "color",
									scale = "percent",
								},
							},
							current = {
								body = "current = block.state.get_single_current()-50",
								kind = "code",
							},
							max = {
								body = "max = block.state.get_single_max()",
								kind = "code",
							},
							visible = {
								body = "visible = my.equipment.ammo_mag_remaining>0",
								kind = "code",
							},
						},
					},
					group = 3,
					id = "single_round_left",
					label = "Single Round Left",
					offset = {
						-51,
						-46,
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
						orientation = "semicircle_left",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = 2,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							50,
							95,
						},
						thickness = 0.035000000000000003,
					},
					type = "progress_bar",
					update_rate = "data",
					values = {
						current = 60,
						max = 50,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_mag_remaining",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												193,
												27,
												27,
											},
											pct = 0,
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
												228,
												182,
												84,
											},
											pct = 26,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 51,
										},
									},
									max = {
										field = "equipment.ammo_mag_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "percent",
								},
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.is_reloading",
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
					id = "ammo_icon",
					label = "Ammo Icon",
					offset = {
						-38,
						-37,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							76,
							76,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/communication_wheel/icons/ammo",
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
												field = "equipment.ammo_mag_remaining",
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
					id = "cross_shadow",
					label = "Cross Shadow",
					offset = {
						-42,
						-41,
					},
					style = {
						color = {
							116,
							255,
							255,
							255,
						},
						size = {
							87,
							87,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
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
												field = "equipment.ammo_mag_remaining",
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
					id = "cross",
					label = "Cross",
					offset = {
						-27,
						-26,
					},
					style = {
						color = {
							184,
							255,
							255,
							255,
						},
						size = {
							56,
							56,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/items/salvage_middle",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_mag_remaining",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												193,
												27,
												27,
											},
											pct = 0,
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
												228,
												182,
												84,
											},
											pct = 26,
										},
										{
											color = {
												255,
												211,
												221,
												210,
											},
											pct = 51,
										},
									},
									max = {
										field = "equipment.ammo_mag_max",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "percent",
								},
							},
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
												field = "equipment.is_reloading",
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
					id = "magazine",
					label = "Magazine",
					offset = {
						-50,
						-80,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 28,
						segment_order = {
							1,
							2,
							3,
						},
						shadow = true,
						size = {
							100,
							30,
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
			},
			offset = {
				0,
				0,
			},
			rate_cap = "data",
			scale_anchor = "origin",
			screen_anchor = "right",
			script = {
				body = "\
setup({\
    \
    get_single_current = function()\
        return my.equipment.progress_percent_to_full_reload\
    end,\
    \
    get_single_max = function()\
        return 50\
    end,\
\
    single_reload = function()\
        local weapon = my.equipment.ranged_id\
        if string.find(weapon, \"shotgun\") or string.find(weapon, \"stubrevolver\") then\
            return true\
        else\
            return false\
        end\
    end,\
    \
    -- Smallest and largest reload time left between reload start and reload finish\
    smallest = nil,\
    largest = nil,\
    \
    reloading = false, -- Is there a reload (active or interrupted) going on?\
    \
    -- Get the current uninterrupted reload time left (for progress bar Current value)\
    get_full_current = function()\
        local current\
        if block.state.smallest==nil then\
            if my.equipment.reload_total_time>0 then\
                block.state.smallest = my.equipment.reload_total_time -- Record total reload time at start of reload\
            end\
        elseif block.state.smallest>my.equipment.reload_total_time and my.equipment.reload_total_time>0 then\
            block.state.smallest = my.equipment.reload_total_time -- Record new smallest reload time\
        end\
        if my.equipment.reload_time_remaining_seconds>0 then -- If reload is actively ongoing, return remaining uninterrupted reload time\
            current = my.equipment.reload_time_remaining_seconds\
        elseif block.state.smallest~=nil then\
            current = block.state.smallest -- If reload is interrupted, return recorded total reload time\
        else\
            current = 0 -- If smallest is not yet recorded, return 0\
        end\
        return current\
    end,\
    \
    -- Get the total uninterrupted reload time (for progess bar Max value)\
    get_full_max = function()\
        local max\
        if block.state.largest==nil then -- Record total reload time at start of reload\
            -- if my.equipment.reload_time_remaining_seconds>0 then\
            --     block.state.largest = my.equipment.reload_time_remaining_seconds\
            if my.equipment.reload_total_time>0 then\
                block.state.largest = my.equipment.reload_total_time\
            end\
        end\
        if block.state.largest~=nil then\
            max = block.state.largest -- Return recorded total reload time\
        else\
            max = 0\
        end\
        return max\
    end,\
\
    -- Call this by a process monitoring reload state to signal the start or end of a reload. \
    -- Discard recorded reload times between reloads\
    toggle_reloading = function(r)\
        if not block.state.reloading == r then\
            block.state.reloading = r\
            block.state.smallest = nil\
            block.state.largest = nil\
        end\
    end,\
    \
    -- get_reload_states = get_mod(\"grimpunk_hud\").get_reload_states,\
    \
    -- get_remaining = function()\
    --     local player_unit = unit_from_player_slot(1)\
    --     local max_time, remaining_time = block.state.get_reload_states(player_unit)\
    --     return remaining_time\
    -- end,\
    \
    -- get_max_time = function()\
    --     local player_unit = unit_from_player_slot(1)\
    --     local max_time, remaining_time = block.state.get_reload_states(player_unit)\
    --     return max_time\
    -- end,\
    \
})\
\
block.state.toggle_reloading(my.equipment.ammo_mag_remaining==0)\
",
			},
			variables = {
				{
					binding = {
						kind = "fixed",
						value = "",
					},
					id = "variable_1",
					type = "enum",
				},
			},
			version = 8,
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
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Experimental Reload",
			localizations = {},
			member_id = "experimental_reload",
			name = "experimental_reload",
			nodes = {
				{
					callbacks = {
						value = {
							text = {
								body = "text = \
    \"remaining_seconds: \" ..my.equipment.reload_time_remaining_seconds \
    ..\", reload_total_time: \" ..my.equipment.reload_total_time\
    \
    \
    \
",
								kind = "code",
							},
						},
					},
					id = "test_output",
					label = "(Test output)",
					offset = {
						-288,
						-493,
					},
					style = {
						shadow = true,
						size = {
							234,
							333,
						},
						visible = false,
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
					},
				},
			},
			offset = {
				0,
				0,
			},
			scale_anchor = "origin",
			screen_anchor = "right",
			script = {
				body = "-- setup ({\
    \
--     local WeaponTemplates = require(\"scripts/settings/equipment/weapon_templates/weapon_templates\"),\
--     local ReloadStates = require(\"scripts/extension_systems/weapon/utilities/reload_states\"),\
    \
--     local get_reload_states = function()\
        \
--     end,\
-- })",
			},
			version = 8,
			visible = {
				kind = "conditions",
				on = false,
			},
		},
	},
	kind = "folder",
	label = "Popups",
	mod_version = 14,
	summary = "Independent elements showing up on the screen in different situations and weapon states. Contains:\
Reload, Psyker peril, Stamina and Dodge count when blocking, Active stimm, Equipment meter (visual reflection of meters on Arbites shield or Plasmagun), Charge pendant (melee available special charges)",
	variables = {
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					193,
					27,
					27,
				},
			},
			id = "red",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					206,
					107,
					64,
				},
			},
			id = "orange",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					228,
					182,
					84,
				},
			},
			id = "yellow",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					211,
					221,
					210,
				},
			},
			id = "white",
			type = "color",
		},
	},
}