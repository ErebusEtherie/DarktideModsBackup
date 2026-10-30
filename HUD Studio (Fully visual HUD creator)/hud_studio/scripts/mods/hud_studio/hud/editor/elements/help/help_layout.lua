---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_help_layout then
	return mod.hud_studio_help_layout
end

local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local PANEL = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants").PANEL
local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim

local TITLE_H = PANEL.TITLE_H
local PAD = 8

local ITEM_COL_W = 200

local SEARCH_H = 24
local SEARCH_GAP = 8
local SEARCH_CLEAR_GAP = 2
local SEARCH_INSET_RIGHT = 12
local ITEM_H = 28
local ITEM_GAP = 1

local COL_GAP = 12
local ROW_H = 22
local VISIBLE_ROWS = 30
local SB_GAP = 6
local SCROLLBAR_W = 4

local LIST_H = VISIBLE_ROWS * ROW_H - SEARCH_H - SEARCH_GAP
local TREE_SB_INSET = 2

local RESULT_ROWS = 2

---@class HelpLayoutRects
---@field frame Rect      the whole panel, title bar included
---@field title Rect      the title bar
---@field search Rect     the search box above the article list
---@field search_clear Rect  the clear (X) button right of it
---@field tree Rect       the article list's window, under the search box
---@field items Rect[]    one button per tree row showing: `items[i]` is tree row `tree_scroll + i`
---@field tree_scroll integer      tree rows scrolled off the top, clamped
---@field tree_max_scroll integer
---@field tree_scrollbar Rect
---@field body_backing Rect       the article's text window backing
---@field body Rect       the article's text window
---@field scrollbar Rect
---@field row_h number
---@field visible_rows integer
---@field result_rows integer  body rows one search result takes
---@field rows HelpMarkdownRow[]?  the open article (host-filled)
---@field max_scroll integer?      (host-filled)
---@field results HelpResultRow[]?  the search hits to show in place of the article (host-filled)

---@class HelpLayout
local HelpLayout = {}

---@type HelpLayoutRects
local L = {
	frame = rect(),
	title = rect(),
	search = rect(),
	search_clear = rect(),
	tree = rect(),
	items = {},
	tree_scroll = 0,
	tree_max_scroll = 0,
	tree_scrollbar = rect(),
	body_backing = rect(),
	body = rect(),
	scrollbar = rect(),
	row_h = ROW_H,
	visible_rows = VISIBLE_ROWS,
	result_rows = RESULT_ROWS,
}

---@param tree_rows HelpIndexEntry[]
---@param index integer
---@return boolean
local function opens_run(tree_rows, index)
	local entry, previous = tree_rows[index], tree_rows[index - 1]
	return entry.file ~= nil and entry.depth == 0 and previous ~= nil and (previous.depth > 0 or not previous.file)
end

---@param tree_rows HelpIndexEntry[]
---@param count integer
---@return integer
local function max_tree_scroll(tree_rows, count)
	local used_h = -ITEM_GAP
	for first = count, 1, -1 do
		used_h = used_h + ITEM_H + ITEM_GAP
		if first < count and opens_run(tree_rows, first + 1) then
			used_h = used_h + ITEM_H / 2
		end
		if used_h > LIST_H then
			return first
		end
	end
	return 0
end

---@param tree_rows HelpIndexEntry[]
---@param tree_scroll integer
---@param index integer
---@return integer
function HelpLayout.reveal(tree_rows, tree_scroll, index)
	return math.min(math.max(tree_scroll, max_tree_scroll(tree_rows, index)), index - 1)
end

---@param x number
---@param y number
---@param w number
---@param tree_rows HelpIndexEntry[]  the tree rows showing, top to bottom
---@param has_scrollbar boolean?  the article overflows: the body gives up the scrollbar's strip
---@param tree_scroll integer?  tree rows scrolled off the top; clamped here (see `tree_scroll`)
---@return HelpLayoutRects
function HelpLayout.layout(x, y, w, tree_rows, has_scrollbar, tree_scroll)
	set(L.title, x, y, w, TITLE_H)

	local content_y = y + TITLE_H + PAD
	local item_x = x + PAD
	local body_h = VISIBLE_ROWS * ROW_H

	local search_w = ITEM_COL_W - SEARCH_INSET_RIGHT - SEARCH_CLEAR_GAP - SEARCH_H
	set(L.search, item_x, content_y, search_w, SEARCH_H)
	set(L.search_clear, item_x + search_w + SEARCH_CLEAR_GAP, content_y, SEARCH_H, SEARCH_H)

	local list_y = content_y + SEARCH_H + SEARCH_GAP
	set(L.tree, item_x, list_y, ITEM_COL_W, LIST_H)
	set(L.tree_scrollbar, x + TREE_SB_INSET, list_y, SCROLLBAR_W, LIST_H)

	local max_scroll = max_tree_scroll(tree_rows, #tree_rows)
	tree_scroll = math.max(math.min(tree_scroll or 0, max_scroll), 0)
	L.tree_scroll, L.tree_max_scroll = tree_scroll, max_scroll

	local items = L.items
	local item_y = list_y
	local shown = 0
	for index = tree_scroll + 1, #tree_rows do

		if shown > 0 and opens_run(tree_rows, index) then
			item_y = item_y + ITEM_H / 2
		end
		if item_y + ITEM_H > list_y + LIST_H then
			break
		end
		shown = shown + 1
		set(at(items, shown), item_x, item_y, ITEM_COL_W, ITEM_H)
		item_y = item_y + ITEM_H + ITEM_GAP
	end
	trim(items, shown)

	local body_backing_x = item_x + ITEM_COL_W - 4
	local body_backing_w = (x + w) - body_backing_x + 1

	local body_x = body_backing_x + (COL_GAP * 2)
	local body_w = (x + w - PAD) - body_x - (has_scrollbar and (SB_GAP + SCROLLBAR_W) or 0)

	set(L.body_backing, body_backing_x, content_y - PAD, body_backing_w, body_h + (PAD * 2))
	set(L.body, body_x, content_y, body_w, body_h)
	set(L.scrollbar, body_x + body_w + SB_GAP, content_y, SCROLLBAR_W, body_h)
	set(L.frame, x, y, w, TITLE_H + PAD + body_h + PAD)

	return L
end

mod.hud_studio_help_layout = HelpLayout

return HelpLayout
