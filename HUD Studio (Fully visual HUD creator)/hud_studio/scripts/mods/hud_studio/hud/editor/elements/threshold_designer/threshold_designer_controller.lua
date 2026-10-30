
local mod = get_mod("hud_studio")

if mod.hud_studio_threshold_designer_controller then
	return mod.hud_studio_threshold_designer_controller
end

local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local History = mod:core(mod.hud_studio_history, "document/history")
local Layout = mod:core(
	mod.hud_studio_threshold_designer_layout,
	"hud/editor/elements/threshold_designer/threshold_designer_layout"
)
local NodeForm = mod:core(mod.hud_studio_node_form, "hud/editor/forms/node_form")
local ThresholdFields = mod:core(mod.hud_studio_threshold_fields, "hud/editor/forms/threshold_fields")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Rgba = mod:core(mod.hud_studio_rgba_component, "hud/editor/elements/field/rgba")
local Toggles = mod:core(mod.hud_studio_toggles_component, "hud/editor/elements/field/toggles")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local ColorPicker = mod:core(mod.hud_studio_color_picker, "hud/editor/elements/color_picker/color_picker")
local ColorPickerController =
	mod:core(mod.hud_studio_color_picker_controller, "hud/editor/elements/color_picker/color_picker_controller")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local ThresholdPreview =
	mod:core(mod.hud_studio_threshold_preview, "hud/editor/elements/threshold_designer/threshold_preview")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Format = mod:core(mod.hud_studio_editor_format, "hud/editor/format")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local ThresholdDesignerPanel = mod:core(
	mod.hud_studio_threshold_designer_panel_component,
	"hud/editor/elements/threshold_designer/threshold_designer_panel"
)

local NUMERIC_PAYLOAD = { step = 0.05, min = 0, max = 1, decimals = 2 }

local MODE_BUTTON_H = 22
local MODE_TEXT_SIZE = 12
---@type ButtonOpts
local MODE_OFF_OPTS = {
	styles = {
		text = {
			neutral = { size = MODE_TEXT_SIZE, color = Toggles.OFF_STYLES.text.neutral.color },
			hover = Toggles.OFF_STYLES.text.hover,
		},
		backing = Toggles.OFF_STYLES.backing,
		outline = Toggles.OFF_STYLES.outline,
	},
}
---@type ButtonOpts
local MODE_ON_OPTS = {
	styles = {
		text = { neutral = { size = MODE_TEXT_SIZE } },
		backing = Toggles.ON_STYLES.backing,
	},
}

local RATIO_W = 110

local MIN_COLOR_ROWS = 6

---@class TdPreview
---@field started number  the editor clock when it was switched on
---@field scratch table   ThresholdPreview.sample's own

---@class TdState
---@field field string
---@field block boolean
---@field selected integer       the row the RGBA row and the picker edit. Rows sort only on open,

---@field preview TdPreview|nil  nil while the preview is off

---@class TdCtx
---@field state TdState|nil     nil when closed
---@field panel table           the floating panel box { x, y, w }
---@field lay table|nil         this frame's layout
---@field ctrls table           the row / ratio ctrl cache
---@field node Node|nil         the selected node
---@field block Block|nil       the block the selection is in
---@field field_ctx FieldCtx
---@field on_close_panel fun()

---@class ThresholdDesignerController
local ThresholdDesignerController = {}

---@param spec table|nil
---@return table|nil spec
function ThresholdDesignerController.spec(node, field, spec)
	if spec then
		return spec
	end
	return node and ThresholdFields.spec(node, field)
end

local function ensure_rows(spec, i)
	local list = spec.list
	local payload = Thresholds.payload(spec)
	for j = 1, i do
		if not list[j] then
			local default = payload.default
			list[j] = { pct = 0, [payload.key] = (type(default) == "table") and table.clone(default) or default }
		end
	end
	return list[i]
end

local function row_at(spec, i)
	return spec.list[i]
end

---@return boolean moved
local function sort_rows(spec)
	if ThresholdFields.scale(spec) == "boolean" then
		return false
	end
	local list = spec.list
	local moved = false
	for i = 2, #list do
		local entry = list[i]
		local pct = tonumber(entry.pct) or 0
		local slot = i - 1
		while slot >= 1 and (tonumber(list[slot].pct) or 0) > pct do
			list[slot + 1] = list[slot]
			slot = slot - 1
			moved = true
		end
		list[slot + 1] = entry
	end
	return moved
end

---@return FormControl
local function list_snapshot_ctrl(spec)
	return {
		get = function()
			return spec.list
		end,
		set = function(rows)
			local list = spec.list
			for j = #list, 1, -1 do
				list[j] = nil
			end
			for j = 1, #rows do
				list[j] = History.copy(rows[j])
			end
		end,
	}
end

---@return integer
function ThresholdDesignerController.row_count(spec)
	if ThresholdFields.scale(spec) == "boolean" then
		return #Thresholds.BOOL_ROWS
	end
	local n = #spec.list
	return math.min(math.max(n, 1) + 1, Layout.MAX_ROWS)
end

function ThresholdDesignerController.set_pct(spec, i, n)
	local list = spec.list
	if n == nil then

		if list[i] then
			table.remove(list, i)
		end
		return
	end
	local entry = ensure_rows(spec, i)
	entry.pct = n
end

function ThresholdDesignerController.set_payload(spec, i, value)
	ensure_rows(spec, i)[Thresholds.payload(spec).key] = value
end

---@type TextInputOpts
local PCT_INPUT_OPTS = { placeholder = false }

local BAND_VALUE_TOOLTIP = { id = "td_band_value_tooltip" }

---@param percent boolean  the percent scale: the box carries a "%"
---@return table ctrl
function ThresholdDesignerController.pct_ctrl(spec, i, percent)
	return Control.text({
		token = "td/pct/" .. i,
		suffix = percent and "%" or nil,
		input_opts = PCT_INPUT_OPTS,
		undo_snapshot = list_snapshot_ctrl(spec),
		get = function()
			local e = row_at(spec, i)
			if e and e.pct ~= nil then
				return Format.value(e.pct)
			end
			return (i == 1) and "0" or ""
		end,
		set = function(v)
			ThresholdDesignerController.set_pct(spec, i, tonumber(v))
		end,
	})
end

---@type TextInputOpts
local MIRROR_INPUT_OPTS = { styles = { backing = { neutral = { color = C.COLOR.CTRL_BG_DISABLED } } } }

---@return FormControl
function ThresholdDesignerController.bool_label_ctrl(i)
	local row = Thresholds.BOOL_ROWS[i]
	local text = row and row.text or ""
	return Control.text({
		disabled = true,
		input_opts = MIRROR_INPUT_OPTS,

		token = "td/bool/" .. i,
		get = function()
			return text
		end,
		set = function() end,
	})
end

---@param always_default boolean?
---@param token string?  the focus key of the numeric / the colour's channel boxes
---@return table ctrl
function ThresholdDesignerController.value_ctrl(spec, i, always_default, token)
	local payload = Thresholds.payload(spec)
	local key = payload.key
	local shows_default = always_default or i == 1

	if key == "number" then
		return Control.numeric({
			tooltip = BAND_VALUE_TOOLTIP,
			token = token,
			step = NUMERIC_PAYLOAD.step,
			min = NUMERIC_PAYLOAD.min,
			max = NUMERIC_PAYLOAD.max,
			decimals = NUMERIC_PAYLOAD.decimals,
			get = function()
				local e = row_at(spec, i)
				local held = e and e[key]
				if held ~= nil then
					return held
				end

				return payload.default
			end,
			set = function(v)
				ThresholdDesignerController.set_payload(spec, i, v)
			end,
		})
	end

	return Control.rgba({
		tooltip = BAND_VALUE_TOOLTIP,
		token = token,

		inline_picker = true,
		get = function()
			local e = row_at(spec, i)
			return (e and e[key]) or (shows_default and payload.default or nil)
		end,
		set = function(c)
			ThresholdDesignerController.set_payload(spec, i, c)
		end,
	})
end

---@return FormControl[]
local function scale_buttons(cache)
	local scale = cache.scale
	local buttons = {}
	for i = 1, #scale.items do
		local option = scale.items[i]
		buttons[i] = Control.button({

			field = "td/scale/" .. option.value,
			text = option.text,
			tooltip = scale.tooltip,
			button_opts = function()
				return scale.get() == option.value and MODE_ON_OPTS or MODE_OFF_OPTS
			end,

			on_click = function()
				cache.field_ctx.edit(scale, option.value)
			end,
		})
	end
	return buttons
end

---@type ButtonOpts
local DELETE_OPTS = {
	icon = EditorIcons.draw_trash_icon,
	styles = {
		backing = { neutral = { color = { 255, 73, 73, 73 } }, hover = { color = { 255, 56, 56, 56 } } },
		outline = { neutral = false },
	},
}

---@return FormControl
local function delete_ctrl(cache)
	return Control.button({
		field = "td/delete_band",
		text = "",
		button_opts = DELETE_OPTS,
		tooltip = { id = "td_band_delete_tooltip" },
		disabled = function()
			return cache.scale_mode == "boolean" or cache.spec.list[cache.state.selected] == nil
		end,
		on_click = function()
			cache.field_ctx.edit(cache.pct[cache.state.selected], "")
		end,
	})
end

---@param state TdState
function ThresholdDesignerController.ctrls(cache, state, node, field, spec, row_count, node_type, prefix)
	local scale = ThresholdFields.scale(spec)
	local mirrored = ThresholdFields.uses_mirror(spec)
	if cache.spec ~= spec or cache.field ~= field then

		state.selected = 1
		state.preview = nil
		cache.picker = nil
	end
	if cache.spec ~= spec or cache.field ~= field or cache.scale_mode ~= scale or cache.mirrored ~= mirrored then
		cache.spec, cache.field, cache.scale_mode, cache.mirrored = spec, field, scale, mirrored
		cache.pct = {}
		cache.value = {}
		cache.current = nil
		cache.max = nil
		cache.scale = nil
		cache.scale_buttons = nil
		cache.ratio = nil
		cache.behaviour = nil
	end
	cache.scale = cache.scale or ThresholdFields.scale_control(node, field, spec)
	cache.state = state
	cache.delete = cache.delete or delete_ctrl(cache)
	cache.scale_buttons = cache.scale_buttons or scale_buttons(cache)
	cache.behaviour = cache.behaviour or ThresholdFields.behaviour_control(spec)

	cache.ratio = cache.ratio or ThresholdFields.ratio_control(node, node_type, spec)
	local boolean_scale = scale == "boolean"
	for i = 1, row_count do
		cache.pct[i] = cache.pct[i]
			or (
				boolean_scale and ThresholdDesignerController.bool_label_ctrl(i)
				or ThresholdDesignerController.pct_ctrl(spec, i, scale == "percent")
			)
		cache.value[i] = cache.value[i]
			or ThresholdDesignerController.value_ctrl(spec, i, boolean_scale, prefix .. "/value/" .. i)
	end
	return cache
end

local function control_parts(kind, r)
	return Kinds.parts(kind, r.x, r.y, r.w, r.h)
end

local function field_item(ctrl, rect, parts)
	return {
		t = "field",
		ctrl = ctrl,
		parts = parts,
		ctrl_rect = rect,
		label_rect = { x = rect.x, y = rect.y, w = rect.w, h = 0 },
	}
end

---@return table items, table labels, number height
local function ratio_stacks(node, node_type, field, spec, prefix, panel, y, cache)

	local left, right = Layout.columns(panel.x, panel.w)

	local mirror = ThresholdFields.uses_mirror(spec) and ThresholdFields.mirror(node_type) or nil

	if not cache.current then
		if mirror then

			cache.current =
				NodeForm.mirror_group(node, node_type, prefix, mirror.current, mod:localize("field_label_current"))

			cache.max = ThresholdFields.scale(spec) == "percent"
					and NodeForm.mirror_group(node, node_type, prefix, mirror.max, mod:localize("field_label_max"))
				or nil
		else
			cache.current =
				ThresholdFields.input_group(node, prefix, field, "current", mod:localize("field_label_current"), spec)

			cache.max = ThresholdFields.input_group(node, prefix, field, "max", mod:localize("field_label_max"), spec)
		end
	end

	local items, labels = {}, {}
	local h = math.max(
		Layout.stack_group(cache.current, left.x, y, left.w, items, labels),
		Layout.stack_group(cache.max, right.x, y, right.w, items, labels)
	)

	for i = 1, #items do
		local it = items[i]
		it.parts = control_parts(it.ctrl.kind, it.ctrl_rect)
	end
	return items, labels, h
end

---@return integer
local function last_selectable(spec, boolean_scale)
	if boolean_scale then
		return #Thresholds.BOOL_ROWS
	end

	return math.min(math.max(#spec.list, 1), Layout.MAX_ROWS)
end

---@param state TdState
---@return table|nil lay  the Layout.layout geometry, plus { items, labels, list, spec, ... }
local function layout(panel, state, node, field, cache, spec_override)
	local spec = ThresholdDesignerController.spec(node, field, spec_override)
	if not spec then
		return nil
	end

	local node_type = node and node.type and NodeTypes.get(node.type)
	local row_count = ThresholdDesignerController.row_count(spec)

	local prefix = "td/" .. tostring((node and (node.id or node.type)) or "block") .. "/" .. field
	ThresholdDesignerController.ctrls(cache, state, node, field, spec, row_count, node_type, prefix)

	local scale = ThresholdFields.scale(spec)
	local boolean_scale = scale == "boolean"
	local color_payload = Thresholds.payload(spec).bar_style == "color"

	local selectable = last_selectable(spec, boolean_scale)
	for i = 1, selectable do
		local token = cache.pct[i].token
		if token and TextEdit.is_focused(token) then
			state.selected = i
		end
	end
	state.selected = math.min(state.selected or 1, selectable)

	local ratio_items, ratio_labels, ratio_h = ratio_stacks(
		node,
		node_type,
		field,
		spec,
		prefix,
		panel,
		Layout.ratio_y(panel.y, PropertyCard.BAR_HEIGHT, MODE_BUTTON_H),
		cache
	)

	local geo = Layout.layout(panel.x, panel.y, panel.w, row_count, {
		ratio_h = ratio_h,
		heading_h = PropertyCard.BAR_HEIGHT,
		scale_h = MODE_BUTTON_H,
		picker_h = color_payload and ColorPicker.HEIGHT or nil,
		picker_w = ColorPicker.WIDTH,
		picker_pad = ColorPicker.PAD,

		min_rows = (color_payload and not boolean_scale) and MIN_COLOR_ROWS or nil,
	})

	local items = ratio_items
	local labels = ratio_labels

	local function add_label(rect, text)
		labels[#labels + 1] = { x = rect.x, y = rect.y, w = rect.w, h = rect.h, text = text, group = true }
	end

	local function heading(rect, text, ctrl, width)
		local bar = PropertyCard.bar(rect.x, rect.y, rect.w)
		local member = nil
		if ctrl then
			member = PropertyCard.bar_member(bar, ctrl, width, Dropdown.parts)
			member.dropdown_opts = PropertyCard.BAR_DROPDOWN_OPTS
		end
		return { bar = bar, member = member, title = PropertyCard.bar_title(bar), text = text }
	end

	if geo.behaviour then
		items[#items + 1] = field_item(cache.behaviour, geo.behaviour, control_parts("dropdown", geo.behaviour))
	end
	geo.heading_bars = {
		heading(geo.headings.mode, cache.scale.label),

		heading(geo.headings.values, mod:localize("td_values_heading"), cache.ratio, RATIO_W),
		heading(geo.headings.designer, mod:localize("td_designer_heading")),
	}

	local scale_boxes = Layout.scale_boxes(geo.scale.ctrl, #cache.scale_buttons)
	for i = 1, #scale_boxes do
		items[#items + 1] = field_item(cache.scale_buttons[i], scale_boxes[i], { box = scale_boxes[i] })
	end

	add_label(geo.bands_label, mod:localize("td_bands_label"))

	for i = 1, row_count do
		local r = geo.rows[i]
		items[#items + 1] = field_item(cache.pct[i], r.pct, control_parts("text", r.pct))
		if not color_payload then
			items[#items + 1] = field_item(cache.value[i], r.value, control_parts(cache.value[i].kind, r.value))
		end
	end

	if color_payload then

		local selected_ctrl = cache.value[state.selected]
		local rgba = geo.rgba
		items[#items + 1] = field_item(selected_ctrl, rgba, Rgba.parts(rgba.x, rgba.y, rgba.w, rgba.h))
		items[#items + 1] = field_item(cache.delete, geo.delete_button, { box = geo.delete_button })

		cache.picker = cache.picker or ColorPickerController.seed(selected_ctrl)
		cache.picker.ctrl = selected_ctrl
		geo.picker_state = cache.picker
	end

	geo.items = items
	geo.labels = labels
	geo.list = spec.list
	geo.band_scale = scale
	geo.spec = spec
	geo.color_payload = color_payload
	geo.selectable_rows = selectable
	geo.selected = state.selected
	return geo
end

---@param ctx TdCtx
---@param state TdState
---@return table|nil spec
local function block_spec(ctx, state)
	if not state.block then
		return nil
	end
	local rec = ctx.block and ctx.block[state.field]
	return (rec and rec.kind == "thresholds" and rec.thresholds) or nil
end

---@param ctx TdCtx
---@param ctrl FormControl
---@return TdState|nil
function ThresholdDesignerController.open(ctx, ctrl)
	if not ctrl.field then
		return nil
	end
	local block_target = ctrl.td_block == true
	if not block_target and not ctx.node then
		return nil
	end
	local state = { field = ctrl.field, block = block_target, selected = 1 }

	local spec = ThresholdDesignerController.spec(ctx.node, state.field, block_spec(ctx, state))
	if spec then
		local before = History.copy(spec.list)
		if sort_rows(spec) then
			local snapshot_ctrl = list_snapshot_ctrl(spec)
			History.record(
				History.call("field", snapshot_ctrl, before, false, ctx.block),
				History.call("field", snapshot_ctrl, History.copy(spec.list), false, ctx.block)
			)
		end
	end
	return state
end

---@param ctx TdCtx
---@return table|nil spec
function ThresholdDesignerController.open_spec(ctx)
	return ThresholdDesignerController.spec(ctx.node, ctx.state.field, block_spec(ctx, ctx.state))
end

---@param ctx TdCtx
---@return table|nil lay
function ThresholdDesignerController.layout(ctx)
	local state = ctx.state
	if not state then
		return nil
	end

	ctx.ctrls.field_ctx = ctx.field_ctx
	if state.block then
		return layout(ctx.panel, state, nil, state.field, ctx.ctrls, block_spec(ctx, state))
	end
	return layout(ctx.panel, state, ctx.node, state.field, ctx.ctrls)
end

---@type ThresholdBarOpts
local BAR_OPTS = { labels = true }

---@param state TdState
---@param t number  the editor clock
local function fill_preview(lay, state, t)
	local preview = state.preview
	if not preview then
		lay.preview_position, lay.preview_color = nil, nil
		return
	end
	lay.preview_position, lay.preview_color = ThresholdPreview.sample(lay.spec, t - preview.started, preview.scratch)
end

---@param d Draw
---@param ctx TdCtx
---@param z number
function ThresholdDesignerController.draw(d, ctx, z)
	local lay = ctx.lay
	if not lay then
		return
	end

	local node = ctx.node
	ctx.title = string.format(
		"%s → %s",
		(node and (node.label or node.id)) or "?",

		(ctx.state.field:gsub("^%l", string.upper):gsub("_", " "):gsub("(%a)(%d+)$", "%1 %2"))
	)
	local state = ctx.state
	local spec = lay.spec
	BAR_OPTS.percent = lay.band_scale == "percent"
	local behaviour = Thresholds.behaviour(spec)
	BAR_OPTS.gradient = behaviour == "gradient"
	BAR_OPTS.smooth = behaviour == "smooth"
	BAR_OPTS.material = not lay.color_payload
	lay.bar_opts = BAR_OPTS
	if lay.color_payload then
		fill_preview(lay, state, d.t or 0)
		lay.picker_inputs = Popups.inline_picker_inputs(ctx.field_ctx, lay.picker_state)
	end

	local selected_row, preview_pressed =
		ThresholdDesignerPanel.draw(d, ctx.panel, z, lay, PanelHeader.dragging(d, ctx.panel), ctx)
	if selected_row and selected_row ~= state.selected then

		TextEdit.commit()
		state.selected = selected_row
	end
	if preview_pressed then
		state.preview = (not state.preview) and { started = d.t or 0, scratch = {} } or nil
	end
end

mod.hud_studio_threshold_designer_controller = ThresholdDesignerController

return ThresholdDesignerController
