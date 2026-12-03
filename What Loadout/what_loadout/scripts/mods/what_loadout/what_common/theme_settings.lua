-- Shared UI setting definitions and preset values. Settings belong to each mod;
-- board label overrides are local to Stats; item rarity and hidden helpers stay fixed.
local Settings = {
	PREFIX = "theme_color_",
	CUSTOM_PREFIX = "theme_custom_color_",
}

Settings.GROUPS = {
	{id = "text", roles = {"label", "value", "accent", "muted", "total", "white",
		"terminal_text", "terminal_title", "title", "hint"}},
	{id = "signals", roles = {"worst", "warning", "won", "lost", "gain", "medical"}},
	{id = "panels", roles = {"panel", "panel_dark", "panel_gradient", "frame", "corner",
		"corner_selected", "ornament", "shadow", "backdrop", "blocker", "drop_shadow",
		"banner_shadow", "gradient_shade"}},
	{id = "buttons", roles = {"button_ground", "button_ground_hover", "button_ground_selected",
		"button_ground_disabled"}},
	{id = "boards", roles = {"row_stripe", "row_highlight", "bar", "bar_leader", "bar_worst"}},
	{id = "charts", roles = {"chart_player_1", "chart_player_2", "chart_player_3", "chart_player_4",
		"chart_other", "chart_grid", "chart_selected", "chart_dim", "chart_downed", "chart_disabled", "chart_bar_text"}},
	{id = "stat_labels", roles = {"stat_damage", "stat_health", "stat_toughness", "stat_crit",
		"stat_weakspot", "stat_coherency", "stat_stamina", "stat_combat_ability", "stat_corruption", "stat_wounds"}},
	{id = "cards", roles = {"card_ground", "card_border", "card_rule", "card_header",
		"card_header_glow", "cell", "cell_rule", "cell_border", "dossier_ground",
		"dossier_panel", "dossier_shade", "compact_ground", "list_ground", "text_selection"}},
	{id = "dialogs", roles = {"import_ground", "import_option", "import_option_frame", "import_option_selected"}},
	{id = "feed", roles = {"feed_player", "feed_enemy", "feed_harm"}},
}

local function hex_color(hex)
	return {255, tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)}
end

local function luminance(color)
	local value = 0
	for channel, weight in ipairs({0.2126, 0.7152, 0.0722}) do
		local c = color[channel + 1] / 255
		c = c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
		value = value + c * weight
	end
	return value
end

local function blend(base, overlay)
	local alpha = overlay[1] / 255
	local result = {255}
	for channel = 2, 4 do result[channel] = base[channel] * (1 - alpha) + overlay[channel] * alpha end
	return result
end

local function readable(color, background, ratio)
	-- Lift the preset's hue towards white until small board text is readable.
	-- Manual color choices and imported palettes remain exactly as chosen.
	local floor = (ratio or 4.5) * (luminance(background) + 0.05) - 0.05
	local original = {color[2], color[3], color[4]}
	for step = 0, 32 do
		if luminance(color) >= floor then break end
		for channel = 2, 4 do
			color[channel] = math.floor(original[channel - 1] + (255 - original[channel - 1]) * (step + 1) / 33 + 0.5)
		end
	end
end

-- terminal_basic shows roughly this share of its tint over the dark backdrop.
Settings.TEXTURE_SHOWS = 0.28

local function textured(color)
	local tint = {color[1]}
	for channel = 2, 4 do
		tint[channel] = math.min(255, math.floor(color[channel] / Settings.TEXTURE_SHOWS + 0.5))
	end
	return tint
end

-- Complete palettes for the rendered What UI, built from real editor themes.
-- Sources and licenses are in theme-palette-licenses.txt.
local function palette(p)
	local function color(name, alpha)
		local result = hex_color(p[name] or name)
		result[1] = alpha or 255
		return result
	end
	-- Textured grounds are tinted up so they render as the theme's own surface.
	local surface = color("surface")
	local result = {
		label = color("text"), value = color("text"), white = color("FFFFFF"),
		title = color("text"), terminal_text = color("text"), terminal_title = color("accent"),
		muted = color("muted"), hint = color("muted"), accent = color("accent"), total = color("total"),
		panel = textured(surface), panel_dark = color("dark"), panel_gradient = color("000000", 0),
		frame = color("border"), corner = color("border"), corner_selected = color("accent"),
		ornament = color("accent"), shadow = color("000000"), backdrop = color("000000", 180),
		blocker = color("000000", 205), drop_shadow = color("000000", 210),
		banner_shadow = color("dark", 245), gradient_shade = color("000000", 90),
		button_ground = color("button"), button_ground_hover = color("button_hover"),
		button_ground_selected = color("selected"), button_ground_disabled = color("dark", 190),
		row_stripe = color("hover"), row_highlight = color("accent", 24),
		bar = color("muted", 18), bar_leader = color("accent", 32), bar_worst = color("red", 32),
		chart_player_2 = color("blue"), chart_player_3 = color("green"), chart_player_4 = color("yellow"),
		chart_other = color("muted"), chart_grid = color("muted", 55), chart_selected = color("accent", 35),
		chart_dim = color("000000", 140), chart_downed = color("green", 45), chart_disabled = color("yellow", 45), chart_bar_text = color("dark"),
		card_ground = color("surface"), card_border = color("border"), card_rule = color("border", 180),
		card_header = color("dark"), card_header_glow = color("accent", 45),
		cell = color("dark", 170), cell_rule = color("border", 140), cell_border = color("border", 180),
		dossier_ground = color("dark"), dossier_panel = textured(surface), dossier_shade = color("000000", 45),
		compact_ground = color("surface"), list_ground = color("surface"), text_selection = color("accent", 100),
		import_ground = color("dark"), import_option = color("surface"), import_option_frame = color("border"),
		import_option_selected = color("selected"),
		worst = color("red"), lost = color("red"), warning = color("yellow"),
		won = color("green"), gain = color("green"), medical = color("blue"),
		feed_player = color("green"), feed_enemy = color("yellow"), feed_harm = color("red"),
	}
	for family, name in pairs({health = "red", toughness = "blue", crit = "yellow",
		weakspot = "green", coherency = "total", combat_ability = "green", corruption = "accent", wounds = "accent"}) do
		result["stat_" .. family] = color(name)
	end
	local warm = color("red")
	local yellow = color("yellow")
	for channel = 2, 4 do warm[channel] = math.floor((warm[channel] + yellow[channel]) / 2 + 0.5) end
	result.stat_damage = warm
	result.chart_player_1 = {warm[1], warm[2], warm[3], warm[4]}
	result.stat_stamina = color("red")
	local ground = {255}
	for channel = 2, 4 do ground[channel] = result.panel[channel] * Settings.TEXTURE_SHOWS end
	readable(result.row_stripe, ground, 1.25)
	-- Text is held to the theme's own background. Lifting it for stripes and
	-- bars as well washes every accent out to pastel.
	for role, value in pairs(result) do
		if role:sub(1, 5) == "stat_" or role == "muted" or role == "hint"
				or role == "terminal_text" or role == "terminal_title" or role == "title"
				or role == "label" or role == "warning" or role == "worst" or role == "lost"
				or role == "won" or role == "gain" or role == "medical"
				or role == "value" or role == "accent" or role == "total" then
			readable(value, ground)
		end
	end
	for _, role in ipairs({"button_ground", "button_ground_hover", "button_ground_selected"}) do
		readable(result.value, result[role])
	end
	return result
end

local PRESET_ORDER = {"classic", "monokai", "dracula", "nord", "gruvbox", "everforest",
	"solarized_dark", "rose_pine", "red", "contrast"}
Settings.PRESET_ORDER = PRESET_ORDER
local PRESETS = {
	monokai = palette({surface = "272822", dark = "1E1F1C", hover = "3E3D32", selected = "75715E",
		button = "49483E", button_hover = "75715E", text = "F8F8F2", muted = "90908A", border = "414339",
		accent = "E6DB74", total = "AE81FF", red = "F92672", green = "A6E22E", yellow = "E6DB74", blue = "66D9EF"}),
	dracula = palette({surface = "282A36", dark = "21222C", hover = "343746", selected = "44475A",
		button = "44475A", button_hover = "565A73", text = "F8F8F2", muted = "6272A4", border = "6272A4",
		accent = "BD93F9", total = "FF79C6", red = "FF5555", green = "50FA7B", yellow = "F1FA8C", blue = "8BE9FD"}),
	nord = palette({surface = "2E3440", dark = "242933", hover = "3B4252", selected = "434C5E",
		button = "3B4252", button_hover = "4C566A", text = "ECEFF4", muted = "616E88", border = "4C566A",
		accent = "88C0D0", total = "B48EAD", red = "BF616A", green = "A3BE8C", yellow = "EBCB8B", blue = "81A1C1"}),
	gruvbox = palette({surface = "282828", dark = "1D2021", hover = "3C3836", selected = "504945",
		button = "3C3836", button_hover = "504945", text = "EBDBB2", muted = "A89984", border = "504945",
		accent = "FE8019", total = "8EC07C", red = "FB4934", green = "B8BB26", yellow = "FABD2F", blue = "83A598"}),
	everforest = palette({surface = "2D353B", dark = "232A2E", hover = "343F44", selected = "475258",
		button = "3D484D", button_hover = "4F585E", text = "D3C6AA", muted = "859289", border = "475258",
		accent = "A7C080", total = "D699B6", red = "E67E80", green = "A7C080", yellow = "DBBC7F", blue = "7FBBB3"}),
	solarized_dark = palette({surface = "002B36", dark = "00212B", hover = "073642", selected = "005A6F",
		button = "073642", button_hover = "004454", text = "93A1A1", muted = "657B83", border = "586E75",
		accent = "2AA198", total = "6C71C4", red = "DC322F", green = "859900", yellow = "B58900", blue = "268BD2"}),
	rose_pine = palette({surface = "1F1D2E", dark = "191724", hover = "26233A", selected = "403D52",
		button = "26233A", button_hover = "403D52", text = "E0DEF4", muted = "908CAA", border = "403D52",
		accent = "EBBCBA", total = "C4A7E7", red = "EB6F92", green = "31748F", yellow = "F6C177", blue = "9CCFD8"}),
	red = palette({surface = "390000", dark = "300000", hover = "580000", selected = "880000",
		button = "580000", button_hover = "800000", text = "F8F8F8", muted = "CD8D8D", border = "883333",
		accent = "FEC758", total = "FFB454", red = "FF6262", green = "0DBC79", yellow = "FFE862", blue = "2472C8"}),
	contrast = palette({surface = "000000", dark = "000000", hover = "1F1F1F", selected = "0F4A85",
		button = "1F1F1F", button_hover = "0F4A85", text = "FFFFFF", muted = "D4D4D4", border = "6FC3DF",
		accent = "F38518", total = "21A6FF", red = "F48771", green = "89D185", yellow = "FFCC00", blue = "3794FF"}),
}
local function applies(group, owner)
	if owner == "what_stats" then return group.id ~= "cards" and group.id ~= "dialogs" end
	if owner == "what_loadout" then
		return group.id ~= "boards" and group.id ~= "charts" and group.id ~= "feed" and group.id ~= "stat_labels"
	end
	return true
end

function Settings.defaults(theme, preset, owner)
	local colors = {}
	local overrides = PRESETS[preset] or {}
	for _, group in ipairs(Settings.GROUPS) do
		if applies(group, owner) then
			for _, role in ipairs(group.roles) do
				local color = overrides[role] or theme.ui_color(role)
				colors[role] = {color[1], color[2], color[3], color[4]}
			end
		end
	end
	return colors
end

function Settings.widgets(theme, owner, mod)
	local options = {}
	for _, preset in ipairs(PRESET_ORDER) do
		options[#options + 1] = {text = "theme_preset_" .. preset, value = preset}
	end
	options[#options + 1] = {text = "theme_preset_custom", value = "custom"}
	local group = {setting_id = "group_theme", type = "group", sub_widgets = {
		{setting_id = "theme_preset", type = "dropdown", default_value = "classic",
			tooltip = "theme_preset_description", options = options},
		{setting_id = "theme_import", type = "button", button_text = "theme_import_button",
			button_trigger = "pressed", function_name = "import_theme_palette", tooltip = "theme_import_description"},
	}}
	-- DMF initializes only missing keys. New roles should join the saved preset
	-- rather than introducing Classic colors into an existing named palette.
	local defaults = Settings.defaults(theme, mod and mod:get("theme_preset"), owner)
	for _, section in ipairs(Settings.GROUPS) do
		if applies(section, owner) then
			local child = {setting_id = "theme_group_" .. section.id, type = "group", sub_widgets = {}}
			for _, role in ipairs(section.roles) do
				child.sub_widgets[#child.sub_widgets + 1] = {
					setting_id = Settings.PREFIX .. role, type = "color", has_alpha = true,
					default_value = defaults[role], tooltip = "theme_color_description",
				}
			end
			group.sub_widgets[#group.sub_widgets + 1] = child
		end
	end
	return group
end

local function save_custom_colors(mod, owner)
	for _, group in ipairs(Settings.GROUPS) do
		if applies(group, owner) then
			for _, role in ipairs(group.roles) do
				local color = mod:get(Settings.PREFIX .. role)
				if color then mod:set(Settings.CUSTOM_PREFIX .. role, color) end
			end
		end
	end
end

-- A preset removed in an update keeps its saved colors as Custom. Older
-- versions stored Custom only in the active color settings.
function Settings.migrate(mod, owner)
	local preset = mod:get("theme_preset")
	if preset ~= nil and preset ~= "classic" and preset ~= "custom" and not PRESETS[preset] then
		mod:set("theme_preset", "custom")
		preset = "custom"
	end
	if preset == "custom" then save_custom_colors(mod, owner) end
end

local function restore_custom_colors(mod, owner)
	for _, group in ipairs(Settings.GROUPS) do
		if applies(group, owner) then
			for _, role in ipairs(group.roles) do
				local custom_id = Settings.CUSTOM_PREFIX .. role
				local color = mod:get(custom_id)
				if color then
					mod:set(Settings.PREFIX .. role, color)
				else
					-- Initialize colors introduced after the saved Custom palette.
					color = mod:get(Settings.PREFIX .. role)
					if color then mod:set(custom_id, color) end
				end
			end
		end
	end
end

function Settings.colors(mod)
	local colors = {}
	for _, group in ipairs(Settings.GROUPS) do
		for _, role in ipairs(group.roles) do colors[role] = mod:get(Settings.PREFIX .. role) end
	end
	return colors
end

-- Commit a mapped import in one notification, retaining the mod's current alpha.
function Settings.apply_import(mod, theme, colors, owner)
	local count = 0
	for _, group in ipairs(Settings.GROUPS) do
		if applies(group, owner) then
			for _, role in ipairs(group.roles) do
				local color = colors[role]
				if color then
					mod:set(Settings.PREFIX .. role, {theme.ui_color(role)[1], color[2], color[3], color[4]})
					count = count + 1
				end
			end
		end
	end
	if count > 0 then
		save_custom_colors(mod, owner)
		mod:set("theme_preset", "custom", true)
	end
	return count
end

-- A preset is an explicit replacement of this mod's editable color settings.
-- It is never reapplied at startup, so subsequent edits survive reloads.
function Settings.changed(mod, theme, setting_id, owner)
	if setting_id == "theme_preset" then
		local preset = mod:get(setting_id)
		if preset == "custom" then
			restore_custom_colors(mod, owner)
		elseif preset == "classic" or PRESETS[preset] then
			for role, color in pairs(Settings.defaults(theme, preset, owner)) do
				mod:set(Settings.PREFIX .. role, color)
			end
		end
		return true
	elseif type(setting_id) == "string" and setting_id:sub(1, #Settings.PREFIX) == Settings.PREFIX then
		local selected = "custom"
		for _, preset in ipairs(PRESET_ORDER) do
			local matches = true
			for role, color in pairs(Settings.defaults(theme, preset, owner)) do
				local saved = mod:get(Settings.PREFIX .. role)
				for i = 1, 4 do
					if type(saved) ~= "table" or saved[i] ~= color[i] then matches = false; break end
				end
				if not matches then break end
			end
			if matches then selected = preset; break end
		end
		if selected == "custom" then save_custom_colors(mod, owner) end
		mod:set("theme_preset", selected)
		return true
	end
	return false
end

return Settings
