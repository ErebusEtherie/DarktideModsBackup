return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	export_mod = "grimpunk_hud",
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 1,
	grid_rows = 0,
	label = "Ability",
	localizations = {},
	name = "ability",
	nodes = {
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_hexagon",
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
			id = "rect_1",
			label = "Icon",
			offset = {
				59,
				23,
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
					56,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					current = {
						field = "ability.active_progress_percent",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "progress_bar_1",
			offset = {
				60,
				23,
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
					178,
					134,
					15,
				},
				fill_material = "content/ui/materials/buttons/background_selected_edge",
				orientation = "bottom_top",
				shape = "straight",
				size = {
					62,
					56,
				},
			},
			type = "progress_bar",
			values = {
				current = 60,
				max = 100,
			},
		},
		{
			id = "bottom_frame",
			label = "Bottom Frame",
			offset = {
				36,
				-4,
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
					110,
				},
			},
			type = "rect",
			values = {
				clip_amount = 50,
				material = "content/ui/materials/frames/talents/hex_frame",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "thresholds",
						source = "player_1",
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
										0,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										178,
										15,
										15,
									},
									pct = 1,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							scale = "number",
						},
					},
					material = {
						field = "ability.icon_frame_hexagon",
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
			id = "rect_5",
			label = "Frame",
			offset = {
				42,
				1,
			},
			style = {
				color = {
					164,
					233,
					0,
					0,
				},
				size = {
					100,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "identity.slot_color",
						kind = "fixed",
						source = "player_1",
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
										0,
										0,
										0,
									},
									pct = 0,
								},
								{
									color = {
										255,
										178,
										15,
										15,
									},
									pct = 1,
								},
							},
							max = {
								field = "ability.max_charges",
								kind = "source",
								source = "player_1",
								value = 100,
							},
							scale = "number",
						},
					},
					material = {
						field = "ability.icon_frame_hexagon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.is_active",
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
			id = "active_frame",
			label = "Active Frame",
			offset = {
				42,
				1,
			},
			style = {
				color = {
					255,
					178,
					134,
					15,
				},
				size = {
					100,
					100,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/talents/hud/combat_frame_inner",
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon_frame_glow_hexagon",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.charges",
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
			id = "ready_shine",
			label = "Ready Shine",
			offset = {
				41,
				2,
			},
			style = {
				color = {
					255,
					255,
					220,
					124,
				},
				size = {
					101,
					99,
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
					material = {
						field = "ability.icon_frame_glow_hexagon",
						kind = "fixed",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "ability.is_active",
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
			id = "active_shine",
			label = "Active Shine",
			offset = {
				41,
				2,
			},
			style = {
				color = {
					255,
					255,
					241,
					124,
				},
				size = {
					101,
					99,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/hud/combat_talent_glow",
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
			id = "rect_3",
			offset = {
				49,
				11,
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
			id = "text_1_copy",
			label = "Ability Timer",
			offset = {
				42,
				40,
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
	},
	offset = {
		-91,
		157,
	},
	rate_cap = "data",
	save_name = "ability",
	transition = {
		ease = "in_out",
		fade_in = 0.5,
		fade_out = 0.5,
	},
	version = 2,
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