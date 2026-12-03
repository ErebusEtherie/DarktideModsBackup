
local mod = get_mod("hud_studio")

if mod.hud_studio_layout_stack then
	return mod.hud_studio_layout_stack
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PANEL = C.PANEL
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")

---@class StackLabel : Rect
---@field text string
---@field hint string|nil

---@class LayoutStack
local Stack = {}

---@param ctrl FormControl
---@param rect Rect
---@return FormItem
function Stack.item(ctrl, rect)
	return {
		t = "field",
		ctrl = ctrl,
		ctrl_rect = rect,
		label_rect = { x = rect.x, y = rect.y, w = rect.w, h = 0 },
	}
end

---@param text string
---@param beside boolean|nil
---@param right boolean|nil
---@return FormItem
function Stack.group_label(text, x, y, w, h, beside, right)
	return {
		t = "grouplabel",
		text = text,
		x = x,
		y = y,
		w = w,
		h = h,
		center_h = beside and h or nil,
		right = right,
	}
end

local function member_hidden(ctrl)
	return ctrl.hidden and ctrl.hidden()
end

local function shown_members(row)
	for i = 1, #row do
		if not member_hidden(row[i]) then
			return true
		end
	end
	return false
end

local function split_row(row, x, y, w, items)
	if not items then
		return
	end
	local total = 0
	for i = 1, #row do
		total = total + (row[i].weight or 1)
	end
	local before = 0
	for i = 1, #row do
		local ctrl = row[i]
		local weight = ctrl.weight or 1
		if not member_hidden(ctrl) then
			local cell_x, cell_w = Band.share(x, w, #row, PANEL.COL_GAP, i, before, weight, total)
			items[#items + 1] = Stack.item(ctrl, { x = cell_x, y = y, w = cell_w, h = PANEL.FIELD_H })
		end
		before = before + weight
	end
end

---@param controls FormControl[]
---@param gap number
---@param items FormItem[]|nil
---@param labels StackLabel[]|nil
---@param bare boolean|nil
---@return number height
function Stack.column(controls, x, y, w, gap, items, labels, bare)
	local top = y
	local count = 0
	for i = 1, #controls do
		local ctrl = controls[i]

		local row = ctrl.kind == nil and ctrl[1] ~= nil and ctrl or nil
		local shown
		if row then
			shown = shown_members(row)
		else
			shown = not member_hidden(ctrl)
		end
		if shown then
			if count > 0 then
				y = y + gap
			end
			count = count + 1
			if row then
				split_row(row, x, y, w, items)
				y = y + PANEL.FIELD_H
			else
				if not bare and ctrl.label ~= nil and ctrl.label ~= "" then
					if labels then
						labels[#labels + 1] =
							{ x = x, y = y, w = w, h = PANEL.FIELD_LABEL_H, text = ctrl.label, hint = ctrl.hint }
					end
					y = y + PANEL.FIELD_LABEL_H
				end
				if items then
					items[#items + 1] = Stack.item(ctrl, { x = x, y = y, w = w, h = PANEL.FIELD_H })
				end
				y = y + PANEL.FIELD_H
			end
		end
	end
	return y - top
end

mod.hud_studio_layout_stack = Stack

return Stack
