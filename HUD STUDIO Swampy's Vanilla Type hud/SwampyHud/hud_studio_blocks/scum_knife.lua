return {
	design_aspect = 2.3703703703703702,
	design_hud_scale = 0.75,
	design_resolution = {
		2560,
		1080,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Scum Knife",
	library_label = "Scum Knife",
	localizations = {},
	member_id = "scum_knife",
	name = "scum_knife",
	nodes = {
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.melee_special_charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										101,
										101,
										101,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 100,
								},
							},
							max = {
								kind = "fixed",
								value = 3,
							},
							payload = "color",
							scale = "percent",
						},
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "identity.archetype",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Hive Scum",
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_uses_special_charges",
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
			id = "scum_knife_r",
			label = "Scum Knife R",
			offset = {
				0,
				218,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					75,
					75,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.melee_special_charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										101,
										101,
										101,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 100,
								},
							},
							max = {
								kind = "fixed",
								value = 2,
							},
							payload = "color",
							scale = "percent",
						},
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "identity.archetype",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Hive Scum",
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_uses_special_charges",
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
			id = "scum_knife_m",
			label = "Scum Knife M",
			offset = {
				-38,
				218,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					75,
					75,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
			},
		},
		{
			callbacks = {
				value = {
					color = {
						kind = "thresholds",
						thresholds = {
							current = {
								field = "equipment.melee_special_charges",
								kind = "source",
								source = "player_1",
								value = 0,
							},
							list = {
								{
									color = {
										255,
										101,
										101,
										101,
									},
									pct = 0,
								},
								{
									color = {
										255,
										255,
										255,
										255,
									},
									pct = 100,
								},
							},
							max = {
								kind = "fixed",
								value = 1,
							},
							payload = "color",
							scale = "percent",
						},
					},
					visible = {
						conditions = {
							rows = {
								{
									join = "and",
									lhs = {
										field = "identity.archetype",
										kind = "source",
										source = "player_1",
									},
									op = "==",
									rhs = {
										kind = "fixed",
										value = "Hive Scum",
									},
								},
								{
									join = "and",
									lhs = {
										field = "equipment.melee_uses_special_charges",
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
			id = "scum_knife_l",
			label = "Scum Knife L",
			offset = {
				-75,
				218,
			},
			style = {
				color = {
					255,
					255,
					255,
					255,
				},
				size = {
					75,
					75,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/throwables/hud/zealot_throwing_knives",
			},
		},
	},
	offset = {
		0,
		0,
	},
	save_name = "scum_knife",
	scale_anchor = "origin",
	version = 4,
}