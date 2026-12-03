return {
	author = "Snuttegullhest",
	blocks = {
		"hud_studio_blocks/subtitles",
		"hud_studio_blocks/grimjunk_popups",
		"hud_studio_blocks/grimjunk_center_meter",
		"hud_studio_blocks/grimjunk_players",
		"hud_studio_blocks/junk_logotype",
		"hud_studio_blocks/grimjunk_equipment",
		"hud_studio_blocks/new_center",
	},
	functions = {
		{
			body = "local new = {}\
new[1] = alpha or color[1]\
new[2] = color[2]\
new[3] = color[3]\
new[4] = color[4]\
return new",
			exported = true,
			name = "copy_color",
			params = {
				{
					description = "Color table to be copied",
					name = "color",
					type = "table",
				},
				{
					description = "Alpha value to replace the default",
					name = "alpha",
					type = "int",
				},
			},
			returns = {
				{
					description = "Copy of the color table",
					type = "table",
				},
			},
			setup = "",
		},
	},
	generated_by = "hud_studio",
	label = "GrimJunk HUD",
}