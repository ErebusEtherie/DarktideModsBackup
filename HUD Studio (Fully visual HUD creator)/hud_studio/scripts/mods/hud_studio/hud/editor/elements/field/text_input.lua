
local mod = get_mod("hud_studio")

if mod.hud_studio_text_input_component then
	return mod.hud_studio_text_input_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Caret = mod:core(mod.hud_studio_caret_component, "hud/editor/elements/field/caret")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local Format = mod:core(mod.hud_studio_editor_format, "hud/editor/format")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")

local COLOR = C.COLOR
local PANEL = C.PANEL

local FONT = TextMetrics.FONT
local CONTROL_SIZE = TextMetrics.CONTROL_FONT_SIZE
local EMPTY = {}

local NO_WRAP_W = 100000
local BLANK_SELECTION_W = 5 
local MULTILINE_INSET = 4

local GRAD_MATERIAL = "content/ui/materials/gradients/gradient_horizontal"
local GRAD_W = 40
local GRAD_UV_RIGHT = { { 0, 0 }, { 1, 1 } }
local GRAD_UV_LEFT = { { 1, 0 }, { 0, 1 } }

local AFFIX_PAD = 3
local AFFIX_BG = { 255, 98, 98, 98 }

local PREFIX_UV = mod.dl.uv.clip_left(0.8)
local SUFFIX_UV = mod.dl.uv.clip_right(0.8)

local _magnifying_glass_glyph = ""

---@alias TextInputSearchPlaceholder "search" | "generic"

local PLACEHOLDERS = {
	search = _magnifying_glass_glyph .. " " .. mod:localize("text_input_placeholder_search"),
	generic = mod:localize("text_input_placeholder_generic"),
}

---@class TextInputTextStyles
---@field neutral? FieldTextOpts
---@field hover? FieldTextOpts
---@field active? FieldTextOpts    while focused

---@class TextInputBackingStyles
---@field neutral? FieldBackingOpts
---@field hover? FieldBackingOpts
---@field active? FieldBackingOpts  while focused

---@class TextInputOutlineStyles
---@field neutral? FieldOutlineOpts | boolean  false = no outline
---@field hover? FieldOutlineOpts | boolean
---@field active? FieldOutlineOpts | boolean

---@class TextInputStyles
---@field text? TextInputTextStyles
---@field backing? TextInputBackingStyles
---@field outline? TextInputOutlineStyles

---@alias TextInputFormat fun(text: string): string

---@class TextInputOpts
---@field styles? TextInputStyles
---@field shape? "round" | "square"  the box's; Field.CONTROL_SHAPE by default
---@field id? any  the hover / press id of a control rebuilt every frame (its focus token)
---@field format? TextInputFormat  colours the value via rich-text markup
---@field placeholder? TextInputSearchPlaceholder | string | false
---@field glyph_picker? "always" | "focus"  "focus" = only while typing
---@field max_length? integer  the most characters the box takes
---@field max_paragraphs? integer  multiline: the most paragraphs, a blank line at most between two
---@field count? boolean

local TextInput = {}

---@type { default: TextInputStyles }
TextInput.styles = {
	default = {
		text = { neutral = { color = COLOR.CTRL_TEXT } },
		backing = {
			neutral = { color = COLOR.CTRL_BG },
			hover = { color = COLOR.CTRL_BG_HOVER },
			active = { color = COLOR.CTRL_BG_HOVER },
		},
		outline = { neutral = true },
	},
}

local DEFAULT_STYLES = TextInput.styles.default

---@class TextInputLineStyles
---@field hover? FieldBackingOpts   the row the cursor is on
---@field active? FieldBackingOpts  the caret's row, while focused

---@class TextInputMultilineStyles
---@field backing? TextInputBackingStyles  only `neutral` is read: a plate drawn first
---@field line? TextInputLineStyles

---@class TextInputMultilineOpts
---@field styles? TextInputMultilineStyles
---@field id? any  hit-test the box under this id; without one the box takes no input (its caller tested it)
---@field format? TextInputFormat  run each visual row through it; positioning stays on the raw row
---@field hover_caret? boolean  preview a faint caret where a click would land
---@field window? Rect  the shown part of a scrolled box: rows draw, and presses land, only inside it

---@param styles TextInputMultilineStyles|nil
local function multiline_color(styles, part, state_name)
	local part_styles = styles and styles[part]
	local style = part_styles and part_styles[state_name]
	return style and style.color
end

---@param d Draw
---@param ctrl FormControl
---@param box Rect
---@param focused boolean
---@param z number
---@param opts TextInputMultilineOpts|nil
---@return boolean pressed
---@return boolean hovered
function TextInput.draw_multiline(d, ctrl, box, focused, z, opts)
	opts = opts or EMPTY

	local window = opts.window
	local shown_y, shown_h = box.y, box.h
	if window then
		shown_y = math.max(box.y, window.y)
		shown_h = math.min(box.y + box.h, window.y + window.h) - shown_y
	end
	local hovered, pressed = false, false
	if opts.id and shown_h > 0 then
		hovered, pressed = Field.test(d, ctrl, opts.id, box.x, shown_y, box.w, shown_h, z)
	end
	local styles = opts.styles
	local plate = multiline_color(styles, "backing", "neutral")
	if plate and shown_h > 0 then
		d:rect(box.x, shown_y, z, box.w, shown_h, plate)
	end
	local hover_band = multiline_color(styles, "line", "hover")
	local active_band = multiline_color(styles, "line", "active")
	local format = opts.format

	local ui = d.ui_renderer
	local left = box.x + MULTILINE_INSET
	local top = box.y + PANEL.MULTILINE_PAD
	local lh = PANEL.MULTILINE_LINE_H
	local inner_w = box.w - MULTILINE_INSET * 2

	local font, size = FONT, CONTROL_SIZE
	if ctrl.code then
		font, size = TextMetrics.code_face()
	end

	local rows
	if focused then

		TextEdit.set_wrap(TextMetrics.wrap_width(ui, inner_w))
		rows = TextEdit.visual_rows()
	else
		rows = TextEdit.wrap_text(Format.value(ctrl.get()), TextMetrics.wrap_width(ui, inner_w), not ctrl.code)
	end

	local first_row, last_row = 1, #rows
	if window then
		first_row = math.max(1, math.ceil((window.y - top) / lh) + 1)
		last_row = math.min(#rows, math.floor((window.y + window.h - top) / lh))
	end

	local hover_row
	if
		hovered
		and (hover_band or opts.hover_caret)
		and d.cx
		and d.cy
		and d.cx >= box.x
		and d.cx <= box.x + box.w
		and d.cy >= top
		and d.cy < top + #rows * lh
	then
		local row = math.floor((d.cy - top) / lh) + 1
		if row >= first_row and row <= last_row then
			hover_row = row
			if hover_band then
				d:rect(box.x, top + (hover_row - 1) * lh, z, box.w, lh, hover_band)
			end
		end
	end
	if focused and active_band then
		local active_row = TextEdit.caret_rc()
		if active_row >= first_row and active_row <= last_row then
			d:rect(box.x, top + (active_row - 1) * lh, z, box.w, lh, active_band)
		end
	end

	local empty = (#rows == 1 and rows[1] == "")
	local color = (empty and not focused) and COLOR.CTRL_TEXT_MUTED or COLOR.CTRL_TEXT

	if focused then
		for r = first_row, last_row do
			local slo, shi = TextEdit.selection_on_row(r)
			if slo then
				local ry = top + (r - 1) * lh
				local xlo = TextMetrics.row_col_x(ui, rows[r], slo, size, font)
				local xhi = TextMetrics.row_col_x(ui, rows[r], shi, size, font)
				Caret.selection_rect(d, left + xlo, ry, xhi - xlo, lh, z)
			elseif TextEdit.blank_row_selected(r) then

				Caret.selection_rect(d, left, top + (r - 1) * lh, BLANK_SELECTION_W, lh, z)
			end
		end
	end

	local carry
	if format then
		for r = 1, math.min(first_row - 1, #rows) do
			local _
			_, carry = format(rows[r], carry)
		end
	end
	for r = first_row, last_row do

		local line = rows[r]
		if format then
			line, carry = format(line, carry)
		end
		d:text_left(line, size, left, top + (r - 1) * lh, z + 1, inner_w, CONTROL_SIZE, color, font)
	end

	if hover_row and opts.hover_caret then
		local hover_col = TextMetrics.row_col_at_x(ui, rows[hover_row], left, d.cx, size, font)
		Caret.ghost_bar(
			d,
			left + TextMetrics.row_col_x(ui, rows[hover_row], hover_col, size, font),
			top + (hover_row - 1) * lh,
			lh,
			z + 2
		)
	end

	if focused then
		local cr, cc = TextEdit.caret_rc()
		if cr >= first_row and cr <= last_row then
			Caret.bar(d, left + TextMetrics.row_col_x(ui, rows[cr] or "", cc, size, font), top + (cr - 1) * lh, lh, z + 2)
		end
	end

	return pressed, hovered
end

---@param ui_renderer table
---@param box Rect
---@return number x  the caret bar's x
---@return number y  its row's top
---@return number line_h
function TextInput.multiline_caret(ui_renderer, box)
	local rows = TextEdit.visual_rows()
	local row, col = TextEdit.caret_rc()
	local line_h = PANEL.MULTILINE_LINE_H
	local font, size = FONT, CONTROL_SIZE
	if TextEdit.is_code() then
		font, size = TextMetrics.code_face()
	end
	return box.x + MULTILINE_INSET + TextMetrics.row_col_x(ui_renderer, rows[row] or "", col, size, font),
		box.y + PANEL.MULTILINE_PAD + (row - 1) * line_h,
		line_h
end

---@param affix table  the control's affix record
---@param side "prefix" | "suffix"
---@param text string|nil
---@return number width  0 with no text
local function plate_width(ui_renderer, affix, side, text)
	if not text or text == "" then
		return 0
	end
	if affix[side] ~= text then
		affix[side] = text
		affix[side .. "_w"] = TextMetrics.fit_width(ui_renderer, text) + AFFIX_PAD * 2
	end
	return affix[side .. "_w"]
end

---@param d Draw
---@param color number[]|nil  the control's own plate colour; nil = the default
---@param uv uv|nil  nil = a square plate
local function draw_plate(d, text, x, y, z, w, h, color, uv)
	color = color or AFFIX_BG
	if uv and Field.controls_round() then
		d:rect_rounded(x, y, z, w, h, color, uv)
	else
		d:rect(x, y, z, w, h, color)
	end
	d:text_center(text, CONTROL_SIZE, x, y, z + 4, w, h, COLOR.CTRL_TEXT_MUTED, FONT)
end

TextInput.AFFIX_BG = AFFIX_BG

---@param d Draw
---@param ctrl FormControl
---@param box Rect
---@param z number  the backing's layer
---@param square boolean|nil
---@return Rect input
function TextInput.affixes(d, ctrl, box, z, square)
	local prefix, suffix = ctrl.prefix, ctrl.suffix
	if not (prefix or suffix) then
		return box
	end

	local affix = ctrl.affix
	if not affix then
		affix = { rect = {} }
		ctrl.affix = affix
	end
	local prefix_w = plate_width(d.ui_renderer, affix, "prefix", prefix)
	local suffix_w = plate_width(d.ui_renderer, affix, "suffix", suffix)
	if prefix_w > 0 then
		draw_plate(d, prefix, box.x, box.y, z + 1, prefix_w, box.h, ctrl.prefix_color, not square and PREFIX_UV or nil)
	end
	if suffix_w > 0 then
		local suffix_uv = not square and SUFFIX_UV or nil
		draw_plate(d, suffix, box.x + box.w - suffix_w, box.y, z + 1, suffix_w, box.h, ctrl.suffix_color, suffix_uv)
	end
	local rect = affix.rect
	rect.x, rect.y, rect.w, rect.h = box.x + prefix_w, box.y, box.w - prefix_w - suffix_w, box.h
	return rect
end

---@param d Draw
---@param ctrl FormControl  also the hover / press id
---@param box Rect
---@param focused boolean
---@param z number
---@param opts TextInputOpts|nil
---@return boolean pressed
---@return boolean hovered
---@return Rect input  the box between the control's prefix / suffix: what a press places its caret in
function TextInput.draw(d, ctrl, box, focused, z, opts)
	opts = opts or EMPTY
	local hovered, pressed = Field.test(d, ctrl, opts.id or ctrl, box.x, box.y, box.w, box.h, z)

	local styles = opts.styles
	---@type TextInputStateName
	local state_name = focused and "active" or (hovered and "hover") or "neutral"
	local bg = Field.style(styles, DEFAULT_STYLES, "backing", state_name, "color")

	local outline = Field.style_part(styles, DEFAULT_STYLES, "outline", state_name)
	z = Field.box(d, box.x, box.y, z, box.w, box.h, bg, outline, opts.shape)

	if ctrl.multiline then
		TextInput.draw_multiline(d, ctrl, box, focused, z, { format = opts.format })
		return pressed, hovered, box
	end

	box = TextInput.affixes(d, ctrl, box, z)

	local text = focused and TextEdit.text() or Format.value(ctrl.get())
	local color = Field.style(styles, DEFAULT_STYLES, "text", state_name, "color")

	local left = box.x + 4
	local inner_w = box.w - 8
	local scroll_x = 0
	if focused then

		local ui = d.ui_renderer
		local caret_px = TextMetrics.measure(ui, TextEdit.text_before_caret())
		scroll_x = TextEdit.scroll_x()
		if caret_px < scroll_x then
			scroll_x = caret_px
		elseif caret_px > scroll_x + inner_w then
			scroll_x = caret_px - inner_w
		end
		local max_scroll = TextMetrics.measure(ui, text) - inner_w
		if max_scroll < 0 then
			max_scroll = 0
		end
		if scroll_x > max_scroll then
			scroll_x = max_scroll
		end
		if scroll_x < 0 then
			scroll_x = 0
		end
		TextEdit.set_scroll_x(scroll_x)
		Caret.selection_and_caret(d, box, left - scroll_x, z)
	end

	local slice, dx, clipped_left, clipped_right = TextMetrics.visible_window(d.ui_renderer, text, scroll_x, inner_w)
	local drawn = (opts.format and slice ~= "") and opts.format(slice) or slice

	if opts.placeholder ~= false and (not drawn or drawn == "") then

		local preset = PLACEHOLDERS[opts.placeholder or "generic"]
		d:text_left(
			TextMetrics.ellipsize(d.ui_renderer, preset or opts.placeholder, inner_w - 2),
			preset and CONTROL_SIZE or CONTROL_SIZE - 1,
			left + dx - scroll_x + 2,
			box.y,
			z + 1,
			NO_WRAP_W,
			box.h,
			COLOR.CTRL_TEXT_PLACEHOLDER,
			FONT
		)
	end

	d:text_left(drawn, CONTROL_SIZE, left + dx - scroll_x, box.y, z + 1, NO_WRAP_W, box.h, color, FONT)

	if MaterialDeps.ready_to_draw(GRAD_MATERIAL) then
		if clipped_left then
			d:texture(GRAD_MATERIAL, box.x, box.y, z + 3, GRAD_W, box.h, bg, GRAD_UV_LEFT)
		end
		if clipped_right then
			d:texture(GRAD_MATERIAL, box.x + box.w - GRAD_W, box.y, z + 3, GRAD_W, box.h, bg, GRAD_UV_RIGHT)
		end
	end

	return pressed, hovered, box
end

---@param ctrl FormControl
---@return string
function TextInput.count_hint(ctrl)
	local length = TextEdit.is_focused(ctrl.token) and TextEdit.length()
		or mod.dl.utf8.length(tostring(ctrl.get() or ""))
	return string.format("[%d/%d]", length, ctrl.input_opts.max_length)
end

---@param ctrl FormControl
---@param edit fun(ctrl: FormControl, value: any)  the host's undoable, saved write
function TextInput.focus(ctrl, edit)
	if TextEdit.is_focused(ctrl.token) then
		return
	end
	TextEdit.commit()

	local input_opts = ctrl.input_opts
	local max_length = input_opts and input_opts.max_length
	local opts = (ctrl.multiline or max_length)
			and {
				multiline = ctrl.multiline or nil,
				code = ctrl.code or nil,
				max_length = max_length,
				max_paragraphs = input_opts and input_opts.max_paragraphs,
			}
		or nil

	if ctrl.plain then
		TextEdit.focus(ctrl.token, tostring(ctrl.get() or ""), ctrl.set, opts)
		return
	end
	TextEdit.focus(ctrl.token, tostring(ctrl.get() or ""), function(text)
		edit(ctrl, text)
	end, opts)
end

---@param box Rect
---@return integer row
---@return integer col
function TextInput.multiline_rc_at(ui_renderer, box, cx, cy)
	local font, size = FONT, CONTROL_SIZE
	if TextEdit.is_code() then
		font, size = TextMetrics.code_face()
	end
	return TextMetrics.multiline_rc_at(
		ui_renderer,
		box.x + 4,
		box.y + PANEL.MULTILINE_PAD,
		PANEL.MULTILINE_LINE_H,
		cx,
		cy,
		size,
		font
	)
end

local DOUBLE_CLICK_TIME = 0.35
local DOUBLE_CLICK_DIST = 6

local last_click_token, last_click_time, last_click_x, last_click_y = nil, -math.huge, 0, 0
local click_count = 0

---@param now number
---@return integer clicks  1, 2 (double) or 3 (triple); a fourth press starts over at 1
function TextInput.note_click(token, cx, cy, now)
	local chained = last_click_token == token
		and (now - last_click_time) <= DOUBLE_CLICK_TIME
		and math.abs(cx - last_click_x) <= DOUBLE_CLICK_DIST
		and math.abs(cy - last_click_y) <= DOUBLE_CLICK_DIST
	click_count = chained and click_count % 3 + 1 or 1
	last_click_token, last_click_time, last_click_x, last_click_y = token, now, cx, cy
	return click_count
end

---@param ui_renderer table|nil  nil before the first draw
---@param ctrl FormControl
---@param box Rect
---@param now number
---@return boolean armed  whether a drag-select should follow
---@return table|nil word  the double-clicked run { lo, hi }, or the triple-clicked line (`line` set)
function TextInput.place_caret(ui_renderer, ctrl, box, cx, cy, now)
	local clicks = TextInput.note_click(ctrl.token, cx, cy, now)

	if ctrl.multiline then

		if ui_renderer then
			TextEdit.set_wrap(TextMetrics.wrap_width(ui_renderer, box.w - 8))
		end
		local row, col = TextInput.multiline_rc_at(ui_renderer, box, cx, cy)
		TextEdit.set_caret_rc(row, col, TextEdit.shift_down())
	elseif ui_renderer then

		local left_x = box.x + 4 - TextEdit.scroll_x()
		TextEdit.set_caret(TextMetrics.caret_index_at_x(ui_renderer, left_x, cx), TextEdit.shift_down())
	end

	if clicks == 1 then
		return true, nil
	end
	local line = clicks == 3
	local lo, hi
	if line then
		lo, hi = TextEdit.line_range_at()
	else
		lo, hi = TextEdit.word_range_at()
	end
	if not lo then
		return false, nil 
	end
	TextEdit.set_selection(lo, hi)

	return true, { lo = lo, hi = hi, line = line }
end

---@param edit fun(ctrl: FormControl, value: any)
---@return boolean armed
---@return table|nil word
function TextInput.press(ui_renderer, ctrl, box, cx, cy, now, edit)
	TextInput.focus(ctrl, edit)
	return TextInput.place_caret(ui_renderer, ctrl, box, cx, cy, now)
end

---@param word table|nil  the drag's anchor run { lo, hi, line }
---@param index integer
function TextInput.extend_selection(word, index)
	if not word then
		TextEdit.set_caret(index, true)
		return
	end
	local range_at = word.line and TextEdit.line_range_at or TextEdit.word_range_at
	local lo, hi = range_at(index)
	if not lo then
		return
	end
	if lo >= word.hi then
		TextEdit.set_selection(word.lo, hi)
	elseif hi <= word.lo then
		TextEdit.set_selection(word.hi, lo)
	else
		TextEdit.set_selection(word.lo, word.hi)
	end
end

mod.hud_studio_text_input_component = TextInput

return TextInput
