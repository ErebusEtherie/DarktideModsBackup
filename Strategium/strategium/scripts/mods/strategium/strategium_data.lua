local mod = get_mod("strategium")

local function tip(setting_id)
	return setting_id .. "_description"
end

local function checkbox(setting_id, default_value)
	return {
		setting_id = setting_id,
		type = "checkbox",
		default_value = default_value,
		tooltip = tip(setting_id),
	}
end

local function keybind(setting_id, function_name)
	return {
		setting_id = setting_id,
		type = "keybind",
		default_value = {},
		keybind_global = true,
		keybind_trigger = "pressed",
		keybind_type = "function_call",
		function_name = function_name,
		tooltip = tip(setting_id),
	}
end

local function dropdown(setting_id, default_value, options, sub_widgets)
	return {
		setting_id = setting_id,
		type = "dropdown",
		default_value = default_value,
		options = options,
		sub_widgets = sub_widgets,
		tooltip = tip(setting_id),
	}
end

local function group(setting_id, sub_widgets)
	return {
		setting_id = setting_id,
		type = "group",
		sub_widgets = sub_widgets,
	}
end

-- Options whose text is <text_prefix><choice> (value_<choice> by default).
local function named(values, text_prefix)
	local options = {}

	for _, value in ipairs(values) do
		options[#options + 1] = {
			text = (text_prefix or "value_") .. value,
			value = value,
		}
	end

	return options
end

-- Options named value_<choice>, or value_<prefix><choice>.
local function choices(values, prefix)
	return named(values, "value_" .. (prefix or ""))
end

local function colour(setting_id, default_value)
	return {
		setting_id = setting_id,
		type = "color",
		default_value = default_value,
		has_alpha = false,
		tooltip = tip(setting_id),
	}
end

-- A theme module: "From the theme", its choices (named value_<prefix>
-- <choice>), and (for a colour) a custom colour whose picker shows when
-- Custom is chosen. Keep in step with strategium_theme's MODULES.
local function module(setting_id, values, custom_id, custom_default, prefix)
	local options = choices(values, prefix)

	table.insert(options, 1, {
		text = "value_theme",
		value = "theme",
	})

	if not custom_id then
		return dropdown(setting_id, "theme", options)
	end

	options[#options + 1] = {
		text = "value_custom",
		value = "custom",
		show_widgets = {
			1,
		},
	}

	return dropdown(setting_id, "theme", options, {
		colour(custom_id, custom_default),
	})
end

local SWATCHES = {
	"terminal",
	"crimson",
	"blood",
	"rust",
	"ochre",
	"violet",
	"ice",
	"teal",
	"ash",
}

local TILES = {
	"interface",
	"brass",
	"dark",
}

for _, value in ipairs(SWATCHES) do
	TILES[#TILES + 1] = value
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			group("tab_panel", {
				checkbox("show_panel", true),
				checkbox("live_status", true),
				checkbox("remember_room", true),
			}),
			group("tab_look", {
				dropdown("layout", "deck", named({
					"deck",
					"ledger",
					"dock",
					"header",
					"onepanel",
				}, "layout_")),
				dropdown("theme", "mourningstar", {
					{
						text = "preset_mourningstar",
						value = "mourningstar",
					},
					{
						text = "preset_inquisition",
						value = "inquisition",
					},
					{
						text = "preset_mechanicus",
						value = "mechanicus",
					},
					{
						text = "preset_ecclesiarchy",
						value = "ecclesiarchy",
					},
					{
						text = "preset_warp",
						value = "warp",
					},
					{
						text = "preset_frost",
						value = "frost",
					},
					{
						text = "preset_ash",
						value = "ash",
					},
					{
						text = "preset_heretic",
						value = "heretic",
					},
				}),
				module("theme_interface", SWATCHES, "theme_interface_custom", {
					255,
					169,
					191,
					153,
				}),
				module("theme_tiles", TILES, "theme_tiles_custom", {
					255,
					169,
					191,
					153,
				}),
				module("theme_highlight", {
					"gold",
					"red",
					"crimson",
					"amber",
					"green",
					"cyan",
					"blue",
					"violet",
					"silver",
					"white",
					"class",
				}, "theme_highlight_custom", {
					255,
					250,
					189,
					73,
				}),
				module("theme_text", {
					"interface",
					"bone",
					"parchment",
					"white",
					"lilac",
				}, "theme_text_custom", {
					255,
					216,
					229,
					207,
				}),
				module("theme_panels", {
					"glass",
					"solid",
					"dark",
					"faint",
				}),
				module("theme_metal", {
					"brass",
					"bronze",
					"gilded",
					"steel",
					"iron",
					"verdigris",
				}, "theme_metal_custom", {
					255,
					255,
					255,
					255,
				}),
				module("theme_frames", {
					"terminal",
					"brackets",
					"outline",
					"clean",
					"glow",
				}, nil, nil, "frames_"),
				module("theme_corners", {
					"metal",
					"class",
					"veteran",
					"zealot",
					"psyker",
					"ogryn",
					"adamant",
					"broker",
					"cryptic",
					"none",
				}, nil, nil, "corners_"),
				module("theme_lettering", {
					"proxima",
					"novarese",
					"machine",
					"mono",
					"friz",
				}, nil, nil, "lettering_"),
				module("theme_backdrop", {
					"game",
					"night",
					"forge",
					"candle",
					"warp",
					"frost",
					"blood",
				}),
				module("theme_particles", {
					"none",
					"dust",
					"embers",
					"snow",
					"ash",
					"motes",
				}, nil, nil, "particles_"),
				module("scan_line", {
					"off",
					"faint",
					"normal",
				}),
				checkbox("living_deck", true),
			}),
			group("tab_scene", {
				dropdown("scene", "ship", choices({
					"ship",
					"creation",
					"foundry",
				})),
				dropdown("operative_across", "layout", choices({
					"layout",
					"game",
				}, "across_")),
				dropdown("operative_distance", "game", choices({
					"game",
					"closer",
					"further",
				}, "distance_")),
				dropdown("operative_facing", "game", choices({
					"game",
					"left",
					"right",
				}, "facing_")),
			}),
			group("tab_flow", {
				checkbox("return_to_select", true),
				checkbox("first_visit_videos", false),
			}),
			group("tab_keys", {
				keybind("kb_open_strategium", "strategium_toggle_full_view"),
			}),
			group("tab_advanced", {
				checkbox("debug_log", false),
			}),
		},
	},
}
