
local mod = get_mod("hud_studio")

if mod.hud_studio_threshold_designer_panel_component then
	return mod.hud_studio_threshold_designer_panel_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local ThresholdBar =
	mod:core(mod.hud_studio_threshold_bar_component, "hud/editor/elements/threshold_designer/threshold_bar")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")
local Label = mod:core(mod.hud_studio_label_component, "hud/editor/elements/field/label")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local ColorPickerController =
	mod:core(mod.hud_studio_color_picker_controller, "hud/editor/elements/color_picker/color_picker_controller")

local COLOR = {

	GHOST = { 255, 80, 80, 80 },
	SELECTED = C.COLOR.ROW_SELECTED,

	TRACK = { 190, 30, 30, 30 },
	BAND_HOVER = { 255, 255, 255, 255 },
	TREE = PropertyCard.TREE_COLOR,
}

local SWATCH_U0, SWATCH_U1 = 0.4, 0.6

local NUMBER_PAYLOAD = Thresholds.PAYLOADS.number
local SELECT_TOOLTIP = { id = "td_band_select_tooltip" }
local PREVIEW_OFF = { tooltip = { id = "td_preview_tooltip" }, styles = Button.styles.form }
local PREVIEW_ON = { tooltip = PREVIEW_OFF.tooltip, styles = Button.styles.selected }

local SWATCH_IDS = {}
local function swatch_id(i)
	local id = SWATCH_IDS[i]
	if not id then
		id = "td_swatch_" .. i
		SWATCH_IDS[i] = id
	end
	return id
end

local ThresholdDesignerPanel = {}

local LINK_GAP = 3

local BAR_LINK_DROP = 0.8
local BAR_LINK_NUDGE = 2

local BEHAVIOUR_LINK_RUN = 40

local FILL_Z = 1.5

local function draw_link(d, lay, z)
	local backing = lay.rows[lay.selected].backing
	local rgba = lay.rgba
	local from_x = backing.x + backing.w
	local trunk_x = math.floor((from_x + rgba.x) * 0.5)
	local from_y = math.floor(backing.y + backing.h * 0.5)

	local to_y = math.floor(rgba.y + rgba.h * 0.5)
	d:rect(from_x, from_y, z, trunk_x - from_x, 1, COLOR.TREE)
	d:rect(trunk_x, to_y, z, 1, from_y - to_y + 1, COLOR.TREE)
	d:rect(trunk_x, to_y, z, rgba.x - LINK_GAP - trunk_x, 1, COLOR.TREE)
end

local function draw_bar_link(d, lay, bands, z)
	local bar, rgba = lay.bar, lay.rgba

	local segment = 1
	for i = 1, #bands do
		if bands[i].index == lay.selected then
			segment = i
			break
		end
	end
	local segment_x, segment_w = ThresholdBar.segment(bar, segment, #bands)
	local from_x = math.floor(segment_x + segment_w * 0.5)
	local from_y = bar.y + bar.h

	local to_x = math.floor(rgba.x + rgba.h * 0.5)

	local run_y = math.floor(from_y + (lay.bands_label.y - from_y) * BAR_LINK_DROP) + BAR_LINK_NUDGE
	d:rect(from_x, from_y, z, 1, run_y - from_y, COLOR.TREE)
	d:rect(math.min(from_x, to_x), run_y, z, math.abs(to_x - from_x) + 1, 1, COLOR.TREE)
	d:rect(to_x, run_y, z, 1, rgba.y - LINK_GAP - run_y, COLOR.TREE)
end

local function draw_frame(d, lay, z)
	local behaviour, frame = lay.behaviour, lay.bar_frame
	local from_x = behaviour.x + behaviour.w + LINK_GAP
	local from_y = math.floor(behaviour.y + behaviour.h * 0.5)
	local trunk_x = from_x + BEHAVIOUR_LINK_RUN
	d:rect(from_x, from_y, z, trunk_x - from_x, 1, COLOR.TREE)
	d:rect(trunk_x, from_y, z, 1, frame.y - from_y, COLOR.TREE)
	d:rect(frame.x, frame.y, z, frame.w, 1, COLOR.TREE)
	d:rect(frame.x, frame.y, z, 1, frame.h, COLOR.TREE)
	d:rect(frame.x + frame.w - 1, frame.y, z, 1, frame.h, COLOR.TREE)
end

local function draw_fill(d, lay, z)
	local bar = lay.bar
	d:rect(bar.x, bar.y, z + 1, bar.w, bar.h, COLOR.TRACK)
	d:rect(bar.x, bar.y, z + FILL_Z, math.floor(bar.w * lay.preview_position), bar.h, lay.preview_color)
end

local function draw_rows(d, lay, backing_z, body_z)
	local pressed_row = nil
	local rows = lay.rows
	for i = 1, #rows do
		local row = rows[i]
		local swatch = row.swatch
		local entry = lay.list[i]
		if row.ghost then
			d:rect_rounded(row.pct.x, row.pct.y, body_z, row.pct.w, row.pct.h, COLOR.GHOST)
			d:rect_rounded(swatch.x, swatch.y, body_z, swatch.w, swatch.h, COLOR.GHOST)
		elseif i > lay.selectable_rows then

			d:rect_rounded(swatch.x, swatch.y, body_z, swatch.w, swatch.h, COLOR.GHOST)
		elseif lay.color_payload then
			if i == lay.selected then

				local backing = row.backing
				d:rect_rounded(backing.x, backing.y, backing_z, backing.w, backing.h, COLOR.SELECTED)
			end
			d:rect_rounded(
				swatch.x,
				swatch.y,
				body_z,
				swatch.w,
				swatch.h,
				(entry and entry.color) or Thresholds.DEFAULT_COLOR
			)
			local hovered, _, _, pressed =
				CursorState.test(d, swatch_id(i), swatch.x, swatch.y, swatch.w, swatch.h, body_z)
			if hovered then
				Tooltip.draw(d, SELECT_TOOLTIP)
			end
			if pressed then
				pressed_row = i
			end
		else
			ThresholdBar.draw_material(
				d,
				swatch.x,
				swatch.y,
				body_z,
				swatch.w,
				swatch.h,
				Thresholds.held(entry, NUMBER_PAYLOAD),
				SWATCH_U0,
				SWATCH_U1
			)
		end
	end
	return pressed_row
end

function ThresholdDesignerPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z)
	PanelHeader.draw(d, panel, z, dragging, {
		title_right = ctx.title,
		close = { on_close_panel = ctx.on_close_panel },
	})

	local backing_z = z + 1
	local body_z = z + 2
	local selected_row, preview_pressed = nil, false

	local headings = lay.heading_bars
	for i = 1, #headings do
		local heading = headings[i]
		local member_z =
			PropertyCard.draw_bar(d, heading.bar, heading.title, heading.text, z, nil, PropertyCard.EDGE_UV_LEFT)
		if heading.member then
			Kinds.draw(d, heading.member, member_z, ctx.field_ctx)
		end
	end

	if lay.preview_position then
		draw_fill(d, lay, body_z)
	end

	local bar = lay.bar
	local bands = ThresholdBar.draw(d, lay.list, bar, body_z, lay.band_scale, lay.bar_opts)
	if lay.color_payload then

		local hovered, _, _, pressed = CursorState.test(d, "td_bar", bar.x, bar.y, bar.w, bar.h, body_z)
		if hovered then
			local index = math.floor((d.cx - bar.x) / bar.w * #bands) + 1
			index = math.max(1, math.min(index, #bands))
			local row = bands[index].index or 1

			local band_x, band_w = ThresholdBar.segment(bar, index, #bands)
			d:outline(band_x, bar.y, body_z + 2, band_w, bar.h, COLOR.BAND_HOVER, "round")
			Tooltip.draw(d, mod:localize("td_band_edit_tooltip", row))
			if pressed then
				selected_row = row
			end
		end
	end

	local labels = lay.labels
	for i = 1, #labels do
		local l = labels[i]
		if l.group then
			Label.group(d, l.x, l.y, l.w, l.text, body_z + 1)
		else
			Label.field(d, l, l.text, body_z + 1)
		end
	end

	if lay.bar_frame then
		draw_frame(d, lay, body_z)
	end
	selected_row = draw_rows(d, lay, backing_z, body_z) or selected_row
	if lay.rgba then
		draw_link(d, lay, body_z)
		draw_bar_link(d, lay, bands, body_z)
	end

	local items = lay.items
	for i = 1, #items do
		Kinds.draw(d, items[i], body_z, ctx.field_ctx)
	end

	if lay.picker then
		ColorPickerController.draw_body(d, lay.picker_inputs, lay.picker, body_z, "td_color_picker")
	end

	local button = lay.preview_button
	if button then
		local running = lay.preview_position ~= nil
		local text = mod:localize(running and "td_preview_stop" or "td_preview_start")
		local _, mousedown = Button.draw(
			d,
			"td_preview",
			button.x,
			button.y,
			body_z,
			button.w,
			button.h,
			text,
			running and PREVIEW_ON or PREVIEW_OFF
		)
		preview_pressed = (mousedown and d.left_pressed) or false
	end

	return selected_row, preview_pressed
end

mod.hud_studio_threshold_designer_panel_component = ThresholdDesignerPanel

return ThresholdDesignerPanel
