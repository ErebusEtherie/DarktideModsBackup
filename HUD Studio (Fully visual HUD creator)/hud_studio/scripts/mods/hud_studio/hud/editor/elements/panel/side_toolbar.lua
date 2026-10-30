
local mod = get_mod("hud_studio")

if mod.hud_studio_side_toolbar_component then
	return mod.hud_studio_side_toolbar_component
end
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local C = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local rect, set, at = Singleton.rect, Singleton.set, Singleton.at

local TAB_W = 18
local TAB_INSET = 6

local CARET_NUDGE = 1

local SHADE_W = 10

local COLUMN_INSET = 8

local COLUMN_BG = { 255, 65, 65, 65 } 
local TAB_BG = { 255, 46, 46, 46 }
local GRAD_BG = { 255, 56, 56, 56 }
---@type ButtonStyles
local TAB_STYLES = {
	backing = {
		neutral = { color = { 0, 52, 52, 52 } },
		hover = { color = { 0, 46, 46, 46 } },
		active = { color = { 0, 40, 40, 40 } },
	},
	text = {
		neutral = { color = { 200, C.C.ICON[2], C.C.ICON[3], C.C.ICON[4] } },
		hover = { color = { 255, C.C.ICON[2], C.C.ICON[3], C.C.ICON[4] } },
	},
}

---@class SideToolbarItem
---@field id string                          the button's press id, and its key in the layout's `by_id`
---@field w number|(fun(): number)|nil       the face's width; an icon button's when nil
---@field text string|(fun(): string)|nil
---@field opts ButtonOpts

---@class SideToolbarConfig
---@field id string        prefix of the tab's press id
---@field open_key string  the mod setting that remembers folded / unfolded
---@field tab_h number     height of the strip the tab is level with
---@field edge number|nil  how far what the tab hangs off overhangs panel.x; 1 (the body plate) when nil

---@class SideToolbarLayout
---@field side "left"|"right"
---@field open boolean
---@field tab Rect            the showing part of the tab
---@field tab_backing Rect    `tab` plus its inset behind the column / panel
---@field shade Rect          the gradient along the column's panel-side edge
---@field column Rect         laid out even while folded (not drawn then)
---@field buttons Rect[]      one per item, top to bottom
---@field by_id table<string, Rect>  the same rects, by item id

---@class SideToolbarState
---@field tab_id string
---@field open_key string
---@field tab_h number
---@field edge number
---@field open boolean
---@field toggle fun()  the tab's on_click
---@field lay SideToolbarLayout

local SideToolbar = {}

---@param config SideToolbarConfig
---@return SideToolbarState
function SideToolbar.new(config)
	local state = {
		tab_id = config.id .. "_tab",
		open_key = config.open_key,
		tab_h = config.tab_h,
		edge = config.edge or 1,
		open = mod:get(config.open_key) == true,
		lay = {
			side = "right",
			open = false,
			tab = rect(),
			tab_backing = rect(),
			shade = rect(),
			column = rect(),
			buttons = {},
			by_id = {},
		},
	}
	state.toggle = function()
		state.open = not state.open
		mod:set(state.open_key, state.open, false)
	end
	return state
end

---@param state SideToolbarState
function SideToolbar.unfold(state)
	state.open = true
end

---@return "left"|"right"
function SideToolbar.side(panel_x, panel_w, column_w)
	local screen_w = HudScale.screen()
	return panel_x + panel_w + column_w + TAB_W > screen_w and "left" or "right"
end

---@param item SideToolbarItem
---@return number
local function item_width(item)
	local w = item.w
	if type(w) == "function" then
		return w()
	end
	return w or C.L.BTN_W
end

---@param state SideToolbarState
---@param items SideToolbarItem[]
---@return SideToolbarLayout
function SideToolbar.layout(state, panel_x, panel_w, y, items)
	local lay, open, edge = state.lay, state.open, state.edge
	local size, step = C.L.BTN_W, C.L.BTN_W + C.L.BTN_GAP
	local button_w = size
	for i = 1, #items do
		button_w = math.max(button_w, item_width(items[i]))
	end
	local column_w = button_w + C.L.PAD * 2
	local column_h = C.L.PAD * 2 - 1 + #items * step - C.L.BTN_GAP
	local side = SideToolbar.side(panel_x, panel_w, column_w)

	local column_x, tab_x, backing_x, shade_x
	if side == "right" then
		column_x = panel_x + panel_w
		tab_x = open and column_x + column_w or panel_x + panel_w + edge
		backing_x = tab_x - TAB_INSET
		shade_x = column_x
	else
		column_x = panel_x - column_w
		tab_x = (open and column_x or panel_x - edge) - TAB_W
		backing_x = tab_x
		shade_x = column_x + column_w - SHADE_W
	end

	lay.side, lay.open = side, open
	set(lay.tab, tab_x, y, TAB_W, state.tab_h)
	set(lay.tab_backing, backing_x, y, TAB_W + TAB_INSET, state.tab_h)
	set(lay.shade, shade_x, y, SHADE_W, column_h)
	set(lay.column, column_x, y, column_w, column_h)
	for i = 1, #items do
		lay.by_id[items[i].id] =
			set(at(lay.buttons, i), column_x + C.L.PAD, y + C.L.PAD - 1 + (i - 1) * step, button_w, size)
	end

	return lay
end

local function nudged(draw_icon, nudge)
	return function(d, x, y, z, w, h, color)
		draw_icon(d, x + nudge, y, z, w, h, color)
	end
end

local TAB_CARETS = {
	left = {
		[true] = nudged(EditorIcons.draw_caret_left_icon, CARET_NUDGE),
		[false] = nudged(EditorIcons.draw_submenu_caret, CARET_NUDGE),
	},
	right = {
		[true] = nudged(EditorIcons.draw_caret_left_icon, -CARET_NUDGE),
		[false] = nudged(EditorIcons.draw_submenu_caret, -CARET_NUDGE),
	},
}

---@type ButtonOpts
local TAB_OPTS = { shape = "square", styles = TAB_STYLES }

function SideToolbar.draw(d, state, panel, z, y, items, on_press)
	local lay = SideToolbar.layout(state, panel.x, panel.w, y, items)

	local points_left = (lay.side == "left") ~= lay.open
	local r = lay.tab
	CursorState.claim(d, state, d:in_rect(r.x, r.y, r.w, r.h), z)

	local backing = lay.tab_backing
	d:rect_rounded(backing.x, backing.y, z - 10, backing.w, backing.h, TAB_BG)

	TAB_OPTS.tooltip = Tooltip.loc("toolbar_side_toolbar_tooltip", lay.open)
	TAB_OPTS.on_click = state.toggle
	TAB_OPTS.icon = TAB_CARETS[lay.side][points_left]
	Button.draw(d, state.tab_id, r.x, r.y, z + 1, r.w, r.h, "", TAB_OPTS)

	if not lay.open then
		return
	end

	r = lay.column
	CursorState.claim(d, state, d:in_rect(r.x, r.y, r.w, r.h), z)

	d:rect_rounded(lay.side == "right" and r.x - COLUMN_INSET or r.x, r.y, z - 1, r.w + COLUMN_INSET, r.h, COLUMN_BG)
	local shade = lay.shade
	d:gradient(shade.x, shade.y, z, shade.w, shade.h, lay.side, GRAD_BG)

	for i = 1, #items do
		local item = items[i]
		r = lay.buttons[i]
		local _, mousedown = Button.draw(d, item.id, r.x, r.y, z + 1, r.w, r.h, item.text or "", item.opts)
		if on_press and mousedown and d.left_pressed then
			on_press(item)
		end
	end
end

mod.hud_studio_side_toolbar_component = SideToolbar

return SideToolbar
