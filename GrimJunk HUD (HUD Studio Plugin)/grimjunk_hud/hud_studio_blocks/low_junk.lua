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
		409,
	},
	save_name = "low_junk",
	scale_anchor = "origin",
	screen_anchor = "bottom",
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
}