---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_material_browser_layout then
	return mod.hud_studio_material_browser_layout
end

---@class SizeRect
---@field w number
---@field h number
---@field p number -- pitch

---@class BrowserGrid
---@field slots Rect[]             one per visible cell, `cols * visible_rows` of them
---@field cols integer             fixed at COLS
---@field visible_rows integer     rows the grid window shows at once
---@field x number
---@field y number
---@field w number
---@field h number
---@field thumb number             square thumbnail edge, derived from the panel width

---@class BrowserLayout
---@field frame Rect               the whole panel, title bar included
---@field title Rect               the title bar
---@field cats Rect[]              one button per category, top to bottom
---@field search Rect              the search box above the grid
---@field search_clear Rect        the clear (X) button right of it
---@field grid BrowserGrid
---@field scrollbar Rect
---@field n_mats integer?          materials in the open category (host-filled)
---@field max_scroll integer?      max scroll_row for that count (host-filled)

---@class MaterialBrowserLayout
local MaterialBrowserLayout = {}

local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local PANEL = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants").PANEL
local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim

local floor = math.floor
local ceil = math.ceil
local max = math.max

local TITLE_H = PANEL.TITLE_H
local PAD = 8

local CAT_COL_W = 156
local CAT_BTN_H = 24
local CAT_GAP = 4

local COL_GAP = 12 
local COLS = 6
local THUMB_GAP = 8
local SB_GAP = 6
local SCROLLBAR_W = 5
local MIN_ROWS = 8 
local SEARCH_H = 24
local SEARCH_GAP = 8

MaterialBrowserLayout.TITLE_H = TITLE_H
MaterialBrowserLayout.PAD = PAD
MaterialBrowserLayout.COLS = COLS

---@param n_mats integer        materials in the open category
---@param visible_rows integer  rows the grid window shows at once
---@return integer max_scroll
function MaterialBrowserLayout.max_scroll(n_mats, visible_rows)
	return max(0, ceil(n_mats / COLS) - visible_rows)
end

---@type BrowserLayout
local L = {
	frame = rect(),
	title = rect(),
	cats = {},
	search = rect(),
	search_clear = rect(),
	grid = { slots = {}, cols = COLS, visible_rows = 0, x = 0, y = 0, w = 0, h = 0, thumb = 0 },
	scrollbar = rect(),
}

---@param x number
---@param y number
---@param w number
---@param n_cats integer   number of category buttons
---@return BrowserLayout layout
function MaterialBrowserLayout.layout(x, y, w, n_cats)
	set(L.title, x, y, w, TITLE_H)

	local content_y = y + TITLE_H + PAD
	local cat_x = x + PAD

	local cats = L.cats
	for i = 1, n_cats do
		set(at(cats, i), cat_x, content_y + (i - 1) * (CAT_BTN_H + CAT_GAP), CAT_COL_W, CAT_BTN_H)
	end
	trim(cats, n_cats)
	local cat_h = n_cats > 0 and (n_cats * (CAT_BTN_H + CAT_GAP) - CAT_GAP) or 0

	local grid_x = cat_x + CAT_COL_W + COL_GAP
	local grid_area_w = (x + w - PAD) - grid_x
	local thumb = floor((grid_area_w - SCROLLBAR_W - SB_GAP - (COLS - 1) * THUMB_GAP) / COLS)
	if thumb < 8 then
		thumb = 8
	end
	local cell = thumb + THUMB_GAP

	local search_row = SEARCH_H + SEARCH_GAP
	local grid_y = content_y + search_row
	local min_grid_h = MIN_ROWS * thumb + (MIN_ROWS - 1) * THUMB_GAP
	local body_h = max(cat_h - search_row, min_grid_h)
	local visible_rows = max(1, floor((body_h + THUMB_GAP) / cell) + 1)
	local grid_h = visible_rows * thumb + (visible_rows - 1) * THUMB_GAP

	body_h = max(cat_h, search_row + grid_h)

	local grid = L.grid
	local slots = grid.slots
	local slot_count = COLS * visible_rows
	for s = 1, slot_count do
		local col = (s - 1) % COLS
		local row = floor((s - 1) / COLS)
		set(at(slots, s), grid_x + col * cell, grid_y + row * cell, thumb, thumb)
	end
	trim(slots, slot_count)

	local grid_w = COLS * thumb + (COLS - 1) * THUMB_GAP
	grid.visible_rows = visible_rows
	grid.x, grid.y, grid.w, grid.h = grid_x, grid_y, grid_w, grid_h
	grid.thumb = thumb

	set(L.frame, x, y, w, TITLE_H + PAD + body_h + PAD)
	set(L.search, grid_x, content_y, grid_w - SB_GAP - SCROLLBAR_W - 2, SEARCH_H)
	set(L.search_clear, grid_x + grid_w - SB_GAP - SCROLLBAR_W, content_y, SEARCH_H, SEARCH_H)
	set(L.scrollbar, grid_x + grid_w + SB_GAP, grid_y, SCROLLBAR_W, grid_h)
	return L
end

mod.hud_studio_material_browser_layout = MaterialBrowserLayout

return MaterialBrowserLayout
