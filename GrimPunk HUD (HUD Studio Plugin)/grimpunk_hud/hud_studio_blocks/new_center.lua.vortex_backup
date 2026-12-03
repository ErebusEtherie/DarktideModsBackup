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
			label = "Buff Frame",
			localizations = {},
			member_id = "buff_frame",
			name = "buff_frame",
			nodes = {
				{
					id = "rect_2",
					offset = {
						-37,
						-32,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							254,
							3,
						},
						visible = false,
					},
					type = "rect",
					values = {},
				},
				{
					id = "rect_1",
					offset = {
						-22,
						-83,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
						},
						size = {
							225,
							48,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						opacity = 0.14999999999999999,
					},
				},
				{
					id = "rect_1_copy",
					offset = {
						-38,
						-89,
					},
					style = {
						color = {
							255,
							120,
							104,
							89,
						},
						size = {
							255,
							58,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/textures/icons/items/frames/default",
					},
				},
				{
					id = "rect_1_copy_copy_copy_copy",
					offset = {
						-43,
						-98,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							266,
							75,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_medium",
						opacity = 1,
					},
				},
				{
					id = "rect_2_copy",
					offset = {
						216,
						-77,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							1,
							40,
						},
						visible = false,
					},
					type = "rect",
					values = {
						opacity = 1,
					},
				},
			},
			offset = {
				-89,
				417,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
			version = 6,
			visible = {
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
			label = "Until Death",
			library_label = "Until Death",
			localizations = {},
			member_id = "until_death_2",
			name = "until_death_2",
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "frame_copy_2",
					label = "Frame",
					offset = {
						-280,
						-5,
					},
					style = {
						color = {
							255,
							195,
							155,
							118,
						},
						size = {
							69,
							135,
						},
						visible = false,
					},
					type = "rect",
					values = {
						clip_amount = 51,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "background_copy_copy",
					label = "Background",
					offset = {
						-279,
						17,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							47,
							93,
						},
						visible = false,
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "background_copy_copy_copy",
					label = "Background",
					offset = {
						-279,
						17,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							47,
							93,
						},
						visible = false,
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								field = "keystone.active_progress_percent",
								kind = "source",
								source = "talents",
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "regen_bar",
					label = "Regen Bar",
					offset = {
						-276,
						21,
					},
					style = {
						color = {
							255,
							138,
							0,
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
						orientation = "semicircle_right",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						segments = 1,
						shape = "curved",
						size = {
							42,
							84,
						},
						thickness = 0.050000000000000003,
						visible = false,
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "background_copy_copy_copy_copy",
					label = "Background",
					offset = {
						-280,
						13,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							51,
							101,
						},
						visible = false,
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 0.69999999999999996,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								field = "keystone.active_progress_percent",
								kind = "source",
								source = "talents",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "regen_bar_copy",
					label = "Regen Bar",
					offset = {
						-276,
						21,
					},
					style = {
						color = {
							255,
							138,
							0,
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
						orientation = "semicircle_right",
						outline_color = {
							0,
							0,
							0,
							0,
						},
						outline_thickness = 0,
						segments = 1,
						shape = "curved",
						size = {
							42,
							84,
						},
						thickness = 0.014999999999999999,
						visible = false,
					},
					type = "progress_bar",
					values = {
						current = 100,
						max = 100,
						opacity = 0.69999999999999996,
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "dropshadow",
					label = "Dropshadow",
					offset = {
						-318,
						23,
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
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 0.40000000000000002,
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
						-317,
						24,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							77,
							77,
						},
						visible = false,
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "rect_1_copy_copy_copy_copy_3",
					offset = {
						-259,
						57,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
						},
						visible = false,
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
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "rect_1_copy_copy_copy_copy_3_copy",
					offset = {
						-292,
						11,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
						},
						visible = false,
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
							clip = {
								kind = "code",
							},
							color = {
								kind = "fixed",
							},
							material = {
								body = "setup({\
    \
    descriptor = {\
        material = \"content/ui/materials/icons/talents/hud/combat_container\",\
        values = {\
            mask = \"content/ui/textures/frames/horde/circle_frame_horde_mask\",\
            ramp = \"content/ui/textures/color_ramps/talent_keystone\",\
            talent_icon = \"\",\
            progress = 1\
        }\
    },\
})\
state.descriptor.values.talent_icon = sources.talents.keystone.icon.values.talent_icon\
state.descriptor.values.progress = sources.talents.keystone.active_progress_percent/100\
material = state.descriptor",
								kind = "code",
							},
							opacity = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "keystone.stacks",
										kind = "source",
										source = "talents",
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
												field = "keystone.equipped",
												kind = "source",
												source = "talents",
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
					id = "keystone_icon",
					label = "Keystone Icon",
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
						visible = false,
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
						-304,
						38,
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
						opacity = 0.20000000000000001,
						rotation = 0,
					},
				},
				{
					callbacks = {
						value = {
							clip = {
								body = "\
local frac = sources.talents.keystone_2.cooldown_progress_percent/100\
-- function UV.clip_bottom(frac)\
clip = { { 0, 1 - frac }, { 1, 1 } }",
								kind = "code",
							},
							size = {
								anchor = "bottom",
								body = "local r = sources.talents.keystone_2.cooldown_progress_percent/100\
local h = 53*r\
size = {53, h}",
								kind = "code",
							},
						},
					},
					id = "rect_1",
					offset = {
						-306,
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
							53,
							53,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/icons/talents/zealot_2/zealot_2_base_2",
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
												field = "keystone_2.cooldown_seconds",
												kind = "source",
												source = "talents",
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
					id = "screen_2_copy_copy_copy_2_copy_copy_copy",
					label = "Screen",
					offset = {
						-302,
						43,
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
								field = "keystone_2.cooldown_seconds",
								kind = "source",
								source = "talents",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "keystone_2.cooldown_seconds",
												kind = "source",
												source = "talents",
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
					id = "stack_time",
					label = "Stack Time",
					offset = {
						-303,
						56,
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
												field = "zealot_resist_death.is_on_cooldown",
												kind = "source",
												source = "talents",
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
						-309,
						33,
					},
					style = {
						color = {
							255,
							255,
							105,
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
								kind = "fixed",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "zealot_resist_death.is_on_cooldown",
												kind = "source",
												source = "talents",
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
						-307,
						34,
					},
					style = {
						color = {
							255,
							255,
							105,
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
					id = "rect_1_copy_3",
					offset = {
						-280,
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
							53,
							102,
						},
						visible = false,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_3_copy",
					offset = {
						-276,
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
							49,
							102,
						},
					},
					type = "rect",
					values = {
						clip_amount = 46,
						clip_mode = "clip_right",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = 0,
					},
				},
			},
			offset = {
				118,
				131,
			},
			save_name = "until_death",
			scale_anchor = "origin",
			screen_anchor = "bottom",
			script = {
				body = "\
-- function UV.none()\
--     return { { 0, 0 }, { 1, 1 } }\
-- end\
-- function UV.flip_x()\
--     return { { 1, 0 }, { 0, 1 } }\
-- end\
-- function UV.flip_y()\
--     return { { 0, 1 }, { 1, 0 } }\
-- end\
-- function UV.flip_xy()\
--     return { { 1, 1 }, { 0, 0 } }\
-- end\
\
-- -- clipping\
\
-- function UV.clip_left(frac)\
--     return { { 0, 0 }, { frac, 1 } }\
-- end\
-- function UV.clip_right(frac)\
--     return { { 1 - frac, 0 }, { 1, 1 } }\
-- end\
-- function UV.clip_top(frac)\
--     return { { 0, 0 }, { 1, frac } }\
-- end\
-- function UV.clip_bottom(frac)\
--     return { { 0, 1 - frac }, { 1, 1 } }\
-- end\
-- function UV.clip_center(w, h)\
--     return { { (1 - w) * 0.5, (1 - h) * 0.5 }, { (1 + w) * 0.5, (1 + h) * 0.5 } }\
-- end",
			},
			version = 6,
			visible = {
				conditions = {
					rows = {
						{
							join = "and",
							lhs = {
								field = "zealot_resist_death.equipped",
								kind = "source",
								source = "talents",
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
			label = "Visual Junk",
			localizations = {},
			member_id = "visual_junk",
			name = "visual_junk",
			nodes = {
				{
					id = "rect_1",
					offset = {
						32,
						-106,
					},
					style = {
						color = {
							255,
							40,
							33,
							30,
						},
						size = {
							38,
							36,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "orbmech_2_copy_2_copy",
					label = "Orbmech 2",
					offset = {
						42,
						-125,
					},
					style = {
						color = {
							255,
							142,
							114,
							103,
						},
						size = {
							58,
							81,
						},
					},
					type = "rect",
					values = {
						clip_amount = 69,
						clip_amount_y = 81,
						clip_mode = "clip_top_left",
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						uv = "flip_none",
					},
				},
				{
					id = "rect_3_copy",
					offset = {
						-132,
						-102,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							160,
							46,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_left",
						material = "content/ui/textures/frames/horde/horde_buff_boon_selected",
					},
				},
				{
					id = "orbmech_2",
					label = "Orbmech 2",
					offset = {
						-131,
						-194,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							107,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						uv = "flip_x",
					},
				},
				{
					id = "orbmech_2_copy_2",
					label = "Orbmech 2",
					offset = {
						23,
						-194,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							107,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						uv = "flip_none",
					},
				},
				{
					id = "orbmech_2_copy_copy",
					label = "Orbmech 2",
					offset = {
						12,
						-199,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							71,
							71,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/screen/metal_01_lower",
						uv = "flip_y",
					},
				},
				{
					id = "mech",
					label = "Mech",
					offset = {
						-84,
						-199,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							71,
							71,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/screen/metal_01_lower",
						uv = "flip_xy",
					},
				},
				{
					id = "rect_2_copy_2",
					offset = {
						-16,
						-256,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							146,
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
					id = "rect_2",
					offset = {
						-131,
						-256,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							146,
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
				0,
				399,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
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
			label = "Stamina",
			localizations = {},
			member_id = "stamina",
			name = "stamina",
			nodes = {
				{
					id = "backfill",
					label = "Backfill",
					offset = {
						-37,
						-173,
					},
					style = {
						color = {
							255,
							54,
							54,
							54,
						},
						size = {
							75,
							75,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_bottom_right",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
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
									list = {
										{
											color = {
												255,
												212,
												0,
												0,
											},
											pct = 0,
										},
										{
											color = {
												255,
												244,
												255,
												243,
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
					id = "stamina_bar",
					label = "Stamina bar",
					offset = {
						-56,
						-179,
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
						rotation = 45,
						segment_gap = 0,
						segments = 1,
						shape = "curved",
						size = {
							57,
							57,
						},
						thickness = 0.25,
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
						-57,
						-172,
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
						-42,
						-168,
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
						clip_amount = 50,
						clip_amount_y = 46,
						clip_mode = "clip_bottom_right",
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_empty",
						opacity = 1,
						rotation = -47,
					},
				},
				{
					id = "dropshadow_copy_copy",
					label = "Dropshadow",
					offset = {
						-28,
						-177,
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
					values = {
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_empty",
						opacity = 1,
						rotation = 45,
					},
				},
				{
					id = "bottom_frame_copy_copy",
					label = "Bottom Frame",
					offset = {
						-49,
						-158,
					},
					style = {
						color = {
							255,
							130,
							140,
							151,
						},
						size = {
							129,
							90,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 44,
						clip_mode = "clip_top_right",
						material = "content/ui/textures/frames/havoc_ranks/havoc_rank_1",
						rotation = -45,
						uv = "flip_y",
					},
				},
				{
					id = "rect_1_copy_copy_copy_copy",
					offset = {
						14,
						-148,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							46,
							22,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 135,
						uv = "flip_y",
					},
				},
				{
					id = "rect_1_copy_copy_copy",
					offset = {
						-17,
						-137,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							46,
							22,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "rect_1_copy_copy_copy_copy_2",
					offset = {
						-61,
						-148,
					},
					style = {
						color = {
							255,
							122,
							103,
							84,
						},
						size = {
							46,
							22,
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
						-92,
						-131,
					},
					style = {
						color = {
							255,
							130,
							140,
							151,
						},
						size = {
							229,
							159,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 44,
						clip_mode = "clip_top_right",
						material = "content/ui/textures/frames/havoc_ranks/havoc_rank_1",
						rotation = -46,
						uv = "flip_y",
					},
				},
				{
					id = "rect_2",
					offset = {
						-126,
						-88,
					},
					style = {
						color = {
							255,
							130,
							107,
							85,
						},
						size = {
							255,
							26,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/horizontal_frame_big_upper",
					},
				},
			},
			offset = {
				-1,
				404,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
			version = 6,
			visible = {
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
					id = "background_copy_copy",
					label = "Background",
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
								field = "keystone.active_progress_percent",
								kind = "source",
								source = "talents",
							},
							max = {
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
					id = "regen_bar",
					label = "Regen Bar",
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
							current = {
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
					id = "regen_bar_copy",
					label = "Regen Bar",
					offset = {
						-321,
						67,
					},
					style = {
						color = {
							255,
							138,
							0,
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
							42,
						},
						thickness = 0.014999999999999999,
						visible = false,
					},
					type = "progress_bar",
					values = {
						current = 100,
						max = 100,
						opacity = 1,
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
					id = "rect_1",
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "rect_1_copy_3_copy",
					offset = {
						-305,
						102,
					},
					style = {
						color = {
							255,
							170,
							142,
							115,
						},
						size = {
							49,
							49,
						},
					},
					type = "rect",
					values = {
						clip_amount = 35,
						clip_mode = "clip_bottom_left",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 0.80000000000000004,
						rotation = 45,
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
					id = "rect_1_copy_copy_copy_copy_3_copy_copy",
					offset = {
						-290,
						44,
					},
					style = {
						color = {
							255,
							162,
							146,
							131,
						},
						size = {
							58,
							24,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 1,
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
					id = "rect_1_copy_copy_copy_copy_3_copy_copy_copy",
					offset = {
						-334,
						51,
					},
					style = {
						color = {
							255,
							162,
							146,
							131,
						},
						size = {
							58,
							16,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 91,
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 1,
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
					id = "rect_3_copy_copy_copy",
					offset = {
						-280,
						34,
					},
					style = {
						color = {
							255,
							213,
							193,
							184,
						},
						size = {
							117,
							42,
						},
					},
					type = "rect",
					values = {
						clip_amount = 35,
						clip_mode = "clip_right",
						material = "content/ui/textures/frames/horde/horde_buff_boon_granted",
						opacity = 1,
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-126,
						1,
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
					id = "rect_1_copy_2",
					offset = {
						-312,
						120,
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
					id = "screen_2_copy_copy_copy",
					label = "Screen",
					offset = {
						-305,
						127,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_2_copy_copy_copy_copy",
					label = "Screen",
					offset = {
						-312,
						120,
					},
					style = {
						color = {
							255,
							181,
							255,
							192,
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
										field = "keystone.stacks",
										kind = "source",
										source = "talents",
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
								field = "keystone.stacks",
								kind = "source",
								source = "talents",
							},
							text3 = {
								field = "keystone.max_stacks",
								kind = "source",
								source = "talents",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "keystone.equipped",
												kind = "source",
												source = "talents",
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
						-305,
						128,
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
							49,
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
					id = "rect_1_copy",
					offset = {
						-314,
						95,
					},
					style = {
						color = {
							255,
							172,
							153,
							135,
						},
						size = {
							68,
							32,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						uv = "flip_y",
					},
				},
				{
					id = "------------------------------------------------------------------_copy_2_copy",
					label = "------------------------------------------------------------------",
					offset = {
						-126,
						2,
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
								body = "setup({\
    \
    descriptor = {\
        material = \"content/ui/materials/icons/talents/hud/combat_container\",\
        values = {\
            mask = \"content/ui/textures/frames/horde/circle_frame_horde_mask\",\
            ramp = \"content/ui/textures/color_ramps/talent_keystone\",\
            talent_icon = \"\",\
            progress = 1\
        }\
    },\
})\
state.descriptor.values.talent_icon = sources.talents.keystone.icon.values.talent_icon\
state.descriptor.values.progress = sources.talents.keystone.active_progress_percent/100\
material = state.descriptor",
								kind = "code",
							},
							opacity = {
								kind = "thresholds",
								thresholds = {
									current = {
										field = "keystone.stacks",
										kind = "source",
										source = "talents",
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
												field = "keystone.equipped",
												kind = "source",
												source = "talents",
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
					id = "keystone_icon",
					label = "Keystone Icon",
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
										field = "keystone.stacks",
										kind = "source",
										source = "talents",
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
												0,
												226,
												213,
												255,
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
						-304,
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
							52,
							52,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/textures/icons/talents/menu/talent_default_mask",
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
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "screen_2_copy_copy_copy_2_copy_copy_copy",
					label = "Screen",
					offset = {
						-302,
						43,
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
								kind = "thresholds",
								thresholds = {
									current = {
										field = "keystone.active_progress_percent",
										kind = "source",
										source = "talents",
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
								field = "keystone.stack_seconds",
								kind = "source",
								source = "talents",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "keystone.stack_seconds",
												kind = "source",
												source = "talents",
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
					id = "stack_time",
					label = "Stack Time",
					offset = {
						-303,
						56,
					},
					style = {
						align = "center_center",
						color = {
							255,
							255,
							20,
							20,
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
												field = "keystone.stacks",
												kind = "source",
												source = "talents",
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
												field = "keystone.stacks",
												kind = "source",
												source = "talents",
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
			},
			offset = {
				278,
				264,
			},
			save_name = "keystone",
			scale_anchor = "origin",
			screen_anchor = "bottom",
			version = 6,
			visible = {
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
			name = "blitz_2",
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
					id = "frame_copy_2",
					label = "Frame",
					offset = {
						-280,
						-5,
					},
					style = {
						color = {
							255,
							195,
							155,
							118,
						},
						size = {
							69,
							135,
						},
					},
					type = "rect",
					values = {
						clip_amount = 51,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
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
					id = "background_copy_copy",
					label = "Background",
					offset = {
						-279,
						17,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							47,
							93,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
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
					id = "background_copy_copy_copy",
					label = "Background",
					offset = {
						-279,
						17,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							47,
							93,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 1,
					},
				},
				{
					callbacks = {
						value = {
							current = {
								body = "current = my.blitz.progress_percent_to_next_charge+20",
								kind = "code",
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
						-276,
						22,
					},
					style = {
						color = {
							255,
							148,
							206,
							42,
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
						segments = 1,
						shape = "curved",
						size = {
							41,
							82,
						},
						thickness = 0.050000000000000003,
					},
					type = "progress_bar",
					values = {
						current = 60,
						max = 120,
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
					id = "background_copy_copy_copy_copy",
					label = "Background",
					offset = {
						-280,
						13,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							51,
							101,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 0.69999999999999996,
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
					id = "dropshadow",
					label = "Dropshadow",
					offset = {
						-318,
						23,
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
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 0.40000000000000002,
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
					id = "dropshadow_copy",
					label = "Dropshadow",
					offset = {
						-317,
						24,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							77,
							77,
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
							current = {
								body = "current = my.blitz.progress_percent_to_next_charge+20",
								kind = "code",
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
					id = "regen_bar_copy",
					label = "Regen Bar",
					offset = {
						-278,
						21,
					},
					style = {
						color = {
							255,
							148,
							206,
							42,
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
						segments = 1,
						shape = "curved",
						size = {
							44,
							85,
						},
						thickness = 0.014999999999999999,
					},
					type = "progress_bar",
					values = {
						current = 120,
						max = 120,
						opacity = 0.69999999999999996,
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
					id = "rect_1_copy_copy_copy_copy_3",
					offset = {
						-259,
						57,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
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
					id = "rect_1_copy_copy_copy_copy_3_copy",
					offset = {
						-292,
						11,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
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
						-304,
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
								kind = "thresholds",
								thresholds = {
									current = {
										kind = "fixed",
										value = 0,
									},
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
									max = {
										kind = "fixed",
										value = 100,
									},
									payload = "color",
									scale = "percent",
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
						-301,
						41,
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
						-301,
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
						-301,
						36,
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
						-304,
						38,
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
						-309,
						33,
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
						-307,
						34,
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
					id = "rect_1_copy",
					offset = {
						-313,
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
							9,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/end_of_round/currency_holder",
						rotation = 219,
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
					id = "held_circle_2",
					label = "Held Circle",
					offset = {
						-307,
						36,
					},
					style = {
						color = {
							255,
							162,
							222,
							51,
						},
						size = {
							55,
							55,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_marker",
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
					id = "held_circle",
					label = "Held Circle",
					offset = {
						-309,
						34,
					},
					style = {
						color = {
							255,
							162,
							222,
							51,
						},
						size = {
							59,
							59,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_marker",
						rotation = 45,
					},
				},
				{
					id = "lense_copy",
					label = "Lense",
					offset = {
						-326,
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
					id = "rect_1_copy_2",
					offset = {
						-304,
						95,
					},
					style = {
						color = {
							255,
							247,
							223,
							201,
						},
						size = {
							51,
							32,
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
							visible = {
								conditions = {
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_2_copy_copy_copy",
					label = "Screen",
					offset = {
						-299,
						102,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
					id = "screen_2_copy_copy_copy_copy",
					label = "Screen",
					offset = {
						-306,
						95,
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
					id = "rect_1_copy",
					offset = {
						-302,
						90,
					},
					style = {
						color = {
							255,
							172,
							153,
							135,
						},
						size = {
							45,
							28,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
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
						-299,
						102,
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
			},
			offset = {
				362,
				196,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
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
					id = "frame_copy_2_2",
					label = "Frame",
					offset = {
						-348,
						-5,
					},
					style = {
						color = {
							255,
							195,
							155,
							118,
						},
						size = {
							69,
							136,
						},
					},
					type = "rect",
					values = {
						clip_amount = 51,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
						opacity = 1,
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
					id = "background_copy_copy_2",
					label = "Background",
					offset = {
						-325,
						16,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							47,
							94,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_left",
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
						opacity = 1,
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
					id = "background_copy_copy_2_copy",
					label = "Background",
					offset = {
						-326,
						16,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							47,
							94,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_left",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 1,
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
						-324,
						22,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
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
							43,
							83,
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
						-324,
						22,
					},
					style = {
						color = {
							255,
							180,
							216,
							183,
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
							43,
							83,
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
					id = "background_copy_copy_2_copy_copy",
					label = "Background",
					offset = {
						-330,
						13,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							51,
							101,
						},
					},
					type = "rect",
					values = {
						clip_amount = 50,
						clip_amount_y = 100,
						clip_mode = "clip_left_center",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						opacity = 0.69999999999999996,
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
					id = "dropshadow_2",
					label = "Dropshadow",
					offset = {
						-320,
						24,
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
						material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
						opacity = 0.40000000000000002,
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
					id = "dropshadow_copy_2",
					label = "Dropshadow",
					offset = {
						-319,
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
							77,
							77,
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
							color = {
								field = "stimms.held_color",
								kind = "source",
								source = "player_1",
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
					id = "highlight_regen_bar",
					label = "Highlight Regen Bar ",
					offset = {
						-325,
						21,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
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
							44,
							85,
						},
						thickness = 0.014999999999999999,
					},
					type = "progress_bar",
					values = {
						current = 60,
						max = 100,
						opacity = 0.69999999999999996,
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
					id = "highlight_active_bar",
					label = "Highlight Active Bar",
					offset = {
						-325,
						21,
					},
					style = {
						color = {
							255,
							180,
							216,
							183,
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
							44,
							85,
						},
						thickness = 0.014999999999999999,
					},
					type = "progress_bar",
					values = {
						current = 60,
						max = 100,
						opacity = 0.59999999999999998,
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
					id = "rect_1_copy_2_copy_2_copy_copy",
					offset = {
						-280,
						87,
					},
					style = {
						color = {
							255,
							202,
							189,
							175,
						},
						size = {
							22,
							36,
						},
					},
					type = "rect",
					values = {
						clip_amount = 73,
						clip_amount_y = 100,
						material = "content/ui/materials/bars/heavy/frame_top",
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
					id = "rect_1_copy_copy_copy_copy_3_copy_2",
					offset = {
						-307,
						90,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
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
					id = "rect_1_copy_copy_copy_copy_3_2",
					offset = {
						-340,
						57,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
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
					id = "rect_1_copy_copy_copy_copy_3_copy_2_copy",
					offset = {
						-308,
						10,
					},
					style = {
						color = {
							255,
							166,
							132,
							98,
						},
						size = {
							40,
							26,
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
									rows = {},
								},
								kind = "conditions",
							},
						},
					},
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
						-305,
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
						-305,
						40,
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
						-305,
						40,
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
						-305,
						38,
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
						-305,
						40,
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
						-305,
						38,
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
						-305,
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
						-305,
						38,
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
						-305,
						40,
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
						-310,
						32,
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
						-308,
						34,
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
						-310,
						32,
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
						-308,
						34,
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
					id = "rect_1",
					offset = {
						-255,
						73,
					},
					style = {
						color = {
							255,
							227,
							227,
							227,
						},
						size = {
							9,
							30,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/end_of_round/currency_holder",
						rotation = -39,
						uv = "flip_y",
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
						-319,
						23,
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
						-306,
						51,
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
				195,
				196,
			},
			scale_anchor = "origin",
			screen_anchor = "bottom",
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
			label = "Ability",
			library_label = "Ability",
			localizations = {},
			member_id = "ability_2",
			name = "ability_2",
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
						-10,
						-286,
					},
					style = {
						color = {
							255,
							132,
							121,
							110,
						},
						size = {
							41,
							24,
						},
					},
					type = "rect",
					values = {
						clip_mode = "clip_right",
						material = "content/ui/materials/dividers/skull_rendered_03_divider",
						rotation = 107,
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
						-48,
						-279,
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
						-43,
						-291,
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
						-58,
						-306,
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
					id = "frame_copy_copy_copy_copy_2",
					label = "Frame",
					offset = {
						-49,
						-297,
					},
					style = {
						color = {
							255,
							194,
							0,
							0,
						},
						size = {
							47,
							47,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_circle_empty",
						opacity = 0.5,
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
					id = "frame_copy_copy_copy_copy_copy_2",
					label = "Frame",
					offset = {
						-51,
						-299,
					},
					style = {
						color = {
							255,
							194,
							0,
							0,
						},
						size = {
							51,
							51,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_circle_empty",
						opacity = 0.34999999999999998,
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
						-58,
						-283,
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
						-45,
						-291,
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
						-50,
						-298,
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
								field = "ability.icon_gray_til_charge",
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
					id = "rect_1_copy",
					label = "Icon",
					offset = {
						-18,
						-244,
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
							59,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							material = {
								field = "ability.icon_gray_til_charge",
								kind = "source",
								source = "player_1",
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
					id = "rect_1_copy_copy",
					label = "Icon",
					offset = {
						-18,
						-244,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							69,
							59,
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
					id = "dropshadow_copy",
					label = "Dropshadow",
					offset = {
						-45,
						-274,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							123,
							123,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame_glow",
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
					id = "circle",
					label = "Circle",
					offset = {
						-136,
						-370,
					},
					style = {
						color = {
							150,
							255,
							190,
							79,
						},
						size = {
							308,
							308,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/end_of_round/reward_background",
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
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "circle_copy",
					label = "Circle",
					offset = {
						-136,
						-370,
					},
					style = {
						color = {
							150,
							191,
							191,
							191,
						},
						size = {
							308,
							308,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/textures/effects/end_of_round/reward_background_01",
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
					id = "circle_2_copy_copy",
					label = "Circle",
					offset = {
						-50,
						-283,
					},
					style = {
						color = {
							141,
							252,
							0,
							0,
						},
						size = {
							133,
							135,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame_selected",
						rotation = 45,
					},
				},
				{
					id = "frame",
					label = "Frame",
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
					id = "centerpoint",
					label = "Centerpoint",
					offset = {
						15,
						-217,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							3,
							3,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/default",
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
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "neutral_light_copy_copy_3",
					label = "Neutral Light",
					offset = {
						50,
						-278,
					},
					style = {
						color = {
							255,
							110,
							186,
							0,
						},
						size = {
							95,
							92,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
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
											negate = true,
											op = "true",
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "neutral_light_2",
					label = "Neutral Light",
					offset = {
						-110,
						-278,
					},
					style = {
						color = {
							255,
							110,
							186,
							0,
						},
						size = {
							95,
							92,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/effects/premium_store/circular_glow",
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
						-106,
						-280,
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
						43,
						-280,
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
						-106,
						-280,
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
						43,
						-280,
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
				-17,
				426,
			},
			save_name = "ability",
			scale_anchor = "origin",
			screen_anchor = "bottom",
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
			version = 6,
		},
	},
	kind = "folder",
	label = "New Center",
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