---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_details_panel then
	return mod.hud_studio_block_library_details_panel
end

local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")
local Captions =
	mod:core(mod.hud_studio_block_library_captions, "hud/editor/elements/block_library/block_library_captions")
local EditFormPanel = mod:core(
	mod.hud_studio_block_library_edit_form_panel,
	"hud/editor/elements/block_library/block_library_edit_form_panel"
)

local icons = mod.dl.icons.icons

local HEADING_FONT_SIZE = Styles.HEADING_FONT_SIZE
local BODY_FONT_SIZE = Styles.BODY_FONT_SIZE
local SUBHEADING_FONT_SIZE = Styles.SUBHEADING_FONT_SIZE
local LINE_H = Styles.LINE_H
local HEADING_FONT = Styles.HEADING_FONT
local SUBHEADING_FONT = Styles.SUBHEADING_FONT
local COLOR = Styles.COLOR
local BIND_STYLES = Styles.BIND_STYLES
local BIND_STYLES_SELECTED = Styles.BIND_STYLES_SELECTED
local CONTROL_STYLES = Styles.CONTROL_STYLES
local ADD_STYLES = Styles.ADD_STYLES
local CANCEL_EDIT_STYLES = Styles.CANCEL_EDIT_STYLES
local UPDATE_STYLES = Styles.UPDATE_STYLES
local DROPDOWN_OPTS = Styles.DROPDOWN_OPTS

---@class BlockLibraryDetailsPanel
local DetailsPanel = {}

local EDIT_HOVER_ID = "lib_details_edit_hover"
local EDIT_HOVER_COLOR = { 200, 53, 58, 66 }

local edit_hover_color = { 0, 53, 58, 66 }
local edit_hover_text_color = { 0, COLOR.TITLE_TEXT[2], COLOR.TITLE_TEXT[3], COLOR.TITLE_TEXT[4] }

local EDIT_HOVER_FADE_SECONDS = 0.1
---@type { on: boolean, from: number, at: number }
local edit_hover = { on = false, from = 0, at = 0 }

---@param t number  the frame clock, seconds
---@return number alpha  0..1
local function edit_hover_alpha(t)
	local step = (t - edit_hover.at) / EDIT_HOVER_FADE_SECONDS
	if edit_hover.on then
		return math.min(1, edit_hover.from + step)
	end
	return math.max(0, edit_hover.from - step)
end

---@param on boolean
---@param t number
local function set_edit_hover(on, t)
	if edit_hover.on == on then
		return
	end
	edit_hover.from = edit_hover_alpha(t)
	edit_hover.at = t
	edit_hover.on = on
end

---@param d Draw
---@param z number
---@param dr LibraryDetailsRects
---@param bottom number
---@param ctx LibraryPanelView
local function draw_edit_hover(d, z, dr, bottom, ctx)
	local b = dr.bounds
	local x, w = b.x + 1, b.w - 1
	local y = dr.edit.y + dr.edit.h
	local h = bottom - y
	local plate_z = z + 3
	local hovered, clicked = CursorState.test(d, EDIT_HOVER_ID, x, y, w, h, plate_z)
	set_edit_hover(hovered, d.t)
	if clicked then
		ctx.on_edit()
	end
	local alpha = edit_hover_alpha(d.t)
	if alpha > 0 then
		edit_hover_color[1] = math.floor(EDIT_HOVER_COLOR[1] * alpha + 0.5)
		d:rect(x, y, plate_z, w, h, edit_hover_color)
		edit_hover_text_color[1] = math.floor(COLOR.TITLE_TEXT[1] * alpha + 0.5)
		d:text_center(
			mod:localize("lib_edit_overlay"),
			HEADING_FONT_SIZE,
			x,
			y,
			plate_z + 1,
			w,
			h,
			edit_hover_text_color,
			HEADING_FONT
		)
	end
end

---@type ButtonOpts
local DELETE_OPTS = {
	icon = EditorIcons.draw_trash_icon,
	styles = CONTROL_STYLES,
	tooltip = Tooltip.loc("lib_delete_tooltip"),
}

---@param d Draw
---@param dr LibraryDetailsRects
---@param z number
---@param ctx LibraryPanelView
local function draw_preview(d, dr, z, ctx)
	if not ctx.preview or dr.preview.h <= 0 then
		return
	end
	local material = CompositeMaterial.drawable(ctx.preview, d.ui_renderer)
	if material then
		d:texture(material, dr.preview.x, dr.preview.y, z, dr.preview.w, dr.preview.h)
	end
end

---@param d Draw
---@param z number
---@param dr LibraryDetailsRects
---@param ctx LibraryPanelView
function DetailsPanel.draw(d, z, dr, ctx)
	local body_z = z + 1
	local text_z = z + 2
	local details = ctx.details

	if not details then
		d:text_center(icons.rank, 120, dr.content.x, dr.content.y, text_z, dr.content.w, dr.content.h, COLOR.EMPTY_ICON)
		return
	end

	if details.origin == "user" then
		local edit_face = ctx.editing and mod:localize("lib_cancel_edit") or mod:localize("lib_edit")
		Button.draw(d, "lib_edit", dr.edit.x, dr.edit.y, body_z, dr.edit.w, dr.edit.h, edit_face, {
			tooltip = Tooltip.loc("lib_edit_tooltip"),
			on_click = ctx.on_edit,
			styles = ctx.editing and CANCEL_EDIT_STYLES or CONTROL_STYLES,
		})
		if not ctx.editing then
			local menu = ctx.delete_ctrl
			local item = menu.menu_item
			if not item then
				item = { ctrl = menu, parts = {}, popup_opts = DROPDOWN_OPTS }
				menu.menu_item = item
			end
			item.parts.box = dr.delete_menu
			local _, mousedown = Button.draw(
				d,
				"lib_delete",
				dr.delete.x,
				dr.delete.y,
				body_z,
				dr.delete.w,
				dr.delete.h,
				"",
				DELETE_OPTS
			)
			if mousedown and d.left_pressed then
				Popups.toggle_dropdown(menu)
			end
			Popups.track(item)
		end
	end

	if ctx.editing or details.origin ~= "user" then
		edit_hover.on, edit_hover.from = false, 0
	end

	if ctx.editing then
		EditFormPanel.draw(d, z, dr, ctx)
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
			COLOR.SUBHEADING_TEXT,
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
	draw_preview(d, dr, body_z, ctx)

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

	meta_line(details.tiers_line, details.tiers_warn and COLOR.WARN_TEXT or nil)
	meta_line(details.sources_line)
	meta_line(details.saved_line)
	if details.origin == "user" then
		draw_edit_hover(d, z, dr, dr.meta.y + line * LINE_H, ctx)
	end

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
			local is_spectated = slot == "player_spectated"
			local face = Captions.slot_face(slot, true)
			Button.draw(d, "lib_bind_" .. i, r.x, r.y, body_z, r.w, r.h, face, {
				shape = "round",
				tooltip = is_spectated and Tooltip.loc("lib_bind_spectated_tooltip") or Tooltip.loc("lib_bind_tooltip"),

				disabled = details.bind_from == nil,
				styles = active and BIND_STYLES_SELECTED or BIND_STYLES,
				on_click = function()
					ctx.on_bind(slot)
				end,
			})
		end
	end

	local add_face = details.is_folder and mod:localize("lib_add_folder_to_canvas") or mod:localize("lib_add_to_canvas")
	Button.draw(d, "lib_add", dr.add.x, dr.add.y, body_z, dr.add.w, dr.add.h, add_face, {
		shape = "round",
		tooltip = Tooltip.loc("lib_add_tooltip"),
		disabled = not ctx.can_add,
		on_click = ctx.on_add,
		styles = ADD_STYLES,
	})

	if details.update_count and details.update_count > 0 then
		local update_face = mod:localize("lib_update_to_current", details.update_count)
		Button.draw(d, "lib_update", dr.update.x, dr.update.y, body_z, dr.update.w, dr.update.h, update_face, {
			shape = "round",
			on_click = ctx.on_update,
			styles = UPDATE_STYLES,
		})
	end
end

mod.hud_studio_block_library_details_panel = DetailsPanel

return DetailsPanel
