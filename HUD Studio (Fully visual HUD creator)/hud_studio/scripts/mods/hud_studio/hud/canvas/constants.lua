---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_canvas_constants then
	return mod.hud_studio_canvas_constants
end

local Constants = {

	CLASS_NAME = "HudCanvas",

	VISIBILITY_GROUPS = { "alive", "dead", "communication_wheel" },
}

mod.hud_studio_canvas_constants = Constants

return Constants
