
local mod = get_mod("hud_studio")

if mod.hud_studio_layout_stack then
	return mod.hud_studio_layout_stack
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PANEL = C.PANEL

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
		if not (ctrl.hidden and ctrl.hidden()) then
			if count > 0 then
				y = y + gap
			end
			count = count + 1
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
	return y - top
end

mod.hud_studio_layout_stack = Stack

return Stack
