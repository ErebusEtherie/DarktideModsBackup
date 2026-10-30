
local mod = get_mod("hud_studio")

if mod.hud_studio_grid_plate then
	return mod.hud_studio_grid_plate
end

local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Form = mod:core(mod.hud_studio_form, "hud/editor/forms/form")
local CanvasForm = mod:core(mod.hud_studio_canvas_form, "hud/editor/forms/canvas_form")
local FieldEdit = mod:core(mod.hud_studio_field_edit, "hud/editor/forms/field_edit")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Stack = mod:core(mod.hud_studio_layout_stack, "hud/editor/elements/layout/stack")

local PANEL = Constants.PANEL
local WIDTH = 190 
local PLATE_PAD = 6

---@class GridPlateState
---@field open string|nil            which button's plate is unfolded: "canvas", "block", or a

---@field lay table|nil              this frame's layout: a Form.layout result plus the plate's x, y, w, h
---@field sections FormSection[]|nil the built form, cached per carrier
---@field carrier table|nil          what the cached sections grid
---@field built string|nil           which plate they were built for

local GridPlate = {}

---@return GridPlateState
function GridPlate.new()
	return {}
end

---@param state GridPlateState
---@param which "canvas"|"block"
function GridPlate.toggle(state, which)
	state.open = state.open ~= which and which or nil
	state.lay = nil
end

---@param state GridPlateState
function GridPlate.close(state)
	state.open = nil
	state.lay = nil
end

---@return FormSection[]|nil
local function sections_for(state, carrier, build)
	if not state.open or not carrier then
		GridPlate.close(state)
		return nil
	end

	if state.carrier ~= carrier or state.built ~= state.open then
		state.sections = (build or CanvasForm.build)(carrier, state.open)
		state.carrier, state.built = carrier, state.open
	end
	return state.sections
end

---@param state GridPlateState
---@param carrier CanvasData|Block|nil
---@param x number|nil
---@param y number|nil
---@param build (fun(carrier: table, which: string): FormSection[])|nil  the plate's form; the grid's by default
function GridPlate.layout(state, carrier, x, y, build)
	if not sections_for(state, carrier, build) then
		return
	end

	local lay = Form.layout(state.sections, {}, x, y, WIDTH)

	FieldEdit.stamp(lay, state.open == "block" and carrier or false)
	local bottom = y
	for i = 1, #lay.items do
		local box = lay.items[i].ctrl_rect
		if box then
			bottom = math.max(bottom, box.y + box.h)
		end
	end
	lay.x, lay.y, lay.w = x, y, WIDTH
	lay.h = bottom - y + PLATE_PAD
	state.lay = lay
end

local ROW_PAD = 4
local ROW_GAP = 6
local ROW_CTRL_W = 72

local ROW_LABEL_W = 46

---@param out FormControl[]
---@param ctrl FormControl
local function add_shown(out, ctrl)
	if not (ctrl.hidden and ctrl.hidden()) then
		out[#out + 1] = ctrl
	end
end

---@param state GridPlateState
---@param carrier CanvasData|Block|nil
---@param button Rect
---@param column Rect
---@param side "left"|"right"  the edge of the panel the toolbar hangs off
---@param build (fun(carrier: table, which: string): FormSection[])|nil
function GridPlate.layout_beside(state, carrier, button, column, side, build)
	local sections = sections_for(state, carrier, build)
	if not sections then
		return
	end
	local controls = {}
	for s = 1, #sections do
		local rows = sections[s].rows
		for r = 1, #rows do
			local row = rows[r]
			if row[1] then
				for i = 1, #row do
					add_shown(controls, row[i])
				end
			else
				add_shown(controls, row)
			end
		end
	end

	local width = ROW_PAD * 2 - ROW_GAP
	for i = 1, #controls do
		local label = controls[i].label
		width = width + ROW_GAP + ROW_CTRL_W + ((label and label ~= "") and (ROW_LABEL_W + ROW_GAP) or 0)
	end
	local height = PANEL.FIELD_H + ROW_PAD * 2
	local x = side == "left" and (column.x - width) or (column.x + column.w)
	local y = button.y + math.floor((button.h - height) * 0.5)

	local items = {}
	local cx, cy = x + ROW_PAD, y + ROW_PAD
	for i = 1, #controls do
		local ctrl = controls[i]
		if ctrl.label and ctrl.label ~= "" then
			items[#items + 1] = Stack.group_label(ctrl.label, cx, cy, ROW_LABEL_W, PANEL.FIELD_H, true, true)
			cx = cx + ROW_LABEL_W + ROW_GAP
		end
		local item = Stack.item(ctrl, { x = cx, y = cy, w = ROW_CTRL_W, h = PANEL.FIELD_H })
		item.parts = Kinds.parts(ctrl.kind, cx, cy, ROW_CTRL_W, PANEL.FIELD_H, ctrl)
		items[#items + 1] = item
		cx = cx + ROW_CTRL_W + ROW_GAP
	end

	local lay = { items = items, x = x, y = y, w = width, h = height }
	FieldEdit.stamp(lay, state.open == "block" and carrier or false)
	state.lay = lay
end

---@param d Draw
---@param state GridPlateState
---@param z number
---@param ctx FieldCtx
function GridPlate.draw(d, state, z, ctx)
	local lay = state.lay
	if not lay then
		return
	end
	PanelBody.draw(d, lay, lay.h, z, { full = true, color = { 255, 46, 46, 46 } })
	Kinds.draw_form(d, lay, z + 1, ctx)
end

mod.hud_studio_grid_plate = GridPlate

return GridPlate
