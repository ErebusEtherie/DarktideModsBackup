return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	export_mod = "grimpunk_hud",
	grid_cols = 0,
	grid_rows = 0,
	label = "Melee Special Activation",
	localizations = {},
	name = "melee_special_activation",
	nodes = {
		{
			id = "rect_2",
			offset = {
				0,
				0,
			},
			style = {
				color = {
					172,
					0,
					169,
					254,
				},
				size = {
					170,
					170,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/end_of_round/reward_background",
			},
		},
		{
			id = "rect_2_copy",
			offset = {
				25,
				25,
			},
			style = {
				color = {
					220,
					143,
					217,
					255,
				},
				size = {
					120,
					120,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/effects/hud/combat_talent_glow",
			},
		},
		{
			callbacks = {
				value = {
					material = {
						field = "ability.icon",
						kind = "fixed",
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
			offset = {
				51,
				50,
			},
			style = {
				color = {
					205,
					0,
					169,
					254,
				},
				size = {
					70,
					70,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/weapons/actions/special_attack",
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
			id = "rect_1",
			offset = {
				-30,
				-7,
			},
			style = {
				color = {
					255,
					126,
					212,
					255,
				},
				size = {
					232,
					184,
				},
			},
			type = "rect",
			values = {
				clip_amount = 75,
				clip_mode = "clip_center",
				material = "content/ui/materials/bars/heavy/frame_effect_electric",
				rotation = 0,
			},
		},
	},
	offset = {
		-77,
		-80,
	},
	save_name = "melee_special_activation",
	scale = {
		kind = "fixed",
		value = 0.90000000000000002,
	},
	scale_anchor = "origin",
	script = {
		body = "",
	},
	transition = {
		fade_in = 0.20000000000000001,
		fade_out = 0.20000000000000001,
	},
	version = 2,
	visible = {
		conditions = {
			rows = {
				{
					join = "or",
					lhs = {
						field = "equipment.melee_special_active",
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
}