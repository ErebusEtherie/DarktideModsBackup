
local mod = get_mod("hud_studio")

if mod.hud_studio_panel_top_toolbar_component then
	return mod.hud_studio_panel_top_toolbar_component
end
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local C = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local rect, set = Singleton.rect, Singleton.set

local ICON_STYLES = C.ICON_BUTTON_STYLES

local CAPTION_SIZE = 13
local BUTTON_FONT = TextMetrics.FONT_BOLD
local PROFILE_FONT = TextMetrics.FONT
local LABEL_FONT = mod.dl.fonts.validated("arial")

---@param d Draw
---@param text string
---@param font string
---@return number
local function caption_width(d, text, font)
	return math.ceil(TextMetrics.measure(d.ui_renderer, text, false, CAPTION_SIZE, font))
end
local caret_down = mod.dl.icons.icons.caret_down

local LIBRARY_ICON_EDGE_PAD = (C.L.BTN_W - 16) / 2

---@type ButtonStyles
local LIBRARY_STYLES = {
	backing = ICON_STYLES.backing,
	text = {
		neutral = {
			color = ICON_STYLES.text.neutral.color,
			size = CAPTION_SIZE,
			align = "left",
			offsets = { x = C.L.BTN_W },
			pad = { h = 0, v = 0 },
		},
		disabled = ICON_STYLES.text.disabled,
	},
}

---@param d Draw
local function draw_library_icon_left(d, x, y, z, w, h, color, backing_color)
	EditorIcons.draw_library_icon(d, x, y, z, C.L.BTN_W, h, color, backing_color)
end

local library_label, library_width

---@param d Draw
---@return number
local function library_button_width(d)
	if not library_width and d.ui_renderer then
		library_label = mod:localize("toolbar_library_label")
		library_width = math.ceil(C.L.BTN_W + caption_width(d, library_label, BUTTON_FONT) + LIBRARY_ICON_EDGE_PAD)
	end
	return library_width or C.L.BTN_W
end

local HELP_TEXT_PAD = 6

---@type ButtonStyles
local HELP_STYLES = {
	backing = ICON_STYLES.backing,
	text = { neutral = { color = ICON_STYLES.text.neutral.color, size = CAPTION_SIZE } },
}

local PROFILE_TEXT_PAD = 6
---@type ButtonStyles
local PROFILE_STYLES = {
	backing = ICON_STYLES.backing,
	text = {
		neutral = {
			font = PROFILE_FONT,
			color = ICON_STYLES.text.neutral.color,
			size = CAPTION_SIZE,
			align = "left",
			offsets = { x = PROFILE_TEXT_PAD },
			pad = { h = 0, v = 0 },
		},
	},
}

local help_label, help_width

local profiler_label, profiler_width

---@param d Draw
---@return number
local function help_button_width(d)
	if not help_width and d.ui_renderer then
		help_label = mod:localize("toolbar_help_label")
		help_width = caption_width(d, help_label, BUTTON_FONT) + HELP_TEXT_PAD * 2
	end
	return help_width or C.L.BTN_W
end

local profile_label, profile_label_w

---@param d Draw
---@return number
local function profile_label_width(d)
	if not profile_label_w and d.ui_renderer then
		profile_label = mod:localize("toolbar_profile_label")
		profile_label_w = caption_width(d, profile_label, LABEL_FONT)
	end
	return profile_label_w or 0
end

---@param d Draw
---@return number
local function profiler_button_width(d)
	if not profiler_width and d.ui_renderer then
		profiler_label = mod:localize("toolbar_profiler_label")
		profiler_width = caption_width(d, profiler_label, BUTTON_FONT) + HELP_TEXT_PAD * 2
	end
	return profiler_width or C.L.BTN_W
end

local PanelTopToolbar = {}

local PROFILE_BTN_H = 18
local PROFILE_ROW_H = PROFILE_BTN_H + C.L.PAD

local PROFILE_LABEL_GAP = 6

PanelTopToolbar.HEIGHT = C.L.TOP_TOOLBAR_H + PROFILE_ROW_H
PanelTopToolbar.BTN_H = C.L.BTN_TOP_H

---@class PanelTopToolbarLayout
---@field bounding_box Rect
---@field collapse Rect
---@field library Rect
---@field hide_hidden Rect
---@field help Rect
---@field profiler Rect
---@field profile_label Rect
---@field profile Rect

local BAND = {}

---@type PanelTopToolbarLayout
local L = {
	bounding_box = rect(),
	collapse = rect(),
	library = rect(),
	hide_hidden = rect(),
	help = rect(),
	profiler = rect(),
	profile_label = rect(),
	profile = rect(),
}

---@param library_w number  the Library button's width (icon + caption)
---@param help_w number  the Help button's width (caption)
---@param profiler_w number  the Profiler button's width (caption)
---@param profile_label_w number  the Profile row's side label width
---@param profile_w number  the Profile button's width (caption + caret)
---@return PanelTopToolbarLayout
function PanelTopToolbar.layout(x, y, w, library_w, help_w, profiler_w, profile_label_w, profile_w)
	local w_full = w
	local band = Band.reset(BAND, x, w, C.L.PAD, C.L.BTN_GAP)
	local btn_y, w, h = y + C.L.PAD - 1, C.L.BTN_W, C.L.BTN_TOP_H

	set(L.bounding_box, x, y, w, PanelTopToolbar.HEIGHT)

	set(L.collapse, Band.left(band, w), btn_y, w, h)
	set(L.library, Band.left(band, library_w), btn_y, library_w, h)

	set(L.help, Band.right(band, help_w), btn_y, help_w, h)
	set(L.profiler, Band.right(band, profiler_w), btn_y, profiler_w, h)

	local profile_y = y + C.L.TOP_TOOLBAR_H - 1
	set(L.profile_label, x + C.L.PAD, profile_y, profile_label_w, PROFILE_BTN_H)
	local button_x = x + C.L.PAD + profile_label_w + PROFILE_LABEL_GAP
	set(L.profile, button_x, profile_y, profile_w, PROFILE_BTN_H)

	set(L.hide_hidden, x + w_full - C.L.PAD - w, profile_y, w, PROFILE_BTN_H)

	return L
end

function PanelTopToolbar.draw(d, panel, z, toolbar_y, ctx)
	ctx = ctx or {}

	local all_collapsed = ctx.all_collapsed == true
	local hide_hidden = ctx.hide_hidden == true

	local profile_caption = (ctx.profile_label or "") .. "  " .. caret_down
	local profile_w = d.ui_renderer and caption_width(d, profile_caption, PROFILE_FONT) + PROFILE_TEXT_PAD * 2 or 0

	local lay = PanelTopToolbar.layout(
		panel.x,
		toolbar_y,
		panel.w,
		library_button_width(d),
		help_button_width(d),
		profiler_button_width(d),
		profile_label_width(d),
		profile_w
	)

	local r = lay.collapse
	Button.draw(d, "blk_top_left", r.x, r.y, z + 1, r.w, r.h, "", {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = all_collapsed and Tooltip.loc("toolbar_expand_all_tooltip")
			or Tooltip.loc("toolbar_collapse_all_tooltip"),
		on_click = ctx.on_collapse_all,
		icon = all_collapsed and EditorIcons.draw_expand_all_icon or EditorIcons.draw_collapse_all_icon,
	})

	r = lay.library
	Button.draw(d, "blk_top_library", r.x, r.y, z + 1, r.w, r.h, library_label or "", {
		shape = "round",
		styles = LIBRARY_STYLES,
		tooltip = Tooltip.loc("panel_library_title_tooltip"),
		on_click = ctx.on_open_library,
		icon = draw_library_icon_left,
	})

	r = lay.help
	Button.draw(d, "blk_top_help", r.x, r.y, z + 1, r.w, r.h, help_label or "", {
		shape = "round",
		styles = HELP_STYLES,
		tooltip = Tooltip.loc("toolbar_help_tooltip"),
		on_click = ctx.on_open_help,
	})

	r = lay.profiler
	Button.draw(d, "blk_top_profiler", r.x, r.y, z + 1, r.w, r.h, profiler_label or "", {
		shape = "round",
		styles = HELP_STYLES,
		tooltip = Tooltip.loc("toolbar_profiler_tooltip"),
		on_click = ctx.on_open_profiler,
	})

	r = lay.profile_label
	d:text_left(profile_label or "", CAPTION_SIZE, r.x, r.y, z + 1, r.w, r.h, ICON_STYLES.text.neutral.color, LABEL_FONT)

	r = lay.profile
	Button.draw(d, "blk_top_profile", r.x, r.y, z + 1, r.w, r.h, profile_caption, {
		shape = "round",
		styles = PROFILE_STYLES,
		tooltip = Tooltip.loc("toolbar_profile_tooltip"),
		on_click = ctx.on_open_profiles and function()
			ctx.on_open_profiles(lay.profile.x, lay.profile.y + lay.profile.h)
		end,
	})

	r = lay.hide_hidden
	Button.draw(d, "blk_hide_hidden", r.x, r.y, z + 1, r.w, r.h, "", {
		shape = "round",
		styles = ICON_STYLES,
		tooltip = Tooltip.loc("canvas_toggle_hidden_in_editor_tooltip", hide_hidden and true or false),
		on_click = ctx.on_hide_hidden and function()
			ctx.on_hide_hidden(not hide_hidden)
		end,
		icon = hide_hidden and EditorIcons.draw_eye_force_hidden_icon or EditorIcons.draw_eye_visible_icon,
	})
end

mod.hud_studio_panel_top_toolbar_component = PanelTopToolbar

return PanelTopToolbar
