
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_panel_component then
	return mod.hud_studio_ide_panel_component
end

local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local IdeRichText = mod:core(mod.hud_studio_ide_rich_text_component, "hud/editor/elements/ide/ide_rich_text")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")

local SIG_FONT_SIZE = 14 
local SCROLLBAR_W = 10

local COLOR = {
	FLUFF_TEXT = { 100, 255, 255, 255 },
	SIG_TEXT = { 255, 130, 175, 140 },
	LINE_HOVER = { 40, 130, 150, 190 }, 
	LINE_ACTIVE = { 70, 120, 140, 180 }, 
	ERROR_TEXT = { 255, 235, 70, 60 }, 
	ERROR_LINE = { 70, 235, 70, 60 }, 
	WARNING_TEXT = { 255, 235, 180, 70 }, 
	SCROLL_THUMB = { 255, 55, 60, 71 },
	PANEL_HEADER = { 255, 36, 40, 48 },
	BLANK_ICON = { 69, 0, 0, 0 },
	TRANSPARENT = { 0, 0, 0, 0 },
}

local HEADER_CLOSE = {}
local HEADER_OPTS = {
	close = HEADER_CLOSE,
	color = COLOR.PANEL_HEADER,
	color_active = COLOR.PANEL_HEADER,
	title_right = mod:localize("ide_end_warning"),
	title_right_size = 12,
	title_right_color = COLOR.FLUFF_TEXT,
}

---@type TextInputMultilineOpts
local BODY_OPTS = {
	styles = {
		backing = { neutral = { color = C.COLOR.IDE_BG } },
		line = { hover = { color = COLOR.LINE_HOVER }, active = { color = COLOR.LINE_ACTIVE } },
	},
	format = IdeRichText.format_string,
	hover_caret = true,
}

local IdePanel = {}

---@class IdePanelCtx
---@field ctrl table|nil            the body control; nil draws an empty plate
---@field focused boolean
---@field setup_ctrl table|nil      a workspace function's one-time box
---@field setup_focused boolean
---@field on_close_panel fun()

---@param window Rect
local function inside(window, y, h)
	return y >= window.y and y + h <= window.y + window.h
end

---@param window Rect
---@return number y, number h
local function cut(window, y, h)
	local top = math.max(y, window.y)
	return top, math.min(y + h, window.y + window.h) - top
end

---@param box Rect
---@param window Rect
local function code_line(d, text, box, z, window)
	if inside(window, box.y, box.h) then
		local font, size = TextMetrics.code_face(nil, SIG_FONT_SIZE)
		d:text_left(IdeRichText.format_string(text), size, box.x, box.y, z, box.w, box.h, COLOR.SIG_TEXT, font)
	end
end

---@param line_rows integer[]|nil
---@param box Rect
---@param gutter Rect
---@param error_rows { first: integer, count: integer }|nil
---@param window Rect
local function line_numbers(d, line_rows, box, gutter, error_rows, window, z)
	if not line_rows then
		return
	end
	local rows_top = box.y + C.PANEL.MULTILINE_PAD
	local row_h = C.PANEL.MULTILINE_LINE_H
	local number_font, number_size = TextMetrics.code_face()
	for line = 1, #line_rows do
		local row = line_rows[line]
		local row_y = rows_top + (row - 1) * row_h
		if inside(window, row_y, row_h) then
			d:text_right(
				tostring(line),
				number_size,
				gutter.x,
				row_y,
				z,
				gutter.w,
				TextMetrics.CONTROL_FONT_SIZE,
				(error_rows and row == error_rows.first) and COLOR.ERROR_TEXT or COLOR.FLUFF_TEXT,
				number_font
			)
		end
	end
end

---@param box Rect
---@param error_rows { first: integer, count: integer }|nil
---@param window Rect
local function error_wash(d, box, error_rows, window, z)
	if not error_rows then
		return
	end
	local row_h = C.PANEL.MULTILINE_LINE_H
	local wash_y, wash_h =
		cut(window, box.y + C.PANEL.MULTILINE_PAD + (error_rows.first - 1) * row_h, error_rows.count * row_h)
	if wash_h > 0 then
		d:rect(box.x, wash_y, z, box.w, wash_h, COLOR.ERROR_LINE)
	end
end

local HEADER_ID = "ide_function_header"

---@param d Draw
---@param panel table
---@param z number
---@param lay IdeLayoutRects
---@param dragging boolean
---@param ctx IdePanelCtx
---@return boolean body_pressed    the body, or the scaffold around it, was pressed
---@return boolean scaffold_pressed  ...and it was the scaffold
---@return boolean setup_pressed   a function's one-time box was pressed
---@return boolean header_pressed  ...or its generated header (edit the signature)
function IdePanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z, { color = C.COLOR.IDE_BG })

	if lay.empty then
		d:text_center(
			"",
			240,
			lay.blank.x,
			lay.blank.y,
			z + 10,
			lay.blank.w,
			lay.blank.h,
			COLOR.BLANK_ICON,
			nil,
			false
		)

		HEADER_OPTS.title_right = lay.title_text
		HEADER_CLOSE.on_close_panel = ctx.on_close_panel
		PanelHeader.draw(d, panel, z, dragging, HEADER_OPTS)
		return false, false, false, false
	end

	local body_z = z + 1
	local text_z = body_z + 1
	local body = lay.body
	local window = lay.window

	Scroll.claim(d, lay.view, window.x, window.y, window.w, window.h, z)
	if lay.max_scroll > 0 then
		Scroll.draw_bar(
			d,
			window.x + window.w - SCROLLBAR_W,
			window.y,
			SCROLLBAR_W,
			window.h,
			body_z,
			body_z + 1,
			lay.line_count - lay.max_scroll,
			lay.line_count,
			lay.scroll,
			lay.max_scroll,
			nil,
			COLOR.SCROLL_THUMB,
			COLOR.TRANSPARENT
		)
	end

	local err = lay.error
	if err then
		local strip = err.strip
		d:rect(strip.x, strip.y, text_z, strip.w, strip.h, C.COLOR.IDE_BG)
		local err_font, err_size = TextMetrics.code_face(nil, SIG_FONT_SIZE)
		local err_color = err.warning and COLOR.WARNING_TEXT or COLOR.ERROR_TEXT
		d:text_left(err.lines[1], err_size, err.x, err.y, text_z + 1, err.w, err.h, err_color, err_font)
	end

	local setup = lay.setup
	local setup_pressed, header_pressed = false, false
	if setup then
		code_line(d, setup.head_text, setup.head, text_z, window)
		for i = 1, #setup.notes do
			code_line(d, setup.note_texts[i], setup.notes[i], text_z, window)
		end
		if ctx.setup_ctrl then
			local setup_opts = BODY_OPTS
			setup_opts.id = ctx.setup_ctrl.token
			setup_opts.window = window
			setup_pressed =
				TextInput.draw_multiline(d, ctx.setup_ctrl, setup.body, ctx.setup_focused, body_z, setup_opts)
		end
		line_numbers(d, setup.line_rows, setup.body, setup.gutter, setup.error_rows, window, text_z)
		error_wash(d, setup.body, setup.error_rows, window, body_z + 3)
		local header = setup.header
		local header_y, header_h = cut(window, header.y, header.h)
		if header_h > 0 then
			local hovered, _, _, pressed =
				CursorState.test(d, HEADER_ID, header.x, header_y, header.w, header_h, body_z + 1)
			if hovered then
				d:rect(header.x, header_y, body_z, header.w, header_h, COLOR.LINE_HOVER)
			end
			header_pressed = pressed
		end
	end

	code_line(d, lay.sig_text, lay.sig, text_z, window)
	code_line(d, lay.declare_text, lay.declare, text_z, window)

	local body_pressed, scaffold_pressed = false, false
	if ctx.ctrl then

		local body_opts = BODY_OPTS
		body_opts.id = ctx.ctrl.token
		body_opts.window = window
		body_pressed = TextInput.draw_multiline(d, ctx.ctrl, body, ctx.focused, body_z, body_opts)

		if not body_pressed and not setup_pressed and not header_pressed then
			local around = lay.scaffold
			local around_y, around_h = cut(window, around.y, around.h)
			_, scaffold_pressed =
				Field.test(d, ctx.ctrl, ctx.ctrl.token, around.x, around_y, around.w, around_h, body_z)
			body_pressed = scaffold_pressed
		end
	else
		local plate_y, plate_h = cut(window, body.y, body.h)
		if plate_h > 0 then
			d:rect(body.x, plate_y, body_z, body.w, plate_h, C.COLOR.IDE_BG)
		end
	end

	line_numbers(d, lay.line_rows, body, lay.gutter, lay.error_rows, window, text_z)
	error_wash(d, body, lay.error_rows, window, body_z + 3)

	code_line(d, lay.ret_text, lay.ret, text_z, window)
	code_line(d, "end", lay.end_line, text_z, window)

	HEADER_OPTS.title_right = lay.title_text
	HEADER_CLOSE.on_close_panel = ctx.on_close_panel
	PanelHeader.draw(d, panel, z, dragging, HEADER_OPTS)

	return body_pressed, scaffold_pressed, setup_pressed, header_pressed
end

mod.hud_studio_ide_panel_component = IdePanel

return IdePanel
