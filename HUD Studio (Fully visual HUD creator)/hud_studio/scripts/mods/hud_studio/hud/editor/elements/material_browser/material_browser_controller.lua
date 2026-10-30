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

local SEARCH_MIN_LENGTH = 3
local SEARCH_MAX_HITS = 50

---@class MaterialBrowserCategory
---@field id string        the category id, also its localization key
---@field label string     localized caption for the button
---@field mats table[]     grid cells: a material path, a `{ group = loc_key }` heading, or

---@field paths string[]   just the material paths, for loading / counting / lookup
---@field search_paths string[]?  `paths` in search form, filled by the first search

---@class MaterialBrowserState : ScrollView
---@field cat integer         index into the category array
---@field scroll integer      grid rows scrolled off the top
---@field accum number        fractional wheel delta not yet worth a whole row
---@field search string?      the search box's value; nil is no search
---@field hits table[]?       the grid cells visible_mats last built
---@field hits_key any        the cat or "?"..query `hits` was built for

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
---@return MaterialBrowserCategory
function MaterialBrowserController.build_cat(id, entry)
	local cols = MaterialBrowserLayout.COLS
	local mats, paths = {}, {}
	local function add(p)
		mats[#mats + 1] = p
		paths[#paths + 1] = p
	end
	for i = 1, #entry do
		add(entry[i])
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

		while #mats % cols ~= 0 do
			mats[#mats + 1] = false
		end
		mats[#mats + 1] = { group = key }
		while #mats % cols ~= 0 do
			mats[#mats + 1] = false
		end
		local list = entry[key]
		for j = 1, #list do
			add(list[j])
		end
	end
	return { id = id, label = try_localize(id, prettify), mats = mats, paths = paths }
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

---@param ctx MaterialBrowserCtx
---@return table[]
function MaterialBrowserController.visible_mats(ctx)
	local state = ctx.state
	local query = active_query(state)
	local key = query and ("?" .. query) or state.cat
	if state.hits_key ~= key then
		local cat = ctx.cats[state.cat]
		local hits, paths = cat.mats, cat.paths
		if query then
			hits = search_paths(ctx.cats, query)
			paths = hits
		end

		BrowserLoader.load_set(paths)
		state.hits, state.hits_key = hits, key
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
	local lay = MaterialBrowserLayout.layout(panel.x, panel.y, panel.w, #ctx.cats)
	lay.n_mats = #MaterialBrowserController.visible_mats(ctx)
	lay.max_scroll = MaterialBrowserLayout.max_scroll(lay.n_mats, lay.grid.visible_rows)
	Scroll.clamp(state, lay.max_scroll)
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
	return { cat = ci, scroll = scroll, accum = 0, search = mod:get(LAST_SEARCH) }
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
		mats = mats,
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
