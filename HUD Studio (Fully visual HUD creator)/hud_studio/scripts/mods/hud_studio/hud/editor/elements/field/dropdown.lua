
local mod = get_mod("hud_studio")

if mod.hud_studio_dropdown_component then
	return mod.hud_studio_dropdown_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Format = mod:core(mod.hud_studio_editor_format, "hud/editor/format")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local DropdownGrid = mod:core(mod.hud_studio_dropdown_grid_component, "hud/editor/elements/field/dropdown_grid")

local COLOR = C.COLOR
local DROPDOWN_COLOR = {
	DROPDOWN_OPTION_HOVER = { 255, 51, 51, 51 },
	DROPDOWN_OPTION_SELECTED = { 255, 90, 90, 90 }, 
	DROPDOWN_OPTION_HOVER_SELECTED = { 255, 100, 100, 100 }, 
	DROPDOWN_SECTION_TEXT = { 220, 10, 10, 10 }, 
	DROPDOWN_FOLDED_TEXT = { 130, 230, 230, 242 }, 
}
local PANEL = C.PANEL
local FONT = mod.dl.fonts.validated("proxima_nova_medium")
local FONT_SECTION = mod.dl.fonts.validated("proxima_nova_bold")
local CONTROL_SIZE = 13
local OPTION_H = 23

local SECOND_LINE_H = 16
local MAX_VISIBLE = 20
local TEXT_PAD = 6

local TRIGGER_FIT_PAD = 6
local CHILD_INDENT = 20 
local TREE_TRUNK_X = CHILD_INDENT / 2 - 2
local SCROLLBAR_W = 3 
local TREE_COLOR = C.COLOR.TREE_LINE 
local TREE_COLOR_SELECTED = { 255, 60, 60, 60 } 
local CARET_CELL = 18 
local POPUP_MAX_W = 400 
local RELEASE_PICK_DELAY = 0.2 
local SEARCH_H = 26 
local SEARCH_PAD = 3 
local THUMB_PAD = 3 
local CARET_RIGHT_GLYPH = mod.dl.icons.icons.caret_right
local FOLDED_TEXT_GAP = 8 
local ALIGN_TREES = true

local OVERFLOW_MIN_VISIBLE = 8

local MIN_QUALITY = 0.5
local SUBSTRING_SCORE = 0.2
local WORDS_SCORE = 0.1

local GROUP_PREVIEW = 5

local design_screen = HudScale.screen
local prettify = mod.dl.str.prettify
local Fuzzy = mod.dl.fuzzy

local _fonts = mod.dl.fonts.reg
local _font_labels = {}
for key, value in pairs(_fonts) do
	_font_labels[key] = prettify(value)
end

---@return string
local function option_label(option)
	return option.font == true and _font_labels[option.text] or option.text
end

---@param display string|nil
---@return boolean
local function is_two_lines(display)
	return display ~= nil and display:find("\n", 1, true) ~= nil
end

local NO_OPTS = {}

---@type TextInputOpts
local SEARCH_PLACEHOLDER = mod:localize("search_placeholder")
local SEARCH_INPUT_OPTS = { placeholder = SEARCH_PLACEHOLDER }

local SEARCH_BG = { 255, 40, 40, 40 }

---@class DropdownTextStyles
---@field neutral? FieldTextOpts
---@field hover? FieldTextOpts
---@field active? FieldTextOpts

---@class DropdownBackingStyles
---@field neutral? FieldBackingOpts
---@field hover? FieldBackingOpts
---@field active? FieldBackingOpts

---@class DropdownOutlineStyles
---@field neutral? FieldOutlineOpts | boolean
---@field hover? FieldOutlineOpts | boolean
---@field active? FieldOutlineOpts | boolean

---@class DropdownStyles
---@field text? DropdownTextStyles
---@field backing? DropdownBackingStyles
---@field outline? DropdownOutlineStyles
---@field arrow? DropdownBackingStyles
---@field popup? DropdownBackingStyles  the open card: neutral = its backing, hover = the hovered row, active = the selected row, outline = its border (absent: the editor's outline grey)
---@field search? TextInputStyles      the card's search box

---@class DropdownPopupRect : Rect
---@field window_h number  the rows' visible height
---@field oh number        one uniform row's height
---@field visible integer  how many rows show at once
---@field cap integer      the most rows the window can show (see popup_rect)
---@field rows_y number    the rows' top, relative to the card (below a search strip)
---@field search_y number  the search strip's top, relative to the card

---@class DropdownSearch
---@field ctrl FormControl
---@field focused boolean
---@field placeholder? string  the current value's text, shown while the box is empty

---@class DropdownParts
---@field box Rect
---@field arrow Rect

---@class DropdownGridPopupStyles
---@field styles? DropdownGridStyles
---@field selected_styles? DropdownGridStyles
---@field card_styles? DropdownGridCardStyles

---@class DropdownOpts
---@field styles? DropdownStyles
---@field grid? DropdownGridPopupStyles  a grid dropdown's card; its `card_styles.outline` edges the trigger's thumbnail too
---@field id? any  the hover / press id for a control record rebuilt every frame

local Dropdown = {}

Dropdown.SEARCH_H = SEARCH_H
Dropdown.OPTION_H = OPTION_H

function Dropdown.options(ctrl)
	local o = ctrl.options
	if type(o) == "function" then
		return o() or {}
	end
	return o or {}
end

function Dropdown.selected_text(ctrl)
	local current = ctrl.get()
	local options = Dropdown.options(ctrl)
	local group_text 
	for i = 1, #options do
		local option = options[i]
		if Dropdown.is_group(option) then
			group_text = tostring(option.text)
		elseif Dropdown.is_selectable(option) and option.value == current then
			if option.selected then
				return option.selected, option
			elseif option.child and group_text then
				return group_text .. "  " .. tostring(option.text), option
			end
			return option.text, option
		end
	end
	if current == nil then
		return ""
	end
	return Format.value(current)
end

function Dropdown.selected_label(ctrl)
	local text, option = Dropdown.selected_text(ctrl)
	if option and option.font then
		if option.font == true then
			return option_label(option), _fonts[option.text]
		end
		return text, option.font
	end
	return text, nil
end

---@type { default: DropdownStyles }
Dropdown.styles = {
	default = {
		text = { neutral = { color = COLOR.CTRL_TEXT, size = CONTROL_SIZE, font = FONT } },
		backing = {
			neutral = { color = COLOR.CTRL_BG },
			hover = { color = COLOR.CTRL_BG_HOVER },
			active = { color = COLOR.CTRL_BG_HOVER },
		},
		outline = { neutral = true },
		arrow = { neutral = { color = COLOR.STEP_BG } },

		popup = {
			neutral = { color = { 255, 65, 65, 65 } },
			hover = { color = DROPDOWN_COLOR.DROPDOWN_OPTION_HOVER },
			active = { color = DROPDOWN_COLOR.DROPDOWN_OPTION_SELECTED },
			hover_active = { color = DROPDOWN_COLOR.DROPDOWN_OPTION_HOVER_SELECTED },
		},

		search = {
			backing = {
				neutral = { color = SEARCH_BG },
				hover = { color = SEARCH_BG },
				active = { color = SEARCH_BG },
			},
		},
	},
}

local DEFAULT_STYLES = Dropdown.styles.default

function Dropdown.parts(x, y, w, h)
	local aw = PANEL.STEP_W
	return {
		box = { x = x, y = y, w = w, h = h },
		arrow = { x = x + w - aw, y = y, w = aw, h = h },
	}
end

function Dropdown.popup_rect(box, count, max_count, heights, search, align, w)
	local _, screen_h = design_screen()
	local cap = math.min(max_count or count, MAX_VISIBLE)
	if not align then

		local rows_top = search and box.y + (box.h - SEARCH_H) / 2 + SEARCH_H or box.y + box.h
		local room = math.floor((screen_h - rows_top) / OPTION_H)
		if room < cap and room >= OVERFLOW_MIN_VISIBLE then
			cap = room
		end
	end
	local visible = math.min(count, cap)
	w = w or box.w
	local window_h = visible * OPTION_H
	if heights then

		local sum = 0
		for i = 1, count do
			sum = sum + (heights[i] or OPTION_H)
		end
		window_h = math.min(sum, cap * OPTION_H)
	end
	local rows_y = search and SEARCH_H or 0
	local search_y = 0
	local h = window_h + rows_y
	local max_h = cap * OPTION_H + rows_y 
	local x, y = Dropdown.place(box, w, max_h)
	local screen_w = design_screen()
	if search then

		x = math.max(0, math.min(box.x - SEARCH_PAD, screen_w - w))
		y = box.y + (box.h - SEARCH_H) / 2
		if y + max_h > screen_h then

			y = math.max(0, y + SEARCH_H - h)
			rows_y = 0
			search_y = window_h
		end
	elseif align then

		x = math.max(0, math.min(box.x, screen_w - w))

		y = box.y + (box.h - OPTION_H) / 2 - align.offset

		y = math.max(0, math.min(y, screen_h - math.max(h, max_h)))
	end

	return {
		x = x,
		y = y,
		w = w,
		h = h,
		window_h = window_h, 
		oh = OPTION_H,
		visible = visible,
		cap = cap, 
		rows_y = rows_y, 
		search_y = search_y, 
	}
end

function Dropdown.place(box, w, max_h)
	local screen_w, screen_h = design_screen()

	local x, y = box.x, box.y + box.h
	if y + max_h > screen_h then

		y = box.y
		if box.x + box.w + w <= screen_w then
			x = box.x + box.w
		elseif box.x - w >= 0 then
			x = box.x - w
		end
	end

	return math.max(0, math.min(x, screen_w - w)), math.max(0, math.min(y, screen_h - max_h))
end

local function has_tree_rows(options)
	for i = 1, #options do
		local option = options[i]
		if option.group or option.section or option.child then
			return true
		end
	end
	return false
end

function Dropdown.card_width(ui_renderer, box, options)
	local w = box.w + TEXT_PAD
	for i = 1, #options do
		local option = options[i]

		local display = option.display
		local label = (display and not is_two_lines(display)) and display or option_label(option)
		local text_w = TextMetrics.measure(ui_renderer, label)
		w = math.max(w, math.ceil(text_w) + TEXT_PAD * 2 + Dropdown.row_indent(option) + TRIGGER_FIT_PAD)
	end
	return math.min(w, math.max(box.w, POPUP_MAX_W))
end

---@class DropdownAlign
---@field offset number  the height of the rows shown above the selected one

function Dropdown.align(ui_renderer, state, options, selected_index, scroll, w)
	if
		state.align == false
		or (state.align == nil and not selected_index)
		or (not ALIGN_TREES and has_tree_rows(options))
	then
		state.align = false
		return nil
	end
	local align = state.align

	if not align or (state.row_h == nil and selected_index) then
		local heights = Dropdown.row_heights(ui_renderer, options, w)
		local offset = 0
		for i = scroll + 1, selected_index - 1 do
			offset = offset + heights[i]
		end
		align = align or {}
		align.offset = offset
		state.align = align
	end
	return align
end

function Dropdown.grid_selected(ctrl)
	local current = ctrl.get()
	local options = Dropdown.options(ctrl)
	for i = 1, #options do
		if not options[i].is_spacer and options[i].value == current then
			return options[i]
		end
	end
	return nil
end

function Dropdown.search_rect(pr)
	return {
		x = pr.x + SEARCH_PAD,
		y = pr.y + pr.search_y + SEARCH_PAD,
		w = pr.w - SEARCH_PAD * 2,
		h = SEARCH_H - SEARCH_PAD * 2,
	}
end

local function name_score(query, needle, letters, text)
	if not text then
		return nil
	end
	local score = Fuzzy.score(query, text)
	score = score and score / letters
	if score and score >= MIN_QUALITY then
		return score
	end
	return text:lower():find(needle, 1, true) and SUBSTRING_SCORE or nil
end

local function has_words(text, words)
	local lowered = text:lower()
	for i = 1, #words do
		if not lowered:find(words[i], 1, true) then
			return false
		end
	end
	return true
end

local _filter_memo = { options = nil, query = nil, expanded = nil, matches = nil }

function Dropdown.filter(options, query, expanded)
	if not query or not query:find("%S") then
		return nil
	end
	local memo = _filter_memo
	if memo.options == options and memo.query == query and memo.expanded == expanded then
		return memo.matches
	end
	local needle = query:lower()
	local words = {}
	for word in needle:gmatch("%S+") do
		words[#words + 1] = word
	end
	local letters = #needle:gsub("%s", "")
	local matches, scores, order, group_of = {}, {}, {}, {}
	local group 
	local group_text
	for i = 1, #options do
		local option = options[i]
		if Dropdown.is_group(option) then
			group, group_text = option, tostring(option.text)
		elseif Dropdown.is_selectable(option) then
			local label = (option.child and group_text) and (group_text .. "  " .. tostring(option.text))
				or tostring(option.text)
			local score = name_score(query, needle, letters, option.search or label)
			if not score and option.search_note and has_words(option.search_note, words) then
				score = WORDS_SCORE
			end
			if score then
				local in_group = option.child and group or nil
				local match = {
					value = option.value,
					text = in_group and tostring(option.text) or label,
					display = option.display,
					child = in_group and true or nil,
				}
				matches[#matches + 1] = match
				scores[match], order[match], group_of[match] = score, #matches, in_group
			end
		end
	end
	table.sort(matches, function(a, b)
		if scores[a] ~= scores[b] then
			return scores[a] > scores[b]
		end
		return order[a] < order[b]
	end)

	local groups, flat, counted = 0, 0, {}
	for i = 1, #matches do
		local in_group = group_of[matches[i]]
		if not in_group then
			flat = flat + 1
		elseif not counted[in_group] then
			counted[in_group] = true
			groups = groups + 1
		end
	end
	local cap = (groups + flat > 1) and GROUP_PREVIEW or math.huge

	local rows, placed = {}, {}
	for i = 1, #matches do
		local in_group = group_of[matches[i]]
		if not in_group then
			rows[#rows + 1] = matches[i]
		elseif not placed[in_group] then
			placed[in_group] = true
			local key = Dropdown.group_key(in_group)
			local limit = (expanded and expanded[key]) and math.huge or cap
			local total = 0
			for j = i, #matches do
				total = total + (group_of[matches[j]] == in_group and 1 or 0)
			end
			if total <= limit + 1 then
				limit = math.huge
			end
			rows[#rows + 1] = { value = in_group.value, text = in_group.text, group = true }
			local shown, hidden = 0, 0
			for j = i, #matches do
				if group_of[matches[j]] == in_group then
					if shown < limit then
						shown = shown + 1
						rows[#rows + 1] = matches[j]
					else
						hidden = hidden + 1
					end
				end
			end
			if hidden > 0 then
				rows[#rows + 1] = { text = mod:localize("dropdown_more_results", hidden), more = key, child = true }
			end
		end
	end
	memo.options, memo.query, memo.expanded, memo.matches = options, query, expanded, rows
	return rows
end

function Dropdown.group_key(option)
	return option and option.group == true and tostring(option.text) or nil
end

function Dropdown.visible_options(options, collapsed)
	if not collapsed or not next(collapsed) then
		return options
	end
	local shown = {}
	local hiding = false
	for i = 1, #options do
		local option = options[i]
		local key = Dropdown.group_key(option)
		if key then

			hiding = collapsed[key] == true
			shown[#shown + 1] = option
		elseif not (option.child and hiding) then
			shown[#shown + 1] = option
		end
	end
	return shown
end

function Dropdown.default_collapsed(options, current)
	local collapsed = {}
	local group 
	local active 
	for i = 1, #options do
		local option = options[i]
		local key = Dropdown.group_key(option)
		if key then
			group = key
			collapsed[key] = true
		elseif group and Dropdown.is_selectable(option) and option.value == current then
			active = group
		end
	end
	if active then
		collapsed[active] = nil
	end
	return collapsed
end

function Dropdown.caret_rect(pr, oy, h)
	return { x = pr.x + TEXT_PAD, y = oy + ((h or OPTION_H) - CARET_CELL) / 2, w = CARET_CELL, h = CARET_CELL }
end

function Dropdown.selected_index(options, current)
	for i = 1, #options do
		local option = options[i]
		if Dropdown.is_selectable(option) and option.value == current then
			return i
		end
	end
	return nil
end

function Dropdown.folded_selection(options, shown, current)
	local group 
	local key, leaf_text
	for i = 1, #options do
		local option = options[i]
		if Dropdown.is_group(option) then
			group = option
		elseif Dropdown.is_selectable(option) and option.value == current then
			if not (option.child and group) then
				return nil, nil
			end
			key, leaf_text = Dropdown.group_key(group), tostring(option.text)
			break
		end
	end
	if not key then
		return nil, nil
	end
	for i = 1, #shown do
		if Dropdown.group_key(shown[i]) == key then
			return i, leaf_text
		end
	end
	return nil, nil
end

function Dropdown.centered_scroll(count, index, cap)
	if not index then
		return 0
	end
	local scroll = index - math.ceil((cap or MAX_VISIBLE) / 2)
	return math.max(0, math.min(scroll, Dropdown.max_scroll(count, nil, cap)))
end

function Dropdown.max_scroll(count, heights, cap)
	cap = cap or MAX_VISIBLE
	if not heights then
		return Scroll.max(count, cap)
	end
	local window_h = cap * OPTION_H
	local sum = 0
	for i = count, 1, -1 do
		sum = sum + (heights[i] or OPTION_H)
		if sum > window_h then

			return i
		end
	end
	return 0
end

function Dropdown.row_heights(ui_renderer, options, w)
	local heights = {}
	for i = 1, #options do
		local option = options[i]
		local indent = Dropdown.row_indent(option)

		local two_lines = is_two_lines(option.display)
		local text_w = two_lines and 0 or TextMetrics.measure(ui_renderer, option.display or option.text)
		heights[i] = (two_lines or text_w > w - TEXT_PAD * 2 - indent) and OPTION_H + SECOND_LINE_H or OPTION_H
	end
	return heights
end

function Dropdown.row_layout(count, heights, scroll, window_h)
	local rows = {}
	local y = 0
	local i = (scroll or 0) + 1
	while i <= count do
		local h = (heights and heights[i]) or OPTION_H
		if y + h > window_h then

			break
		end
		rows[#rows + 1] = { index = i, y = y, h = h }
		y = y + h
		i = i + 1
	end

	local spare = #rows > 0 and window_h - y or 0
	if spare > 0 then
		local each = math.floor(spare / #rows)
		local odd = spare - each * #rows
		local shift = 0
		for r = 1, #rows do
			local row = rows[r]
			row.y = row.y + shift
			local grow = each + (r <= odd and 1 or 0)
			row.h = row.h + grow
			shift = shift + grow
		end
	end
	return rows
end

function Dropdown.is_group(option)
	return option ~= nil and option.group == true
end

function Dropdown.is_section(option)
	return option ~= nil and option.section == true
end

function Dropdown.is_selectable(option)
	return option ~= nil and option.value ~= nil and not option.group and not option.section
end

function Dropdown.row_indent(option)
	if Dropdown.is_group(option) then
		return CARET_CELL
	elseif option and option.child then
		return CHILD_INDENT
	end
	return 0
end

function Dropdown.draw(d, ctrl, parts, open, z, opts)
	opts = opts or NO_OPTS
	local box, arrow = parts.box, parts.arrow
	local hovered, pressed = Field.test(d, ctrl, opts.id or ctrl, box.x, box.y, box.w, box.h, z)
	local styles = opts.styles
	---@type DropdownStateName
	local state_name = open and "active" or (hovered and "hover") or "neutral"

	z = Field.box(
		d,
		box.x,
		box.y,
		z,
		box.w,
		box.h,
		Field.style(styles, DEFAULT_STYLES, "backing", state_name, "color"),
		Field.style_part(styles, DEFAULT_STYLES, "outline", state_name)
	)

	local text, selected_font = Dropdown.selected_label(ctrl)
	local text_x = box.x + 6
	if ctrl.dropdown_grid then

		local thumb = box.h - THUMB_PAD * 2
		local thumb_x, thumb_y = box.x + THUMB_PAD, box.y + THUMB_PAD
		local selected = Dropdown.grid_selected(ctrl)
		d:rect(thumb_x, thumb_y, z + 1, thumb, thumb, Field.style(styles, DEFAULT_STYLES, "arrow", state_name, "color"))
		DropdownGrid.draw_slot(
			d,
			selected and selected.slot_draw,
			thumb_x + 1,
			thumb_y + 1,
			z + 2,
			thumb - 2,
			thumb - 2
		)
		local card_styles = opts.grid and opts.grid.card_styles
		local thumb_outline = card_styles and card_styles.outline and card_styles.outline.neutral
		d:outline(thumb_x, thumb_y, z + 3, thumb, thumb, thumb_outline and thumb_outline.color)
		text_x = thumb_x + thumb + 5
	end
	d:text_left_fit(
		text ~= "" and text or "- Select Option -",
		Field.style(styles, DEFAULT_STYLES, "text", state_name, "size"),
		text_x,
		box.y,
		z + 1,
		box.x + box.w - arrow.w - text_x,
		box.h,
		Field.style(styles, DEFAULT_STYLES, "text", state_name, "color"),

		selected_font or Field.style(styles, DEFAULT_STYLES, "text", state_name, "font"),
		nil,
		TRIGGER_FIT_PAD
	)
	if not Field.controls_round() then
		d:rect(
			arrow.x,
			arrow.y,
			z + 1,
			arrow.w,
			arrow.h,
			Field.style(styles, DEFAULT_STYLES, "arrow", state_name, "color")
		)
	end
	d:text_center("", CONTROL_SIZE - 1, arrow.x, arrow.y - 1, z + 2, arrow.w, arrow.h, COLOR.DROPDOWN_CARET, FONT)

	return pressed, hovered
end

local function draw_section_tree(d, oy, gutter_x, z, row_h)
	d:rect(gutter_x + TREE_TRUNK_X, oy, z, 1, row_h or OPTION_H, TREE_COLOR)
end

local function draw_child_tree(d, oy, gutter_x, z, last, row_h, color)
	local half_h = (row_h or OPTION_H) / 2
	local mid_x = gutter_x + TREE_TRUNK_X
	d:rect(mid_x, oy + half_h, z, TREE_TRUNK_X, 1, color)
	d:rect(mid_x, oy, z, 1, half_h, color)
	if not last then
		d:rect(mid_x, oy + half_h, z, 1, half_h, color) 
	end
end

local ROW_IDS = {}
local function row_id(i)
	local id = ROW_IDS[i]
	if not id then
		id = "dropdown_row/" .. i
		ROW_IDS[i] = id
	end
	return id
end

function Dropdown.draw_popup(
	d,
	box,
	options,
	z,
	scroll,
	collapsed,
	selected_index,
	max_count,
	state,
	search,
	opts,
	folded_text
)
	scroll = scroll or 0
	local count = #options

	local w = state and Dropdown.card_width(d.ui_renderer, box, options) or box.w
	local align = state and not search and Dropdown.align(d.ui_renderer, state, options, selected_index, scroll, w)
		or nil

	local heights = state and Dropdown.row_heights(d.ui_renderer, options, w) or nil
	if state then
		state.row_h = heights
	end
	local styles = opts and opts.styles
	local outlined = Field.style_part(styles, DEFAULT_STYLES, "outline", "neutral")
	box.x = box.x + (outlined and 0 or 1)
	local pr = Dropdown.popup_rect(box, count, max_count, heights, search ~= nil, align, w)
	if state then
		if state.cap == nil and pr.cap < MAX_VISIBLE then

			scroll = Dropdown.centered_scroll(count, selected_index, pr.cap)
			state.scroll = scroll
		end
		state.cap = pr.cap
	end

	PanelBody.draw(d, pr, pr.h, z, {
		full = true,
		shadow_alpha = 40,
		color = Field.style(styles, DEFAULT_STYLES, "popup", "neutral", "color"),
	})

	if state then
		Scroll.claim(d, state, pr.x, pr.y + pr.rows_y, pr.w, pr.window_h, z + 1)
	end

	local pressed_search_box = nil
	if search then
		local sr = Dropdown.search_rect(pr)

		local placeholder = search.placeholder
		SEARCH_INPUT_OPTS.placeholder = (placeholder and placeholder ~= "") and placeholder or SEARCH_PLACEHOLDER
		SEARCH_INPUT_OPTS.styles = styles and styles.search or DEFAULT_STYLES.search
		if TextInput.draw(d, search.ctrl, sr, search.focused, z + 1, SEARCH_INPUT_OPTS) then
			pressed_search_box = sr
		end
	end

	local pressed_index = nil

	local now = d.t or 0
	if state then
		state.opened_t = state.opened_t or now
	end

	local release_picks = state ~= nil
		and not search
		and not state.ctrl.keep_open
		and d.left_released
		and now - state.opened_t >= RELEASE_PICK_DELAY
		and not has_tree_rows(options)
	local rows = Dropdown.row_layout(count, heights, scroll, pr.window_h)

	local mouse_moved = state ~= nil and (d.cx ~= state.mouse_x or d.cy ~= state.mouse_y)
	if mouse_moved then
		state.mouse_x, state.mouse_y, state.keyed = d.cx, d.cy, nil
	end
	local keyed = state and state.keyed
	for r = 1, #rows do
		local row = rows[r]
		local i = row.index
		local option = options[i]
		local oy = pr.y + pr.rows_y + row.y

		local hovered, _, _, pressed = CursorState.test(d, row_id(r), pr.x, oy, pr.w, row.h, z + 1)
		if pressed or (release_picks and hovered and selected_index ~= i) then
			pressed_index = i
		end
		if hovered and mouse_moved then
			state.cursor = i
		end
		local lit = keyed and state.cursor == i or (not keyed and hovered)

		if selected_index == i then

			d:rect_rounded(
				pr.x,
				oy,
				z + 1,
				pr.w,
				row.h,
				Field.style(styles, DEFAULT_STYLES, "popup", lit and "hover_active" or "active", "color")
			)
		elseif lit and not Dropdown.is_section(option) then
			d:rect_rounded(pr.x, oy, z + 1, pr.w, row.h, Field.style(styles, DEFAULT_STYLES, "popup", "hover", "color"))
		end

		local indent = Dropdown.row_indent(option)
		if Dropdown.is_section(option) then

			if not option.no_tree then
				draw_section_tree(d, oy, pr.x + TEXT_PAD, z + 2, row.h)
			end
		elseif option.child then
			local next_option = options[i + 1]
			local last = not (next_option and next_option.child)

			local tree_color = (selected_index == i) and TREE_COLOR_SELECTED or TREE_COLOR
			draw_child_tree(d, oy, pr.x + TEXT_PAD, z + 2, last, row.h, tree_color)
		end
		local group_key = Dropdown.group_key(option)
		if group_key then

			local cell = Dropdown.caret_rect(pr, oy, row.h)
			d:caret(cell.x - 5, cell.y - 2, z + 5, not collapsed or collapsed[group_key] ~= true, COLOR.STEP_TEXT)
		end

		local text_color = COLOR.CTRL_TEXT
		if option.section then
			text_color = DROPDOWN_COLOR.DROPDOWN_SECTION_TEXT
		elseif option.group then
			text_color = COLOR.STEP_TEXT
		end

		d:text_left(
			option.display or option_label(option),
			option.section and 13 or CONTROL_SIZE,
			pr.x + TEXT_PAD + indent,
			oy,
			z + 2,
			pr.w - TEXT_PAD * 2 - indent,
			row.h,
			text_color,
			option.section and FONT_SECTION
				or (option.font == true and _fonts[option.text])
				or (option.font ~= true and option.font)
				or FONT
		)
		if folded_text and selected_index == i then

			local leaf_x = pr.x + indent + TextMetrics.measure(d.ui_renderer, option.text) + FOLDED_TEXT_GAP
			d:text_left_fit(
				CARET_RIGHT_GLYPH .. " " .. folded_text,
				CONTROL_SIZE,
				leaf_x,
				oy,
				z + 2,
				pr.x + pr.w - TEXT_PAD - leaf_x,
				row.h,
				DROPDOWN_COLOR.DROPDOWN_FOLDED_TEXT,
				FONT
			)
		end
	end

	local max_scroll = Dropdown.max_scroll(count, heights, pr.cap)
	if max_scroll > 0 then
		local sb_x = pr.x + pr.w - SCROLLBAR_W - 1
		local sb_y = pr.y + pr.rows_y + 3
		Scroll.draw_bar(
			d,
			sb_x,
			sb_y,
			SCROLLBAR_W,
			pr.window_h - 6,
			z + 2,
			z + 2,
			#rows,
			count,
			scroll,
			max_scroll,
			OPTION_H
		)
	end

	local border = styles and styles.popup and styles.popup.outline
	d:outline(pr.x, pr.y, z + 6, pr.w, pr.h, border and border.color, "round")

	return pressed_index, pressed_search_box
end

mod.hud_studio_dropdown_component = Dropdown

return Dropdown
