-- World-marker template for a chance label at a route position ("Monster 33%").
--
-- RitualDangerZones_marker.lua's shape, text only. labels.lua injects it into
-- HudElementWorldMarkers._marker_templates, since the game has no register-template API.
-- `create_widget_defintion` is misspelled in the real engine API and must match exactly.
--
-- The game clones this template for every marker but keeps the marker's data table by reference, so
-- labels.lua changes data.text and the update_function copies it onto the widget each frame. No re-add.
--
-- Walls: check_line_of_sight only makes the HUD queue a raycast (every 5th frame, up to 10 markers a frame,
-- oldest first) from the camera to marker.position, which already includes position_offset. The result
-- lands on marker.raycast_result, with marker.raycast_initialized set once a ray was sent. The HUD never
-- hides a marker on its own, so the update_function acts on the result: with data.through_walls off, a
-- blocked label fades out and an open one fades back in, at 10 per second like the game's damage
-- indicator.
--
-- Two things differ from the game's own users of the flag. Every game template that reads the result is a
-- unit marker; ours has no unit, and for those the HUD's callback calls ANY non-nil hits a hit, which would
-- count an empty hits table on a clear ray as blocked. labels.lua hooks that callback for our markers and
-- sets raycast_result from #hits instead. And the HUD reads marker.template.check_line_of_sight every
-- frame (the template is a per-marker clone), so the update_function turns it on only while the box is
-- off, and no rays are spent on our labels (the HUD shares 10 per 5th frame) when they are not needed.
local UIWidget = require("scripts/managers/ui/ui_widget")

local DEFAULT_TEXT_COLOR = { 255, 255, 255, 255 } -- { alpha, r, g, b }
local FONT_SIZE = 22
local FADE_PER_SECOND = 10

local template = {}

template.name = "boss_thresholds_label"
template.size = { 240, 32 }
template.unit_node = 1
-- The HUD skips a marker further than this from the camera. Above the draw distance's top (400) plus the
-- board's 10m margin, so a label is never culled while its bar is drawn.
template.max_distance = 450
template.min_distance = 0
template.position_offset = { 0, 0, 1.5 }
template.check_line_of_sight = false -- switched per marker by the update_function
template.screen_clamp = false

template.create_widget_defintion = function(self, scenegraph_id)
	return UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "label",
			value_id = "label",
			value = "",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				font_type = "proxima_nova_bold",
				font_size = FONT_SIZE,
				text_color = DEFAULT_TEXT_COLOR,
				default_text_color = DEFAULT_TEXT_COLOR,
				offset = { 0, 0, 1 },
				size = { self.size[1], self.size[2] },
			},
		},
	}, scenegraph_id)
end

local function apply(widget, marker)
	local data = marker.data or {}
	widget.content.label = data.text or ""
	if data.color then
		widget.style.label.text_color = data.color
	end
end

-- 0 when the label should be hidden: the box is off and the HUD's last raycast found something in the way.
-- No ray sent yet reads as visible, so a fresh label never starts hidden.
local function target_alpha(marker)
	local data = marker.data or {}
	if data.through_walls == false and marker.raycast_initialized and marker.raycast_result then
		return 0
	end
	return 1
end

-- Moves content.los_alpha toward the target and writes it into the label's alpha. The colour goes into a
-- table kept on the widget, so the shared data.color is never mutated. A nil los_alpha reads as 1, since
-- an update can run without on_enter.
local function fade(widget, marker, dt)
	local content = widget.content
	local alpha = content.los_alpha or 1
	local target = target_alpha(marker)
	local step = FADE_PER_SECOND * (dt or 0)
	if alpha < target then
		alpha = math.min(target, alpha + step)
	elseif alpha > target then
		alpha = math.max(target, alpha - step)
	end
	content.los_alpha = alpha
	local source = (marker.data and marker.data.color) or DEFAULT_TEXT_COLOR
	local color = content.los_color
	if not color then
		color = { 255, 255, 255, 255 }
		content.los_color = color
	end
	-- The colour's own alpha is the label opacity setting (labels.lua); the wall fade scales it.
	color[1] = math.floor((source[1] or 255) * alpha + 0.5)
	color[2] = source[2]
	color[3] = source[3]
	color[4] = source[4]
	widget.style.label.text_color = color
end

template.on_enter = function(widget, marker)
	widget.content.los_alpha = 1
	apply(widget, marker)
end

template.update_function = function(_parent, _ui_renderer, widget, marker, _template, dt, _t)
	apply(widget, marker)
	local marker_template = marker.template
	if marker_template then
		marker_template.check_line_of_sight = (marker.data or {}).through_walls == false
	end
	fade(widget, marker, dt)
end

return template
