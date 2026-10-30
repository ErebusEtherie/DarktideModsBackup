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
	grid_cols = 0,
	grid_rows = 0,
	label = "Equipment (Depend: Omnissian Arsenal)",
	localizations = {},
	name = "equipment_block_scripted",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
					},
					material = {
						field = "stimms.icon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "stimm",
			label = "Stimm",
			offset = {
				105,
				147,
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
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
					},
					material = {
						field = "pocketables.icon",
						kind = "source",
						source = "player_1",
					},
				},
			},
			id = "pocketable",
			label = "Pocketable",
			offset = {
				94,
				87,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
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
						body = "color = block.state.ranged_color",
						kind = "code",
					},
					material = {
						field = "equipment.ranged_icon",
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
			id = "rect_2",
			label = "Ranged",
			offset = {
				175,
				148,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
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
						body = "color = block.state.melee_color",
						field = "identity.slot_color",
						kind = "code",
						source = "player_1",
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
							scale = "percent",
						},
					},
					material = {
						field = "equipment.melee_icon",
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
			id = "melee",
			label = "Melee",
			offset = {
				173,
				93,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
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
			id = "background_right",
			label = "Background Right",
			offset = {
				68,
				76,
			},
			style = {
				color = {
					206,
					255,
					255,
					255,
				},
				size = {
					245,
					243,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/item_name",
			},
		},
		{
			id = "background_left",
			label = "Background Left",
			offset = {
				76,
				76,
			},
			style = {
				color = {
					206,
					255,
					255,
					255,
				},
				size = {
					245,
					243,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/backgrounds/item_name",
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
										field = "stimms.stimm_is_equipped",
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
			id = "stimm_frame",
			label = "Stimm Frame",
			offset = {
				94,
				147,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					76,
					52,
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
			id = "pocketable_frame_copy",
			label = "Pocketable Frame",
			offset = {
				94,
				92,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					76,
					52,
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
			id = "ranged_frame",
			label = "Ranged Frame",
			offset = {
				175,
				147,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					120,
					52,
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
			id = "melee_frame_copy",
			label = "Melee Frame",
			offset = {
				175,
				92,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					120,
					52,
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
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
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
			id = "device_equiped",
			label = "Device Equiped",
			offset = {
				150,
				199,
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
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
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
			id = "device_equiped_copy",
			label = "Device Equiped",
			offset = {
				150,
				199,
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
						field = "pocketables.color",
						kind = "fixed",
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
			id = "stimm_equiped",
			label = "Stimm Equiped",
			offset = {
				153,
				226,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					80,
					80,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "pocketables.color",
						kind = "fixed",
						source = "player_1",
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
			id = "pocketable_equiped",
			label = "Pocketable Equiped",
			offset = {
				138,
				218,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					113,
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
						body = "color = block.state.ranged_color",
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
			id = "ranged_equiped",
			label = "Ranged Equiped",
			offset = {
				90,
				224,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					209,
					83,
				},
			},
			type = "rect",
			values = {},
		},
		{
			callbacks = {
				value = {
					color = {
						body = "color = block.state.melee_color",
						field = "identity.slot_color",
						kind = "code",
						source = "player_1",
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
							scale = "percent",
						},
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
			id = "melee_equiped",
			label = "Melee  Equiped",
			offset = {
				90,
				224,
			},
			style = {
				color = {
					255,
					211,
					221,
					210,
				},
				size = {
					211,
					84,
				},
			},
			type = "rect",
			values = {},
		},
		{
			id = "bottom",
			label = "Bottom",
			offset = {
				-205,
				281,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					527,
					56,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/details_lower_armoury",
			},
		},
		{
			id = "corner_left_long",
			label = "Corner Left Long",
			offset = {
				68,
				281,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					129,
					56,
				},
			},
			type = "rect",
			values = {
				clip_amount = 24,
				clip_mode = "clip_left",
				material = "content/ui/materials/frames/details_lower_armoury",
			},
		},
		{
			id = "top",
			label = "Top",
			offset = {
				75,
				69,
			},
			style = {
				color = {
					255,
					167,
					167,
					167,
				},
				size = {
					239,
					28,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/frames/cosmetics_vendor/card_upper",
			},
		},
	},
	offset = {
		619,
		182,
	},
	rate_cap = "data",
	requires = {
		"Omnissian Arsenal",
	},
	save_name = "equipment_block_scripted",
	screen_anchor = "bottom_right",
	script = {
		body = "if not state.arsenal_mod then\
    state.arsenal_mod = get_mod(\"Omnissian Arsenal\")\
end\
if state.arsenal_mod then \
    state.ranged_color = state.arsenal_mod:get_weapon_color(\"slot_secondary\")\
    state.melee_color = state.arsenal_mod:get_weapon_color(\"slot_primary\")\
end",
	},
	version = 2,
}