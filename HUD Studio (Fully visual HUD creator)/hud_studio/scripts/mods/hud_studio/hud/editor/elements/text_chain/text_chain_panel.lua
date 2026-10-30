
local mod = get_mod("hud_studio")

if mod.hud_studio_text_chain_panel_component then
	return mod.hud_studio_text_chain_panel_component
end

local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Label = mod:core(mod.hud_studio_label_component, "hud/editor/elements/field/label")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Icons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")

local COLOR = {

	STRIP = { 255, 62, 62, 62 },
	PIECE_TEXT = { 255, 235, 235, 235 },
	SCROLL_MARK = { 255, 255, 255, 255 },
	PIECE_PLACEHOLDER = { 255, 130, 130, 130 },
	PIECE_SELECTED = { 255, 104, 104, 104 },
	PIECE_HOVER = { 255, 94, 94, 94 },

	CHIP = { 255, 150, 150, 150 },
	SIDE_LABEL = { 255, 255, 255, 255 },
	TREE = PropertyCard.TREE_COLOR,
}

local SCROLL_STEP = 40

local ICONS = mod.dl.icons.icons
local SCROLL_TEXT = mod:localize("text_chain_scroll")
local SCROLL_LEFT_TEXT = ICONS.caret_left .. ICONS.caret_left .. " " .. SCROLL_TEXT
local SCROLL_RIGHT_TEXT = SCROLL_TEXT .. " " .. ICONS.caret_right .. ICONS.caret_right
local MOVE_LEFT_TEXT = ICONS.caret_left .. " " .. mod:localize("text_chain_move_left")
local MOVE_RIGHT_TEXT = mod:localize("text_chain_move_right") .. " " .. ICONS.caret_right
local SCROLL_MARK_SIZE = 12

local SCROLL_MARK_INSET = 3

local SCROLL_THUMB_MIN_W = 24

local SIDE_LABEL_SIZE = 13
local CHIP_W = 16

local TREE_Z = 0.25
local PLATE_Z = 0.5

local LINK_GAP = 3

local HIDDEN_TOOLTIP = { id = "text_chain_hidden_tooltip" }
local ADD_OPTS = { tooltip = { id = "text_chain_add_tooltip" }, styles = Button.styles.form }
local MOVE_LEFT_OPTS = { tooltip = { id = "text_chain_move_left_tooltip" }, styles = Button.styles.form }
local MOVE_RIGHT_OPTS = { tooltip = { id = "text_chain_move_right_tooltip" }, styles = Button.styles.form }

local DELETE_ICON_W = 30
local DELETE_OPTS = {
	tooltip = { id = "text_chain_delete_tooltip" },
	styles = { outline = Button.styles.form.outline, text = { neutral = { align = "left" } } },
	icon = function(d, x, y, z, w, h, color, backing_color)
		Icons.draw_trash_icon(d, x + w - DELETE_ICON_W, y, z, DELETE_ICON_W, h, color, backing_color)
	end,
}

local PIECE_IDS, POSITION_TEXT = {}, {}
local function piece_id(i)
	local id = PIECE_IDS[i]
	if not id then
		id = "tc_piece_" .. i
		PIECE_IDS[i] = id
		POSITION_TEXT[i] = tostring(i)
	end
	return id
end

local function button(d, id, rect, z, text, opts, enabled)
	opts.disabled = not enabled
	local _, mousedown = Button.draw(d, id, rect.x, rect.y, z, rect.w, rect.h, text, opts)
	return (mousedown and d.left_pressed) or false
end

local function draw_frame(d, lay, z)
	local bracket = lay.bracket
	local bottom = bracket.y + bracket.h

	if bracket.w > 0 then
		d:rect(bracket.x, bracket.y, z, 1, bracket.h, COLOR.TREE)
		d:rect(bracket.x + bracket.w - 1, bracket.y, z, 1, bracket.h, COLOR.TREE)
		d:rect(bracket.x, bottom, z, bracket.w, 1, COLOR.TREE)
	end

	local from_x = math.floor(bracket.x + bracket.w * 0.5)
	local to_x = lay.centre_x
	d:rect(from_x, bottom, z, 1, lay.elbow_y - bottom, COLOR.TREE)
	d:rect(math.min(from_x, to_x), lay.elbow_y, z, math.abs(to_x - from_x) + 1, 1, COLOR.TREE)
	d:rect(to_x, lay.elbow_y, z, 1, lay.trunk_bottom - LINK_GAP - lay.elbow_y, COLOR.TREE)
end

local TextChainPanel = {}

function TextChainPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z)
	PanelHeader.draw(d, panel, z, dragging, {
		title = ctx.title,
		close = { on_close_panel = ctx.on_close_panel },
	})

	local body_z = z + 1
	local ctrl_z = body_z + 1

	local strip = lay.strip
	d:rect(strip.x, strip.y, body_z, strip.w, strip.h, COLOR.STRIP)

	draw_frame(d, lay, body_z + TREE_Z)

	local plate = lay.visibility_plate
	d:rect(plate.x, plate.y, body_z + PLATE_Z, plate.w, plate.h, PanelBody.COLOR.BODY)

	local view = lay.scroll_view
	Scroll.claim(d, view, strip.x, strip.y, strip.w, strip.h, ctrl_z)
	if lay.scroll_max > 0 then
		Scroll.wheel(d, view, lay.scroll_max, SCROLL_STEP)

		local bar = lay.scroll_bar
		local bar_z = body_z + PLATE_Z
		local thumb_x, thumb_w = Scroll.thumb(
			bar.x,
			bar.w,
			lay.scroll_visible,
			lay.scroll_total,
			view.scroll or 0,
			lay.scroll_max,
			SCROLL_THUMB_MIN_W
		)
		d:rect(bar.x, bar.y, bar_z, bar.w, bar.h, C.COLOR.CTRL_BG)
		d:rect(thumb_x, bar.y, bar_z + 0.1, thumb_w, bar.h, C.COLOR.SCROLL_THUMB)
		if lay.clipped_left then
			local mark = lay.mark_left
			local text_x = strip.x + SCROLL_MARK_INSET
			d:text_left(
				SCROLL_LEFT_TEXT,
				SCROLL_MARK_SIZE,
				text_x,
				mark.y,
				ctrl_z,
				mark.x + mark.w - text_x,
				mark.h,
				COLOR.SCROLL_MARK,
				TextMetrics.FONT
			)
		end
		if lay.clipped_right then
			local mark = lay.mark_right
			d:text_right(
				SCROLL_RIGHT_TEXT,
				SCROLL_MARK_SIZE,
				mark.x,
				mark.y,
				ctrl_z,
				strip.x + strip.w - SCROLL_MARK_INSET - mark.x,
				mark.h,
				COLOR.SCROLL_MARK,
				TextMetrics.FONT
			)
		end
	end

	for i = 1, #lay.pieces do
		local piece, chip, info = lay.pieces[i], lay.chips[i], lay.piece_info[i]
		if piece.culled then
			goto next_piece
		end
		local selected = i == lay.selected
		local hovered, _, _, pressed =
			CursorState.test(d, piece_id(i), piece.x, chip.y, piece.w, piece.y + piece.h - chip.y, ctrl_z)
		if pressed and not selected then
			ctx.on_select(info.slot)
		end
		if selected or hovered then
			d:rect_rounded(
				piece.x,
				piece.y,
				ctrl_z,
				piece.w,
				piece.h,
				selected and COLOR.PIECE_SELECTED or COLOR.PIECE_HOVER
			)
		end
		local color = (info.placeholder and COLOR.PIECE_PLACEHOLDER) or info.color or COLOR.PIECE_TEXT

		d:text_left(info.text, lay.preview_size, piece.x, piece.y, ctrl_z + 1, panel.w, piece.h, color, TextMetrics.FONT)

		Chip.draw(d, POSITION_TEXT[i], chip.x, chip.y, ctrl_z, info.hidden and Chip.COLOR.OFF or COLOR.CHIP, CHIP_W)
		if hovered and info.hidden then
			Tooltip.draw(d, HIDDEN_TOOLTIP)
		end
		::next_piece::
	end

	if not lay.plus.culled and button(d, "tc_add", lay.plus, ctrl_z, "+", ADD_OPTS, lay.can_add) then
		ctx.on_add()
	end
	if button(d, "tc_move_left", lay.move_left, ctrl_z, MOVE_LEFT_TEXT, MOVE_LEFT_OPTS, lay.can_move_left) then
		ctx.on_move(-1)
	end
	if button(d, "tc_move_right", lay.move_right, ctrl_z, MOVE_RIGHT_TEXT, MOVE_RIGHT_OPTS, lay.can_move_right) then
		ctx.on_move(1)
	end
	if button(d, "tc_delete", lay.delete, ctrl_z, mod:localize("text_chain_delete"), DELETE_OPTS, lay.can_remove) then
		ctx.on_remove()
	end

	local side = lay.visibility_label
	if side.text then
		d:text_right(side.text, SIDE_LABEL_SIZE, side.x, side.y, ctrl_z, side.w, side.h, COLOR.SIDE_LABEL)
	end

	local labels = lay.labels
	for i = 1, #labels do
		local l = labels[i]
		Label.field(d, l, l.text, ctrl_z, l.hint)
	end

	local items = lay.items
	for i = 1, #items do
		Kinds.draw(d, items[i], ctrl_z, ctx.field_ctx)
	end
end

mod.hud_studio_text_chain_panel_component = TextChainPanel

return TextChainPanel
