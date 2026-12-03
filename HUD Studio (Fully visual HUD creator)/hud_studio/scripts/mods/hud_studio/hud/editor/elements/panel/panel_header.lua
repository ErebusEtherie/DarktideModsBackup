
local mod = get_mod("hud_studio")

if mod.hud_studio_panel_header_component then
	return mod.hud_studio_panel_header_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local CloseButton = mod:core(mod.hud_studio_close_button_component, "hud/editor/elements/button/close_button")

local TITLE_FONT = mod.dl.fonts.validated("proxima_nova_bold")
local TITLE_FONT_SIZE = 16
local TITLE_RIGHT_FONT_SIZE = 12

local clip_top = mod.dl.uv.clip_top
local math_max = math.max
local math_min = math.min

local COLOR = {
	TITLE_BAR = { 255, 52, 52, 52 }, 
	TITLE_BAR_ACTIVE = { 245, 50, 50, 50 }, 
	TITLE_TEXT = { 255, 255, 255, 255 },
	TITLE_RIGHT_TEXT = { 100, 255, 255, 255 },
}

local PanelHeader = {}

PanelHeader.TITLE_H = C.PANEL.TITLE_H
PanelHeader.PAD = C.PANEL.PAD
PanelHeader.CLOSE_W = 18

function PanelHeader.close_rect(panel)
	local size = PanelHeader.CLOSE_W
	return {
		x = panel.x + panel.w - size - 4,
		y = panel.y + math.floor((PanelHeader.TITLE_H - size) * 0.5),
		w = size,
		h = size + 1,
	}
end

---@class PanelDragCtx
---@field on_press fun(panel: table)    once, the frame after the press lands on the bar
---@field on_drag fun(panel: table)     every frame the panel moved
---@field on_release fun(panel: table)  once, when the button comes up

local grab_x, grab_y = 0, 0

local fresh_press = false

function PanelHeader.dragging(d, panel)
	return d.active_id == panel
end

local function clamp_to_screen(panel, x, y)
	local screen_w, screen_h = HudScale.screen()
	local half_w = panel.w * 0.5
	panel.x = math_max(-half_w, math_min(x, screen_w - half_w))
	panel.y = math_max(0, math_min(y, screen_h - PanelHeader.TITLE_H))
end

function PanelHeader.drag(d, panel, ctx)

	clamp_to_screen(panel, panel.x, panel.y)
	if d.active_id ~= panel then
		return
	end
	if fresh_press then
		fresh_press = false
		ctx.on_press(panel)
	end
	if d.left_held then
		clamp_to_screen(panel, d.cx - grab_x, d.cy - grab_y)
		ctx.on_drag(panel)
	else

		d.active_id = nil
		d.active_button = nil
		ctx.on_release(panel)
	end
end

function PanelHeader.draw(d, panel, z, dragging, opts)
	opts = opts or {}
	local x, y, w = panel.x, panel.y, panel.w
	local title_h = PanelHeader.TITLE_H
	local title = (opts and opts.title) or panel.title
	local title_right = (opts and opts.title_right) or panel.title_right

	d:rect_rounded(
		x - 3,
		panel.y,
		z + 1,
		w + 6,
		title_h,
		dragging and (opts.color_active or COLOR.TITLE_BAR_ACTIVE) or (opts.color or COLOR.TITLE_BAR),
		clip_top(0.98)
	)

	local owner = opts.drag_target or panel
	local _, _, _, pressed = CursorState.test(d, owner, x, y, w, title_h, z + 1)
	if pressed then
		grab_x, grab_y = d.cx - owner.x, d.cy - owner.y
		fresh_press = true
	end
	Scroll.claim(d, owner, x, y, w, title_h, z + 1)

	local title_w = w - PanelHeader.PAD * 2
	if opts.close then
		title_w = title_w - PanelHeader.CLOSE_W
	end

	title_w = title_w - (opts.right_w or 0)

	d:text_left_fit(
		title,
		TITLE_FONT_SIZE,
		x + PanelHeader.PAD,
		y,
		z + 2,
		title_w,
		title_h,
		COLOR.TITLE_TEXT,
		TITLE_FONT
	)

	if title_right then
		d:text_right(
			title_right,
			opts.title_right_size or TITLE_RIGHT_FONT_SIZE,
			x + PanelHeader.PAD,
			y,
			z + 2,
			title_w,
			title_h,
			opts and opts.title_right_color or COLOR.TITLE_RIGHT_TEXT,
			opts and opts.title_right_font or TITLE_FONT
		)
	end

	if opts and opts.close then
		CloseButton.draw(
			d,
			PanelHeader.close_rect(panel),
			z + 6,
			{ id = panel.id, on_click = opts.close.on_close_panel }
		)
	end
end

mod.hud_studio_panel_header_component = PanelHeader

return PanelHeader
