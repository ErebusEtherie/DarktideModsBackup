---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_sidebar_layout then
	return mod.hud_studio_block_library_sidebar_layout
end

local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local set, at, trim = Singleton.set, Singleton.at, Singleton.trim

local max = math.max

---@class BlockLibrarySidebarLayout
local SidebarLayout = {}

local CAT_W = 220
SidebarLayout.W = CAT_W

local CAT_BTN_H = 30
local CAT_GAP = 6

local CAT_HEADING_H = 18
local CAT_HEADING_GAP = 12
local NEW_WORKSPACE_W = 52

local HEADING_BAND = {}

local TAG_BTN_H = 22
local TAG_GAP = 4
local TAG_W = CAT_W - 24

local ROWS = {}

---@param n integer  the row's place in reading order
local function scroll_row(n, cat, tag, h, lead, heading)
	local r = ROWS[n]
	if not r then
		r = {}
		ROWS[n] = r
	end
	r.cat, r.tag, r.heading, r.h, r.lead = cat, tag, heading, h, lead
	return r
end

---@param categories LibraryCategories
---@param input LibraryLayoutInput
---@param f LibraryLayoutFrame
function SidebarLayout.layout(categories, input, f)
	local n_cats, first_mod_cat, expanded_at = input.n_cats, input.first_mod_cat, input.expanded_at
	local cats_x, pad_x = f.x, f.pad_x

	local cats_top = f.y + f.title_h
	set(categories.bounds, cats_x, cats_top, CAT_W + pad_x * 2, f.bounds_y + f.bounds_h - cats_top)
	local cats_y = cats_top + f.pad
	local cats_h = f.content_y + f.body_h - cats_y
	set(categories.content, cats_x + pad_x, cats_y, CAT_W, cats_h)

	set(at(categories.items, 1), cats_x, cats_y, CAT_W + 14, CAT_BTN_H)
	local band_y = cats_y + CAT_BTN_H + CAT_GAP
	local band_h = max(0, cats_h - (CAT_BTN_H + CAT_GAP))

	local n_tag_rows = (expanded_at and expanded_at > 1) and (input.n_tags or 0) or 0
	local n_rows = 0
	for i = 2, n_cats do

		local heading = i == first_mod_cat and 2 or i == 2 and 1 or nil
		if heading then
			n_rows = n_rows + 1
			scroll_row(n_rows, nil, nil, CAT_HEADING_H, CAT_HEADING_GAP, heading)
		end
		n_rows = n_rows + 1
		scroll_row(n_rows, i, nil, CAT_BTN_H, TAG_GAP)
		if i == expanded_at then
			for t = 1, n_tag_rows do
				n_rows = n_rows + 1
				scroll_row(n_rows, nil, t, TAG_BTN_H, TAG_GAP)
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
	local scroll = input.cat_scroll or 0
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
	set(categories.headings[1], cats_x, band_y, 0, 0)
	set(categories.headings[2], cats_x, band_y, 0, 0)
	set(categories.new_workspace, cats_x, band_y, 0, 0)
	local row_y, shown = band_y, 0
	for k = scroll + 1, n_rows do
		local r = ROWS[k]
		local lead = k > scroll + 1 and r.lead or 0
		if row_y + lead + r.h > band_y + band_h then
			break
		end
		row_y = row_y + lead
		if r.heading then
			local band = Band.reset(HEADING_BAND, cats_x + pad_x, CAT_W - pad_x, 0, pad_x)
			if r.heading == 1 then
				local button_x = Band.right(band, NEW_WORKSPACE_W)
				set(categories.new_workspace, button_x, row_y, NEW_WORKSPACE_W, CAT_HEADING_H)
			end
			local caption_x, caption_w = Band.rest(band)
			set(categories.headings[r.heading], caption_x, row_y, caption_w, CAT_HEADING_H)
		elseif r.cat then
			set(at(categories.items, r.cat), cats_x, row_y, CAT_W, CAT_BTN_H)
		else
			set(at(categories.tags, r.tag), cats_x, row_y, TAG_W, TAG_BTN_H)
		end
		row_y = row_y + r.h
		shown = shown + 1
	end
	trim(categories.items, n_cats)
	trim(categories.tags, n_tag_rows)

	set(categories.scrollbar, cats_x + CAT_W + f.sb_gap, band_y, f.scrollbar_w, band_h)
	categories.scroll = scroll
	categories.max_scroll = max_scroll
	categories.n_rows = n_rows
	categories.visible_rows = shown
end

mod.hud_studio_block_library_sidebar_layout = SidebarLayout

return SidebarLayout
