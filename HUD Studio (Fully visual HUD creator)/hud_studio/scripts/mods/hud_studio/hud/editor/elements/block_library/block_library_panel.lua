---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.block_library_panel_component then
	return mod.block_library_panel_component
end

local PanelHeader = mod:core(mod.panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.panel_body_component, "hud/editor/elements/panel/panel_body")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local C = mod:core(mod.editor_constants, "hud/editor/constants")

local LABEL_FONT_SIZE = 14 
local CELL_FONT_SIZE = 14 
local HEADING_FONT_SIZE = 17
local BODY_FONT_SIZE = 13
local SUBHEADING_FONT_SIZE = 11
local LINE_H = 16 
local POPUP_Z_OFFSET = 20

local HEADING_FONT = mod.dl.fonts.validated("proxima_nova_bold")
local BODY_FONT = mod.dl.fonts.validated("proxima_nova_medium")
local SUBHEADING_FONT = mod.dl.fonts.validated("proxima_nova_medium")

local COLOR = {
	ROW_TEXT = C.COLOR.ROW_TEXT,
	CTRL_BG = C.COLOR.CTRL_BG,
	TITLE_TEXT = C.COLOR.TITLE_TEXT,
	NOTE_TEXT = C.COLOR.NOTE_TEXT,

	WARN_TEXT = { 255, 235, 180, 70 },
	SCROLL_THUMB = C.COLOR.SCROLL_THUMB,

	PANEL_BG = { 255, 54, 61, 67 },
	PANEL_BG_DARKER = { 255, 53, 58, 66 },
	PANEL_HEADER_BG = { 255, 40, 45, 51 },
	PANEL_HEADER_BG_ACTIVE = { 255, 35, 40, 46 },

	BUTTON_BIND_PRESSED_INACTIVE = { 40, 255, 255, 255 },

	BUTTON = { 10, 255, 255, 255 },
	BUTTON_HOVER = { 25, 255, 255, 255 },
	BUTTON_ACTIVE = { 54, 0, 0, 0 },
	BUTTON_HOVER_ACTIVE = { 66, 0, 0, 0 },

	CONTROL = { 40, 0, 0, 0 },
	CONTROL_HOVER = { 60, 0, 0, 0 },
	CONTROL_ACTIVE = { 80, 0, 0, 0 },

	CONTROL_INVERT = { 255, 201, 206, 212 },
	CONTROL_INVERT_TEXT = { 200, 0, 0, 0 },
	CONTROL_INVERT_HOVER = { 255, 211, 216, 222 },
	CONTROL_INVERT_ACTIVE = { 255, 221, 226, 232 },
}

---@class BlockLibraryPanel
local BlockLibraryPanel = {}

---@param d Draw
---@param panel table       { id, title, x, y, w }
---@param z number
---@param lay LibraryLayout
---@param dragging boolean   this panel is being title-dragged
---@param ctx table

function BlockLibraryPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z, {
		color = COLOR.PANEL_BG_DARKER,
	})

	local body_z = z + 1
	local text_z = z + 2

	local cats, entries, details = lay.categories, lay.entries, lay.details

	d:rect(entries.bounds.x, entries.bounds.y, z + 10, 1, entries.bounds.h, { 40, 0, 0, 0 })
	d:rect(details.bounds.x, details.bounds.y, z + 10, 1, details.bounds.h, { 40, 0, 0, 0 })

	d:rect(entries.bounds.x, entries.bounds.y, z, entries.bounds.w, entries.bounds.h, COLOR.PANEL_BG)

	for i = 1, #cats.items do
		local r = cats.items[i]

		local cat = ctx.cats[i]

		if r.w > 0 then
			Button.draw(d, "block_library_cat_" .. i, r.x, r.y, body_z, r.w, r.h, "   " .. cat.caption, {
				align = "left",
				no_outline = true,
				color = ctx.cat_index == i and COLOR.BUTTON_ACTIVE or COLOR.BUTTON,
				hover = ctx.cat_index == i and COLOR.BUTTON_HOVER_ACTIVE or COLOR.BUTTON_HOVER,
				pressed = COLOR.BUTTON_ACTIVE,
				on_mousedown = function()
					ctx.on_select_cat(i)
				end,
			})
		end
	end

	for i = 1, #cats.tags do
		local r = cats.tags[i]
		local name = ctx.cat_tags and ctx.cat_tags[i]
		if name and r.w > 0 then
			Button.draw(d, "block_library_cat_tag_" .. i, r.x, r.y, body_z, r.w, r.h, "   " .. name, {
				align = "left",
				no_outline = true,
				color = ctx.cat_tag_active == i and COLOR.BUTTON_ACTIVE or COLOR.BUTTON,
				hover = ctx.cat_tag_active == i and COLOR.BUTTON_HOVER_ACTIVE or COLOR.BUTTON_HOVER,
				pressed = COLOR.BUTTON_ACTIVE,
				on_mousedown = function()
					ctx.on_select_cat_tag(i)
				end,
			})
		end
	end

	if cats.max_scroll > 0 then
		local sb = cats.scrollbar
		d:rect(sb.x, sb.y, body_z, sb.w, sb.h, COLOR.CTRL_BG)
		local thumb_h = math.max(24, sb.h * cats.visible_rows / cats.n_rows)
		local frac = (ctx.cat_scroll or 0) / cats.max_scroll
		d:rect(sb.x, sb.y + (sb.h - thumb_h) * frac, text_z, sb.w, thumb_h, COLOR.SCROLL_THUMB)
	end

	if entries.header.shown and ctx.header then
		BlockLibraryPanel.draw_header(d, z, entries.header, ctx.header)
	end

	TextInput.draw(d, ctx.search_ctrl, entries.filter.search, ctx.search_focused, ctx.search_hovered, body_z, {
		no_outline = true,
		bg_hover = COLOR.CONTROL_HOVER,
		bg = COLOR.CONTROL,
	})
	if not ctx.search_focused and (ctx.search_ctrl.get() == "") then

		d:text_left(
			mod:localize("lib_search_placeholder"),
			BODY_FONT_SIZE,
			entries.filter.search.x + 6,
			entries.filter.search.y,
			text_z,
			entries.filter.search.w - 12,
			entries.filter.search.h,
			COLOR.NOTE_TEXT
		)
	end
	local tag_parts =
		Dropdown.parts(entries.filter.tag.x, entries.filter.tag.y, entries.filter.tag.w, entries.filter.tag.h)
	Dropdown.draw(d, ctx.tag_ctrl, tag_parts, ctx.tag_open, ctx.tag_hovered, body_z, {
		no_outline = true,
		bg_hover = COLOR.CONTROL_HOVER,
		bg = COLOR.CONTROL,
	})

	local base = ctx.scroll_row
	local cell_count = #entries.cells
	for s = 1, cell_count do
		local r = entries.cells[s]
		local entry = ctx.entries[base + s]
		if entry then
			local selected = ctx.selected_id == entry.id
			local hovered = ctx.hover_slot == s
			local bg = selected and { 50, 255, 255, 255 } or (hovered and { 20, 255, 255, 255 }) or { 0, 0, 0, 0 }
			if bg then
				d:rect(r.x, r.y, body_z, r.w, r.h + 1, bg)
			end
			d:text_left_fit(
				entry.label,
				CELL_FONT_SIZE,
				r.x + 6,
				r.y,
				text_z,
				r.w - 12,
				r.h,
				COLOR.ROW_TEXT,
				BODY_FONT,
				nil,
				4
			)
			d:rect(r.x, r.y + r.h + 1, body_z, r.w, 1, { 20, 255, 255, 255 })
		end
	end

	if entries.max_scroll > 0 then
		local sb = entries.scrollbar
		d:rect(sb.x, sb.y, body_z, sb.w, sb.h, COLOR.CTRL_BG)
		local thumb_h = math.max(24, sb.h * entries.visible_rows / entries.n_entries)
		local frac = ctx.scroll_row / entries.max_scroll
		d:rect(sb.x, sb.y + (sb.h - thumb_h) * frac, text_z, sb.w, thumb_h, COLOR.SCROLL_THUMB)
	end

	BlockLibraryPanel.draw_details(d, z, details, ctx)

	if ctx.tag_open and ctx.draw_tag_popup then
		ctx.draw_tag_popup(d, z + POPUP_Z_OFFSET)
	end

	PanelHeader.draw(d, panel, z, dragging, {
		title = ctx.title,
		close = { hover = ctx.close_hover },
		color = COLOR.PANEL_HEADER_BG,
		color_active = COLOR.PANEL_HEADER_BG_ACTIVE,
	})
end

---@param d Draw
---@param z number
---@param hr LibraryHeader
---@param header table   { label, author }
function BlockLibraryPanel.draw_header(d, z, hr, header)
	local text_z = z + 2

	local heading = header.label
	d:text_left_fit(
		heading,
		19,
		hr.heading.x,
		hr.heading.y,
		text_z,
		hr.heading.w,
		hr.heading.h,
		COLOR.TITLE_TEXT,
		HEADING_FONT,
		nil,
		2
	)

	d:text_left_fit(
		header.author,
		12,
		hr.author.x,
		hr.author.y,
		text_z,
		hr.author.w,
		hr.author.h,
		{ 175, 255, 255, 255 },
		BODY_FONT,
		nil,
		2
	)

	d:text_left_fit(
		mod:localize("lib_mod_disclaimer"),
		11,
		hr.disclaimer.x,
		hr.disclaimer.y,
		text_z,
		hr.disclaimer.w,
		hr.disclaimer.h,
		{ 100, 255, 255, 255 },
		BODY_FONT,
		nil,
		2
	)
end

---@param d Draw
---@param z number
---@param dr LibraryDetails
---@param ctx table
function BlockLibraryPanel.draw_details(d, z, dr, ctx)
	local body_z = z + 1
	local text_z = z + 2
	local details = ctx.details

	if not details then
		d:text_left(
			mod:localize("lib_details_empty"),
			BODY_FONT_SIZE,
			dr.content.x,
			dr.heading.y,
			text_z,
			dr.content.w,
			dr.heading.h,
			COLOR.NOTE_TEXT
		)
		return
	end

	if details.origin == "user" then
		local edit_face = ctx.editing and mod:localize("lib_cancel_edit") or mod:localize("lib_edit")
		Button.draw(d, "lib_edit", dr.edit.x, dr.edit.y, body_z, dr.edit.w, dr.edit.h, edit_face, {
			on_click = ctx.on_edit,
			pressed = COLOR.CONTROL_ACTIVE,
			hover = COLOR.CONTROL_HOVER,
			color = COLOR.CONTROL,
			no_outline = true,
		})
		if not ctx.editing then
			local del_parts = Dropdown.parts(dr.delete.x, dr.delete.y, dr.delete.w, dr.delete.h)
			Dropdown.draw(d, ctx.delete_ctrl, del_parts, ctx.delete_open, ctx.delete_hovered, body_z, {
				bg_hover = COLOR.CONTROL_HOVER,
				bg = COLOR.CONTROL,
				no_outline = true,
			})
		end
	end

	if ctx.editing then
		BlockLibraryPanel.draw_edit_form(d, z, dr, ctx)
		return
	end

	local function section_label(key, r)
		d:text_left(
			mod:localize(key),
			SUBHEADING_FONT_SIZE,
			r.x,
			r.y,
			text_z,
			r.w,
			r.h,
			{ 255, 140, 140, 140 },
			SUBHEADING_FONT
		)
	end

	local function section_text(text, r, color)
		if not text then
			return
		end
		d:text(text, BODY_FONT_SIZE, r.x, r.y, text_z, r.w, r.h, color or COLOR.ROW_TEXT, nil, false, { "top", "left" })
	end

	section_label("lib_section_title", dr.title_label)
	d:text_left_fit(
		details.label,
		HEADING_FONT_SIZE,
		dr.heading.x,
		dr.heading.y,
		text_z,
		dr.heading.w,
		dr.heading.h,
		COLOR.TITLE_TEXT,
		HEADING_FONT,
		nil,
		0
	)

	section_label("lib_section_description", dr.desc_label)
	section_text(details.summary, dr.summary)

	section_label("lib_section_tags", dr.tags_label)
	section_text(details.tags_line, dr.tags, COLOR.NOTE_TEXT)

	section_label("lib_section_meta", dr.meta_label)
	local line = 0
	local function meta_line(text, color)
		local y = dr.meta.y + line * LINE_H
		if text and y + LINE_H <= dr.meta.y + dr.meta.h then
			d:text_left(text, BODY_FONT_SIZE, dr.meta.x, y, text_z, dr.meta.w, LINE_H, color or COLOR.NOTE_TEXT)
			line = line + 1
		end
	end
	meta_line(details.nodes_line)
	meta_line(details.sources_line)
	meta_line(details.saved_line)

	if details.requires_line then
		section_label("lib_section_requires", dr.requires_label)
		section_text(
			details.requires_line,
			dr.requires,
			details.requires_missing and COLOR.WARN_TEXT or COLOR.NOTE_TEXT
		)
	end

	if #dr.binds > 0 then
		d:text_left(
			mod:localize("lib_read_from"),
			BODY_FONT_SIZE,
			dr.bind_label.x,
			dr.bind_label.y,
			text_z,
			dr.bind_label.w,
			dr.bind_label.h,
			COLOR.ROW_TEXT
		)
		for i = 1, #dr.binds do
			local r = dr.binds[i]
			local slot = details.bind_options[i]
			local active = ctx.bind_to == slot
			Button.draw(
				d,
				"lib_bind_" .. i,
				r.x,
				r.y,
				body_z,
				r.w,
				r.h,
				i == 1 and mod:localize("lib_bind_you") or mod:localize("lib_bind_player", i),
				{
					color = active and COLOR.BUTTON_HOVER_ACTIVE or COLOR.BUTTON,
					hover = active and COLOR.BUTTON_HOVER_ACTIVE or COLOR.BUTTON_HOVER,
					pressed = active and COLOR.BUTTON_HOVER_ACTIVE or COLOR.BUTTON_BIND_PRESSED_INACTIVE,
					no_outline = true,
					on_click = function()
						ctx.on_bind(slot)
					end,
				}
			)
		end
	end

	local add_face = details.is_folder and mod:localize("lib_add_folder_to_canvas") or mod:localize("lib_add_to_canvas")
	Button.draw(d, "lib_add", dr.add.x, dr.add.y, body_z, dr.add.w, dr.add.h, add_face, {
		disabled = not ctx.can_add,
		on_click = ctx.on_add,
		color = COLOR.CONTROL_INVERT,
		hover = COLOR.CONTROL_INVERT_HOVER,
		pressed = COLOR.CONTROL_INVERT_ACTIVE,
		text_color = COLOR.CONTROL_INVERT_TEXT,
		text_size = 14,
		no_outline = true,
	})

	if details.update_count and details.update_count > 0 then
		local update_face = mod:localize("lib_update_to_current", details.update_count)
		Button.draw(d, "lib_update", dr.update.x, dr.update.y, body_z, dr.update.w, dr.update.h, update_face, {
			on_click = ctx.on_update,
			color = { 60, 0, 0, 0 },
			no_outline = true,
		})
	end

	if ctx.delete_open then
		Dropdown.draw_popup(
			d,
			dr.delete,
			Dropdown.options(ctx.delete_ctrl),
			ctx.delete_hover_index,
			z + POPUP_Z_OFFSET,
			0,
			nil,
			nil,
			nil,
			nil,
			nil,
			{
				no_outline = true,
			}
		)
	end
end

---@param d Draw
---@param z number
---@param dr LibraryDetails
---@param ctx table
function BlockLibraryPanel.draw_edit_form(d, z, dr, ctx)
	local body_z = z + 1
	local text_z = z + 2

	for i = 1, #dr.edit_fields do
		local label_rect = dr.edit_labels[i]
		d:text_left(
			ctx.edit_labels[i],
			BODY_FONT_SIZE,
			label_rect.x,
			label_rect.y,
			text_z,
			label_rect.w,
			label_rect.h,
			COLOR.ROW_TEXT
		)
		TextInput.draw(d, ctx.edit_ctrls[i], dr.edit_fields[i], ctx.edit_focused == i, ctx.edit_hovered == i, body_z, {
			no_outline = true,
			bg_hover = COLOR.CONTROL_HOVER,
			bg = COLOR.CONTROL,
		})
	end

	Button.draw(
		d,
		"lib_edit_save",
		dr.edit_save.x,
		dr.edit_save.y,
		body_z,
		dr.edit_save.w,
		dr.edit_save.h,
		mod:localize("lib_edit_save"),
		{
			on_click = ctx.on_save_edit,
			pressed = COLOR.CONTROL_ACTIVE,
			hover = COLOR.CONTROL_HOVER,
			color = COLOR.CONTROL,
			no_outline = true,
		}
	)
end

mod.block_library_panel_component = BlockLibraryPanel

return BlockLibraryPanel
