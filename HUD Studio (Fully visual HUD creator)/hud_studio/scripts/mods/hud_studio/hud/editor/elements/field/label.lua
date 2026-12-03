
local mod = get_mod("hud_studio")

if mod.hud_studio_label_component then
	return mod.hud_studio_label_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local PAD = C.PANEL.PAD
local NOTE_LINE_H = C.PANEL.NOTE_LINE_H
local SECTION_FONT = mod.dl.fonts.validated("proxima_nova_bold")
local FONT = mod.dl.fonts.validated("proxima_nova_medium")

local COLOR = {
	TITLE_BAR = { 255, 66, 66, 66 }, 
	GRADIENT_TOP = { 20, 255, 255, 255 },
	GRADIENT_BOTTOM = { 40, 0, 0, 0 },
	FIELD_LABEL = { 255, 255, 255, 255 },

	FIELD_HINT = { 255, 170, 170, 170 },
	NOTE_TEXT = { 255, 190, 190, 190 },
	CTRL_TEXT = { 255, 255, 255, 255 },
	CTRL_TEXT_MUTED = C.COLOR.CTRL_TEXT_MUTED,
	SECTION_BG_HOVER = { 255, 56, 56, 56 },
	SECTION_BG = { 255, 66, 66, 66 },
	SECTION_TEXT = { 255, 230, 230, 242 },
	SECTION_CARET_INERT = { 70, 230, 230, 242 }, 
}

local FIELD_SIZE = 12 
local CONTROL_SIZE = 14 
local NOTE_SIZE = 13 
local GROUP_SIZE = 12

local SIDE_LABEL_SIZE = 13
local SECTION_SIZE = 12 
local SECTION_ICON_SLOT_W = 16 
local SECTION_ICON_LEAD = 5 
local SECTION_ICON_GAP = 2

local Label = {}

function Label.field(d, rect, text, z, hint, right_aligned)
	if text then
		local draw_text = right_aligned and d.text_right or d.text_left
		draw_text(d, text, FIELD_SIZE, rect.x, rect.y + 1, z, rect.w, FIELD_SIZE, COLOR.FIELD_LABEL, FONT)
	end
	if hint then
		d:text_right(hint, FIELD_SIZE, rect.x, rect.y + 1, z, rect.w, FIELD_SIZE, COLOR.FIELD_HINT, FONT)
	end
end

function Label.readonly(d, cr, text, z)
	d:text_left(text, CONTROL_SIZE, cr.x, cr.y, z, cr.w, cr.h, COLOR.CTRL_TEXT_MUTED, FONT)
end

local ERROR_PREFIX = "( ! ) "
local ERROR_STYLE = { color = Color.ui_hud_red_light(255, true) }

function Label.note_text(ctrl)
	local text, error = ctrl.value()
	text = text or ""
	if error then
		return ERROR_PREFIX .. text, true
	end
	return text, false
end

local function error_line(line, i)
	if i == 1 then
		return mod.dl.loc_helpers.important(line:sub(#ERROR_PREFIX + 1))
	end
	return mod.dl.str.rich_text(line, ERROR_STYLE)
end

function Label.note(d, cr, text, z, lines, help, error)
	local size = help and C.PANEL.HELP_NOTE_SIZE or NOTE_SIZE
	if not lines then
		d:text_left(error and error_line(text, 1) or text, size, cr.x, cr.y, z, cr.w, size, COLOR.NOTE_TEXT, FONT)
		return
	end
	local line_h = help and C.PANEL.HELP_NOTE_LINE_H or NOTE_LINE_H
	for i = 1, #lines do
		local line_y = cr.y + (i - 1) * line_h
		local line = error and error_line(lines[i], i) or lines[i]
		d:text_left(line, size, cr.x, line_y, z, cr.w, line_h, COLOR.NOTE_TEXT, FONT)
	end
end

function Label.group(d, x, y, w, text, z, box_h, right)
	if not box_h then
		d:text_left(text, GROUP_SIZE, x, y, z, w, GROUP_SIZE, COLOR.CTRL_TEXT, FONT)
		return
	end

	local text_y = y + math.floor((box_h - SIDE_LABEL_SIZE) * 0.5)
	local draw_text = right and d.text_right_fit or d.text_left_fit
	draw_text(d, text, SIDE_LABEL_SIZE, x, text_y, z, w, SIDE_LABEL_SIZE, C.COLOR.CTRL_TEXT, FONT, nil, 0)
end

function Label.section_header(d, it, hovered, z)
	d:rect(it.x, it.y, z, it.w, it.h, hovered and COLOR.SECTION_BG_HOVER or COLOR.SECTION_BG)

	d:caret(it.x, it.y, z + 5, it.open, it.inert and COLOR.SECTION_CARET_INERT or COLOR.SECTION_TEXT)

	local title_x = it.x + PAD + 14
	if it.icon then
		title_x = title_x + SECTION_ICON_LEAD
		it.icon(d, title_x, it.y, z + 1, SECTION_ICON_SLOT_W, it.h, COLOR.SECTION_TEXT, nil, "left")
		title_x = title_x + SECTION_ICON_SLOT_W + SECTION_ICON_GAP
	end
	d:text_left(
		it.title,
		SECTION_SIZE,
		title_x,
		it.y,
		z + 1,
		it.x + it.w - PAD - 2 - title_x,
		it.h,
		COLOR.SECTION_TEXT,
		SECTION_FONT
	)
end

mod.hud_studio_label_component = Label

return Label
