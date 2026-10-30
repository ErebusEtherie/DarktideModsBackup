return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		1920,
		1080,
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "player1_panel",
	library_label = "player1_panel",
	localizations = {},
	mod_version = 4,
	name = "player1_panel",
	nodes = {
		{
			callbacks = {
				value = {
					text = {
						kind = "fixed",
					},
					text2 = {
						field = "state.seconds_until_rescuable",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.seconds_until_rescuable",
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
			id = "text_4_copy",
			label = "Rescue In...",
			offset = {
				1,
				278,
			},
			style = {
				align = "bottom_center",
				color = {
					255,
					255,
					255,
					255,
				},
				font_size = 24,
				font_type = "proxima_nova_bold",
				size = {
					267,
					21,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode2 = "fixed",
				text = "Rescue: ",
				text3 = " sec",
				value_mode = "chain",
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "source",
						source = "player_1",
					},
					opacity = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "ability.progress_percent_to_next_charge",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									number = 0.29999999999999999,
									pct = 0,
								},
								{
									number = 1,
									pct = 99.900000000000006,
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
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			group = 17,
			id = "ability_icon",
			label = "Ability Icon",
			offset = {
				97,
				173,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					73,
					66,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 0.5,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame_hexagon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			group = 17,
			id = "ability_icon_frame",
			label = "Ability Icon Frame",
			offset = {
				83,
				152,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					128,
					195,
					215,
					195,
				},
				size = {
					103,
					108,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
				opacity = 1,
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame_glow",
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
			group = 17,
			id = "ability_icon_shine",
			label = "Ability Icon Shine",
			offset = {
				81,
				153,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					255,
					255,
					195,
				},
				size = {
					105,
					106,
				},
			},
			type = "rect",
			update_rate = "data",
			values = {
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
								field = "ability.is_active",
								kind = "source",
								source = "player_1",
								value = false,
							},
							list = {
								{
									color = {
										255,
										255,
										255,
										11,
									},
									pct = 0,
								},
								{
									color = {
										255,
										234,
										107,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										185,
										14,
									},
									pct = 0,
								},
							},
							max = {
								kind = "fixed",
								value = 100,
							},
							payload = "color",
							scale = "boolean",
						},
					},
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
			group = 17,
			id = "ability_timer",
			label = "Ability Timer",
			offset = {
				96,
				171,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				align = "center_center",
				color = {
					255,
					255,
					185,
					14,
				},
				decimals = 0,
				font_size = 48,
				font_type = "machine_medium",
				size = {
					75,
					68,
				},
			},
			type = "text",
			update_rate = "data",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					text = {
						field = "ability.name_simple",
						kind = "source",
						source = "player_1",
					},
					text4 = {
						field = "ability.name_simple",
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
			group = 17,
			id = "class_-_ability",
			label = "Class - Ability",
			offset = {
				1,
				216,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				align = "center_left",
				color = {
					227,
					216,
					229,
					207,
				},
				font_size = 17,
				font_type = "proxima_nova_bold",
				segment_order = {
					4,
				},
				shrink_to_fit = true,
				size = {
					252,
					27,
				},
			},
			type = "text",
			values = {
				mode = "fixed",
				mode4 = "fixed",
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
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			group = 15,
			id = "rect_2_copy_2_copy_copy",
			label = "Stimm Icon",
			offset = {
				171,
				189,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					46,
					46,
				},
			},
			type = "rect",
			values = {
				clip_amount = 6,
				color_fallback = {
					100,
					216,
					229,
					207,
				},
				material_fallback = "content/ui/materials/icons/pocketables/hud/syringe",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						body = "id_1 = tostring(sources.player_1.pocketables.id)\
if id_1 == \"nil\" then color = {100,216,229,207}\
elseif id_1 == \"medical_crate_pocketable\"    then color = {255,0,255,0}\
elseif id_1 == \"ammo_cache_pocketable\"     then color = {255,255,174,90}\
elseif id_1 == \"grimoire_pocketable\"             then color = {255,0,255,0}\
elseif id_1 == \"tome_pocketable\"                 then color = {255,0,255,0}\
else color = {255,255,255,255}\
end",
						kind = "code",
					},
					material = {
						field = "pocketables.icon",
						kind = "source",
						source = "player_1",
					},
					material_fallback = {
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
			group = 15,
			id = "rect_2_copy_2_copy",
			label = "Pocketable Icon",
			offset = {
				212,
				183,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				color = {
					255,
					216,
					229,
					207,
				},
				size = {
					56,
					56,
				},
			},
			type = "rect",
			values = {
				clip_amount = 16,
				color_fallback = {
					100,
					216,
					229,
					207,
				},
				material = "content/ui/materials/icons/pocketables/hud/ammo_crate",
				material_fallback = "content/ui/materials/icons/pocketables/hud/medical_crate",
				rotation = 0,
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "fixed",
					},
					segment_color4 = {
						field = "identity.slot_color",
						kind = "source",
						source = "player_1",
					},
					text2 = {
						field = "profile.havoc_rank",
						kind = "source",
						source = "player_1",
					},
					text3 = {
						field = "profile.name",
						kind = "source",
						source = "player_1",
					},
					text4 = {
						field = "identity.text_icon",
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
			id = "player_name_and_rank",
			label = "Player name and rank",
			offset = {
				0,
				239,
			},
			players = {
				player_1 = {
					in_play = true,
				},
			},
			style = {
				align = "center_left",
				color = {
					255,
					216,
					229,
					207,
				},
				font_size = 20,
				font_type = "proxima_nova_bold",
				hide_when2 = "zero",
				prefix2 = "",
				segment_order = {
					4,
					3,
					2,
				},
				separator3 = " ",
				separator4 = " ",
				shrink_to_fit = true,
				size = {
					268,
					27,
				},
			},
			type = "text",
			values = {
				mode2 = "fixed",
				mode3 = "fixed",
				mode4 = "fixed",
				value_mode = "chain",
			},
		},
	},
	offset = {
		-134,
		118,
	},
	save_name = "player1_panel",
	scale_anchor = "origin",
	screen_anchor = "bottom",
	version = 5,
	visible = {
		kind = "conditions",
	},
}