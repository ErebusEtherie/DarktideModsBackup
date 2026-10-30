
local mod = get_mod("hud_studio")

if mod.hud_studio_caret_component then
	return mod.hud_studio_caret_component
end

local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local COLOR = {
	SELECTION = { 150, 90, 130, 210 },
	CARET = { 255, 255, 255, 255 }, 
	CARET_GHOST = { 100, 255, 255, 255 }, 
}
local CARET_W = 1

local function caret_x_w(x)
	local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")
	local scale = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.scale) or 1
	local backbuffer_w = math.max(1, math.floor(CARET_W * scale + 0.5))
	return math.floor(x * scale) / scale, backbuffer_w / scale
end

local Caret = {}

Caret.CARET_W = CARET_W

function Caret.selection_and_caret(d, box, left_x, z)
	local ui = d.ui_renderer
	local x0 = box.x + 4
	local x1 = box.x + box.w - 4
	local lo, hi = TextEdit.selection_range()
	if lo then
		local xlo = math.max(x0, TextMetrics.caret_x(ui, left_x, lo))
		local xhi = math.min(x1, TextMetrics.caret_x(ui, left_x, hi))
		if xhi > xlo then
			d:rect(xlo, box.y + 3, z + 1, xhi - xlo, box.h - 6, COLOR.SELECTION)
		end
	end
	local caret_x = TextMetrics.caret_x(ui, left_x, TextEdit.caret())
	if caret_x >= x0 and caret_x <= x1 then
		local bar_x, bar_w = caret_x_w(caret_x)
		d:rect(bar_x, box.y + 3, z + 2, bar_w, box.h - 6, COLOR.CARET)
	end
end

function Caret.selection_rect(d, x, y, w, h, z)
	d:rect(x, y, z + 1, math.max(1, w), h, COLOR.SELECTION)
end

function Caret.bar(d, x, y, h, z)
	local bar_x, bar_w = caret_x_w(x)
	d:rect(bar_x, y, z, bar_w, h, COLOR.CARET)
end

function Caret.ghost_bar(d, x, y, h, z)
	local bar_x, bar_w = caret_x_w(x)
	d:rect(bar_x, y, z, bar_w, h, COLOR.CARET_GHOST)
end

mod.hud_studio_caret_component = Caret

return Caret
