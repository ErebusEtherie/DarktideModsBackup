
local mod = get_mod("hud_studio")

if mod.hud_studio_text_chain_controller then
	return mod.hud_studio_text_chain_controller
end

local Layout = mod:core(mod.hud_studio_text_chain_layout, "hud/editor/elements/text_chain/text_chain_layout")
local NodeForm = mod:core(mod.hud_studio_node_form, "hud/editor/forms/node_form")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local History = mod:core(mod.hud_studio_history, "document/history")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Stack = mod:core(mod.hud_studio_layout_stack, "hud/editor/elements/layout/stack")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local TextChainPanel = mod:core(mod.hud_studio_text_chain_panel_component, "hud/editor/elements/text_chain/text_chain_panel")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PANEL = C.PANEL

---@class TcState
---@field node Node
---@field slot integer|nil  the selected segment's storage slot
---@field preview ScrollView  the preview's horizontal scroll, px
---@field reveal boolean|nil  the next layout scrolls the selected piece into view

---@class TextChainPieceInfo
---@field slot integer
---@field text string
---@field placeholder boolean  the segment has no value
---@field hidden boolean       the segment has a value but is not drawn
---@field color number[]|nil   the segment's own colour

---@class TcCtx
---@field state TcState|nil     nil when closed
---@field panel EditorPanel
---@field lay TextChainGeometry|nil  this frame's layout
---@field ctrls table           the per-slot control cache
---@field node Node|nil         the selected node
---@field block Block|nil       the block the selection is in
---@field ui table              the UI renderer, for measuring the preview
---@field field_ctx FieldCtx
---@field title string|nil      set by draw
---@field commit fun()          recompile + save the selection's block
---@field on_close_panel fun()
---@field on_select fun(slot: integer)
---@field on_add fun()
---@field on_remove fun()
---@field on_move fun(direction: integer)

---@class TextChainController
local TextChainController = {}

local EMPTY = {}
local BAND = {}

local STRIP_CELLS = {}

---@param ctrl FormControl
---@return boolean
local function shown(ctrl)
	return not (ctrl.hidden and ctrl.hidden())
end

local node_type_of = NodeForm.node_type_of
local segment_key = NodeForm.segment_key

---@param node Node
---@return integer[]
function TextChainController.segments(node)
	local node_type = node_type_of(node)
	local max = node_type and node_type.value_segments or 0
	local list, listed = {}, {}
	local order = node.style and node.style.segment_order
	if type(order) == "table" then
		for i = 1, #order do
			local slot = order[i]
			if type(slot) == "number" and slot >= 1 and slot <= max and slot % 1 == 0 and not listed[slot] then
				listed[slot] = true
				list[#list + 1] = slot
			end
		end
	else
		for slot = 1, max do
			if NodeForm.segment_has_value(node, slot) then
				list[#list + 1] = slot
			end
		end
	end
	if #list == 0 then
		list[1] = 1
	end
	return list
end

local SELECTED_SETTING = "editor_text_chain_selected"

local remembered = nil

---@param list integer[]
---@param slot integer|nil
---@return integer|nil
local function position_of(list, slot)
	for i = 1, #list do
		if list[i] == slot then
			return i
		end
	end
	return nil
end

---@param list integer[]
---@param slot integer|nil
local function remember(list, slot)
	local position = position_of(list, slot)
	if position and position ~= remembered then
		remembered = position
		mod:set(SELECTED_SETTING, position)
	end
end

---@param node Node
---@return NodeDataSnapshot
local function snapshot(node)
	return {
		values = History.copy(node.values),
		style = History.copy(node.style),
		callbacks = History.copy(node.callbacks),
	}
end

---@param ctx TcCtx
---@param mutate fun(node: Node, list: integer[]): boolean|nil
local function edit(ctx, mutate)
	local state, block = ctx.state, ctx.block
	if not (state and block) or Session.is_mod_block(block) then
		return
	end
	local node = state.node
	local list = TextChainController.segments(node)
	local before = snapshot(node)
	if mutate(node, list) == false then
		return
	end
	node.style = node.style or {}
	node.style.segment_order = list
	History.record(
		History.call("set_node_data", block, node, before),
		History.call("set_node_data", block, node, snapshot(node))
	)
	remember(list, state.slot)

	table.clear(ctx.ctrls)
	ctx.commit()
end

---@param ctx TcCtx
function TextChainController.add(ctx)
	edit(ctx, function(node, list)
		local node_type = node_type_of(node)
		local max = node_type and node_type.value_segments or 0
		if #list >= max then
			return false
		end
		local slot = 1
		while position_of(list, slot) do
			slot = slot + 1
		end

		NodeForm.clear_segment(node, slot)
		list[#list + 1] = slot
		ctx.state.slot = slot
		ctx.state.reveal = true
	end)
end

---@param ctx TcCtx
function TextChainController.remove(ctx)
	edit(ctx, function(node, list)
		local position = position_of(list, ctx.state.slot)
		if not position then
			return false
		end
		NodeForm.clear_segment(node, list[position])
		if #list > 1 then
			table.remove(list, position)
		end
		ctx.state.slot = list[math.min(position, #list)]
		ctx.state.reveal = true
	end)
end

---@param ctx TcCtx
---@param direction integer
function TextChainController.move(ctx, direction)
	edit(ctx, function(_, list)
		local position = position_of(list, ctx.state.slot)
		local target = position and position + direction
		if not target or target < 1 or target > #list then
			return false
		end
		list[position], list[target] = list[target], list[position]
		ctx.state.reveal = true
	end)
end

---@param ctx TcCtx
---@param slot integer
function TextChainController.select(ctx, slot)
	local state = ctx.state
	if state then
		state.slot = slot
		state.reveal = true
		remember(TextChainController.segments(state.node), slot)
	end
end

---@param node Node|nil
---@return boolean
local function is_chain(node)
	local node_type = node and node_type_of(node)
	return node_type ~= nil
		and node_type.value_segments ~= nil
		and node.values ~= nil
		and node.values.value_mode == "chain"
end

---@param ctx TcCtx
---@return TcState|nil
function TextChainController.open(ctx)
	local node = ctx.node
	if not is_chain(node) then
		return nil
	end

	remembered = tonumber(mod:get(SELECTED_SETTING))
	local slot = remembered and TextChainController.segments(node)[remembered] or nil
	return { node = node, slot = slot, preview = { scroll = 0 }, reveal = true }
end

local PREVIEW_SIZE = 20
local PREVIEW_SIZE_MIN = 12

local MEASURE_FENCE = "|"

TextChainController.PREVIEW_SIZE = PREVIEW_SIZE
TextChainController.PREVIEW_SIZE_MIN = PREVIEW_SIZE_MIN

local item = Stack.item

---@param ctx TcCtx
---@return TextChainGeometry|nil lay
function TextChainController.layout(ctx)
	local state, block = ctx.state, ctx.block
	local node = state and state.node
	if not (state and block and node == ctx.node and is_chain(node)) then
		return nil
	end
	local node_type = node_type_of(node)
	local read_only = Session.is_mod_block(block)

	local cache = ctx.ctrls
	if cache.node ~= node then
		table.clear(cache)
		cache.node = node
	end

	local list = TextChainController.segments(node)
	local selected = position_of(list, state.slot) or 1
	local slot = list[selected]
	state.slot = slot

	local controls = cache[slot]
	if not controls then
		controls = NodeForm.segment(node, node_type, "tc/" .. tostring(node.id or node.type), slot, block)

		local stack = { controls.content.mode }
		for i = 1, #controls.content.controls do
			stack[#stack + 1] = controls.content.controls[i]
		end
		controls.content_stack = stack
		cache[slot] = controls
	end

	local style = node.style or EMPTY
	local preview = node_type.segment_preview

	local node_color = node_type.preview_color and node_type.preview_color(node)

	local piece_info, widths = {}, {}
	local measured_total = 0
	local fence_w = TextMetrics.measure(ctx.ui, MEASURE_FENCE)
	local placeholder = mod:localize("text_chain_piece_empty")
	for i = 1, #list do
		local piece_slot = list[i]
		local text, hidden, bound_color = nil, false, nil
		if preview then
			text, hidden, bound_color = preview(node, piece_slot)
		end
		local shown_text = placeholder
		if text then
			shown_text = (style[segment_key("prefix", piece_slot)] or "")
				.. text
				.. (style[segment_key("suffix", piece_slot)] or "")
			if i < #list then
				shown_text = shown_text .. (style[segment_key("separator", piece_slot)] or "")
			end
		end
		local color = style[segment_key("segment_color", piece_slot)]
		piece_info[i] = {
			slot = piece_slot,
			text = shown_text,
			placeholder = text == nil,
			hidden = hidden,
			color = bound_color or (type(color) == "table" and color or node_color),
		}
		widths[i] = TextMetrics.measure(ctx.ui, MEASURE_FENCE .. shown_text .. MEASURE_FENCE) - 2 * fence_w
		measured_total = measured_total + widths[i]
	end

	local panel = ctx.panel
	local preview_w = Layout.preview_width(panel.w)
	local room = preview_w - Layout.PLUS_SPAN - #list
	local control_size = TextMetrics.CONTROL_FONT_SIZE
	local preview_size = PREVIEW_SIZE
	if measured_total * PREVIEW_SIZE / control_size > room then
		preview_size = math.max(PREVIEW_SIZE_MIN, math.floor(room / measured_total * control_size))
	end
	local total, before_selected = Layout.PLUS_SPAN, 0
	for i = 1, #list do
		widths[i] = math.max(Layout.PIECE_MIN_W, math.ceil(widths[i] * preview_size / control_size))
		if i < selected then
			before_selected = before_selected + widths[i]
		end
		total = total + widths[i]
	end

	local view = state.preview
	local view_w, scroll_max = Layout.preview_view(panel.w, total)
	if state.reveal then
		state.reveal = nil
		Scroll.reveal(view, before_selected, before_selected + widths[selected], view_w, scroll_max)
	else
		Scroll.clamp(view, scroll_max)
	end

	local visibility_rows = Layout.rows(controls.visibility.controls)
	local content_h = Layout.stack(controls.content_stack, 0, 0, 0, nil, nil)
	local decimals_shown = not controls.decimals.hidden()
	local geo = Layout.layout(
		panel.x,
		panel.y,
		panel.w,
		widths,
		selected,
		visibility_rows,
		content_h,
		view.scroll,
		decimals_shown
	)

	local items, labels = {}, {}
	local function label_above(rect, text, hint)
		labels[#labels + 1] = {
			x = rect.x,
			y = rect.y - PANEL.FIELD_LABEL_H,
			w = rect.w,
			h = PANEL.FIELD_LABEL_H,
			text = text,
			hint = hint,
		}
	end

	items[#items + 1] = item(controls.visibility.mode, geo.visibility_mode)

	geo.visibility_label.text = visibility_rows > 0 and controls.visibility.label or nil
	local column = geo.visibility
	Layout.stack(controls.visibility.controls, column.x, column.y, column.w, items, nil, true)

	if not controls.hide_zero.hidden() then
		items[#items + 1] = item(controls.hide_zero, geo.hide_zero)
		label_above(geo.hide_zero, controls.hide_zero.label)
	end

	column = geo.content
	Layout.stack(controls.content_stack, column.x, column.y, column.w, items, labels)
	for _, name in ipairs({ "prefix", "suffix", "separator" }) do
		items[#items + 1] = item(controls[name], geo[name])
		label_above(geo[name], controls[name].label, controls[name].hint)
	end

	if geo.decimals then
		items[#items + 1] = item(controls.decimals, geo.decimals)
		label_above(geo.decimals, controls.decimals.label)
	end

	local strip = geo.secondary
	local band = Band.reset(BAND, strip.x, strip.w, 0, Layout.CELL_GAP)
	local function place_cell(ctrl, x, width)
		local rect = { x = x, y = strip.y, w = width, h = strip.h }
		items[#items + 1] = item(ctrl, rect)
		if ctrl.label or ctrl.hint then
			label_above(rect, ctrl.label, ctrl.hint)
		end
	end
	local function pack(ctrl, width, side)
		if not shown(ctrl) then
			return
		end
		place_cell(ctrl, side(band, width), width)
	end

	pack(controls.size, Layout.NUMBER_W, Band.left)
	pack(controls.color_mode, Layout.COLOR_MODE_W, Band.left)
	local cells = STRIP_CELLS
	for i = #cells, 1, -1 do
		cells[i] = nil
	end
	local total = 0
	if shown(controls.color) then
		cells[1], total = controls.color, 2
	end
	for i = 1, #controls.color_binding do
		local ctrl = controls.color_binding[i]
		if shown(ctrl) then
			cells[#cells + 1], total = ctrl, total + (ctrl.weight or 2)
		end
	end
	local rest_x, rest_w = Band.rest(band)
	local before = 0
	for i = 1, #cells do
		local weight = cells[i].weight or 2
		local cell_x, cell_w = Band.share(rest_x, rest_w, #cells, Layout.CELL_GAP, i, before, weight, total)
		before = before + weight
		place_cell(cells[i], cell_x, cell_w)
	end

	for i = 1, #items do
		local it = items[i]
		local box = it.ctrl_rect
		it.parts = Kinds.parts(it.ctrl.kind, box.x, box.y, box.w, box.h, it.ctrl)
	end

	geo.items = items
	geo.labels = labels
	geo.piece_info = piece_info
	geo.selected = selected
	geo.preview_size = preview_size
	geo.scroll_view = view
	geo.read_only = read_only
	geo.can_add = not read_only and #list < (node_type.value_segments or 0)
	geo.can_remove = not read_only
	geo.can_move_left = not read_only and selected > 1
	geo.can_move_right = not read_only and selected < #list
	return geo
end

---@param d Draw
---@param ctx TcCtx
---@param z number
function TextChainController.draw(d, ctx, z)
	local lay = ctx.lay
	if not lay then
		return
	end
	local node = ctx.state.node
	ctx.title = mod:localize("panel_text_chain_title_dynamic", node.label or node.id or "?")
	TextChainPanel.draw(d, ctx.panel, z, lay, PanelHeader.dragging(d, ctx.panel), ctx)
end

mod.hud_studio_text_chain_controller = TextChainController

return TextChainController
