---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_canvas_form then
	return mod.hud_studio_canvas_form
end

local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")

local CanvasForm = {}

---@param canvas CanvasData
---@return FormSection[]
function CanvasForm.build(canvas)
	return {
		{
			key = "canvas",
			flat = true,
			rows = { Rows.grid_row(Rows.handle(canvas), "canvas") },
		},
	}
end

mod.hud_studio_canvas_form = CanvasForm

return CanvasForm
