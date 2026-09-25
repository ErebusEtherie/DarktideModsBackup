
local mod = get_mod("hud_studio")

if mod.panel_body_component then
	return mod.panel_body_component
end

local C = mod:core(mod.editor_constants, "hud/editor/constants")
local CursorState = mod:core(mod.cursor_state, "hud/editor/input/cursor_state")

local COLOR = {
	BODY = { 255, 84, 84, 84 }, 
}

local TITLE_H = C.PANEL.TITLE_H

local PanelBody = {}

function PanelBody.draw(d, panel, height, z, opts)
	opts = opts or {}
	if not opts.no_shadow then
		d:drop_shadow(panel.x, panel.y, z, panel.w, height, opts.shadow_alpha)
	end

	local top_gap = opts.full and 0 or TITLE_H
	d:rect(panel.x, panel.y + top_gap, z, panel.w, height - top_gap, opts.color or COLOR.BODY)

	CursorState.claim(d, panel, d:in_rect(panel.x, panel.y + top_gap, panel.w, height - top_gap), z)
end

mod.panel_body_component = PanelBody

return PanelBody
