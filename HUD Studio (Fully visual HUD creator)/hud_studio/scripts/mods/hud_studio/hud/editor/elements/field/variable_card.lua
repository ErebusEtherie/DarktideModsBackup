
local mod = get_mod("hud_studio")

if mod.hud_studio_variable_card_component then
	return mod.hud_studio_variable_card_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")

local PANEL = C.PANEL
local floor = math.floor

local TYPE_SHARE = 0.16
local NAME_SHARE = 0.29
local ID_SHARE = 0.41
local BUTTONS_SHARE = 0.15

local BUTTON_MIN_W = 20
local BUTTON_GAP = 4

local MODE_INDENT = 40

local BRANCH_DROP = 20

local NO_TAIL = {}

local COLUMN_GAP = PropertyCard.PAD
local LABEL_GAP = PropertyCard.LABEL_GAP
local ROW_GAP = PropertyCard.ROW_GAP
local STEM = PropertyCard.INDENT_STEM
local ELBOW_GAP = PropertyCard.ELBOW_GAP
local LABEL_H = PANEL.FIELD_LABEL_H + LABEL_GAP
local BOTTOM_PAD = 4

local WINNING_COLOR = { 255, 8, 232, 195 }
local LINE_W = 1

local IN_USE_TEXT = mod:localize("chip_in_use")
local USER_EDITABLE_TEXT = mod:localize("chip_user_editable")
local USER_EDITABLE_TOOLTIP = { id = "chip_user_editable_tooltip" }

local VariableCard = {}

---@param ctrl FormControl
---@return boolean
local function shown(ctrl)
	return not (ctrl.hidden and ctrl.hidden())
end

---@param members FormControl[]
---@return boolean
local function labelled(members)
	for i = 1, #members do
		if members[i].label and shown(members[i]) then
			return true
		end
	end
	return false
end

---@param members FormControl[]
---@return boolean
local function has_below(members)
	for i = 2, #members do
		if members[i].below and shown(members[i]) then
			return true
		end
	end
	return false
end

---@param members FormControl[]
---@return number
local function line_height(members)
	local height = (labelled(members) and LABEL_H or 0) + PANEL.FIELD_H
	if has_below(members) then
		height = height + ROW_GAP + PANEL.FIELD_H
	end
	return height
end

function VariableCard.height(ctrl)
	local height = LABEL_H + PANEL.FIELD_H + ROW_GAP + line_height(ctrl.default)
	for i = 1, #ctrl.branches do
		if shown(ctrl.branches[i]) then
			height = height + ROW_GAP + line_height(ctrl.branches[i])
		end
	end
	return height + BOTTOM_PAD
end

local function place(members, ctrl, x, y, w, label_h, parts_of)
	local control_y = y + label_h
	members[#members + 1] = {
		ctrl = ctrl,
		label = ctrl.label,
		hint = ctrl.hint,
		label_rect = { x = x, y = y, w = w, h = label_h > 0 and PANEL.FIELD_LABEL_H or 0 },

		ctrl_rect = { x = x, y = control_y, w = w, h = PANEL.FIELD_H },
		parts = parts_of(ctrl, x, control_y, w, PANEL.FIELD_H),
	}
end

local function lay_line(members, row, y, lead_x, lead_w, split_x, right, parts_of)
	local label_h = labelled(row) and LABEL_H or 0
	place(members, row[1], lead_x, y, lead_w, label_h, parts_of)
	local tail = row.tail
	for i = #(tail or NO_TAIL), 1, -1 do
		right = right - BUTTON_MIN_W
		place(members, tail[i], right, y, BUTTON_MIN_W, label_h, parts_of)
		members[#members].label = nil
		right = right - BUTTON_GAP
	end

	for i = #row, 2, -1 do
		if row[i].trailing and shown(row[i]) then
			local trail_w = row[i].trailing_w or PANEL.FIELD_H
			right = right - trail_w
			place(members, row[i], right, y, trail_w, label_h, parts_of)
			members[#members].label = nil
			right = right - BUTTON_GAP
		end
	end
	local count = 0
	for i = 2, #row do
		if not row[i].trailing and not row[i].below and shown(row[i]) then
			count = count + 1
		end
	end
	local column = 0
	for i = 2, #row do
		if not row[i].trailing and not row[i].below and shown(row[i]) then
			column = column + 1
			local column_x, column_w = Band.col(split_x, right - split_x, count, COLUMN_GAP, column)
			place(members, row[i], column_x, y, column_w, label_h, parts_of)
		end
	end
	local height = label_h + PANEL.FIELD_H
	local below_y = y + height + ROW_GAP
	for i = 2, #row do
		if row[i].below and shown(row[i]) then
			place(members, row[i], split_x, below_y, right - split_x, 0, parts_of)
			height = below_y + PANEL.FIELD_H - y
		end
	end
	return height, y + label_h + floor(PANEL.FIELD_H / 2), count > 0
end

---@param line VariableCardLine
local function stroke(line, x, y, w, h)
	line[#line + 1] = { x = x, y = y, w = w, h = h }
end

function VariableCard.parts(x, y, w, h, ctrl, parts_of)
	local members, lines, middles = {}, {}, {}
	local right = x + w

	local name_x = x + floor(w * TYPE_SHARE + 0.5)
	local id_x = x + floor(w * (TYPE_SHARE + NAME_SHARE) + 0.5)
	local id_right = x + floor(w * (TYPE_SHARE + NAME_SHARE + ID_SHARE) + 0.5)

	local head = ctrl.head
	place(members, head[1], x, y, name_x - COLUMN_GAP - x, LABEL_H, parts_of)
	place(members, head[2], name_x, y, id_x - COLUMN_GAP - name_x, LABEL_H, parts_of)
	place(members, head[3], id_x, y, id_right - COLUMN_GAP - id_x, LABEL_H, parts_of)

	local buttons = ctrl.buttons
	local count = #buttons
	local buttons_w = math.max(floor(w * BUTTONS_SHARE), count * BUTTON_MIN_W + (count - 1) * BUTTON_GAP)
	for i = 1, count do
		local button_x, button_w = Band.col(right - buttons_w, buttons_w, count, BUTTON_GAP, i)
		place(members, buttons[i], button_x, y, button_w, LABEL_H, parts_of)

		members[#members].label = nil
	end

	local trunk_x, trunk_y = x + STEM, y + LABEL_H + PANEL.FIELD_H

	local lead_w = id_x - COLUMN_GAP - name_x
	local mode_x = x + MODE_INDENT

	local line_y = trunk_y + ROW_GAP
	local mode_member = #members + 1
	local height, default_middle, linked =
		lay_line(members, ctrl.default, line_y, mode_x, lead_w, id_x, right, parts_of)

	if ctrl.bare_default and ctrl.bare_default() then
		for i = mode_member + 1, #members do
			members[i].label = nil
		end
	end
	local mode_rect = members[mode_member].ctrl_rect
	local mode_right = mode_x + lead_w
	local default_line = { path = 0 }
	stroke(default_line, trunk_x, trunk_y, LINE_W, default_middle - trunk_y)
	stroke(default_line, trunk_x, default_middle, mode_x - ELBOW_GAP - trunk_x, LINE_W)
	if linked then
		stroke(default_line, mode_right + ELBOW_GAP, default_middle, id_x - mode_right - ELBOW_GAP * 2, LINE_W)
	end
	lines[1] = default_line
	middles[0] = default_middle
	line_y = line_y + height + ROW_GAP

	local drop_x, drop_y = mode_x + BRANCH_DROP, mode_rect.y + mode_rect.h
	local arm_end = name_x - ELBOW_GAP
	local link_x, link_w = id_x - COLUMN_GAP + ELBOW_GAP, COLUMN_GAP - ELBOW_GAP * 2
	local branches = ctrl.branches
	for i = 1, #branches do
		if shown(branches[i]) then
			local middle
			height, middle, linked = lay_line(members, branches[i], line_y, name_x, lead_w, id_x, right, parts_of)
			local line = { path = i }
			stroke(line, trunk_x, trunk_y, LINE_W, default_middle - trunk_y)
			stroke(line, trunk_x, default_middle, mode_x - ELBOW_GAP - trunk_x, LINE_W)
			stroke(line, drop_x, drop_y, LINE_W, middle - drop_y)
			stroke(line, drop_x, middle, arm_end - drop_x, LINE_W)
			if linked then
				stroke(line, link_x, middle, link_w, LINE_W)
			end
			lines[#lines + 1] = line
			middles[i] = middle
			line_y = line_y + height + ROW_GAP
		end
	end

	local duplicate = nil
	if ctrl.duplicate then
		local chip_y = y + floor((PANEL.FIELD_LABEL_H - Chip.H) / 2)
		duplicate = {
			ctrl = ctrl.duplicate,
			label_rect = { x = right, y = chip_y, w = 0, h = 0 },
			ctrl_rect = { x = right, y = chip_y, w = 0, h = Chip.H },
			parts = parts_of(ctrl.duplicate, right, chip_y, 0, Chip.H),
		}
	end
	return { members = members, lines = lines, middles = middles, right = right, y = y, duplicate = duplicate }
end

function VariableCard.draw_chip(d, ctrl, parts, z)
	local right = parts.right
	local duplicate = parts.duplicate
	if duplicate then
		local box = duplicate.parts.box
		box.w = Chip.width(d, duplicate.ctrl.text)
		box.x = right - box.w
		right = box.x - Chip.GAP
	end
	local chip_y = parts.y + floor((PANEL.FIELD_LABEL_H - Chip.H) / 2)
	local uses = ctrl.uses and ctrl.uses() or 0
	if uses > 0 then
		local text = IN_USE_TEXT .. " (" .. uses .. ")"
		local chip_w = Chip.width(d, text)
		Chip.draw(d, text, right - chip_w, chip_y, z, Chip.COLOR.ON, chip_w)
		right = right - chip_w - Chip.GAP
	end
	if ctrl.exposed and ctrl.exposed() then
		local chip_w = Chip.width(d, USER_EDITABLE_TEXT)
		local chip_x = right - chip_w
		Chip.draw(d, USER_EDITABLE_TEXT, chip_x, chip_y, z, Chip.COLOR.INFO, chip_w)
		if d:in_rect(chip_x, chip_y, chip_w, Chip.H) then
			Tooltip.draw(d, USER_EDITABLE_TOOLTIP)
		end
	end
end

local function draw_line(d, line, z, color)
	for i = 1, #line do
		local rect = line[i]
		d:rect(rect.x, rect.y, z, rect.w, rect.h, color)
	end
end

function VariableCard.draw_lines(d, ctrl, parts, z)
	local winner = ctrl.winner()
	local lines = parts.lines
	local won = nil
	for i = 1, #lines do
		if lines[i].path == winner then
			won = lines[i]
		else
			draw_line(d, lines[i], z, PropertyCard.TREE_COLOR)
		end
	end
	if won then
		draw_line(d, won, z + 1, WINNING_COLOR)
	end
end

VariableCard.MODE_INDENT = MODE_INDENT

VariableCard.WINNING_COLOR = WINNING_COLOR

mod.hud_studio_variable_card_component = VariableCard

return VariableCard
