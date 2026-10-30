---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_condition_builder_layout then
	return mod.hud_studio_condition_builder_layout
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Stack = mod:core(mod.hud_studio_layout_stack, "hud/editor/elements/layout/stack")
local PANEL = C.PANEL

---@class ConditionBuilderLayout
local ConditionBuilderLayout = {}

local TITLE_H = PANEL.TITLE_H
local PAD = 8

local ROW_H = 24
local ROW_GAP = 6
local GROUP_GAP = 10 
local EXPANDED_TOP_GAP = 10 
local OPERAND_FIELD_GAP = 6

local PILL_W = 12 
local PILL_INDENT = 3
local PILL_GAP = 6
local GRIP_W = 14 
local JOIN_W = 56 
local NOT_W = 54 
local OP_W = 100
local DEL_W = 20 
local COLLAPSE_W = 40 
local COLLAPSE_GAP = 2
local CELL_GAP = 6

local FOOTER_LABEL_W = 110
local FOOTER_NUM_W = 84 
local FOOTER_GAP = 14
local BUTTON_H = 22
local CLIP_W = 58
local CODE_W = 96 
local SEPARATOR_H = 1

ConditionBuilderLayout.TITLE_H = TITLE_H
ConditionBuilderLayout.PAD = PAD
ConditionBuilderLayout.ROW_H = ROW_H
ConditionBuilderLayout.PILL_W = PILL_W

ConditionBuilderLayout.MAX_ROWS = 16

local BAND = {}

---@return Rect
local function cell(x, y, w, h)
	return { x = x, y = y, w = w, h = h or ROW_H }
end

---@class ConditionRowCells
---@field pill Rect
---@field grip Rect
---@field join Rect|nil   absent on a plate row
---@field where Rect|nil  a plate row's plate, in the join slot
---@field lhs Rect
---@field negate Rect
---@field op Rect
---@field rhs Rect|nil    arity 1+
---@field rhs2 Rect|nil   arity 2
---@field remove Rect

---@param x number
---@param y number
---@param w number
---@param arity integer
---@param plate boolean   the join slot holds an inert plate ("If" / "Unless"), not a join
---@return ConditionRowCells
function ConditionBuilderLayout.row_cells(x, y, w, arity, plate)
	local band = Band.reset(BAND, x, w, 0, CELL_GAP)

	local pill = { x = Band.left(band, PILL_W, PILL_GAP) + PILL_INDENT, y = y + 2, w = PILL_W, h = ROW_H - 4 }
	local grip = cell(Band.left(band, GRIP_W), y, GRIP_W)

	local join = cell(Band.left(band, JOIN_W), y, JOIN_W)
	local where = nil
	if plate then
		join, where = nil, join
	end
	local remove = cell(Band.right(band, DEL_W), y, DEL_W)
	local _, free = Band.rest(band)
	free = free - (NOT_W + CELL_GAP) - (OP_W + CELL_GAP)

	local operand_w = math.floor((free - CELL_GAP) / 2)

	local lhs = cell(Band.left(band, operand_w), y, operand_w)
	local negate = cell(Band.left(band, NOT_W), y, NOT_W)
	local op = cell(Band.left(band, OP_W), y, OP_W)
	local rhs, rhs2 = nil, nil
	if arity >= 2 then
		local _, rest_w = Band.rest(band)
		local rhs_w = math.floor((rest_w - CELL_GAP) / 2)
		rhs = cell(Band.left(band, rhs_w), y, rhs_w)
	end
	if arity >= 1 then

		local last_x, last_w = Band.rest(band)
		if arity == 1 then
			rhs = cell(last_x, y, last_w)
		else
			rhs2 = cell(last_x, y, last_w)
		end
	end

	return {
		pill = pill,
		grip = grip,
		join = join,
		where = where,
		negate = negate,
		lhs = lhs,
		op = op,
		rhs = rhs,
		rhs2 = rhs2,
		remove = remove,
	}
end

---@param x number
---@param y number
---@param w number
---@param rows table[]
---@param footer boolean?  lay out the Linger / Delay footer (a nested list)
---@return table layout
function ConditionBuilderLayout.layout(x, y, w, rows, footer)
	local content_x = x + PAD
	local content_w = w - PAD * 2
	local cy = y + TITLE_H + PAD

	local band = Band.reset(BAND, content_x, content_w, 0, CELL_GAP)
	local paste = cell(Band.right(band, CLIP_W), cy, CLIP_W, BUTTON_H)
	local copy = cell(Band.right(band, CLIP_W), cy, CLIP_W, BUTTON_H)
	local copy_code = cell(Band.right(band, CODE_W), cy, CODE_W, BUTTON_H)

	local info_x, info_w = Band.rest(band)
	local info = cell(info_x, cy, info_w, BUTTON_H)
	cy = cy + BUTTON_H + PAD
	local separator = cell(content_x, cy, content_w, SEPARATOR_H)
	cy = cy + SEPARATOR_H + PAD

	local out_rows = {}
	for i = 1, #rows do
		local spec = rows[i]
		if spec.empty then

			out_rows[i] = {
				cells = ConditionBuilderLayout.row_cells(content_x, cy, content_w, 1, false),
				rect = cell(content_x, cy, content_w),
				hollow = true,
			}
			cy = cy + ROW_H
		else
			if spec.group then
				cy = cy + GROUP_GAP
			end
			local cells = ConditionBuilderLayout.row_cells(content_x, cy, content_w, spec.arity or 0, spec.plate)
			local rect = cell(content_x, cy, content_w)
			cy = cy + ROW_H
			local expanded = nil
			local expanded_h = spec.expanded_h or 0
			if expanded_h > 0 then
				cy = cy + EXPANDED_TOP_GAP

				local function column(cell)
					return cell and { x = cell.x, y = cy, w = cell.w, h = expanded_h } or nil
				end
				expanded =
					{ h = expanded_h, lhs = column(cells.lhs), rhs = column(cells.rhs), rhs2 = column(cells.rhs2) }
				cy = cy + expanded_h
			end
			out_rows[i] = { cells = cells, rect = rect, expanded = expanded }
		end
		cy = cy + ROW_GAP
	end
	cy = cy - ROW_GAP + PAD

	local linger, delay = nil, nil
	if footer then
		local footer_y = cy
		linger = {
			label = { x = content_x, y = footer_y, w = FOOTER_LABEL_W, h = ROW_H },
			ctrl = { x = content_x + FOOTER_LABEL_W, y = footer_y, w = FOOTER_NUM_W, h = ROW_H },
		}
		local delay_x = content_x + FOOTER_LABEL_W + FOOTER_NUM_W + FOOTER_GAP
		delay = {
			label = { x = delay_x, y = footer_y, w = FOOTER_LABEL_W, h = ROW_H },
			ctrl = { x = delay_x + FOOTER_LABEL_W, y = footer_y, w = FOOTER_NUM_W, h = ROW_H },
		}
		cy = cy + ROW_H + PAD
	end

	return {
		frame = { x = x, y = y, w = w, h = cy - y },
		title = { x = x, y = y, w = w, h = TITLE_H },
		rows = out_rows,
		separator = separator,
		info = info,
		copy_code = copy_code,
		copy = copy,
		paste = paste,
		linger = linger,
		delay = delay,
	}
end

---@param operand_cell Rect
---@return Rect mode
---@return Rect collapse
function ConditionBuilderLayout.open_operand(operand_cell)
	local band = Band.reset(BAND, operand_cell.x, operand_cell.w, 0, COLLAPSE_GAP)
	local collapse = cell(Band.right(band, COLLAPSE_W), operand_cell.y, COLLAPSE_W)
	local mode_x, mode_w = Band.rest(band)
	return cell(mode_x, operand_cell.y, mode_w), collapse
end

---@param group FormGroup|nil
---@param items FormItem[]|nil
---@param labels StackLabel[]|nil
---@return number height
function ConditionBuilderLayout.stack_operand(group, x, y, w, items, labels)
	if not group then
		return 0
	end
	local height = Stack.column(group.controls, x, y, w, OPERAND_FIELD_GAP, items, labels)
	return height > 0 and height + OPERAND_FIELD_GAP or 0
end

mod.hud_studio_condition_builder_layout = ConditionBuilderLayout

return ConditionBuilderLayout
