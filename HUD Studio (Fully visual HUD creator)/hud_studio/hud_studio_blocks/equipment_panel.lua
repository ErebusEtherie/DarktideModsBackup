return {
	blocks = {
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1440,
			},
			label = "Ranged",
			localizations = {},
			member_id = "ranged",
			name = "ranged_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								alpha = 15,
								kind = "variable",
								scope = "group",
								variable = "theme_color",
							},
						},
					},
					id = "gradient",
					label = "Gradient",
					offset = {
						982,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							226,
							51,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "icon_color",
							},
						},
					},
					id = "border",
					label = "Border",
					offset = {
						1204,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							4,
							51,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "icon_color",
							},
							material = {
								field = "equipment.icon",
								kind = "source",
								options = {
									weapon = "ranged",
								},
								source = "player_1",
							},
							size = {
								anchor = "right",
								body = "\
size_delta = workspace.icon_shrink(sources.player_1.equipment.ranged_is_equipped)",
								delta = true,
								kind = "code",
							},
						},
					},
					id = "icon",
					label = "Icon",
					offset = {
						1016,
						509,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							192,
							64,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "text_color_fade",
							},
							text = {
								body = "setup({ zs = str.rich_text_style({ color = {150, vars.text_color_fade[2], vars.text_color_fade[3], vars.text_color_fade[4] } }) })\
\
text = str.pad_number(sources.player_1.equipment.ammo_reserve, 2, state.zs)",
								kind = "code",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_mag_max",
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
					id = "reserve",
					label = "Reserve",
					offset = {
						973,
						541,
					},
					style = {
						align = "center_right",
						color = {
							255,
							255,
							255,
							255,
						},
						font_size = 20,
						font_type = "machine_medium",
						shadow = true,
						shadow_lightness = 5,
						shadow_mode = "text",
						shadow_opacity = 75,
						size = {
							52,
							31,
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
								kind = "variable",
								variable = "text_color",
							},
							opacity = {
								kind = "fixed",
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
												field = "equipment.ammo_mag_max",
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
					id = "mag",
					label = "Mag",
					offset = {
						973,
						518,
					},
					style = {
						align = "center_right",
						color = {
							255,
							255,
							255,
							255,
						},
						font_size = 30,
						font_type = "machine_medium",
						shadow = true,
						shadow_lightness = 5,
						shadow_mode = "text",
						shadow_opacity = 75,
						size = {
							52,
							31,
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
				22,
				113,
			},
			scale = {
				body = "\
state.scale = anim.approach(state.scale, sources.player_1.equipment.ranged_is_equipped and 1.475 or 1, 20)\
\
scale = state.scale",
				kind = "code",
				value = 1,
			},
			scale_anchor = "bottom_right",
			screen_anchor = "bottom_right",
			variables = {
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_reserve_percent",
												kind = "source",
												source = "player_1",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 15,
											},
										},
									},
								},
								value = {
									255,
									255,
									67,
									67,
								},
							},
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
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
								value = {
									255,
									255,
									255,
									255,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "text_color",
					label = "Text Color",
					type = "color",
				},
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ammo_reserve_percent",
												kind = "source",
												source = "player_1",
											},
											op = "<",
											rhs = {
												kind = "fixed",
												value = 15,
											},
										},
									},
								},
								value = {
									255,
									255,
									67,
									67,
								},
							},
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 70,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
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
								value = {
									255,
									123,
									123,
									123,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "text_color_fade",
					label = "Text Color Fade",
					type = "color",
				},
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.ranged_is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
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
								read = {
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									255,
									255,
									255,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "icon_color",
					label = "Icon Color",
					type = "color",
				},
			},
			version = 8,
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1440,
			},
			label = "Melee",
			library_label = "block_1 copy",
			localizations = {},
			member_id = "melee",
			name = "melee_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								alpha = 15,
								kind = "variable",
								scope = "group",
								variable = "theme_color",
							},
						},
					},
					id = "gradient",
					label = "Gradient",
					offset = {
						982,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							226,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "icon_color",
							},
						},
					},
					id = "border",
					label = "Border",
					offset = {
						1204,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							4,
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
								kind = "variable",
								variable = "icon_color",
							},
							material = {
								field = "equipment.icon",
								kind = "source",
								options = {
									weapon = "melee",
								},
								source = "player_1",
							},
							size = {
								anchor = "right",
								body = "\
size_delta = workspace.icon_shrink(sources.player_1.equipment.melee_is_equipped)",
								delta = true,
								kind = "code",
							},
						},
					},
					id = "icon",
					label = "Icon",
					offset = {
						1016,
						509,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							192,
							64,
						},
					},
					type = "rect",
					values = {},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "text_color",
							},
							segment_color2 = {
								kind = "fixed",
							},
							text = {
								field = "equipment.melee_special_charges",
								kind = "source",
								source = "player_1",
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
											op = "match",
											rhs = {
												kind = "fixed",
												value = "dual_shivs_p1_m2|dual_shivs_p1_m1",
											},
										},
									},
								},
								kind = "conditions",
							},
						},
					},
					id = "melee_ammo",
					label = "Melee Ammo",
					offset = {
						978,
						525,
					},
					style = {
						align = "center_right",
						color = {
							255,
							255,
							255,
							255,
						},
						font_size = 30,
						font_type = "machine_medium",
						segment_order = {
							2,
							1,
						},
						segment_size2 = 50,
						shadow = true,
						size = {
							49,
							31,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						text = "Text",
						text2 = "x ",
						value_mode = "chain",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "icon_color",
							},
							material = {
								field = "equipment.ammo_icon",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "melee_ammo_icon",
					label = "Melee Ammo Icon",
					offset = {
						992,
						525,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							5,
							29,
						},
					},
					type = "rect",
					values = {},
				},
			},
			offset = {
				22,
				23,
			},
			save_name = "block_1_copy",
			scale = {
				body = "\
state.scale = anim.approach(state.scale, sources.player_1.equipment.melee_is_equipped and 1.475 or 1, 20)\
\
scale = state.scale",
				kind = "code",
				value = 1,
			},
			scale_anchor = "top_right",
			screen_anchor = "bottom_right",
			shift = {
				body = "setup({ shift = { 0, 0 } })\
\
local should_shift = sources.player_1.blitz.is_equipped or sources.player_1.stimms.stimm_is_equipped\
\
state.shift[2] = anim.approach(state.shift[2], should_shift and 30 or 0, 20)\
\
shift = state.shift",
				kind = "code",
			},
			variables = {
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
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
									},
								},
								read = {
									kind = "variable",
									lightness = 160,
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "text_color",
					label = "Text Color",
					type = "color",
				},
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "equipment.melee_is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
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
									},
								},
								read = {
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									255,
									255,
									255,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "icon_color",
					label = "Icon Color",
					type = "color",
				},
			},
			version = 8,
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1440,
			},
			label = "Blitz",
			localizations = {},
			member_id = "blitz",
			name = "blitz_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								alpha = 15,
								kind = "variable",
								scope = "group",
								variable = "theme_color",
							},
						},
					},
					id = "gradient",
					label = "Gradient",
					offset = {
						982,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							226,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "icon_color",
							},
						},
					},
					id = "border",
					label = "Border",
					offset = {
						1204,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							4,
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
								kind = "variable",
								variable = "icon_color",
							},
							material = {
								field = "blitz.icon",
								kind = "source",
								source = "player_1",
							},
							shift = {
								kind = "fixed",
							},
							size = {
								anchor = "right",
								body = "\
size_delta = workspace.icon_shrink(sources.player_1.blitz.is_equipped)",
								delta = true,
								kind = "code",
							},
						},
					},
					id = "icon",
					label = "Icon",
					offset = {
						1144,
						510,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							63,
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
								kind = "variable",
								variable = "text_color",
							},
							text = {
								field = "blitz.count",
								kind = "source",
								source = "player_1",
							},
							visible = {
								field = "blitz.uses_charges",
								kind = "source",
								source = "player_1",
							},
						},
					},
					id = "special_charges",
					label = "Special Charges",
					offset = {
						1101,
						525,
					},
					style = {
						align = "center_right",
						color = {
							255,
							255,
							255,
							255,
						},
						font_size = 30,
						font_type = "machine_medium",
						segment_order = {
							2,
							1,
						},
						segment_size2 = 50,
						shadow = true,
						size = {
							49,
							31,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						opacity = 1,
						text = "Text",
						text2 = "x ",
					},
				},
			},
			offset = {
				23,
				-37,
			},
			opacity = {
				kind = "thresholds",
				thresholds = {
					current = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "blitz.count",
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
						value = false,
					},
					list = {
						{
							number = 0.75,
							pct = 0,
						},
					},
					max = {
						kind = "fixed",
						value = 100,
					},
					payload = "number",
					scale = "boolean",
				},
				value = 1,
			},
			scale = {
				body = "\
state.scale = anim.approach(state.scale, sources.player_1.blitz.is_equipped and 1.475 or 1, 20)\
\
scale = state.scale",
				kind = "code",
				value = 1,
			},
			scale_anchor = "top_right",
			screen_anchor = "bottom_right",
			shift = {
				body = "setup({ shift = { 0, 0 } })\
\
local should_shift = sources.player_1.stimms.stimm_is_equipped\
\
local y = state.shift[2]\
\
if should_shift or y ~= 30 or y ~= 0 then\
    state.shift[2] = anim.approach(y, should_shift and 30 or 0, 20)\
end\
\
shift = state.shift",
				kind = "code",
			},
			variables = {
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.count",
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
								value = {
									255,
									255,
									67,
									67,
								},
							},
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
									},
								},
								value = {
									255,
									255,
									255,
									255,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "text_color",
					label = "Text Color",
					type = "color",
				},
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "blitz.is_equipped",
												kind = "source",
												source = "player_1",
											},
											op = "true",
										},
									},
								},
								read = {
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									255,
									255,
									255,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "icon_color",
					label = "Icon Color",
					type = "color",
				},
			},
			version = 8,
		},
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 0.75,
			design_resolution = {
				2560,
				1440,
			},
			label = "Stimms",
			localizations = {},
			member_id = "stimms",
			name = "stimms_2",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								alpha = 15,
								kind = "variable",
								scope = "group",
								variable = "theme_color",
							},
						},
					},
					id = "gradient",
					label = "Gradient",
					offset = {
						982,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							226,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/gradients/gradient_horizontal",
					},
				},
				{
					callbacks = {
						value = {
							color = {
								kind = "variable",
								variable = "icon_color",
							},
						},
					},
					id = "border",
					label = "Border",
					offset = {
						1204,
						516,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							4,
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
								kind = "variable",
								variable = "icon_color",
							},
							material = {
								field = "stimms.icon",
								kind = "source",
								source = "player_1",
							},
							size = {
								anchor = "right",
								body = "\
size_delta = workspace.icon_shrink(sources.player_1.stimms.stimm_is_equipped)",
								delta = true,
								kind = "code",
							},
						},
					},
					id = "icon",
					label = "Icon",
					offset = {
						1146,
						512,
					},
					style = {
						color = {
							255,
							166,
							192,
							147,
						},
						size = {
							59,
							58,
						},
					},
					type = "rect",
					values = {},
				},
			},
			offset = {
				23,
				-97,
			},
			scale = {
				body = "\
state.scale = anim.approach(state.scale, sources.player_1.stimms.stimm_is_equipped and 1.475 or 1, 20)\
\
scale = state.scale",
				kind = "code",
				value = 1,
			},
			scale_anchor = "top_right",
			screen_anchor = "bottom_right",
			shift = {
				kind = "fixed",
			},
			variables = {
				{
					binding = {
						cases = {
							{
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "stimms.stimm_is_equipped",
												kind = "source",
												source = "player_1",
											},
											negate = true,
											op = "true",
										},
									},
								},
								read = {
									alpha = 75,
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									166,
									192,
									147,
								},
							},
							{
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
										},
									},
								},
								read = {
									kind = "variable",
									scope = "group",
									variable = "theme_color",
								},
								value = {
									255,
									255,
									255,
									255,
								},
							},
						},
						kind = "cases",
						value = {
							255,
							166,
							192,
							147,
						},
					},
					id = "icon_color",
					label = "Icon Color",
					type = "color",
				},
			},
			version = 8,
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
	kind = "folder",
	label = " Vanilla Equipment Panel",
	mod_version = 2,
	summary = "Faithful 1:1 recreation of the vanilla Equipment Panel. Use 'Theme Color' to recolor the whole panel.\
\
Add to canvas and reposition it to where you wish. Scaling may be tricky, as each element dynamically shifts sizes depending on the equipped slot.\
\
Remember to `Duplicate` if you want to edit!",
	tags = {
		"Vanilla",
		"Equipment",
	},
	variables = {
		{
			binding = {
				kind = "fixed",
				value = {
					255,
					166,
					192,
					147,
				},
			},
			exposed = true,
			id = "theme_color",
			label = "Theme Color",
			type = "color",
		},
	},
}