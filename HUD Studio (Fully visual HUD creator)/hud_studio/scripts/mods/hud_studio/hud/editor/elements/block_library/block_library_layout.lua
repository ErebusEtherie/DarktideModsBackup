---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_layout then
	return mod.hud_studio_block_library_layout
end

---@class LibraryColumn
---@field bounds Rect
---@field content Rect

---@class LibraryCategories : LibraryColumn
---@field items Rect[]
---@field tags Rect[]
---@field scrollbar Rect
---@field scroll integer
---@field max_scroll integer
---@field n_rows integer      scrollable rows (every category but "All", plus the fold-out)
---@field visible_rows integer  how many of them fit the band

---@class LibraryHeader : LibraryColumn
---@field shown boolean
---@field heading Rect
---@field author Rect
---@field disclaimer Rect

---@class LibraryFilter : LibraryColumn
---@field search Rect
---@field tag Rect

---@class LibraryEntries : LibraryColumn
---@field header LibraryHeader
---@field filter LibraryFilter
---@field cells Rect[]
---@field scrollbar Rect
---@field visible_rows integer
---@field n_entries integer
---@field max_scroll integer

---@class LibraryDetails : LibraryColumn
---@field title_label Rect
---@field heading Rect
---@field desc_label Rect
---@field summary Rect       a band, not a line: the host wraps into it and draws what fits
---@field tags_label Rect
---@field tags Rect
---@field meta_label Rect
---@field meta Rect          derived metadata lines (nodes / sources / saved)
---@field requires_label Rect  zero-height when the entry declares no requirements
---@field requires Rect
---@field bind_label Rect
---@field binds Rect[]       one button per offered rebind target
---@field add Rect
---@field update Rect        zero-height when there is nothing to update (`with_update` false)
---@field edit Rect          the Edit / Cancel Edit button, top-left of the actions row
---@field delete Rect        the "Delete?" dropdown, right-aligned on that row (hidden while editing)
---@field edit_labels Rect[] edit form: the caption above each of name / description / tags
---@field edit_fields Rect[] edit form: the three inputs
---@field edit_save Rect     edit form: Save

---@class LibraryLayout
---@field frame Rect
---@field title Rect
---@field categories LibraryCategories
---@field entries LibraryEntries
---@field details LibraryDetails

---@class BlockLibraryLayout
local BlockLibraryLayout = {}

local floor = math.floor
local max = math.max

---@return Rect
local function rect()
	return { x = 0, y = 0, w = 0, h = 0 }
end

---@param r Rect
---@return Rect
local function set(r, x, y, w, h)
	r.x, r.y, r.w, r.h = x, y, w, h
	return r
end

local ROWS = {}

---@param n integer  the row's place in reading order
local function scroll_row(n, cat, tag, h, lead)
	local r = ROWS[n]
	if not r then
		r = {}
		ROWS[n] = r
	end
	r.cat, r.tag, r.h, r.lead = cat, tag, h, lead
	return r
end

---@param arr Rect[]
---@return Rect
local function at(arr, i)
	local r = arr[i]
	if not r then
		r = rect()
		arr[i] = r
	end
	return r
end

---@param arr Rect[]
local function trim(arr, n)
	for i = #arr, n + 1, -1 do
		arr[i] = nil
	end
end

local TITLE_H = 26
local PAD = 10
local PAD_X = 12

local CAT_W = 220
local ENTRIES_W = 450
local DETAILS_W = 300

local CAT_BTN_H = 30
local CAT_EXTERNAL_GAP = 12
local CAT_GAP = 6

local TAG_BTN_H = 22
local TAG_GAP = 4
local TAG_W = CAT_W - 24

local CELL_H = 34
local CELL_GAP = 2
local SB_GAP = 6
local SCROLLBAR_W = 4
local MIN_ROWS = 15

local FILTER_H = 24
local FILTER_GAP = 12 
local FILTER_SPLIT_GAP = PAD
local FILTER_TAG_W = 200

local HEADER_ROW_H = 20
local HEADER_LINE_H = 16
local HEADER_LINES = 2

local HEADER_H = CELL_H * 2 - 4 
local HEADER_GAP = 6

local HEADING_H = 14
local SUMMARY_H = 96 
local META_H = 48 
local TAGS_H = 8 
local REQUIRES_H = 8
local ROW_H = 20

local LABEL_GAP = 4
local ROW_GAP = 6
local SECTION_GAP = 40
local BIND_SLOT_GAP = 6
local BTN_H = 24
local ADD_BTN_H = 40

BlockLibraryLayout.TITLE_H = TITLE_H
BlockLibraryLayout.PAD = PAD
BlockLibraryLayout.PAD_X = PAD_X
BlockLibraryLayout.CELL_H = CELL_H

BlockLibraryLayout.WIDTH = CAT_W + ENTRIES_W + DETAILS_W + 6 * PAD_X

---@type LibraryLayout
local L = {
	frame = rect(),
	title = rect(),
	categories = {
		bounds = rect(),
		content = rect(),
		items = {},
		tags = {},
		scrollbar = rect(),
		scroll = 0,
		max_scroll = 0,
		n_rows = 0,
		visible_rows = 0,
	},
	entries = {
		bounds = rect(),
		content = rect(),
		header = {
			shown = false,
			bounds = rect(),
			content = rect(),
			heading = rect(),
			author = rect(),
			disclaimer = rect(),
		},
		filter = { bounds = rect(), content = rect(), search = rect(), tag = rect() },
		cells = {},
		scrollbar = rect(),
		visible_rows = 0,
		n_entries = 0,
		max_scroll = 0,
	},
	details = {
		bounds = rect(),
		content = rect(),
		title_label = rect(),
		heading = rect(),
		desc_label = rect(),
		summary = rect(),
		tags_label = rect(),
		tags = rect(),
		meta_label = rect(),
		meta = rect(),
		requires_label = rect(),
		requires = rect(),
		bind_label = rect(),
		binds = {},
		add = rect(),
		update = rect(),
		edit = rect(),
		delete = rect(),
		edit_labels = {},
		edit_fields = {},
		edit_save = rect(),
	},
}

---@return integer max_scroll
function BlockLibraryLayout.max_scroll(n_entries, visible_rows)
	return max(0, n_entries - visible_rows)
end

---@param x number
---@param y number
---@param w number
---@param n_cats integer      number of category buttons
---@param first_external_cat integer?  index of the first third-party category, given the extra gap above it; nil == none installed
---@param n_binds integer     rebind targets offered for the selected entry (0 == no bind section)
---@param with_header boolean?  reserve the third-party banner above the list
---@param with_update boolean?  the Update row is drawn (there is something on the canvas to update)
---@param actions table?      { edit_w, delete_w } measured button widths for the Edit / Delete row,

---@param editing boolean?    lay the pane out as the edit form rather than the details view
---@param n_entries integer?  entries in the filtered list; decides whether the scrollbar takes room
---@param expanded_at integer?  the category whose tag rows are folded out under it, nil for none
---@param n_tags integer?     how many tag rows it has
---@param cat_scroll integer?  rows of the category column scrolled past ("All" never scrolls)
---@param with_requires boolean?  reserve the Requires section (entries that declare nothing skip it)
---@return LibraryLayout
function BlockLibraryLayout.layout(
	x,
	y,
	w,
	n_cats,
	first_external_cat,
	n_binds,
	with_header,
	with_update,
	actions,
	editing,
	n_entries,
	expanded_at,
	n_tags,
	cat_scroll,
	with_requires
)
	set(L.title, x, y, w, TITLE_H)

	local content_y = y + TITLE_H + PAD

	local cats_bw = CAT_W + PAD_X * 2
	local details_bw = DETAILS_W + PAD_X * 2
	local entries_bw = max(80 + PAD_X * 2, w - cats_bw - details_bw)
	local cats_x, entries_x, details_x = x, x + cats_bw, x + cats_bw + entries_bw

	local above_filter_h = with_header and (HEADER_H + HEADER_GAP) or 0
	local above_list_h = above_filter_h + FILTER_H + FILTER_GAP

	local bind_h = n_binds > 0 and (ROW_H + ROW_GAP + BTN_H + ROW_GAP) or 0

	local update_h = with_update and (ROW_GAP + BTN_H) or 0

	local actions_h = actions and (BTN_H + ROW_GAP) or 0

	local function section_h(h)
		return ROW_H + LABEL_GAP + h + SECTION_GAP
	end

	local requires_h = with_requires and section_h(REQUIRES_H) or 0
	local sections_h = actions_h
		+ section_h(HEADING_H)
		+ section_h(SUMMARY_H)
		+ section_h(TAGS_H)
		+ section_h(META_H)
		+ requires_h

	local footer_h = bind_h + ADD_BTN_H + update_h
	local details_h = editing and (actions_h + 3 * (ROW_H + ROW_GAP + BTN_H + ROW_GAP) + SECTION_GAP + BTN_H)
		or (sections_h + footer_h)

	local min_list_h = MIN_ROWS * CELL_H + (MIN_ROWS - 1) * CELL_GAP

	local body_h = max(details_h, FILTER_H + FILTER_GAP + min_list_h)
	local visible_rows = max(1, floor((body_h - above_list_h + CELL_GAP) / (CELL_H + CELL_GAP)))
	local list_h = visible_rows * CELL_H + (visible_rows - 1) * CELL_GAP

	local bounds_y, bounds_h = content_y - PAD, body_h + PAD * 2
	local categories = L.categories
	set(categories.bounds, cats_x, bounds_y, cats_bw, bounds_h)
	set(categories.content, cats_x + PAD_X, content_y, CAT_W, body_h)
	set(L.frame, x, y, w, TITLE_H + PAD + body_h + PAD)

	set(at(categories.items, 1), cats_x, content_y, CAT_W + 14, CAT_BTN_H)
	local band_y = content_y + CAT_BTN_H + CAT_GAP
	local band_h = max(0, body_h - (CAT_BTN_H + CAT_GAP))

	local n_tag_rows = (expanded_at and expanded_at > 1) and (n_tags or 0) or 0
	local n_rows = 0
	for i = 2, n_cats do
		n_rows = n_rows + 1
		scroll_row(n_rows, i, nil, CAT_BTN_H, TAG_GAP + (i == first_external_cat and CAT_EXTERNAL_GAP or 0))
		if i == expanded_at then
			for t = 1, n_tag_rows do
				n_rows = n_rows + 1
				scroll_row(n_rows, nil, t, TAG_BTN_H, i == expanded_at and t == 1 and TAG_GAP or TAG_GAP)
			end
		end
	end

	local max_scroll, block = 0, 0
	for k = n_rows, 1, -1 do
		block = block + ROWS[k].h + (k < n_rows and ROWS[k + 1].lead or 0)
		if block > band_h then
			max_scroll = k
			break
		end
	end
	local scroll = cat_scroll or 0
	if scroll > max_scroll then
		scroll = max_scroll
	elseif scroll < 0 then
		scroll = 0
	end

	for i = 2, n_cats do
		set(at(categories.items, i), cats_x, band_y, 0, 0)
	end
	for t = 1, n_tag_rows do
		set(at(categories.tags, t), cats_x, band_y, 0, 0)
	end
	local row_y, shown = band_y, 0
	for k = scroll + 1, n_rows do
		local r = ROWS[k]
		local lead = k > scroll + 1 and r.lead or 0
		if row_y + lead + r.h > band_y + band_h then
			break
		end
		row_y = row_y + lead
		if r.cat then
			set(at(categories.items, r.cat), cats_x, row_y, CAT_W, CAT_BTN_H)
		else
			set(at(categories.tags, r.tag), cats_x, row_y, TAG_W, TAG_BTN_H)
		end
		row_y = row_y + r.h
		shown = shown + 1
	end
	trim(categories.items, n_cats)
	trim(categories.tags, n_tag_rows)

	set(categories.scrollbar, cats_x + CAT_W + SB_GAP, band_y, SCROLLBAR_W, band_h)
	categories.scroll = scroll
	categories.max_scroll = max_scroll
	categories.n_rows = n_rows
	categories.visible_rows = shown

	local entries = L.entries
	local list_w = entries_bw - PAD_X * 2
	set(entries.bounds, entries_x, bounds_y, entries_bw, bounds_h)
	set(entries.content, entries_x + PAD_X, content_y, list_w, body_h)
	local list_x, row_y = entries.content.x, content_y

	local filter = entries.filter
	local search_w = max(40, list_w - FILTER_TAG_W - FILTER_SPLIT_GAP)
	set(filter.bounds, list_x, row_y, list_w, FILTER_H)
	set(filter.content, list_x, row_y, list_w, FILTER_H)
	set(filter.search, list_x, row_y, search_w, FILTER_H)
	set(filter.tag, list_x + search_w + FILTER_SPLIT_GAP, row_y, list_w - search_w - FILTER_SPLIT_GAP, FILTER_H)
	row_y = row_y + FILTER_H + FILTER_GAP

	local header = entries.header
	header.shown = with_header or false
	set(header.bounds, list_x, row_y, list_w, with_header and HEADER_H or 0)
	set(header.content, list_x, row_y, list_w * 2, header.bounds.h)
	set(header.heading, header.content.x, row_y, header.content.w, with_header and HEADER_ROW_H or 0)
	set(header.author, header.content.x, row_y + header.heading.h, header.content.w, with_header and HEADER_ROW_H or 0)
	set(
		header.disclaimer,
		header.content.x,
		row_y + header.content.h - (with_header and HEADER_LINES * HEADER_LINE_H or 0) + 10,
		header.content.w,
		with_header and HEADER_LINES * HEADER_LINE_H or 0
	)
	if with_header then
		row_y = row_y + HEADER_H + HEADER_GAP
	end

	entries.visible_rows = visible_rows
	local scrolls = BlockLibraryLayout.max_scroll(n_entries or 0, visible_rows) > 0
	local cell_w = list_w - (scrolls and (SB_GAP + SCROLLBAR_W) or 0)
	for i = 1, visible_rows do
		set(at(entries.cells, i), list_x, row_y + (i - 1) * (CELL_H + CELL_GAP), cell_w, CELL_H)
	end
	trim(entries.cells, visible_rows)
	set(entries.scrollbar, list_x + list_w - SCROLLBAR_W, row_y, SCROLLBAR_W, list_h)

	local details = L.details
	set(details.bounds, details_x, bounds_y, details_bw, bounds_h)
	set(details.content, details_x + PAD_X, content_y, DETAILS_W, details_h)
	local dx, dw = details.content.x, DETAILS_W
	local dy = content_y
	local function band(r, h)
		set(r, dx, dy, dw, h)
		dy = dy + h
		return r
	end

	if actions then
		set(details.edit, dx, dy, actions.edit_w, BTN_H)
		set(details.delete, dx + dw - actions.delete_w, dy, actions.delete_w, BTN_H)
		dy = dy + BTN_H + ROW_GAP
	else
		set(details.edit, dx, dy, 0, 0)
		set(details.delete, dx, dy, 0, 0)
	end

	if editing then
		set(details.title_label, dx, dy, dw, 0)
		set(details.heading, dx, dy, dw, 0)
		set(details.desc_label, dx, dy, dw, 0)
		set(details.summary, dx, dy, dw, 0)
		set(details.tags_label, dx, dy, dw, 0)
		set(details.tags, dx, dy, dw, 0)
		set(details.meta_label, dx, dy, dw, 0)
		set(details.meta, dx, dy, dw, 0)
		set(details.requires_label, dx, dy, dw, 0)
		set(details.requires, dx, dy, dw, 0)
		set(details.bind_label, dx, dy, dw, 0)
		set(details.add, dx, dy, dw, 0)
		set(details.update, dx, dy, dw, 0)
		trim(details.binds, 0)

		for i = 1, 3 do
			band(at(details.edit_labels, i), ROW_H)
			dy = dy + ROW_GAP
			band(at(details.edit_fields, i), BTN_H)
			dy = dy + ROW_GAP
		end
		dy = dy + SECTION_GAP
		band(details.edit_save, BTN_H)

		details.content.h = dy - content_y
		L.frame.h = TITLE_H + PAD + max(body_h, details.content.h) + PAD
		return L
	end

	trim(details.edit_labels, 0)
	trim(details.edit_fields, 0)
	set(details.edit_save, dx, dy, dw, 0)

	local function section(label_r, text_r, h)
		band(label_r, ROW_H)
		dy = dy + LABEL_GAP
		band(text_r, h)
		dy = dy + SECTION_GAP
	end
	section(details.title_label, details.heading, HEADING_H)
	section(details.desc_label, details.summary, SUMMARY_H)
	section(details.tags_label, details.tags, TAGS_H)
	section(details.meta_label, details.meta, META_H)
	if with_requires then
		section(details.requires_label, details.requires, REQUIRES_H)
	else
		set(details.requires_label, dx, dy, dw, 0)
		set(details.requires, dx, dy, dw, 0)
	end

	dy = content_y + max(body_h, dy - content_y + footer_h) - footer_h

	if n_binds > 0 then
		band(details.bind_label, ROW_H)
		dy = dy + ROW_GAP
		local slot_w = floor((dw - (n_binds - 1) * BIND_SLOT_GAP) / n_binds)
		for i = 1, n_binds do
			set(at(details.binds, i), dx + (i - 1) * (slot_w + BIND_SLOT_GAP), dy, slot_w, BTN_H)
		end
		dy = dy + BTN_H + ROW_GAP
	else
		set(details.bind_label, dx, dy, dw, 0)
	end
	trim(details.binds, n_binds)

	band(details.add, ADD_BTN_H)
	if with_update then
		dy = dy + ROW_GAP
		band(details.update, BTN_H)
	else
		set(details.update, dx, dy, dw, 0)
	end
	details.content.h = dy - content_y

	return L
end

mod.hud_studio_block_library_layout = BlockLibraryLayout

return BlockLibraryLayout
