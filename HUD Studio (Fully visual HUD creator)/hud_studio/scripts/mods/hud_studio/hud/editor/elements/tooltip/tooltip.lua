
local mod = get_mod("hud_studio")

if mod.tooltip_component then
	return mod.tooltip_component
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/text_metrics")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")

local TOOLTIP_Z = 800

local COLOR = {
	FILL = { 255, 34, 34, 34 },
	BORDER = { 255, 15, 15, 15 },
	TEXT = { 255, 232, 232, 232 },
}

local TEXT_SIZE = 14
local PADDING_X = 6
local CURSOR_OFFSET_X = 14 
local CURSOR_OFFSET_Y = 18

local Tooltip = {}

function Tooltip.draw(d, label)
	if not label or label == "" then
		return
	end

	local w, h = TextMetrics.measure(d.ui_renderer, label, label:find("\n", 1, true) ~= nil)

	local box_w = w + (PADDING_X * 2)
	local box_h = (h and h + 6) or 26
	local box_x = d.cx + CURSOR_OFFSET_X
	local box_y = d.cy + CURSOR_OFFSET_Y

	local screen_w, screen_h = HudScale.screen()

	local x_max = screen_w - CURSOR_OFFSET_X - box_w
	if box_x >= x_max then
		box_x = d.cx - box_w - CURSOR_OFFSET_X
	end

	local y_max = screen_h - CURSOR_OFFSET_Y - box_h
	if box_y >= y_max then
		box_y = d.cy - box_h - CURSOR_OFFSET_Y
	end

	d:rect(box_x, box_y, TOOLTIP_Z + 1, box_w, box_h, COLOR.FILL)
	d:field_outline(box_x, box_y, box_x + box_w, box_y + box_h, TOOLTIP_Z)
	d:text_left(label, TEXT_SIZE, box_x + PADDING_X, box_y, TOOLTIP_Z + 2, box_w, box_h, COLOR.TEXT)
end

mod.tooltip_component = Tooltip

return Tooltip
