-- Shared by the What mods through the scaffold.
-- Colour categories mirror Enhanced Descriptions' established scheme.
local Theme = {
	API_VERSION = 1,
}

-- Every presentation colour the What views draw, separate from semantic stat
-- colours. Values are {alpha, red, green, blue}. A role in UI_COLOR_NAME takes
-- the game's Color entry at the role's alpha; its value here is the fallback.
Theme.UI_COLOR = {
	-- Text
	label = {255, 214, 207, 194},
	value = {255, 236, 232, 222},
	accent = {255, 232, 182, 87},
	muted = {255, 140, 135, 124},
	total = {255, 180, 160, 90},
	white = {255, 255, 255, 255},
	terminal_text = {255, 169, 191, 153},
	terminal_title = {255, 226, 199, 126},
	title = {255, 255, 242, 230},
	hint = {255, 152, 152, 152},
	-- Signals
	worst = {255, 194, 25, 31},
	warning = {255, 238, 56, 35},
	won = {255, 173, 255, 47},
	lost = {255, 238, 56, 35},
	gain = {255, 82, 178, 68},
	medical = {255, 173, 216, 230},
	-- Combat feed
	feed_player = {255, 91, 121, 82},
	feed_enemy = {255, 238, 221, 136},
	feed_harm = {255, 246, 69, 69},
	-- Terminal panels and overlays
	panel = {255, 90, 115, 83},
	panel_dark = {255, 67, 83, 61},
	panel_gradient = {45, 0, 0, 0},
	frame = {255, 60, 78, 57},
	corner = {255, 121, 136, 109},
	corner_selected = {255, 250, 189, 73},
	ornament = {255, 175, 149, 104},
	shadow = {255, 0, 0, 0},
	backdrop = {235, 0, 0, 0},
	blocker = {205, 0, 0, 0},
	drop_shadow = {220, 0, 0, 0},
	banner_shadow = {230, 0, 0, 0},
	gradient_shade = {190, 0, 0, 0},
	clear = {0, 0, 0, 0},
	-- Buttons and tabs
	button_ground = {170, 14, 16, 13},
	button_ground_hover = {210, 34, 38, 30},
	button_ground_selected = {230, 46, 52, 38},
	button_ground_disabled = {90, 8, 8, 8},
	-- Statistics board rows
	row_stripe = {110, 0, 0, 0},
	row_highlight = {60, 121, 136, 109},
	bar = {34, 121, 136, 109},
	bar_leader = {52, 232, 182, 87},
	bar_worst = {52, 194, 25, 31},
	-- Charts
	chart_player_1 = {255, 255, 153, 51},
	chart_player_2 = {255, 112, 197, 231},
	chart_player_3 = {255, 220, 149, 234},
	chart_player_4 = {255, 233, 205, 115},
	chart_other = {255, 160, 170, 175},
	chart_grid = {55, 200, 200, 180},
	chart_selected = {35, 255, 170, 50},
	chart_dim = {140, 0, 0, 0},
	chart_downed = {45, 220, 149, 234},
	chart_disabled = {45, 238, 221, 136},
	chart_bar_text = {255, 15, 20, 15},
	-- Loadout cards, dossier and editors
	card_ground = {235, 20, 18, 15},
	card_border = {255, 53, 48, 31},
	card_rule = {120, 120, 112, 96},
	card_header = {225, 35, 29, 20},
	card_header_glow = {55, 232, 182, 87},
	cell = {72, 0, 0, 0},
	cell_rule = {72, 96, 86, 58},
	cell_border = {92, 96, 86, 58},
	dossier_ground = {255, 8, 11, 7},
	dossier_panel = {255, 88, 104, 82},
	dossier_shade = {77, 0, 0, 0},
	compact_ground = {255, 8, 8, 8},
	list_ground = {150, 12, 12, 12},
	image_hidden = {0, 255, 255, 255},
	text_selection = {90, 64, 100, 160},
	-- Talent import dialog
	import_ground = {248, 7, 8, 7},
	import_option = {225, 10, 10, 10},
	import_option_frame = {155, 96, 86, 58},
	import_option_selected = {235, 74, 52, 20},
}

Theme.UI_COLOR_NAME = {
	terminal_text = "terminal_text_body",
	terminal_title = "ui_terminal",
	title = "ui_brown_super_light",
	hint = "ui_grey_light",
	worst = "citadel_evil_sunz_scarlet",
	warning = "citadel_jokaero_orange",
	won = "green_yellow",
	lost = "citadel_jokaero_orange",
	gain = "citadel_moot_green",
	medical = "light_blue",
	feed_player = "ui_hud_green_light",
	feed_harm = "ui_hud_red_light",
	panel = "terminal_grid_background",
	frame = "terminal_frame",
	corner = "terminal_corner",
	corner_selected = "terminal_corner_selected",
	shadow = "black",
	row_highlight = "terminal_corner",
	bar_worst = "citadel_evil_sunz_scarlet",
}

-- Item rarity tiers 1 to 6; the game's RaritySettings replace these at runtime.
Theme.RARITY_COLOR = {
	{255, 139, 139, 139},
	{255, 93, 155, 76},
	{255, 74, 127, 191},
	{255, 155, 107, 196},
	{255, 227, 141, 53},
	{255, 204, 61, 61},
}

-- Categories not currently used by a What mod are included so new mods can
-- consume the same theme without creating another local palette.
Theme.COLOR_NAME = {
	bleed = "ui_zealot",
	brittleness = "medium_orchid",
	burn = "sienna",
	cleave = "indian_red",
	coherency = "citadel_kindleflame",
	combat_ability = "olive_drab",
	corruption = "ui_corruption_medium",
	crit = "citadel_yriel_yellow",
	damage = "citadel_jokaero_orange",
	electrocuted = "citadel_stormfang",
	finesse = "dodger_blue",
	health = "red",
	hit_mass = "item_rarity_dark_2",
	impact = "sea_green",
	peril = "ui_orange_dark",
	power = "steel_blue",
	rending = "violet",
	soulblaze = "ui_toughness_default",
	stagger = "terminal_background_selected",
	stamina = "light_salmon",
	toughness = "ui_difficulty_1",
	wounds = "violet",
	weakspot = "green_yellow",
}

-- Fallbacks are only for offline tests or a missing engine colour entry.
-- Runtime values are resolved from the game's Color table above.
Theme.FALLBACK_COLOR = {
	coherency = { 255, 247, 158, 134 },
	combat_ability = { 255, 107, 142, 35 },
	corruption = { 255, 130, 66, 170 },
	crit = { 255, 255, 218, 0 },
	damage = { 255, 238, 56, 35 },
	health = { 255, 255, 0, 0 },
	stamina = { 255, 255, 160, 122 },
	toughness = { 255, 0, 255, 204 },
	wounds = { 255, 238, 130, 238 },
	weakspot = { 255, 173, 255, 47 },
}

-- Stats owns these label overrides. Keep the shared semantic palette used by
-- Loadout and item descriptions independent of board presentation settings.
for family, color in pairs(Theme.FALLBACK_COLOR) do
	local role = "stat_" .. family
	Theme.UI_COLOR[role] = {color[1], color[2], color[3], color[4]}
	Theme.UI_COLOR_NAME[role] = Theme.COLOR_NAME[family]
end

-- Exact stat identifiers are shared by curio cards, build summaries and the
-- statistics overlay. Unlisted modifiers intentionally remain neutral.
Theme.STAT_FAMILY = {
	-- Curios
	max_health_modifier = "health",
	extra_max_amount_of_wounds = "wounds",
	toughness_bonus = "toughness",
	toughness_regen_rate_modifier = "toughness",
	toughness_regen_delay_multiplier = "toughness",
	stamina_modifier = "stamina",
	stamina_regeneration_modifier = "stamina",
	ability_cooldown_modifier = "combat_ability",
	combat_ability_resource_cost_per_use_modifier = "combat_ability",
	corruption_taken_multiplier = "corruption",
	corruption_taken_grimoire_multiplier = "corruption",

	-- Build summaries
	max_health_multiplier = "health",
	damage_taken_multiplier = "health",
	damage_taken_modifier = "health",
	melee_damage_taken_multiplier = "health",
	ranged_damage_taken_multiplier = "health",
	toughness = "toughness",
	toughness_bonus_flat = "toughness",
	toughness_damage_taken_multiplier = "toughness",
	toughness_damage_taken_modifier = "toughness",
	melee_toughness_damage_taken_modifier = "toughness",
	ranged_toughness_damage_taken_modifier = "toughness",
	toughness_coherency_regen_rate_modifier = "toughness",
	stamina_regeneration_delay = "stamina",
	coherency_radius_modifier = "coherency",
	critical_strike_chance = "crit",
	melee_critical_strike_chance = "crit",
	ranged_critical_strike_chance = "crit",
	critical_strike_damage = "crit",
	melee_critical_strike_damage = "crit",
	ranged_critical_strike_damage = "crit",
	damage = "damage",
	melee_damage = "damage",
	ranged_damage = "damage",
	melee_heavy_damage = "damage",
	damage_vs_elites = "damage",
	damage_vs_specials = "damage",
	weakspot_damage = "weakspot",
	melee_weakspot_damage = "weakspot",
	ranged_weakspot_damage = "weakspot",
	max_hit_mass_attack_modifier = "cleave",
	max_hit_mass_impact_modifier = "impact",
	impact_modifier = "impact",

	-- What Stats rows
	crit_pct = "crit",
	weakspot_pct = "weakspot",
	coherency_pct = "coherency",
	health_stations = "health",
	times_downed = "health",
	times_died = "health",
	times_disabled = "health",
	friendly_taken = "health",
}

-- What Stats has a few families of rows whose exact identifiers are generated
-- from a common metric. Keep those prefixes here so the overlay and every
-- other consumer ask the same resolver instead of growing local heuristics.
Theme.STAT_PREFIX_FAMILY = {
	{ prefix = "damage_taken", family = "health" },
	{ prefix = "toughness_", family = "toughness" },
	{ prefix = "damage", family = "damage" },
	{ prefix = "weakspot", family = "weakspot" },
	{ prefix = "crit", family = "crit" },
}

Theme.COLORS = {}

local function copy_color(color, target)
	local copy = target or {}
	if copy == color then return copy end
	if target then for key in pairs(copy) do copy[key] = nil end end
	for key, value in pairs(color) do copy[key] = value end
	return copy
end

Theme.copy_color = copy_color

function Theme.opacity(color, factor)
	local copy = copy_color(color)
	copy[1] = math.floor(color[1] * factor + 0.5)
	if color._what_theme_owner then
		copy._what_theme_factor = (color._what_theme_factor or 1) * factor
		copy._what_theme_base_alpha = copy[1]
	end
	return copy
end

function Theme.revision() return 0 end
function Theme.ui_changed() return false end
function Theme.apply_widget() return false end
function Theme.apply_widgets() end
function Theme.widget_api(api) return api end

function Theme.ui_color(name, alpha)
	local fallback = Theme.UI_COLOR[name]
	if not fallback then return nil end
	alpha = alpha or fallback[1]
	local engine_name = Theme.UI_COLOR_NAME[name]
	local color = engine_name and Theme.palette(engine_name, alpha)
	if type(color) == "table" and #color >= 4 then return copy_color(color) end
	return {alpha, fallback[2], fallback[3], fallback[4]}
end

function Theme.ui_colors()
	local colors = {}
	for name in pairs(Theme.UI_COLOR) do colors[name] = Theme.ui_color(name) end
	return colors
end

-- A mod owns its overrides. The scaffold and other bundled instances retain
-- their defaults, and every caller still receives an independent color table.
function Theme.with_ui_colors(overrides, owner)
	local scoped = setmetatable({}, {__index = Theme})
	local issued = setmetatable({}, {__mode = "k"})
	local feeds = setmetatable({}, {__mode = "k"})
	local revision, foreign = 0, {}
	local revision_key = "_what_theme_revision_" .. tostring(owner or scoped)
	local token = tostring(scoped) .. ":0"
	local function valid(color)
		if type(color) ~= "table" then return false end
		for i = 1, 4 do
			local channel = color[i]
			if type(channel) ~= "number" or channel ~= channel
					or channel < 0 or channel > 255 or channel % 1 ~= 0 then return false end
		end
		return true
	end
	local function resolve(name, alpha)
		if not Theme.UI_COLOR[name] then return nil end
		local color = type(overrides) == "table" and overrides[name]
		if not valid(color) then return Theme.ui_color(name, alpha) end
		return {alpha or color[1], color[2], color[3], color[4]}
	end
	function scoped.ui_color(name, alpha)
		local color = resolve(name, alpha)
		if color and owner then
			color._what_theme_owner, color._what_theme_role = owner, name
			color._what_theme_alpha, color._what_theme_base_alpha = alpha, color[1]
			issued[color] = {name, alpha}
		end
		return color
	end
	function scoped.set_ui_colors(colors)
		overrides = colors
		revision = revision + 1
		token = tostring(scoped) .. ":" .. revision
		for color, source in pairs(issued) do
			local updated = resolve(source[1], source[2])
			for i = 1, 4 do color[i] = updated[i] end
			color._what_theme_base_alpha = color[1]
		end
		for colors, sources in pairs(feeds) do
			local updated = scoped.combat_feed_colors(sources[1], sources[2], true)
			for role, color in pairs(colors) do
				for i = 1, 4 do color[i] = updated[role][i] end
			end
		end
	end
	function scoped.revision() return revision end
	function scoped.use_palette(other)
		if other and other ~= scoped then foreign[other] = true end
	end
	-- Drawing styles are cloned. Role metadata survives those clones, allowing an
	-- existing widget to update once per edit without reconstructing resources.
	function scoped.apply_widget(widget)
		if not owner or not widget or widget[revision_key] == token then return false end
		local seen, changed = {}, false
		local function visit(node)
			if type(node) ~= "table" or seen[node] then return end
			seen[node] = true
			if node._what_theme_owner == owner then
				local color = resolve(node._what_theme_role, node._what_theme_alpha)
				if color then
					local base = node._what_theme_base_alpha or node[1]
					local visibility = base > 0 and node[1] / base or 1
					local alpha = math.floor(color[1] * (node._what_theme_factor or 1) + 0.5)
					node[1] = math.max(0, math.min(255, math.floor(alpha * visibility + 0.5)))
					for i = 2, 4 do
						node[i] = math.floor(color[i] * (node._what_theme_rgb_factor or 1) + 0.5)
					end
					node._what_theme_base_alpha = alpha
					changed = true
				end
			else
				for key, value in pairs(node) do if key ~= "parent" then visit(value) end end
			end
		end
		visit(widget.style)
		widget[revision_key] = token
		if changed then widget.dirty = true end
		return changed
	end
	function scoped.apply_widgets(widgets)
		for _, widget in ipairs(widgets or {}) do
			scoped.apply_widget(widget)
			for other in pairs(foreign) do other.apply_widget(widget) end
		end
	end
	function scoped.widget_api(api)
		return setmetatable({draw = function(widget, ...)
			scoped.apply_widget(widget)
			for other in pairs(foreign) do other.apply_widget(widget) end
			return api.draw(widget, ...)
		end}, {__index = api})
	end
	function scoped.ui_colors()
		local colors = {}
		for name in pairs(Theme.UI_COLOR) do colors[name] = scoped.ui_color(name) end
		return colors
	end
	function scoped.ui_changed(role)
		local selected, default = resolve(role), Theme.ui_color(role)
		if not selected or not default then return false end
		for i = 1, 4 do if selected[i] ~= default[i] then return true end end
		return false
	end
	function scoped.combat_feed_colors(hud_settings, feed_settings, updating)
		local colors = Theme.combat_feed_colors(hud_settings, feed_settings)
		for key, role in pairs({player = "feed_player", action = "terminal_text",
				kills = "feed_enemy", harm = "feed_harm", number = "corner_selected"}) do
			local selected, default = scoped.ui_color(role), Theme.ui_color(role)
			for i = 1, 4 do
				if selected[i] ~= default[i] then colors[key] = selected; break end
			end
		end
		if not updating then feeds[colors] = {hud_settings, feed_settings} end
		return colors
	end
	return scoped
end

-- Callers supply native settings; the theme owns the roles and fallback palette.
function Theme.combat_feed_colors(hud_settings, feed_settings)
	hud_settings, feed_settings = hud_settings or {}, feed_settings or {}
	local enemy_colors = feed_settings.colors_by_enemy_type or {}
	return {
		player = Theme.ui_color("feed_player"),
		action = copy_color(hud_settings.color_tint_main_2 or Theme.ui_color("terminal_text")),
		kills = copy_color(enemy_colors.elite or Theme.ui_color("feed_enemy")),
		harm = copy_color(hud_settings.color_tint_alert_2 or Theme.ui_color("feed_harm")),
		number = Theme.ui_color("corner_selected"),
	}
end

function Theme.palette(name, alpha, fallback)
	local palette = rawget(_G, "Color")
	local fn = type(palette) == "table" and palette[name]
	if type(fn) == "function" then
		local ok, color = pcall(fn, alpha, true)
		if ok and type(color) == "table" then return color end
	end
	return fallback
end

for family, fallback in pairs(Theme.FALLBACK_COLOR) do
	Theme.COLORS[family] = copy_color(fallback)
end

function Theme.load_colors()
	local palette = rawget(_G, "Color")

	if type(palette) ~= "table" then
		return false
	end

	local loaded = 0

	for family, name in pairs(Theme.COLOR_NAME) do
		local color = Theme.palette(name, 255)
		if color and #color >= 4 then
			Theme.COLORS[family] = copy_color(color)
			loaded = loaded + 1
		end
	end

	return loaded > 0
end

function Theme.colors()
	return Theme.COLORS
end

function Theme.family(key)
	return type(key) == "string" and Theme.STAT_FAMILY[key] or nil
end

function Theme.stat_family(key)
	if type(key) ~= "string" then return nil end
	if key:sub(1, 16) == "damage_taken_by_" then return nil end

	local exact = Theme.STAT_FAMILY[key]
	if exact then return exact end

	for _, entry in ipairs(Theme.STAT_PREFIX_FAMILY) do
		if key:sub(1, #entry.prefix) == entry.prefix then
			return entry.family
		end
	end

	return nil
end

function Theme.color_for(key)
	local family = Theme.family(key)

	return family and Theme.COLORS[family] or nil
end

function Theme.stat_color(key)
	local family = Theme.stat_family(key)

	return family and Theme.COLORS[family] or nil
end

-- Resolve engine colours as soon as the module is loaded, while retaining
-- fallbacks for the offline test runner.
Theme.load_colors()

return Theme
