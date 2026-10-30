local mod = get_mod("SoloWarrior")
local HudElementBase = require("scripts/ui/hud/elements/hud_element_base")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")

local BAR_WIDTH = 500
local BAR_HEIGHT = 24
local TARGET_WIDTH = 55
local HIT_WINDOW_WIDTH = 82
local MARKER_WIDTH = 8
local SEGMENT_WIDTH = 28
local SEGMENT_GAP = 8
local REQUIRED_SUCCESSES = 5
local MAX_SUCCESSES = 10

local function marker_position(marker)
	return math.floor(marker * (BAR_WIDTH - MARKER_WIDTH))
end

local function target_position(target_start)
	return math.floor(target_start * (BAR_WIDTH - TARGET_WIDTH))
end

local function key_was_pressed(input_service)
	for _, key_info in pairs(input_service and input_service._active_keys_and_axes or {}) do
		local device = key_info.device
		local index = key_info.index
		if device and index then
			local ok, pressed = pcall(function()
				local raw_device = device:raw_device()
				return raw_device and raw_device:pressed(index)
			end)
			if ok and pressed then return true end
		end
	end
	return false
end

local function register_qte_press(qte, input_service, t)
	if not qte or not qte.active or qte.completed then return end
	local input_time = t
	if input_time == nil then
		local time_manager = Managers.time
		input_time = time_manager and time_manager:time("gameplay") or os.clock()
	end
	if qte.last_input_time == input_time or not key_was_pressed(input_service) then return end
	qte.last_input_time = input_time
	-- Input is judged against the last rendered frame: gameplay fixed_update may
	-- advance qte.marker between the frame the player saw and this HUD update.
	local marker_center = (qte.rendered_marker_x or marker_position(qte.marker)) + MARKER_WIDTH * 0.5
	local target_left = qte.rendered_target_x or target_position(qte.target_start)
	local target_center = target_left + TARGET_WIDTH * 0.5
	local hit_window_left = target_center - HIT_WINDOW_WIDTH * 0.5
	local hit_window_right = target_center + HIT_WINDOW_WIDTH * 0.5
	if marker_center >= hit_window_left and marker_center <= hit_window_right then
		local required_successes = math.min(MAX_SUCCESSES, qte.target_successes or REQUIRED_SUCCESSES)
		qte.progress = math.min(qte.progress + 1, required_successes)
		qte.last_result = "hit"
		if qte.progress >= required_successes then qte.completed = true end
	else
		qte.progress = math.max(qte.progress - 1, 0)
		qte.last_result = "miss"
	end
	qte.target_start = math.random()
end

local definitions = {
	scenegraph_definition = {
		screen = UIWorkspaceSettings.screen,
		panel = {
			parent = "screen",
			size = { 620, 150 },
			position = { 0, 100, 10 },
			vertical_alignment = "center",
			horizontal_alignment = "center",
		},
		bar = { parent = "panel", size = { BAR_WIDTH, BAR_HEIGHT }, position = { 60, 56, 2 } },
		target = { parent = "bar", size = { TARGET_WIDTH, BAR_HEIGHT }, position = { 0, 0, 3 } },
		marker = { parent = "bar", size = { MARKER_WIDTH, BAR_HEIGHT + 8 }, position = { 0, -4, 4 } },
		counter = { parent = "panel", size = { 120, 30 }, position = { 250, 92, 2 } },
		segment_1 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 224, 122, 3 } },
		segment_2 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 260, 122, 3 } },
		segment_3 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 296, 122, 3 } },
		segment_4 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 332, 122, 3 } },
		segment_5 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 368, 122, 3 } },
		segment_fill_1 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 224, 122, 4 } },
		segment_fill_2 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 260, 122, 4 } },
		segment_fill_3 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 296, 122, 4 } },
		segment_fill_4 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 332, 122, 4 } },
		segment_fill_5 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 368, 122, 4 } },
		segment_6 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 404, 122, 3 } },
		segment_7 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 440, 122, 3 } },
		segment_8 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 476, 122, 3 } },
		segment_9 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 512, 122, 3 } },
		segment_10 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 548, 122, 3 } },
		segment_fill_6 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 404, 122, 4 } },
		segment_fill_7 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 440, 122, 4 } },
		segment_fill_8 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 476, 122, 4 } },
		segment_fill_9 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 512, 122, 4 } },
		segment_fill_10 = { parent = "panel", size = { SEGMENT_WIDTH, 12 }, position = { 548, 122, 4 } },
	},
	widget_definitions = {
		background = UIWidget.create_definition({
			{ pass_type = "rect", style = { color = { 210, 8, 11, 14 } } },
		}, "panel"),
		bar = UIWidget.create_definition({
			{ pass_type = "rect", style = { color = { 255, 4, 5, 6 } } },
		}, "bar"),
		target = UIWidget.create_definition({
			{ pass_type = "rect", style = { color = { 155, 80, 160, 96 } } },
		}, "target"),
		marker = UIWidget.create_definition({
			{ pass_type = "rect", style = { color = Color.terminal_text_body(255, true) } },
		}, "marker"),
		counter = UIWidget.create_definition({
			{ value_id = "text", style_id = "text", pass_type = "text", value = "0 / 5", style = table.merge_recursive(table.clone(UIFontSettings.header_5), { text_color = Color.terminal_text_body(255, true), text_horizontal_alignment = "center", text_vertical_alignment = "center", offset = { 0, 0, 0 } }) },
		}, "counter"),
		segment_1 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_1"),
		segment_2 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_2"),
		segment_3 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_3"),
		segment_4 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_4"),
		segment_5 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_5"),
		segment_fill_1 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_1"),
		segment_fill_2 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_2"),
		segment_fill_3 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_3"),
		segment_fill_4 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_4"),
		segment_fill_5 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_5"),
		segment_6 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_6"),
		segment_7 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_7"),
		segment_8 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_8"),
		segment_9 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_9"),
		segment_10 = UIWidget.create_definition({ { pass_type = "rect", style = { color = { 170, 40, 44, 42 } } } }, "segment_10"),
		segment_fill_6 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_6"),
		segment_fill_7 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_7"),
		segment_fill_8 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_8"),
		segment_fill_9 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_9"),
		segment_fill_10 = UIWidget.create_definition({ { pass_type = "rect", style = { color = Color.terminal_text_header(255, true) } } }, "segment_fill_10"),
	},
}

local SoloWarriorHoundEscapeHud = class("SoloWarriorHoundEscapeHud", "HudElementBase")

function SoloWarriorHoundEscapeHud:init(parent, draw_layer, start_scale)
	SoloWarriorHoundEscapeHud.super.init(self, parent, draw_layer, start_scale, definitions)
	self._shown = false
	self:_set_visible(false)
end

function SoloWarriorHoundEscapeHud:_set_visible(visible)
	for _, widget in pairs(self._widgets_by_name or {}) do
		widget.content.visible = visible
	end
	self._shown = visible
end

function SoloWarriorHoundEscapeHud:update(dt, t, ui_renderer, render_settings, input_service)
	local qte = mod._hound_escape_qte
	local visible = qte ~= nil and qte.active == true
	if visible then register_qte_press(qte, input_service, t) end
	if visible ~= self._shown then
		self:_set_visible(visible)
	end
	if visible then
		local required_successes = math.min(MAX_SUCCESSES, qte.target_successes or REQUIRED_SUCCESSES)
		local target = self._ui_scenegraph and self._ui_scenegraph.target
		local marker = self._ui_scenegraph and self._ui_scenegraph.marker
		local target_x = target_position(qte.target_start)
		local marker_x = marker_position(qte.marker)
		if target and target.position then target.position[1] = target_x end
		if marker and marker.position then marker.position[1] = marker_x end
		qte.rendered_target_x = target_x
		qte.rendered_marker_x = marker_x
		local counter = self._widgets_by_name and self._widgets_by_name.counter
		if counter and counter.content then counter.content.text = tostring(qte.progress) .. " / " .. tostring(required_successes) end
		local segment_width = required_successes > REQUIRED_SUCCESSES and 18 or SEGMENT_WIDTH
		local segment_gap = required_successes > REQUIRED_SUCCESSES and 5 or SEGMENT_GAP
		local total_width = required_successes * segment_width + (required_successes - 1) * segment_gap
		local start_x = math.floor((620 - total_width) * 0.5)
		for index = 1, MAX_SUCCESSES do
			local base_scenegraph = self._ui_scenegraph and self._ui_scenegraph["segment_" .. index]
			local fill_scenegraph = self._ui_scenegraph and self._ui_scenegraph["segment_fill_" .. index]
			local x = start_x + (index - 1) * (segment_width + segment_gap)
			for _, scenegraph in ipairs({ base_scenegraph, fill_scenegraph }) do
				if scenegraph then
					scenegraph.position[1] = x
					scenegraph.size[1] = segment_width
				end
			end
			local base = self._widgets_by_name and self._widgets_by_name["segment_" .. index]
			if base and base.content then base.content.visible = index <= required_successes end
			local widget = self._widgets_by_name and self._widgets_by_name["segment_fill_" .. index]
			if widget and widget.content then widget.content.visible = index <= required_successes and index <= qte.progress end
		end
		self._update_scenegraph = true
	end
	SoloWarriorHoundEscapeHud.super.update(self, dt, t, ui_renderer, render_settings, input_service)
end

return SoloWarriorHoundEscapeHud
