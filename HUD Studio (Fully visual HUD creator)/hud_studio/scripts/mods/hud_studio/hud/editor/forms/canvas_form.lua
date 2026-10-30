---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_canvas_form then
	return mod.hud_studio_canvas_form
end

local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")

local CanvasForm = {}

---@param carrier CanvasData|Block
---@param prefix "canvas"|"block"|nil  focus-token namespace, "canvas" by default
---@return FormSection[]
function CanvasForm.build(carrier, prefix)
	return {
		{
			key = "canvas",
			flat = true,
			rows = { Rows.grid_row(Rows.handle(carrier), prefix or "canvas") },
		},
	}
end

mod.hud_studio_canvas_form = CanvasForm

return CanvasForm
