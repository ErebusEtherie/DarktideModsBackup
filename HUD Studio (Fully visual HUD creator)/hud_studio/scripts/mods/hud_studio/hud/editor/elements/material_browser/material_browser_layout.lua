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
---@field slots Rect[]             one per visible cell, filled by place_tiles
---@field cols integer             fixed at COLS
---@field x number
---@field y number
---@field w number
---@field h number
---@field thumb number             square thumbnail edge, derived from the panel width

---@class BrowserLayout
---@field frame Rect               the whole panel, title bar included
---@field title Rect               the title bar
---@field cats Rect[]              the sidebar rows in view, top to bottom: cats[i] is row `row_scroll + i`
---@field sidebar Rect            the sidebar column the rows scroll inside
---@field sidebar_rows integer     rows the sidebar shows at once
---@field row_scroll integer       the sidebar scroll actually laid out (clamped)
---@field sidebar_scrollbar Rect
---@field search Rect              the search box above the grid
---@field search_clear Rect        the clear (X) button right of it
---@field grid BrowserGrid
---@field scrollbar Rect
---@field grid_rows integer?       grid rows in the open category (host-filled)
---@field max_scroll integer?      max scroll_row for those rows (host-filled)

---@class MaterialBrowserLayout
local MaterialBrowserLayout = {}

local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local PANEL = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants").PANEL
local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim

local floor = math.floor
local max = math.max

local TITLE_H = PANEL.TITLE_H
local PAD = 8

local CAT_COL_W = 156
local CAT_BTN_H = 18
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
MaterialBrowserLayout.SCROLLBAR_W = SCROLLBAR_W
MaterialBrowserLayout.SB_GAP = SB_GAP

---@param grid BrowserGrid
---@param row_heights number[]  each row's height as a fraction of a square tile
---@return integer max_scroll
function MaterialBrowserLayout.max_scroll(grid, row_heights)
	local n_rows = #row_heights
	local used = -THUMB_GAP
	for r = n_rows, 1, -1 do
		used = used + floor(grid.thumb * row_heights[r]) + THUMB_GAP
		if used > grid.h then
			return math.min(r, n_rows - 1)
		end
	end
	return 0
end

---@param n_rows integer
---@param sidebar_rows integer
---@return integer
function MaterialBrowserLayout.max_sidebar_scroll(n_rows, sidebar_rows)
	return max(0, n_rows - sidebar_rows)
end

---@type BrowserLayout
local L = {
	frame = rect(),
	title = rect(),
	cats = {},
	sidebar = rect(),
	sidebar_rows = 0,
	row_scroll = 0,
	sidebar_scrollbar = rect(),
	search = rect(),
	search_clear = rect(),
	grid = { slots = {}, cols = COLS, x = 0, y = 0, w = 0, h = 0, thumb = 0 },
	scrollbar = rect(),
}

---@param x number
---@param y number
---@param w number
---@param n_rows integer      sidebar rows (section headings + category buttons)
---@param row_scroll integer  sidebar rows scrolled off the top
---@return BrowserLayout layout
function MaterialBrowserLayout.layout(x, y, w, n_rows, row_scroll)
	set(L.title, x, y, w, TITLE_H)

	local content_y = y + TITLE_H + PAD
	local cat_x = x + PAD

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
	local full_rows = max(1, floor((min_grid_h + THUMB_GAP) / cell) + 1)
	local grid_h = full_rows * thumb + (full_rows - 1) * THUMB_GAP
	local body_h = search_row + grid_h

	local sidebar_rows = max(1, floor((body_h + CAT_GAP) / (CAT_BTN_H + CAT_GAP)))
	row_scroll = math.min(row_scroll, max(0, n_rows - sidebar_rows))
	local shown = math.min(sidebar_rows, n_rows - row_scroll)
	local btn_w = CAT_COL_W - SCROLLBAR_W - SB_GAP
	local cats = L.cats
	for i = 1, shown do
		set(at(cats, i), cat_x, content_y + (i - 1) * (CAT_BTN_H + CAT_GAP), btn_w, CAT_BTN_H)
	end
	trim(cats, shown)
	L.sidebar_rows = sidebar_rows
	L.row_scroll = row_scroll
	set(L.sidebar, cat_x, content_y, CAT_COL_W, body_h)
	set(L.sidebar_scrollbar, cat_x + btn_w + SB_GAP, content_y, SCROLLBAR_W, body_h)

	local grid = L.grid
	local grid_w = COLS * thumb + (COLS - 1) * THUMB_GAP
	grid.x, grid.y, grid.w, grid.h = grid_x, grid_y, grid_w, grid_h
	grid.thumb = thumb

	set(L.frame, x, y, w, TITLE_H + PAD + body_h + PAD)
	set(L.search, grid_x, content_y, grid_w - SB_GAP - SCROLLBAR_W - 2, SEARCH_H)
	set(L.search_clear, grid_x + grid_w - SB_GAP - SCROLLBAR_W, content_y, SEARCH_H, SEARCH_H)
	set(L.scrollbar, grid_x + grid_w + SB_GAP, grid_y, SCROLLBAR_W, grid_h)
	return L
end

---@param lay BrowserLayout
---@param row_heights number[]  each row's height as a fraction of a square tile
---@param first_row integer     grid rows scrolled off the top
function MaterialBrowserLayout.place_tiles(lay, row_heights, first_row)
	local grid = lay.grid
	local slots = grid.slots
	local thumb = grid.thumb
	local cell = thumb + THUMB_GAP
	local bottom = grid.y + grid.h
	local y = grid.y
	local slot_count = 0
	for r = first_row + 1, #row_heights do
		local row_h = floor(thumb * row_heights[r])
		if slot_count > 0 and y + row_h > bottom then
			break
		end
		for col = 0, COLS - 1 do
			slot_count = slot_count + 1
			set(at(slots, slot_count), grid.x + col * cell, y, thumb, row_h)
		end
		y = y + row_h + THUMB_GAP
	end
	trim(slots, slot_count)
end

mod.hud_studio_material_browser_layout = MaterialBrowserLayout

return MaterialBrowserLayout
