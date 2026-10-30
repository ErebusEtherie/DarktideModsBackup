return {
	deleted_nodes = {
		{
			callbacks = {
				value = {
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_reserve_max",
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
				613,
				384,
			},
			style = {
				color = {
					174,
					0,
					0,
					0,
				},
				size = {
					25,
					25,
				},
				visible = false,
			},
			type = "rect",
			values = {
				material = "content/ui/materials/masks/gradient_radial_invert",
			},
		},
	},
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
	label = "Full Auto (Depend: FullAuto)",
	localizations = {},
	name = "full_auto_block_scripted",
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
										field = "equipment.ammo_reserve_max",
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
			id = "shadow_copy",
			label = "Shadow",
			offset = {
				606,
				376,
			},
			style = {
				color = {
					93,
					0,
					0,
					0,
				},
				size = {
					40,
					40,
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
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "equipment.ammo_reserve_max",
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
			id = "symbol",
			label = "Symbol",
			offset = {
				611,
				380,
			},
			style = {
				color = {
					181,
					211,
					221,
					210,
				},
				size = {
					29,
					29,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/presets/preset_06",
			},
		},
	},
	offset = {
		185,
		-31,
	},
	requires = {
		"FullAuto",
	},
	save_name = "full_auto_block_scripted",
	scale_anchor = "origin",
	screen_anchor = "right",
	script = {
		body = "if not state.full_auto_mod then\
    state.full_auto_mod = get_mod(\"FullAuto\")\
end\
if state.full_auto_mod and state.full_auto_mod:is_enabled() then \
    state.full_auto = state.full_auto_mod.hud_firemode_state()\
end",
	},
	version = 2,
	visible = {
		body = "visible = block.state.full_auto",
		kind = "code",
	},
}