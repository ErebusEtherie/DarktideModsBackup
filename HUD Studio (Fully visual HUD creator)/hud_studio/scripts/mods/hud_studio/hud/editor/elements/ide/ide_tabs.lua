
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_tabs_component then
	return mod.hud_studio_ide_tabs_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Table = mod:core(mod.hud_studio_table_component, "hud/editor/elements/table/table")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local DocsTree = mod:core(mod.hud_studio_ide_docs_tree_component, "hud/editor/elements/ide/ide_docs_tree")
local IdeHotkeyChip = mod:core(mod.hud_studio_ide_hotkey_chip_component, "hud/editor/elements/ide/ide_hotkey_chip")

local rect, set = Singleton.rect, Singleton.set

local SETTING = "ide_bottom_tab"
local TAB_H = 30
local TAB_PAD = 10 
local TAB_FALLBACK_W = 80 
local FONT_SIZE = 12
local CONTENT_PAD_X, CONTENT_PAD_Y = C.PANEL.PAD, 2
local CONTENT_ROWS = 12 
local CONTENT_H = CONTENT_ROWS * Table.ROW_H + CONTENT_PAD_Y * 2 
local SEARCH_W = 350
local SEARCH_H = 20
local SEARCH_TOKEN = "hud_studio_ide_tabs_search"
local PLATE_INSET = 3

local ic = mod.dl.icons.icons

local COLOR = {
	RULE = { 255, 62, 68, 82 },
	TAB = C.COLOR.NOTE_TEXT,
	TAB_ACTIVE = C.COLOR.ROW_TEXT,
	ERROR = { 255, 220, 105, 105 }, 
}

---@type TextInputStyles
local SEARCH_STYLES = {
	text = { neutral = { color = C.COLOR.CTRL_TEXT } },
	backing = {
		neutral = { color = { 255, 33, 37, 43 } },
		hover = { color = { 255, 29, 31, 35 } },
		active = { color = { 255, 29, 31, 35 } },
	},
	outline = { neutral = false },
}
---@type TextInputOpts
local SEARCH_OPTS = { id = SEARCH_TOKEN, placeholder = mod:localize("search_placeholder"), styles = SEARCH_STYLES }

local underlined = function(label)
	return mod.dl.str.rich_text(label, { underline = true })
end

---@class IdeTab
---@field id string        the setting's value while it is open
---@field press_id string
---@field label string
---@field label_active string  `label`, underlined

---@type IdeTab[]
local TABS = {
	{ id = "problems", press_id = "ide_tab/problems", label = "", label_active = "" },
	{ id = "scope", press_id = "ide_tab/scope", label = mod:localize("ide_tab_scope") },
	{ id = "globals", press_id = "ide_tab/globals", label = mod:localize("ide_tab_globals") },
	{ id = "types", press_id = "ide_tab/types", label = mod:localize("ide_tab_types") },

	{ id = "hotkeys", press_id = "ide_tab/hotkeys", label = mod:localize("ide_hotkeys_button_text") },
}
for i = 2, #TABS do
	TABS[i].label_active = underlined(TABS[i].label)
end
local PROBLEMS_TAB = TABS[1]
local PROBLEMS_LABEL = mod:localize("ide_tab_problems")
local PLACEHOLDER_LABEL = mod:localize("ide_tab_placeholder")

---@type IdeTabsCtx|nil
local _ctx = nil

---@param row TableRow
local function pick_problem(row)
	_ctx.on_pick_script(row.script)
end

local hk_dbl_click = ic.mouse_left .. " x 2"
local hk_trp_click = ic.mouse_left .. " x 3"

local hk = IdeHotkeyChip.keys
local HOTKEYS = {
	hk("Save", "CTRL", "S"),
	hk("Pin Tab", "HOVER TAB", hk_dbl_click),
	hk("Undo", "CTRL", "Z"),
	hk("Redo", "CTRL", "SHIFT", "Z"),
	hk("Comment/Uncomment", "CTRL", "/"),
	hk("Indent", "TAB"),
	hk("Un-indent", "CTRL", "TAB"),
	hk("Suggest", "CTRL", "SPACE"),
	hk("Accept", "TAB"),
	hk("Duplicate", "CTRL", "G"),
	hk("Select Part", "CTRL", "ALT", "LEFT | RIGHT"),
	hk("Delete Part", "CTRL", "ALT", "BACKSPACE | DEL"),
	hk("Select Word", hk_dbl_click),
	hk("Word-wise Selection", hk_dbl_click, "DRAG"),
	hk("Select Line", hk_trp_click),
	hk("Line-wise Selection", hk_trp_click, "DRAG"),
	hk("Cut Line at Caret", "CTRL", "X"),
	hk("Copy Line at Caret", "CTRL", "C"),
}
---@type TableRow[]
local HOTKEY_ROWS = {}
for i = 1, #HOTKEYS do
	local data = HOTKEYS[i]
	HOTKEY_ROWS[i] = {
		key = data.name,
		cells = {
			data.name,
			{
				slot_draw = function(d, x, y, _, h, z)
					IdeHotkeyChip.draw_plate(d, x, y + PLATE_INSET, z, h - PLATE_INSET * 2, data)
				end,
			},
		},
	}
end

local DOCS_COLUMNS = {
	{ label = mod:localize("ide_table_name"), weight = 3, search = "fuzzy" },
	{ label = mod:localize("ide_table_description"), weight = 3, search = "words" },
	{ label = mod:localize("ide_table_type"), weight = 3 },
}

---@type table<string, TableModel>
local MODELS = {
	problems = { id = "problems", always_open = true, empty_text = mod:localize("ide_problems_empty") },
	scope = { id = "scope", columns = DOCS_COLUMNS, hide_headings = true, searchable = true },
	globals = { id = "globals", columns = DOCS_COLUMNS, hide_headings = true, searchable = true },
	types = { id = "types", columns = DOCS_COLUMNS, hide_headings = true, searchable = true },
	hotkeys = {
		id = "hotkeys",
		columns = {
			{ label = mod:localize("ide_table_name"), weight = 1, search = "fuzzy" },
			{ label = mod:localize("ide_table_combination"), weight = 2 },
		},
		hide_headings = true,
		searchable = true,
		rows = HOTKEY_ROWS,
	},
}
for _, model in pairs(MODELS) do
	model.view = { scroll = 0, accum = 0, open = {} }
	model.rows = model.rows or {}
end

---@class IdeTabsModel
---@field script_rows table[]   a ScriptList.collect() result
---@field scope string[]|nil    the body's parameters, for Scope
---@field node_type table|nil   ...and the node type whose `value` / `style` it lists
---@field functions WorkspaceFunctionRecord[]|nil  the workspace functions `workspace` lists, for Globals

---@class IdeTabsLayout
---@field strip Rect        the rule and the tab row
---@field tabs Rect[]       one per TABS entry
---@field search Rect|nil   the search box, while the open table is searchable
---@field content Rect      the open tab's box, inside its padding; zero height when folded
---@field active string|nil the open tab's id
---@field table TableLayout|nil  the open tab's table
---@field h number

local IdeTabs = {}

---@type IdeTabsLayout
local L = {
	strip = rect(),
	tabs = {},
	content = rect(),
}
local SEARCH_RECT = rect()
for i = 1, #TABS do
	L.tabs[i] = rect()
end

---@return string|nil
function IdeTabs.active()
	return mod:get(SETTING) or nil
end

local SEARCH_CTRL = {
	token = SEARCH_TOKEN,

	plain = true,
	get = function()
		local model = MODELS[IdeTabs.active() or ""]
		return model and model.view.query or ""
	end,
	set = function(text)
		local model = MODELS[IdeTabs.active() or ""]
		if model then
			model.view.query = text ~= "" and text or nil
		end
	end,
}

---@param model TableModel
---@return string|nil
local function query_of(model)
	if TextEdit.is_focused(SEARCH_TOKEN) then
		return TextEdit.text()
	end
	return model.view.query
end

local BAND = {}

local _problems_from, _problems = nil, {}

---@param rows table[]  a ScriptList.collect() result
---@return TableRow[]
local function problem_rows(rows)
	if rows == _problems_from then
		return _problems
	end
	local out, count = {}, 0
	local workspace, block, node = nil, nil, nil
	for i = 1, #rows do
		local row = rows[i]
		if row.error then
			local key = row.kind
				.. ":"
				.. tostring(row.key or row.bi)
				.. ":"
				.. tostring(row.ni)
				.. ":"
				.. tostring(row.label)
			---@type TableRow
			local entry = { key = key, cells = { row.label }, icon = ScriptList.icon(row), children = {} }
			if row.kind == "workspace" then
				workspace, block, node = entry, nil, nil
				out[#out + 1] = entry
			elseif row.kind == "block" then
				block, node = entry, nil
				table.insert(workspace.children, entry)
			elseif row.kind == "node" then
				node = entry
				table.insert(block.children, entry)
			elseif row.kind == "script" then
				count = count + 1

				local line, message = IdeTarget.split_error(row.error, row.target.block_script and 0 or 1)
				entry.cells[1] = { text = row.label, color = COLOR.ERROR }
				entry.script, entry.on_click = row, pick_problem
				entry.children[1] = {
					key = key .. ":error",

					cells = {
						{ text = (line and (line .. ": ") or "") .. message:match("^[^\n]*"), color = COLOR.ERROR },
					},
					script = row,
					on_click = pick_problem,
				}

				table.insert(((row.workspace_function and workspace) or (row.ni and node) or block).children, entry)
			end
		end
	end
	if count ~= PROBLEMS_TAB.count or PROBLEMS_TAB.label == "" then
		PROBLEMS_TAB.count = count
		PROBLEMS_TAB.label = PROBLEMS_LABEL .. " ( " .. count .. " )"
		PROBLEMS_TAB.label_active = underlined(PROBLEMS_TAB.label)
	end
	_problems_from, _problems = rows, out
	return out
end

---@param ui_renderer table|nil
---@param label string
---@return number
local function tab_width(ui_renderer, label)
	local label_w = ui_renderer and TextMetrics.measure(ui_renderer, label, false, FONT_SIZE) or TAB_FALLBACK_W
	return math.ceil(label_w) + TAB_PAD * 2
end

---@return number
function IdeTabs.height()
	return TAB_H + (IdeTabs.active() and CONTENT_H or 0)
end

---@param model IdeTabsModel
---@param x number
---@param y number
---@param w number
---@param ui_renderer table|nil
---@return IdeTabsLayout
function IdeTabs.prepare(model, x, y, w, ui_renderer)
	MODELS.problems.rows = problem_rows(model.script_rows)
	local active = IdeTabs.active()

	set(L.strip, x, y, w, TAB_H)
	local band = Band.reset(BAND, x, w, CONTENT_PAD_X - 8, 0)
	for i = 1, #TABS do
		local tab_w = tab_width(ui_renderer, TABS[i].label)
		set(L.tabs[i], Band.left(band, tab_w), y + 1, tab_w, TAB_H - 1)
	end

	local content_h = active and (CONTENT_H - CONTENT_PAD_Y * 2) or 0
	local content = L.content
	set(content, x + CONTENT_PAD_X, y + TAB_H + CONTENT_PAD_Y, w - CONTENT_PAD_X * 2, content_h)

	local table_model = active and MODELS[active]
	if active == "scope" or active == "globals" or active == "types" then
		table_model.rows = DocsTree.rows(model, active ~= "scope" and active or nil)
	end
	L.search = nil
	if table_model and table_model.searchable then
		L.search = set(SEARCH_RECT, Band.right(band, SEARCH_W, 8), y + (TAB_H - SEARCH_H) / 2, SEARCH_W, SEARCH_H)
	end
	L.table = table_model
			and Table.prepare(
				table_model,
				query_of(table_model),
				content.x,
				content.y,
				content.w,
				content.h,
				ui_renderer
			)
		or nil

	L.active = active
	L.h = TAB_H + (active and CONTENT_H or 0)
	return L
end

---@param d Draw
---@param tab IdeTab
---@param r Rect
---@param z number
---@param is_active boolean
---@return boolean pressed
local function draw_tab(d, tab, r, z, is_active)
	local hovered, _, _, pressed = CursorState.test(d, tab.press_id, r.x, r.y, r.w, r.h, z)
	local color = (is_active or hovered) and COLOR.TAB_ACTIVE or COLOR.TAB
	d:text_center(is_active and tab.label_active or tab.label, FONT_SIZE, r.x, r.y, z + 1, r.w, r.h, color)
	return pressed
end

---@class IdeTabsCtx
---@field on_pick_script fun(row: table)  a problem was pressed
---@field press_textbox fun(ctrl: table, box: table, cx: number, cy: number, is_numeric: boolean)

local TABLE_OPTS = {
	scroll_thumb_color = { 255, 55, 60, 71 },
	scroll_thumb_track_color = { 0, 0, 0, 0 },
}

---@param d Draw
---@param lay IdeTabsLayout
---@param z number
---@param ctx IdeTabsCtx
function IdeTabs.draw(d, lay, z, ctx)
	_ctx = ctx
	local strip = lay.strip
	d:rect(strip.x, strip.y, z, strip.w, 1, COLOR.RULE)

	local active = lay.active
	for i = 1, #TABS do
		local tab = TABS[i]
		local is_active = tab.id == active
		if draw_tab(d, tab, lay.tabs[i], z, is_active) then

			TextEdit.commit()
			mod:set(SETTING, not is_active and tab.id or false)
		end
	end

	local search = lay.search
	if search then
		local focused = TextEdit.is_focused(SEARCH_TOKEN)
		if TextInput.draw(d, SEARCH_CTRL, search, focused, z + 1, SEARCH_OPTS) then
			ctx.press_textbox(SEARCH_CTRL, search, d.cx, d.cy, false)
		end
	end

	if lay.table then
		Table.draw(d, lay.table, z, TABLE_OPTS)
	elseif active == "vibe_code" then
		local box = lay.content
		d:text_left(PLACEHOLDER_LABEL, FONT_SIZE, box.x, box.y, z + 1, box.w, Table.ROW_H, COLOR.TAB)
	end
end

mod.hud_studio_ide_tabs_component = IdeTabs

return IdeTabs
