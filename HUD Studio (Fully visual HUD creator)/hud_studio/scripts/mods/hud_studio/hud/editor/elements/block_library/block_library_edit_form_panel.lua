---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_edit_form_panel then
	return mod.hud_studio_block_library_edit_form_panel
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local ImageArea = mod:core(mod.hud_studio_image_area_component, "hud/editor/elements/field/image_area")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")

local BODY_FONT_SIZE = Styles.BODY_FONT_SIZE
local COLOR = Styles.COLOR
local ADD_STYLES = Styles.ADD_STYLES
local INPUT_STYLES = Styles.INPUT_STYLES
local DROPDOWN_OPTS = Styles.DROPDOWN_OPTS

---@class BlockLibraryEditFormPanel
local EditFormPanel = {}

---@param d Draw
---@param ctrl FormControl
---@param box Rect
---@param focused boolean  a text box holding the keyboard
---@param z number
---@param ctx LibraryPanelView
local function draw_edit_control(d, ctrl, box, focused, z, ctx)
	if ctrl.kind == "dropdown" then
		Kinds.draw_dropdown(d, ctrl, box, z, DROPDOWN_OPTS)
		return
	end
	local edit_pressed = TextInput.draw(d, ctrl, box, focused, z, {
		id = ctrl.token,
		styles = INPUT_STYLES,
	})
	if edit_pressed then
		ctx.on_press_textbox(ctrl, box, d)
	end
end

---@param d Draw
---@param z number
---@param dr LibraryDetailsRects
---@param ctx LibraryPanelView
function EditFormPanel.draw(d, z, dr, ctx)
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
		local box = dr.edit_fields[i]

		draw_edit_control(d, ctx.edit_ctrls[i], box, ctx.edit_focused == i, body_z, ctx)
		if ctx.edit_ctrls[i].multiline then
			Kinds.draw_corner_glyph(d, ctx.edit_ctrls[i], dr.edit_fields[i], body_z)
		end
	end

	ImageArea.draw_control(d, ctx.preview_ctrl, dr.edit_preview, body_z)

	for i = 1, #dr.edit_row_fields do
		local row = ctx.edit_rows[i]
		local label_rect = dr.edit_row_labels[i]
		d:text_left(
			row.label,
			BODY_FONT_SIZE,
			label_rect.x,
			label_rect.y,
			text_z,
			label_rect.w,
			label_rect.h,
			COLOR.ROW_TEXT
		)
		local focused = row.ctrl.kind ~= "dropdown" and ctx.is_focused(row.ctrl.token)

		local hot_before = d.hot_id
		CursorState.test(d, row, label_rect.x, label_rect.y, label_rect.w, label_rect.h, body_z)
		draw_edit_control(d, row.ctrl, dr.edit_row_fields[i], focused, body_z, ctx)
		local hovered = d.hot_id ~= hot_before and d.hot_id == d.hot_id_prev
		if hovered and row.tooltip and not Popups.dropdown_open(row.ctrl) then
			Tooltip.draw(d, row.tooltip)
		end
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
			styles = ADD_STYLES,
		}
	)
end

mod.hud_studio_block_library_edit_form_panel = EditFormPanel

return EditFormPanel
