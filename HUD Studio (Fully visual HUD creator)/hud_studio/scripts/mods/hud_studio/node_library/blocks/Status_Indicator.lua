return {
	export_mod = "hud_studio",
	grid_cols = 0,
	grid_rows = 0,
	label = "Status Indicator",
	localizations = {},
	name = "Status_Indicator",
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
	requires = {
		"hud_studio",
	},
	summary = "Status indicator (intended to be overlayed on player portraits) with conditions and icons matching the base game.",
	version = 1,
}