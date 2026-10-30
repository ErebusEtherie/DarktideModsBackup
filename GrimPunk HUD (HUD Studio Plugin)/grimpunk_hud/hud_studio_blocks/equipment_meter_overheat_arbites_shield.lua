return {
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
	name = "equipment_meter_overheat_arbites_shield",
	nodes = {
		{
			id = "bottom",
			label = "Bottom",
			offset = {
				-118,
				-33,
			},
			style = {
				color = {
					255,
					105,
					105,
					105,
				},
				size = {
					98,
					49,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/dividers/skull_rendered_03_divider",
			},
		},
		{
			id = "top",
			label = "Top",
			offset = {
				-118,
				-231,
			},
			style = {
				color = {
					255,
					105,
					105,
					105,
				},
				size = {
					98,
					49,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/dividers/skull_rendered_03_divider",
				uv = "flip_y",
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
			id = "warning_backpanel",
			label = "Warning backpanel",
			offset = {
				-116,
				-464,
			},
			style = {
				color = {
					255,
					228,
					228,
					228,
				},
				size = {
					92,
					61,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/pricetag",
				rotation = 0,
			},
		},
		{
			id = "warning_backpanel_fill",
			label = "Warning backpanel fill",
			offset = {
				-108,
				-449,
			},
			style = {
				color = {
					255,
					228,
					228,
					228,
				},
				size = {
					75,
					59,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/item_info_upper_slots_2",
				rotation = 0,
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
			id = "frame_color_correction",
			label = "Frame Color Correction",
			offset = {
				-99,
				-450,
			},
			style = {
				color = {
					22,
					230,
					96,
					0,
				},
				size = {
					59,
					58,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
			},
		},
		{
			id = "panel_frame",
			label = "Panel Frame",
			offset = {
				-118,
				-473,
			},
			style = {
				color = {
					255,
					154,
					154,
					154,
				},
				size = {
					96,
					34,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/dividers/horizontal_frame_big_upper",
			},
		},
		{
			id = "backpanel",
			label = "Backpanel",
			offset = {
				-101,
				-185,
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
					159,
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
			group = 3,
			id = "warning_frame_copy",
			label = "Warning Frame",
			offset = {
				-309,
				-481,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
			},
		},
		{
			group = 3,
			id = "reflector",
			label = "Reflector",
			offset = {
				-301,
				-472,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/interactions/frames/pulse_effect",
			},
		},
		{
			group = 3,
			id = "bulb_dropshadow",
			label = "Bulb Dropshadow",
			offset = {
				-294,
				-464,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/masks/gradient_radial_invert",
				rotation = 0,
			},
		},
		{
			group = 3,
			id = "bulb_reflection_2",
			label = "Bulb Reflection",
			offset = {
				-295,
				-465,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/circular_glass_reflection",
				rotation = 39,
			},
		},
		{
			group = 3,
			id = "glass_reflection",
			label = "Glass Reflection",
			offset = {
				-326,
				-499,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/circular_glass_reflection",
				rotation = 39,
			},
		},
		{
			group = 3,
			id = "warning_frame",
			label = "Warning Frame",
			offset = {
				-327,
				-499,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						body = "color = block.state.get_color(50)\
",
						kind = "code",
					},
				},
			},
			group = 3,
			id = "warning_faint_glow",
			label = "Warning Faint Glow",
			offset = {
				-332,
				-502,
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
				visible = false,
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
						body = "local alpha = 75\
color = block.state.get_color(alpha)\
color[1] = block.state.warning_flash()*alpha",
						kind = "code",
					},
				},
			},
			group = 3,
			id = "shadow_removal",
			label = "Shadow Removal",
			offset = {
				-306,
				-478,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/scanner/scanner_drill_circle_filled",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						body = "local alpha = 225\
color = block.state.get_color(alpha)\
color[1] = block.state.warning_flash()*alpha\
",
						kind = "code",
					},
				},
			},
			group = 3,
			id = "warning_glow_large",
			label = "Warning Glow Large",
			offset = {
				-348,
				-518,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/stamina_glow",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						body = "local alpha\
color = block.state.get_color()\
alpha = color[1]\
color[1] = block.state.warning_flash()*alpha",
						kind = "code",
					},
				},
			},
			group = 3,
			id = "warning_reflector_glow",
			label = "Warning Reflector Glow",
			offset = {
				-316,
				-488,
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
				visible = false,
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
						body = "color = { 255, 255, 255, 255 }\
color[1] = block.state.warning_flash()*255",
						kind = "code",
					},
				},
			},
			group = 3,
			id = "warning_bulb_glow",
			label = "Warning Bulb Glow",
			offset = {
				-303,
				-474,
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
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/premium_store/circular_glow",
				rotation = 0,
			},
		},
		{
			id = "------------------------------------------------------------------_copy",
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
			group = 2,
			id = "faint_glow",
			label = "Faint glow",
			offset = {
				-137,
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
			group = 2,
			id = "rect_1",
			offset = {
				-93,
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
			group = 2,
			id = "rect_4",
			offset = {
				-94,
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
			group = 2,
			id = "rect_2",
			offset = {
				-95,
				-181,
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
			group = 2,
			id = "progress_bar_1",
			offset = {
				-88,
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
			group = 2,
			id = "progress_bar_1_copy",
			offset = {
				-88,
				-174,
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
			group = 2,
			id = "inner_glow",
			label = "Inner glow",
			offset = {
				-90,
				-176,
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
						body = "color = block.state.get_color()\
",
						kind = "code",
					},
				},
			},
			group = 2,
			id = "outer_glow",
			label = "Outer glow",
			offset = {
				-100,
				-187,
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
	screen_anchor = "bottom",
	script = {
		body = "setup ({\
    green = { 255, 77, 204, 77 },\
    red = { 255, 225, 54, 49 },\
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
    copy_color = function(color)\
        local new = {}\
        new[1] = color[1]\
        new[2] = color[2]\
        new[3] = color[3]\
        new[4] = color[4]\
        return new\
        --echo(new[2])\
    end,\
    \
    get_color = function(alpha)\
        local template\
        local color\
        if block.state.mode==1 then\
            if my.equipment.melee_special_charges >= my.equipment.melee_special_charges_max/2 then\
                template = block.state.green\
            else\
                template = block.state.red\
            end\
        elseif block.state.mode==2 then\
            template = block.state.red\
        end\
        color = block.state.copy_color(template)\
        if alpha then\
            color[1] = alpha\
        end\
        return color\
    end,  \
    \
    warning_flash = function()\
        return 0 --anim.osc(1, 0, 1)\
    end,\
})",
	},
	transition = {
		fade_in = 0.25,
		fade_out = 0.25,
	},
	version = 5,
	visible = {
		body = "visible = block.state.get_visible()",
		kind = "code",
	},
}