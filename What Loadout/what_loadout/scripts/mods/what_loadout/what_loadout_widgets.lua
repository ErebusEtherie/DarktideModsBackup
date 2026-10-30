local get = rawget(_G, "get_mod")
local mod = get and get("what_loadout")
local require_loadout = mod and mod.what_loadout_load_module or require
local I18n = require_loadout("what_loadout_i18n")
local Tooltips = require_loadout("what_common/tooltips")
local UI = require_loadout("what_common/ui")
local SharedText = require_loadout("what_common/text")
local ok_abbrev, Abbrev = pcall(require_loadout, "what_loadout_abbrev")
local ok_summaries, BlessingSummaries = pcall(require_loadout,
	"what_loadout_blessing_summaries")
local Theme = require_loadout("what_common/theme")
Abbrev = ok_abbrev and Abbrev or nil
BlessingSummaries = ok_summaries and BlessingSummaries or nil

local ok_rank_settings, RankSettings = pcall(require, "scripts/settings/item/rank_settings")

if not ok_rank_settings or type(RankSettings) ~= "table" then
	RankSettings = nil
end

local ok_text, Text = pcall(require, "scripts/utilities/ui/text")
local Widgets = {}
local EMPTY_TABLE = {}

Widgets.abbrev_loaded = Abbrev ~= nil
Widgets.text_loaded = ok_text and Text ~= nil

local FIT_DEFAULTS = {safety_margin = 4, min_font_size = 8, crop_attempts = 16, default_height = 30}
Widgets.SAFETY_MARGIN = FIT_DEFAULTS.safety_margin
Widgets.MIN_FONT_SIZE = FIT_DEFAULTS.min_font_size
local measurement_size = { 0, 0 }

local UI_COLOR = Theme.ui_colors()
local COLOR = {
	name = UI_COLOR.label,
	accent = UI_COLOR.accent,
	total = UI_COLOR.total,
	muted = UI_COLOR.muted,
	value = UI_COLOR.value,
	label = UI_COLOR.terminal_text,
	ground = UI_COLOR.card_ground,
	border = UI_COLOR.card_border,
	rule = UI_COLOR.card_rule,
	header = UI_COLOR.card_header,
	header_glow = UI_COLOR.card_header_glow,
	weapon_header = Theme.ui_color("cell"),
	weapon_rule = UI_COLOR.cell_rule,
	cell = UI_COLOR.cell,
	cell_border = UI_COLOR.cell_border,
	dossier_ground = UI_COLOR.dossier_ground,
	dossier_panel = UI_COLOR.dossier_panel,
	dossier_shade = UI_COLOR.dossier_shade,
	dossier_frame = UI_COLOR.corner,
	dossier_corner = UI_COLOR.ornament,
}

-- Shared width for the full loadout dossier used outside the mission HUD.
Widgets.LOADOUT_CARD_WIDTH = 300

Widgets.COLOR = COLOR

local function classic_buttons()
	local preset = mod and mod:get("theme_preset")
	return preset == nil or preset == "classic"
end

function Widgets.primary_button_passes(font_size)
	return UI.primary_button_passes(font_size, Theme, classic_buttons)
end

function Widgets.terminal_button_passes(template)
	return UI.button_passes(template, Theme, classic_buttons)
end

-- The game's RaritySettings replace these theme fallbacks at runtime.
Widgets.TIER_COLOR = {}
for tier, color in ipairs(Theme.RARITY_COLOR) do
	Widgets.TIER_COLOR[tier] = { color[1], color[2], color[3], color[4] }
end

Widgets.TIER_COLOR_DARK = {}

for tier, color in ipairs(Widgets.TIER_COLOR) do
	Widgets.TIER_COLOR_DARK[tier] = {
		255,
		math.floor(color[2] * 0.3),
		math.floor(color[3] * 0.3),
		math.floor(color[4] * 0.3),
	}
end

local ROMAN = { "I", "II", "III", "IV", "V" }

function Widgets.load_rarity_colors()
	local ok, RaritySettings = pcall(require, "scripts/settings/item/rarity_settings")

	if not ok or type(RaritySettings) ~= "table" then
		return false
	end

	local loaded = 0

	for tier, settings in pairs(RaritySettings) do
		local color = settings and settings.color

		if type(tier) == "number" and type(color) == "table" and #color >= 4 then
			Widgets.TIER_COLOR[tier] = { color[1], color[2], color[3], color[4] }
			loaded = loaded + 1
		end

		if type(tier) == "number" and type(settings and settings.color_dark) == "table"
			and #settings.color_dark >= 4 then
			Widgets.TIER_COLOR_DARK[tier] = {
				settings.color_dark[1], settings.color_dark[2],
				settings.color_dark[3], settings.color_dark[4],
			}
		end
	end

	return loaded > 0
end

-- Semantic colours come from the scaffold theme shared by the What mods.
Widgets.FAMILY_COLOR = Theme and Theme.colors() or {}

function Widgets.load_stat_colors()
	return Theme and Theme.load_colors() or false
end

function Widgets.family_color(key)
	return Theme and Theme.color_for(key) or nil
end

function Widgets.rarity_color(rarity)
	local tier = tonumber(rarity)

	return tier and Widgets.TIER_COLOR[tier] or COLOR.accent
end

function Widgets.rarity_dark_color(rarity)
	local tier = tonumber(rarity)

	return tier and Widgets.TIER_COLOR_DARK[tier] or nil
end

-- Slug text accepts vanilla inline RGB markup, while color tables are ARGB.
function Widgets.tinted(text, color)
	if type(color) ~= "table" or text == "" then
		return text
	end

	return string.format("{#color(%d,%d,%d)}%s{#reset()}", color[2], color[3], color[4], text)
end

local function curio_value_color(bonus)
	if bonus and bonus.innate then
		return COLOR.value
	end

	local rank = bonus and tonumber(bonus.rarity)
	if rank then
		return Widgets.rank_color(rank, bonus.innate and "trait" or "perk") or COLOR.value
	end

	return COLOR.value
end

local function max_rank(kind)
	if not RankSettings then
		return nil
	end

	return tonumber(RankSettings["max_" .. kind .. "_rank"])
end

function Widgets.rank_color(rank, kind)
	local value = tonumber(rank)
	local maximum = max_rank(kind)

	if not value or not maximum or value % 1 ~= 0 or value < 0 or value > maximum then
		return nil
	end

	if not RankSettings[value] then
		return nil
	end

	return Widgets.TIER_COLOR[value + 1]
end
function Widgets.tier_label(tier)
	local index = tonumber(tier)

	if not index or not ROMAN[index] then
		return "", COLOR.muted
	end

	return ROMAN[index], Widgets.rank_color(index, "trait") or COLOR.muted
end

local SHADE_FLOOR = 0.5

function Widgets.shade(color, quality)
	if type(color) ~= "table" then
		return nil
	end

	if type(quality) ~= "number" then
		return color
	end

	local factor = SHADE_FLOOR + (1 - SHADE_FLOOR) * math.max(0, math.min(1, quality))

	local shaded = Theme.copy_color(color)
	for i = 2, 4 do shaded[i] = math.floor(color[i] * factor + 0.5) end
	if color._what_theme_owner then
		shaded._what_theme_rgb_factor = (color._what_theme_rgb_factor or 1) * factor
	end
	return shaded
end

Widgets.unbroken = SharedText.unbroken

function Widgets.fit_text(ui_renderer, text, style, max_width, options)
	return SharedText.fit(Widgets.text_loaded and Text or nil, ui_renderer, text, style, max_width, options,
		measurement_size, FIT_DEFAULTS)
end

local FIT_NAME = { auto_fit = true, truncate = true, single_line = true, safety_margin = 8 }
local FIT_CROP = { truncate = true, single_line = true, safety_margin = 8 }
local FIT_TRAIT = { auto_fit = true, truncate = false, single_line = true, safety_margin = 1 }

-- Slug line height is larger than font_size.
local function line_height(font_size)
	return math.ceil(font_size * 1.5)
end

Widgets.line_height = line_height

local TITLE_FONT = 12
local ROW_FONT = 10
local STAT_FONT = 9
local WEAPON_STENCIL_HEIGHT = 96
local WEAPON_STAT_FONT = 10
local WEAPON_TRAIT_FONT = 11
local WEAPON_NAME_FONT = 14
local BONUS_FONT = 10
local SUM_FONT = 10
local HEAD_FONT = 9
local PAD_TOP = 3
local PAD_BOTTOM = 3
local BLEED_X = 4
local MAX_BONUS_ROWS = 4
local MAX_SUM_ROWS = 4
local SUM_COLUMNS = 3
local BLOCK_GAP = 5
local DOSSIER_RARITY_Z = 1.5
local RARITY_GRADIENT_OPACITY = 0.8
local CURIO_GRADIENT_OPACITY = 0.8

local STAT_CELLS = 5
local TRAIT_CELLS = 2

local STAT_GUTTER = 6
local TRAIT_GUTTER = 12
local TRAIT_INSET = 6

local RATING_WIDTH = 40
local STAT_VALUE_WIDTH = 20
local TRAIT_VALUE_WIDTH = 34
local TRAIT_VALUE_GUTTER = 6
local CURIO_VALUE_WIDTH = 28
local CURIO_VALUE_GUTTER = 4

local TALENT_ROWS = {
	{ key = "blitz", label = "BLITZ" },
	{ key = "aura", label = "AURA" },
	{ key = "ability", label = "ABILITY" },
	{ key = "keystone", label = "KEYSTONE" },
}
local TALENT_TYPE_LOCALIZATION = {
	blitz = "loc_glossary_term_tactical",
	aura = "loc_glossary_term_aura",
	ability = "loc_glossary_term_class_ability",
	keystone = "loc_glossary_talent_keystone",
}
local TALENT_LABEL_WIDTH = 58
local TALENT_GAP = 2
local TALENT_CONTENT = line_height(ROW_FONT) * #TALENT_ROWS
local TALENT_ICON_SIZE = 16
local TALENT_ICON_GAP = 4
local TALENT_TOOLTIP_TEXT_IDS = {"talent_type_title", "title", "description"}
local TALENT_GRID_ICON_SIZE = 28
local TALENT_GRID_ROW_GAP = 4
local TALENT_DESCRIPTION_FONT = 8
local TALENT_DESCRIPTION_GAP = 1

local BAND_BONUS_TOP = line_height(TITLE_FONT)
local BAND_RULE_TOP = BAND_BONUS_TOP + line_height(BONUS_FONT) * MAX_BONUS_ROWS + BLOCK_GAP
local BAND_HEAD_TOP = BAND_RULE_TOP + 3
local BAND_SUM_TOP = BAND_HEAD_TOP + line_height(HEAD_FONT)

local function text_pass(style_id, value, x, y, width, font_size, color, lines)
	local rows = lines or 1

	return {
		pass_type = "text",
		value_id = style_id,
		style_id = style_id,
		value = value or "",
		style = {
			font_type = "proxima_nova_bold",
			font_size = font_size,
			text_color = color,
-- UIFonts exposes no word-wrap option; box width controls wrapping.
			text_horizontal_alignment = "left",
			text_vertical_alignment = "top",
			offset = { x, y, 3 },
	-- Extra height prevents Gui2_slug_text from clipping descenders.
			size = { width, line_height(font_size) * rows + 2 },
		},
	}
end

Widgets.text_pass = text_pass

-- Shared by every card that shows a class name, so the icon+name pairing
-- never has to be reassembled ad hoc per card type.
local function class_label(icon, name)
	if icon and name then
		return icon .. " " .. name
	end

	return name or ""
end

Widgets.class_label = class_label

local function pair_passes(out, id, label, value, x, y, cell_width, value_width, gutter, font_size, label_color, value_color, rows)
	local inner = math.max(1, cell_width - gutter)
	local budget = math.max(1, inner - value_width)
	local label_pass = text_pass(id .. "_l", label, x, y, inner, font_size, label_color, rows)
	local value_pass = text_pass(id .. "_v", value, x + inner - value_width, y, value_width, font_size, value_color, rows)

	value_pass.style.text_horizontal_alignment = "right"

	out[#out + 1] = label_pass
	out[#out + 1] = value_pass

	return label_pass, value_pass, budget
end

Widgets.pair_passes = pair_passes

local function curio_pair_passes(out, id, value, label, x, y, cell_width, font_size, row)
	local width = math.max(1, cell_width)
	local value_width = math.min(CURIO_VALUE_WIDTH, width)
	local label_x = x + value_width + CURIO_VALUE_GUTTER
	local label_width = math.max(1, width - value_width - CURIO_VALUE_GUTTER)
	local value_pass = text_pass(id .. "_v_" .. row, value, x, y,
		value_width, font_size, COLOR.value)
	local label_pass = text_pass(id .. "_l_" .. row, label, label_x, y,
		label_width, font_size, COLOR.name)

	value_pass.style.text_horizontal_alignment = "right"
	out[#out + 1] = value_pass
	out[#out + 1] = label_pass
end

-- Rects resolve in every view package used by the cards.
local function rect_pass(style_id, x, y, width, height, color, z)
	return {
		pass_type = "rect",
		style_id = style_id,
		style = {
			color = color,
			offset = { x, y, z or 0 },
			size = { width, height },
		},
	}
end

Widgets.rect_pass = rect_pass

local function panel_passes(prefix, x, y, width, height, ground, border)
	local passes = {
		rect_pass(prefix .. "_bg", x, y, width, height, ground, 0),
		rect_pass(prefix .. "_top", x, y, width, 1, border, 1),
		rect_pass(prefix .. "_bottom", x, y + height - 1, width, 1, border, 1),
		rect_pass(prefix .. "_left", x, y, 1, height, border, 1),
		rect_pass(prefix .. "_right", x + width - 1, y, 1, height, border, 1),
	}

	return passes
end

Widgets.panel_passes = panel_passes

local function cell_passes(out, id, x, y, width, height)
	local cell = panel_passes(id, x, y, width, height, COLOR.cell, COLOR.cell_border)

	for i = 1, #cell do
		out[#out + 1] = cell[i]
	end
end

-- These materials ship in the lobby view package.
local MATERIAL = {
	wash = "content/ui/materials/gradients/gradient_vertical",
	terminal_basic = "content/ui/materials/backgrounds/terminal_basic",
	frame = "content/ui/materials/frames/frame_tile_2px",
	corner = "content/ui/materials/frames/frame_corner_2px",
	melk_upper = "content/ui/materials/dividers/horizontal_frame_big_upper",
	melk_lower = "content/ui/materials/dividers/horizontal_frame_big_lower",
	talent_icon_container = "content/ui/materials/frames/talents/talent_icon_container",
	talent_icon_frame = "content/ui/textures/frames/talents/square_frame",
	talent_icon_mask = "content/ui/textures/frames/talents/square_frame_mask",
	-- A known HUD material reserves the retained widget slot before a weapon
	-- profile is available. It is hidden until a real icon is confirmed.
	weapon_icon_placeholder = "content/ui/materials/hud/icons/weapon_icon_container",
}

local function texture_pass(style_id, material, x, y, width, height, z, color, scale, material_values)
	local pass = {
		pass_type = "texture",
		value = material,
		style_id = style_id,
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			scale_to_material = scale ~= false or nil,
			strict_lifetime = scale == false or nil,
			color = color,
			offset = { x, y, z or 0 },
			size = { width, height },
		},
	}

	if type(material_values) == "table" then
		pass.style.material_values = material_values
	end

	return pass
end

Widgets.texture_pass = texture_pass

local function centered_texture_pass(style_id, material, z, color, size_addition, scale)
	return {
		pass_type = "texture",
		value = material,
		style_id = style_id,
		style = {
			horizontal_alignment = "center",
			vertical_alignment = "center",
			color = color,
			offset = { 0, 0, z or 0 },
			size_addition = size_addition,
			scale_to_material = scale ~= false or nil,
			strict_lifetime = scale == false or nil,
		},
	}
end

local function rarity_gradient_pass(style_id, x, y, width, height, rarity, z, opacity)
	local color = Widgets.rarity_dark_color(rarity)

	if not color then
		return nil
	end

	local tint = { math.floor(color[1] * (opacity or RARITY_GRADIENT_OPACITY)), color[2], color[3], color[4] }
	return texture_pass(style_id, MATERIAL.wash, x, y, width, height, z or 0.5, tint, false, { invert = 1 })
end

local function curio_cell_passes(out, id, x, y, width, height, rarity)
	local cell = panel_passes(id, x, y, width, height, COLOR.cell, COLOR.cell_border)
	out[#out + 1] = cell[1]

	local gradient = rarity_gradient_pass(id:gsub("_band_cell", "_curio_rarity"), x, y, width, height,
		rarity, nil, CURIO_GRADIENT_OPACITY)
	if gradient then
		out[#out + 1] = gradient
	end

	for i = 2, #cell do
		out[#out + 1] = cell[i]
	end
end

-- A bad material reference can crash the UI renderer instead of failing a
-- texture pass gracefully. Only allow a HUD icon through when the engine can
-- confirm that the material exists; cards remain text-only otherwise.
function Widgets.hud_icon_available(icon)
	if type(icon) ~= "string" or icon == "" then
		return false
	end

	local application = rawget(_G, "Application")
	local can_get_resource = application and application.can_get_resource

	if type(can_get_resource) ~= "function" then
		return false
	end

	local ok, available = pcall(can_get_resource, "material", icon)

	return ok and available == true
end

-- Talent definitions use texture resources, while weapon HUD icons use
-- materials. Keep the resource check separate so a missing talent texture is
-- omitted safely without weakening the weapon guard.
function Widgets.talent_icon_available(icon)
	if type(icon) ~= "string" or icon == "" then
		return false
	end

	local application = rawget(_G, "Application")
	local can_get_resource = application and application.can_get_resource

	if type(can_get_resource) ~= "function" then
		return false
	end

	local icon_available = false

	for _, kind in ipairs({ "texture", "material" }) do
		local ok, available = pcall(can_get_resource, kind, icon)

		if ok and available == true then
			icon_available = true
			break
		end
	end

	if not icon_available then
		return false
	end

	local ok, available = pcall(can_get_resource, "material", MATERIAL.talent_icon_container)

	return ok and available == true
end

-- UI colours are ARGB in the 0-255 range; expose the setting as a more useful
-- percentage and convert it to the game's byte alpha only at render time.
local DEFAULT_STENCIL_ALPHA_PERCENT = 45
local WEAPON_IMAGE_HIDDEN = Theme.ui_color("image_hidden")

-- This is the native weapon-icon canvas used by the game's HUD weapon widget
-- (HudElementPlayerWeaponHandlerSettings.weapon_icon_size).
local WEAPON_ICON_WIDTH = 256
local WEAPON_ICON_HEIGHT = WEAPON_STENCIL_HEIGHT
local HUD_UVS = {
	{ 0, 0 },
	{ 1, 1 },
}

function Widgets.stencil_alpha(value)
	local percent = tonumber(value) or DEFAULT_STENCIL_ALPHA_PERCENT

	percent = math.max(0, math.min(100, percent))

	return math.floor(percent * 255 / 100 + 0.5)
end

local function weapon_image_color()
	local percent = DEFAULT_STENCIL_ALPHA_PERCENT
	local get_mod = rawget(_G, "get_mod")
	local mod = get_mod and get_mod("what_loadout")

	if mod and type(mod.get) == "function" then
		local ok, value = pcall(mod.get, mod, "weapon_stencil_alpha")

		if ok and tonumber(value) ~= nil then
			percent = value
		end
	end

	return { Widgets.stencil_alpha(percent), 110, 110, 110 }
end

local function weapon_image_pass(out, weapon, x, y, max_width, max_height, prefix, reserve, native_stencil)
	local icon = type(weapon) == "table" and weapon.hud_icon or nil
	local hud_available = Widgets.hud_icon_available(icon)
	local available = hud_available

	if not available and not reserve then
		return false
	end

	local function fit(aspect)
		local fit_width = max_width
		local fit_height = max_height
		local width = fit_width
		local height = fit_height

		if fit_width / fit_height > aspect then
			width = math.max(1, math.floor(fit_height * aspect))
		else
			height = math.max(1, math.floor(fit_width / aspect))
		end

		return width, height
	end

	local width, height
	local offset_x
	local offset_y

	if native_stencil and hud_available then
		-- Start at the supplied body top. Preserve the HUD aspect ratio and
		-- only shrink when needed to stay inside the weapon's body.
		local scale = math.min(1, max_width / WEAPON_ICON_WIDTH, max_height / WEAPON_ICON_HEIGHT)
		width = WEAPON_ICON_WIDTH * scale
		height = WEAPON_ICON_HEIGHT * scale
		offset_x = x + math.floor((max_width - width) * 0.5)
		offset_y = y
	else
		width, height = fit(WEAPON_ICON_WIDTH / WEAPON_ICON_HEIGHT)
		offset_x = x + math.floor((max_width - width) * 0.5)
		offset_y = y + math.floor((max_height - height) * 0.5)
	end
	local pass
	pass = texture_pass(prefix .. "_icon", available and icon or MATERIAL.weapon_icon_placeholder, x, y,
		width, height, 2, nil, true)
	pass.style.uvs = HUD_UVS

	pass.style.offset[1] = offset_x
	pass.style.offset[2] = offset_y
	pass.value_id = prefix .. "_icon_value"
	pass.style.color = available and weapon_image_color() or WEAPON_IMAGE_HIDDEN
	out[#out + 1] = pass

	return available
end

function Widgets.dossier_ground(prefix, x, y, width, height)
	local ornament_width = width + 8 -- Extend four pixels past each panel corner.
	return {
		-- Follow the inventory panel recipe: a quiet dark ground, the terminal
		-- material as the readable inset, then frame/corner passes. The
		-- highlight is a frame pass; it must not be a second opaque rectangle.
		-- No outer shadow: dropshadow_large is not loaded in a fresh lobby.
		rect_pass(prefix .. "_ground", x, y, width, height, COLOR.dossier_ground, 0),
		centered_texture_pass(prefix .. "_terminal", MATERIAL.terminal_basic, 1,
			COLOR.dossier_panel, { 24, 24 }, true),
		-- Darken the background evenly beneath the frame and section content.
		rect_pass(prefix .. "_shade", x, y, width, height, COLOR.dossier_shade, 2),
		centered_texture_pass(prefix .. "_frame", MATERIAL.frame, 4,
			COLOR.dossier_frame, { BLEED_X * 2, 0 }, true),
		centered_texture_pass(prefix .. "_corner", MATERIAL.corner, 5,
			COLOR.dossier_corner, { BLEED_X * 2, 0 }, true),
		{
			pass_type = "texture",
			style_id = prefix .. "_melk_upper",
			value = MATERIAL.melk_upper,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = { ornament_width, 36 },
				offset = { 0, -12, 7 },
				strict_lifetime = true,
			},
		},
		{
			pass_type = "texture",
			style_id = prefix .. "_melk_lower",
			value = MATERIAL.melk_lower,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "bottom",
				size = { ornament_width, 36 },
				offset = { 0, 14, 7 },
				strict_lifetime = true,
			},
		},
	}
end

function Widgets.weapon_card_height(stat_columns, column_traits)
	local columns = math.max(1, tonumber(stat_columns) or STAT_CELLS)
	local stat_rows = math.ceil(STAT_CELLS / columns)
	local trait_rows = TRAIT_CELLS * 2
	local content = line_height(WEAPON_NAME_FONT) + line_height(WEAPON_STAT_FONT) * stat_rows
		+ line_height(WEAPON_TRAIT_FONT) * trait_rows

	-- Native HUD stencils are 96 px high. Keep the full weapon card at least
	-- that tall so the stencil does not cross into the following card.
	return math.max(PAD_TOP + content + PAD_BOTTOM, WEAPON_STENCIL_HEIGHT)
end

local function talent_grid_metrics(options)
	if type(options) ~= "table" or tonumber(options.columns) ~= 2 then
		return nil
	end

	local icon_size = math.max(16, tonumber(options.icon_size) or TALENT_GRID_ICON_SIZE)
	local row_height = math.max(icon_size, line_height(ROW_FONT) * 2,
		tonumber(options.row_height) or 0)

	if options.show_short_descriptions == true then
		row_height = math.max(row_height,
			line_height(ROW_FONT) + icon_size + TALENT_DESCRIPTION_GAP
				+ line_height(TALENT_DESCRIPTION_FONT))
	end
	local row_gap = math.max(0, tonumber(options.row_gap) or TALENT_GRID_ROW_GAP)

	return {
		columns = 2,
		icon_size = icon_size,
		row_height = row_height,
		row_gap = row_gap,
	}
end

function Widgets.talent_card_height(options)
	local grid = talent_grid_metrics(options)

	if grid then
		local rows = math.ceil(#TALENT_ROWS / grid.columns)

		return PAD_TOP + rows * grid.row_height + math.max(0, rows - 1) * grid.row_gap + PAD_BOTTOM
	end

	return PAD_TOP + TALENT_CONTENT + PAD_BOTTOM
end

local function talent_display_name(value)
	if type(value) == "table" then
		value = value.name or value.display_name or value.title
	end

	if type(value) ~= "string" then
		return ""
	end

	-- The stored signature string remains import-compatible, but its node
	-- choice and point count are not useful on the visual card.
	value = string.gsub(value, "^%d+%s+", "")
	value = string.gsub(value, "%s+%d+$", "")

	return value
end

Widgets.talent_display_name = talent_display_name

local function talent_type_title(key, fallback)
	local localize = rawget(_G, "Localize")
	local loc_key = TALENT_TYPE_LOCALIZATION[key]

	if type(localize) == "function" and loc_key then
		local ok, localized = pcall(localize, loc_key)

		if ok and type(localized) == "string" and localized ~= "" then
			return localized
		end
	end

	return fallback or ""
end

local function talent_short_description(value)
	if type(value) ~= "string" or value == "" then
		return ""
	end

	value = string.gsub(value, "\r\n", "\n")
	-- Enhanced Descriptions adds inline colour tags containing their own
	-- numbers. Remove the tags before looking for effect values, but keep the
	-- original formatted string for the full tooltip.
	value = string.gsub(value, "{#[^}]*}", "")
	value = string.gsub(value, "%s+", " ")
	value = string.gsub(value, "^%s+", "")
	value = string.gsub(value, "%s+$", "")

	local stop_words = {
		["and"] = true,
		["but"] = true,
		["for"] = true,
		["from"] = true,
		["if"] = true,
		["in"] = true,
		["of"] = true,
		["on"] = true,
		["per"] = true,
		["to"] = true,
		["when"] = true,
		["while"] = true,
		["with"] = true,
	}

	local function clean_word(word)
		word = string.gsub(word, "^[%s%(%[]+", "")
		word = string.gsub(word, "[%s%)%],;:.!?]+$", "")

		return word
	end

	local function word_list(text)
		local words = {}

		for word in string.gmatch(text, "%S+") do
			word = clean_word(word)

			if word ~= "" then
				words[#words + 1] = word
			end
		end

		return words
	end

	local function numeric_fragment(clause, number_start, number_end)
		local before = word_list(string.sub(clause, 1, number_start - 1))
		local after = word_list(string.sub(clause, number_end + 1))
		local prefix = {}
		local suffix = {}

		for i = math.max(1, #before - 1), #before do
			prefix[#prefix + 1] = before[i]
		end

		while #prefix > 0 and stop_words[string.lower(prefix[#prefix])] do
			if string.lower(prefix[#prefix]) == "to"
				and #prefix > 1 and string.lower(prefix[#prefix - 1]) == "up" then
				break
			end

			table.remove(prefix)
		end

		for i = 1, #after do
			local lower = string.lower(after[i])

			if stop_words[lower] or #suffix >= 4 then
				break
			end

			suffix[#suffix + 1] = after[i]
		end

		local fragment = {}

		for i = 1, #prefix do
			fragment[#fragment + 1] = prefix[i]
		end

		fragment[#fragment + 1] = string.sub(clause, number_start, number_end)

		for i = 1, #suffix do
			fragment[#fragment + 1] = suffix[i]
		end

		return table.concat(fragment, " ")
	end

	-- Keep one compact snippet around the first actual numeric effect. The
	-- line is a hint beneath the talent name, not a second clipped tooltip.
	for clause in string.gmatch(value, "[^,.;:\n]+") do
		local cursor = 1

		while true do
			local number_start, number_end = string.find(clause, "[%+%-]?%d+%.?%d*%%?", cursor)

			if not number_start then
				break
			end

			local fragment = numeric_fragment(clause, number_start, number_end)

			if fragment ~= "" then
				return fragment
			end

			cursor = number_end + 1
		end
	end

	return ""
end

Widgets.talent_short_description = talent_short_description

local function talent_hotspot(content, key)
	local id = "wl_talent_" .. key .. "_hotspot"

	local function find(container)
		if type(container) ~= "table" then
			return nil
		end

		local direct = container[id]
		if direct then
			return direct
		end

		-- Dossier sections prefix pass ids (for example t_wl_talent_*).
		-- Search by suffix so the tooltip still follows the shared hotspot.
		for name, value in pairs(container) do
			if type(name) == "string" and string.sub(name, -#id) == id then
				return value
			end
		end

		return nil
	end

	return find(content) or find(content and content.parent)
end

local function talent_hotspot_visible(content, key)
	local hotspot = talent_hotspot(content, key)

	-- Tooltip visibility follows hover, not focus, to prevent stacked panels.
	return hotspot and hotspot.is_hover == true or false
end

local function hovered_tooltip_key(content, entries)
	for key, entry in pairs(entries) do
		local hotspot = entry.hotspot_id and content[entry.hotspot_id]
		if hotspot and hotspot.is_hover == true
			or not entry.hotspot_id and talent_hotspot_visible(content, key) then
			return key
		end
	end

	return nil
end

local SUMMARY_PASSES = {
	{ id = "wl_summary_labels", alignment = "left" },
	{ id = "wl_summary_values_1", alignment = "right" },
	{ id = "wl_summary_values_2", alignment = "right" },
	{ id = "wl_summary_bonus_values", alignment = "right" },
}
local SUMMARY_SECTION_FONT = BONUS_FONT + 2
local SUMMARY_HEADING_FONT = BONUS_FONT + 1
local SUMMARY_HEADING_PASSES = {}
for i = 1, 8 do
	SUMMARY_HEADING_PASSES[i] = {
		id = "wl_summary_heading_" .. i, alignment = "left", role = "heading",
	}
end
local SUMMARY_COLUMN_GAP = 12
local SUMMARY_VALUE_MIN_WIDTH = 32
local SUMMARY_MIN_WIDTH = 280
local SUMMARY_SIDE_INSET = 12
local SUMMARY_TEXT_IDS = { "talent_type_title", "title", "description" }
local SUMMARY_TONES = {
	accent = COLOR.accent,
	label = COLOR.label,
	value = COLOR.value,
	muted = COLOR.muted,
}
local SUMMARY_ROW_TONES = {
	accent = COLOR.accent,
	total = COLOR.total,
}

local function add_build_summary_passes(UIWidget, definition)
	local source_style = definition.style.description
	local function add_pass(config, font_size)
		local style = table.clone(source_style)
		style.offset = { 0, 0, source_style.offset[3] or 0 }
		style.size = { 0, 0 }
		style.size_addition = { 0, 0 }
		style.font_size = font_size / Tooltips.FONT_SCALE
		style.horizontal_alignment = "left"
		style.vertical_alignment = "top"
		style.text_horizontal_alignment = config.alignment
		style.text_vertical_alignment = "top"
		style.text_color = table.clone(config.role == "heading" and COLOR.accent
			or config.alignment == "left" and COLOR.label or COLOR.value)
		UIWidget.add_definition_pass(definition, {
			pass_type = "text", style_id = config.id, value_id = config.id,
			value = "", style = style,
		})
	end
	for _, config in ipairs(SUMMARY_PASSES) do add_pass(config, BONUS_FONT) end
	for _, config in ipairs(SUMMARY_HEADING_PASSES) do add_pass(config, SUMMARY_HEADING_FONT) end
	local notes_style = table.clone(source_style)
	notes_style.text_color = table.clone(COLOR.label)
	notes_style.font_size = BONUS_FONT / Tooltips.FONT_SCALE
	notes_style.size_addition[1] = -SUMMARY_SIDE_INSET * 2
	UIWidget.add_definition_pass(definition, {
		pass_type = "text", style_id = "wl_summary_notes", value_id = "wl_summary_notes",
		value = "", style = notes_style,
	})
end

-- Instantiate the actual talent-builder tooltip, including its default text
-- styles, frame, gradient and shadow. Keep the game-owned definition untouched.
function Widgets.create_talent_tooltip(name, source_widget, tooltip_groups)
	if not tooltip_groups or #tooltip_groups == 0 then
		return nil
	end

	local widget, native_width = Tooltips.create(name, add_build_summary_passes, COLOR.label, UI_COLOR)
	if not widget then return nil end
	local entries = {}
	for _, group in ipairs(tooltip_groups) do
		entries[group.key] = group
	end
	widget.wl_talent_tooltip = true
	widget.wl_tooltip_source = source_widget
	widget.wl_tooltip_state = { entries = entries }
	widget.wl_native_tooltip_width = native_width
	widget.wl_tooltip_width = native_width
	widget.wl_tooltip_height = 0
	widget.wl_native_text_size_additions = {}
	for _, id in ipairs(SUMMARY_TEXT_IDS) do
		local addition = widget.style[id] and widget.style[id].size_addition
		widget.wl_native_text_size_additions[id] = addition and table.clone(addition) or false
	end
	widget.offset = { 0, 0, 130 }
	return widget
end

local function single_line_width(ui_renderer, text, style)
	if text == "" then
		return 0
	end
	measurement_size[2] = 30
	local width = SharedText.measure(Text, ui_renderer, text, style, measurement_size, true)
	return width
end

local SUMMARY_COLOR_TERMS = {
	health = { "wl_build_health", "wl_build_damage" },
	toughness = { "wl_build_toughness" },
	stamina = { "wl_color_term_stamina" },
	combat_ability = { "wl_color_term_combat_ability" },
	corruption = { "wl_short_corruption_taken_multiplier" },
	coherency = { "wl_color_term_coherency" },
	crit = { "wl_color_term_critical", "wl_color_term_crit" },
	damage = { "wl_build_damage" },
	weakspot = { "wl_color_term_weakspot" },
	cleave = { "wl_color_term_cleave" },
	impact = { "wl_build_impact" },
	wounds = { "wl_color_term_wounds" },
}

local function summary_stat_label(label, key, neutral_color)
	local family = Theme and Theme.family(key)
	local color = Widgets.family_color(key)
	local terms = family and SUMMARY_COLOR_TERMS[family]
	if color and terms then
		local lower_label = label:lower()
		for _, term_key in ipairs(terms) do
			local term = I18n.text(term_key)
			local first, last = lower_label:find(term:lower(), 1, true)
			if term ~= "" and first then
				return Widgets.tinted(label:sub(1, first - 1), neutral_color)
					.. Widgets.tinted(label:sub(first, last), color)
					.. Widgets.tinted(label:sub(last + 1), neutral_color)
			end
		end
	end
	return Widgets.tinted(label, neutral_color)
end

local function single_value(row)
	return row.optional and #(row.values or EMPTY_TABLE) == 1
end

local function summary_label_width(rows, ui_renderer, style, value_count)
	local width = 0
	for _, row in ipairs(rows) do
		local count = #(row.values or EMPTY_TABLE)
		if not row.summary_heading and count == value_count and (count ~= 1 or single_value(row)) then
			width = math.max(width, single_line_width(ui_renderer, row.label or "", style))
		end
	end
	return width
end

local function summary_table_widths(rows, ui_renderer, style)
	local widths = { 0, 0 }
	for _, row in ipairs(rows) do
		local values = row.values or EMPTY_TABLE
		if not single_value(row) then
			for i, value in ipairs(values) do
				local column = i + 2 - #values
				widths[column] = math.max(widths[column], single_line_width(ui_renderer, value, style))
			end
		end
	end
	return widths
end

local function summary_bonus_value_width(rows, ui_renderer, style)
	local width = SUMMARY_VALUE_MIN_WIDTH
	for _, row in ipairs(rows) do
		if single_value(row) then
			width = math.max(width, single_line_width(ui_renderer, row.values[1], style))
		end
	end
	return width + FIT_CROP.safety_margin
end

local function set_summary_text_inset(widget, enabled)
	for _, id in ipairs(SUMMARY_TEXT_IDS) do
		local style = widget.style[id]
		if style then
			if enabled then
				local addition = style.size_addition or { 0, 0 }
				addition[1] = -SUMMARY_SIDE_INSET * 2
				style.size_addition = addition
			else
				local original = widget.wl_native_text_size_additions[id]
				style.size_addition = original and table.clone(original) or nil
			end
		end
	end
end

local function summary_fit_label(ui_renderer, text, style, width)
	local fitted = Widgets.fit_text(ui_renderer, text, style, width, FIT_CROP)
	if fitted == text then return fitted end
	local marker = fitted:find("...", 1, true) or fitted:find("…", 1, true)
	if not marker then return fitted end
	local prefix = fitted:sub(1, marker - 1)
	local last_space = prefix:match(".*() ")
	if not last_space then return fitted end
	return prefix:sub(1, last_space - 1) .. fitted:sub(marker)
end

local function summary_width_for_rows(widget, rows, ui_renderer, screen_width)
	local style = widget.style.wl_summary_labels
	local single = summary_label_width(rows, ui_renderer, style, 1) + FIT_CROP.safety_margin
		+ SUMMARY_COLUMN_GAP + summary_bonus_value_width(rows, ui_renderer, style)
	local widths = summary_table_widths(rows, ui_renderer, style)
	local table_width = summary_label_width(rows, ui_renderer, style, 2) + FIT_CROP.safety_margin
		+ SUMMARY_COLUMN_GAP * 2 + widths[1] + widths[2]
	local needed = math.ceil(math.max(single, table_width) + SUMMARY_SIDE_INSET * 2)
	return math.min(math.max(SUMMARY_MIN_WIDTH, needed), math.max(1, screen_width - 24))
end

local function summary_column_layout(widget, rows, ui_renderer)
	local left = SUMMARY_SIDE_INSET
	local body_width = widget.wl_tooltip_width - left * 2
	local measured_label_width = summary_label_width(rows, ui_renderer, widget.style.wl_summary_labels, 1)
	local bonus_value_width = summary_bonus_value_width(rows, ui_renderer, widget.style.wl_summary_labels)
	local bonus_label_width = math.min(measured_label_width + FIT_CROP.safety_margin,
		body_width - bonus_value_width - SUMMARY_COLUMN_GAP)
	bonus_label_width = math.max(1, bonus_label_width)
	local bonus_value_offset = bonus_label_width + SUMMARY_COLUMN_GAP
	return left, body_width, bonus_label_width, bonus_value_offset, bonus_value_width
end

local function summary_grid(widget, rows, ui_renderer)
	local label_style = widget.style.wl_summary_labels
	-- Fit uses the style's measurement height. The native tooltip starts at zero,
	-- which made its crop helper shorten labels before the measured width limit.
	label_style.size[2] = 30
	local left, body_width, bonus_label_width, bonus_value_offset, bonus_value_width =
		summary_column_layout(widget, rows, ui_renderer)
	local widths = summary_table_widths(rows, ui_renderer, label_style)
	-- Keep the two top value columns together at the right of the label column.
	-- Anchoring them to half-width and full-width spread them across the tooltip
	-- and unnecessarily constrained the row labels.
	local top_value_1_width = widths[1] + FIT_CROP.safety_margin
	local top_value_1_offset = math.max(0,
		body_width - widths[2] - SUMMARY_COLUMN_GAP - top_value_1_width)
	local lines, headings, index = {}, {}, 1
	while index <= #rows do
		local row = rows[index]
		local values = row.values or EMPTY_TABLE
		if row.summary_heading then
			-- Separate headings from body rows. Consecutive headings already
			-- form a hierarchy, so keep their gap tighter.
			local previous = rows[index - 1]
			if not previous or not previous.summary_heading then
				lines[#lines + 1] = { "", "", "", "" }
			end
			lines[#lines + 1] = {
				"",
				#values == 2 and Widgets.tinted(values[1], COLOR.accent) or "",
				#values > 0 and Widgets.tinted(values[#values], COLOR.accent) or "",
				"",
			}
			headings[#headings + 1] = {
				line = #lines, label = row.label or "", section = row.summary_section == true,
			}
			index = index + 1
		elseif single_value(row) then
			local label = summary_fit_label(ui_renderer, row.label or "", label_style, bonus_label_width)
			lines[#lines + 1] = {
				summary_stat_label(label, row.stat_key, COLOR.label), "", "",
				Widgets.tinted(values[1], Widgets.family_color((row.value_keys or EMPTY_TABLE)[1])
					or SUMMARY_TONES[row.value_tone] or COLOR.value),
			}
			index = index + 1
		else
			if row.table_heading and index > 1 then
				lines[#lines + 1] = { "", "", "", "" }
			end
			local label_color = not row.stat_key and SUMMARY_ROW_TONES[row.tone] or COLOR.label
			local value_color = SUMMARY_TONES[row.value_tone] or SUMMARY_ROW_TONES[row.tone] or COLOR.value
			local value_keys = row.value_keys or EMPTY_TABLE
			local label_width = #values == 0 and body_width
				or #values == 2 and (top_value_1_offset + top_value_1_width
					- widths[1] - SUMMARY_COLUMN_GAP)
				or body_width - widths[2] - SUMMARY_COLUMN_GAP
			local label = summary_fit_label(ui_renderer, row.label or "", label_style, label_width)
			lines[#lines + 1] = {
				summary_stat_label(label, row.stat_key, label_color),
				#values == 2 and Widgets.tinted(values[1], Widgets.family_color(value_keys[1]) or value_color) or "",
				#values > 0 and Widgets.tinted(values[#values],
					Widgets.family_color(value_keys[#values]) or value_color) or "", "",
			}
			index = index + 1
		end
	end
	return {
		left = left, width = body_width, lines = lines, headings = headings,
		pass_layouts = {
			{ offset = 0, width = body_width },
			{ offset = top_value_1_offset, width = top_value_1_width },
			{ offset = 0, width = body_width },
			{ offset = bonus_value_offset, width = bonus_value_width },
		},
	}
end

local function fit_build_summary(widget, summary, ui_renderer)
	local grid = summary_grid(widget, summary.rows, ui_renderer)
	local columns = {}
	for column = 1, #SUMMARY_PASSES do columns[column] = {} end
	for _, line in ipairs(grid.lines) do
		for column = 1, #SUMMARY_PASSES do
			columns[column][#columns[column] + 1] = line[column]
		end
	end
	grid.texts = {}
	for column = 1, #SUMMARY_PASSES do
		grid.texts[column] = table.concat(columns[column], "\n")
	end
	grid.height = Tooltips.text_height(ui_renderer, widget, "wl_summary_labels",
		widget.wl_tooltip_width, grid.texts[1])
	local one_line_height = Tooltips.text_height(ui_renderer, widget, "wl_summary_labels",
		widget.wl_tooltip_width, "Ag")
	local two_line_height = Tooltips.text_height(ui_renderer, widget, "wl_summary_labels",
		widget.wl_tooltip_width, "Ag\nAg")
	local measured_line_pitch = two_line_height - one_line_height
	grid.line_pitch = measured_line_pitch > 1 and measured_line_pitch or line_height(BONUS_FONT)
	for i, heading in ipairs(grid.headings) do
		local config = SUMMARY_HEADING_PASSES[i]
		heading.pass_id = config.id
		widget.style[config.id].font_size = heading.section and SUMMARY_SECTION_FONT or SUMMARY_HEADING_FONT
		heading.height = Tooltips.text_height(ui_renderer, widget, config.id,
			widget.wl_tooltip_width, heading.label)
	end
	return { title = summary.title, description = summary.description, notes = summary.notes, grid = grid }
end

local function update_talent_tooltip(widget, source_widget, ui_renderer)
	local state = widget.wl_tooltip_state
	local key = hovered_tooltip_key(source_widget.content, state.entries)
	local entry = key and state.entries[key]
	widget.content.visible = entry ~= nil
	if not entry then
		state.active_key, state.revision = nil, nil
		return
	end
	local summary
	if entry.summary then
		set_summary_text_inset(widget, true)
		local revision = entry.revision and entry.revision() or ""
		local resolution = rawget(_G, "RESOLUTION_LOOKUP") or {}
		revision = revision .. "|" .. tostring(resolution.width) .. "|" .. tostring(resolution.height)
			.. "|" .. tostring(resolution.inverse_scale)
		if state.active_key == key and state.revision == revision then return end
		local ok, data = pcall(entry.summary)
		if not ok or type(data) ~= "table" or type(data.rows) ~= "table" or #data.rows == 0 then
			data = { title = I18n.text("wl_build_summary"), rows = { { label = I18n.text("wl_build_incomplete") } } }
		end
		local screen_w = UI.design_size(nil, nil, 1) or 1920
		widget.wl_tooltip_width = summary_width_for_rows(widget, data.rows, ui_renderer, screen_w)
		widget.content.size[1] = widget.wl_tooltip_width
		summary = fit_build_summary(widget, data, ui_renderer)
		state.revision = revision
	elseif state.active_key == key then
		return
	else
		set_summary_text_inset(widget, false)
		widget.wl_tooltip_width = widget.wl_native_tooltip_width
		widget.content.size[1] = widget.wl_tooltip_width
	end

	local content, style = widget.content, widget.style
	content.talent_type_title = entry.type_title
	content.title = summary and summary.title or entry.title
	content.description = summary and (summary.description or "") or entry.description
	local y = Tooltips.layout_text(widget, ui_renderer, TALENT_TOOLTIP_TEXT_IDS,
		widget.wl_tooltip_width)
	if summary and content.description ~= "" then y = y + Tooltips.TITLE_GAP end
	local grid = summary and summary.grid
	for c, config in ipairs(SUMMARY_PASSES) do
		local text_style = style[config.id]
		local pass_layout = grid and grid.pass_layouts[c]
		content[config.id] = grid and grid.texts[c] or ""
		text_style.offset[1] = grid and grid.left + pass_layout.offset or 0
		text_style.offset[2] = y
		text_style.size[1] = grid and pass_layout.width or 0
		text_style.size[2] = grid and grid.height or 0
	end
	for i, config in ipairs(SUMMARY_HEADING_PASSES) do
		local text_style = style[config.id]
		local heading = grid and grid.headings[i]
		content[config.id] = heading and heading.label or ""
		text_style.offset[1] = grid and grid.left or 0
		if heading then
			text_style.offset[2] = y + (heading.line - 1) * grid.line_pitch
				+ (grid.line_pitch - heading.height) / 2
		else
			text_style.offset[2] = y
		end
		text_style.size[1] = heading and grid.width or 0
		text_style.size[2] = heading and heading.height or 0
	end
	if grid then
		y = y + grid.height
	end
	content.wl_summary_notes = summary and summary.notes or ""
	local notes_style = style.wl_summary_notes
	if notes_style and content.wl_summary_notes ~= "" then
		y = y + Tooltips.TITLE_GAP
		notes_style.offset[2] = y
		notes_style.size[2] = Tooltips.text_height(ui_renderer, widget, "wl_summary_notes", widget.wl_tooltip_width)
		y = y + notes_style.size[2]
	end
	local _, height = Tooltips.finish(widget, widget.wl_tooltip_width, y)
	widget.wl_tooltip_height = height
	state.active_key = key
end

-- Anchor to the final hotspot style, which includes the dossier section's
-- offset and prefix. The whole-card bottom is unrelated to the hovered icon.
function Widgets.position_talent_tooltip(view, source_widget, tooltip_widget, scenegraph_override)
	if type(view) ~= "table" or type(source_widget) ~= "table" or type(tooltip_widget) ~= "table"
		or type(view._scenegraph_world_position) ~= "function"
		or type(view._scenegraph_size) ~= "function" then
		return false
	end

	update_talent_tooltip(tooltip_widget, source_widget, view._ui_renderer)
	if not tooltip_widget.content.visible then
		return false
	end

	local scenegraph = scenegraph_override or view._ui_scenegraph or view._ui_overlay_scenegraph
	local source_id = source_widget.scenegraph_id
	local tooltip_id = tooltip_widget.scenegraph_id
	local ok_source_position, source_position = pcall(view._scenegraph_world_position, view, source_id, nil, scenegraph)
	local ok_origin, origin = pcall(view._scenegraph_world_position, view, tooltip_id, nil, scenegraph)
	local source_size = source_widget.content and source_widget.content.size
	local source_width = source_size and tonumber(source_size[1])
	local source_height = source_size and tonumber(source_size[2])
	local ok_source_size = source_width ~= nil and source_height ~= nil

	if not ok_source_size then
		ok_source_size, source_width, source_height = pcall(view._scenegraph_size, view, source_id, scenegraph)
	end
	local tooltip_width = tonumber(tooltip_widget.wl_tooltip_width)
	local tooltip_height = tonumber(tooltip_widget.wl_tooltip_height)
	local ok_tooltip_size = tooltip_width ~= nil and tooltip_height ~= nil

	if not ok_tooltip_size then
		ok_tooltip_size, tooltip_width, tooltip_height = pcall(view._scenegraph_size, view, tooltip_id, scenegraph)
	end

	if not ok_source_position or type(source_position) ~= "table"
		or not ok_origin or type(origin) ~= "table"
		or not ok_source_size or not tonumber(source_width) or not tonumber(source_height)
		or not ok_tooltip_size or not tonumber(tooltip_width) or not tonumber(tooltip_height) then
		return false
	end

	local source_offset = source_widget.offset or {}
	local source_x = source_position[1] + (source_offset[1] or 0)
	local source_y = source_position[2] + (source_offset[2] or 0)
	local state = tooltip_widget.wl_tooltip_state
	local entry = state.entries[state.active_key]
	local hotspot_style = entry.hotspot_id and source_widget.style[entry.hotspot_id]
		or talent_hotspot(source_widget.style, state.active_key)
	local hotspot_offset = hotspot_style and hotspot_style.offset or {}
	local hotspot_width = hotspot_style and hotspot_style.size and hotspot_style.size[1] or source_width
	local anchor_x = source_x + (hotspot_offset[1] or 0)
	local anchor_y = source_y + (hotspot_offset[2] or 0)
	local gap, margin = 12, 12
	local right_x = anchor_x + hotspot_width + gap
	local left_x = anchor_x - tooltip_width - gap
	local x, y = right_x, anchor_y
	local screen_width, screen_height = UI.design_size(nil, nil, 1)

	if screen_width and screen_height then
		if right_x + tooltip_width > screen_width - margin then
			-- Prefer the left side if it fits, otherwise use the roomier side
			-- before clamping (for unusually narrow windows).
			if left_x >= margin or anchor_x > screen_width - anchor_x - hotspot_width then
				x = left_x
			end
		end
		x, y = UI.clamp_rect(x, y, tooltip_width, tooltip_height, screen_width, screen_height, margin)
	end

	tooltip_widget.offset = tooltip_widget.offset or { 0, 0, 0 }
	-- The tooltip widget is attached to screen; its offset is local to that
	-- node, while the anchor and edge checks above use world coordinates.
	tooltip_widget.offset[1] = x - origin[1]
	tooltip_widget.offset[2] = y - origin[2]
	tooltip_widget.offset[3] = 130

	return true
end

function Widgets.talent_hovered(widget, prefix)
	if type(widget) ~= "table" then
		return nil
	end

	local content = widget.content
	prefix = prefix or ""

	for i = 1, #TALENT_ROWS do
		local key = TALENT_ROWS[i].key
		local hotspot = talent_hotspot(content, key)

		if prefix ~= "" and content then
			hotspot = content[prefix .. "wl_talent_" .. key .. "_hotspot"] or hotspot
		end

		if hotspot and (hotspot.is_hover or hotspot.is_focused) then
			return key
		end
	end

	return nil
end

function Widgets.talent_card_passes(talents, card_width, y_offset, card_height, ui_renderer, skip_ground, label_width, talent_icons, talent_descriptions, options)
	local passes = {}
	local tooltip_groups = {}
	local render_options = type(options) == "table" and options or {}

	if type(talents) ~= "table" then
		return passes
	end

	local y = y_offset or 0
	local height = card_height or Widgets.talent_card_height(render_options)
	if not skip_ground then
		local ground = panel_passes("wl_talent", -BLEED_X, y - PAD_TOP, card_width + BLEED_X * 2, height, COLOR.ground, COLOR.border)

		for i = 1, #ground do
			passes[#passes + 1] = ground[i]
		end
	end

	local label_column = tonumber(label_width) or TALENT_LABEL_WIDTH
	local value_start = label_column + TALENT_GAP
	local grid = talent_grid_metrics(render_options)
	local compact_grid = grid and render_options.show_short_descriptions ~= true
	local column_width = grid and math.floor((card_width - TALENT_GAP) / grid.columns) or card_width

	for i = 1, #TALENT_ROWS do
		local row = TALENT_ROWS[i]
		local cell_x = grid and ((i - 1) % grid.columns) * (column_width + TALENT_GAP) or 0
		local grid_row = grid and math.floor((i - 1) / grid.columns) or 0
		local row_y = y + (grid and grid_row * (grid.row_height + grid.row_gap) or (i - 1) * line_height(ROW_FONT))
		local value_y = row_y
		local value_x = grid and cell_x or value_start
		local value_width = grid and column_width or math.max(1, card_width - value_x)
		local cell_padding = grid and 2 or 0
		local icon_y = grid and row_y + line_height(ROW_FONT) or row_y
		local icon = type(talent_icons) == "table" and talent_icons[row.key] or nil
		local has_icon = Widgets.talent_icon_available(icon)
		local icon_size = grid and grid.icon_size or TALENT_ICON_SIZE
		local text_y = row_y

		if compact_grid then
			icon_y = row_y + math.floor((grid.row_height - icon_size) / 2)
			text_y = row_y + math.floor((grid.row_height - line_height(ROW_FONT) * 2) / 2)
		end

		if grid then
			local label_inset = compact_grid and has_icon and (icon_size + TALENT_ICON_GAP) or 0
			local label_width_for_cell = math.max(1, column_width - cell_padding * 2 - label_inset)
			local label = text_pass("wl_talent_" .. row.key .. "_l", row.label,
				cell_x + cell_padding + label_inset, text_y, label_width_for_cell, ROW_FONT, COLOR.accent)
			passes[#passes + 1] = label
			value_y = icon_y
			value_x = cell_x + cell_padding
			value_width = math.max(1, column_width - cell_padding * 2)
		else
			local label = text_pass("wl_talent_" .. row.key .. "_l", row.label,
				0, row_y, label_column, ROW_FONT, COLOR.accent)
			passes[#passes + 1] = label
		end

		if has_icon then
			local icon_id = "wl_talent_" .. row.key .. "_icon"
			-- Talent definitions expose a texture, but the UI renderer's texture
			-- pass consumes a material. Feed the source texture through the same
			-- native container material used by the talent tree.
			local icon_pass = texture_pass(icon_id, MATERIAL.talent_icon_container, value_x, value_y,
				icon_size, icon_size, 4, COLOR.name, false, {
				frame = MATERIAL.talent_icon_frame,
				icon = icon,
				icon_mask = MATERIAL.talent_icon_mask,
				intensity = 0,
				saturation = 1,
			})
			local hotspot_id = "wl_talent_" .. row.key .. "_hotspot"
			local hotspot = {
				pass_type = "hotspot",
				content_id = hotspot_id,
				style_id = hotspot_id,
				content = { use_is_focused = true },
				style = {
					horizontal_alignment = "left",
					vertical_alignment = "top",
					-- Keep one-column hitboxes inside their row.
					offset = { value_x, value_y, 5 },
					size = { icon_size, grid and icon_size or line_height(ROW_FONT) },
				},
			}

			passes[#passes + 1] = icon_pass
			passes[#passes + 1] = hotspot
			value_x = value_x + icon_size + TALENT_ICON_GAP
			value_width = grid
				and math.max(1, column_width - (value_x - cell_x) - 2)
				or math.max(1, card_width - value_x)
		end

		if compact_grid then
			value_y = text_y + line_height(ROW_FONT)
		end

		local raw_value = talents[row.key]
		local display_value = talent_display_name(raw_value)
		local value = text_pass("wl_talent_" .. row.key .. "_v",
			display_value ~= "" and display_value or "-", value_x, value_y,
			value_width, ROW_FONT, COLOR.name)

		value.value = Widgets.fit_text(ui_renderer, value.value, value.style, value_width, FIT_NAME)
		passes[#passes + 1] = value

		local description = type(talent_descriptions) == "table" and talent_descriptions[row.key] or nil
		if grid and render_options.show_short_descriptions == true and type(description) == "string" then
			local short = talent_short_description(description)

			if short ~= "" then
				local description_pass = text_pass("wl_talent_" .. row.key .. "_description", short,
					cell_x + cell_padding, icon_y + icon_size + TALENT_DESCRIPTION_GAP,
					math.max(1, column_width - cell_padding * 2), TALENT_DESCRIPTION_FONT, COLOR.muted)
				description_pass.value = Widgets.fit_text(ui_renderer, description_pass.value,
					description_pass.style, description_pass.style.size[1], {
						auto_fit = true, truncate = false, single_line = true, safety_margin = 1,
					})
				passes[#passes + 1] = description_pass
			end
		end
		if not grid or render_options.show_tooltips ~= false then
			if has_icon and type(description) == "string" and description ~= "" then
				tooltip_groups[#tooltip_groups + 1] = {
					key = row.key,
					title = display_value,
					type_title = talent_type_title(row.key, row.label),
					description = description,
				}
			end
		end
	end

	return passes, tooltip_groups
end

local COMPACT_HEIGHT = 82
local COMPACT_WEAPON_TOP = { 0, 41 }
local COMPACT_CLASS_WIDTH = 106
local COMPACT_GROUND = Theme.ui_color("compact_ground")
local COMPACT_STENCIL_X = 2
local COMPACT_STENCIL_HEIGHT = 39
-- The row height caps the stencil, so the gutter is the width that height
-- fills at the native icon aspect. Wash and text column follow from it.
local COMPACT_STENCIL_WIDTH = math.floor(COMPACT_STENCIL_HEIGHT * WEAPON_ICON_WIDTH / WEAPON_ICON_HEIGHT)
local COMPACT_TEXT_X = COMPACT_STENCIL_X + COMPACT_STENCIL_WIDTH + 8
local COMPACT_TRAIT_GAP = 8
local COMPACT_TRAIT_FIT = { auto_fit = true, truncate = true, single_line = true, safety_margin = 2 }

function Widgets.compact_card_height()
	return COMPACT_HEIGHT
end

local function compact_trait_text(trait, kind)
	if type(trait) ~= "table" then
		return "", COLOR.muted
	end

	if kind == "blessing" then
		local tier, color = Widgets.tier_label(trait.tier)
		local name = trait.name or ""

		-- Match the full card: only the rank is coloured, while the trait name
		-- remains the ordinary value colour. Inline markup keeps the compact
		-- one-pass layout without giving the two card types different meaning.
		return tier ~= "" and (Widgets.tinted(tier, color) .. " " .. name) or name, COLOR.value
	end

	local amount = trait.amount and trait.amount ~= "" and tostring(trait.amount) or ""
	local color = Widgets.rank_color(trait.rarity, "perk") or COLOR.value
	local name = trait.display_name or trait.name or ""

	return amount ~= "" and (Widgets.tinted(amount, color) .. " " .. name) or name, COLOR.value
end


-- Both weapons use the same title/detail rhythm. The stencil has its own
-- gutter; the four traits share one line instead of crossing the weapon title.
local function compact_weapon_passes(out, weapon, kind, top, card_width, ui_renderer, reserve_icons, has_class)
	weapon = type(weapon) == "table" and weapon or EMPTY_TABLE
	local lower_kind = string.lower(kind)
	local text_width = math.max(1, card_width - COMPACT_TEXT_X - 6)
	local name_width = math.max(1, text_width - (has_class and COMPACT_CLASS_WIDTH or 0))
	local rarity_gradient = rarity_gradient_pass("wl_compact_" .. lower_kind .. "_rarity",
		COMPACT_STENCIL_X, top, COMPACT_STENCIL_WIDTH, 41, weapon.rarity, 0.5)
	if rarity_gradient then
		out[#out + 1] = rarity_gradient
	end
	weapon_image_pass(out, weapon, COMPACT_STENCIL_X, top + 1,
		COMPACT_STENCIL_WIDTH, COMPACT_STENCIL_HEIGHT,
		"wl_compact_" .. lower_kind, reserve_icons)

	local name = text_pass("wl_compact_" .. lower_kind .. "_name", weapon.name or "-",
		COMPACT_TEXT_X, top + 1, name_width, 14, COLOR.value)
	name.style.single_line = true
	name.value = Widgets.fit_text(ui_renderer, name.value, name.style, name_width, FIT_NAME)
	out[#out + 1] = name

	-- Blessings are normally just a tier and a short name; perks include their
	-- condition, so give the latter the wider columns.
	local available = text_width - COMPACT_TRAIT_GAP * 3
	local widths = { available * 0.20, available * 0.20, available * 0.30, available * 0.30 }
	local x = COMPACT_TEXT_X
	for column = 1, 4 do
		local is_blessing = column <= 2
		local index = is_blessing and column or column - 2
		local traits = is_blessing and weapon.blessings or weapon.perks
		local value, color = compact_trait_text((traits or EMPTY_TABLE)[index],
			is_blessing and "blessing" or "perk")
		local id = string.format("wl_compact_%s_%s_%d", lower_kind, is_blessing and "bless" or "perk", index)
		local trait = text_pass(id, value, x, top + 22, widths[column], 11, color)
		trait.style.single_line = true
		trait.value = Widgets.fit_text(ui_renderer, value, trait.style, widths[column], COMPACT_TRAIT_FIT)
		out[#out + 1] = trait
		x = x + widths[column] + COMPACT_TRAIT_GAP
	end
end

function Widgets.compact_loadout_card_passes(loadout, card_width, ui_renderer, reserve_icons)
	local passes = {}

	if type(loadout) ~= "table" then
		return passes
	end

	local width = card_width or 500
	local ground = panel_passes("wl_compact", 0, 0, width, COMPACT_HEIGHT, COMPACT_GROUND, COLOR.border)

	for i = 1, #ground do
		passes[#passes + 1] = ground[i]
	end

	-- Keep both passes in empty seeds so profiles can populate them later.
	-- The icon never inherits the smaller class-label font or its text fitting.
	local class_x = width - COMPACT_CLASS_WIDTH
	local icon = text_pass("wl_compact_class_icon", loadout.archetype_icon or "",
		class_x, 0, 24, 18, COLOR.accent)
	icon.style.single_line = true
	passes[#passes + 1] = icon
	local label = text_pass("wl_compact_melee_header", class_label(nil, loadout.archetype),
		class_x + 26, 4, COMPACT_CLASS_WIDTH - 32, 11, COLOR.accent)
	label.style.single_line = true
	label.value = Widgets.fit_text(ui_renderer, label.value, label.style, label.style.size[1], FIT_NAME)
	passes[#passes + 1] = label

	passes[#passes + 1] = rect_pass("wl_compact_weapon_rule", 6, 40, width - 12, 1, COLOR.rule, 1)

	compact_weapon_passes(passes, loadout.melee, "MELEE", COMPACT_WEAPON_TOP[1], width, ui_renderer,
		reserve_icons, true)
	compact_weapon_passes(passes, loadout.ranged, "RANGED", COMPACT_WEAPON_TOP[2], width, ui_renderer,
		reserve_icons)

	return passes
end

function Widgets.weapon_card_passes(weapon, card_width, y_offset, card_height, ui_renderer, skip_ground, stat_columns, frame_stats, single_box, column_traits, native_stencil, options)
	local passes = {}
	local tooltip_groups = {}
	options = options or {}

	if type(weapon) ~= "table" then
		return passes
	end

	local y = y_offset or 0
	local row = y
	local title_height = line_height(WEAPON_NAME_FONT)
	local content_inset = single_box and 6 or 0
	local name_x = single_box and content_inset or 1
	local name_gutter = single_box and 4 or TRAIT_GUTTER
	local name_width = math.max(1, card_width - RATING_WIDTH - name_gutter - name_x)
	local name = text_pass("wl_name", weapon.name, name_x, row, name_width, WEAPON_NAME_FONT, COLOR.value)
	name.style.line_spacing = 1.2
	name.style.single_line = true
	name.style.size[2] = title_height
	name.value = Widgets.fit_text(ui_renderer, name.value, name.style, name_width, FIT_NAME)
	local height = card_height or Widgets.weapon_card_height(stat_columns, column_traits)
	if not skip_ground then
		local ground = panel_passes("wl_card", -BLEED_X, y - PAD_TOP, card_width + BLEED_X * 2, height, COLOR.ground, COLOR.border)

		for i = 1, #ground do
			passes[#passes + 1] = ground[i]
		end
	end

	-- Use the bottom edge of the name divider as the stencil's top. The
	-- remaining body bounds keep it behind the stats/traits of this weapon.
	local body_top = row + title_height
	local body_height = math.max(1, height - PAD_TOP - title_height - PAD_BOTTOM)
	weapon_image_pass(passes, weapon, single_box and 2 or 0, body_top,
		card_width - (single_box and 4 or 0), body_height, "wl_weapon", false, native_stencil)

	passes[#passes + 1] = rect_pass("wl_weapon_header", 0, row - 1,
		card_width, title_height + 1, COLOR.weapon_header, 1)
	local rarity_gradient = rarity_gradient_pass("wl_weapon_rarity", 0, row - 1,
		card_width, height + 1, weapon.rarity, DOSSIER_RARITY_Z)
	if rarity_gradient then
		passes[#passes + 1] = rarity_gradient
	end
	passes[#passes + 1] = rect_pass("wl_weapon_header_rule", 0,
		row + title_height - 1, card_width, 1, COLOR.weapon_rule, 2)

	local rating = text_pass("wl_rating", weapon.rating and tostring(weapon.rating) or "", card_width - RATING_WIDTH, row, RATING_WIDTH - 1, WEAPON_NAME_FONT, COLOR.value)

	rating.style.text_horizontal_alignment = "right"

	passes[#passes + 1] = name
	passes[#passes + 1] = rating

	row = row + title_height

	local stats = weapon.stats or {}
	local columns = math.max(1, tonumber(stat_columns) or STAT_CELLS)
	local stat_rows = math.ceil(STAT_CELLS / columns)
	local stat_grid_width = card_width - (single_box and content_inset * 2 or 0)
	local stat_cell = math.floor(stat_grid_width / columns)
	local stat_line = line_height(WEAPON_STAT_FONT)

	if frame_stats and not single_box then
		local group = panel_passes("wl_stat_group", 1, row - 1, card_width - 2,
			stat_line * stat_rows + 1, COLOR.cell, COLOR.cell_border)

		for i = 1, #group do
			passes[#passes + 1] = group[i]
		end
	end

	for i = 1, STAT_CELLS do
		local stat = stats[i]
		local stat_row = math.floor((i - 1) / columns)
		local stat_column = (i - 1) % columns
		local cell_x = content_inset + stat_column * stat_cell
		local cell_y = row + stat_row * stat_line
		local stat_label_color = single_box and COLOR.name or COLOR.label
		local stat_label = stat and (Abbrev and stat.display_key and Abbrev.stat(stat.display_key, stat.weapon_kind) or stat.key) or ""
		pair_passes(passes, "wl_stat_" .. i, stat_label, stat and (stat.value ~= nil and tostring(stat.value) or "?") or "", cell_x + 1, cell_y, stat_cell - 2, STAT_VALUE_WIDTH, STAT_GUTTER, WEAPON_STAT_FONT, stat_label_color, COLOR.accent)
	end

	row = row + stat_line * stat_rows

	local blessings = weapon.blessings or {}
	local perks = weapon.perks or {}
	local trait_line = line_height(WEAPON_TRAIT_FONT)

	local function trait_pair_pass(index, kind, value, name, color, cell_x, y, cell_width, inline_summary)
		local width = cell_width or card_width
		local trait_inset = single_box and 0 or TRAIT_INSET
		local content_x = cell_x + trait_inset
		local content_width = math.max(1, width - trait_inset)
		local value_width = math.min(TRAIT_VALUE_WIDTH, content_width)
		local name_x = content_x + value_width + TRAIT_VALUE_GUTTER
		local name_width = math.max(1, content_width - value_width - TRAIT_VALUE_GUTTER)
		local value_pass = text_pass("wl_" .. kind .. "_" .. index .. "_v", value,
			content_x, y, value_width, WEAPON_TRAIT_FONT, color)
		local name_pass = text_pass("wl_" .. kind .. "_" .. index, name,
			name_x, y, name_width, WEAPON_TRAIT_FONT, COLOR.value)
		name_pass.style.size[2] = trait_line
		name_pass.style.single_line = true

		value_pass.style.text_horizontal_alignment = "right"
		if inline_summary then
			name_pass.style.line_spacing = 1.2
		end
		name_pass.value = Widgets.fit_text(ui_renderer, name_pass.value, name_pass.style,
				name_width, kind == "bless" and {
					auto_fit = options.auto_fit_long_blessing_names ~= false,
					truncate = options.truncate_long_blessing_names == true,
					single_line = true, safety_margin = 1,
				} or FIT_TRAIT)
		passes[#passes + 1] = value_pass
		passes[#passes + 1] = name_pass
	end

	local function blessing_pass(index, cell_x, y, cell_width)
		local blessing = blessings[index]
		local tier, tier_color = Widgets.tier_label(blessing and blessing.tier)

		local name = blessing and blessing.name or ""
		local full_description = blessing and blessing.description
		if options.show_tooltips ~= false and type(full_description) == "string" and full_description ~= "" then
			local id = "wl_bless_" .. index .. "_hotspot"
			passes[#passes + 1] = {
				pass_type = "hotspot", content_id = id, style_id = id,
				content = { use_is_focused = true },
				style = { offset = { cell_x, y, 5 }, size = { cell_width, trait_line },
					horizontal_alignment = "left", vertical_alignment = "top" },
			}
			tooltip_groups[#tooltip_groups + 1] = {
				key = "bless_" .. index, hotspot_id = id,
				title = tier ~= "" and (tier .. " " .. name) or name,
				type_title = "", description = full_description,
			}
		end
		local description = options.show_blessing_summaries ~= false and BlessingSummaries
			and BlessingSummaries.render(blessing) or ""
		if description ~= "" then name = name .. ": " .. description end
		trait_pair_pass(index, "bless", tier, name,
			tier_color, cell_x, y, cell_width, description ~= "")
	end

	local function perk_pass(index, cell_x, y, cell_width)
		local perk = perks[index]
		local tint = perk and Widgets.rank_color(perk.rarity, "perk") or COLOR.value
		local amount = perk and perk.amount and perk.amount ~= "" and tostring(perk.amount) or ""
		local name = perk and (perk.display_name or perk.name) or ""
		trait_pair_pass(index, "perk", amount, name, tint, cell_x, y, cell_width)
	end

	local trait_grid_width = card_width - (single_box and content_inset * 2 or 0)
	local trait_origin = content_inset

	-- Keep blessings and perks stacked, with their tier/amount in one fixed
	-- value column and the readable trait name in the second column.
	for i = 1, TRAIT_CELLS do
		local trait_y = row + (i - 1) * trait_line
		blessing_pass(i, trait_origin, trait_y, trait_grid_width)
	end
	for i = 1, TRAIT_CELLS do
		local trait_y = row + (TRAIT_CELLS + i - 1) * trait_line
		perk_pass(i, trait_origin, trait_y, trait_grid_width)
	end

	return passes, tooltip_groups
end

local function order_of(key)
	return Abbrev and Abbrev.order(key) or 99
end

-- A real stat id only becomes its own totals-band row when it is the one
-- id CURIO_ORDER names for its curio; siblings (enemy-family variants, the
-- paired regen delay) stay in .effects but never get a second visible row.
local function displayable(key)
	return Abbrev ~= nil and Abbrev.CURIO_ORDER ~= nil and Abbrev.CURIO_ORDER[key] ~= nil
end

-- Sort a copy; callers retain the original bonus order.
local function ordered_bonuses(bonuses)
	local out = {}

	for i = 1, #bonuses do
		out[i] = bonuses[i]
	end

	table.sort(out, function(a, b)
		if a.innate ~= b.innate then
			return a.innate and true or false
		end

		local oa, ob = order_of(a.key), order_of(b.key)

		if oa ~= ob then
			return oa < ob
		end

		return tostring(a.key) < tostring(b.key)
	end)

	return out
end

local function sorted_keys(totals)
	local keys = {}

	for key in pairs(totals) do
		if displayable(key) then
			keys[#keys + 1] = key
		end
	end

	table.sort(keys, function(a, b)
		local oa, ob = order_of(a), order_of(b)

		if oa ~= ob then
			return oa < ob
		end

		return a < b
	end)

	return keys
end

function Widgets.curio_sum_rows(totals)
	if type(totals) ~= "table" then
		return 0
	end

	local count = 0

	for key in pairs(totals) do
		if displayable(key) then
			count = count + 1
		end
	end

	if count == 0 then
		return 0
	end

	return math.ceil(count / SUM_COLUMNS)
end

function Widgets.curio_band_height(sum_rows)
	local rows = sum_rows or MAX_SUM_ROWS

	if rows <= 0 then
		return PAD_TOP + BAND_RULE_TOP + PAD_BOTTOM
	end

	return PAD_TOP + BAND_SUM_TOP + line_height(SUM_FONT) * rows + PAD_BOTTOM
end

function Widgets.curio_band_passes(slots, totals, panel_width, as_display, single_display, combine, skip_ground, label_display, single_box)
	local passes = {}

	if type(slots) ~= "table" then
		return passes, Widgets.curio_band_height(0)
	end

	local band_inset = single_box and 6 or 0
	local band_width = panel_width
	local inner_width = panel_width - band_inset * 2
	local column = math.floor(band_width / SUM_COLUMNS)
	local remainder = band_width - column * SUM_COLUMNS
	local column_widths = {}
	local column_offsets = {}
	local offset = band_inset

	for i = 1, SUM_COLUMNS do
		column_offsets[i] = offset
		column_widths[i] = column + (i <= remainder and 1 or 0)
		offset = offset + column_widths[i]
	end

	local sum_rows = type(as_display) == "function" and Widgets.curio_sum_rows(totals) or 0
	local height = Widgets.curio_band_height(sum_rows)
	if not skip_ground then
		local ground = panel_passes("wl_band", -BLEED_X, -PAD_TOP, panel_width + BLEED_X * 2, height, COLOR.ground, COLOR.border)

		for i = 1, #ground do
			passes[#passes + 1] = ground[i]
		end
	end

	if not single_box then
		for i = 1, SUM_COLUMNS do
			local slot = slots[i]
			curio_cell_passes(passes, "wl_band_cell_" .. i, column_offsets[i] + 1, -PAD_TOP + 1,
				column_widths[i] - 2, BAND_RULE_TOP + PAD_TOP - 2, slot and slot.rarity)
		end
	end

	for i = 1, #slots do
		local slot = slots[i]
		local x = column_offsets[i] or (i - 1) * column
		local slot_width = column_widths[i] or column
		local rating_width = 0
		local content_inset = single_box and band_inset or BLEED_X
		local content_x = x + content_inset + rating_width
		local content_width = slot_width - content_inset - rating_width
		if single_box then
			local gradient = rarity_gradient_pass("wl_curio_rarity_" .. i,
				x - BLEED_X, -PAD_TOP, slot_width + BLEED_X * 2, height,
				slot.rarity, DOSSIER_RARITY_Z, CURIO_GRADIENT_OPACITY)
			if gradient then
				passes[#passes + 1] = gradient
			end
		end

		local rating = text_pass("wl_curio_rating_" .. i,
			slot.rating and tostring(slot.rating) or "", single_box and x or (x + 1), 0,
			single_box and content_width or (slot_width - 2),
			TITLE_FONT, COLOR.value)

		rating.style.text_horizontal_alignment = single_box and "left" or "center"
		passes[#passes + 1] = rating

		local bonuses = ordered_bonuses(slot.bonuses)

		for j = 1, math.min(#bonuses, MAX_BONUS_ROWS) do
			local bonus = bonuses[j]

			local shown = type(single_display) == "function" and single_display(bonus.key, bonus.value) or ""
			if (bonus.key == "toughness_regen_delay" or bonus.key == "toughness_regen_rate") and not bonus.effects then shown = "?" end

			-- Missing numeric data must not look like a complete calculated value.
			if shown == "" then
				shown = "?"
			end
			local family = Widgets.family_color(bonus.key)

			local label_text = type(label_display) == "function" and label_display(bonus.key)
				or (Abbrev and Abbrev.curio(bonus.key) or bonus.key)
			local label = Widgets.tinted(label_text, family or COLOR.name)
			-- The number is a roll/rarity level, not another semantic stat label.
			local value = Widgets.tinted(shown, curio_value_color(bonus))

			curio_pair_passes(passes, "wl_curio_" .. i, value, label,
				content_x, BAND_BONUS_TOP + (j - 1) * line_height(BONUS_FONT),
				content_width, BONUS_FONT, j)
		end
	end

	if sum_rows > 0 then
		local keys = sorted_keys(totals)

		passes[#passes + 1] = rect_pass("wl_sum_rule", 0, BAND_RULE_TOP, panel_width, 1, COLOR.rule, 1)
		passes[#passes + 1] = text_pass("wl_sum_head", "CURIO SUM", band_inset + 1, BAND_HEAD_TOP,
			inner_width - 2, HEAD_FONT, COLOR.muted)

		for c = 1, SUM_COLUMNS do
			for r = 1, sum_rows do
				local key = keys[(r - 1) * SUM_COLUMNS + c]

				if key then
					local family = Widgets.family_color(key)

					local label_text = type(label_display) == "function" and label_display(key)
						or (Abbrev and Abbrev.curio(key) or key)
					local label = Widgets.tinted(label_text, family or COLOR.name)
					local value = Widgets.tinted(as_display(key, totals[key]), COLOR.accent)

					curio_pair_passes(passes, "wl_sum_" .. c, value, label,
						column_offsets[c] + band_inset, BAND_SUM_TOP + (r - 1) * line_height(SUM_FONT),
						column_widths[c] - band_inset, SUM_FONT, r)
				end
			end
		end
	end

	return passes, height
end

local DOSSIER_PAD = 6
local DOSSIER_INSET = 2
local CREST_GAP = 4
local SECTION_GAP = 9
local CONTENT_Z = 5
local HEADER_INSET = 12
local HEADER_CLASS_WIDTH = 92
local CLASS_FONT = 12

Widgets.DOSSIER_PAD = DOSSIER_PAD
Widgets.DOSSIER_INSET = DOSSIER_INSET
Widgets.SECTION_GAP = SECTION_GAP

-- Dossier sections need unique ids and offsets inside the shared widget.
local function place(passes, into, dy, prefix, dx)
	for i = 1, #passes do
		local pass = passes[i]
		local offset = pass.style and pass.style.offset

		if offset then
			offset[1] = offset[1] + (dx or 0)
			offset[2] = offset[2] + dy
			offset[3] = (offset[3] or 0) + CONTENT_Z
		end

		if pass.style_id then
			pass.style_id = prefix .. pass.style_id
		end

		if pass.value_id then
			pass.value_id = prefix .. pass.value_id
		end
		if pass.content_id then
			pass.content_id = prefix .. pass.content_id
		end

		into[#into + 1] = pass
	end
end

function Widgets.crest_height()
	return line_height(TITLE_FONT) + CREST_GAP
end

function Widgets.dossier_passes(crest, sections, card_width, ui_renderer)
	local passes, body = {}, {}
	local tooltip_groups = {}
	-- Ornaments overlap the panel edges; only content padding belongs in its height.
	local y = DOSSIER_PAD
	local drawn = 0
	local inner_width = math.max(1, card_width - DOSSIER_INSET * 2)

	if type(crest) == "table" and crest.name then
		body[#body + 1] = rect_pass("wl_crest_band", DOSSIER_INSET, y - 3, inner_width,
			Widgets.crest_height() + 1, COLOR.header, CONTENT_Z - 1)
		body[#body + 1] = rect_pass("wl_crest_glow", DOSSIER_INSET, y + Widgets.crest_height() - 2,
			inner_width, 2, COLOR.header_glow, CONTENT_Z)

		local name_width = math.max(1, card_width - HEADER_CLASS_WIDTH - HEADER_INSET * 2)
		local name = text_pass("wl_crest_name", crest.name, HEADER_INSET, y,
			name_width, TITLE_FONT, COLOR.name)
		name.style.single_line = true
		name.value = Widgets.fit_text(ui_renderer, crest.name, name.style, name_width,
			{auto_fit = true, truncate = true, single_line = true, safety_margin = 2})
		local klass = text_pass("wl_crest_class", class_label(crest.archetype_icon, crest.archetype),
			card_width - HEADER_CLASS_WIDTH - HEADER_INSET, y,
			HEADER_CLASS_WIDTH, CLASS_FONT, COLOR.accent)
		klass.style.single_line = true
		klass.value = Widgets.fit_text(ui_renderer, klass.value, klass.style, HEADER_CLASS_WIDTH,
			{auto_fit = true, truncate = true, single_line = true, safety_margin = 2})

		klass.style.text_horizontal_alignment = "right"
		place({ name, klass }, body, 0, "")
		if crest.name_hotspot then
			body[#body + 1] = {
				pass_type = "hotspot", content_id = "wl_crest_hotspot", style_id = "wl_crest_hotspot",
				content = { use_is_focused = true },
				style = { offset = { HEADER_INSET, y, CONTENT_Z + 1 },
					size = { name_width, Widgets.crest_height() },
					horizontal_alignment = "left", vertical_alignment = "top" },
			}
		end

		y = y + Widgets.crest_height()
	end

	for i = 1, #sections do
		local section = sections[i]

		if section and #section.passes > 0 then
			if drawn > 0 then
				local rule_y = y + math.floor(SECTION_GAP * 0.5)
				local rule = rect_pass("wl_dossier_rule_" .. i, DOSSIER_INSET, rule_y,
					inner_width, 1, COLOR.rule, CONTENT_Z)

				body[#body + 1] = rule
				y = y + SECTION_GAP
			end

			place(section.passes, body, y + PAD_TOP, section.prefix, DOSSIER_INSET)

			for j = 1, #(section.tooltip_groups or {}) do
				local group = section.tooltip_groups[j]
				if group.hotspot_id then
					local copy = {}
					for key, value in pairs(group) do copy[key] = value end
					copy.key = (section.prefix or "") .. group.key
					copy.hotspot_id = (section.prefix or "") .. group.hotspot_id
					group = copy
				end
				tooltip_groups[#tooltip_groups + 1] = group
			end

			y = y + section.height
			drawn = drawn + 1
		end
	end

	if drawn == 0 then
		return passes, 0, tooltip_groups
	end

	local height = y + DOSSIER_PAD
	local ground = Widgets.dossier_ground("wl_dossier", -BLEED_X, 0, card_width + BLEED_X * 2, height)

	for i = 1, #ground do
		passes[#passes + 1] = ground[i]
	end

	for i = 1, #body do
		passes[#passes + 1] = body[i]
	end

	return passes, height, tooltip_groups
end

return Widgets
