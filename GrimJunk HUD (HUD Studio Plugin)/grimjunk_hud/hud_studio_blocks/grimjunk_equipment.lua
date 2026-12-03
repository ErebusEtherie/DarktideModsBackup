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
			label = "Low Z",
			localizations = {},
			member_id = "low_z",
			name = "low_z",
			nodes = {
				{
					id = "bottom_right_corner_frame",
					label = "Bottom Right Corner Frame",
					offset = {
						369,
						369,
					},
					style = {
						color = {
							255,
							221,
							192,
							166,
						},
						size = {
							253,
							156,
						},
					},
					type = "rect",
					values = {
						clip_amount = 40,
						clip_amount_y = 81,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/frames/contracts_bottom",
						rotation = -90,
						uv = "flip_none",
					},
				},
			},
			offset = {
				201,
				32,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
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
			label = "Pocketable",
			localizations = {},
			member_id = "pocketable",
			name = "pocketable",
			nodes = {
				{
					id = "extender",
					label = "Extender",
					offset = {
						903,
						114,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							461,
							91,
						},
					},
					type = "rect",
					values = {
						clip_amount = 80,
						clip_mode = "clip_center",
						material = "content/ui/materials/frames/character_selection_top",
					},
				},
				{
					id = "top_left_curve_2",
					label = "Top Left Curve",
					offset = {
						876,
						105,
					},
					style = {
						color = {
							255,
							239,
							201,
							201,
						},
						size = {
							56,
							112,
						},
					},
					type = "rect",
					values = {
						clip_amount = 10,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						uv = "flip_none",
					},
				},
				{
					id = "top_left_curve",
					label = "Top Left Curve",
					offset = {
						811,
						105,
					},
					style = {
						color = {
							255,
							255,
							222,
							222,
						},
						size = {
							56,
							112,
						},
					},
					type = "rect",
					values = {
						clip_amount = 10,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						uv = "flip_none",
					},
				},
				{
					id = "bg",
					label = "BG",
					offset = {
						844,
						149,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							58,
							58,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "noiselines",
					label = "Noiselines",
					offset = {
						844,
						149,
					},
					style = {
						color = {
							255,
							39,
							53,
							39,
						},
						size = {
							58,
							58,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "if my.pocketables.id==\"medical_crate_pocketable\" then\
    color = group_vars.medcrate_color\
elseif my.pocketables.id==\"ammo_cache_pocketable\" then\
    color = group_vars.ammocrate_color\
else\
    color = group_vars.default_holding\
end\
",
								kind = "code",
							},
							material = {
								field = "pocketables.icon",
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
					id = "pocketable_icon",
					label = "Pocketable Icon",
					offset = {
						839,
						152,
					},
					style = {
						color = {
							255,
							255,
							163,
							35,
						},
						size = {
							64,
							52,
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
												field = "pocketables.held",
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
					group = 1,
					id = "empty_icon",
					label = "Empty Icon",
					offset = {
						842,
						154,
					},
					style = {
						color = {
							255,
							72,
							72,
							72,
						},
						size = {
							59,
							48,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/pocketables/hud/ammo_crate",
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
												field = "pocketables.held",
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
					group = 1,
					id = "empty_bg",
					label = "Empty BG",
					offset = {
						854,
						159,
					},
					style = {
						color = {
							255,
							46,
							51,
							42,
						},
						size = {
							35,
							37,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/frames/critical_tag",
						opacity = 0.90000000000000002,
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
												field = "pocketables.held",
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
					group = 1,
					id = "empty_cross",
					label = "Empty Cross",
					offset = {
						848,
						155,
					},
					style = {
						color = {
							255,
							80,
							80,
							80,
						},
						size = {
							48,
							48,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/lock_overlay",
					},
				},
				{
					id = "screen",
					label = "Screen",
					offset = {
						814,
						119,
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
						opacity = 0.90000000000000002,
						rotation = -1,
						uv = "flip_x",
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						815,
						120,
					},
					style = {
						color = {
							255,
							170,
							153,
							137,
						},
						size = {
							113,
							115,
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
						887,
						112,
					},
					style = {
						color = {
							255,
							170,
							148,
							137,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "left_frame_lock",
					label = "Left Frame Lock",
					offset = {
						806,
						112,
					},
					style = {
						color = {
							255,
							170,
							148,
							137,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						clip_amount = 33,
						clip_mode = "clip_top_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = 0,
						uv = "flip_none",
					},
				},
			},
			offset = {
				-17,
				62,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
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
			label = "Ammo",
			localizations = {},
			member_id = "ammo",
			name = "ammo",
			nodes = {
				{
					id = "bottom_fill",
					label = "Bottom Fill",
					offset = {
						608,
						494,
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
							73,
						},
					},
					type = "rect",
					values = {
						clip_amount = 19,
						clip_mode = "clip_center_x",
						material = "content/ui/textures/frames/horde/horde_buff_boon_granted",
					},
				},
				{
					id = "top_fill",
					label = "Top Fill",
					offset = {
						624,
						447,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							87,
							43,
						},
					},
					type = "rect",
					values = {
						clip_amount = 19,
						clip_mode = "clip_left",
						material = "content/ui/textures/frames/horde/horde_buff_boon_granted",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					id = "rect_copy_copy_copy",
					label = "--------------------------",
					offset = {
						83,
						139,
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
					id = "ammo_frame",
					label = "Ammo Frame",
					offset = {
						606,
						422,
					},
					style = {
						color = {
							255,
							242,
							206,
							193,
						},
						size = {
							131,
							196,
						},
					},
					type = "rect",
					values = {
						clip_amount = 66,
						clip_mode = "clip_top",
						material = "content/ui/textures/frames/class_selection/frames/class_selection_frame_mid_01",
						rotation = 0,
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
					id = "frame_slot_copy",
					label = "Frame Slot",
					offset = {
						591,
						484,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							162,
							162,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						rotation = -45,
					},
				},
				{
					id = "curve_bottom_left_extender",
					label = "Curve Bottom Left + Extender",
					offset = {
						583,
						519,
					},
					style = {
						color = {
							255,
							227,
							221,
							218,
						},
						size = {
							214,
							139,
						},
					},
					type = "rect",
					values = {
						clip_amount = 34,
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					id = "curve_bottom_right",
					label = "Curve Bottom Right",
					offset = {
						633,
						519,
					},
					style = {
						color = {
							255,
							227,
							221,
							218,
						},
						size = {
							127,
							139,
						},
					},
					type = "rect",
					values = {
						clip_amount = 20,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = 0,
						uv = "flip_y",
					},
				},
				{
					id = "rect_copy_copy",
					label = "--------------------------",
					offset = {
						83,
						139,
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
					id = "top_right_corner",
					label = "Top Right Corner",
					offset = {
						707,
						454,
					},
					style = {
						color = {
							255,
							145,
							132,
							120,
						},
						size = {
							42,
							40,
						},
					},
					type = "rect",
					values = {
						clip_amount = 6,
						clip_amount_y = 35,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/premium_store/details_lower_basic",
						uv = "flip_x",
					},
				},
				{
					id = "top_left_corner",
					label = "Top Left Corner",
					offset = {
						596,
						454,
					},
					style = {
						color = {
							255,
							145,
							132,
							120,
						},
						size = {
							42,
							40,
						},
					},
					type = "rect",
					values = {
						clip_amount = 6,
						clip_amount_y = 35,
						clip_mode = "clip_top_right",
						material = "content/ui/materials/frames/premium_store/details_lower_basic",
						uv = "flip_none",
					},
				},
				{
					id = "reserves_frame",
					label = "Reserves Frame",
					offset = {
						599,
						474,
					},
					style = {
						color = {
							255,
							159,
							141,
							135,
						},
						size = {
							146,
							46,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/heavy/frame_top",
						uv = "flip_none",
					},
				},
				{
					id = "reserves_bg",
					label = "Reserves BG",
					offset = {
						620,
						485,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							102,
							19,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/plain_thin_fill",
						uv = "flip_x",
					},
				},
				{
					id = "reserves_screen",
					label = "Reserves Screen",
					offset = {
						616,
						482,
					},
					style = {
						color = {
							255,
							210,
							193,
							187,
						},
						size = {
							112,
							24,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/textures/icons/items/frames/default",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												173,
												53,
												53,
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
											pct = 25,
										},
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
												255,
												84,
												173,
												53,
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
								field = "equipment.ammo_reserve",
								kind = "source",
								source = "player_1",
							},
							text2 = {
								field = "equipment.ammo_reserve_max",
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
					id = "reserves_number",
					label = "Reserves Number",
					offset = {
						667,
						486,
					},
					style = {
						align = "center_right",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 15,
						segment_order = {
							1,
							2,
						},
						separator = "/",
						shadow = true,
						shrink_to_fit = true,
						size = {
							53,
							17,
						},
						transition = {
							linger = 1,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode2 = "fixed",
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												173,
												53,
												53,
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
											pct = 25,
										},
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
												255,
												84,
												173,
												53,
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
								field = "equipment.ammo_rounds_remaining_percent",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_reserve_max",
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
					id = "reserves_percent_mag_included_copy",
					label = "Reserves Percent (mag included)",
					offset = {
						624,
						486,
					},
					style = {
						align = "center_left",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 16,
						size = {
							40,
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
					id = "rect_copy_copy_copy_copy",
					label = "--------------------------",
					offset = {
						83,
						139,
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
					id = "magazine_bg",
					label = "Magazine BG",
					offset = {
						637,
						529,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							70,
							68,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "magazine_screen",
					label = "Magazine Screen",
					offset = {
						637,
						529,
					},
					style = {
						color = {
							255,
							39,
							53,
							39,
						},
						size = {
							70,
							68,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "magazine_number",
					label = "Magazine Number",
					offset = {
						641,
						543,
					},
					style = {
						align = "center_center",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 35,
						segment_order = {
							1,
							3,
						},
						separator = "/",
						shadow = true,
						shrink_to_fit = true,
						size = {
							63,
							39,
						},
						transition = {
							linger = 1,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode3 = "fixed",
						text = "Text",
						value_mode = "chain",
					},
				},
				{
					id = "magazine_frame",
					label = "Magazine Frame",
					offset = {
						604,
						495,
					},
					style = {
						color = {
							255,
							189,
							158,
							147,
						},
						size = {
							136,
							136,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame",
						uv = "flip_none",
					},
				},
				{
					id = "magazine_lense",
					label = "Magazine Lense",
					offset = {
						606,
						495,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							135,
							135,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						opacity = 0.80000000000000004,
						uv = "flip_x",
					},
				},
				{
					id = "rect_copy_copy_copy_copy_2",
					label = "--------------------------",
					offset = {
						83,
						139,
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
					id = "ammo_icon_frame",
					label = "Ammo Icon Frame",
					offset = {
						652,
						439,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							41,
							40,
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
										field = "equipment.ammo_rounds_remaining_percent",
										kind = "source",
										source = "player_1",
										value = 0,
									},
									list = {
										{
											color = {
												255,
												173,
												53,
												53,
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
											pct = 25,
										},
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
												255,
												84,
												173,
												53,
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
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_reserve_max",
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
					id = "ammo_icon",
					label = "Ammo Icon",
					offset = {
						659,
						446,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							28,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/icons/party_ammo",
						rotation = 2,
						uv = "flip_none",
					},
				},
				{
					id = "ammo_icon_frame_dome_copy",
					label = "Ammo Icon Frame Dome",
					offset = {
						628,
						416,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							88,
							88,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_glass_reflection",
						opacity = 0.80000000000000004,
						uv = "flip_x",
					},
				},
			},
			offset = {
				-117,
				-101,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			label = "Equipment",
			localizations = {},
			member_id = "equipment_2",
			name = "equipment_2",
			nodes = {
				{
					id = "stow_junk_bottom",
					label = "Stow Junk Bottom",
					offset = {
						576,
						357,
					},
					style = {
						color = {
							255,
							229,
							224,
							222,
						},
						size = {
							142,
							32,
						},
					},
					type = "rect",
					values = {
						clip_amount = 24,
						clip_mode = "clip_center_x",
						material = "content/ui/textures/frames/horde/horde_buff_boon_granted",
						rotation = 0,
						uv = "flip_none",
					},
				},
				{
					id = "stow_junk_vertical",
					label = "Stow Junk Vertical",
					offset = {
						450,
						401,
					},
					style = {
						color = {
							255,
							156,
							156,
							156,
						},
						size = {
							253,
							52,
						},
					},
					type = "rect",
					values = {
						clip_amount = 41,
						clip_mode = "clip_center_x",
						material = "content/ui/textures/frames/horde/horde_buff_boon_granted",
						rotation = 90,
					},
				},
				{
					id = "stow_junk_horizontal_cap",
					label = "Stow Junk Horizontal Cap",
					offset = {
						535,
						306,
					},
					style = {
						color = {
							255,
							169,
							147,
							139,
						},
						size = {
							20,
							40,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/heavy/frame_top",
						uv = "flip_x",
					},
				},
				{
					id = "stow_junk_horizontal",
					label = "Stow Junk Horizontal",
					offset = {
						552,
						272,
					},
					style = {
						color = {
							255,
							210,
							204,
							201,
						},
						size = {
							355,
							145,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/textures/frames/horde/horde_buff_family_left",
					},
				},
				{
					id = "stow_bg",
					label = "Stow BG",
					offset = {
						586,
						293,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							121,
							70,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "stow_noiselines",
					label = "Stow Noiselines",
					offset = {
						585,
						293,
					},
					style = {
						color = {
							255,
							39,
							53,
							39,
						},
						size = {
							123,
							69,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
					},
				},
				{
					id = "stow_noiselines_copy",
					label = "Stow Noiselines",
					offset = {
						585,
						293,
					},
					style = {
						color = {
							255,
							39,
							53,
							39,
						},
						size = {
							123,
							69,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(1, false, my.equipment.ranged_special_active)",
								kind = "code",
							},
							material = {
								field = "equipment.icon",
								kind = "source",
								options = {
									weapon = "ranged",
								},
								source = "player_1",
							},
							opacity = {
								body = "if not my.equipment.melee_is_equipped and not my.equipment.ranged_is_equipped then\
    opacity = 0.6\
else\
    opacity = 1\
end",
								kind = "code",
							},
							shift = {
								body = "if not my.equipment.melee_is_equipped and not my.equipment.ranged_is_equipped then\
    shift = { 7, -7 }\
end",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_is_equipped",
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
					id = "stow_ranged",
					label = "Stow Ranged",
					offset = {
						598,
						305,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							100,
							42,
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
							color = {
								body = "color = block.state.get_color(1, false, my.equipment.melee_special_active)",
								kind = "code",
							},
							material = {
								field = "equipment.icon",
								kind = "source",
								options = {
									weapon = "melee",
								},
								source = "player_1",
							},
							shift = {
								body = "if not my.equipment.melee_is_equipped and not my.equipment.ranged_is_equipped then\
    shift = { -7, 7 }\
end",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_is_equipped",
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
					id = "stow_melee",
					label = "Stow Melee",
					offset = {
						598,
						305,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							100,
							42,
						},
					},
					type = "rect",
					values = {
						rotation = 0,
					},
				},
				{
					id = "stow_screen",
					label = "Stow Screen",
					offset = {
						584,
						290,
					},
					style = {
						color = {
							255,
							216,
							198,
							181,
						},
						size = {
							126,
							73,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/textures/icons/items/frames/rarity_01",
						rotation = 0,
					},
				},
				{
					id = "stow_frame_bottom",
					label = "Stow Frame Bottom",
					offset = {
						583,
						345,
					},
					style = {
						color = {
							255,
							184,
							162,
							142,
						},
						size = {
							127,
							29,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						uv = "flip_none",
					},
				},
				{
					id = "stow_frame_top",
					label = "Stow Frame Top",
					offset = {
						583,
						280,
					},
					style = {
						color = {
							255,
							184,
							162,
							142,
						},
						size = {
							127,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_upper",
					},
				},
				{
					id = "rect_copy",
					label = "--------------------------",
					offset = {
						-240,
						14,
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
					id = "connecting_sidebar",
					label = "Connecting Sidebar",
					offset = {
						533,
						447,
					},
					style = {
						color = {
							255,
							184,
							162,
							142,
						},
						size = {
							342,
							62,
						},
					},
					type = "rect",
					values = {
						clip_amount = 72,
						clip_amount_y = 26,
						clip_mode = "clip_top_center",
						material = "content/ui/materials/frames/contracts_bottom",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "rect_copy_copy_2",
					label = "--------------------------",
					offset = {
						-240,
						14,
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
					id = "in_hand_motive_force_bg",
					label = "In Hand Motive Force BG",
					offset = {
						521,
						497,
					},
					style = {
						color = {
							255,
							87,
							253,
							255,
						},
						size = {
							188,
							30,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "in_hand_motive_force",
					label = "In Hand Motive Force",
					offset = {
						477,
						500,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							267,
							23,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/bars/heavy/fill_electric",
					},
				},
				{
					callbacks = {
						value = {
							shift = {
								kind = "fixed",
							},
						},
					},
					id = "in_hand_frame",
					label = "In Hand Frame",
					offset = {
						424,
						409,
					},
					style = {
						color = {
							255,
							184,
							162,
							142,
						},
						size = {
							609,
							171,
						},
					},
					type = "rect",
					values = {
						clip_amount = 81,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/frames/contracts_bottom",
						opacity = 1,
					},
				},
				{
					id = "in_hand_bg",
					label = "In Hand BG",
					offset = {
						466,
						385,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							239,
							102,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "in_hand_noiselines",
					label = "In Hand Noiselines",
					offset = {
						467,
						386,
					},
					style = {
						color = {
							255,
							39,
							53,
							39,
						},
						size = {
							238,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 1,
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
					id = "in_hand_blitz",
					label = "In Hand Blitz",
					offset = {
						529,
						387,
					},
					style = {
						color = {
							255,
							148,
							206,
							42,
						},
						size = {
							104,
							104,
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
								field = "device.icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "device.is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "true",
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
					id = "in_hand_device",
					label = "In Hand Device",
					offset = {
						529,
						376,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							90,
							90,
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
												field = "stimms.stimm_is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "true",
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
					id = "in_hand_stimm",
					label = "In Hand Stimm",
					offset = {
						529,
						388,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							94,
							95,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "if my.pocketables.id==\"medical_crate_pocketable\" then\
    color = group_vars.medcrate_color\
elseif my.pocketables.id==\"ammo_cache_pocketable\" then\
    color = group_vars.ammocrate_color\
else\
    color = group_vars.default_holding\
end",
								kind = "code",
							},
							material = {
								field = "pocketables.icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "pocketables.is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "true",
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
					id = "in_hand_pocketable",
					label = "In Hand Pocketable",
					offset = {
						515,
						385,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							130,
							104,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(2, true, my.equipment.ranged_special_active)",
								kind = "code",
							},
							material = {
								field = "equipment.icon",
								kind = "source",
								source = "player_1",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
										{
											join = "or",
											lhs = {
												field = "equipment.ranged_is_equipped",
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
					id = "in_hand_weapon",
					label = "In Hand Weapon",
					offset = {
						465,
						394,
					},
					style = {
						color = {
							255,
							111,
							0,
							254,
						},
						size = {
							240,
							85,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "in_hand_screen",
					label = "In Hand Screen",
					offset = {
						460,
						384,
					},
					style = {
						color = {
							255,
							216,
							198,
							181,
						},
						size = {
							252,
							102,
						},
					},
					type = "rect",
					values = {
						clip_amount = 99,
						clip_amount_y = 93,
						clip_mode = "clip_center",
						material = "content/ui/textures/icons/items/frames/rarity_01",
						rotation = 0,
					},
				},
				{
					id = "in_hand_frame_bottom",
					label = "In Hand Frame Bottom",
					offset = {
						460,
						470,
					},
					style = {
						color = {
							255,
							184,
							162,
							142,
						},
						size = {
							254,
							29,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_lower",
						uv = "flip_none",
					},
				},
				{
					id = "in_hand_frame_top",
					label = "In Hand Frame Top",
					offset = {
						459,
						372,
					},
					style = {
						color = {
							255,
							183,
							164,
							146,
						},
						size = {
							254,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_upper",
					},
				},
			},
			offset = {
				209,
				16,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			script = {
				body = "setup({\
    \
    get_color = function(slot, holding, activated)\
        local h_color = group_vars.default_holding\
        local s_color = group_vars.default_stowed\
        local a_color = group_vars.activated\
        if slot==1 then\
            if my.equipment.melee_id == \"saw_p1_m1\" then\
                h_color = group_vars.yellow_toxin\
                s_color = group_vars.yellow_toxin\
                a_color = group_vars.purple_toxin\
            elseif my.equipment.melee_id == \"transonic_sword_transonic_knife_p1_m1\" then\
                h_color = group_vars.transonic_regular_attunement\
                s_color = group_vars.transonic_regular_attunement\
                a_color = group_vars.transonic_armour_attunement\
            end \
        elseif slot==2 then\
            if my.equipment.ranged_id == \"needlepistol_p1_m2\" then\
                h_color = group_vars.yellow_toxin\
                s_color = group_vars.yellow_toxin\
            elseif my.equipment.ranged_id == \"needlepistol_p1_m2\" then\
                h_color = group_vars.yellow_toxin\
                s_color = group_vars.yellow_toxin\
            end \
        end\
        if activated then\
            return a_color\
        elseif holding then\
            return h_color\
        else\
            return s_color\
        end\
    end,            \
    \
})",
			},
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
			label = "Full Auto",
			localizations = {},
			member_id = "full_auto",
			name = "full_auto",
			nodes = {
				{
					callbacks = {
						value = {
							visible = {
								body = "visible = block.state.full_auto()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "fa_bg",
					label = "FA BG",
					offset = {
						413,
						311,
					},
					style = {
						color = {
							165,
							45,
							73,
							30,
						},
						size = {
							22,
							23,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							visible = {
								body = "visible = block.state.full_auto()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "fa_frame",
					label = "FA Frame",
					offset = {
						413,
						311,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							22,
							23,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_selection_cursor",
					},
				},
				{
					callbacks = {
						value = {
							visible = {
								body = "visible = block.state.full_auto()",
								kind = "code",
							},
						},
					},
					group = 1,
					id = "full_auto_copy",
					label = "Full Auto",
					offset = {
						406,
						307,
					},
					style = {
						align = "center_center",
						color = {
							255,
							162,
							195,
							147,
						},
						font_size = 23,
						font_type = "itc_novarese_bold",
						size = {
							36,
							31,
						},
					},
					type = "text",
					values = {
						text = "F",
					},
				},
			},
			offset = {
				276,
				157,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			script = {
				body = "setup({\
\
    full_auto_mod = get_mod(\"FullAuto\"),\
    full_auto = function()\
        if block.state.full_auto_mod and block.state.full_auto_mod:is_enabled() then \
            return block.state.full_auto_mod.hud_firemode_state()\
        else\
            return false\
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
								field = "equipment.ranged_is_equipped",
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
			gamemodes = {
				meatgrinder = true,
				mission = true,
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Right bottom",
			localizations = {},
			member_id = "right_bottom",
			name = "right_bottom",
			nodes = {
				{
					id = "side_bar",
					label = "Side Bar",
					offset = {
						573,
						262,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							445,
							70,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/textures/frames/horde/horde_buff_boon_selected",
						rotation = 90,
						uv = "flip_none",
					},
				},
			},
			offset = {
				155,
				29,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			version = 8,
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
								value = "transonic_sword_transonic_knife_p1_m1",
							},
						},
						{
							join = "or",
							lhs = {
								kind = "fixed",
								value = 1,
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
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			gamemodes = {
				mourningstar = true,
			},
			label = "Loadout View",
			library_label = "Loadout View",
			localizations = {},
			member_id = "loadout_view",
			name = "loadout_view",
			nodes = {
				{
					id = "shadow_bg",
					label = "Shadow BG",
					offset = {
						655,
						394,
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
							116,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/blurred_rectangle",
						opacity = 0.40000000000000002,
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "talents.keystone.icon",
								kind = "source",
								options = {
									fill_behaviour = "full",
									mask = "blur_straight",
								},
								source = "player_1",
							},
						},
					},
					id = "keystone",
					label = "Keystone",
					offset = {
						848,
						427,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							51,
							51,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "talents.aura_1.icon",
								kind = "source",
								options = {
									mask = "blur_straight",
								},
								source = "player_1",
							},
						},
					},
					id = "aura",
					label = "Aura",
					offset = {
						793,
						427,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							51,
							51,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								body = "\
material = with_options(my.buffs, \"icon\", {\
    buff_id = my.blitz.id,\
    mask = \"blur_straight_02\",\
    ramp = \"talent_blitz\",\
    fill_behaviour = \"full\"\
})\
\
",
								kind = "code",
							},
						},
					},
					id = "blitz",
					label = "Blitz",
					offset = {
						732,
						419,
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
						clip_amount = 73,
						clip_mode = "clip_center",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "ability.icon",
								kind = "source",
								options = {
									mask = "blur_straight",
								},
								source = "player_1",
							},
						},
					},
					id = "ability",
					label = "Ability",
					offset = {
						688,
						427,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							51,
							51,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "in_hand_noiselines_copy",
					label = "In Hand Noiselines",
					offset = {
						676,
						402,
					},
					style = {
						color = {
							255,
							39,
							53,
							39,
						},
						size = {
							238,
							100,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.34999999999999998,
					},
				},
			},
			offset = {
				0,
				0,
			},
			save_name = "loadout_view",
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			version = 8,
		},
	},
	kind = "folder",
	label = "GrimJunk Equipment",
	mod_version = 4,
	variables = {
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
			exposed = true,
			id = "default_holding",
			label = "Default holding",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					162,
					195,
					147,
				},
			},
			exposed = true,
			id = "default_stowed",
			label = "Default stowed",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					40,
					214,
					254,
				},
			},
			exposed = true,
			id = "activated",
			label = "Activated",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					255,
					255,
					100,
				},
			},
			exposed = true,
			id = "yellow_toxin",
			label = "Yellow toxin",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					200,
					40,
					255,
				},
			},
			exposed = true,
			id = "purple_toxin",
			label = "Purple toxin",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					40,
					214,
					254,
				},
			},
			exposed = true,
			id = "transonic_regular_attunement",
			label = "Transonic Regular Attunement",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					255,
					40,
					40,
				},
			},
			exposed = true,
			id = "transonic_armour_attunement",
			label = "Transonic Armour Attunement",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					75,
					255,
					75,
				},
			},
			id = "medcrate_color",
			label = "Medcrate Color",
			type = "color",
		},
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					255,
					163,
					35,
				},
			},
			id = "ammocrate_color",
			label = "Ammocrate Color",
			type = "color",
		},
	},
}