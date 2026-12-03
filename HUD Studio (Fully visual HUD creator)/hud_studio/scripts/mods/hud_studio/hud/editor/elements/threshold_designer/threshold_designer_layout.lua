---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_threshold_designer_layout then
	return mod.hud_studio_threshold_designer_layout
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local PANEL = C.PANEL

---@class ThresholdDesignerLayout
local ThresholdDesignerLayout = {}

local TITLE_H = PANEL.TITLE_H
local PAD = 14

local BAR_H = 40 
local MATERIAL_BAR_H = 64 
local ROW_H = 24
local ROW_GAP = 8
local PCT_W = 78
local SWATCH_GAP = 8
local COL_GAP = 30
local HEADING_GAP = 12 
local SECTION_GAP = 24 
local DESIGNER_GAP = 10 
local BEHAVIOUR_W = 150 
local PREVIEW_W = 90 
local FRAME_STEM = 10 
local FRAME_SIDE = 6 
local FRAME_GAP = 4 
local PICKER_CLEARANCE = 30 
local MODE_GAP = 4 
local HEADING_SHARE = 0.99 
local NUMERIC_W = 120

local SELECT_PAD = 3
local LABEL_GAP = 6

ThresholdDesignerLayout.TITLE_H = TITLE_H
ThresholdDesignerLayout.PAD = PAD

ThresholdDesignerLayout.MAX_ROWS = 16

---@param w number  the panel's width
---@return number
local function section_w(w)
	return math.floor(w * HEADING_SHARE) - PAD * 2
end

---@return table left  { x, w }
---@return table right { x, w }
function ThresholdDesignerLayout.columns(x, w)
	local span = section_w(w)
	local left_x, left_w = Band.col(x + PAD, span, 2, COL_GAP, 1)
	local right_x, right_w = Band.col(x + PAD, span, 2, COL_GAP, 2)
	return { x = left_x, w = left_w }, { x = right_x, w = right_w }
end

---@param y number
---@param heading_h number?
---@param scale_h number?
---@return number
function ThresholdDesignerLayout.ratio_y(y, heading_h, scale_h)
	heading_h = heading_h or 0

	return y + TITLE_H + PAD + heading_h + HEADING_GAP + (scale_h or 0) + SECTION_GAP + heading_h + HEADING_GAP
end

---@class ThresholdDesignerBands
---@field ratio_h number?         the Current / Max columns, measured by the host (0 when mirrored)
---@field heading_h number?       a section's heading bar, its top margin included
---@field scale_h number?         the Threshold Mode switch
---@field picker_h number?        the inline colour picker; nil for a payload with no colour (no

---@field picker_w number?        the picker's width, as drawn
---@field picker_pad number?      the padding the picker keeps inside its own box, on each side
---@field min_rows integer?       row slots to show at least; those past `row_count` are ghosts

---@param x number
---@param y number
---@param w number
---@param row_count integer  the live rows: the bands and the blank one after them
---@param opts ThresholdDesignerBands
---@return table layout
function ThresholdDesignerLayout.layout(x, y, w, row_count, opts)
	opts = opts or {}
	local ratio_h = opts.ratio_h or 0
	local scale_h = opts.scale_h or 0
	local heading_h = opts.heading_h or 0
	local picker_h = opts.picker_h

	local content_x = x + PAD

	local span = section_w(w)
	local cy = y + TITLE_H + PAD

	local heading_w = math.floor(w * HEADING_SHARE)
	local function heading(gap)
		local rect = { x = x, y = cy, w = heading_w }
		cy = cy + heading_h + (gap or HEADING_GAP)
		return rect
	end

	local headings = {}
	headings.mode = heading()
	local scale = { ctrl = { x = content_x, y = cy, w = span, h = scale_h } }
	cy = cy + scale_h + SECTION_GAP

	headings.values = heading()
	local ratio = { x = content_x, y = cy, w = span, h = ratio_h }
	cy = cy + ratio_h + SECTION_GAP

	headings.designer = heading(DESIGNER_GAP)

	local behaviour, preview_button, bar_frame = nil, nil, nil
	if picker_h then
		behaviour = { x = content_x, y = cy, w = BEHAVIOUR_W, h = PANEL.FIELD_H }
		preview_button = { x = content_x + span - PREVIEW_W, y = cy, w = PREVIEW_W, h = PANEL.FIELD_H }
		cy = cy + PANEL.FIELD_H + FRAME_STEM
		bar_frame = { x = content_x, y = cy, w = span, h = FRAME_SIDE }
		cy = cy + FRAME_SIDE + FRAME_GAP
	end

	local bar_h = picker_h and BAR_H or MATERIAL_BAR_H
	local bar = { x = content_x, y = cy, w = span, h = bar_h }
	cy = cy + bar_h + PAD

	local bands_w = PCT_W + SWATCH_GAP + ROW_H
	if not picker_h then
		bands_w = bands_w + SWATCH_GAP + NUMERIC_W
	end
	local bands_x = content_x
	local bands_label = { x = bands_x, y = cy, w = bands_w, h = PANEL.FIELD_LABEL_H }
	local body_y = cy + PANEL.FIELD_LABEL_H + LABEL_GAP

	local rows = {}
	local slots = math.max(row_count, opts.min_rows or 0)
	local row_y = body_y
	for i = 1, slots do
		local swatch_x = bands_x + PCT_W + SWATCH_GAP
		rows[i] = {

			ghost = i > row_count,
			pct = { x = bands_x, y = row_y, w = PCT_W, h = ROW_H },
			swatch = { x = swatch_x, y = row_y, w = ROW_H, h = ROW_H },

			value = { x = swatch_x + ROW_H + SWATCH_GAP, y = row_y, w = NUMERIC_W, h = ROW_H },
			backing = {
				x = bands_x - SELECT_PAD,
				y = row_y - SELECT_PAD,
				w = PCT_W + SWATCH_GAP + ROW_H + SELECT_PAD * 2,
				h = ROW_H + SELECT_PAD * 2,
			},
		}
		row_y = row_y + ROW_H + ROW_GAP
	end
	local body_h = row_y - ROW_GAP - body_y

	local rgba, picker, delete_button = nil, nil, nil
	if picker_h then

		local picker_w = math.min(opts.picker_w or span, span - bands_w - COL_GAP - PICKER_CLEARANCE)
		local picker_x = content_x + span - PICKER_CLEARANCE - picker_w

		delete_button = { x = content_x + span - ROW_H, y = body_y, w = ROW_H, h = ROW_H }

		local picker_pad = opts.picker_pad or 0
		local under_y = body_y + ROW_H + ROW_GAP
		rgba = { x = picker_x, y = body_y, w = picker_w, h = ROW_H }
		picker = { x = picker_x - picker_pad, y = under_y, w = picker_w + picker_pad * 2, h = picker_h }
		body_h = math.max(body_h, under_y + picker_h - body_y)
	end
	cy = body_y + body_h + PAD

	return {
		frame = { x = x, y = y, w = w, h = cy - y },
		title = { x = x, y = y, w = w, h = TITLE_H },
		bar_frame = bar_frame,
		preview_button = preview_button,
		bar = bar,
		ratio = ratio,
		headings = headings,
		scale = scale,
		behaviour = behaviour,
		bands_label = bands_label,
		rows = rows,
		rgba = rgba,
		picker = picker,
		delete_button = delete_button,
	}
end

---@param rect table  the control rect { x, y, w, h }
---@param count integer
---@return table[] boxes
function ThresholdDesignerLayout.scale_boxes(rect, count)
	local boxes = {}
	for i = 1, count do
		local box_x, box_w = Band.col(rect.x, rect.w, count, MODE_GAP, i)
		boxes[i] = { x = box_x, y = rect.y, w = box_w, h = rect.h }
	end
	return boxes
end

---@param group table|nil          from ThresholdFields.input_group
---@param items table|nil
---@param labels table|nil
---@return number height
function ThresholdDesignerLayout.stack_group(group, x, y, w, items, labels)
	if not group then
		return 0
	end
	local top = y

	if labels then
		labels[#labels + 1] = { x = x, y = y, w = w, h = PANEL.FIELD_LABEL_H, text = group.label, group = true }
	end
	y = y + PANEL.FIELD_LABEL_H

	local stack = { group.mode }
	for i = 1, #group.controls do
		local c = group.controls[i]
		if not (c.hidden and c.hidden()) then
			stack[#stack + 1] = c
		end
	end

	for i = 1, #stack do
		local ctrl = stack[i]
		local has_label = ctrl.label ~= nil and ctrl.label ~= ""
		if has_label then
			if labels then
				labels[#labels + 1] = { x = x, y = y, w = w, h = PANEL.FIELD_LABEL_H, text = ctrl.label }
			end
			y = y + PANEL.FIELD_LABEL_H
		end
		if items then
			items[#items + 1] = {
				t = "field",
				ctrl = ctrl,
				ctrl_rect = { x = x, y = y, w = w, h = PANEL.FIELD_H },

				label_rect = { x = x, y = y, w = w, h = 0 },
			}
		end
		y = y + PANEL.FIELD_H + PANEL.FIELD_GAP
	end

	return y - top
end

mod.hud_studio_threshold_designer_layout = ThresholdDesignerLayout

return ThresholdDesignerLayout
