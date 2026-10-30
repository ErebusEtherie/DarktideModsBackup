
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_autocomplete_popup_component then
	return mod.hud_studio_ide_autocomplete_popup_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Autocomplete = mod:core(mod.hud_studio_ide_autocomplete, "hud/editor/elements/ide/ide_autocomplete")
local IdeRichText = mod:core(mod.hud_studio_ide_rich_text_component, "hud/editor/elements/ide/ide_rich_text")

local Utf8 = mod.dl.utf8
local FONT = TextMetrics.FONT
local FONT_BOLD = mod.dl.fonts.validated("proxima_nova_bold")

local LAYOUT = {
	max_rows = 10, 
	wheel_rows = 1, 
	row_h = 20,
	pad = 6, 
	gap = 4, 
	prefix_w = 16,
	name_min_w = 150, 
	name_max_w = 600,
	type_w = 175, 
	note_h = 22, 
	offset_x = 6, 
	offset_y = 2,
	scrollbar_w = 4,
	hint_h = 19, 
	hint_pad = 4,
	hint_offset_y = 3,
}

---@type table<string, table<string, FieldTextOpts>>
local STYLES = {
	backing = { neutral = { color = { 255, 33, 37, 43 } } },
	outline = { neutral = { color = { 100, 24, 26, 31 } } },

	row = { active = { color = { 255, 44, 49, 58 } }, hover = { color = { 200, 44, 49, 58 } } },

	prefix = { neutral = { font = FONT_BOLD, size = 12 } },
	name = {
		neutral = { color = { 255, 210, 210, 220 }, font = FONT, size = 14 },
		active = { color = { 255, 255, 255, 255 } },
	},
	type = { neutral = { color = { 255, 120, 128, 140 }, font = FONT, size = 12 } },
	note = { neutral = { color = { 255, 160, 166, 176 }, font = FONT, size = 12 } },
	note_backing = { neutral = { color = { 255, 36, 40, 48 } } },
	scrollbar = { neutral = { color = { 255, 90, 96, 108 } } },

	hint_backing = { neutral = { color = { 255, 33, 37, 43 } } },
	hint_outline = { neutral = { color = { 100, 24, 26, 31 } } },
	hint = {
		neutral = { color = { 255, 204, 204, 204 }, font = FONT, size = 10 },
		active = { color = { 255, 97, 175, 239 }, font = FONT_BOLD },
	},
}

---@type table<IdeSuggestionKind, { label: string, color: number[], font: FS_Font, size: number? }>
local KINDS = {
	variable = { label = "(x)", color = { 255, 120, 190, 255 } },
	func = { label = "(f)", color = IdeRichText.colors.RESERVED },
	table = { label = "(t)", color = { 255, 240, 190, 110 } },
	field = { label = "(p)", color = { 255, 130, 210, 170 } },
	keyword = { label = "(k)", color = { 255, 230, 120, 130 } },
	snippet = { label = "(s)", color = { 255, 235, 235, 235 } },
}

local HOT_ID = "ide_autocomplete"
local OWNED_IDS = { [HOT_ID] = true }
local ROW_IDS = {}
for i = 1, LAYOUT.max_rows do
	ROW_IDS[i] = HOT_ID .. "/row/" .. i
	OWNED_IDS[ROW_IDS[i]] = true
end

---@class IdeCompleteState : ScrollView
---@field result IdeSuggestions|nil  nil = closed
---@field hint IdeCallHint|nil       the call the caret is inside
---@field hint_dismissed string|nil  head of the call whose hint Esc closed
---@field index integer              the picked row
---@field scroll number
---@field reveal boolean|nil         scroll the picked row into view
---@field token string|nil           the body's focus token
---@field text string|nil            the buffer `result` was taken from
---@field caret integer|nil          ...and the caret
---@field dismissed_from integer|nil start of the word Esc closed or Tab filled in
---@field asked boolean|nil          Ctrl+Space since the last draw

local Popup = {}

---@return IdeCompleteState
function Popup.new()
	return { index = 1, scroll = 0 }
end

---@param part string
---@param state_name string
---@param key string
---@return any
local function style(part, state_name, key)
	local part_styles = STYLES[part]
	local state_style = part_styles[state_name]
	local value = state_style and state_style[key]
	if value == nil and part_styles.neutral then
		value = part_styles.neutral[key]
	end
	if key == "font" and part == "hint" then
		value = (TextMetrics.code_face(value))
	end
	return value
end

---@param x number
---@param width number
---@return number x, number width
local function fit_screen_x(x, width)
	local screen_w = HudScale.screen()
	width = math.min(width, screen_w)
	return math.max(0, math.min(x, screen_w - width)), width
end

---@param state IdeCompleteState
function Popup.close(state)
	state.result, state.hint, state.hint_dismissed, state.dismissed_from = nil, nil, nil, nil
	state.token, state.text, state.caret, state.asked = nil, nil, nil, nil
end

---@param id any
---@return boolean
function Popup.owns(id)
	return OWNED_IDS[id] == true
end

---@param state IdeCompleteState
---@param item IdeSuggestion
local function accept(state, item)
	local result = state.result
	TextEdit.set_selection(result.from, TextEdit.caret())
	TextEdit.insert(item.insert or item.name)
	if item.caret then
		TextEdit.set_caret(result.from + item.caret)
	end
	state.dismissed_from = result.from
	state.result = nil
end

---@param state IdeCompleteState
---@param key "esc" | "up" | "down" | "tab" | "space"
---@return boolean taken
function Popup.nav(state, key)
	if not TextEdit.is_focused(state.token) then
		return false
	end

	if key == "space" then
		state.asked = true
		return true
	end
	local result = state.result

	if not result and key == "esc" and state.hint then
		state.hint_dismissed = state.hint.head
		state.hint = nil
		return true
	end
	if not result then
		return false
	end
	if key == "up" or key == "down" then
		local step = key == "up" and -1 or 1
		state.index = (state.index - 1 + step) % #result.items + 1
		state.reveal = true
		return true
	end
	if key == "tab" then
		accept(state, result.items[state.index])
		return true
	end

	state.dismissed_from = result.from
	state.result = nil
	return true
end

---@param state IdeCompleteState
---@param token string
---@param model_of fun(model_arg: any): IdeCompleteModel
---@param model_arg any
---@param asked boolean
local function sync(state, token, model_of, model_arg, asked)
	local text, caret = TextEdit.text(), TextEdit.caret()
	if not asked and token == state.token and text == state.text and caret == state.caret then
		return
	end
	if asked then
		state.hint_dismissed, state.dismissed_from = nil, nil
	end

	local typed = token == state.token and state.text ~= nil and text ~= state.text
	state.token, state.text, state.caret = token, text, caret
	local model = model_of(model_arg)

	local hint = Autocomplete.call_hint(text, caret, model)
	local typed_comma = typed and caret > 1 and Utf8.sub(text, caret - 1, caret - 1) == ","
	if not hint or hint.head ~= state.hint_dismissed or typed_comma then
		state.hint_dismissed = nil
	else
		hint = nil
	end
	state.hint = hint
	local result = (typed or asked) and Autocomplete.suggest(text, caret, model, asked) or nil
	if result and result.from == state.dismissed_from then
		result = nil
	else
		state.dismissed_from = nil
	end
	state.result = result
	state.index = 1
	state.scroll = 0
end

local BAND = {}

local function draw_hint_text(d, text, x, y, z, right, state_name)
	if x >= right then
		return x
	end
	local size = style("hint", state_name, "size")
	local font = style("hint", state_name, "font")
	text = TextMetrics.ellipsize(d.ui_renderer, text, right - x, size, font)
	local width = TextMetrics.measure(d.ui_renderer, text, false, size, font)
	d:text_left(text, size, x, y, z, width + LAYOUT.hint_pad, LAYOUT.hint_h, style("hint", state_name, "color"), font)
	return x + width
end

---@param hint IdeCallHint
local function draw_hint(d, hint, caret_x, caret_y, line_h, z)
	local measure, ui_renderer = TextMetrics.measure, d.ui_renderer
	local size, font = style("hint", "neutral", "size"), style("hint", "neutral", "font")

	local width = measure(ui_renderer, hint.head, false, size, font)
		+ measure(ui_renderer, hint.tail, false, size, font)
		+ measure(ui_renderer, ", ", false, size, font) * math.max(0, #hint.params - 1)
	for i = 1, #hint.params do
		local state_name = i == hint.active and "active" or "neutral"
		local param_size, param_font = style("hint", state_name, "size"), style("hint", state_name, "font")
		width = width + measure(ui_renderer, hint.params[i], false, param_size, param_font)
	end
	local x
	x, width = fit_screen_x(caret_x, math.ceil(width) + LAYOUT.hint_pad * 2)
	local right = x + width - LAYOUT.hint_pad
	local y = caret_y - LAYOUT.hint_offset_y - LAYOUT.hint_h
	if y < 0 then
		y = caret_y + line_h + LAYOUT.hint_offset_y
	end
	d:rect_rounded(x, y, z, width, LAYOUT.hint_h, style("hint_backing", "neutral", "color"))
	d:outline(x, y, z + 2, width, LAYOUT.hint_h, style("hint_outline", "neutral", "color"), "round")

	local text_x = draw_hint_text(d, hint.head, x + LAYOUT.hint_pad, y, z + 1, right, "neutral")
	for i = 1, #hint.params do
		if i > 1 then
			text_x = draw_hint_text(d, ", ", text_x, y, z + 1, right, "neutral")
		end
		local state_name = i == hint.active and "active" or "neutral"
		text_x = draw_hint_text(d, hint.params[i], text_x, y, z + 1, right, state_name)
	end
	draw_hint_text(d, hint.tail, text_x, y, z + 1, right, "neutral")
end

---@param d Draw
---@param state IdeCompleteState
---@param body Rect  the body's box
---@param token string|nil  the body's focus token; nil (unfocused) closes both
---@param model_of fun(model_arg: any): IdeCompleteModel
---@param model_arg any
function Popup.draw(d, state, body, token, model_of, model_arg)
	if not token then
		Popup.close(state)
		return
	end
	local asked = state.asked == true
	state.asked = nil
	sync(state, token, model_of, model_arg, asked)
	local ui_renderer = d.ui_renderer
	local caret_x, caret_y, line_h = TextInput.multiline_caret(ui_renderer, body)
	if state.hint then
		draw_hint(d, state.hint, caret_x, caret_y, line_h, C.Z.POPPER)
	end
	local result = state.result
	if not result then
		return
	end

	local items = result.items
	local visible = math.min(#items, LAYOUT.max_rows)
	local max_scroll = Scroll.max(#items, visible)

	if state.reveal then
		state.reveal = nil
		Scroll.reveal(state, state.index - 1, state.index, visible, max_scroll)
	end
	Scroll.wheel(d, state, max_scroll, LAYOUT.wheel_rows)
	local scroll = Scroll.clamp(state, max_scroll)

	local name_size, name_font = style("name", "neutral", "size"), style("name", "neutral", "font")
	local name_w = LAYOUT.name_min_w
	local has_note = false
	for i = 1, #items do
		local item_w = TextMetrics.measure(ui_renderer, items[i].name, false, name_size, name_font)
		name_w = math.max(name_w, math.ceil(item_w))
		has_note = has_note or items[i].note ~= ""
	end
	name_w = math.min(name_w, LAYOUT.name_max_w)

	local pad, gap = LAYOUT.pad, LAYOUT.gap
	local width = pad + LAYOUT.prefix_w + gap + name_w + pad
	if LAYOUT.type_w > 0 then
		width = width + gap + LAYOUT.type_w
	end
	local rows_h = visible * LAYOUT.row_h
	local note_h = (has_note and LAYOUT.note_h) or 0
	local height = rows_h + note_h

	local typed = result.from < state.caret and Utf8.sub(state.text, result.from, state.caret - 1) or ""
	local body_font, body_size = TextMetrics.code_face()
	local typed_w = TextMetrics.measure(ui_renderer, typed, false, body_size, body_font)
	local x
	x, width = fit_screen_x(math.max(body.x, caret_x - typed_w) + LAYOUT.offset_x, width)
	local y = caret_y + line_h + LAYOUT.offset_y
	local _, screen_h = HudScale.screen()
	if y + height > screen_h then
		y = caret_y - LAYOUT.offset_y - height
	end

	local z = C.Z.POPPER
	CursorState.test(d, HOT_ID, x, y, width, height, z)
	Scroll.claim(d, state, x, y, width, rows_h, z)
	d:rect_rounded(x, y, z, width, height, style("backing", "neutral", "color"))
	d:outline(x, y, z + 3, width, height, style("outline", "neutral", "color"), "round")

	local row_h = LAYOUT.row_h
	local pressed_item = nil
	for slot = 1, visible do
		local item = items[scroll + slot]
		local row_y = y + (slot - 1) * row_h
		local state_name = (scroll + slot == state.index) and "active" or "neutral"
		local hovered, _, _, pressed = CursorState.test(d, ROW_IDS[slot], x, row_y, width, row_h, z + 1)
		if pressed then
			pressed_item = item
		end
		if state_name == "active" or hovered then
			d:rect(x, row_y, z + 1, width, row_h, style("row", hovered and "hover" or "active", "color"))
		end

		local band = Band.reset(BAND, x, width, pad, gap)

		local kind = KINDS[item.kind] or KINDS.field
		d:text_center(
			kind.label,
			kind.size or style("prefix", state_name, "size"),
			Band.left(band, LAYOUT.prefix_w),
			row_y,
			z + 2,
			LAYOUT.prefix_w,
			row_h,
			kind.color,
			kind.font or style("prefix", state_name, "font")
		)

		if LAYOUT.type_w > 0 and item.type ~= "" then
			local type_size, type_font = style("type", state_name, "size"), style("type", state_name, "font")
			d:text_right(
				TextMetrics.ellipsize(ui_renderer, item.type, LAYOUT.type_w, type_size, type_font),
				type_size,
				Band.right(band, LAYOUT.type_w),
				row_y,
				z + 2,
				LAYOUT.type_w,
				row_h,
				style("type", state_name, "color"),
				type_font
			)
		end

		local name_x = Band.rest(band)
		local row_name_font = style("name", state_name, "font")
		d:text_left(
			TextMetrics.ellipsize(ui_renderer, item.name, name_w, name_size, row_name_font),
			name_size,
			name_x,
			row_y,
			z + 2,
			name_w,
			row_h,
			style("name", state_name, "color"),
			row_name_font
		)
	end

	if note_h > 0 then
		local note_size, note_font = style("note", "neutral", "size"), style("note", "neutral", "font")
		d:rect(x, y + rows_h, z + 1, width, note_h, style("note_backing", "neutral", "color"))
		d:text_left(
			TextMetrics.ellipsize(ui_renderer, items[state.index].note, width - pad * 2, note_size, note_font),
			note_size,
			x + pad,
			y + rows_h,
			z + 2,
			width - pad * 2,
			note_h,
			style("note", "neutral", "color"),
			note_font
		)
	end

	if max_scroll > 0 then
		Scroll.draw_bar(
			d,
			x + width - LAYOUT.scrollbar_w,
			y + 3,
			LAYOUT.scrollbar_w,
			rows_h - 6,
			z + 1,
			z + 2,
			visible,
			#items,
			scroll,
			max_scroll,
			nil,
			style("scrollbar", "neutral", "color")
		)
	end

	if pressed_item then
		accept(state, pressed_item)
	end
end

mod.hud_studio_ide_autocomplete_popup_component = Popup

return Popup
