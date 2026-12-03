
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_sidebar_component then
	return mod.hud_studio_ide_sidebar_component
end

local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local ScriptSearch = mod:core(mod.hud_studio_ide_script_search, "hud/editor/elements/ide/ide_script_search")
local HelpSearch = mod:core(mod.hud_studio_help_search, "hud/editor/elements/help/help_search")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")

local IdeSidebar = {}

local STRIP_W = 32 
local ICON_H = 32 
local ACTIVE_BAR_W = 2

IdeSidebar.WIDTH = STRIP_W + ScriptList.WIDTH

local HEADER_TEXT_X = 8
local HEAD_FONT_SIZE = 10
local FONT_SIZE = 11
local ROW_H = 19 
local CARET_W = 16 
local ICON_W = 16 
local ICON_GAP = 3

local NAME_INDENT = CARET_W + ICON_W + ICON_GAP

local RESULT_FONT = mod.dl.fonts.validated("proxima_nova_medium")
local PAD = 6
local BOX_H = 22
local CLEAR_W = 22
local CLEAR_GAP = 4
local BOX_GAP = 6 
local SCROLLBAR_W = 5

local LIMIT = 20
local SEARCH_TOKEN = "ide/search"
local SEPARATOR = " " .. mod.dl.icons.icons.caret_right .. " "
local ELLIPSIS_LEN = 3

local FOLDER_SEPARATOR = "\\"
local FOLDER_FONT_SIZE = FONT_SIZE - 1
local FOLDER_GAP = 6 
local FOLDER_MIN_W = 16 
local FOLDER_PAD = 3

local COLOR = {
	STRIP_BG = { 255, 40, 44, 52 },
	ICON = { 255, 120, 124, 132 },
	ICON_HOVER = { 255, 185, 185, 195 },
	ICON_ACTIVE = { 255, 230, 230, 235 },
	HEADER = { 255, 185, 185, 195 },
	BG = { 255, 33, 37, 43 },
	PATH = { 255, 185, 185, 195 },
	CARET = { 150, 185, 185, 195 },
	FOLDERS = { 255, 160, 164, 172 },
	SNIPPET = { 255, 140, 144, 152 },
	MATCH = { 255, 140, 255, 200 }, 
	ERROR = { 255, 220, 105, 105 }, 
	HOVER_BG = { 255, 44, 49, 58 },
	TREE_LINE = { 255, 44, 48, 54 }, 
	SCROLL_THUMB = { 150, 59, 65, 74 },
	SCROLL_TRACK = { 0, 49, 55, 64 },
}

local HEADERS = {
	explorer = mod:localize("ide_explorer_header"),
	search = mod:localize("ide_search_header"),
}
local NO_RESULTS_LABEL = mod:localize("help_search_no_results")

local MODES = {
	{
		key = "explorer",
		id = "ide_sidebar/explorer",
		icon = EditorIcons.draw_code_editor_icon,
		tooltip = { id = "ide_sidebar_explorer" },
	},
	{
		key = "search",
		id = "ide_sidebar/search",
		icon = EditorIcons.draw_search_icon,
		tooltip = { id = "ide_sidebar_search" },
	},
}

local EMPTY = {}

local rect, set = Singleton.rect, Singleton.set

local LAY = rect()
local SEARCH = { box = rect(), clear = rect(), hits_rect = rect() }

---@param view table  the editor's scripts view
---@return "explorer"|"search"
local function mode_of(view)
	return view.sidebar == "search" and "search" or "explorer"
end

---@param view table
---@return FormControl
local function search_ctrl(view)
	local ctrl = view.search_ctrl
	if not ctrl then
		ctrl = {
			token = SEARCH_TOKEN,
			plain = true,
			get = function()
				return view.search or ""
			end,
			set = function(text)
				view.search = text ~= "" and text or nil
			end,
		}
		view.search_ctrl = ctrl
		view.search_view = { scroll = 0, accum = 0 }
	end
	return ctrl
end

---@param view table  the editor's scripts view
---@param mode "explorer"|"search"
function IdeSidebar.show(view, mode)
	view.sidebar = mode
	if mode == "search" then
		TextInput.focus(search_ctrl(view))
	else
		TextEdit.commit_if(SEARCH_TOKEN)
	end
end

local function code_of(row)
	local rec = row.rec or (row.workspace_function and IdeTarget.record(row.target))
	if not rec then
		return nil, nil
	end
	return rec.setup, rec.body
end

---@class IdeSearchRow  one result row: a script's heading, or one of its matched lines
---@field group IdeScriptSearchGroup
---@field hit IdeScriptSearchHit?  a line row's; nil on the heading

---@param groups IdeScriptSearchGroup[]
---@return IdeSearchRow[]
local function result_rows(groups)
	local rows = {}
	for _, group in ipairs(groups) do
		rows[#rows + 1] = { group = group }
		local lines = group.lines
		for j = 1, #lines do
			rows[#rows + 1] = { group = group, hit = lines[j] }
		end
	end
	return rows
end

---@param view table
---@param rows table[]  a ScriptList.collect() result
---@return IdeSearchRow[]
local function results_of(view, rows)
	if view.results_query ~= view.search or view.results_count ~= #rows then
		if view.results_query ~= view.search then
			view.search_view.scroll = 0
		end
		if view.search then
			local hits
			hits, view.hit_words = ScriptSearch.run(rows, view.search, LIMIT, code_of, SEPARATOR)
			view.results = result_rows(ScriptSearch.group(hits))
		else
			view.results, view.hit_words = EMPTY, nil
		end
		view.results_query, view.results_count = view.search, #rows
	end
	return view.results
end

---@param positions integer[]?
---@param text string  as cut
---@param cut boolean
---@return integer[]?
local function positions_within(positions, text, cut)
	if not (positions and cut) then
		return positions
	end
	local kept = {}
	for i = 1, #positions do
		if positions[i] <= #text - ELLIPSIS_LEN then
			kept[#kept + 1] = positions[i]
		end
	end
	return kept
end

---@param group IdeScriptSearchGroup
---@param width number
---@param ui_renderer UIRenderer
local function drawn_heading(group, width, ui_renderer)
	local name, name_positions, folders, folder_positions = ScriptSearch.split_path(group, SEPARATOR, FOLDER_SEPARATOR)
	local name_cut = TextMetrics.ellipsize(ui_renderer, name, width, FONT_SIZE, RESULT_FONT)
	local name_w = TextMetrics.measure(ui_renderer, name_cut, false, FONT_SIZE, RESULT_FONT)

	local folders_w = width - name_w - FOLDER_GAP
	local folders_cut = nil
	if folders ~= "" and folders_w >= FOLDER_MIN_W then
		folders_cut = TextMetrics.ellipsize(ui_renderer, folders, folders_w - FOLDER_PAD, FOLDER_FONT_SIZE, RESULT_FONT)
	end
	return {
		name = HelpSearch.highlight(
			name_cut,
			positions_within(name_positions, name_cut, name_cut ~= name),
			COLOR.MATCH
		),
		name_w = name_w,
		folders = folders_cut and HelpSearch.highlight(
			folders_cut,
			positions_within(folder_positions, folders_cut, folders_cut ~= folders),
			COLOR.MATCH
		),
		cut = name_cut ~= name or folders_cut ~= (folders ~= "" and folders or nil),
	}
end

---@param view table
---@param results IdeSearchRow[]
---@param width number
---@param ui_renderer UIRenderer?
---@return table[]  per row: a heading's { name, name_w, folders?, cut }, a line's { snippet }
local function drawn_rows(view, results, width, ui_renderer)
	if not ui_renderer then
		return EMPTY
	end
	if view.drawn_for ~= results or view.drawn_width ~= width then
		local drawn = {}
		for i = 1, #results do
			local hit = results[i].hit
			if hit then
				local snippet = TextMetrics.ellipsize(ui_renderer, hit.snippet, width, FONT_SIZE, RESULT_FONT)
				local words = hit.words or view.hit_words or EMPTY
				drawn[i] = {
					snippet = HelpSearch.highlight(snippet, HelpSearch.word_positions(snippet, words), COLOR.MATCH),
				}
			else
				drawn[i] = drawn_heading(results[i].group, width, ui_renderer)
			end
		end
		view.drawn, view.drawn_for, view.drawn_width = drawn, results, width
	end
	return view.drawn
end

---@param model table  { rows, view, ui_renderer }
local function prepare_search(model, x, y, w, h)
	local view = model.view
	local ctrl = search_ctrl(view)

	if TextEdit.is_focused(SEARCH_TOKEN) then
		local typed = TextEdit.text()
		if typed ~= (view.search or "") then
			ctrl.set(typed)
		end
	end

	local box_y = y + ScriptList.HEADER_H
	local box_w = w - PAD * 2 - CLEAR_W - CLEAR_GAP
	local hits_top = box_y + BOX_H + BOX_GAP
	local visible = math.max(1, math.floor((y + h - PAD - hits_top) / ROW_H))
	local results = results_of(view, model.rows)
	local max_scroll = Scroll.max(#results, visible)
	local scroll = Scroll.clamp(view.search_view, max_scroll)
	local text_w = w - PAD * 2 - (max_scroll > 0 and SCROLLBAR_W + 1 or 0)

	local search = SEARCH
	search.ctrl = ctrl
	set(search.box, x + PAD, box_y, box_w, BOX_H)
	set(search.clear, x + PAD + box_w + CLEAR_GAP, box_y, CLEAR_W, BOX_H)
	set(search.hits_rect, x, hits_top, w, visible * ROW_H)
	search.results = results
	search.drawn = drawn_rows(view, results, text_w - NAME_INDENT, model.ui_renderer)
	search.text_x, search.text_w = x + PAD, text_w
	search.scroll, search.max_scroll, search.visible = scroll, max_scroll, visible
	search.view = view.search_view
	search.empty = view.search ~= nil and #results == 0
	return search
end

---@param model table  { rows, view, ide, ui_renderer }: ScriptList.prepare's model, plus the renderer
---@param x number
---@param y number
---@param h number  the column's height
---@return table
function IdeSidebar.prepare(model, x, y, h)
	local view = model.view
	local list_x = x + STRIP_W
	local mode = mode_of(view)
	local lay = LAY
	set(lay, x, y, IdeSidebar.WIDTH, h)
	lay.list_x, lay.mode, lay.view = list_x, mode, view
	lay.scripts = mode == "explorer" and ScriptList.prepare(model, list_x, y, ScriptList.WIDTH, h) or nil
	lay.search = mode == "search" and prepare_search(model, list_x, y, ScriptList.WIDTH, h) or nil
	return lay
end

---@param d Draw
---@param lay table|nil
---@return boolean moved
function IdeSidebar.wheel(d, lay)
	if not lay then
		return false
	end
	if lay.scripts then
		return Scroll.wheel(d, lay.view, lay.scripts.max_scroll or 0, 3)
	end
	return Scroll.wheel(d, lay.search.view, lay.search.max_scroll, 1)
end

local function draw_strip(d, lay, z)
	d:rect(lay.x, lay.y, z, STRIP_W, lay.h, COLOR.STRIP_BG)
	for i = 1, #MODES do
		local mode = MODES[i]
		local icon_y = lay.y + (i - 1) * ICON_H
		local hovered, _, _, pressed = CursorState.test(d, mode.id, lay.x, icon_y, STRIP_W, ICON_H, z)
		local active = lay.mode == mode.key

		if pressed and not active then
			IdeSidebar.show(lay.view, mode.key)
		end
		if hovered then
			Tooltip.draw(d, mode.tooltip)
		end
		if active then
			d:rect(lay.x, icon_y, z + 1, ACTIVE_BAR_W, ICON_H, COLOR.ICON_ACTIVE)
		end
		local color = (active and COLOR.ICON_ACTIVE) or (hovered and COLOR.ICON_HOVER) or COLOR.ICON
		mode.icon(d, lay.x, icon_y, z + 1, STRIP_W, ICON_H, color)
	end
end

local _search_ctrl = nil

local SEARCH_FILL = { color = { 255, 29, 31, 35 } }
local SEARCH_BORDER = { color = { 255, 40, 44, 52 } }
local SEARCH_BACKING = { neutral = SEARCH_FILL, hover = SEARCH_FILL, active = SEARCH_FILL }
local SEARCH_OPTS = {
	id = SEARCH_TOKEN,
	placeholder = mod:localize("search_placeholder"),
	shape = "square",
	styles = { backing = SEARCH_BACKING, outline = { neutral = false, hover = false, active = SEARCH_BORDER } },
}
local CLEAR_OPTS = {
	shape = "square",
	styles = { backing = SEARCH_BACKING, outline = { neutral = false, hover = SEARCH_BORDER, active = SEARCH_BORDER } },
	tooltip = { id = "search_clear_tooltip" },
	on_mousedown = function()
		TextEdit.commit_if(SEARCH_TOKEN)
		_search_ctrl.set("")
	end,
}

local HIT_IDS = {}
local function hit_id(i)
	local id = HIT_IDS[i]
	if not id then
		id = "ide_search_hit/" .. i
		HIT_IDS[i] = id
	end
	return id
end

---@return IdeScriptSearchHit|IdeScriptSearchGroup|nil picked
local function draw_search(d, lay, z, press_textbox)
	local search = lay.search
	local x, w = lay.list_x, ScriptList.WIDTH
	d:rect(x, lay.y, z, w, lay.h, COLOR.BG)

	_search_ctrl = search.ctrl
	local box = search.box
	if TextInput.draw(d, search.ctrl, box, TextEdit.is_focused(SEARCH_TOKEN), z + 1, SEARCH_OPTS) then
		press_textbox(search.ctrl, box, d.cx, d.cy, false)
	end
	local clear = search.clear
	Button.draw(d, "ide_search_clear", clear.x, clear.y, z + 1, clear.w, clear.h, "X", CLEAR_OPTS)

	local rect = search.hits_rect
	if search.empty then
		d:text_left(
			NO_RESULTS_LABEL,
			FONT_SIZE,
			search.text_x,
			rect.y,
			z + 1,
			search.text_w,
			ROW_H,
			COLOR.SNIPPET,
			TextMetrics.FONT
		)
		return nil
	end
	Scroll.claim(d, search.view, rect.x, rect.y, rect.w, rect.h, z)

	local picked = nil
	local results = search.results
	local name_x, name_w = search.text_x + NAME_INDENT, search.text_w - NAME_INDENT

	local tree_x = search.text_x + math.floor(CARET_W / 2)
	local last = math.min(#search.drawn, search.scroll + search.visible)
	for i = search.scroll + 1, last do
		local entry, drawn = results[i], search.drawn[i]
		local group, hit = entry.group, entry.hit
		local row_y = rect.y + (i - search.scroll - 1) * ROW_H
		local hovered, _, _, pressed = CursorState.test(d, hit_id(i - search.scroll), rect.x, row_y, rect.w, ROW_H, z)

		if pressed then
			picked = hit or group
		end
		if hovered then
			d:rect(rect.x, row_y, z, rect.w, ROW_H, COLOR.HOVER_BG)
			if drawn.cut then
				Tooltip.draw(d, group.path)
			end
		end
		if hit then

			d:rect(tree_x, row_y, z + 1, 1, ROW_H, COLOR.TREE_LINE)
			d:text_left(drawn.snippet, FONT_SIZE, name_x, row_y, z + 1, name_w, ROW_H, COLOR.SNIPPET, RESULT_FONT)
		else
			local color = group.row.error and COLOR.ERROR or COLOR.PATH

			local caret = #group.lines > 0 and EditorIcons.draw_fold_open_icon or EditorIcons.draw_fold_closed_icon
			caret(d, search.text_x, row_y, z - 2, CARET_W, ROW_H, COLOR.CARET)
			ScriptList.owner_icon(group.row)(d, search.text_x + CARET_W, row_y, z - 2, ICON_W, ROW_H, color)
			d:text_left(drawn.name, FONT_SIZE, name_x, row_y, z + 1, name_w, ROW_H, color, RESULT_FONT)
			if drawn.folders then
				local folders_x = name_x + drawn.name_w + FOLDER_GAP
				d:text_left(
					drawn.folders,
					FOLDER_FONT_SIZE,
					folders_x,
					row_y,
					z + 1,
					name_x + name_w - folders_x,
					ROW_H,
					COLOR.FOLDERS,
					RESULT_FONT
				)
			end
		end
	end

	if search.max_scroll > 0 then
		Scroll.draw_bar(
			d,
			rect.x + rect.w - SCROLLBAR_W,
			rect.y,
			SCROLLBAR_W,
			rect.h,
			z,
			z + 1,
			search.visible,
			#results,
			search.scroll,
			search.max_scroll,
			nil,
			COLOR.SCROLL_THUMB,
			COLOR.SCROLL_TRACK
		)
	end
	return picked
end

---@param d Draw
---@param lay table|nil
---@param z number
---@param press_textbox fun(ctrl: table, box: table, cx: number, cy: number, is_numeric: boolean)
---@return table|nil pressed_row  an Explorer script row pressed this frame
---@return boolean double  ...the second press of a double-click on it
---@return string|nil add_owner  a workspace heading's "+" was pressed: its function owner key
---@return IdeScriptSearchHit|IdeScriptSearchGroup|nil hit  a search result pressed; a line or heading
function IdeSidebar.draw(d, lay, z, press_textbox)
	if not lay then
		return nil, false, nil, nil
	end
	draw_strip(d, lay, z)
	d:text_left(
		HEADERS[lay.mode],
		HEAD_FONT_SIZE,
		lay.list_x + HEADER_TEXT_X,
		lay.y,
		z + 1,
		ScriptList.WIDTH - HEADER_TEXT_X,
		ScriptList.HEADER_H,
		COLOR.HEADER,
		"proxima_nova_light"
	)
	if lay.scripts then
		local row, double, add_owner = ScriptList.draw(d, lay.scripts, z)
		return row, double, add_owner, nil
	end
	return nil, false, nil, draw_search(d, lay, z, press_textbox)
end

mod.hud_studio_ide_sidebar_component = IdeSidebar

return IdeSidebar
