---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_form then
	return mod.hud_studio_form
end

local Constants = mod:core(mod.editor_constants, "hud/editor/constants")
local PANEL = Constants.PANEL

local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Numeric = mod:core(mod.hud_studio_numeric_component, "hud/editor/elements/field/numeric")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local Checkbox = mod:core(mod.hud_studio_checkbox_component, "hud/editor/elements/field/checkbox")
local Checklist = mod:core(mod.hud_studio_checklist_component, "hud/editor/elements/field/checklist")
local ThresholdBar =
	mod:core(mod.hud_studio_threshold_bar_component, "hud/editor/elements/threshold_designer/threshold_bar")
local Rgba = mod:core(mod.hud_studio_rgba_component, "hud/editor/elements/field/rgba")
local ConditionBuilder =
	mod:core(mod.hud_studio_condition_builder, "hud/editor/elements/condition_builder/condition_builder")

---@class Form
local Form = {}

local function control_parts(kind, x, y, w, h)
	if kind == "numeric" then
		return Numeric.parts(x, y, w, h)
	elseif kind == "dropdown" then
		return Dropdown.parts(x, y, w, h)
	elseif kind == "text" then
		return TextInput.parts(x, y, w, h)
	elseif kind == "checkbox" then
		return Checkbox.parts(x, y, w, h)
	elseif kind == "rgba" then
		return Rgba.parts(x, y, w, h)
	elseif kind == "button" then
		return { box = { x = x, y = y, w = w, h = h } }
	elseif kind == "thresholds" then
		return ThresholdBar.parts(x, y, w, h)
	elseif kind == "conditions" then

		return ConditionBuilder.field_parts(x, y, w, h)
	end
	return nil
end

local _layout_opts = nil

local function layout_ctrl(ctrl, cx, cy, cw, label_mode)

	if ctrl.kind == "checklist" then
		local reserved_h = (label_mode ~= nil) and PANEL.FIELD_LABEL_H or 0

		local list_gap = (_layout_opts ~= nil and _layout_opts.label_column) and PANEL.COL_GAP or 0
		local parts = Checklist.parts(cx, cy + reserved_h, cw, ctrl.items, list_gap)
		return {
			t = "field",
			ctrl = ctrl,
			x = cx,
			y = cy,
			w = cw,
			h = reserved_h + parts.height + PANEL.FIELD_GAP,
			label_rect = { x = cx, y = cy, w = cw, h = 0 },
			ctrl_rect = { x = cx, y = cy + reserved_h, w = cw, h = parts.height },
			parts = parts,
		}
	end

	local has_label = ctrl.label ~= nil and ctrl.label ~= "" and label_mode ~= "side"
	local label_h = (has_label or label_mode ~= nil) and PANEL.FIELD_LABEL_H or 0

	local ctrl_h
	local note_lines
	if ctrl.multiline then
		local rows = 1
		if _layout_opts and _layout_opts.text_rows then
			rows = _layout_opts.text_rows(ctrl, cw - 8) or 1
		end
		if rows < 1 then
			rows = 1
		end
		ctrl_h = rows * PANEL.MULTILINE_LINE_H + PANEL.MULTILINE_PAD * 2
	elseif ctrl.kind == "note" then

		if ctrl.wrap and _layout_opts and _layout_opts.note_lines then
			note_lines = _layout_opts.note_lines(ctrl, cw)
		end
		ctrl_h = note_lines and #note_lines * PANEL.NOTE_LINE_H or PANEL.FIELD_LABEL_H
	else
		ctrl_h = PANEL.FIELD_H
	end
	local cry = cy + label_h

	return {
		t = "field",
		ctrl = ctrl,
		x = cx,
		y = cy,
		w = cw,
		h = label_h + ctrl_h + PANEL.FIELD_GAP,

		label = has_label and ctrl.label or nil,
		label_rect = { x = cx, y = cy, w = cw, h = label_h },
		ctrl_rect = { x = cx, y = cry, w = cw, h = ctrl_h },
		parts = control_parts(ctrl.kind, cx, cry, cw, ctrl_h),
		note_lines = note_lines,
	}
end

---@return number x, number w
local function side_label_column(items, label, inner_x, inner_w, cy)
	items[#items + 1] = {
		t = "grouplabel",
		text = label,
		x = inner_x,
		y = cy + PANEL.FIELD_LABEL_H,
		w = PANEL.LABEL_COL_W,
		h = PANEL.FIELD_H,
		center_h = PANEL.FIELD_H,
	}
	local offset = PANEL.LABEL_COL_W + PANEL.COL_GAP
	return inner_x + offset, inner_w - offset
end

local function layout_field(ctrl, x, cy, w)
	return layout_ctrl(ctrl, x + PANEL.PAD, cy, w - PANEL.PAD * 2)
end

---@param items table[]      appended to
---@param row FormSplit
---@param x number
---@param cy number
---@param w number
---@param label_mode FormLabelMode
---@return number height
local function layout_split(items, row, x, cy, w, label_mode)
	local members = #row
	local pitch = math.floor((w - PANEL.COL_GAP * (members - 1)) / members) + PANEL.COL_GAP
	local height = 0
	for i = 1, members do
		local ctrl = row[i]
		if not (ctrl.hidden and ctrl.hidden()) then
			local cell_x = (i - 1) * pitch
			local cell_w = (i == members) and (w - cell_x) or (pitch - PANEL.COL_GAP)
			local item = layout_ctrl(ctrl, x + cell_x, cy, cell_w, label_mode)
			items[#items + 1] = item
			if item.h > height then
				height = item.h
			end
		end
	end
	return height
end

---@return table[] items, number height
local function layout_group(group, x, cy, w)
	local items = {}
	local inner_x = x + PANEL.PAD
	local inner_w = w - PANEL.PAD * 2
	local start = cy

	local labelled = (_layout_opts ~= nil and _layout_opts.label_column) or false

	local label_col_w = labelled and (PANEL.LABEL_COL_W + PANEL.COL_GAP) or 0

	local mode_x = inner_x + label_col_w
	local mode_y = cy + PANEL.FIELD_LABEL_H

	if labelled then

		items[#items + 1] = {
			t = "grouplabel",
			text = group.label,
			x = inner_x,
			y = mode_y,
			w = PANEL.LABEL_COL_W,
			h = PANEL.FIELD_H,
			center_h = PANEL.FIELD_H,
		}
	else
		items[#items + 1] = {
			t = "grouplabel",
			text = group.label,
			x = inner_x,
			y = cy,
			w = inner_w,
			h = PANEL.FIELD_LABEL_H,
		}
	end

	local right_x = mode_x + PANEL.MODE_COL_W + PANEL.COL_GAP
	local right_w = inner_w - label_col_w - PANEL.MODE_COL_W - PANEL.COL_GAP

	local nudge = 0
	if not labelled then
		for i = 1, #group.controls do
			local c = group.controls[i]
			if not (c.hidden and c.hidden()) then

				local head = c[1] or c
				if head.label ~= nil and head.label ~= "" then
					nudge = PANEL.FIELD_LABEL_H
				end
				break
			end
		end
	end

	local right_label_mode = labelled and "reserve" or nil

	local right_items = {}

	local ry = mode_y - nudge - (labelled and PANEL.FIELD_LABEL_H or 0)
	local i = 1
	while i <= #group.controls do
		local c = group.controls[i]
		if not (c.hidden and c.hidden()) then

			local trail = group.controls[i + 1]
			if trail and trail.trailing and not (trail.hidden and trail.hidden()) then
				local trail_w = PANEL.FIELD_H * 2
				local main_w = right_w - trail_w - PANEL.COL_GAP
				local main = layout_ctrl(c, right_x, ry, main_w, right_label_mode)

				local main_label_h = ((c.label ~= nil and c.label ~= "") or labelled) and PANEL.FIELD_LABEL_H or 0
				local trail_item = layout_ctrl(trail, right_x + main_w + PANEL.COL_GAP, ry + main_label_h, trail_w)
				right_items[#right_items + 1] = main
				right_items[#right_items + 1] = trail_item
				ry = ry + math.max(main.h, main_label_h + trail_item.h)
				i = i + 2
			elseif c[1] then
				ry = ry + layout_split(right_items, c, right_x, ry, right_w, right_label_mode)
				i = i + 1
			else
				local it = layout_ctrl(c, right_x, ry, right_w, right_label_mode)
				right_items[#right_items + 1] = it
				ry = ry + it.h
				i = i + 1
			end
		else
			i = i + 1
		end
	end

	items[#items + 1] = layout_ctrl(group.mode, mode_x, mode_y, PANEL.MODE_COL_W)
	for i = 1, #right_items do
		items[#items + 1] = right_items[i]
	end

	local bottom = math.max(ry, mode_y + PANEL.FIELD_H + PANEL.FIELD_GAP)
	return items, bottom - start
end

---@param sections FormSection[]
---@param open table<string, boolean>
---@param x number
---@param y number
---@param w number
---@param opts FormLayoutOpts|nil

---@return { items: table[], height: number }
function Form.layout(sections, open, x, y, w, opts)
	_layout_opts = opts
	local items = {}
	local cy = y

	local section_count = #sections

	if section_count > 1 then
		cy = cy + 6
	end

	for s = 1, section_count do
		local sec = sections[s]

		local is_open = sec.flat or open[sec.key]
		if is_open == nil then
			is_open = true
		end

		if not sec.flat then
			local header = {
				t = "header",
				key = sec.key,
				title = sec.title,
				x = x,
				y = cy,
				w = w,
				h = PANEL.SECTION_H,
				open = is_open,
			}

			if sec.action then
				local bw = sec.action.width
				if type(bw) == "function" then
					bw = bw()
				end
				local bh = PANEL.SECTION_H - PANEL.SECTION_ACTION_INSET * 2
				local bx = x + w - PANEL.PAD - bw
				local by = cy + PANEL.SECTION_ACTION_INSET
				items[#items + 1] = {
					t = "field",
					ctrl = sec.action,
					on_header = true,
					x = bx,
					y = by,
					w = bw,
					h = bh,
					label_rect = { x = bx, y = by, w = bw, h = 0 },
					ctrl_rect = { x = bx, y = by, w = bw, h = bh },
					parts = control_parts(sec.action.kind, bx, by, bw, bh),
					button_opts = {
						no_outline = true,
						color = { 0, 0, 0, 0 },
					},
				}
			end
			if is_open then
				cy = cy + PANEL.PAD
			else
				cy = cy + 4
			end
			items[#items + 1] = header
			cy = cy + PANEL.SECTION_H
		end

		if is_open then
			cy = cy + 6
			local inner_x = x + PANEL.PAD
			local inner_w = w - PANEL.PAD * 2
			local labelled = (_layout_opts ~= nil and _layout_opts.label_column) or false
			local r = 1
			while r <= #sec.rows do
				local row = sec.rows[r]

				if not (row.hidden and row.hidden()) then
					if row.group then
						local gitems, gh = layout_group(row, x, cy, w)
						for i = 1, #gitems do
							items[#items + 1] = gitems[i]
						end
						cy = cy + gh
						r = r + 1
					elseif row[1] then

						local split_x, split_w = inner_x, inner_w
						local split_label_mode = nil
						if labelled and row.side_label then
							split_x, split_w = side_label_column(items, row[1].label, inner_x, inner_w, cy)
							split_label_mode = "side"
						end
						cy = cy + layout_split(items, row, split_x, cy, split_w, split_label_mode)
						r = r + 1
					else

						local item
						if row.right_column then
							local skip = PANEL.MODE_COL_W + PANEL.COL_GAP
							if _layout_opts ~= nil and _layout_opts.label_column then
								skip = skip + PANEL.LABEL_COL_W + PANEL.COL_GAP
							end
							item = layout_ctrl(row, inner_x + skip, cy, inner_w - skip)
						else
							item = layout_field(row, x, cy, w)
						end
						items[#items + 1] = item
						cy = cy + item.h
						r = r + 1
					end
				else
					r = r + 1
				end
			end
			cy = cy + 6
		end
	end

	return { items = items, height = cy - y - (section_count > 1 and 14 or 8) }
end

mod.hud_studio_form = Form

return Form
