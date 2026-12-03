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
			label = "Secondary",
			localizations = {},
			member_id = "secondary",
			name = "secondary",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "line_2.speaker",
								kind = "source",
								source = "subtitles",
							},
							text3 = {
								field = "line_2.text",
								kind = "source",
								source = "subtitles",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "line_2.active",
												kind = "source",
												source = "subtitles",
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
					id = "secondary",
					label = "Secondary",
					offset = {
						-502,
						388,
					},
					style = {
						backing_color = {
							200,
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
						font_size = 28,
						segment_color = {
							255,
							104,
							141,
							86,
						},
						shadow = true,
						size = {
							919,
							128,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode3 = "fixed",
						text = "Text",
						text2 = ": ",
						value_mode = "chain",
					},
				},
			},
			offset = {
				0,
				0,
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
			grid_cols = 0,
			grid_rows = 0,
			label = "Main",
			library_label = "Subtitles",
			localizations = {},
			member_id = "main",
			name = "main",
			nodes = {
				{
					callbacks = {
						value = {
							color = {
								kind = "fixed",
							},
							text = {
								field = "line_1.speaker",
								kind = "source",
								source = "subtitles",
							},
							text3 = {
								field = "line_1.text",
								kind = "source",
								source = "subtitles",
							},
							visible = {
								conditions = {
									rows = {
										{
											join = "and",
											lhs = {
												field = "line_1.active",
												kind = "source",
												source = "subtitles",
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
					id = "main",
					label = "Main",
					offset = {
						374,
						35,
					},
					style = {
						backing_color = {
							200,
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
						font_size = 28,
						segment_color = {
							255,
							104,
							141,
							86,
						},
						shadow = true,
						size = {
							548,
							207,
						},
					},
					type = "text",
					values = {
						mode = "fixed",
						mode3 = "fixed",
						text = "Text",
						text2 = ": ",
						value_mode = "chain",
					},
				},
			},
			offset = {
				0,
				0,
			},
			save_name = "subtitles",
			scale_anchor = "origin",
			screen_anchor = "bottom_right",
			version = 8,
		},
	},
	kind = "folder",
	label = "Subtitles",
	summary = "Displays main and secondary subtitles.",
}