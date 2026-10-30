return {
	blocks = {
		{
			design_aspect = 1.7777777777777777,
			design_hud_scale = 1,
			design_resolution = {
				2560,
				1440,
			},
			grid_cols = 0,
			grid_rows = 0,
			label = "Background Thumbnail",
			localizations = {},
			member_id = "background_thumbnail",
			name = "background_thumbnail",
			nodes = {
				{
					id = "rect_1",
					offset = {
						-470,
						-354,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							504,
							284,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/voice_matrix",
					},
				},
				{
					id = "rect_1_copy_copy_2",
					offset = {
						-471,
						-355,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							284,
							284,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/voice_matrix_fluff",
					},
				},
				{
					id = "rect_1_copy_copy",
					offset = {
						-249,
						-355,
					},
					style = {
						color = {
							255,
							255,
							255,
							255,
						},
						size = {
							284,
							284,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/backgrounds/voice_matrix_fluff",
						uv = "flip_xy",
					},
				},
				{
					id = "rect",
					offset = {
						-467,
						-351,
					},
					style = {
						color = {
							84,
							255,
							255,
							255,
						},
						size = {
							500,
							278,
						},
					},
					type = "rect",
					values = {
						material = "content/ui/materials/hud/backgrounds/objective_update",
					},
				},
			},
			offset = {
				213,
				-224,
			},
			scale_anchor = "origin",
			screen_anchor = "top",
			version = 5,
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
			label = "Large",
			localizations = {},
			member_id = "large",
			name = "large",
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
					id = "rect_copy",
					offset = {
						-295,
						-291,
					},
					style = {
						color = {
							255,
							84,
							191,
							0,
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
					id = "grades_copy",
					label = "Grades",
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
				204,
				-218,
			},
			scale_anchor = "origin",
			screen_anchor = "top",
			version = 5,
		},
	},
	kind = "folder",
	label = "Logotype",
	mod_version = 6,
}