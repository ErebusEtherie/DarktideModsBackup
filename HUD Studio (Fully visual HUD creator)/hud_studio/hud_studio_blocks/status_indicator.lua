return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1440,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = " Status Indicator",
	library_label = " Status Indicator",
	localizations = {},
	name = "status_indicator",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						field = "state.status_color",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.consumed",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.grabbed",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.warp_grabbed",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.vortex_grabbed",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.pounced",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.netted",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.mutant_charged",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.downed",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.ledge_hanging",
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
			id = "rect_1",
			label = "Incapacitated",
			offset = {
				133,
				132,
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
				material = "content/ui/materials/icons/player_states/incapacitated",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						field = "state.status_color",
						kind = "source",
						source = "player_1",
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "state.hogtied",
										kind = "source",
										source = "player_1",
									},
									op = "true",
								},
								{
									join = "or",
									lhs = {
										field = "state.dead",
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
			id = "rect_1_copy",
			label = "Hogtied & Dead",
			offset = {
				133,
				132,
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
				material = "content/ui/materials/icons/player_states/dead",
			},
		},
	},
	offset = {
		-307,
		-159,
	},
	save_name = "status_indicator",
	summary = "Status indicator (intended to be overlayed on player portraits) with conditions and icons matching the base game.",
	version = 4,
}