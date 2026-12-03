
local mod = get_mod("hud_studio")

if mod.hud_studio_guides_draw then
	return mod.hud_studio_guides_draw
end

local Guides = mod:core(mod.hud_studio_guides, "document/guides")

local LINE_COLOR = { 150, 240, 70, 150 }
local LINE_HOT_COLOR = { 255, 255, 140, 200 }
local PLATE_COLOR = { 235, 150, 40, 90 }
local PLATE_HOT_COLOR = { 255, 200, 60, 130 }
local MEASURE_COLOR = { 235, 30, 30, 30 }
local TEXT_COLOR = { 255, 255, 255, 255 }

local MEASURE_INSET = 4
local TEXT_SIZE = 10
local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")

local function line_thickness()
	return (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.inverse_scale) or 1
end

---@class GuidesDraw
local GuidesDraw = {
	PLATE_W = 38,
	PLATE_H = 12,
}

---@param axis "h"|"v"
---@param at number
---@param which 1|2
---@param screen_w number
---@param screen_h number
---@return number x, number y, number w, number h
function GuidesDraw.plate_box(axis, at, which, screen_w, screen_h)
	local w, h = GuidesDraw.PLATE_W, GuidesDraw.PLATE_H
	if axis == "h" then
		local y = Guides.line_px(at, screen_h) - math.floor(h * 0.5)
		y = math.max(0, math.min(screen_h - h, y))
		return which == 1 and 0 or screen_w - w, y, w, h
	end
	local x = Guides.line_px(at, screen_w) - math.floor(w * 0.5)
	x = math.max(0, math.min(screen_w - w, x))
	return x, which == 1 and 0 or screen_h - h, w, h
end

local labels = {}
local function label(at)
	local key = math.floor(at * 10000 + 0.5)
	local text = labels[key]
	if not text then
		text = string.format("%.2f%%", key / 100)
		labels[key] = text
	end
	return text
end

local distance_labels = {}
local function distance_label(px)
	local text = distance_labels[px]
	if not text then
		text = px .. " px"
		distance_labels[px] = text
	end
	return text
end

local function draw_gap(d, axis, list, index, step, screen_w, screen_h, plate_z)
	local size = axis == "h" and screen_h or screen_w
	local line = Guides.line_px(list[index].at, size)
	local neighbour = list[index + step]
	local other = neighbour and Guides.line_px(neighbour.at, size) or (step < 0 and 0 or size)
	local low, high = math.min(line, other), math.max(line, other)
	if high - low < 1 then
		return
	end
	local text = distance_label(high - low)
	local w, h = GuidesDraw.PLATE_W, GuidesDraw.PLATE_H
	local thickness = line_thickness()
	local middle = math.floor((low + high) * 0.5)
	for which = 1, 2 do
		if axis == "h" then
			local x = which == 1 and w + MEASURE_INSET or screen_w - w - MEASURE_INSET - w
			d:rect(x + math.floor(w * 0.5), low, plate_z, thickness, high - low, LINE_HOT_COLOR)
			d:rect(x, middle - math.floor(h * 0.5), plate_z + 1, w, h, MEASURE_COLOR)
			d:text_center(text, TEXT_SIZE, x, middle - math.floor(h * 0.5), plate_z + 2, w, h, TEXT_COLOR)
		else
			local y = which == 1 and h + MEASURE_INSET or screen_h - h - MEASURE_INSET - h
			d:rect(low, y + math.floor(h * 0.5), plate_z, high - low, thickness, LINE_HOT_COLOR)
			d:rect(middle - math.floor(w * 0.5), y, plate_z + 1, w, h, MEASURE_COLOR)
			d:text_center(text, TEXT_SIZE, middle - math.floor(w * 0.5), y, plate_z + 2, w, h, TEXT_COLOR)
		end
	end
end

---@param d Draw
---@param axis "h"|"v"
---@param list Guide[]
---@param screen_w number
---@param screen_h number
---@param z number
---@param plate_z number
---@param hot table|nil  { axis, id } of the hovered / dragged guide
---@param snapped integer|nil  the id of this axis's guide a move is snapped to
local function draw_axis(d, axis, list, screen_w, screen_h, z, plate_z, hot, snapped)
	local hot_id = hot and hot.axis == axis and hot.id or nil
	local thickness = line_thickness()

	if hot_id and #list > 0 then
		for i = 1, #list do
			draw_gap(d, axis, list, i, -1, screen_w, screen_h, plate_z)
		end
		draw_gap(d, axis, list, #list, 1, screen_w, screen_h, plate_z)
	end
	for i = 1, #list do
		local guide = list[i]
		local is_hot = guide.id == hot_id or guide.id == snapped
		local line_color = is_hot and LINE_HOT_COLOR or LINE_COLOR
		if axis == "h" then
			d:rect(0, Guides.line_px(guide.at, screen_h), z, screen_w, thickness, line_color)
		else
			d:rect(Guides.line_px(guide.at, screen_w), 0, z, thickness, screen_h, line_color)
		end
		local text = label(guide.at)
		local plate_color = is_hot and PLATE_HOT_COLOR or PLATE_COLOR
		for which = 1, 2 do
			local x, y, w, h = GuidesDraw.plate_box(axis, guide.at, which, screen_w, screen_h)
			d:rect(x, y, plate_z, w, h, plate_color)
			d:text_center(text, TEXT_SIZE, x, y, plate_z + 1, w, h, TEXT_COLOR)
		end
	end
end

---@param d Draw
---@param guides GuidesSetting
---@param screen_w number
---@param screen_h number
---@param z number        the lines' layer (behind every block)
---@param plate_z number  the plates' layer (over the blocks, under the panels)
---@param hot table|nil   { axis, id } of the hovered / dragged guide
---@param snap_h integer|nil  the horizontal guide a move is snapped to
---@param snap_v integer|nil  the vertical one
function GuidesDraw.draw(d, guides, screen_w, screen_h, z, plate_z, hot, snap_h, snap_v)
	draw_axis(d, "h", guides.h, screen_w, screen_h, z, plate_z, hot, snap_h)
	draw_axis(d, "v", guides.v, screen_w, screen_h, z, plate_z, hot, snap_v)
end

mod.hud_studio_guides_draw = GuidesDraw

return GuidesDraw
