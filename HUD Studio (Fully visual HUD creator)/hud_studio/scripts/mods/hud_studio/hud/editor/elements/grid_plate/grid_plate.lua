
local mod = get_mod("hud_studio")

if mod.hud_studio_grid_plate then
	return mod.hud_studio_grid_plate
end

local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Form = mod:core(mod.hud_studio_form, "hud/editor/forms/form")
local FieldEdit = mod:core(mod.hud_studio_field_edit, "hud/editor/forms/field_edit")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")

local PANEL = Constants.PANEL
local WIDTH = 190 
local PLATE_PAD = 6

---@class GridPlateState
---@field open string|nil            which plate is unfolded: a Darktide Canvas zone's offset field
---@field lay table|nil              this frame's layout: a Form.layout result plus the plate's x, y, w, h
---@field sections FormSection[]|nil the built form, cached per carrier
---@field carrier table|nil          what the cached sections edit
---@field built string|nil           which plate they were built for

local GridPlate = {}

---@return GridPlateState
function GridPlate.new()
	return {}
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
		state.sections = build(carrier, state.open)
		state.carrier, state.built = carrier, state.open
	end
	return state.sections
end

---@param state GridPlateState
---@param carrier CanvasData|Block|nil
---@param x number|nil
---@param y number|nil
---@param build fun(carrier: table, which: string): FormSection[]  the plate's form
function GridPlate.layout(state, carrier, x, y, build)
	if not sections_for(state, carrier, build) then
		return
	end

	local lay = Form.layout(state.sections, {}, x, y, WIDTH)

	FieldEdit.stamp(lay, false)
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
