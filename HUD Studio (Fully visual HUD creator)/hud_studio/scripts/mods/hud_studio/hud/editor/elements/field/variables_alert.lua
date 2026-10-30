
local mod = get_mod("hud_studio")

if mod.hud_studio_variables_alert_component then
	return mod.hud_studio_variables_alert_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Alert = mod:core(mod.hud_studio_alert_component, "hud/editor/elements/alert/alert")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local VariableCard = mod:core(mod.hud_studio_variable_card_component, "hud/editor/elements/field/variable_card")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local rect, set = Singleton.rect, Singleton.set
local floor = math.floor

local TEXT_SIZE = Alert.TEXT_SIZE
local ROW_GAP = 2
local ROW_H = C.PANEL.FIELD_H - 4
local GAP = 4
local DIVIDER_W = 1

local DIVIDER_INSET = 4

local SAMPLE_W = 16
local SAMPLE_H = 2
local SAMPLE_GAP = 5
local BUTTON_W = 56

local DIVIDER_COLOR = { 255, 108, 108, 108 }

local WARNING_TEXT = mod:localize("variable_warning")
local LEGEND_TEXT = mod:localize("variable_winner_legend")

local L = {
	warning = rect(),
	note = rect(),
	divider = rect(),
	sample = rect(),
	legend = rect(),
	copy = rect(),
	paste = rect(),
}
local BAND = {}

---@type ButtonOpts
local BUTTON_OPTS = { styles = Button.styles.form }

local VariablesAlert = {}

VariablesAlert.HEIGHT = Alert.PAD * 2 + ROW_H * 2 + ROW_GAP

---@param d Draw
---@param note string
local function lay_out(d, note, x, y, w)
	local band = Band.reset(BAND, x, w, 0, GAP)
	local note_w = TextMetrics.measure(d.ui_renderer, note, false, TEXT_SIZE)
	set(L.note, Band.left(band, note_w), y, note_w, ROW_H)
	set(L.divider, Band.left(band, DIVIDER_W), y + DIVIDER_INSET, DIVIDER_W, ROW_H - DIVIDER_INSET * 2)
	set(L.sample, Band.left(band, SAMPLE_W, SAMPLE_GAP), y + floor((ROW_H - SAMPLE_H) / 2) + 1, SAMPLE_W, SAMPLE_H)
	set(L.copy, Band.right(band, BUTTON_W), y, BUTTON_W, ROW_H)
	local legend_x, legend_w = Band.rest(band)
	set(L.legend, legend_x, y, legend_w, ROW_H)

	local warning_y = y + ROW_H + ROW_GAP
	band = Band.reset(BAND, x, w, 0, GAP)
	set(L.paste, Band.right(band, BUTTON_W), warning_y, BUTTON_W, ROW_H)
	local warning_x, warning_w = Band.rest(band)
	set(L.warning, warning_x, warning_y, warning_w, ROW_H)
end

---@param d Draw
---@param id string
---@param member FormControl  a button control
---@param box Rect
---@return boolean pressed
local function draw_button(d, id, member, box, z)
	BUTTON_OPTS.disabled = member.disabled
	BUTTON_OPTS.tooltip = member.tooltip
	local _, mousedown = Button.draw(d, id, box.x, box.y, z, box.w, box.h, member.text, BUTTON_OPTS)
	return mousedown and d.left_pressed or false
end

function VariablesAlert.draw(d, ctrl, box, z)
	local content_x, content_y, content_w = Alert.draw(d, box.x, box.y, z, box.w, box.h)
	lay_out(d, ctrl.note, content_x, content_y, content_w)

	local text_z = z + 1
	local color, font = Alert.TEXT_COLOR, Alert.FONT
	local warning, note, divider, sample, legend = L.warning, L.note, L.divider, L.sample, L.legend
	d:text_left(WARNING_TEXT, TEXT_SIZE, warning.x, warning.y, text_z, warning.w, warning.h, color, font)
	d:text_left(ctrl.note, TEXT_SIZE, note.x, note.y, text_z, note.w, note.h, color, font)
	d:rect(divider.x, divider.y, text_z, divider.w, divider.h, DIVIDER_COLOR)
	d:rect(sample.x, sample.y, text_z, sample.w, sample.h, VariableCard.WINNING_COLOR)
	d:text_left(LEGEND_TEXT, TEXT_SIZE, legend.x, legend.y, text_z, legend.w, legend.h, color, font)

	local pressed = nil
	if draw_button(d, "variables_alert/copy", ctrl.copy, L.copy, text_z) then
		pressed = ctrl.copy
	end
	if draw_button(d, "variables_alert/paste", ctrl.paste, L.paste, text_z) then
		pressed = ctrl.paste
	end
	return pressed
end

mod.hud_studio_variables_alert_component = VariablesAlert

return VariablesAlert
