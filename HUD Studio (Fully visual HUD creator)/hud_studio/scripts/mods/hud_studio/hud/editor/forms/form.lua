---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_form then
	return mod.hud_studio_form
end

local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")

local Stack = mod:core(mod.hud_studio_layout_stack, "hud/editor/elements/layout/stack")
local PANEL = Constants.PANEL

local Checklist = mod:core(mod.hud_studio_checklist_component, "hud/editor/elements/field/checklist")

local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")

---@class Form
local Form = {}

local control_parts = Kinds.parts

local _layout_opts = nil

local TOGGLES_LIFT = 4
local TOGGLES_TAIL = 6

---@param ctrl FormControl
---@return string|true|nil
local function hint_of(ctrl)
	return ctrl.hint or (ctrl.input_opts and ctrl.input_opts.count) or nil
end

---@return boolean
local function line_labelled(line)
	for k = 1, line[1] and #line or 1 do
		local member = line[1] and line[k] or line
		if not (member.hidden and member.hidden()) and member.label ~= nil and member.label ~= "" then
			return true
		end
	end
	return false
end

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

	local lead = ctrl.lead or 0
	if type(lead) == "function" then
		lead = lead()
	end
	cy = cy + lead

	local has_label = ctrl.label ~= nil and ctrl.label ~= "" and label_mode ~= "side"
	local label_h = (has_label or label_mode ~= nil) and PANEL.FIELD_LABEL_H or 0

	local ctrl_h
	local note_lines
	if ctrl.multiline then
		local rows = 1
		if _layout_opts and _layout_opts.text_rows then
			rows = _layout_opts.text_rows(ctrl, cw - 8) or 1
		end

		local min_rows = ctrl.rows or 1
		if rows < min_rows then
			rows = min_rows
		end
		ctrl_h = rows * PANEL.MULTILINE_LINE_H + PANEL.MULTILINE_PAD * 2
	elseif ctrl.kind == "note" then

		if ctrl.wrap and _layout_opts and _layout_opts.note_lines then
			note_lines = _layout_opts.note_lines(ctrl, cw)
		end
		local line_h = ctrl.help and PANEL.HELP_NOTE_LINE_H or PANEL.NOTE_LINE_H
		ctrl_h = note_lines and #note_lines * line_h or PANEL.FIELD_LABEL_H
	else

		ctrl_h = ctrl.height or Kinds.height(ctrl.kind, ctrl) or PANEL.FIELD_H
	end
	local cry = cy + label_h

	local painted, hint = nil, nil
	if has_label then
		painted, hint = ctrl.label, hint_of(ctrl)
	elseif label_mode == "side" then
		hint = hint_of(ctrl)
	end

	return {
		t = "field",
		ctrl = ctrl,
		x = cx,
		y = cy - lead,
		w = cw,
		h = lead + label_h + ctrl_h + (ctrl.gap or PANEL.FIELD_GAP),

		label = painted,
		hint = hint,
		label_rect = { x = cx, y = cy, w = cw, h = label_h },
		ctrl_rect = { x = cx, y = cry, w = cw, h = ctrl_h },
		parts = control_parts(ctrl.kind, cx, cry, cw, ctrl_h, ctrl, _layout_opts and _layout_opts.text_width),
		note_lines = note_lines,
	}
end

---@return number x, number w
local function side_label_column(items, label, inner_x, inner_w, cy)
	items[#items + 1] =
		Stack.group_label(label, inner_x, cy + PANEL.FIELD_LABEL_H, PANEL.LABEL_COL_W, PANEL.FIELD_H, true)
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
---@param pad_x? number
---@return number height

local function split_cell(row, x, w, gap, i, before, total)
	if total then
		return Band.share(x, w, #row, gap, i, before, row[i].weight or 1, total)
	end
	return Band.col(x, w, #row, gap, i)
end

local function layout_split(items, row, x, cy, w, label_mode, pad_x)
	local members = #row
	local gap = pad_x or PANEL.COL_GAP
	local height = 0

	local total = nil
	for i = 1, members do
		if row[i].weight then
			total = 0
			for k = 1, members do
				total = total + (row[k].weight or 1)
			end
			break
		end
	end

	if label_mode == nil and line_labelled(row) then
		label_mode = "reserve"
	end
	local before = 0
	local first = #items + 1
	local bottom = cy
	for i = 1, members do
		local ctrl = row[i]
		if not (ctrl.hidden and ctrl.hidden()) then
			local cell_x, cell_w = split_cell(row, x, w, gap, i, before, total)
			local next_ctrl = row[i + 1]
			if ctrl.absorb_hidden_next and next_ctrl and next_ctrl.hidden and next_ctrl.hidden() then
				local next_x, next_w = split_cell(row, x, w, gap, i + 1, before + (ctrl.weight or 1), total)
				cell_w = next_x + next_w - cell_x
			end
			local prev_ctrl = row[i - 1]
			if ctrl.absorb_hidden_prev and prev_ctrl and prev_ctrl.hidden and prev_ctrl.hidden() then
				local prev_x = split_cell(row, x, w, gap, i - 1, before - (prev_ctrl.weight or 1), total)
				cell_w, cell_x = cell_x + cell_w - prev_x, prev_x
			end
			if ctrl.width and ctrl.align_left then
				cell_w = ctrl.width
			elseif ctrl.width then
				cell_x, cell_w = cell_x + cell_w - ctrl.width, ctrl.width
			end
			local item = layout_ctrl(ctrl, cell_x, cy, cell_w, label_mode)
			bottom = math.max(bottom, item.ctrl_rect.y + item.ctrl_rect.h)
			if i == 1 and row.wide_label then
				item.label_rect.x, item.label_rect.w = x, w
			end
			items[#items + 1] = item
			if item.h > height then
				height = item.h
			end
		end
		before = before + (ctrl.weight or 1)
	end
	if row.backing and bottom > cy then

		table.insert(items, first, { t = "rect", x = x, y = cy, w = w, h = bottom - cy, color = row.backing })
	end
	return height
end

---@return table[] items, number height, number head_h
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

		items[#items + 1] =
			Stack.group_label(group.label, inner_x, mode_y, PANEL.LABEL_COL_W, PANEL.FIELD_H, true)
	else
		items[#items + 1] = Stack.group_label(group.label, inner_x, cy, inner_w, PANEL.FIELD_LABEL_H)
	end

	local right_x = mode_x + PANEL.MODE_COL_W + PANEL.COL_GAP
	local right_w = inner_w - label_col_w - PANEL.MODE_COL_W - PANEL.COL_GAP

	local nudge = 0
	if not labelled then
		for i = 1, #group.controls do
			local c = group.controls[i]
			if not (c.hidden and c.hidden()) then
				if line_labelled(c) then
					nudge = PANEL.FIELD_LABEL_H
				end
				break
			end
		end
	end

	local right_label_mode = labelled and "reserve" or nil

	local right_items = {}

	local ry = mode_y - nudge - (labelled and PANEL.FIELD_LABEL_H or 0)
	local first_line_bottom = nil
	local has_lower_line = false
	local i = 1
	while i <= #group.controls do
		local c = group.controls[i]
		if not (c.hidden and c.hidden()) then
			local line_y, line_first = ry, #right_items + 1

			local trail = group.controls[i + 1]
			if trail and trail.trailing and not (trail.hidden and trail.hidden()) then
				local trail_w = trail.trailing_w or PANEL.FIELD_H * 2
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
			if first_line_bottom then
				has_lower_line = true
				local unit = { y = line_y, h = ry - line_y, clipboard = group.clipboard }
				for k = line_first, #right_items do
					right_items[k].unit = unit
				end
			else
				first_line_bottom = ry
			end
		else
			i = i + 1
		end
	end

	if group.mode then
		items[#items + 1] = layout_ctrl(group.mode, mode_x, mode_y, PANEL.MODE_COL_W)
	end
	for i = 1, #right_items do
		items[#items + 1] = right_items[i]
	end

	local mode_bottom = mode_y + PANEL.FIELD_H + PANEL.FIELD_GAP
	local bottom = math.max(ry, mode_bottom)
	local head_bottom = has_lower_line and math.max(first_line_bottom, mode_bottom) or bottom
	return items, bottom - start, head_bottom - start
end

local FIRST_LABEL_TRIM = 8

---@param ctrl FormControl
---@return boolean
local function shown(ctrl)
	return not (ctrl.hidden and ctrl.hidden())
end

---@param row FormRow
---@return boolean
local function first_line_blank(row)
	if row.group then
		for i = 1, #row.controls do
			local line = row.controls[i]

			if shown(line) then
				return not line_labelled(line)
			end
		end
		return true
	end
	if row[1] and row.side_label then
		for k = 1, #row do
			if shown(row[k]) and hint_of(row[k]) ~= nil then
				return false
			end
		end
		return true
	end
	return false
end

---@param sec FormSection
---@return boolean
local function section_empty(sec)
	local rows = sec.rows
	for r = 1, #rows do
		local row = rows[r]
		if not (row.hidden and row.hidden()) then
			return false
		end
	end
	return true
end

local HEADER_ACTION_OPTS = {
	styles = {
		backing = { neutral = { color = { 0, 0, 0, 0 } } },
		outline = { neutral = false },
	},
}

local TAB_UV = mod.dl.uv.clip_top(PANEL.TAB_CLIP_TOP)

local TAB_OPTS = {
	styles = {
		text = {
			neutral = { size = 11, color = { 150, 255, 255, 255 } },
			hover = { color = { 255, 255, 255, 255 } },
		},
		backing = {
			neutral = { color = { 255, 79, 79, 79 }, uv = TAB_UV },
			hover = { color = { 255, 76, 76, 76 } },
			active = { color = { 255, 76, 76, 76 } },
		},
		outline = { neutral = { color = { 255, 62, 62, 62 }, uv = TAB_UV } },
	},
}

local ACTIVE_TAB_OPTS = {
	styles = {
		text = { neutral = { size = 13 } },
		backing = {
			neutral = { color = { 255, 84, 84, 84 }, uv = TAB_UV },
			hover = { color = { 255, 84, 84, 84 } },
			active = { color = { 255, 84, 84, 84 } },
		},
		outline = { neutral = { color = { 255, 62, 62, 62 }, uv = TAB_UV } },
	},
}

local ACTIVE_TAB_GROW = 10
local TAB_ACTIVE_DH = 1
local TAB_INACTIVE_DH = -1
local TAB_TALL_H = PANEL.TAB_H + math.max(TAB_ACTIVE_DH, TAB_INACTIVE_DH)

local BACK_TAB_H = PANEL.TAB_H - 2
local BACK_ROW_INDENT = 12
local BACK_ROW_OVERLAP = 4
local BACK_ROW_RESERVE = 100 + 20

local BACK_TAB_EXTEND = TAB_TALL_H - BACK_ROW_OVERLAP

local BACK_TAB_OPTS = {
	styles = {
		text = {
			neutral = { size = 10, color = { 255, 177, 177, 177 }, offsets = { y = -BACK_TAB_EXTEND / 2 - 1 } },
			hover = { color = { 255, 255, 255, 255 } },
		},
		backing = {
			neutral = { color = { 255, 66, 66, 66 }, uv = TAB_UV },
			hover = { color = { 255, 63, 63, 63 } },
			active = { color = { 255, 63, 63, 63 } },
		},
		outline = { neutral = { color = { 255, 56, 56, 56 }, uv = TAB_UV } },
	},
}

local TAB_BG = { 255, 73, 73, 73 }

local function place_tab(item, y, h)
	item.y = y
	item.h = h + PANEL.FIELD_GAP
	item.label_rect.y = y
	item.ctrl_rect.y, item.ctrl_rect.h = y, h
	item.parts.box.y, item.parts.box.h = y, h
end

local STRIP_INSET = 4 
local CORNER_INSET = 6

local TAB_GAP = 4 
local CORNER_LINE_H = PANEL.TAB_CORNER_H + 8

local ROWS_TOP_PAD = 8 
local FRONT_ROW_GAP = -1 
local BACK_ROW_GAP = -1

local FRAME_MATERIAL = "content/ui/materials/frames/frame_tile_2px"
local FRAME_COLOR = { 40, 0, 0, 0 }

local TAB_Z_SPAN = 2
local TAB_ROW_Z_SPAN = 2 * TAB_Z_SPAN

---@param ctrl FormControl
---@param active_tab string|nil
---@return boolean
local function is_active_tab(ctrl, active_tab)
	return ctrl.tab ~= nil and ctrl.tab == active_tab
end

---@return integer first_item
local function layout_tab_cells(items, tabs, first, last, active_tab, x, y, w, gap, z)
	local members = last - first + 1
	local wide = nil
	for slot = 1, members do
		if is_active_tab(tabs[first + slot - 1], active_tab) then
			wide = slot
		end
	end
	local first_item = #items + 1
	for slot = 1, members do
		local ctrl = tabs[first + slot - 1]
		if not (ctrl.hidden and ctrl.hidden()) then
			local cell_x, cell_w = Band.col(x, w, members, gap, slot, wide, ACTIVE_TAB_GROW)
			local item = layout_ctrl(ctrl, cell_x, y, cell_w)
			item.z = z + ((slot - 1) % 2) * TAB_Z_SPAN
			items[#items + 1] = item
		end
	end
	return first_item
end

---@return integer first_item
local function layout_front_row(items, tabs, first, last, active_tab, x, y, w, gap, z)
	local first_item = layout_tab_cells(items, tabs, first, last, active_tab, x, y, w, gap, z)
	local bottom = y + TAB_TALL_H
	for i = first_item, #items do
		local item = items[i]
		local active = is_active_tab(item.ctrl, active_tab)
		local h = PANEL.TAB_H + (active and TAB_ACTIVE_DH or TAB_INACTIVE_DH)
		place_tab(item, bottom - h, h)

		local tab_opts = item.ctrl.tab_opts
		if type(tab_opts) == "function" then
			tab_opts = tab_opts()
		end
		item.button_opts = active and ACTIVE_TAB_OPTS or tab_opts or TAB_OPTS
	end
	return first_item
end

---@return number height
---@return number frame_z
local function layout_tab_rows(items, tabs, active_tab, x, y, w)
	local per_row = tabs.per_row
	local front_first = 1
	for i = per_row + 1, #tabs do
		if is_active_tab(tabs[i], active_tab) then
			front_first = per_row + 1
		end
	end
	local back_first = front_first == 1 and (per_row + 1) or 1
	local front_last = math.min(front_first + per_row - 1, #tabs)
	local back_last = math.min(back_first + per_row - 1, #tabs)
	local height = BACK_TAB_H + BACK_TAB_EXTEND

	local back_x = x + BACK_ROW_INDENT
	local back_w = w - BACK_ROW_INDENT - BACK_ROW_RESERVE
	local back_item = layout_tab_cells(items, tabs, back_first, back_last, nil, back_x, y, back_w, BACK_ROW_GAP, 0)
	for i = back_item, #items do
		place_tab(items[i], y, height)
		items[i].button_opts = BACK_TAB_OPTS
	end

	local front_y = y + BACK_TAB_H - BACK_ROW_OVERLAP
	local front_item = layout_front_row(
		items,
		tabs,
		front_first,
		front_last,
		active_tab,
		x,
		front_y,
		w,
		FRONT_ROW_GAP,
		TAB_ROW_Z_SPAN
	)

	local frame_z = 2 * TAB_ROW_Z_SPAN + 1
	for i = front_item, #items do
		if is_active_tab(items[i].ctrl, active_tab) then
			items[i].z = frame_z
		end
	end
	return height, frame_z
end

local TAB_BAR_Z = 0

---@param sections FormSection[]
---@param open table<string, boolean>
---@param x number
---@param y number
---@param w number
---@param opts FormLayoutOpts|nil

---@return { items: table[], height: number, fixed_h: number, scroll_first: integer }
function Form.layout(sections, open, x, y, w, opts)
	_layout_opts = opts
	local items = {}
	local cy = y

	local tabs = sections.tabs
	local active_tab = tabs and Form.active_tab(sections, opts and opts.tab_state)
	if tabs then
		local strip_y = cy

		local bar = { t = "rect", x = x, y = strip_y, w = w, h = 0, color = TAB_BG, z = TAB_BAR_Z }
		items[#items + 1] = bar

		local corner = tabs.corner
		if corner then

			local text = corner.text
			if type(text) == "function" then
				text = text()
			end
			local text_w = opts and opts.text_width and opts.text_width(text, PANEL.TAB_CORNER_TEXT_SIZE)
			local corner_w = text_w and (text_w + PANEL.TAB_CORNER_PAD * 2) or PANEL.TAB_CORNER_W
			local item = layout_ctrl(corner, x + w - CORNER_INSET - corner_w, strip_y + CORNER_INSET, corner_w)

			local corner_opts = corner.tab_opts
			if type(corner_opts) == "function" then
				corner_opts = corner_opts()
			end
			item.button_opts = corner_opts
			items[#items + 1] = item
		end
		local tabs_x, tabs_w = x + STRIP_INSET, w - STRIP_INSET * 2
		local strip_h
		if tabs.per_row then
			local rows_h, frame_z = layout_tab_rows(items, tabs, active_tab, tabs_x, strip_y + ROWS_TOP_PAD, tabs_w)
			strip_h = ROWS_TOP_PAD + rows_h
			items[#items + 1] = {
				t = "rect",
				material = FRAME_MATERIAL,
				color = FRAME_COLOR,
				z = frame_z,
				x = x,
				y = strip_y,
				w = w,
				h = strip_h,
			}
		else
			local top_pad = corner and CORNER_LINE_H or PANEL.FIELD_GAP
			layout_front_row(items, tabs, 1, #tabs, active_tab, tabs_x, strip_y + top_pad, tabs_w, TAB_GAP, 0)
			strip_h = top_pad + TAB_TALL_H
		end
		bar.h = strip_h
		cy = cy + strip_h + 6
	end

	local fixed_h = cy - y
	local scroll_first = #items + 1
	local scroll = opts and opts.scroll or 0
	cy = cy - scroll

	local section_count = 0
	for s = 1, #sections do
		if not tabs or (sections[s].tab or tabs.default) == active_tab then
			section_count = section_count + 1
		end
	end

	if section_count > 1 then
		cy = cy + 6
	end

	for s = 1, #sections do
		local sec = sections[s]
		if tabs and (sec.tab or tabs.default) ~= active_tab then
			goto continue
		end

		local is_open = sec.flat or open[sec.key]
		if is_open == nil then
			is_open = true
		end

		local empty = not sec.flat and section_empty(sec)
		if empty then
			is_open = false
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
				inert = empty or nil,
				icon = sec.icon,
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
					parts = control_parts(sec.action.kind, bx, by, bw, bh, sec.action),
					button_opts = HEADER_ACTION_OPTS,
					unit = header,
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

			cy = cy + (sec.pad_top or 6)
			local inner_x = x + PANEL.PAD
			local inner_w = w - PANEL.PAD * 2
			local labelled = (_layout_opts ~= nil and _layout_opts.label_column) or false

			local first_row = true
			local toggles_run = false
			local r = 1
			while r <= #sec.rows do
				local row = sec.rows[r]

				if not (row.hidden and row.hidden()) then

					local trim = 0
					if first_row and labelled and (row.group or (row[1] and row.side_label)) then
						trim = first_line_blank(row) and PANEL.FIELD_LABEL_H or FIRST_LABEL_TRIM
					end

					local is_toggles = row.kind == "toggles"
					if is_toggles and not toggles_run then
						cy = cy - TOGGLES_LIFT
					elseif toggles_run and not is_toggles then
						cy = cy + TOGGLES_TAIL
					end
					toggles_run = is_toggles

					first_row = is_toggles
					if row.group then
						local gitems, gh, head_h = layout_group(row, x, cy - trim, w)
						gh = gh - trim
						local unit = { y = cy, h = head_h - trim, clipboard = row.clipboard }
						for i = 1, #gitems do
							gitems[i].unit = gitems[i].unit or unit
							items[#items + 1] = gitems[i]
						end
						cy = cy + gh
						r = r + 1
					elseif row[1] then

						local split_x, split_w = inner_x, inner_w
						local split_label_mode = nil
						local unit = { y = cy, h = 0 }
						local first = #items + 1
						if labelled and row.side_label then
							split_x, split_w = side_label_column(items, row[1].label, inner_x, inner_w, cy - trim)
							split_label_mode = "side"
						end
						unit.h = layout_split(items, row, split_x, cy - trim, split_w, split_label_mode) - trim
						for i = first, #items do
							items[i].unit = unit
						end
						cy = cy + unit.h
						r = r + 1
					else

						local item
						if row.right_column then
							local skip = PANEL.MODE_COL_W + PANEL.COL_GAP
							if _layout_opts ~= nil and _layout_opts.label_column then
								skip = skip + PANEL.LABEL_COL_W + PANEL.COL_GAP
							end
							item = layout_ctrl(row, inner_x + skip, cy, inner_w - skip)
						elseif row.help then

							local skip = labelled and (PANEL.LABEL_COL_W + PANEL.COL_GAP) or 0
							cy = cy - PANEL.HELP_NOTE_LIFT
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
			cy = cy + (sec.pad_bottom or 6)
		end
		::continue::
	end

	return {
		items = items,

		height = cy + scroll - y - (section_count > 1 and 14 or 8),
		fixed_h = fixed_h,
		scroll_first = scroll_first,
	}
end

---@param sections FormSection[]
---@param tab_state table<string, string>|nil
---@return string|nil
function Form.active_tab(sections, tab_state)
	local tabs = sections.tabs
	local wanted = tab_state and tab_state[tabs.group]
	for i = 1, #tabs do
		if wanted ~= nil and tabs[i].tab == wanted then
			return wanted
		end
	end
	return tabs.default
end

mod.hud_studio_form = Form

return Form
