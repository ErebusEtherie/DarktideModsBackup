return {
	blocks = {
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			label = "BG",
			localizations = {},
			member_id = "bg_2",
			name = "bg_2",
			nodes = {
				{
					id = "rect_1",
					offset = {
						-533,
						-227,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							861,
							480,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/textures/missions/lm_scavenge_big",
					},
				},
				{
					id = "rect_1_copy",
					offset = {
						-1030,
						-155,
					},
					style = {
						color = {
							255,
							194,
							194,
							194,
						},
						size = {
							1926,
							538,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/mastery_tree/bg",
						opacity = 1,
					},
				},
			},
			offset = {
				74,
				-385,
			},
			scale_anchor = "origin",
			screen_anchor = "top",
			version = 8,
			visible = {
				kind = "conditions",
				on = false,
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
			grid_cols = 0,
			grid_rows = 0,
			label = "GrimPunk",
			localizations = {},
			member_id = "grimpunk_2",
			name = "grimpunk_2",
			nodes = {
				{
					id = "chain_copy",
					label = "Chain",
					offset = {
						-213,
						-124,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							329,
							62,
						},
						visible = false,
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
					id = "rectangle_dropshadow_for_material_bg",
					label = "Rectangle Dropshadow (for material bg)",
					offset = {
						-391,
						-259,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							353,
							170,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_large",
						rotation = 0,
					},
				},
				{
					id = "circle_dropshadow_for_material_bg",
					label = "Circle Dropshadow (for material bg)",
					offset = {
						-392,
						-293,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							125,
							125,
						},
						visible = false,
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_frame_glow",
						rotation = 0,
					},
				},
				{
					id = "rectangle_dropshadow",
					label = "Rectangle Dropshadow",
					offset = {
						-365,
						-284,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							309,
							170,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/dropshadow_heavy",
						rotation = 0,
					},
				},
				{
					gamemodes = {
						mourningstar = true,
					},
					id = "circle_dropshadow",
					label = "Circle Dropshadow",
					offset = {
						-413,
						-332,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							203,
							203,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circular_small_frame_glow",
						rotation = 0,
					},
				},
				{
					id = "frame",
					label = "Frame",
					offset = {
						-361,
						-337,
					},
					style = {
						color = {
							255,
							130,
							140,
							160,
						},
						size = {
							307,
							219,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/end_of_round/reward_default_upper",
					},
				},
				{
					id = "machine_right",
					label = "Machine Right",
					offset = {
						-183,
						-262,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							117,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/screen/mission_board_01_lower",
						uv = "flip_x",
					},
				},
				{
					id = "machine_left",
					label = "Machine Left",
					offset = {
						-351,
						-265,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							117,
							112,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						rotation = 90,
						uv = "flip_none",
					},
				},
				{
					id = "hud",
					label = "HUD",
					offset = {
						-304,
						-224,
					},
					style = {
						align = "center_center",
						color = {
							255,
							216,
							216,
							216,
						},
						font_size = 73,
						font_type = "itc_novarese_bold",
						shadow = true,
						size = {
							231,
							79,
						},
					},
					type = "text",
					values = {
						text = "HUD",
					},
				},
				{
					id = "hud_copy",
					label = "HUD",
					offset = {
						-304,
						-224,
					},
					style = {
						align = "center_center",
						color = {
							255,
							216,
							216,
							216,
						},
						font_size = 73,
						font_type = "itc_novarese_bold",
						shadow = true,
						size = {
							231,
							79,
						},
					},
					type = "text",
					values = {
						text = "HUD",
					},
				},
				{
					id = "rimpunk",
					label = "rimPunk",
					offset = {
						-288,
						-272,
					},
					style = {
						align = "center_center",
						color = {
							255,
							0,
							0,
							0,
						},
						font_size = 45,
						font_type = "itc_novarese_bold",
						size = {
							231,
							79,
						},
					},
					type = "text",
					values = {
						text = "rimPunk",
					},
				},
				{
					id = "rimpunk_copy",
					label = "rimPunk",
					offset = {
						-290,
						-274,
					},
					style = {
						align = "center_center",
						color = {
							255,
							216,
							216,
							216,
						},
						font_size = 45,
						font_type = "itc_novarese_bold",
						size = {
							231,
							79,
						},
					},
					type = "text",
					values = {
						text = "rimPunk",
					},
				},
				{
					id = "screen",
					label = "Screen",
					offset = {
						-349,
						-262,
					},
					style = {
						color = {
							32,
							122,
							255,
							143,
						},
						size = {
							283,
							114,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						rotation = 0,
					},
				},
				{
					id = "shadow",
					label = "Shadow",
					offset = {
						-349,
						-259,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							283,
							111,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/inner_shadow_medium",
						rotation = 0,
					},
				},
				{
					id = "rect_1",
					offset = {
						-358,
						-134,
					},
					style = {
						color = {
							255,
							0,
							0,
							0,
						},
						size = {
							290,
							12,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "rect_5_copy",
					offset = {
						-360,
						-161,
					},
					style = {
						color = {
							255,
							173,
							173,
							173,
						},
						size = {
							304,
							43,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/training_grounds_lower",
					},
				},
				{
					id = "rect_copy_copy",
					offset = {
						-295,
						-291,
					},
					style = {
						color = {
							220,
							0,
							91,
							137,
						},
						size = {
							182,
							12,
						},
					},
					type = "rect",
					values = {},
				},
				{
					id = "rect",
					offset = {
						-374,
						-319,
					},
					style = {
						color = {
							255,
							191,
							191,
							191,
						},
						size = {
							342,
							74,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/training_grounds_upper",
					},
				},
				{
					id = "rect_4",
					offset = {
						-369,
						-285,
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
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/achievements/wintrack_claimed_reward_display_reward_background",
					},
				},
				{
					id = "g",
					label = "G",
					offset = {
						-384,
						-303,
					},
					style = {
						align = "center_center",
						color = {
							255,
							216,
							216,
							216,
						},
						font_size = 81,
						font_type = "itc_novarese_bold",
						shadow = true,
						size = {
							125,
							131,
						},
					},
					type = "text",
					values = {
						text = "G",
					},
				},
				{
					id = "screen_2",
					label = "Screen",
					offset = {
						-359,
						-278,
					},
					style = {
						color = {
							50,
							122,
							255,
							143,
						},
						size = {
							80,
							80,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/buttons/background_selected_edge",
						rotation = 0,
					},
				},
				{
					id = "rect_2",
					offset = {
						-388,
						-305,
					},
					style = {
						color = {
							255,
							149,
							149,
							149,
						},
						size = {
							139,
							139,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/frames/talents/circle_center_stimm_frame",
					},
				},
				{
					id = "lense",
					label = "Lense",
					offset = {
						-385,
						-304,
					},
					style = {
						color = {
							199,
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
					},
				},
				{
					id = "sonar",
					label = "Sonar",
					offset = {
						-356,
						-274,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							78,
							78,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_radar",
					},
				},
				{
					id = "grades",
					label = "Grades",
					offset = {
						-358,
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
							79,
							80,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/scanner/scanner_map_background",
					},
				},
				{
					id = "centerpoint",
					label = "Centerpoint",
					offset = {
						-321,
						-238,
					},
					style = {
						color = {
							255,
							211,
							221,
							210,
						},
						size = {
							5,
							5,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/interactions/icons/default",
					},
				},
			},
			offset = {
				208,
				-203,
			},
			scale_anchor = "origin",
			screen_anchor = "top",
			version = 8,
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
				mourningstar = true,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Junk",
			localizations = {},
			member_id = "junk_2",
			name = "junk_2",
			nodes = {
				{
					id = "rect_2_2",
					offset = {
						-506,
						-238,
					},
					style = {
						color = {
							255,
							255,
							181,
							1,
						},
						size = {
							103,
							60,
						},
					},
					type = "rect",
					values = {
						clip_amount = 51,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/hud/interactions/frames/mission_tag",
					},
				},
				{
					id = "rect_7_copy_2",
					offset = {
						-488,
						-282,
					},
					style = {
						color = {
							255,
							255,
							154,
							12,
						},
						size = {
							64,
							42,
						},
					},
					type = "rect",
					values = {
						clip_amount = 44,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/hud/interactions/frames/pulse_effect",
						rotation = 0,
					},
				},
				{
					id = "rect_7_copy_copy_2",
					offset = {
						-515,
						-273,
					},
					style = {
						color = {
							255,
							237,
							255,
							168,
						},
						size = {
							50,
							50,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/stamina_glow",
						rotation = -2,
					},
				},
				{
					id = "rect_7_2",
					offset = {
						-446,
						-395,
					},
					style = {
						color = {
							255,
							237,
							255,
							168,
						},
						size = {
							48,
							158,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/textures/masks/blur_straight_02",
						opacity = 1,
						rotation = 0,
					},
				},
				{
					id = "rect_7_2_copy_copy_copy",
					offset = {
						-533,
						-254,
					},
					style = {
						color = {
							255,
							255,
							123,
							12,
						},
						size = {
							154,
							175,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
						opacity = 1,
						rotation = 90,
						uv = "flip_x",
					},
				},
				{
					id = "rect_7_2_copy_copy",
					offset = {
						-548,
						-346,
					},
					style = {
						color = {
							255,
							255,
							123,
							12,
						},
						size = {
							126,
							80,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
						opacity = 1,
						rotation = 90,
					},
				},
				{
					id = "rect_7_2_copy_copy_2",
					offset = {
						-558,
						-428,
					},
					style = {
						color = {
							255,
							255,
							123,
							12,
						},
						size = {
							263,
							107,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
						opacity = 1,
						rotation = 90,
					},
				},
				{
					id = "rect_7_2_copy",
					offset = {
						-516,
						-395,
					},
					style = {
						color = {
							255,
							255,
							123,
							12,
						},
						size = {
							189,
							81,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/system_list_cta",
						opacity = 0.20000000000000001,
						rotation = 90,
					},
				},
				{
					id = "rect_5",
					offset = {
						-508,
						-276,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							39,
							23,
						},
					},
					type = "rect",
					values = {
						clip_amount = 30,
						clip_mode = "clip_right",
						material = "content/ui/textures/frames/horde/horde_buff_boon_selected",
						rotation = 90,
					},
				},
				{
					id = "bottom_right_curve_copy",
					label = "Bottom Right Curve",
					offset = {
						-449,
						-277,
					},
					style = {
						color = {
							255,
							222,
							210,
							199,
						},
						size = {
							24,
							79,
						},
					},
					type = "rect",
					values = {
						clip_amount = 9,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = -35,
						uv = "flip_y",
					},
				},
				{
					id = "bottom_right_curve_copy_copy",
					label = "Bottom Right Curve",
					offset = {
						-492,
						-280,
					},
					style = {
						color = {
							255,
							222,
							210,
							199,
						},
						size = {
							26,
							79,
						},
					},
					type = "rect",
					values = {
						clip_amount = 9,
						clip_mode = "clip_right",
						material = "content/ui/materials/frames/character_selection_top",
						rotation = -118,
						uv = "flip_y",
					},
				},
				{
					id = "rect_4",
					offset = {
						-471,
						-225,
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
							48,
						},
					},
					type = "rect",
					values = {
						clip_amount = 47,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/frames/screen/mission_board_01_upper",
						rotation = -90,
						uv = "flip_y",
					},
				},
				{
					id = "rect_3",
					offset = {
						-469,
						-312,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							81,
							71,
						},
					},
					type = "rect",
					values = {
						clip_amount = 36,
						clip_mode = "clip_right",
						material = "content/ui/textures/frames/horde/horde_buff_family_right",
						rotation = -90,
					},
				},
				{
					id = "rect_3_copy",
					offset = {
						-454,
						-358,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							68,
							29,
						},
					},
					type = "rect",
					values = {
						clip_amount = 30,
						clip_mode = "clip_right",
						material = "content/ui/textures/frames/horde/horde_buff_family_mid",
						rotation = -90,
						uv = "flip_x",
					},
				},
				{
					id = "rect_1",
					offset = {
						-498,
						-264,
					},
					style = {
						color = {
							255,
							194,
							178,
							168,
						},
						size = {
							90,
							34,
						},
					},
					type = "rect",
					values = {
						clip_amount = 34,
						clip_mode = "clip_bottom",
						material = "content/ui/materials/icons/talents/menu/frame_inactive",
						opacity = 1,
						rotation = 12,
					},
				},
				{
					id = "rect_6",
					offset = {
						-435,
						-334,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							34,
							87,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_01",
						rotation = 0,
					},
				},
				{
					id = "rect_6_copy",
					offset = {
						-462,
						-246,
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
							41,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/nameplates/insignias/account_rank_04",
					},
				},
			},
			offset = {
				347,
				-228,
			},
			scale = {
				kind = "fixed",
				value = 0.75,
			},
			scale_anchor = "origin",
			screen_anchor = "top",
			version = 8,
			visible = {
				kind = "conditions",
			},
		},
	},
	kind = "folder",
	label = "GrimJunk Logotype",
	mod_version = 5,
}