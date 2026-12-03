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
			label = "Background",
			localizations = {},
			member_id = "background",
			name = "background",
			nodes = {
				{
					id = "background_right_copy",
					label = "Background Right",
					offset = {
						368,
						333,
					},
					style = {
						color = {
							255,
							109,
							176,
							113,
						},
						size = {
							578,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_faded",
						uv = "flip_x",
					},
				},
				{
					id = "background_left",
					label = "Background Left",
					offset = {
						368,
						333,
					},
					style = {
						color = {
							255,
							109,
							176,
							113,
						},
						size = {
							578,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_faded",
						uv = "flip_none",
					},
				},
				{
					id = "corner_lines",
					label = "Corner Lines",
					offset = {
						369,
						334,
					},
					style = {
						color = {
							255,
							167,
							192,
							168,
						},
						size = {
							577,
							135,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/line_thin_detailed_01",
						uv = "flip_none",
					},
				},
				{
					id = "inner_glow",
					label = "Inner Glow",
					offset = {
						369,
						334,
					},
					style = {
						color = {
							154,
							128,
							225,
							134,
						},
						size = {
							577,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_thin",
						uv = "flip_none",
					},
				},
				{
					id = "outer_glow_copy",
					label = "Outer Glow",
					offset = {
						361,
						326,
					},
					style = {
						color = {
							255,
							128,
							225,
							134,
						},
						size = {
							593,
							171,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						uv = "flip_none",
					},
				},
			},
			offset = {
				7,
				12,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			version = 6,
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
			label = "Bottom",
			localizations = {},
			member_id = "bottom",
			name = "bottom",
			nodes = {
				{
					id = "fill",
					label = "Fill",
					offset = {
						353,
						511,
					},
					style = {
						color = {
							255,
							87,
							87,
							87,
						},
						size = {
							601,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/item_info_upper_dynamic",
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						357,
						445,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							593,
							87,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/training_grounds_lower",
						uv = "flip_none",
					},
				},
			},
			offset = {
				11,
				8,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			version = 6,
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
			label = "Ammo",
			library_label = "Ammo",
			localizations = {},
			member_id = "ammo_2",
			name = "ammo_2",
			nodes = {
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
					id = "ammo_reserve",
					label = "Ammo Reserve",
					offset = {
						-214,
						260,
					},
					style = {
						align = "center_left",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 20,
						segment_order = {
							1,
							2,
						},
						separator = "/",
						shadow = true,
						shrink_to_fit = true,
						size = {
							97,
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
					id = "text_3",
					label = "Ammo Total Percent",
					offset = {
						-214,
						237,
					},
					style = {
						align = "center_left",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 20,
						shadow = true,
						size = {
							77,
							16,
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
					id = "reserves_icon",
					label = "Reserves Icon",
					offset = {
						-216,
						206,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							23,
							23,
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
					id = "magazine_copy",
					label = "Magazine",
					offset = {
						-216,
						162,
					},
					style = {
						align = "top_left",
						color = {
							255,
							211,
							221,
							210,
						},
						font_size = 37,
						segment_order = {
							1,
							3,
						},
						separator = "/",
						shadow = true,
						shrink_to_fit = true,
						size = {
							97,
							38,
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
			},
			offset = {
				602,
				187,
			},
			rate_cap = "data",
			save_name = "ammo",
			screen_anchor = "bottom_right",
			version = 6,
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
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Equipment",
			library_label = "Available",
			localizations = {},
			member_id = "available",
			name = "equipment",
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
												field = "stimms.stimm_is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "false",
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
					id = "stimm",
					label = "Stimm",
					offset = {
						764,
						412,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							53,
							53,
						},
						visible = false,
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(2, false, my.equipment.ranged_special_active)",
								kind = "code",
							},
							material = {
								field = "equipment.ranged_icon",
								kind = "source",
								source = "player_1",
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
					id = "rect_2",
					label = "Ranged",
					offset = {
						826,
						411,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							120,
							46,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(3, false)",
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
											op = "false",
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
					id = "pocketable",
					label = "Pocketable",
					offset = {
						753,
						350,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							76,
							62,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								body = "color = block.state.get_color(1, false, my.equipment.melee_special_active)",
								kind = "code",
							},
							material = {
								field = "equipment.melee_icon",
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
											op = "false",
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
					id = "melee",
					label = "Melee",
					offset = {
						824,
						356,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							120,
							48,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "equiped_frame",
					label = "Equiped Frame",
					offset = {
						487,
						356,
					},
					style = {
						color = {
							255,
							162,
							195,
							147,
						},
						size = {
							260,
							107,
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
					id = "blitz_icon_not_using_charges_copy",
					label = "Blitz Icon (not using charges)",
					offset = {
						562,
						363,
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
					id = "device_equiped_copy",
					label = "Device Equiped",
					offset = {
						562,
						352,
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
					id = "stimm_equiped",
					label = "Stimm Equiped",
					offset = {
						562,
						363,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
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
								body = "color = block.state.get_color(3, true)",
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
					id = "pocketable_equiped",
					label = "Pocketable Equiped",
					offset = {
						549,
						363,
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
								field = "equipment.ranged_icon",
								kind = "source",
								source = "player_1",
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
					id = "ranged_equiped",
					label = "Ranged Equiped",
					offset = {
						487,
						356,
					},
					style = {
						color = {
							255,
							111,
							0,
							254,
						},
						size = {
							260,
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
								body = "color = block.state.get_color(1, true, my.equipment.melee_special_active)",
								kind = "code",
							},
							material = {
								field = "equipment.melee_icon",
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
					id = "melee_equiped",
					label = "Melee  Equiped",
					offset = {
						487,
						356,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							260,
							104,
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
					id = "rect_1_copy_copy_copy",
					offset = {
						832,
						433,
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
					id = "rect_1_copy_2_copy",
					offset = {
						832,
						433,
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
					id = "full_auto_copy",
					label = "Full Auto",
					offset = {
						825,
						429,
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
				0,
				0,
			},
			save_name = "available",
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			script = {
				body = "setup({\
    full_auto_mod = get_mod(\"FullAuto\"),\
    full_auto = function()\
        if block.state.full_auto_mod and block.state.full_auto_mod:is_enabled() then \
            return block.state.full_auto_mod.hud_firemode_state()\
        else\
            return false\
        end\
    end,\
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
			version = 6,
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
	},
	kind = "folder",
	label = "Equipment Panel",
	mod_version = 6,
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
	},
}