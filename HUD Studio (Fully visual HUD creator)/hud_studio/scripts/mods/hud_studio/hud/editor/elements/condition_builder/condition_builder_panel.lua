
local mod = get_mod("hud_studio")

if mod.hud_studio_condition_builder_panel_component then
	return mod.hud_studio_condition_builder_panel_component
end

local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Label = mod:core(mod.hud_studio_label_component, "hud/editor/elements/field/label")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")

local GRIP_TOOLTIP = { id = "cb_drag_tooltip" }

local COLOR = {

	PILL_TRUE = { 255, 120, 220, 140 },
	PILL_FALSE = { 255, 60, 62, 70 },

	PILL_UNKNOWN = { 255, 44, 46, 52 },
	WHERE = { 255, 69, 69, 69 },
	PLATE_TEXT = { 150, 220, 220, 220 },
	SEPARATOR = { 255, 68, 68, 68 },

	HOLLOW = { 255, 80, 80, 80 },

	GRIP = { 130, 220, 220, 220 },
	GRIP_HOVER = { 255, 255, 255, 255 },
}

local DASH_Z = 4

local HOLLOW_CELLS = { "join", "lhs", "negate", "op", "rhs" }

local GRIP_IDS = {}
local function grip_id(i)
	local id = GRIP_IDS[i]
	if not id then
		id = "cb_grip_" .. i
		GRIP_IDS[i] = id
	end
	return id
end

local ConditionBuilderPanel = {}

function ConditionBuilderPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z)
	PanelHeader.draw(d, panel, z, dragging, {
		title_right = ctx.title,
		close = { on_close_panel = ctx.on_close_panel },
	})

	local body_z = z + 1

	local separator = lay.separator
	d:rect(separator.x, separator.y, body_z + 1, separator.w, separator.h, COLOR.SEPARATOR)

	if lay.info_key then
		local info = lay.info
		local chip_y = info.y + math.floor((info.h - Chip.H) / 2)
		local chip_w = Chip.draw(d, mod:localize("chip_info"), info.x, chip_y, body_z + 1, Chip.COLOR.INFO)
		local text_x = info.x + chip_w + Chip.GAP
		d:text_left(
			mod:localize(lay.info_key),
			14,
			text_x,
			info.y,
			body_z + 1,
			info.w - chip_w - Chip.GAP,
			info.h,
			COLOR.PLATE_TEXT
		)
	end

	local panel_hot = d.hot_owner_prev == d.claim_owner

	for i = 1, #lay.rows do
		local row = lay.rows[i]
		local cells = row.cells

		local where = cells.where
		if where and row.plate then

			local plate_z = Field.box(d, where.x, where.y, body_z + 1, where.w, where.h, COLOR.WHERE, true)
			d:text_center(row.plate, 14, where.x, where.y, plate_z + 1, where.w, where.h, COLOR.PLATE_TEXT)
		end

		if row.hollow then
			for k = 1, #HOLLOW_CELLS do
				local hollow = cells[HOLLOW_CELLS[k]]
				if hollow then
					d:rect_rounded(hollow.x, hollow.y, body_z + 1, hollow.w, hollow.h, COLOR.HOLLOW)
				end
			end
		end

		if row.index then
			local grip = cells.grip
			local rect = row.rect
			local lit = lay.drag_index == row.index
				or (lay.drag_index == nil and panel_hot and d:in_rect(rect.x, rect.y, rect.w, rect.h))
			local hovered, _, _, pressed = CursorState.test(d, grip_id(i), grip.x, grip.y, grip.w, grip.h, body_z + 1)
			if pressed then
				ctx.on_grip_press(row.index)
			end
			if hovered and lay.drag_index == nil then
				Tooltip.draw(d, GRIP_TOOLTIP)
			end
			EditorIcons.draw_drag_handle_icon(
				d,
				grip.x,
				grip.y,
				body_z + 1,
				grip.w,
				grip.h,
				lit and COLOR.GRIP_HOVER or COLOR.GRIP
			)
		end
	end

	local pills = lay.pills
	for i = 1, #pills do
		local pill = pills[i]
		local color = COLOR.PILL_UNKNOWN
		if pill.truth == true then
			color = COLOR.PILL_TRUE
		elseif pill.truth == false then
			color = COLOR.PILL_FALSE
		end
		d:rect(pill.rect.x, pill.rect.y + 4, body_z + 1, pill.rect.w, pill.rect.h - 8, color)
	end

	local labels = lay.labels
	for i = 1, #labels do
		local l = labels[i]
		Label.field(d, l, l.text, body_z + 1)
	end

	local items = lay.items
	for i = 1, #items do
		Kinds.draw(d, items[i], body_z, ctx.field_ctx)
	end

	local dashes = lay.dashes
	for i = 1, #dashes do
		local dash = dashes[i]
		d:text_center("-", 14, dash.x, dash.y, body_z + DASH_Z, dash.w, dash.h, COLOR.PLATE_TEXT)
	end
end

mod.hud_studio_condition_builder_panel_component = ConditionBuilderPanel

return ConditionBuilderPanel
