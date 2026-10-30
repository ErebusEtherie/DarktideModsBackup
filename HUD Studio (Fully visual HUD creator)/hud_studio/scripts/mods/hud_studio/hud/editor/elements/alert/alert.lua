
local mod = get_mod("hud_studio")

if mod.hud_studio_alert_component then
	return mod.hud_studio_alert_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")

local Alert = {}

local PAD = 6
local ICON_W = 22
local ICON_GAP = 4

local COLOR = {
	BACKING = { 255, 73, 73, 73 },
	OUTLINE = { 255, 66, 66, 66 },
	ICON = { 255, 140, 142, 166 },
}

Alert.PAD = PAD
Alert.TEXT_SIZE = 13
Alert.TEXT_COLOR = { 255, 190, 190, 190 }
Alert.FONT = mod.dl.fonts.validated("proxima_nova_medium")

Alert.BACKING_COLOR = COLOR.BACKING

local EDGE_CLIP = 0.8

local EDGE = {
	left = { uv = mod.dl.uv.clip_right(EDGE_CLIP), grow_x = C.PANEL.PAD },
	right = { uv = mod.dl.uv.clip_left(EDGE_CLIP), grow_x = 0 },
}

function Alert.draw(d, x, y, z, w, h, opts)
	local edge = EDGE[opts and opts.align or "left"]
	local uv = nil
	if edge then
		x, w, uv = x - edge.grow_x, w + C.PANEL.PAD, edge.uv
	end
	d:rect_rounded(x, y, z, w, h, COLOR.BACKING, uv)
	d:outline(x, y, z + 1, w, h, COLOR.OUTLINE, "round", uv)
	EditorIcons.draw_info_icon(d, x + PAD, y, z + 1, ICON_W, h, COLOR.ICON, COLOR.BACKING)
	local content_x = x + PAD + ICON_W + ICON_GAP
	return content_x, y + PAD, x + w - PAD - content_x, h - PAD * 2
end

mod.hud_studio_alert_component = Alert

return Alert
