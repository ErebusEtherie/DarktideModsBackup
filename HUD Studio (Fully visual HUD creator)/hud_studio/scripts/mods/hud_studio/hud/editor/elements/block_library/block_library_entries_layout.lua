---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_entries_layout then
	return mod.hud_studio_block_library_entries_layout
end

local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim

local floor = math.floor
local max = math.max

---@class BlockLibraryEntriesLayout
local EntriesLayout = {}

EntriesLayout.W = 300

local CELL_H = 34
local CELL_GAP = 2
local MIN_ROWS = 15 
EntriesLayout.CELL_H = CELL_H

local FILTER_PAD_Y = 7
local FILTER_H = 24
local FILTER_RULE_H = 2

local SIDEBAR_BUTTON_W = 150
EntriesLayout.SIDEBAR_BUTTON_W = SIDEBAR_BUTTON_W

EntriesLayout.FILTER_BAND_H = FILTER_PAD_Y * 2 + FILTER_H + FILTER_RULE_H

local HEADER_H_ROWS = 2
local HEADER_GAP = 6

local HEADER_BAND = {}

local GRID_COLUMNS = 2
local GRID_ROWS = 3

local MIN_TILE_H = 220
local TILE_TITLE_H = 16
local TILE_TAGS_H = 16 
local TILE_BIND_H = 18
local TILE_ADD_H = 20
local TILE_LINE_GAP = 4
local TILE_PAD = 8
local DEFAULT_WORKSPACE_STAR_W = 24
local BELOW_IMAGE = TILE_LINE_GAP * 4 + TILE_TITLE_H + TILE_TAGS_H + TILE_BIND_H + TILE_ADD_H + TILE_PAD
EntriesLayout.GRID_COLUMNS = GRID_COLUMNS

EntriesLayout.TILE_REVEAL_H = TILE_BIND_H + TILE_ADD_H + TILE_LINE_GAP * 2

local TOGGLE_H = 20
local TOGGLE_W = 56
local TAG_W = 150
local TOGGLE_BAND_H = TOGGLE_H + 6

local CHIP_H = 15 
local CHIPS_BAND_H = CHIP_H + 6
local TOGGLE_BAND = {}

---@class LibraryTile
---@field bounds Rect
---@field image Rect   full-bleed across the tile's top; the sync chips overlay its top right
---@field title Rect
---@field tags Rect    one row of tag chips
---@field binds Rect   the Read From buttons share it
---@field add Rect

---@param grid boolean?
---@param gap number
---@param with_chips boolean?
---@return number
function EntriesLayout.min_h(grid, gap, with_chips)
	local chips_h = with_chips and CHIPS_BAND_H or 0
	if grid then
		return GRID_ROWS * MIN_TILE_H + (GRID_ROWS - 1) * gap + TOGGLE_BAND_H + chips_h
	end
	return MIN_ROWS * CELL_H + (MIN_ROWS - 1) * CELL_GAP + chips_h
end

---@param entries LibraryEntries
local function toggle(entries, x, y, w)
	local band = Band.reset(TOGGLE_BAND, x, w, 0, 0)
	set(entries.filter.tag, Band.left(band, TAG_W, 2), y, TAG_W, TOGGLE_H)
	set(entries.filter.clear_tag, Band.left(band, TOGGLE_H), y, TOGGLE_H, TOGGLE_H)
	set(entries.mode_grid, Band.right(band, TOGGLE_W), y, TOGGLE_W, TOGGLE_H)
	set(entries.mode_rows, Band.right(band, TOGGLE_W), y, TOGGLE_W, TOGGLE_H)
	return y + TOGGLE_BAND_H
end

---@param entries LibraryEntries
local function tiles(entries, x, y, w, h, gap)
	local tile_h = floor((h - (GRID_ROWS - 1) * gap) / GRID_ROWS)
	local image_h = max(0, tile_h - BELOW_IMAGE)
	for row = 1, GRID_ROWS do
		local tile_y = y + (row - 1) * (tile_h + gap)
		for col = 1, GRID_COLUMNS do
			local tile_x, tile_w = Band.col(x, w, GRID_COLUMNS, gap, col)
			local i = (row - 1) * GRID_COLUMNS + col
			local tile = entries.tiles[i]
			if not tile then
				tile = { bounds = rect(), image = rect(), title = rect(), tags = rect(), binds = rect(), add = rect() }
				entries.tiles[i] = tile
			end
			local inner_x, inner_w = tile_x + TILE_PAD, tile_w - TILE_PAD * 2
			set(tile.bounds, tile_x, tile_y, tile_w, tile_h)
			set(tile.image, tile_x, tile_y, tile_w, image_h)
			local line_y = tile_y + image_h + TILE_LINE_GAP
			set(tile.title, inner_x, line_y, inner_w, TILE_TITLE_H)
			line_y = line_y + TILE_TITLE_H + TILE_LINE_GAP
			set(tile.tags, inner_x, line_y, inner_w, TILE_TAGS_H)
			line_y = line_y + TILE_TAGS_H + TILE_LINE_GAP
			set(tile.binds, inner_x, line_y, inner_w, TILE_BIND_H)
			line_y = line_y + TILE_BIND_H + TILE_LINE_GAP
			set(tile.add, inner_x, line_y, inner_w, TILE_ADD_H)
		end
	end
	trim(entries.tiles, GRID_ROWS * GRID_COLUMNS)
end

---@param filter LibraryFilter
---@param f LibraryLayoutFrame
local function filter_row(filter, list_x, list_w, f)
	local gap = f.pad
	local top = f.y + f.title_h
	local filter_y = top + FILTER_PAD_Y
	local rule_y = filter_y + FILTER_H + FILTER_PAD_Y
	local search_x = list_x + SIDEBAR_BUTTON_W + gap
	local search_w = max(40, list_w - SIDEBAR_BUTTON_W - gap)
	set(filter.bounds, f.x, top, f.entries_bw, rule_y - top)
	set(filter.content, list_x, filter_y, list_w, FILTER_H)
	set(filter.sidebar, list_x, filter_y, SIDEBAR_BUTTON_W, FILTER_H)
	set(filter.search, search_x, filter_y, search_w, FILTER_H)
	set(filter.rule, f.x, rule_y, f.entries_bw, FILTER_RULE_H)
end

---@param header LibraryBannerRects
---@param input LibraryLayoutInput
---@param f LibraryLayoutFrame
local function banner(header, input, list_x, list_w, row_y, f)
	local with_header = input.with_header
	local row_h = f.header_row_h
	header.shown = with_header or false

	set(header.bounds, list_x, row_y, list_w, with_header and row_h * HEADER_H_ROWS or 0)
	set(header.content, list_x, row_y, list_w * 2, header.bounds.h)

	local star_w = with_header and input.with_star and DEFAULT_WORKSPACE_STAR_W or 0
	set(header.star, header.content.x, row_y, star_w, star_w)
	set(header.heading, header.content.x + star_w, row_y, header.content.w - star_w, with_header and row_h or 0)
	set(header.author, header.content.x, row_y + header.heading.h, header.content.w, with_header and row_h or 0)

	local widths = input.header_button_widths
	local n_buttons = with_header and widths and #widths or 0
	if n_buttons > 0 then
		local band = Band.reset(HEADER_BAND, list_x, list_w, 0, f.header_button_gap)
		for i = n_buttons, 1, -1 do
			local button_w = widths[i] or row_h
			set(at(header.buttons, i), Band.right(band, button_w), row_y, button_w, row_h)
		end
		local heading_x, heading_w = Band.rest(band)
		header.heading.w = heading_x + heading_w - f.pad - header.heading.x
	end
	trim(header.buttons, n_buttons)
	return with_header and row_y + row_h * HEADER_H_ROWS + HEADER_GAP or row_y
end

---@param entries LibraryEntries
---@param input LibraryLayoutInput
---@param f LibraryLayoutFrame
function EntriesLayout.layout(entries, input, f)
	local grid = input.grid
	local pad_x, content_y, body_h = f.pad_x, f.content_y, f.body_h
	local list_w = f.entries_bw - pad_x * 2
	set(entries.bounds, f.x, f.bounds_y, f.entries_bw, f.bounds_h)
	set(entries.content, f.x + pad_x, content_y, list_w, body_h)
	local list_x = entries.content.x

	filter_row(entries.filter, list_x, list_w, f)

	local row_y = banner(entries.header, input, list_x, list_w, content_y, f)
	local chips_h = input.with_chips and CHIPS_BAND_H or 0
	local above_list_h = row_y - content_y + TOGGLE_BAND_H + chips_h
	local visible_rows = max(1, floor((body_h - above_list_h + CELL_GAP) / (CELL_H + CELL_GAP)))
	local list_h = visible_rows * CELL_H + (visible_rows - 1) * CELL_GAP

	row_y = toggle(entries, list_x, row_y, list_w)
	set(entries.chips, list_x, row_y, list_w, chips_h > 0 and CHIP_H or 0)
	row_y = row_y + chips_h

	if grid then
		visible_rows = GRID_ROWS
		list_h = content_y + body_h - row_y
	end
	entries.visible_rows = visible_rows
	if grid then
		tiles(entries, list_x, row_y, list_w, list_h, f.pad)
		trim(entries.cells, 0)
	else
		for i = 1, visible_rows do
			set(at(entries.cells, i), list_x, row_y + (i - 1) * (CELL_H + CELL_GAP), list_w, CELL_H)
		end
		trim(entries.cells, visible_rows)
		trim(entries.tiles, 0)
	end
	local track_x = list_x + list_w + floor((pad_x - f.scrollbar_w) / 2)
	set(entries.scrollbar, track_x, row_y, f.scrollbar_w, list_h)
end

mod.hud_studio_block_library_entries_layout = EntriesLayout

return EntriesLayout
