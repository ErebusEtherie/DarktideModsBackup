---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_help_controller then
	return mod.hud_studio_help_controller
end

local HelpLayout = mod:core(mod.hud_studio_help_layout, "hud/editor/elements/help/help_layout")
local HelpPanel = mod:core(mod.hud_studio_help_panel_component, "hud/editor/elements/help/help_panel")
local Markdown = mod:core(mod.hud_studio_help_markdown, "hud/editor/elements/help/help_markdown")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local HelpSearch = mod:core(mod.hud_studio_help_search, "hud/editor/elements/help/help_search")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Link = mod:core(mod.hud_studio_link_component, "hud/editor/elements/link/link")

local File = mod.dl.file

local DOCS_DIR = "scripts/docs"
local INDEX_FILE = "index.md"

local LAST_ARTICLE = "help_last_article"

local LAST_SCROLL = "help_last_scroll"

local WHEEL_ROWS = 3

local TREE_WHEEL_ROWS = 2

local WRAP_SLACK = 12
local SEARCH_TOKEN = "help/search"

local PATH_SEPARATOR = " " .. mod.dl.icons.icons.caret_right .. " "

local HIT_CONTEXT_ROWS = 2

---@type HelpMarkdownColors
local INLINE_COLORS = {
	code = { 255, 100, 255, 255 },
	underline = { 255, 255, 150, 75 },
	link = Link.COLOR,
}

local MATCH_COLOR = INLINE_COLORS.underline

---@type HelpMarkdownRow[]
local NO_ROWS = {}
---@type HelpResultRow[]
local NO_RESULTS = {}
---@type any[]
local NO_SPANS = {}

---@class HelpResultRow  one hit as the panel draws it: rich text, the matched letters coloured
---@field path string
---@field snippet string?  cut to the body's width

---@class HelpEntry : HelpIndexEntry
---@field collapsed boolean?  folder only: its children are folded away
---@field blocks HelpMarkdownBlock[]?  article only: parsed the first time it is opened

---@class HelpState : ScrollView
---@field visible HelpEntry[]  the tree rows showing: every entry not under a collapsed folder
---@field tree_view ScrollView  the scroll over `visible`, in tree rows
---@field reveal_selected boolean?  the open article was not picked off the tree: scroll the tree to it
---@field selected HelpEntry?  the open article
---@field rows HelpMarkdownRow[]?
---@field rows_article HelpEntry?  what `rows` was laid out from...
---@field rows_width number?       ...and at what width
---@field has_scrollbar boolean?   the open article overflows the body...
---@field scrollbar_article HelpEntry?  ...as settled for this article
---@field search string?  the search box's value; nil is no search
---@field search_ctrl FormControl
---@field results_open boolean?  the body shows the hits, not the article
---@field hits HelpSearchHit[]?
---@field hit_words string[]?
---@field hits_query string?  what `hits` was searched for
---@field result_rows HelpResultRow[]?
---@field result_rows_hits HelpSearchHit[]?  what `result_rows` was built from...
---@field result_rows_width number?          ...and at what width
---@field hit_block HelpMarkdownBlock?  the block the picked hit matched, tinted in the open article
---@field hit_rows HelpMarkdownRow[]?  the rows `hit_first` / `hit_last` index
---@field hit_first integer?
---@field hit_last integer?
---@field pending_scroll boolean?  a hit was picked: scroll to it once its article is laid out
---@field back HelpBackStep[]  the articles left, oldest first: Mouse 4 walks them back
---@field forward HelpBackStep[]  the articles Mouse 4 left, latest last: Mouse 5 walks them again

---@class HelpBackStep
---@field entry HelpEntry
---@field scroll number

---@class HelpCtx
---@field state HelpState?
---@field panel EditorPanel
---@field lay HelpLayoutRects?
---@field ui UIRenderer?  for measuring the wrap
---@field press_textbox fun(ctrl: FormControl, box: Rect, cx: number, cy: number, is_numeric: boolean)
---@field close fun()

---@class HelpController
local HelpController = {}

---@return string  the docs folder, trailing separator included
local function docs_dir()
	return File.mods(mod:get_name() .. "/" .. DOCS_DIR)
end

---@type HelpEntry[]?
local _entries = nil

---@return HelpEntry[]
local function entries()
	if not _entries then
		_entries = Markdown.parse_index(File.read(docs_dir() .. INDEX_FILE) or "")
	end
	return _entries
end

---@return HelpEntry[]
local function visible_entries()
	local visible = {}

	local collapsed_depth = nil

	for _, entry in ipairs(entries()) do
		if collapsed_depth and entry.depth <= collapsed_depth then
			collapsed_depth = nil
		end
		if not collapsed_depth then
			visible[#visible + 1] = entry
			if entry.collapsed then
				collapsed_depth = entry.depth
			end
		end
	end

	return visible
end

---@param article HelpEntry
---@return HelpMarkdownBlock[]
local function blocks_of(article)
	if not article.blocks then
		article.blocks = Markdown.parse(File.read(docs_dir() .. article.file) or "", INLINE_COLORS, article.file)
		table.insert(article.blocks, 1, { kind = "heading", content = article.title, level = 1 })
	end
	return article.blocks
end

---@param target string
---@return HelpEntry? entry
---@return HelpMarkdownBlock? block
local function find_target(target)
	local file, anchor = target:match("^([^#]*)#?(.*)$")
	for _, entry in ipairs(entries()) do
		if entry.file == file then
			if anchor == "" then
				return entry, nil
			end
			for _, block in ipairs(blocks_of(entry)) do
				if block.kind == "heading" and Markdown.anchor(block.content) == anchor then
					return entry, block
				end
			end
			return nil, nil
		end
	end
	return nil, nil
end

---@type HelpSearchIndex?
local _index = nil

---@return HelpSearchIndex
local function search_index()
	if not _index then
		_index = HelpSearch.build(entries(), blocks_of, PATH_SEPARATOR)
	end
	return _index
end

---@param state HelpState
---@return boolean
local function showing_results(state)
	return state.results_open == true and state.search ~= nil
end

---@param state HelpState
---@param limit integer
---@return HelpSearchHit[]
local function hits_of(state, limit)
	if state.hits_query ~= state.search then
		state.hits, state.hit_words = HelpSearch.run(search_index(), state.search, limit)
		state.hits_query = state.search
	end
	return state.hits
end

---@param state HelpState
---@param hits HelpSearchHit[]
---@param width number
---@param ui_renderer UIRenderer?
---@return HelpResultRow[]
local function result_rows_of(state, hits, width, ui_renderer)

	if not ui_renderer then
		return NO_RESULTS
	end

	if state.result_rows_hits ~= hits or state.result_rows_width ~= width then
		local result_rows = {}
		for hit_index, hit in ipairs(hits) do

			local snippet = hit.snippet and TextMetrics.ellipsize(ui_renderer, hit.snippet, width, HelpPanel.TEXT_SIZE)
			result_rows[hit_index] = {
				path = HelpSearch.highlight(hit.path, hit.positions, MATCH_COLOR),
				snippet = snippet and HelpSearch.highlight(
					snippet,
					HelpSearch.word_positions(snippet, hit.words or state.hit_words),
					MATCH_COLOR
				),
			}
		end
		state.result_rows = result_rows
		state.result_rows_hits, state.result_rows_width = hits, width
	end

	return state.result_rows
end

---@param state HelpState
---@param rows HelpMarkdownRow[]
local function locate_hit(state, rows)
	if state.hit_rows == rows then
		return
	end
	state.hit_rows = rows
	state.hit_first, state.hit_last = nil, nil

	local block = state.hit_block
	if not block then
		return
	end
	for row_index, row in ipairs(rows) do
		if state.hit_first then

			if row.block or row.kind == "blank" then
				break
			end
			state.hit_last = row_index
		elseif row.block == block then
			state.hit_first, state.hit_last = row_index, row_index
		end
	end
end

---@param spans HelpLinkSpan[]|false|nil
local function mark_missing(spans)
	for _, span in ipairs(spans or NO_SPANS) do
		span.missing = not Link.is_url(span.target) and find_target(span.target) == nil
	end
end

---@param state HelpState
---@param width number
---@param ui_renderer UIRenderer?
---@return HelpMarkdownRow[]
local function rows_of(state, width, ui_renderer)
	local article = state.selected

	if not article or not ui_renderer then
		return NO_ROWS
	end

	if state.rows_article ~= article or state.rows_width ~= width then
		state.rows = Markdown.layout(blocks_of(article), width, ui_renderer, HelpPanel.TEXT_SIZE)
		state.rows_article, state.rows_width = article, width

		for _, row in ipairs(state.rows) do
			mark_missing(row.links)
			for _, spans in ipairs(row.cell_links or NO_SPANS) do
				mark_missing(spans)
			end
		end
	end

	return state.rows
end

---@param target HelpEntry?
local function unfold_only(target)
	local folder_at_depth = {}

	for _, entry in ipairs(entries()) do
		if not entry.file then
			entry.collapsed = true
			folder_at_depth[entry.depth] = entry
		end
		if entry == target then
			for depth = 0, entry.depth - (entry.file and 1 or 0) do
				if folder_at_depth[depth] then
					folder_at_depth[depth].collapsed = nil
				end
			end
		end
	end
end

---@return HelpState
function HelpController.open()
	local last = mod:get(LAST_ARTICLE)
	local selected = nil

	for _, entry in ipairs(entries()) do
		if entry.file and (entry.file == last or not selected) then
			selected = entry
		end
	end

	unfold_only(selected)

	local scroll = selected and selected.file == last and mod:get(LAST_SCROLL) or 0

	---@type HelpState
	local state = {
		visible = visible_entries(),
		tree_view = { scroll = 0, accum = 0 },
		reveal_selected = true,
		selected = selected,
		scroll = scroll,
		accum = 0,
		back = {},
		forward = {},
	}
	state.search_ctrl = {
		token = SEARCH_TOKEN,

		plain = true,
		get = function()
			return state.search or ""
		end,

		set = function(text)
			local value = text ~= "" and text or nil
			if value == state.search then
				return
			end
			state.search = value
			state.results_open = value ~= nil
		end,
	}

	return state
end

function HelpController.close()
	TextEdit.commit_if(SEARCH_TOKEN)
end

---@param ctx HelpCtx
---@return HelpLayoutRects?  nil when the panel is shut
function HelpController.layout(ctx)
	local state = ctx.state
	if not state then
		return nil
	end

	local panel = ctx.panel
	local tree_rows = state.visible
	local tree_view = state.tree_view

	if state.reveal_selected then
		state.reveal_selected = nil
		for index, entry in ipairs(tree_rows) do
			if entry == state.selected then
				tree_view.scroll = HelpLayout.reveal(tree_rows, tree_view.scroll, index)
				tree_view.accum = 0
				break
			end
		end
	end

	if TextEdit.is_focused(SEARCH_TOKEN) then
		local typed = TextEdit.text()
		if typed ~= (state.search or "") then
			state.search_ctrl.set(typed)
		end
	end

	if showing_results(state) then
		local results_lay = HelpLayout.layout(panel.x, panel.y, panel.w, tree_rows, false, tree_view.scroll)

		local hits = hits_of(state, math.floor(results_lay.visible_rows / results_lay.result_rows))
		tree_view.scroll = results_lay.tree_scroll
		results_lay.rows = NO_ROWS
		results_lay.max_scroll = 0
		results_lay.results = result_rows_of(state, hits, results_lay.body.w - WRAP_SLACK, ctx.ui)
		return results_lay
	end

	if state.scrollbar_article ~= state.selected and ctx.ui then
		local full = HelpLayout.layout(panel.x, panel.y, panel.w, tree_rows, false, tree_view.scroll)
		state.has_scrollbar = Markdown.max_scroll(rows_of(state, full.body.w - WRAP_SLACK, ctx.ui), full.visible_rows)
			> 0
		state.scrollbar_article = state.selected
	end

	local lay = HelpLayout.layout(panel.x, panel.y, panel.w, tree_rows, state.has_scrollbar, tree_view.scroll)
	tree_view.scroll = lay.tree_scroll
	lay.results = nil
	lay.rows = rows_of(state, lay.body.w - WRAP_SLACK, ctx.ui)
	lay.max_scroll = Markdown.max_scroll(lay.rows, lay.visible_rows)
	locate_hit(state, lay.rows)

	if ctx.ui then
		local picked = state.pending_scroll
		if picked then
			state.scroll = math.max((state.hit_first or 1) - 1 - HIT_CONTEXT_ROWS, 0)
			state.pending_scroll = nil
		end
		Scroll.clamp(state, lay.max_scroll)
		if picked then
			mod:set(LAST_SCROLL, state.scroll)
		end
	end

	return lay
end

---@param stack HelpBackStep[]
---@param state HelpState
local function push_current(stack, state)
	if state.selected then
		stack[#stack + 1] = { entry = state.selected, scroll = state.scroll }
	end
end

---@param state HelpState
local function remember(state)
	push_current(state.back, state)
	table.clear(state.forward)
end

---@param state HelpState
---@param index integer  into `state.visible`
function HelpController.press(state, index)
	local entry = state.visible[index]
	if not entry then
		return
	end

	if not entry.file then
		if entry.collapsed then
			unfold_only(entry)
		else
			entry.collapsed = true
		end
		state.visible = visible_entries()
	else
		state.results_open = false
		if state.selected ~= entry then
			remember(state)
			state.selected = entry
			state.scroll = 0
			state.accum = 0
			state.hit_block, state.hit_rows = nil, nil
			mod:set(LAST_ARTICLE, entry.file)
			mod:set(LAST_SCROLL, 0)
		end
	end
end

---@param state HelpState
---@param entry HelpEntry
---@param block HelpMarkdownBlock?
local function show(state, entry, block)
	if state.selected ~= entry then
		remember(state)
	end
	state.selected = entry
	unfold_only(entry)
	state.visible = visible_entries()
	state.results_open = false
	state.hit_block, state.hit_rows = block, nil
	state.pending_scroll = true
	state.reveal_selected = true
	state.scroll = 0
	state.accum = 0
	mod:set(LAST_ARTICLE, entry.file)
	mod:set(LAST_SCROLL, 0)
end

---@param state HelpState
---@param from HelpBackStep[]
---@param to HelpBackStep[]
local function step_through(state, from, to)
	if showing_results(state) then
		state.results_open = false
		return
	end
	local step = table.remove(from)
	if not step then
		return
	end
	push_current(to, state)
	state.selected = step.entry
	unfold_only(step.entry)
	state.visible = visible_entries()
	state.hit_block, state.hit_rows = nil, nil
	state.reveal_selected = true
	state.scroll = step.scroll
	state.accum = 0
	mod:set(LAST_ARTICLE, step.entry.file)
	mod:set(LAST_SCROLL, step.scroll)
end

---@param state HelpState
function HelpController.go_back(state)
	step_through(state, state.back, state.forward)
end

---@param state HelpState
function HelpController.go_forward(state)
	step_through(state, state.forward, state.back)
end

---@param state HelpState
---@param index integer  into `state.hits`
function HelpController.pick(state, index)
	local hit = state.hits and state.hits[index]
	if hit then
		show(state, hit.entry, hit.block)
	end
end

---@param state HelpState
---@param target string  docs-root path, optional "#anchor": "concepts/blocks.md#a-heading"
---@return boolean found  false = no such article or heading; nothing changed
function HelpController.open_at(state, target)
	local entry, block = find_target(target)
	if entry then
		show(state, entry, block)
	end
	return entry ~= nil
end

---@param ctx HelpCtx
---@param d Draw
---@return boolean moved
function HelpController.handle_scroll(ctx, d)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return false
	end
	if Scroll.wheel(d, state.tree_view, lay.tree_max_scroll, TREE_WHEEL_ROWS) then
		return true
	end
	if showing_results(state) then
		return false
	end
	if not Scroll.wheel(d, state, lay.max_scroll or 0, WHEEL_ROWS) then
		return false
	end
	mod:set(LAST_SCROLL, state.scroll)
	return true
end

---@type HelpCtx
local _ctx
---@type Draw
local _d

---@type HelpPanelCtx
local PANEL_CTX = {
	on_press = function(index)
		HelpController.press(_ctx.state, index)
	end,
	on_pick = function(index)
		HelpController.pick(_ctx.state, index)
	end,
	on_follow = function(target)
		HelpController.open_at(_ctx.state, target)
	end,
	on_press_search = function(box)
		local state = _ctx.state
		_ctx.press_textbox(state.search_ctrl, box, _d.cx, _d.cy, false)

		state.results_open = state.search ~= nil
	end,
	on_close_panel = function()
		_ctx.close()
	end,
}

---@param d Draw
---@param ctx HelpCtx
---@param z number
function HelpController.draw(d, ctx, z)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return
	end

	_ctx, _d = ctx, d
	PANEL_CTX.entries = state.visible
	PANEL_CTX.selected = state.selected
	PANEL_CTX.scroll_view = state
	PANEL_CTX.tree_view = state.tree_view
	PANEL_CTX.search_ctrl = state.search_ctrl
	PANEL_CTX.search_focused = TextEdit.is_focused(SEARCH_TOKEN)
	PANEL_CTX.results = lay.results
	PANEL_CTX.hit_first, PANEL_CTX.hit_last = state.hit_first, state.hit_last

	HelpPanel.draw(d, ctx.panel, z, lay, PanelHeader.dragging(d, ctx.panel), PANEL_CTX)
end

mod.hud_studio_help_controller = HelpController

return HelpController
