local mod = get_mod("BossThresholds")

-- Defaults here must match settings.lua, which also applies them when a value was never saved.
local function colour_group(kind, r, g, b, a)
	local function channel(name, value)
		return { setting_id = "color_" .. kind .. "_" .. name, type = "numeric", default_value = value, range = { 0, 100 } }
	end
	return {
		setting_id = "color_" .. kind .. "_group",
		type = "group",
		sub_widgets = { channel("r", r), channel("g", g), channel("b", b), channel("a", a) },
	}
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "layers_group",
				type = "group",
				sub_widgets = {
					{ setting_id = "layer_monster", type = "checkbox", default_value = true },
					{ setting_id = "layer_patrol", type = "checkbox", default_value = true },
					{ setting_id = "layer_witch", type = "checkbox", default_value = false },
					{ setting_id = "layer_twins", type = "checkbox", default_value = true },
					{ setting_id = "captain_chances", type = "checkbox", default_value = true },
				},
			},
			{
				setting_id = "label_scope",
				type = "dropdown",
				default_value = "next",
				options = {
					{ text = "label_scope_next", value = "next" },
					{ text = "label_scope_all", value = "all" },
				},
			},
			{ setting_id = "labels_through_walls", type = "checkbox", default_value = true },
			{ setting_id = "label_opacity", type = "numeric", default_value = 100, range = { 10, 100 } },
			{ setting_id = "draw_distance", type = "numeric", default_value = 150, range = { 50, 400 } },
			{ setting_id = "bar_length", type = "numeric", default_value = 6, range = { 2, 12 }, decimals_number = 1 },
			{ setting_id = "projection_depth", type = "numeric", default_value = 0.6, range = { 0.1, 2 }, decimals_number = 1 },
			colour_group("monster", 100, 15, 15, 40),
			colour_group("patrol", 100, 55, 0, 40),
			colour_group("witch", 70, 20, 100, 40),
			colour_group("twins", 0, 75, 75, 40),
			{ setting_id = "debug_log", type = "checkbox", default_value = false },
		},
	},
}
