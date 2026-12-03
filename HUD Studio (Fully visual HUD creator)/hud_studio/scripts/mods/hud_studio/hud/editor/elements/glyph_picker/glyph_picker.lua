
local mod = get_mod("hud_studio")

if mod.hud_studio_glyph_picker then
	return mod.hud_studio_glyph_picker
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Clipboard = mod.dl.clipboard

---@class GlyphPickerState
---@field ctrl FormControl|nil  the text control written to; nil = an anchored board
---@field anchor Rect|nil  an anchored board's trigger, instead of the text control's parts
---@field on_pick fun(glyph: string|nil)|nil  an anchored board's pick, instead of the insert; nil = remove
---@field current string|nil  an anchored board's glyph now: led by a red remove cell while set
---@field with_remove GlyphEntry[]|nil  `with_remove_of` with the remove cell first
---@field with_remove_of GlyphEntry[]|nil  the grid `with_remove` was built from
---@field category string|nil  the open category's id; nil = the first
---@field scroll number|nil  rows scrolled
---@field search string|nil  the search box's committed text
---@field search_ctrl table|nil  the search box's control, built on first draw
---@field filtered GlyphEntry[]|nil  the open category's matches, for `filtered_key`
---@field filtered_key string|nil
---@field parts TextBoxParts|nil  the text control's parts, stamped each frame it draws
---@field box Rect|nil  the card, kept so its hover id is stable

---@class GlyphPickerCtx
---@field state GlyphPickerState|nil  nil = closed
---@field close fun()
---@field edit fun(ctrl: table, value: any)  an undoable, saved write
---@field press_textbox FieldTextboxPress

---@class GlyphEntry
---@field text string  the glyph, UTF-8
---@field search string  what the search box matches: its name and codepoint, lowercase
---@field tooltip TooltipSpec
---@field remove boolean|nil  the anchored board's remove cell: its pick clears the glyph
---@field current string|nil  the remove cell's glyph, uncoloured

---@class GlyphCategory
---@field id string
---@field icon string  the glyph on its tab
---@field entries GlyphEntry[]
---@field opts ButtonOpts  its tab's face, and the face while it is the open one
---@field opts_open ButtonOpts

local ICONS = mod.dl.icons.icons

local COLOR = C.COLOR
local FONT = TextMetrics.FONT

local COLUMNS = 8
local VISIBLE_ROWS = 8
local CELL = 30
local GLYPH_SIZE = 20
local PAD = 4
local SEARCH_H = C.PANEL.FIELD_H
local TAB_H = 24
local TAB_GAP = 2
local BAR_W = 6
local FULL = { full = true }
local TAB_TEXT = { neutral = { size = 16, font = FONT } }
local TAB_STYLES = { text = TAB_TEXT }
local TAB_STYLES_OPEN = { text = TAB_TEXT, backing = Button.styles.selected.backing }
local SEARCH_TOKEN = "hud_studio_glyph_search"
local SEARCH_OPTS = { id = SEARCH_TOKEN, placeholder = mod:localize("search_placeholder") }

local COPY_HINT = "\n\n" .. ICONS.mouse_right .. " " .. mod:localize("texture_browser_copy_hint")

---@type GlyphCategory[]
local CATEGORIES = {}

do
	local catalogue = mod.dl.icons.catalogue()
	for i = 1, #catalogue do
		local source = catalogue[i]
		local all = source.id == "all"
		local title = all and mod:localize("glyph_category_all") or source.title
		local entries = {}
		for k = 1, #source.entries do
			local glyph = source.entries[k]
			entries[k] = {
				text = glyph.text,
				search = string.lower(glyph.title .. " " .. glyph.codepoint),
				tooltip = { text = glyph.title .. COPY_HINT, description = glyph.codepoint },
			}
		end
		CATEGORIES[i] = {
			id = source.id,
			icon = all and ICONS.skull or entries[1].text,
			entries = entries,
			opts = { styles = TAB_STYLES, tooltip = title },
			opts_open = { styles = TAB_STYLES_OPEN, tooltip = title },
		}
	end
end

---@param state GlyphPickerState
---@param open GlyphCategory
---@return GlyphEntry[]
local function matches(state, open)
	local query = TextEdit.is_focused(SEARCH_TOKEN) and TextEdit.text() or state.search or ""
	if query == "" then
		return open.entries
	end
	local key = open.id .. "\n" .. query
	if state.filtered_key ~= key then
		local needle = string.lower(query)
		local filtered = {}
		for i = 1, #open.entries do
			if string.find(open.entries[i].search, needle, 1, true) then
				filtered[#filtered + 1] = open.entries[i]
			end
		end
		state.filtered_key, state.filtered = key, filtered
		state.scroll, state.accum = 0, 0
	end
	return state.filtered
end

local REMOVE_COLOR = { 255, 220, 60, 60 }
local REMOVE_TOOLTIP = { text = mod:localize("glyph_remove") }

---@param state GlyphPickerState
---@param glyphs GlyphEntry[]
---@return GlyphEntry[]
local function with_remove(state, glyphs)
	local first = state.with_remove and state.with_remove[1]
	if state.with_remove_of ~= glyphs or not first or first.current ~= state.current then
		local list = {
			{
				text = mod.dl.str.rich_text(state.current, { color = REMOVE_COLOR }),
				current = state.current,
				remove = true,
				tooltip = REMOVE_TOOLTIP,
			},
		}
		for i = 1, #glyphs do
			list[i + 1] = glyphs[i]
		end
		state.with_remove, state.with_remove_of = list, glyphs
	end
	return state.with_remove
end

local GlyphPicker = {}

---@param state GlyphPickerState|nil
function GlyphPicker.update(state)
	if not state and TextEdit.is_focused(SEARCH_TOKEN) then
		TextEdit.cancel()
	end
end

---@param d Draw
---@param ctx GlyphPickerCtx
function GlyphPicker.draw_popup(d, ctx, z)
	local state = ctx.state
	local trigger = state and (state.anchor or state.parts and (state.parts.glyph or state.parts.box))
	if not trigger then
		return
	end

	local grid_w = COLUMNS * CELL
	local box = state.box or {}
	state.box = box
	box.w = PAD + grid_w + PAD + BAR_W + PAD
	box.h = PAD + SEARCH_H + PAD + TAB_H + PAD + VISIBLE_ROWS * CELL + PAD
	box.x = math.max(0, trigger.x + trigger.w - box.w)
	box.y = trigger.y + trigger.h + 2
	local _, screen_h = HudScale.screen()
	local above = trigger.y - 2 - box.h
	if box.y + box.h > screen_h and above >= 0 then
		box.y = above
	end

	local owner = d.claim_owner
	d.claim_owner = "popup"
	PanelBody.draw(d, box, box.h, z, FULL)

	local grid_x = box.x + PAD

	local search_ctrl = state.search_ctrl
	if not search_ctrl then
		search_ctrl = {
			token = SEARCH_TOKEN,
			plain = true,
			get = function()
				return state.search or ""
			end,
			set = function(text)
				state.search = text
			end,
			rect = {},
		}
		state.search_ctrl = search_ctrl
	end
	local search = search_ctrl.rect
	search.x, search.y, search.w, search.h = grid_x, box.y + PAD, box.w - PAD * 2, SEARCH_H
	local search_pressed, _, search_input =
		TextInput.draw(d, search_ctrl, search, TextEdit.is_focused(SEARCH_TOKEN), z + 1, SEARCH_OPTS)
	if search_pressed then
		ctx.press_textbox(search_ctrl, search_input, false)
	end

	local tabs_y = search.y + SEARCH_H + PAD
	local open = CATEGORIES[1]
	for i = 1, #CATEGORIES do
		if CATEGORIES[i].id == state.category then
			open = CATEGORIES[i]
		end
	end
	for i = 1, #CATEGORIES do
		local tab = CATEGORIES[i]
		local tab_x, tab_w = Band.col(grid_x, grid_w, #CATEGORIES, TAB_GAP, i)
		local opts = tab == open and tab.opts_open or tab.opts
		local _, mousedown = Button.draw(d, "glyph_category/" .. tab.id, tab_x, tabs_y, z + 1, tab_w, TAB_H, tab.icon, opts)
		if mousedown and d.left_pressed and tab ~= open then
			open = tab
			state.category, state.scroll, state.accum = tab.id, 0, 0
		end
	end

	local glyphs = matches(state, open)
	if state.on_pick and state.current then
		glyphs = with_remove(state, glyphs)
	end

	local row_count = math.ceil(#glyphs / COLUMNS)
	local max_scroll = Scroll.max(row_count, VISIBLE_ROWS)
	Scroll.claim(d, state, box.x, box.y, box.w, box.h, z + 1)
	Scroll.wheel(d, state, max_scroll, 1)
	local scroll = Scroll.clamp(state, max_scroll)

	local grid_y = tabs_y + TAB_H + PAD
	local pressed_glyph = nil
	for row = 1, VISIBLE_ROWS do
		for column = 1, COLUMNS do
			local glyph = glyphs[(scroll + row - 1) * COLUMNS + column]
			if glyph then
				local cell_x = grid_x + (column - 1) * CELL
				local cell_y = grid_y + (row - 1) * CELL
				local hovered, _, _, pressed, which =
					CursorState.test(d, glyph, cell_x, cell_y, CELL, CELL, z + 1, "either")
				if hovered then
					d:rect(cell_x, cell_y, z + 1, CELL, CELL, COLOR.CTRL_BG_HOVER)
					Tooltip.draw(d, glyph.tooltip)
				end
				d:text_center(glyph.text, GLYPH_SIZE, cell_x, cell_y, z + 2, CELL, CELL, COLOR.CTRL_TEXT, FONT)
				if pressed and which == "right" and not glyph.remove then
					Clipboard.copy(glyph.text, "value")
				elseif pressed then
					pressed_glyph = glyph
				end
			end
		end
	end

	if max_scroll > 0 then
		local bar_x, bar_h = grid_x + grid_w + PAD, VISIBLE_ROWS * CELL
		Scroll.draw_bar(d, bar_x, grid_y, BAR_W, bar_h, z + 1, z + 2, VISIBLE_ROWS, row_count, scroll, max_scroll, 12)
	end

	local on_box = d.hot_owner == "popup" or d.hot_owner_prev == "popup"
	d.claim_owner = owner

	d:outline(box.x, box.y, z + 5, box.w, box.h)

	local target = state.ctrl
	if pressed_glyph and state.on_pick then

		state.current = not pressed_glyph.remove and pressed_glyph.text or nil
		state.on_pick(state.current)
	elseif pressed_glyph and not Field.disabled(target) then

		TextEdit.commit_if(target.token)
		local text = tostring(target.get() or "")

		local max_length = target.input_opts and target.input_opts.max_length
		if TextEdit.clip(text, max_length and max_length - 1) == text then
			ctx.edit(target, TextEdit.insert_at_blurred(target.token, text, pressed_glyph.text))
		end
	elseif not pressed_glyph and state.shown and d.left_pressed and not on_box then
		ctx.close()
	end
	state.shown = true
end

mod.hud_studio_glyph_picker = GlyphPicker

return GlyphPicker
