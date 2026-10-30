
local mod = get_mod("hud_studio")

if mod.hud_studio_color_swatch_component then
	return mod.hud_studio_color_swatch_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")

local OUTLINE = C.COLOR.CTRL_BG

local ColorSwatch = {}

function ColorSwatch.parts(x, y, w, h)
	return { box = { x = x, y = y, w = h, h = h } }
end

function ColorSwatch.draw(d, rect, color, z)
	if color then
		d:rect(rect.x, rect.y, z, rect.w, rect.h, color)
	end
	d:outline(rect.x, rect.y, z + 1, rect.w, rect.h, PanelBody.COLOR.BODY, "thick")
	d:outline(rect.x, rect.y, z + 2, rect.w, rect.h, OUTLINE, "round")
end

mod.hud_studio_color_swatch_component = ColorSwatch

return ColorSwatch
