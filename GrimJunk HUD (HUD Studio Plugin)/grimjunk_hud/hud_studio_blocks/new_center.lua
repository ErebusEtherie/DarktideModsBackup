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
			label = "Low Junk",
			library_label = "Low Junk",
			localizations = {},
			member_id = "visual_junk",
			name = "low_junk",
			nodes = {
				{
					id = "crit_extender",
					label = "Crit Extender",
					offset = {
						305,
						-35,
					},
					style = {
						color = {
							255,
							144,
							144,
							144,
						},
						size = {
							114,
							74,
						},
					},
					type = "rect",
					values = {
						clip_amount = 37,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						opacity = 1,
						rotation = 0,
						uv = "flip_y",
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
					id = "bottom_center_bar",
					label = "Bottom Center Bar",
					offset = {
						302,
						-24,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							79,
							32,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "bottom_right_cog",
					label = "Bottom Right Cog",
					offset = {
						383,
						-154,
					},
					style = {
						color = {
							255,
							171,
							158,
							146,
						},
						size = {
							76,
							127,
						},
					},
					type = "rect",
					values = {
						clip_amount = 60,
						clip_amount_y = 81,
						clip_mode = "clip_top_left",
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "bottom_left_cog",
					label = "Bottom Left Cog",
					offset = {
						271,
						-100,
					},
					style = {
						color = {
							255,
							228,
							219,
							211,
						},
						size = {
							44,
							80,
						},
					},
					type = "rect",
					values = {
						clip_amount = 34,
						clip_amount_y = 49,
						clip_mode = "clip_top_left",
						material = "content/ui/materials/frames/screen/mission_board_01_lower",
						opacity = 1,
						rotation = 0,
						uv = "flip_x",
					},
				},
				{
					id = "bottom_right_curve_keep_in_case",
					label = "Bottom Right Curve (keep in case)",
					offset = {
						343,
						-56,
					},
					style = {
						color = {
							255,
							222,
							210,
							199,
						},
						size = {
							81,
							82,
						},
					},
					type = "rect",
					values = {
						clip_amount = 21,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						uv = "flip_y",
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
												field = "talents.zealot_resist_death.equipped",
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
					id = "bottom_left_curve",
					label = "Bottom Left Curve",
					offset = {
						263,
						-56,
					},
					style = {
						color = {
							255,
							222,
							210,
							199,
						},
						size = {
							118,
							82,
						},
					},
					type = "rect",
					values = {
						clip_amount = 31,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						opacity = 1,
						uv = "flip_y",
					},
				},
				{
					id = "top_right_cap",
					label = "Top Right Cap",
					offset = {
						492,
						-217,
					},
					style = {
						color = {
							255,
							140,
							126,
							121,
						},
						size = {
							21,
							36,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/heavy/frame_top",
					},
				},
				{
					id = "top_left_cap",
					label = "Top Left Cap",
					offset = {
						171,
						-218,
					},
					style = {
						color = {
							255,
							140,
							126,
							121,
						},
						size = {
							21,
							37,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/heavy/frame_top",
						uv = "flip_x",
					},
				},
				{
					id = "top_right_bar",
					label = "Top Right Bar",
					offset = {
						355,
						-250,
					},
					style = {
						color = {
							255,
							210,
							197,
							190,
						},
						size = {
							143,
							135,
						},
					},
					type = "rect",
					values = {
						clip_amount = 42,
						clip_mode = "clip_right",
						material = "content/ui/textures/frames/horde/horde_buff_family_right",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "top_left_bar",
					label = "Top Left Bar",
					offset = {
						186,
						-250,
					},
					style = {
						color = {
							255,
							210,
							197,
							190,
						},
						size = {
							143,
							135,
						},
					},
					type = "rect",
					values = {
						clip_amount = 42,
						clip_mode = "clip_left",
						material = "content/ui/textures/frames/horde/horde_buff_family_left",
						opacity = 1,
						rotation = 0,
					},
				},
			},
			offset = {
				-343,
				408,
			},
			save_name = "low_junk",
			scale_anchor = "origin",
			version = 8,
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
			label = "Crit Chance",
			localizations = {},
			member_id = "crit_chance_2",
			name = "crit_chance",
			nodes = {
				{
					id = "bottom_right_junk_copy",
					label = "Bottom Right Junk",
					offset = {
						188,
						55,
					},
					style = {
						color = {
							255,
							204,
							204,
							204,
						},
						size = {
							63,
							64,
						},
					},
					type = "rect",
					values = {
						clip_amount = 21,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = -22,
						uv = "flip_y",
					},
				},
				{
					id = "rect_2",
					offset = {
						199,
						51,
					},
					style = {
						color = {
							255,
							97,
							97,
							97,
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
					id = "rect_1",
					offset = {
						179,
						32,
					},
					style = {
						color = {
							255,
							179,
							150,
							123,
						},
						size = {
							81,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
					},
				},
				{
					id = "rect_3",
					offset = {
						198,
						51,
					},
					style = {
						color = {
							255,
							217,
							126,
							53,
						},
						size = {
							43,
							43,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/system/settings/dropdown/icon_crosshair_assault",
						opacity = 0.90000000000000002,
					},
				},
				{
					id = "rect_2_copy_2",
					offset = {
						200,
						53,
					},
					style = {
						color = {
							255,
							217,
							126,
							53,
						},
						size = {
							39,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.65000000000000002,
					},
				},
				{
					id = "rect_2_copy",
					offset = {
						206,
						59,
					},
					style = {
						color = {
							255,
							97,
							97,
							97,
						},
						size = {
							28,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
					},
				},
				{
					id = "rect_2_copy_copy_2",
					offset = {
						199,
						53,
					},
					style = {
						color = {
							255,
							235,
							124,
							35,
						},
						size = {
							41,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 0.29999999999999999,
					},
				},
				{
					id = "rect_2_copy_copy_2_copy",
					offset = {
						199,
						53,
					},
					style = {
						color = {
							255,
							235,
							124,
							35,
						},
						size = {
							41,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 0.20000000000000001,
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
						},
					},
					id = "text_1",
					offset = {
						207,
						61,
					},
					style = {
						align = "center_center",
						color = {
							255,
							217,
							126,
							53,
						},
						font_size = 18,
						shadow = true,
						shrink_to_fit = true,
						size = {
							27,
							23,
						},
						suffix = "%",
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						value_mode = "chain",
					},
				},
				{
					id = "lense_copy_copy",
					label = "Lense",
					offset = {
						183,
						35,
					},
					style = {
						color = {
							171,
							255,
							255,
							255,
						},
						size = {
							73,
							73,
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
				-143,
				332,
			},
			scale_anchor = "origin",
			version = 8,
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
			label = "Until Death",
			library_label = "Until Death",
			localizations = {},
			member_id = "until_death_2",
			name = "until_death",
			nodes = {
				{
					id = "extender",
					label = "Extender",
					offset = {
						-272,
						-58,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							118,
							82,
						},
					},
					type = "rect",
					values = {
						clip_amount = 31,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						opacity = 1,
						rotation = 32,
						uv = "flip_y",
					},
				},
				{
					id = "bottom_right_junk",
					label = "Bottom Right Junk",
					offset = {
						-298,
						-8,
					},
					style = {
						color = {
							255,
							204,
							204,
							204,
						},
						size = {
							81,
							82,
						},
					},
					type = "rect",
					values = {
						clip_amount = 21,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						uv = "flip_y",
					},
				},
				{
					id = "bottom_left_junk",
					label = "Bottom Left Junk",
					offset = {
						-318,
						-8,
					},
					style = {
						color = {
							255,
							204,
							204,
							204,
						},
						size = {
							55,
							82,
						},
					},
					type = "rect",
					values = {
						clip_amount = 14,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						opacity = 1,
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					id = "background",
					label = "Background",
					offset = {
						-294,
						-10,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							55,
							55,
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
							material = {
								field = "talents.zealot_resist_death.icon",
								kind = "source",
								options = {
									ramp = "fire_ramp_02",
								},
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.is_active",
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
					id = "icon_no_progression",
					label = "Icon (no progression)",
					offset = {
						-292,
						-7,
					},
					style = {
						color = {
							255,
							124,
							0,
							0,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
						rotation = 0,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_2_copy_copy_copy_2",
					label = "Screen",
					offset = {
						-292,
						-7,
					},
					style = {
						color = {
							58,
							255,
							171,
							38,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
						rotation = 0,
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "screen_2_copy_copy_copy_2_copy_copy",
					label = "Screen",
					offset = {
						-292,
						-7,
					},
					style = {
						color = {
							255,
							124,
							28,
							0,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
						rotation = 0,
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
												field = "talents.keystone_2.cooldown_seconds",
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
					id = "timer_bg",
					label = "Timer BG",
					offset = {
						-290,
						-2,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							45,
							45,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
						opacity = 0.55000000000000004,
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
								field = "talents.keystone_2.cooldown_seconds",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.keystone_2.cooldown_seconds",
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
					id = "cooldown_time",
					label = "Cooldown Time",
					offset = {
						-291,
						11,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 18,
						font_type = "mono_tide_bold",
						shadow = true,
						shadow_mode = "engine",
						shrink_to_fit = true,
						size = {
							41,
							22,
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
					id = "lense_copy",
					label = "Lense",
					offset = {
						-315,
						-31,
					},
					style = {
						color = {
							171,
							255,
							255,
							255,
						},
						size = {
							95,
							95,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 41,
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
					id = "frame_fitting",
					label = "Frame Fitting",
					offset = {
						-324,
						-38,
					},
					style = {
						color = {
							255,
							223,
							190,
							157,
						},
						size = {
							112,
							57,
						},
					},
					type = "rect",
					values = {
						clip_amount = 100,
						clip_amount_y = 50,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "frame_copy",
					label = "Frame",
					offset = {
						-317,
						-32,
					},
					style = {
						color = {
							255,
							213,
							166,
							122,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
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
										field = "talents.zealot_resist_death.is_active",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												255,
												255,
												0,
												0,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												167,
												0,
											},
											pct = 1,
										},
										{
											color = {
												255,
												255,
												167,
												0,
											},
											pct = 0,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "boolean",
								},
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.is_on_cooldown",
												kind = "source",
												source = "player_1",
											},
											op = "false",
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
					id = "circle_2_2_2",
					label = "Circle",
					offset = {
						-297,
						-12,
					},
					style = {
						color = {
							255,
							255,
							181,
							81,
						},
						size = {
							60,
							61,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_highlight",
						opacity = 1,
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
										field = "talents.zealot_resist_death.is_active",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												255,
												255,
												0,
												0,
											},
											pct = 0,
										},
										{
											color = {
												255,
												255,
												167,
												0,
											},
											pct = 1,
										},
										{
											color = {
												255,
												255,
												167,
												0,
											},
											pct = 0,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "boolean",
								},
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.is_on_cooldown",
												kind = "source",
												source = "player_1",
											},
											op = "false",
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
					id = "circle_2_copy_2_2",
					label = "Circle",
					offset = {
						-295,
						-11,
					},
					style = {
						color = {
							255,
							255,
							181,
							81,
						},
						size = {
							56,
							58,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.80000000000000004,
						rotation = 45,
					},
				},
				{
					id = "purity_seal",
					label = "Purity Seal",
					offset = {
						-280,
						37,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							24,
							62,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_01",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy_copy_copy_copy_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-20,
						-137,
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
								kind = "fixed",
							},
							opacity = {
								body = "opacity = block.state.flashing()*0.8",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.is_active",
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
					id = "warning_light",
					label = "Warning Light",
					offset = {
						-330,
						-50,
					},
					style = {
						color = {
							255,
							255,
							50,
							50,
						},
						size = {
							130,
							130,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						opacity = 0.80000000000000004,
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "in_mortem_dropshad",
					label = "In Mortem Dropshad",
					offset = {
						-290,
						-8,
					},
					style = {
						align = "center_center",
						color = {
							255,
							0,
							0,
							0,
						},
						font_size = 13,
						font_type = "itc_novarese_bold",
						size = {
							52,
							51,
						},
					},
					type = "text",
					values = {
						text = "In mortem servī!",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "in_mortem",
					label = "In Mortem",
					offset = {
						-292,
						-10,
					},
					style = {
						align = "center_center",
						color = {
							255,
							255,
							255,
							255,
						},
						font_size = 13,
						font_type = "itc_novarese_bold",
						size = {
							52,
							51,
						},
					},
					type = "text",
					values = {
						text = "In mortem servī!",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy_copy_copy_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-20,
						-137,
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
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy_copy_4",
					label = "Popup Frame",
					offset = {
						-314,
						-1166,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							276,
							684,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
						opacity = 0.65000000000000002,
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy",
					label = "Popup Frame",
					offset = {
						-550,
						-846,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							727,
							231,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
						opacity = 0.65000000000000002,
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy_copy",
					label = "Popup Frame",
					offset = {
						-318,
						-704,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							291,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy_copy_2",
					label = "Popup Frame",
					offset = {
						-318,
						-994,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							291,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy_copy_2_2",
					label = "Popup Frame",
					offset = {
						-173,
						-784,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							291,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy_copy_3",
					label = "Popup Frame",
					offset = {
						-464,
						-784,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							291,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
						rotation = 0,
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame_2_copy_copy_copy",
					label = "Popup Frame",
					offset = {
						-336,
						-878,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							327,
							173,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
						opacity = 0.59999999999999998,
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "divider",
					label = "Divider",
					offset = {
						-316,
						-726,
					},
					style = {
						color = {
							255,
							255,
							228,
							209,
						},
						size = {
							286,
							27,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_center_01",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "in_mortem_drophad",
					label = "In mortem Drophad",
					offset = {
						-345,
						-783,
					},
					style = {
						align = "center_center",
						color = {
							255,
							0,
							0,
							0,
						},
						font_size = 32,
						font_type = "itc_novarese_bold",
						size = {
							357,
							96,
						},
					},
					type = "text",
					values = {
						text = "In mortem servī!",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "in_mortem_copy_copy_copy",
					label = "In mortem",
					offset = {
						-347,
						-785,
					},
					style = {
						align = "center_center",
						color = {
							255,
							255,
							228,
							209,
						},
						font_size = 32,
						font_type = "itc_novarese_bold",
						size = {
							357,
							96,
						},
					},
					type = "text",
					values = {
						opacity = 1,
						text = "In mortem servī!",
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
												field = "talents.zealot_resist_death.is_active",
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
					id = "frame",
					label = "Frame",
					offset = {
						-342,
						-783,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							338,
							97,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/mission_vote_top_highlight",
						opacity = 0.90000000000000002,
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "talents.zealot_resist_death.icon",
								kind = "source",
								options = {
									mask = "gradient_radial_invert",
									ramp = "fire_01",
								},
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.zealot_resist_death.is_active",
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
					id = "popup_frame",
					label = "Popup Frame",
					offset = {
						-215,
						-853,
					},
					style = {
						color = {
							255,
							194,
							210,
							193,
						},
						size = {
							85,
							85,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/zealot_2/zealot_2_base_2",
						opacity = 0.80000000000000004,
						rotation = 0,
					},
				},
			},
			offset = {
				173,
				414,
			},
			save_name = "until_death",
			scale_anchor = "origin",
			script = {
				body = "setup({\
    \
    flashing = function()\
        if true then --group_vars.hive_scum_stimm_flashing\
            return anim.osc(1, 0, 1)\
        else\
            return 1\
        end\
    end,\
\
})",
			},
			version = 8,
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
							op = "false",
							rhs = {
								kind = "fixed",
								value = "false",
							},
						},
						{
							join = "and",
							lhs = {
								field = "talents.zealot_resist_death.equipped",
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
			label = "Active Ability",
			localizations = {},
			member_id = "active_ability",
			name = "active_ability",
			nodes = {
				{
					callbacks = {
						value = {
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.active_progress_percent",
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
					id = "active_bg",
					label = "Active BG",
					offset = {
						-62,
						160,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							124,
							62,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
						uv = "flip_y",
					},
				},
				{
					callbacks = {
						value = {
							current = {
								field = "ability.active_progress_percent",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.active_progress_percent",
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
					id = "active_meter",
					label = "Active Meter",
					offset = {
						-52,
						165,
					},
					style = {
						color = {
							255,
							247,
							206,
							0,
						},
						orientation = "semicircle_top",
						outline_thickness = 0,
						rotation = -2,
						shape = "curved",
						size = {
							105,
							54,
						},
						thickness = 0.089999999999999997,
					},
					type = "progress_bar",
					values = {
						current = 100,
						max = 100,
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
												field = "ability.active_progress_percent",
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
					id = "outer_shadow_2",
					label = "Outer Shadow",
					offset = {
						-60,
						157,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							122,
							65,
						},
					},
					type = "rect",
					values = {
						clip_amount = 92,
						clip_amount_y = 46,
						clip_mode = "clip_top_center",
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_empty",
						opacity = 1,
						rotation = 0,
						uv = "flip_none",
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
												field = "ability.active_progress_percent",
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
					id = "active_ab_frame_low_z_req",
					label = "Active Ab. Frame (low Z req.)",
					offset = {
						-60,
						151,
					},
					style = {
						color = {
							255,
							255,
							227,
							201,
						},
						size = {
							120,
							157,
						},
					},
					type = "rect",
					values = {
						clip_amount = 78,
						clip_amount_y = 47,
						clip_mode = "clip_center",
						material = "content/ui/textures/frames/class_selection/frames/class_selection_frame_mid_01",
						rotation = 0,
						uv = "flip_none",
					},
				},
			},
			offset = {
				0,
				-1,
			},
			scale_anchor = "origin",
			version = 8,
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
			label = "Stamina",
			localizations = {},
			member_id = "stamina",
			name = "stamina",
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
					id = "background",
					label = "Background",
					offset = {
						66,
						-289,
					},
					style = {
						color = {
							255,
							54,
							54,
							54,
						},
						size = {
							110,
							110,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom_right",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
						rotation = -45,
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
									behaviour = "gradient",
									list = {
										{
											color = {
												255,
												220,
												58,
												58,
											},
											pct = 15,
										},
										{
											color = {
												255,
												226,
												207,
												102,
											},
											pct = 75,
										},
										{
											color = {
												255,
												244,
												255,
												243,
											},
											pct = 90,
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
					id = "progress_bar",
					label = "Progress Bar",
					offset = {
						24,
						-306,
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
						fill_fit = "reveal",
						fill_shadow_color = {
							0,
							0,
							0,
							0,
						},
						fill_texture = "square",
						orientation = "curved_bottom_left_reversed",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = 44,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							101,
							101,
						},
						thickness = 0.040000000000000001,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "outer_shadow",
					label = "Outer shadow",
					offset = {
						67,
						-289,
					},
					style = {
						color = {
							255,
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
						clip_mode = "clip_bottom_right",
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_empty",
						opacity = 1,
						rotation = -45,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "inner_shadow",
					label = "Inner shadow",
					offset = {
						79,
						-294,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							87,
							87,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 50,
						clip_mode = "clip_bottom_right",
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.40000000000000002,
						rotation = -45,
					},
				},
				{
					id = "right_greeble",
					label = "Right Greeble",
					offset = {
						174,
						-269,
					},
					style = {
						color = {
							255,
							213,
							193,
							184,
						},
						size = {
							21,
							42,
						},
					},
					type = "rect",
					values = {
						clip_amount = 36,
						clip_amount_y = 51,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						opacity = 1,
						uv = "flip_x",
					},
				},
				{
					id = "left_greeble",
					label = "Left Greeble",
					offset = {
						48,
						-270,
					},
					style = {
						color = {
							255,
							213,
							193,
							184,
						},
						size = {
							21,
							42,
						},
					},
					type = "rect",
					values = {
						clip_amount = 36,
						clip_amount_y = 51,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						opacity = 1,
						uv = "flip_none",
					},
				},
				{
					id = "right_edge",
					label = "Right Edge",
					offset = {
						162,
						-249,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							45,
							19,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = -45,
						uv = "flip_x",
					},
				},
				{
					id = "left_edge",
					label = "Left Edge",
					offset = {
						35,
						-249,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							45,
							19,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 45,
						uv = "flip_none",
					},
				},
				{
					id = "bottom_frame_copy",
					label = "Bottom Frame",
					offset = {
						-63,
						-236,
					},
					style = {
						color = {
							255,
							119,
							119,
							107,
						},
						size = {
							308,
							214,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 44,
						clip_mode = "clip_top_right",
						material = "content/ui/textures/frames/havoc_ranks/havoc_rank_1",
						rotation = 226,
						uv = "flip_none",
					},
				},
			},
			offset = {
				-123,
				528,
			},
			scale_anchor = "origin",
			version = 8,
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
			label = "Ability",
			library_label = "Ability",
			localizations = {},
			member_id = "ability_2",
			name = "ability",
			nodes = {
				{
					callbacks = {
						value = {
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "rect_1_copy_2",
					offset = {
						-29,
						-290,
					},
					style = {
						color = {
							255,
							132,
							121,
							110,
						},
						size = {
							50,
							24,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 110,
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
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "rect_1_2",
					offset = {
						-65,
						-287,
					},
					style = {
						color = {
							255,
							193,
							164,
							164,
						},
						size = {
							72,
							37,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						rotation = 47,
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
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "background_2",
					label = "Background",
					offset = {
						-60,
						-299,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							35,
							35,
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "frame_2",
					label = "Frame",
					offset = {
						-75,
						-314,
					},
					style = {
						color = {
							255,
							255,
							219,
							185,
						},
						size = {
							65,
							65,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
						rotation = 45,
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
												field = "ability.is_ready",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "frame_copy_copy_copy_copy_2_copy",
					label = "Frame",
					offset = {
						-62,
						-301,
					},
					style = {
						color = {
							255,
							194,
							0,
							0,
						},
						size = {
							39,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_empty",
						opacity = 0.59999999999999998,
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
												177,
												89,
												89,
												89,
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
											pct = 1,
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
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "counter_2",
					label = "Counter",
					offset = {
						-75,
						-291,
					},
					style = {
						align = "center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 26,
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
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.circle_glow",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.ability_flash()*0.3",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "inner_glow_2_2_2",
					label = "Inner Glow",
					offset = {
						-62,
						-299,
					},
					style = {
						color = {
							152,
							255,
							220,
							124,
						},
						size = {
							39,
							36,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.circle_glow",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.ability_flash()*0.3",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "and",
											lhs = {
												field = "ability.max_charges",
												kind = "source",
												source = "player_1",
											},
											op = ">",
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
					id = "outer_glow_2_2",
					label = "Outer Glow",
					offset = {
						-67,
						-306,
					},
					style = {
						color = {
							152,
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
						material = "content/ui/materials/frames/talents/circular_frame_glow",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy_copy_2",
					label = "------------------------------------------------------------------",
					offset = {
						169,
						-160,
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
					id = "cooldown_frame",
					label = "Cooldown Frame",
					offset = {
						-167,
						-216,
					},
					style = {
						color = {
							255,
							130,
							140,
							151,
						},
						size = {
							364,
							122,
						},
					},
					type = "rect",
					values = {
						clip_amount = 45,
						clip_amount_y = 44,
						clip_mode = "clip_top",
						material = "content/ui/textures/frames/havoc_ranks/havoc_rank_1",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					id = "rect_1",
					offset = {
						-33,
						-204,
					},
					style = {
						color = {
							255,
							209,
							196,
							185,
						},
						size = {
							103,
							32,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_left",
						material = "content/ui/textures/frames/horde/horde_buff_boon_selected",
						rotation = 90,
					},
				},
				{
					id = "right_mech_behind",
					label = "Right Mech Behind",
					offset = {
						-12,
						-232,
					},
					style = {
						color = {
							255,
							215,
							187,
							166,
						},
						size = {
							95,
							99,
						},
					},
					type = "rect",
					values = {
						clip_amount = 17,
						clip_amount_y = 82,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = -4,
						uv = "flip_xy",
					},
				},
				{
					id = "left_mech_behind",
					label = "Left Mech Behind",
					offset = {
						-51,
						-232,
					},
					style = {
						color = {
							255,
							215,
							187,
							166,
						},
						size = {
							95,
							99,
						},
					},
					type = "rect",
					values = {
						clip_amount = 17,
						clip_amount_y = 82,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = 4,
						uv = "flip_y",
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
					id = "cooldown_bg",
					label = "Cooldown BG",
					offset = {
						-48,
						-216,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							128,
							64,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								field = "ability.progress_percent_to_next_charge",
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
					id = "cooldown_progress_bar",
					label = "Cooldown Progress Bar",
					offset = {
						-39,
						-212,
					},
					style = {
						color = {
							255,
							213,
							25,
							25,
						},
						orientation = "semicircle_bottom_reversed",
						outline_thickness = 0,
						rotation = -2,
						shape = "curved",
						size = {
							110,
							55,
						},
						thickness = 0.080000000000000002,
					},
					type = "progress_bar",
					values = {
						current = 100,
						max = 100,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "cooldown_outer_shadow",
					label = "Cooldown Outer Shadow",
					offset = {
						-48,
						-216,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							128,
							64,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 46,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 1,
						rotation = 0,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "cooldown_inner_shadow",
					label = "Cooldown Inner Shadow",
					offset = {
						-33,
						-265,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							99,
							100,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 46,
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_empty",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "cooldown_divider_right",
					label = "Cooldown Divider Right",
					offset = {
						45,
						-221,
					},
					style = {
						color = {
							255,
							164,
							141,
							124,
						},
						size = {
							50,
							24,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						uv = "flip_none",
					},
				},
				{
					id = "cooldown_divider_left",
					label = "Cooldown Divider Left",
					offset = {
						-69,
						-221,
					},
					style = {
						color = {
							255,
							132,
							102,
							79,
						},
						size = {
							53,
							24,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						uv = "flip_none",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy_copy_copy_3",
					label = "------------------------------------------------------------------",
					offset = {
						169,
						-160,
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
					id = "backpanel_copy",
					label = "Backpanel",
					offset = {
						-23,
						-255,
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
							79,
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
							material = {
								field = "ability.icon",
								kind = "source",
								options = {
									fill_behaviour = "ready_only",
									mask = "hexagon",
								},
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
					id = "rect_1_copy",
					label = "Icon",
					offset = {
						-18,
						-245,
					},
					style = {
						color = {
							199,
							255,
							255,
							255,
						},
						size = {
							69,
							60,
						},
					},
					type = "rect",
					values = {},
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
												field = "ability.progress_percent_to_max_charges",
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
					id = "screen_2_copy",
					label = "Screen",
					offset = {
						-16,
						-248,
					},
					style = {
						color = {
							255,
							122,
							255,
							143,
						},
						size = {
							65,
							65,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.20000000000000001,
						rotation = 0,
					},
				},
				{
					id = "inner_icon_frame",
					label = "Inner Icon Frame",
					offset = {
						-43,
						-275,
					},
					style = {
						color = {
							255,
							255,
							219,
							185,
						},
						size = {
							119,
							119,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
					},
				},
				{
					id = "outer_icon_frame",
					label = "Outer Icon Frame",
					offset = {
						-43,
						-275,
					},
					style = {
						color = {
							255,
							198,
							157,
							135,
						},
						size = {
							119,
							119,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
					},
				},
				{
					id = "grades_2",
					label = "Grades",
					offset = {
						-16,
						-249,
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
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_background",
					},
				},
				{
					id = "grades_2_copy",
					label = "Grades",
					offset = {
						-16,
						-249,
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
							66,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_background",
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
												field = "ability.is_ready",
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
					id = "circle_2",
					label = "Circle",
					offset = {
						-22,
						-254,
					},
					style = {
						color = {
							189,
							255,
							0,
							0,
						},
						size = {
							77,
							76,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_highlight",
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
												field = "ability.is_ready",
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
					id = "circle_2_copy",
					label = "Circle",
					offset = {
						-19,
						-251,
					},
					style = {
						color = {
							255,
							157,
							0,
							0,
						},
						size = {
							71,
							70,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						rotation = 45,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.circle_glow",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.ability_flash()*0.3",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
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
					id = "inner_glow_2",
					label = "Inner Glow",
					offset = {
						-18,
						-249,
					},
					style = {
						color = {
							152,
							255,
							220,
							124,
						},
						size = {
							69,
							65,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.circle_glow",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.ability_flash()*0.3",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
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
					id = "outer_glow",
					label = "Outer Glow",
					offset = {
						-31,
						-262,
					},
					style = {
						color = {
							152,
							255,
							220,
							124,
						},
						size = {
							95,
							92,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame_glow",
						rotation = 0,
					},
				},
				{
					id = "lense_2",
					label = "Lense",
					offset = {
						-42,
						-275,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							116,
							116,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 49,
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
												field = "ability.progress_percent_to_max_charges",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "==",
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
					id = "sonar_2",
					label = "Sonar",
					offset = {
						-16,
						-249,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							67,
							67,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_radar",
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
					group = 1,
					id = "rect_3_2",
					offset = {
						-25,
						-254,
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
					group = 1,
					id = "text_1_copy_2",
					label = "Ability Timer",
					offset = {
						-32,
						-225,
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
				{
					callbacks = {
						value = {
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.progress_percent_to_max_charges",
												kind = "source",
												source = "player_1",
											},
											op = "==",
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
					id = "light",
					label = "Light",
					offset = {
						-14,
						-246,
					},
					style = {
						color = {
							255,
							255,
							220,
							124,
						},
						size = {
							60,
							60,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/path_glow",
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
												field = "ability.progress_percent_to_max_charges",
												kind = "source",
												source = "player_1",
											},
											op = "==",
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
					id = "sonar_2_copy",
					label = "Sonar",
					offset = {
						-16,
						-249,
					},
					style = {
						color = {
							255,
							255,
							220,
							124,
						},
						size = {
							67,
							67,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_radar",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy_copy_copy",
					label = "------------------------------------------------------------------",
					offset = {
						169,
						-160,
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
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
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
					id = "neutral_light_copy_copy_2",
					label = "Neutral Light",
					offset = {
						71,
						-278,
					},
					style = {
						color = {
							255,
							255,
							0,
							0,
						},
						size = {
							98,
							98,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
						opacity = 0.80000000000000004,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.lighting\
",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.ability_flash()*0.5",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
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
					id = "flashing_light_2",
					label = "Flashing Light",
					offset = {
						71,
						-278,
					},
					style = {
						color = {
							152,
							255,
							220,
							124,
						},
						size = {
							98,
							98,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
						opacity = 0.84999999999999998,
						rotation = 0,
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
												field = "ability.is_ready",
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
					id = "neutral_light_copy_copy",
					label = "Neutral Light",
					offset = {
						-136,
						-278,
					},
					style = {
						color = {
							255,
							255,
							0,
							0,
						},
						size = {
							98,
							98,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
						opacity = 0.80000000000000004,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.lighting\
",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.ability_flash()*0.5",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "ability.is_ready",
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
					id = "flashing_light",
					label = "Flashing Light",
					offset = {
						-136,
						-278,
					},
					style = {
						color = {
							152,
							255,
							220,
							124,
						},
						size = {
							98,
							98,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
						opacity = 0.84999999999999998,
						rotation = 0,
					},
				},
			},
			offset = {
				-16,
				437,
			},
			save_name = "ability",
			scale_anchor = "origin",
			script = {
				body = "setup({\
    is_buff_active = get_mod(\"grimpunk_hud\").is_buff_active,\
    buff_stacks = get_mod(\"grimpunk_hud\").buff_stacks,\
    \
    circle_glow = {255, 255, 220, 124 },\
    lighting = {255, 255, 220, 0 },\
    \
    ability_flash = function()\
        if my.ability.is_ready then\
            return anim.osc(1.05, 0, 1)\
        else\
            return 1\
        end\
    end,\
    \
    counter_visible = function()\
        return my.ability.max_charges>1\
    end,\
})",
			},
			version = 8,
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
			label = "Keystone",
			library_label = "Keystone",
			localizations = {},
			member_id = "keystone",
			name = "keystone",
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
					id = "frame_slot",
					label = "Frame Slot",
					offset = {
						-335,
						52,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							112,
							66,
						},
					},
					type = "rect",
					values = {
						clip_amount = 61,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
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
												field = "talents.keystone.active_progress_percent",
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
					id = "regen_bg",
					label = "Regen BG",
					offset = {
						-326,
						63,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							93,
							47,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								field = "talents.keystone.active_progress_percent",
								kind = "source",
								source = "player_1",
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
												field = "talents.keystone.active_progress_percent",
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
					id = "regen_progress",
					label = "Regen Progress",
					offset = {
						-321,
						65,
					},
					style = {
						color = {
							255,
							175,
							36,
							255,
						},
						ghost_color = {
							0,
							0,
							0,
							0,
						},
						ghost_delay = 0,
						ghost_speed = 0.10000000000000001,
						orientation = "semicircle_bottom",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = -1,
						segments = 1,
						shape = "curved",
						size = {
							84,
							44,
						},
						thickness = 0.050000000000000003,
					},
					type = "progress_bar",
					values = {
						current = 100,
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
												field = "talents.keystone.active_progress_percent",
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
					id = "regen_right_top",
					label = "Regen Right Top",
					offset = {
						-253,
						55,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							32,
							23,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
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
												field = "talents.keystone.active_progress_percent",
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
					id = "regen_left_top",
					label = "Regen Left Top",
					offset = {
						-338,
						55,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							32,
							23,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_none",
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
												field = "talents.keystone.active_progress_percent",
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
					id = "regen_frame",
					label = "Regen Frame",
					offset = {
						-348,
						63,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							137,
							70,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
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
												field = "talents.keystone.active_progress_percent",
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
					id = "dropshadow_copy",
					label = "Dropshadow",
					offset = {
						-318,
						25,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							78,
							78,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-127,
						13,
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
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_2",
					offset = {
						-311,
						113,
					},
					style = {
						color = {
							255,
							247,
							223,
							201,
						},
						size = {
							64,
							32,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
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
												field = "talents.keystone.max_stacks",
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
					id = "screen_2_copy_copy_copy",
					label = "Screen",
					offset = {
						-304,
						120,
					},
					style = {
						color = {
							255,
							222,
							255,
							227,
						},
						size = {
							49,
							19,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.10000000000000001,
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
												field = "talents.keystone.max_stacks",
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
					id = "screen_2_copy_copy_copy_copy",
					label = "Screen",
					offset = {
						-311,
						113,
					},
					style = {
						color = {
							255,
							222,
							255,
							227,
						},
						size = {
							64,
							33,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						opacity = 0.34999999999999998,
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
										field = "talents.keystone.stacks_percent",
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
												150,
												0,
												255,
											},
											pct = 100,
										},
									},
									max = {
										kind = "fixed",
										value = 100,
									},
									scale = "percent",
								},
							},
							text = {
								field = "talents.keystone.stacks",
								kind = "source",
								source = "player_1",
							},
							text3 = {
								field = "talents.keystone.max_stacks",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.keystone.max_stacks",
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
					id = "dynamic_stacks",
					label = "Dynamic Stacks",
					offset = {
						-304,
						120,
					},
					style = {
						align = "center_right",
						color = {
							255,
							255,
							20,
							20,
						},
						font_size = 20,
						font_type = "machine_medium",
						shadow = true,
						shrink_to_fit = true,
						size = {
							40,
							18,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "left_meter_top_copy",
					label = "Left Meter Top",
					offset = {
						-307,
						90,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							56,
							28,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-127,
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
					id = "background",
					label = "Background",
					offset = {
						-306,
						35,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							55,
							55,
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
							material = {
								field = "talents.keystone.icon",
								kind = "source",
								options = {
									mask = "circle_frame_horde_mask",
								},
								source = "player_1",
							},
							opacity = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "talents.keystone.stacks",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											number = 0.20000000000000001,
											pct = 0,
										},
										{
											number = 1,
											pct = 1,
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
												field = "talents.keystone.equipped",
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
					id = "icon_active",
					label = "Icon Active",
					offset = {
						-311,
						32,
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
							63,
						},
					},
					type = "rect",
					values = {
						material_fallback = "content/ui/materials/effects/premium_store/circular_glow",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "talents.keystone.is_active",
										kind = "source",
										source = "player_1",
										value = false,
									},
									list = {
										{
											color = {
												50,
												110,
												16,
												255,
											},
											pct = 0,
										},
										{
											color = {
												50,
												186,
												255,
												186,
											},
											pct = 1,
										},
										{
											color = {
												50,
												186,
												255,
												186,
											},
											pct = 0,
										},
									},
									max = {
										field = "blitz.max_count",
										kind = "source",
										source = "player_1",
										value = 100,
									},
									payload = "color",
									scale = "boolean",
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
					id = "screen_2_copy_copy_copy_2_copy",
					label = "Screen",
					offset = {
						-304,
						38,
					},
					style = {
						color = {
							52,
							255,
							255,
							255,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
						rotation = 0,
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
												field = "talents.keystone.active_seconds",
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
					id = "time_shadow",
					label = "Time Shadow",
					offset = {
						-307,
						35,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							56,
							56,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/masks/gradient_radial_invert",
						opacity = 0.75,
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
										field = "talents.keystone.active_progress_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												235,
												20,
												20,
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
											pct = 17.5,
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
							shadow = {
								kind = "fixed",
							},
							text = {
								field = "talents.keystone.active_seconds",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.keystone.active_seconds",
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
					id = "timer",
					label = "Timer",
					offset = {
						-305,
						57,
					},
					style = {
						align = "center_center",
						color = {
							255,
							255,
							20,
							20,
						},
						font_size = 16,
						font_type = "mono_tide_bold",
						segment_order = {
							1,
						},
						shadow = true,
						shadow_mode = "engine",
						size = {
							52,
							25,
						},
						suffix = "s",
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
									current = {
										field = "talents.keystone.active_progress_percent",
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
											pct = 17.5,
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
							shadow = {
								kind = "fixed",
							},
							text = {
								field = "talents.keystone.active_stacks",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.keystone.active_stacks",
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
					id = "static_stacks",
					label = "Static Stacks",
					offset = {
						-305,
						41,
					},
					style = {
						align = "center_center",
						color = {
							255,
							255,
							20,
							20,
						},
						font_size = 19,
						font_type = "mono_tide_bold",
						prefix = "x",
						segment_order = {
							1,
						},
						shadow = true,
						shadow_mode = "engine",
						size = {
							52,
							25,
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
					id = "lense_copy",
					label = "Lense",
					offset = {
						-327,
						14,
					},
					style = {
						color = {
							171,
							255,
							255,
							255,
						},
						size = {
							95,
							95,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						rotation = 41,
					},
				},
				{
					id = "frame_copy",
					label = "Frame",
					offset = {
						-329,
						13,
					},
					style = {
						color = {
							255,
							179,
							150,
							123,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
						rotation = 0,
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
												field = "talents.keystone.is_active",
												kind = "source",
												source = "player_1",
											},
											op = "true",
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
					id = "circle_2_2_2",
					label = "Circle",
					offset = {
						-309,
						33,
					},
					style = {
						color = {
							255,
							138,
							0,
							255,
						},
						size = {
							60,
							61,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_highlight",
						opacity = 1,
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
												field = "talents.keystone.is_active",
												kind = "source",
												source = "player_1",
											},
											op = "true",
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
					id = "circle_2_copy_2_2",
					label = "Circle",
					offset = {
						-307,
						34,
					},
					style = {
						color = {
							255,
							138,
							0,
							255,
						},
						size = {
							56,
							58,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.80000000000000004,
						rotation = 45,
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-127,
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
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.keystone.active_progress_percent",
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
					id = "right_frame_lock",
					label = "Right Frame Lock",
					offset = {
						-267,
						75,
					},
					style = {
						color = {
							255,
							113,
							98,
							83,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = -1,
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
												field = "talents.keystone.active_progress_percent",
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
					id = "left_frame_lock_copy",
					label = "Left Frame Lock",
					offset = {
						-343,
						75,
					},
					style = {
						color = {
							255,
							113,
							98,
							83,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = 1,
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
					id = "right_bar_lock",
					label = "Right Bar Lock",
					offset = {
						-248,
						35,
					},
					style = {
						color = {
							255,
							112,
							97,
							82,
						},
						size = {
							18,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						opacity = 0.80000000000000004,
						rotation = 105,
						uv = "flip_x",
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
					id = "left_bar_lock",
					label = "Left Bar Lock",
					offset = {
						-328,
						34,
					},
					style = {
						color = {
							255,
							112,
							97,
							82,
						},
						size = {
							18,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						opacity = 0.80000000000000004,
						rotation = 71,
						uv = "flip_xy",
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
												field = "talents.keystone.at_max_stacks",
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
					id = "rect_2_copy_2_copy",
					offset = {
						-339,
						2,
					},
					style = {
						color = {
							255,
							147,
							23,
							255,
						},
						size = {
							124,
							124,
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
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "talents.keystone.at_max_stacks",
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
					id = "rect_2_copy_2",
					offset = {
						-310,
						33,
					},
					style = {
						color = {
							255,
							208,
							153,
							255,
						},
						size = {
							62,
							62,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_background_glow",
						opacity = 1,
					},
				},
			},
			offset = {
				279,
				292,
			},
			save_name = "keystone",
			scale_anchor = "origin",
			version = 8,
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
			label = "Blitz",
			localizations = {},
			member_id = "blitz_2",
			name = "blitz",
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
					id = "frame_slot_copy_copy",
					label = "Frame Slot",
					offset = {
						-348,
						12,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							56,
							112,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_mode = "clip_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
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
					id = "bottom_greeble",
					label = "Bottom Greeble",
					offset = {
						-323,
						105,
					},
					style = {
						color = {
							255,
							159,
							146,
							135,
						},
						size = {
							67,
							41,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_amount_y = 91,
						clip_mode = "clip_left",
						material = "content/ui/textures/frames/horde/horde_buff_boon_selected",
						rotation = 90,
						uv = "flip_none",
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
					id = "regen_bg",
					label = "Regen BG",
					offset = {
						-293,
						21,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							48,
							94,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
						rotation = 0,
					},
				},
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
					id = "regen_meter",
					label = "Regen Meter",
					offset = {
						-290,
						25,
					},
					style = {
						color = {
							255,
							175,
							255,
							28,
						},
						ghost_color = {
							255,
							148,
							206,
							42,
						},
						orientation = "semicircle_right",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = -2,
						segments = 1,
						shape = "curved",
						size = {
							44,
							86,
						},
						thickness = 0.050000000000000003,
					},
					type = "progress_bar",
					values = {
						current = 100,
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
					id = "bottom_regen_edge",
					label = "Bottom Regen Edge",
					offset = {
						-305,
						99,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							34,
							18,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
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
					id = "top_regen_edge",
					label = "Top Regen Edge",
					offset = {
						-313,
						25,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							34,
							12,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 90,
						uv = "flip_y",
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
					id = "regen_frame",
					label = "Regen Frame",
					offset = {
						-292,
						-2,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							70,
							140,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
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
					id = "regen_inner_shadow",
					label = "Regen Inner Shadow",
					offset = {
						-331,
						29,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							78,
							78,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2",
					label = "------------------------------------------------------------------",
					offset = {
						-223,
						75,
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
					id = "rect_1_copy_2",
					offset = {
						-317,
						118,
					},
					style = {
						color = {
							255,
							168,
							154,
							142,
						},
						size = {
							51,
							32,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/pricetag",
						uv = "flip_none",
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
					id = "screen_2_copy_copy_copy",
					label = "Screen",
					offset = {
						-312,
						125,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							40,
							19,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.14999999999999999,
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
					id = "screen_2_copy_copy_copy_copy",
					label = "Screen",
					offset = {
						-319,
						118,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							54,
							33,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						opacity = 0.34999999999999998,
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
										field = "blitz.count_percent",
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
												211,
												221,
												210,
											},
											pct = 1,
										},
										{
											color = {
												255,
												148,
												206,
												42,
											},
											pct = 100,
										},
									},
									max = {
										kind = "fixed",
										value = 100,
									},
									scale = "percent",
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
						-312,
						125,
					},
					style = {
						align = "center_center",
						color = {
							255,
							255,
							20,
							20,
						},
						font_size = 19,
						font_type = "machine_medium",
						shadow = true,
						shrink_to_fit = true,
						size = {
							40,
							19,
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
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-221,
						72,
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
					id = "background",
					label = "Background",
					offset = {
						-319,
						40,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							55,
							55,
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
												119,
												181,
												255,
												192,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_2_copy_copy_copy_2",
					label = "Screen",
					offset = {
						-317,
						43,
					},
					style = {
						color = {
							255,
							162,
							222,
							51,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.40000000000000002,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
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
												value = "false",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "blitz_icon_not_using_charges",
					label = "Blitz Icon (not using charges)",
					offset = {
						-314,
						46,
					},
					style = {
						color = {
							255,
							148,
							206,
							42,
						},
						size = {
							44,
							44,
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
					id = "blitz_icon",
					label = "Blitz Icon",
					offset = {
						-314,
						46,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							44,
							44,
						},
					},
					type = "rect",
					values = {
						material_fallback = "content/ui/materials/effects/premium_store/circular_glow",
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
					id = "shadow",
					label = "Shadow",
					offset = {
						-320,
						40,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							55,
							55,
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
						material = "content/ui/materials/hud/stamina_glow",
					},
				},
				{
					callbacks = {
						value = {
							shadow = {
								kind = "fixed",
							},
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
						-314,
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
						font_size = 14,
						font_type = "mono_tide_bold",
						shadow = true,
						shadow_mode = "engine",
						shrink_to_fit = true,
						size = {
							42,
							55,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_smoke_copy",
					label = "Screen Smoke",
					offset = {
						-317,
						43,
					},
					style = {
						color = {
							255,
							217,
							255,
							222,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/base/ui_bar_base",
						opacity = 0.20000000000000001,
						rotation = 0,
					},
				},
				{
					id = "frame_copy",
					label = "Frame",
					offset = {
						-342,
						18,
					},
					style = {
						color = {
							255,
							179,
							150,
							123,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
						rotation = 0,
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
												field = "blitz.is_ready",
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
					id = "circle_2_2_2",
					label = "Circle",
					offset = {
						-322,
						38,
					},
					style = {
						color = {
							255,
							162,
							222,
							51,
						},
						size = {
							60,
							60,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_highlight",
						opacity = 0.69999999999999996,
						rotation = 0,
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
												field = "blitz.is_ready",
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
					id = "circle_2_copy_2_2",
					label = "Circle",
					offset = {
						-320,
						39,
					},
					style = {
						color = {
							255,
							171,
							255,
							15,
						},
						size = {
							56,
							58,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.5,
						rotation = 45,
					},
				},
				{
					id = "lense_copy",
					label = "Lense",
					offset = {
						-339,
						19,
					},
					style = {
						color = {
							171,
							255,
							255,
							255,
						},
						size = {
							95,
							95,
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
				397,
				205,
			},
			scale_anchor = "origin",
			version = 8,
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
							every = 1,
							kind = "wwise",
							sound = "wwise/events/ui/play_ui_expeditions_menu_vote_confirmed",
						},
					},
					edge = "while",
					when = {
						body = "when = (my.stimms.hive_scum_charges>0 and block.state.chemical_dependency() and group_vars.hive_scum_stimm_sound)",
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
			label = "Stimms",
			localizations = {},
			member_id = "stimm_orb_wip",
			name = "stimms",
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
					id = "frame_slot_copy_copy_copy",
					label = "Frame Slot",
					offset = {
						-254,
						13,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							56,
							112,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_mode = "clip_right",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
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
					id = "regen_bg_2",
					label = "Regen BG",
					offset = {
						-302,
						22,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							48,
							94,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
						rotation = 0,
						uv = "flip_x",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							current = {
								field = "stimms.hive_scum_progress_percent_to_next_charge",
								kind = "source",
								source = "player_1",
							},
							ghost_color = {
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
											op = ">",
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
											op = "false",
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
					id = "regen_bar_2",
					label = "Regen Bar",
					offset = {
						-299,
						27,
					},
					style = {
						color = {
							255,
							226,
							33,
							226,
						},
						ghost_color = {
							0,
							0,
							0,
							0,
						},
						ghost_delay = 1,
						ghost_speed = 1,
						orientation = "semicircle_left",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = 1,
						segments = 1,
						shape = "curved",
						size = {
							42,
							84,
						},
						thickness = 0.065000000000000002,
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
								field = "stimms.active_percent_remaining",
								kind = "source",
								source = "player_1",
							},
							ghost_color = {
								kind = "fixed",
							},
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
											op = ">",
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
											op = "true",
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
					id = "active_bar",
					label = "Active Bar",
					offset = {
						-299,
						27,
					},
					style = {
						color = {
							255,
							204,
							255,
							207,
						},
						ghost_color = {
							0,
							0,
							0,
							0,
						},
						ghost_delay = 1,
						ghost_speed = 1,
						orientation = "semicircle_left",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						rotation = 1,
						segments = 1,
						shape = "curved",
						size = {
							42,
							84,
						},
						thickness = 0.065000000000000002,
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
					id = "regen_frame_2",
					label = "Regen Frame",
					offset = {
						-323,
						0,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							69,
							139,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						rotation = 0,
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
					id = "regen_inner_shadow_2",
					label = "Regen Inner Shadow",
					offset = {
						-292,
						30,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							76,
							78,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 1,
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
					id = "bottom_regen_edge_2",
					label = "Bottom Regen Edge",
					offset = {
						-276,
						99,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							34,
							18,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = -90,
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
					id = "top_regen_edge_2",
					label = "Top Regen Edge",
					offset = {
						-276,
						21,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							34,
							18,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = -90,
						uv = "flip_none",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy_2_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-18,
						76,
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
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "background",
					label = "Background",
					offset = {
						-281,
						41,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							55,
							55,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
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
												field = "stimms.held",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
										{
											join = "or",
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
					id = "empty_screen",
					label = "Empty Screen",
					offset = {
						-280,
						44,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.20000000000000001,
						rotation = 0,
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
												field = "stimms.held",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "empty_icon_2",
					label = "Empty Icon",
					offset = {
						-280,
						46,
					},
					style = {
						color = {
							255,
							71,
							71,
							71,
						},
						size = {
							50,
							50,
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
					id = "available_icon_copy_2",
					label = "Available Icon",
					offset = {
						-280,
						46,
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
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								field = "stimms.held_color",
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
					id = "colored_screen",
					label = "Colored Screen",
					offset = {
						-280,
						44,
					},
					style = {
						color = {
							119,
							181,
							255,
							192,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.5,
						rotation = 0,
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
					id = "cooldown_icon",
					label = "Cooldown Icon",
					offset = {
						-280,
						46,
					},
					style = {
						color = {
							255,
							71,
							71,
							71,
						},
						size = {
							50,
							50,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_smoke",
					label = "Screen Smoke",
					offset = {
						-280,
						44,
					},
					style = {
						color = {
							255,
							217,
							255,
							222,
						},
						size = {
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/base/ui_bar_base",
						opacity = 0.20000000000000001,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "active_icon_2_copy",
					label = "Active Icon",
					offset = {
						-280,
						46,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						opacity = 0.59999999999999998,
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
												field = "stimms.active",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "active_smoke",
					label = "Active Smoke",
					offset = {
						-280,
						44,
					},
					style = {
						color = {
							158,
							180,
							216,
							183,
						},
						size = {
							52,
							51,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/base/ui_bar_base",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.stimm_magenta",
								kind = "code",
							},
							material = {
								field = "stimms.icon",
								kind = "source",
								source = "player_1",
							},
							opacity = {
								body = "opacity = block.state.flashing()*0.9",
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ready_icon_2",
					label = "Ready Icon",
					offset = {
						-280,
						46,
					},
					style = {
						color = {
							191,
							255,
							1,
							254,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						opacity = 1,
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						-304,
						19,
					},
					style = {
						color = {
							255,
							179,
							150,
							123,
						},
						size = {
							100,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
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
					id = "circle_2_2",
					label = "Circle",
					offset = {
						-285,
						38,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							61,
							61,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_highlight",
						opacity = 0.69999999999999996,
						rotation = 0,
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
					id = "circle_2_copy_2",
					label = "Circle",
					offset = {
						-283,
						40,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							57,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.59999999999999998,
						rotation = 45,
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "circle_2_2_copy",
					label = "Circle",
					offset = {
						-285,
						38,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							61,
							61,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/menu/frame_highlight",
						opacity = 0.5,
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
												field = "stimms.active",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "circle_2_copy_2_copy",
					label = "Circle",
					offset = {
						-283,
						40,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							57,
							57,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_wireframe_small",
						opacity = 0.40000000000000002,
						rotation = 45,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.stimm_magenta",
								kind = "code",
							},
							opacity = {
								body = "opacity = block.state.flashing()*0.9",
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
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "ready_glow_2",
					label = "Ready Glow",
					offset = {
						-294,
						29,
					},
					style = {
						color = {
							191,
							255,
							1,
							254,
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
					id = "lense",
					label = "Lense",
					offset = {
						-302,
						20,
					},
					style = {
						color = {
							171,
							255,
							255,
							255,
						},
						size = {
							95,
							95,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						opacity = 0.94999999999999996,
						rotation = 41,
					},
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
										{
											join = "and",
											lhs = {
												field = "stimms.active",
												kind = "source",
												source = "player_1",
											},
											op = "false",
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
					id = "text_1_2",
					label = "Cooldown Timer",
					offset = {
						-281,
						57,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 14,
						font_type = "mono_tide_bold",
						shadow = true,
						size = {
							52,
							25,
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
				147,
				203,
			},
			requires = {
				"SimpleAudio",
			},
			scale_anchor = "origin",
			script = {
				body = "setup({\
    stimm_magenta = { 255, 255, 0, 255 },\
    is_buff_active = get_mod(\"grimpunk_hud\").is_buff_active,\
    \
    chemical_dependency = function()\
        return block.state.is_buff_active(\"chemical_dependency\")\
    end,\
    \
    flashing = function()\
        if group_vars.hive_scum_stimm_flashing and block.state.chemical_dependency() then\
            return anim.osc(1, 0, 1)\
        else\
            return 1\
        end\
    end,\
})",
			},
			version = 8,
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
			label = "Locks",
			library_label = "Locks",
			localizations = {},
			member_id = "locks",
			name = "locks",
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
					id = "right_frame_lock",
					label = "Right Frame Lock",
					offset = {
						42,
						286,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							51,
							52,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "right_bar_lock",
					label = "Right Bar Lock",
					offset = {
						67,
						287,
					},
					style = {
						color = {
							255,
							228,
							217,
							206,
						},
						size = {
							12,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/end_of_round/currency_holder",
						opacity = 0.80000000000000004,
						rotation = 224,
						uv = "flip_y",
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
					id = "left_frame_lock_2",
					label = "Left Frame Lock",
					offset = {
						-95,
						285,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							51,
							52,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = -1,
						uv = "flip_x",
					},
				},
				{
					id = "left_bar_lock_2",
					label = "Left Bar Lock",
					offset = {
						-82,
						286,
					},
					style = {
						color = {
							255,
							228,
							217,
							206,
						},
						size = {
							12,
							39,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/end_of_round/currency_holder",
						opacity = 0.80000000000000004,
						rotation = -46,
						uv = "flip_none",
					},
				},
			},
			offset = {
				0,
				-1,
			},
			save_name = "locks",
			scale_anchor = "origin",
			version = 8,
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
			label = "Purity Seals",
			library_label = "Purity Seals",
			localizations = {},
			member_id = "purity_seals",
			name = "purity_seals",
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
					id = "bottom_right",
					label = "Bottom Right",
					offset = {
						37,
						294,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							29,
							82,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_02",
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
					id = "bottom_left_copy",
					label = "Bottom Left",
					offset = {
						-81,
						284,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							29,
							82,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_01",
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
					id = "top_right",
					label = "Top Right",
					offset = {
						50,
						167,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							32,
							94,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_02",
						uv = "flip_none",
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
					id = "top_left",
					label = "Top Left",
					offset = {
						-84,
						174,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							29,
							82,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_06",
					},
				},
			},
			offset = {
				0,
				9,
			},
			save_name = "purity_seals",
			scale_anchor = "origin",
			version = 8,
		},
	},
	kind = "folder",
	label = "GrimJunk Center",
	mod_version = 8,
	requires = {
		"SimpleAudio",
	},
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