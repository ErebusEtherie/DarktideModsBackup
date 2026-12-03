---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_material_browser_controller then
	return mod.hud_studio_material_browser_controller
end

local MaterialBrowserLayout =
	mod:core(mod.hud_studio_material_browser_layout, "hud/editor/elements/material_browser/material_browser_layout")
local MaterialBrowserPanel = mod:core(
	mod.hud_studio_material_browser_panel_component,
	"hud/editor/elements/material_browser/material_browser_panel"
)
local BrowserLoader = mod:core(mod.hud_studio_browser_loader, "assets/browser_loader")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")

local try_localize = mod.dl.loc_helpers.try_localize
local prettify = mod.dl.str.prettify

local LAST_CAT = "browser_last_cat"
local LAST_SCROLL = "browser_last_scroll_row"
local LAST_SEARCH = "browser_last_search"
local SEARCH_TOKEN = "material_browser/search"

local SECTIONS = { "materials", "textures" }
local COLLAPSED = { materials = "browser_collapsed_materials", textures = "browser_collapsed_textures" }

local HEADINGS = { materials = { section = "materials" }, textures = { section = "textures" } }

local WINDOW_ROWS = 20

local SEARCH_MIN_LENGTH = 3
local SEARCH_MAX_HITS = 50

local HEADING_HEIGHT = 1

local NO_SPANS = {}

---@class MaterialBrowserCategory
---@field id string        the category id, also its localization key
---@field label string     localized caption for the button
---@field mats table[]     grid cells: a material path, a `{ group = loc_key }` heading, or

---@field paths string[]   just the material paths, for loading / counting / lookup
---@field row_heights number[]  each grid row's height as a fraction of a square tile (see build_cat)
---@field spans table<integer, integer>  `mats` index -> cells that tile covers across; absent is 1
---@field section string   the sidebar section it sits under ("materials" | "textures")
---@field windowed boolean? load only the rows around the scroll position (see WINDOW_ROWS)
---@field search_paths string[]?  `paths` in search form, filled by the first search

---@class MaterialBrowserState : ScrollView
---@field cat integer         index into the category array
---@field scroll integer      grid rows scrolled off the top
---@field accum number        fractional wheel delta not yet worth a whole row
---@field search string?      the search box's value; nil is no search
---@field hits table[]?       the grid cells visible_mats last built
---@field hit_heights number[]?  `hits`' row heights
---@field hit_spans table<integer, integer>?  `hits`' spans
---@field hits_key any        the cat or "?"..query `hits` was built for
---@field hits_row integer?   the scroll row a windowed category's load was built for
---@field cat_view ScrollView the sidebar's scroll, in rows
---@field rows table[]?       the sidebar rows (see sidebar_rows); nil = rebuild

---@class MaterialBrowserCtx
---@field state MaterialBrowserState?      nil when the browser is closed
---@field cats MaterialBrowserCategory[]   every category, in column order
---@field panel table              the floating panel box { id, title, x, y, w }
---@field lay BrowserLayout?       this frame's geometry, nil before the first layout
---@field current string?          the value being picked for, marked in the grid
---@field close fun()              close the panel and release its preview packages
---@field assign fun(material: string)  write the material onto the selected node and persist
---@field press_textbox fun(ctrl: table, box: Rect, cx: number, cy: number, is_numeric: boolean)

---@class MaterialBrowserController
local MaterialBrowserController = {}

---@param id string
---@param entry table   the raw category table (array of paths + named group tables)
---@param section string  the sidebar section it goes under
---@param windowed boolean?  see MaterialBrowserCategory.windowed
---@return MaterialBrowserCategory
function MaterialBrowserController.build_cat(id, entry, section, windowed)
	local cols = MaterialBrowserLayout.COLS
	local mats, paths, row_heights, spans = {}, {}, {}, {}
	local function end_row()
		while #mats % cols ~= 0 do
			mats[#mats + 1] = false
		end
	end
	---@param item string|table  a material path, or `{ path, tile_span?, tile_height? }`
	---@param list table  the category or group `item` sits in
	local function add(item, list)
		local tile = type(item) == "table" and item or list
		local span = math.min(tile.tile_span or list.tile_span or entry.tile_span or 1, cols)
		local height = tile.tile_height or list.tile_height or entry.tile_height or 1
		local row_used = #mats % cols
		if row_used > 0 and (row_used + span > cols or row_heights[#row_heights] ~= height) then
			end_row()
		end
		if #mats % cols == 0 then
			row_heights[#row_heights + 1] = height
		end
		local path = type(item) == "table" and item[1] or item
		mats[#mats + 1] = path
		paths[#paths + 1] = path
		if span > 1 then
			spans[#mats] = span
		end
		for _ = 2, span do
			mats[#mats + 1] = false
		end
	end
	for i = 1, #entry do
		add(entry[i], entry)
	end
	local groups = {}
	for key, list in pairs(entry) do
		if type(key) == "string" and type(list) == "table" then
			groups[#groups + 1] = key
		end
	end
	table.sort(groups)
	for i = 1, #groups do
		local key = groups[i]

		end_row()
		row_heights[#row_heights + 1] = HEADING_HEIGHT
		mats[#mats + 1] = { group = key }
		end_row()
		local list = entry[key]
		for j = 1, #list do
			add(list[j], list)
		end
	end
	return {
		id = id,
		label = try_localize(id, prettify),
		mats = mats,
		paths = paths,
		row_heights = row_heights,
		spans = spans,
		section = section,
		windowed = windowed,
	}
end

---@param ctx MaterialBrowserCtx
---@return (table|integer)[]
function MaterialBrowserController.sidebar_rows(ctx)
	local state = ctx.state
	if state.rows then
		return state.rows
	end
	local rows = {}
	for s = 1, #SECTIONS do
		local section = SECTIONS[s]
		rows[#rows + 1] = HEADINGS[section]
		if not mod:get(COLLAPSED[section]) then
			for i = 1, #ctx.cats do
				if ctx.cats[i].section == section then
					rows[#rows + 1] = i
				end
			end
		end
	end
	state.rows = rows
	return rows
end

---@param section string
---@return boolean
function MaterialBrowserController.is_collapsed(section)
	return mod:get(COLLAPSED[section]) == true
end

---@param ctx MaterialBrowserCtx
---@param section string
function MaterialBrowserController.toggle_section(ctx, section)
	mod:set(COLLAPSED[section], not MaterialBrowserController.is_collapsed(section))
	ctx.state.rows = nil
end

---@param ctx MaterialBrowserCtx
---@return MaterialBrowserCategory|nil
function MaterialBrowserController.cur_cat(ctx)
	return ctx.state and ctx.cats[ctx.state.cat]
end

---@param text string
---@return string
local function search_form(text)
	return (string.gsub(string.lower(text), "[_%-%s]+", " "))
end

---@param state MaterialBrowserState
---@return string?
local function active_query(state)
	local query = state.search and search_form(state.search)
	return query and #query >= SEARCH_MIN_LENGTH and query or nil
end

---@param cats MaterialBrowserCategory[]
---@param query string  already in search_form
---@return string[]
local function search_paths(cats, query)
	local name_hits, folder_hits, seen = {}, {}, {}
	for c = 1, #cats do
		local cat = cats[c]

		cat.search_paths = cat.search_paths or {}
		local cat_paths = cat.paths
		for i = 1, #cat_paths do
			local path = cat_paths[i]
			local searchable = cat.search_paths[i] or search_form(path)
			cat.search_paths[i] = searchable
			local at = not seen[path] and string.find(searchable, query, 1, true)
			if at then
				seen[path] = true
				local hits = string.find(searchable, "/", at + #query, true) and folder_hits or name_hits
				hits[#hits + 1] = path
			end
		end
	end
	local hits = {}
	for i = 1, math.min(#name_hits, SEARCH_MAX_HITS) do
		hits[i] = name_hits[i]
	end
	for i = 1, #folder_hits do
		if #hits >= SEARCH_MAX_HITS then
			break
		end
		hits[#hits + 1] = folder_hits[i]
	end
	return hits
end

---@param mats table[]
---@param row integer
---@return string[]
local function window_paths(mats, row)
	local cols = MaterialBrowserLayout.COLS
	local paths = {}
	for i = row * cols + 1, math.min(#mats, (row + WINDOW_ROWS) * cols) do
		if type(mats[i]) == "string" then
			paths[#paths + 1] = mats[i]
		end
	end
	return paths
end

---@param ctx MaterialBrowserCtx
---@return table[]
function MaterialBrowserController.visible_mats(ctx)
	local state = ctx.state
	local query = active_query(state)
	local key = query and ("?" .. query) or state.cat
	local cat = ctx.cats[state.cat]
	local row = (not query and cat.windowed) and (state.scroll or 0) or nil
	if state.hits_key ~= key or state.hits_row ~= row then
		local hits, paths, row_heights, spans = cat.mats, cat.paths, cat.row_heights, cat.spans
		if query then
			hits = search_paths(ctx.cats, query)
			paths = hits
			row_heights, spans = {}, NO_SPANS
			for r = 1, math.ceil(#hits / MaterialBrowserLayout.COLS) do
				row_heights[r] = 1
			end
		elseif row then
			paths = window_paths(hits, row)
		end

		BrowserLoader.load_set(paths)
		state.hits, state.hits_key, state.hits_row = hits, key, row
		state.hit_heights, state.hit_spans = row_heights, spans
	end
	return state.hits
end

---@param state MaterialBrowserState
---@return table ctrl
function MaterialBrowserController.search_ctrl(state)
	return {
		token = SEARCH_TOKEN,
		plain = true,
		get = function()
			return state.search or ""
		end,
		set = function(text)
			state.search = text ~= "" and text or nil
			state.scroll = 0
			state.accum = 0
		end,
	}
end

---@param cats MaterialBrowserCategory[]
---@param material string|nil   the node's current material; any non-string is treated as unset
---@return integer|nil
function MaterialBrowserController.cat_index_of(cats, material)
	if type(material) ~= "string" or material == "" then
		return nil
	end
	for i = 1, #cats do
		local mats = cats[i].paths
		for j = 1, #mats do
			if mats[j] == material then
				return i
			end
		end
	end
	return nil
end

---@param ctx MaterialBrowserCtx
---@return BrowserLayout|nil  nil when the browser is shut or its category has gone away
function MaterialBrowserController.layout(ctx)
	if not ctx.state then
		return nil
	end
	local cat = MaterialBrowserController.cur_cat(ctx)
	if not cat then
		return nil
	end

	local state = ctx.state
	if TextEdit.is_focused(SEARCH_TOKEN) then
		local typed = TextEdit.text()
		if typed ~= (state.search or "") then
			MaterialBrowserController.search_ctrl(state).set(typed)
		end
	end
	local panel = ctx.panel
	local cat_view = state.cat_view
	local lay = MaterialBrowserLayout.layout(
		panel.x,
		panel.y,
		panel.w,
		#MaterialBrowserController.sidebar_rows(ctx),
		cat_view.scroll or 0
	)
	cat_view.scroll = lay.row_scroll
	MaterialBrowserController.visible_mats(ctx)
	local row_heights = state.hit_heights
	lay.grid_rows = #row_heights
	lay.max_scroll = MaterialBrowserLayout.max_scroll(lay.grid, row_heights)
	MaterialBrowserLayout.place_tiles(lay, row_heights, Scroll.clamp(state, lay.max_scroll))
	return lay
end

---@param state MaterialBrowserState
function MaterialBrowserController.remember(state)
	mod:set(LAST_CAT, state.cat)
	mod:set(LAST_SCROLL, state.scroll)
	mod:set(LAST_SEARCH, state.search)
end

---@param ctx MaterialBrowserCtx
---@param material string|nil  the node's current material, or nil when it has none
---@return MaterialBrowserState
function MaterialBrowserController.open(ctx, material)

	if ctx.state then
		MaterialBrowserController.remember(ctx.state)
	end

	local ci = mod:get(LAST_CAT) or MaterialBrowserController.cat_index_of(ctx.cats, material) or 1
	if not ctx.cats[ci] then
		ci = 1
	end

	local scroll = (ci == mod:get(LAST_CAT) and mod:get(LAST_SCROLL)) or 0
	return {
		cat = ci,
		scroll = scroll,
		accum = 0,
		search = mod:get(LAST_SEARCH),
		cat_view = { scroll = 0, accum = 0 },
	}
end

---@param ctx MaterialBrowserCtx
function MaterialBrowserController.close(ctx)
	if ctx.state then
		MaterialBrowserController.remember(ctx.state)
	end
	BrowserLoader.release_all()
end

---@param ctx MaterialBrowserCtx
---@param ci integer  index of the category to open
function MaterialBrowserController.select_cat(ctx, ci)
	local state = ctx.state
	if not state or state.cat == ci then
		return
	end
	state.cat = ci
	state.scroll = 0
	state.accum = 0
end

---@param ctx MaterialBrowserCtx
---@param d Draw
---@return boolean moved
function MaterialBrowserController.handle_scroll(ctx, d)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return false
	end
	local n_rows = #MaterialBrowserController.sidebar_rows(ctx)
	if Scroll.wheel(d, state.cat_view, MaterialBrowserLayout.max_sidebar_scroll(n_rows, lay.sidebar_rows), 2) then
		return true
	end
	if not Scroll.wheel(d, state, lay.max_scroll or 0, 4) then
		return false
	end
	MaterialBrowserController.remember(state)
	return true
end

---@param d Draw
---@param ctx MaterialBrowserCtx
---@param z number
function MaterialBrowserController.draw(d, ctx, z)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return
	end

	local cat = MaterialBrowserController.cur_cat(ctx)
	local mats = MaterialBrowserController.visible_mats(ctx)
	local title =
		mod:localize("panel_texture_browser_title_dynamic", cat.label, active_query(state) and #mats or #cat.paths)
	MaterialBrowserPanel.draw(d, ctx.panel, z, lay, PanelHeader.dragging(d, ctx.panel), {
		title = title,
		cats = ctx.cats,
		rows = MaterialBrowserController.sidebar_rows(ctx),
		cat_view = state.cat_view,
		is_collapsed = MaterialBrowserController.is_collapsed,
		on_toggle_section = function(section)
			MaterialBrowserController.toggle_section(ctx, section)
		end,
		mats = mats,
		spans = state.hit_spans,
		cat_index = state.cat,
		search_ctrl = MaterialBrowserController.search_ctrl(state),
		search_focused = TextEdit.is_focused(SEARCH_TOKEN),
		on_press_search = function(box)
			ctx.press_textbox(MaterialBrowserController.search_ctrl(state), box, d.cx, d.cy, false)
		end,
		on_click_cat = function(i)
			MaterialBrowserController.select_cat(ctx, i)
			MaterialBrowserController.remember(state)
		end,
		cur_material = ctx.current,
		on_click_mat = function(mat)
			ctx.assign(mat)

			state.cat = MaterialBrowserController.cat_index_of(ctx.cats, mat) or state.cat
		end,
		on_close_panel = ctx.close,
		scroll_view = state,
	})
end

mod.hud_studio_material_browser_controller = MaterialBrowserController

return MaterialBrowserController
