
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

local LIBRARY_TEXT_SIZE = TextMetrics.CONTROL_FONT_SIZE
local LIBRARY_ICON_EDGE_PAD = (C.L.BTN_W - 13) / 2

---@type ButtonStyles
local LIBRARY_STYLES = {
	backing = ICON_STYLES.backing,
	text = {
		neutral = {
			color = ICON_STYLES.text.neutral.color,
			size = LIBRARY_TEXT_SIZE,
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
		local text_width = TextMetrics.measure(d.ui_renderer, library_label)
		library_width = math.ceil(C.L.BTN_W + text_width + LIBRARY_ICON_EDGE_PAD)
	end
	return library_width or C.L.BTN_W
end

local HELP_TEXT_PAD = 8

---@type ButtonStyles
local HELP_STYLES = {
	backing = ICON_STYLES.backing,
	text = { neutral = { color = ICON_STYLES.text.neutral.color, size = LIBRARY_TEXT_SIZE } },
}

local help_label, help_width

---@param d Draw
---@return number
local function help_button_width(d)
	if not help_width and d.ui_renderer then
		help_label = mod:localize("toolbar_help_label")
		help_width = math.ceil(TextMetrics.measure(d.ui_renderer, help_label) + HELP_TEXT_PAD * 2)
	end
	return help_width or C.L.BTN_W
end

local PanelTopToolbar = {}

PanelTopToolbar.HEIGHT = C.L.TOOLBAR_H

---@class PanelTopToolbarLayout
---@field bounding_box Rect
---@field collapse Rect
---@field library Rect
---@field hide_hidden Rect
---@field help Rect

local BAND = {}

---@type PanelTopToolbarLayout
local L = {
	bounding_box = rect(),
	collapse = rect(),
	library = rect(),
	hide_hidden = rect(),
	help = rect(),
}

---@param library_w number  the Library button's width (icon + caption)
---@param help_w number  the Help button's width (caption)
---@return PanelTopToolbarLayout
function PanelTopToolbar.layout(x, y, w, library_w, help_w)
	local band = Band.reset(BAND, x, w, C.L.PAD, C.L.BTN_GAP)
	local btn_y, size = y + C.L.PAD - 1, C.L.BTN_W

	set(L.bounding_box, x, y, w, PanelTopToolbar.HEIGHT)

	set(L.collapse, Band.left(band, size), btn_y, size, size)
	set(L.library, Band.left(band, library_w), btn_y, library_w, size)

	set(L.hide_hidden, Band.right(band, size), btn_y, size, size)
	set(L.help, Band.right(band, help_w), btn_y, help_w, size)

	return L
end

function PanelTopToolbar.draw(d, panel, z, toolbar_y, ctx)
	ctx = ctx or {}

	local all_collapsed = ctx.all_collapsed == true
	local hide_hidden = ctx.hide_hidden == true

	local lay = PanelTopToolbar.layout(panel.x, toolbar_y, panel.w, library_button_width(d), help_button_width(d))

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
