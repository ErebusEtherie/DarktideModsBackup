---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_details_layout then
	return mod.hud_studio_block_library_details_layout
end

local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local set, at, trim = Singleton.set, Singleton.at, Singleton.trim

local floor = math.floor
local max = math.max

---@class BlockLibraryDetailsLayout
local DetailsLayout = {}

local DETAILS_W = 300
DetailsLayout.W = DETAILS_W

local HEADING_H = 24
local SUMMARY_H = 96

local SUMMARY_EDIT_H = 224
local META_H = 64 
local TAGS_H = 8 
local REQUIRES_H = 8
local ROW_H = 20

local LABEL_GAP = 4
local ROW_GAP = 6
local SECTION_GAP = 40
local BIND_SLOT_GAP = 6
local BTN_H = 24
local ADD_BTN_H = 40

local EDIT_LABEL_W = 110

local PREVIEW_MAX_H = 150

local EDIT_PREVIEW_H = PREVIEW_MAX_H + ROW_GAP

local ACTIONS_BAND = {}

local EDIT_ROW_BAND = {}

---@return number fit_w
---@return number fit_h
local function preview_fit(preview_w, preview_h)
	if preview_w and preview_h and preview_w > 0 and preview_h > 0 then
		local scale = math.min(DETAILS_W / preview_w, PREVIEW_MAX_H / preview_h)
		return floor(preview_w * scale), floor(preview_h * scale)
	end
	return 0, 0
end

local function section_h(h)
	return ROW_H + LABEL_GAP + h + SECTION_GAP
end

---@param input LibraryLayoutInput
local function preview_section_h(input)
	local _, fit_h = preview_fit(input.preview_w, input.preview_h)
	return fit_h > 0 and (fit_h + SECTION_GAP) or 0
end

---@param input LibraryLayoutInput
local function footer_h(input)

	local requires_h = input.with_requires and section_h(REQUIRES_H) or 0

	local bind_h = ROW_H + ROW_GAP + BTN_H + ROW_GAP

	local update_h = input.with_update and (ROW_GAP + BTN_H) or 0
	return section_h(TAGS_H) + section_h(META_H) + requires_h + bind_h + ADD_BTN_H + update_h
end

---@param input LibraryLayoutInput
---@return number
function DetailsLayout.height(input)
	if input.editing then

		return 3 * (ROW_H + ROW_GAP * 2)
			+ BTN_H * 2
			+ SUMMARY_EDIT_H
			+ EDIT_PREVIEW_H
			+ (input.n_edit_rows or 0) * (BTN_H + ROW_GAP)
			+ ADD_BTN_H
	end
	return section_h(HEADING_H) + section_h(SUMMARY_H) + preview_section_h(input) + footer_h(input)
end

---@param details LibraryDetailsRects
---@param n_edit_rows integer
---@param first_w number  what Edit leaves the first caption
local function edit_form(details, dx, dy, dw, n_edit_rows, first_w)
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
	set(details.preview, dx, dy, 0, 0)
	trim(details.binds, 0)

	for i = 1, 3 do

		if i == 3 then
			set(details.edit_preview, dx, dy, dw, PREVIEW_MAX_H)
			dy = dy + PREVIEW_MAX_H + ROW_GAP
		end
		set(at(details.edit_labels, i), dx, dy, dw, ROW_H)
		dy = dy + ROW_H + ROW_GAP
		local field_h = i == 2 and SUMMARY_EDIT_H or BTN_H
		set(at(details.edit_fields, i), dx, dy, dw, field_h)
		dy = dy + field_h + ROW_GAP
	end
	details.edit_labels[1].w = first_w
	local row = Band.reset(EDIT_ROW_BAND, dx, dw, 0, 0)
	local label_x = Band.left(row, EDIT_LABEL_W)
	local field_x, field_w = Band.rest(row)
	for i = 1, n_edit_rows do
		set(at(details.edit_row_labels, i), label_x, dy, EDIT_LABEL_W, BTN_H)
		set(at(details.edit_row_fields, i), field_x, dy, field_w, BTN_H)
		dy = dy + BTN_H + ROW_GAP
	end
	trim(details.edit_row_labels, n_edit_rows)
	trim(details.edit_row_fields, n_edit_rows)

	set(details.edit_save, dx, dy, dw, ADD_BTN_H)
	return dy + ADD_BTN_H
end

---@param details LibraryDetailsRects
---@param input LibraryLayoutInput
---@param f LibraryLayoutFrame
---@return number? edit_bottom
function DetailsLayout.layout(details, input, f)
	local editing, actions, n_binds = input.editing, input.actions, input.n_binds
	local top = f.y + f.title_h

	local details_y = top + f.pad
	set(details.bounds, f.details_x, top, DETAILS_W + f.pad_x * 2, f.bounds_y + f.bounds_h - top)
	set(details.content, f.details_x + f.pad_x, details_y, DETAILS_W, DetailsLayout.height(input))
	local dx, dw = details.content.x, DETAILS_W
	local dy = details_y
	local function band(r, h)
		set(r, dx, dy, dw, h)
		dy = dy + h
		return r
	end

	local first_w = dw
	set(details.edit, dx, dy, 0, 0)
	set(details.delete, dx, dy, 0, 0)
	set(details.delete_menu, dx, dy, 0, 0)
	if actions then
		local row_h = f.header_row_h
		local strip = Band.reset(ACTIONS_BAND, dx, dw, 0, f.header_button_gap)
		if not editing then
			set(details.delete, Band.right(strip, actions.delete_w), dy, actions.delete_w, row_h)
			set(details.delete_menu, dx + dw - actions.menu_w, dy, actions.menu_w, row_h)
		end
		set(details.edit, Band.right(strip, actions.edit_w), dy, actions.edit_w, row_h)
		local _, rest_w = Band.rest(strip)
		first_w = rest_w
	end

	if editing then
		dy = edit_form(details, dx, dy, dw, input.n_edit_rows or 0, first_w)
		details.content.h = dy - details_y
		return dy
	end

	trim(details.edit_labels, 0)
	trim(details.edit_fields, 0)
	trim(details.edit_row_labels, 0)
	trim(details.edit_row_fields, 0)
	set(details.edit_preview, dx, dy, dw, 0)
	set(details.edit_save, dx, dy, dw, 0)

	local function section(label_r, text_r, h)
		band(label_r, ROW_H)
		dy = dy + LABEL_GAP
		band(text_r, h)
		dy = dy + SECTION_GAP
	end
	section(details.title_label, details.heading, HEADING_H)
	details.title_label.w = first_w
	section(details.desc_label, details.summary, SUMMARY_H)
	local preview_h = preview_section_h(input)
	dy = dy + preview_h

	local footer = footer_h(input)
	local avail_h = f.body_h + f.content_y - details_y
	dy = details_y + max(avail_h, dy - details_y + footer) - footer

	local fit_w, fit_h = preview_fit(input.preview_w, input.preview_h)
	set(details.preview, dx + floor((dw - fit_w) / 2), dy - preview_h, fit_w, fit_h)
	section(details.tags_label, details.tags, TAGS_H)
	section(details.meta_label, details.meta, META_H)
	if input.with_requires then
		section(details.requires_label, details.requires, REQUIRES_H)
	else
		set(details.requires_label, dx, dy, dw, 0)
		set(details.requires, dx, dy, dw, 0)
	end

	if n_binds > 0 then
		band(details.bind_label, ROW_H)
		dy = dy + ROW_GAP
		for i = 1, n_binds do
			local slot_x, slot_w = Band.col(dx, dw, n_binds, BIND_SLOT_GAP, i)
			set(at(details.binds, i), slot_x, dy, slot_w, BTN_H)
		end
		dy = dy + BTN_H + ROW_GAP
	else

		set(details.bind_label, dx, dy, dw, 0)
		dy = dy + ROW_H + ROW_GAP + BTN_H + ROW_GAP
	end
	trim(details.binds, n_binds)

	band(details.add, ADD_BTN_H)
	if input.with_update then
		dy = dy + ROW_GAP
		band(details.update, BTN_H)
	else
		set(details.update, dx, dy, dw, 0)
	end
	details.content.h = dy - details_y
	return nil
end

mod.hud_studio_block_library_details_layout = DetailsLayout

return DetailsLayout
