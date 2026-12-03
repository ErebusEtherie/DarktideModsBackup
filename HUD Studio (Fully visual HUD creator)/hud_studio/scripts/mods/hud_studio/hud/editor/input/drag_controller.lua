---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_drag_controller then
	return mod.hud_studio_drag_controller
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local BlocksTree = mod:core(mod.hud_studio_blocks_tree, "hud/editor/models/blocks_tree")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local History = mod:core(mod.hud_studio_history, "document/history")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")
local Guides = mod:core(mod.hud_studio_guides, "document/guides")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")

local index_of = Geometry.index_of
local node_extent = Geometry.node_extent
local node_bounds = Geometry.node_bounds
local block_bounds = Geometry.block_bounds

---@class DragController
local DragController = {}

---@class BlockDrag
---@field snap_h integer|nil  the horizontal guide a Shift-move is snapped to this frame
---@field snap_v integer|nil  the vertical one
---@field kind "block"
---@field index integer   index into Session.blocks()
---@field grab_x number       cursor's grab offset from the block origin, canvas space
---@field grab_y number
---@field start_x number       start offset, so the release can tell a click from a move
---@field start_y number
---@field slow_x number       the Ctrl-slowed virtual cursor (see slowed_cursor), canvas space
---@field slow_y number
---@field last_x number       last frame's real cursor
---@field last_y number
---@field active boolean|nil   the cursor has cleared C.MOVE_DRAG_THRESHOLD; never goes back
---@field clone boolean|nil    armed under Ctrl+Shift: copies the block on its first real travel
---@field cloned { block: Block, node: Node|nil }|nil  set once the drag carries that copy: the original (see clone_on_travel)

---@class NodeDrag
---@field snap_h integer|nil  the horizontal guide a Shift-move is snapped to this frame
---@field snap_v integer|nil  the vertical one
---@field kind "node"
---@field bi integer      block the node lives in
---@field block Block
---@field node Node
---@field grab_x number       grab offset from the node origin, relative to the block offset
---@field block_zoom number       the block's zoom, frozen at press
---@field grab_y number
---@field start_x number       start offset
---@field start_y number
---@field slow_x number       as BlockDrag's
---@field slow_y number
---@field last_x number
---@field last_y number
---@field active boolean|nil   as BlockDrag's
---@field clone boolean|nil    as BlockDrag's
---@field cloned { block: Block, node: Node|nil }|nil

---@class ResizeDrag
---@field kind "resize"
---@field bi integer
---@field block Block
---@field node Node
---@field grab_x number       grab offset from the bottom-right corner
---@field block_zoom number       the block's zoom, frozen at press
---@field grab_y number
---@field node_x number       node top-left at press, screen px
---@field node_y number
---@field start_w number       size at press
---@field start_h number
---@field start_offset_x number       node offset at press
---@field start_offset_y number
---@field aspect_w number|nil  size when the aspect mode came on; nil while it is off
---@field aspect_h number|nil

---@class GroupResizeMember
---@field offset number[]        the node's live offset
---@field size number[]|nil      its live style.size
---@field start_offset number[]  both at press
---@field start_size number[]

---@class GroupResizeDrag
---@field kind "group_resize"
---@field bi integer
---@field block Block
---@field members GroupResizeMember[]
---@field block_zoom number      the block's zoom, frozen at press
---@field press_x number         the canvas-space cursor at press
---@field press_y number
---@field origin number[]        the group's top-left at press, block space
---@field start_size number[]    the group's size at press
---@field width number           the group's size now (corner drag)
---@field height number
---@field aspect_w number|nil    that size when the aspect mode came on; nil while it is off
---@field aspect_h number|nil

---@class RotateDrag
---@field kind "rotate"
---@field bi integer
---@field block Block
---@field node Node
---@field store "style"|"values"  which node table holds this type's fixed rotation
---@field press_y number       screen y at press
---@field start_rotation number       rotation at press, degrees

---@class BlockScaleDrag
---@field kind "blockscale"
---@field index integer   index into Session.blocks(), for the save
---@field block Block
---@field press_x number       screen x at press
---@field start_scale number       block.scale.value at press (1.0 when unauthored)

---@class TextSelDrag
---@field kind "textsel"
---@field box table|nil          multiline only: the box being hit-tested
---@field box_x number|nil       single-line only: the box's left edge
---@field multiline boolean|nil
---@field word table|nil         anchor run { lo, hi } of a double-click-and-drag

---@class ColorPickDrag
---@field kind "colorpick"
---@field ctrl table      the colour control
---@field region string   which picker region the press landed in
---@field box table       the picker box
---@field inline_state ColorPickerState?  an inline picker's own state (see Popups.apply_colorpick)

---@class NumStepDrag
---@field kind "numstep"
---@field ctrl table        the numeric control
---@field dir integer       1 or -1
---@field repeat_at number  when the next auto-repeat step is due
---@field dirty boolean|nil the repeat has stepped at least once, so release saves

---@class BoxSelectDrag
---@field kind "box_select"
---@field bi integer|nil       the node-edited block whose nodes are picked; nil = pick blocks
---@field press_x number       press point, canvas space
---@field press_y number
---@field cursor number[]      { x, y } live cursor, canvas space
---@field active boolean|nil   past the threshold; never goes back
---@field hits table[]|nil     { block, node?, bi, ni? } per member, in document order
---@field exit_on_click boolean|nil  a release with no box steps out of node-editing

---@class ReorderConditionDrag
---@field kind "reorder_condition"
---@field block Block
---@field spec table      the conditions spec whose rows reorder
---@field row table       the dragged row
---@field before table[]  spec.rows at press, for the undo
---@field changed boolean|nil

---@class ReorderListDrag
---@field kind "reorder_list"
---@field ctrl FormControl  the handle pressed
---@field entry table       the dragged entry
---@field before any        the reorder's snapshot at press, for the undo
---@field changed boolean|nil

---@class GuideDrag
---@field kind "guide"
---@field axis "h"|"v"
---@field id integer
---@field grab number                 cursor minus the line at the press, design px along the axis
---@field press number                the cursor at the press, along the axis
---@field slow number                 the virtual cursor along the axis (Ctrl slows it)
---@field last number                 the real cursor last frame, along the axis
---@field before GuidesSetting        the guides at the press, for the undo
---@field working GuidesSetting       the copy the drag edits, shown through Guides.preview
---@field moved boolean|nil          past the click threshold: a release saves rather than opens the form

---@alias Drag GuideDrag|BlockDrag|NodeDrag|ResizeDrag|RotateDrag|BlockScaleDrag|TextSelDrag|ColorPickDrag|NumStepDrag|ReorderDrag|BoxSelectDrag|ReorderConditionDrag|ReorderListDrag|LibraryReorderDrag

---@class DragCtx
---@field tree BlocksTree                        reorder autoscroll
---@field now number                             numstep repeat timing
---@field ui_renderer table|nil                  textsel caret hit-testing (nil before the first draw)
---@field ctrl_held fun(): boolean               resize mode, rotate snap
---@field shift_held fun(): boolean              resize mode
---@field alt_held fun(): boolean                resize mode
---@field open_guides fun()                      a click on a guide: the guides' form
---@field save fun(bi: integer, what: string|nil)  write one block's file
---@field save_canvas fun()                      folder reorder, on release
---@field commit_field fun(ctrl: table)           colorpick / numstep, on release
---@field record_field fun(ctrl: table, before: any, after: any)  colorpick, on release
---@field commit_rebind fun(ctrl: table)          reorder_list, on release: save and recompile
---@field enter_edit_block fun(bi: integer)      block release: clicked, not moved
---@field collapse_multi fun(block: Block, node: Node|nil, row_click: boolean|nil)  node / tree row release: clicked, not moved, so a multi-selection becomes that one
---@field run_reorder fun(pass: function, drag: ReorderDrag, cy: number)
---@field condition_reorder fun(drag: ReorderConditionDrag, cy: number)
---@field condition_reorder_release fun(drag: ReorderConditionDrag)
---@field numeric_apply fun(ctrl: table, dir: integer)
---@field block_on_canvas fun(block: Block): boolean  box_select: skip trashed / hidden blocks
---@field select_members fun(members: table[], bi: integer|nil)  box_select, on release
---@field step_out_of_edit fun()                 box_select release: clicked, not dragged
---@field clone fun(drag: BlockDrag|NodeDrag): boolean  copy the dragged thing in place and retarget the drag to it
---@field unclone fun(drag: BlockDrag|NodeDrag)  Escape on a cloned drag: drop the copy

local NUM_HOLD_DELAY = 0.35
local NUM_REPEAT_INTERVAL = 0.035

local function round_offset(off)
	if not off then
		return
	end
	off[1] = math.floor((off[1] or 0) + 0.5)
	off[2] = math.floor((off[2] or 0) + 0.5)
end

local function record_xy(block, tbl, from_x, from_y)
	History.record(
		History.call("set_xy", block, tbl, from_x, from_y),
		History.call("set_xy", block, tbl, tbl[1], tbl[2])
	)
end

local function moved_past_threshold(off, sx, sy, threshold)
	threshold = threshold or C.BEGIN_DRAG_THRESHOLD
	return off and (math.abs((off[1] or 0) - sx) > threshold or math.abs((off[2] or 0) - sy) > threshold)
end

local BOX_SELECT_TESTS = {
	touch = function(box_x0, box_y0, box_x1, box_y1, x0, y0, x1, y1)
		return x0 < box_x1 and x1 > box_x0 and y0 < box_y1 and y1 > box_y0
	end,
	inside = function(box_x0, box_y0, box_x1, box_y1, x0, y0, x1, y1)
		return x0 >= box_x0 and x1 <= box_x1 and y0 >= box_y0 and y1 <= box_y1
	end,
}

local RESIZE_MODIFIERS = {
	{ key = "shift", held = "shift_held", setting = "editor_resize_shift" },
	{ key = "ctrl", held = "ctrl_held", setting = "editor_resize_ctrl" },
	{ key = "alt", held = "alt_held", setting = "editor_resize_alt" },
}

---@param ctx DragCtx
---@return table<string, boolean>
local function resize_modes(ctx)
	local modes = {}
	for i = 1, #RESIZE_MODIFIERS do
		local modifier = RESIZE_MODIFIERS[i]
		if ctx[modifier.held]() then
			modes[mod:get(modifier.setting) or "free"] = true
		end
	end
	if not modes.free then
		modes[mod:get("editor_resize_default") or "free"] = true
	end
	return modes
end

local AXIS_SLOW_STEP = 3

local AXIS_MOVE_SLOW_CAP = 6

local AXIS_RESIZE_SLOW = 6

---@return table|nil modifier  a RESIZE_MODIFIERS entry
local function opposite_modifier()
	local chosen = mod:get("editor_gizmo_opposite_key") or "auto"
	local first_free
	for i = 1, #RESIZE_MODIFIERS do
		local modifier = RESIZE_MODIFIERS[i]
		if modifier.key == chosen then
			return modifier
		end
		if not first_free and mod:get(modifier.setting) ~= "centre" then
			first_free = modifier
		end
	end
	return chosen == "auto" and first_free or nil
end

---@param ctx DragCtx
---@param skip_centre boolean
---@param cap number|nil
---@param skip_modifier table|nil
---@return number divisor
local function axis_slow_divisor(ctx, skip_centre, cap, skip_modifier)
	local held_count = 0
	for i = 1, #RESIZE_MODIFIERS do
		local modifier = RESIZE_MODIFIERS[i]
		if
			modifier ~= skip_modifier
			and ctx[modifier.held]()
			and not (skip_centre and mod:get(modifier.setting) == "centre")
		then
			held_count = held_count + 1
		end
	end
	if held_count == 0 then
		return 1
	end
	return math.min(held_count * AXIS_SLOW_STEP, cap or math.huge)
end

---@param x number  the canvas-space cursor
---@param y number
---@return number travel  total since the press
local function axis_travel(drag, x, y, divisor)
	local cursor = drag.axis == 1 and x or y
	drag.axis_travel = drag.axis_travel + (cursor - drag.axis_cursor) / divisor
	drag.axis_cursor = cursor
	return drag.axis_travel
end

local function restore_offset(off, drag)
	if off then
		off[1] = drag.start_x
		off[2] = drag.start_y
	end
	return true
end

---@return number x, number y  the virtual cursor, canvas space
local function slowed_cursor(ctx, drag, x, y)
	local divisor = ctx.ctrl_held() and AXIS_SLOW_STEP or 1
	drag.slow_x = drag.slow_x + (x - drag.last_x) / divisor
	drag.slow_y = drag.slow_y + (y - drag.last_y) / divisor
	drag.last_x, drag.last_y = x, y
	return drag.slow_x, drag.slow_y
end

local function held_still(drag, x, y)
	drag.active = drag.active or moved_past_threshold({ x, y }, drag.last_x, drag.last_y, C.MOVE_DRAG_THRESHOLD)
	return not drag.active
end

local function straighten(ctx, drag, off)
	if not ctx.alt_held() then
		return
	end
	if math.abs(off[1] - drag.start_x) < math.abs(off[2] - drag.start_y) then
		off[1] = drag.start_x
	else
		off[2] = drag.start_y
	end
end

local GUIDE_SNAP_PX = 6

---@param off number[]
---@param unit number
local function snap_to_guides(drag, off, x0, y0, x1, y1, unit)
	local pad = C.BLOCK_GRAB_PAD * HudScale.pct()
	local screen_w, screen_h = HudScale.screen()
	local guides = Guides.get()
	local delta_x, snap_v = Guides.snap_axis(guides.v, math.floor(screen_w), x0 + pad, x1 - pad, GUIDE_SNAP_PX)
	local delta_y, snap_h = Guides.snap_axis(guides.h, math.floor(screen_h), y0 + pad, y1 - pad, GUIDE_SNAP_PX)
	if delta_x then
		off[1] = off[1] + delta_x / unit
	end
	if delta_y then
		off[2] = off[2] + delta_y / unit
	end
	drag.snap_h, drag.snap_v = snap_h, snap_v
end

local function clone_on_travel(ctx, drag, off)
	if not (drag.clone and moved_past_threshold(off, drag.start_x, drag.start_y)) then
		return false
	end
	drag.clone = nil
	off[1], off[2] = drag.start_x, drag.start_y
	return ctx.clone(drag)
end

---@param peers table[] | nil
---@return table[] | nil
local function arm_peers(peers)
	if not peers then
		return nil
	end
	for i = 1, #peers do
		local peer = peers[i]
		peer.start_x = peer.off[1] or 0
		peer.start_y = peer.off[2] or 0
	end
	return peers
end

local function move_peers(drag, dx, dy)
	local peers = drag.peers
	if not peers then
		return
	end
	for i = 1, #peers do
		local peer = peers[i]
		peer.off[1] = peer.start_x + dx
		peer.off[2] = peer.start_y + dy
	end
end

local function release_peers(ctx, drag)
	local peers = drag.peers
	if not peers then
		return
	end
	for i = 1, #peers do
		local peer = peers[i]
		round_offset(peer.off)
		if moved_past_threshold(peer.off, peer.start_x, peer.start_y, drag.axis and 0 or nil) then
			record_xy(peer.block, peer.off, peer.start_x, peer.start_y)
			ctx.save(peer.bi)
		end
	end
end

local function restore_peers(drag)
	local peers = drag.peers
	if not peers then
		return
	end
	for i = 1, #peers do
		local peer = peers[i]
		peer.off[1] = peer.start_x
		peer.off[2] = peer.start_y
	end
end

local KINDS = {}

KINDS.reorder = {
	update = function(ctx, drag, cx, cy)
		ctx.run_reorder(BlocksTree.update_node_reorder, drag, cy)
		BlocksTree.drag_autoscroll(ctx.tree, cy, ctx.now)
	end,

	release = function(ctx, drag)
		History.resume()
		if not drag.changed then

			ctx.collapse_multi(drag.from_block, drag.node, true)
			return
		end
		local from = drag.from
		local to_block = Session.block_at(drag.bi)
		if from and drag.from_block and to_block then
			local moved, nodes = from.nodes, to_block.nodes

			local slots, offsets = {}, {}
			for i = 1, #moved do
				local offset = moved[i].offset or { 0, 0 }
				slots[i] = index_of(nodes, moved[i])
				offsets[i] = { offset[1] or 0, offset[2] or 0 }
			end
			History.record(
				History.call("move_nodes_to", drag.from_block, moved, from.slots, from.offsets, from.group),
				History.call("move_nodes_to", to_block, moved, slots, offsets, drag.node.group)
			)

			if drag.picked and to_block ~= drag.from_block then
				local members = {}
				for i = 1, #moved do
					table.insert(
						members,
						moved[i] == drag.node and 1 or #members + 1,
						{ block = to_block, node = moved[i], bi = drag.bi, ni = slots[i] }
					)
				end
				ctx.select_members(members, drag.bi)
			end
		end
		for bi in pairs(drag.saves or { [drag.bi] = true }) do
			ctx.save(bi)
		end
	end,
}

KINDS.reorder_block = {

	update = function(ctx, drag, cx, cy)
		ctx.run_reorder(BlocksTree.update_block_reorder, drag, cy)
		BlocksTree.drag_autoscroll(ctx.tree, cy, ctx.now)
	end,

	release = function(ctx, drag)
		History.resume()
		if drag.changed or drag.refiled then
			History.record(
				History.call(
					"restore_block_slot",
					drag.block,
					drag.from_folder,
					drag.from_index,
					drag.from_trashed_from
				),
				History.call(
					"restore_block_slot",
					drag.block,
					Session.folder_of(drag.block),
					index_of(Session.blocks(), drag.block),
					drag.block.trashed_from
				)
			)
		end
		for block in pairs(drag.refiled or {}) do
			ctx.save(index_of(Session.blocks(), block), "re-filed block")
			if not Session.is_trashed(block) then
				Session.warn_group_reads(block, block.folder)
			end
		end
		if not (drag.changed or drag.refiled) then

			ctx.collapse_multi(drag.block, nil, true)
		end
	end,
}

KINDS.reorder_condition = {
	update = function(ctx, drag, cx, cy)
		ctx.condition_reorder(drag, cy)
	end,
	release = function(ctx, drag)
		ctx.condition_reorder_release(drag)
	end,
}

KINDS.reorder_list = {
	update = function(ctx, drag, cx, cy)
		local reorder = drag.ctrl.reorder
		local list = reorder.list()
		local from = list and index_of(list, drag.entry)
		if not from then
			return
		end
		local above, below = from > 1 and reorder.middle(from - 1), from < #list and reorder.middle(from + 1)
		local to = nil
		if above and cy < above then
			to = from - 1
		elseif below and cy > below then
			to = from + 1
		end
		if to then
			list[from], list[to] = list[to], list[from]
			drag.changed = true
		end
	end,

	release = function(ctx, drag)
		if drag.changed then
			local snapshot = drag.ctrl.reorder.snapshot
			ctx.record_field(snapshot, drag.before, snapshot.get())
			ctx.commit_rebind(snapshot)
		end
	end,
}

KINDS.library_reorder = {
	update = function(ctx, drag, cx, cy)
		drag.move(cx, cy, ctx.now)
	end,
	release = function(ctx, drag)
		drag.release()
	end,
}

KINDS.reorder_folder = {
	update = function(ctx, drag, cx, cy)
		ctx.run_reorder(BlocksTree.update_folder_reorder, drag, cy)
		BlocksTree.drag_autoscroll(ctx.tree, cy, ctx.now)
	end,

	release = function(ctx, drag)
		History.resume()
		if drag.changed then
			local order = Session.folder_order()
			for i = 1, #order do
				if order[i] == drag.folder then
					History.record(
						History.call("move_folder_to", drag.folder, drag.from_pos),
						History.call("move_folder_to", drag.folder, i)
					)
					break
				end
			end
			ctx.save_canvas()
		end
	end,
}

KINDS.textsel = {

	update = function(ctx, drag, cx, cy)
		if not (ctx.ui_renderer and TextEdit.any_focused()) then
			return
		end
		local index
		if drag.multiline then
			local row, col = TextInput.multiline_rc_at(ctx.ui_renderer, drag.box, cx, cy)
			index = TextEdit.index_at_rc(row, col)
		else

			local left_x = drag.box_x + 4 - TextEdit.scroll_x()
			index = TextMetrics.caret_index_at_x(ctx.ui_renderer, left_x, cx)
		end
		TextInput.extend_selection(drag.word, index)
	end,
}

KINDS.colorpick = {
	update = function(ctx, drag, cx, cy)
		Popups.apply_colorpick(drag, cx, cy)
	end,

	release = function(ctx, drag)
		History.resume()
		ctx.record_field(drag.ctrl, drag.start_value, drag.ctrl.get and drag.ctrl.get())
		ctx.commit_field(drag.ctrl)
	end,
}

KINDS.numstep = {
	update = function(ctx, drag)
		if ctx.now >= drag.repeat_at then
			ctx.numeric_apply(drag.ctrl, drag.dir)
			drag.dirty = true
			drag.repeat_at = ctx.now + NUM_REPEAT_INTERVAL
		end
	end,

	release = function(ctx, drag)
		if drag.dirty then
			ctx.commit_field(drag.ctrl)
		end
	end,
}

KINDS.node = {
	update = function(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
		local block, node = drag.block, drag.node

		if drag.axis then
			local divisor = axis_slow_divisor(ctx, false, AXIS_MOVE_SLOW_CAP)
			local start = drag.axis == 1 and drag.start_x or drag.start_y
			node.offset[drag.axis] = start + axis_travel(drag, ccx, ccy, divisor) / drag.block_zoom
			move_peers(drag, node.offset[1] - drag.start_x, node.offset[2] - drag.start_y)
			return
		end
		if held_still(drag, ccx, ccy) then
			return
		end
		local boff = block.offset or { 0, 0 }

		local shift_x, shift_y = Session.shift_of(block)

		local node_shift_x, node_shift_y = Session.node_shift_of(node)
		local slow_x, slow_y = slowed_cursor(ctx, drag, ccx, ccy)
		node.offset[1] = (slow_x - dcx - (boff[1] or 0) - shift_x) / drag.block_zoom - drag.grab_x - node_shift_x
		node.offset[2] = (slow_y - dcy - (boff[2] or 0) - shift_y) / drag.block_zoom - drag.grab_y - node_shift_y
		straighten(ctx, drag, node.offset)
		if clone_on_travel(ctx, drag, node.offset) then
			KINDS.node.update(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
			return
		end
		drag.snap_h, drag.snap_v = nil, nil
		if ctx.shift_held() then
			local hud_scale = HudScale.pct()
			local x0, y0, x1, y1 = Geometry.node_bounds(block, node, dcx, dcy, hud_scale)
			snap_to_guides(drag, node.offset, x0, y0, x1, y1, hud_scale * drag.block_zoom)
		end
		move_peers(drag, node.offset[1] - drag.start_x, node.offset[2] - drag.start_y)
	end,
	release = function(ctx, drag)
		local off = drag.node and drag.node.offset
		round_offset(off)

		if drag.cloned or moved_past_threshold(off, drag.start_x, drag.start_y, drag.axis and 0 or nil) then
			record_xy(drag.block, off, drag.start_x, drag.start_y)
			ctx.save(drag.bi)
		elseif not drag.axis and drag.node then

			ctx.collapse_multi(drag.block, drag.node)
		end
		release_peers(ctx, drag)

		if drag.cloned then
			History.commit()
		end
	end,
	cancel = function(ctx, drag)
		if drag.cloned then
			ctx.unclone(drag)
			return true
		end
		restore_peers(drag)
		return restore_offset(drag.node and drag.node.offset, drag)
	end,
}

KINDS.resize = {

	update = function(ctx, drag, cx, cy, ccx, ccy)
		local size = drag.node.style.size
		local offset = drag.node.offset

		if drag.axis then
			local axis = drag.axis
			local opposite = opposite_modifier()
			local reversed = opposite ~= nil and ctx[opposite.held]()
			local centred = not reversed and resize_modes(ctx).centre == true
			local divisor = axis_slow_divisor(ctx, true, nil, opposite) > 1 and AXIS_RESIZE_SLOW or 1
			local travel = axis_travel(drag, ccx, ccy, divisor) / drag.block_zoom
			local start_size = axis == 1 and drag.start_w or drag.start_h
			local start_offset = axis == 1 and drag.start_offset_x or drag.start_offset_y
			local new_size = start_size + travel * (centred and 2 or 1)
			size[axis] = math.max(1, math.min(4000, math.floor(new_size + 0.5)))

			local pinned_share = reversed and 1 or centred and 0.5 or 0
			offset[axis] = math.floor(start_offset - (size[axis] - start_size) * pinned_share + 0.5)
			return
		end
		local modes = resize_modes(ctx)

		local new_w = ((ccx - drag.grab_x) - drag.node_x) / drag.block_zoom
		local new_h = ((ccy - drag.grab_y) - drag.node_y) / drag.block_zoom

		if modes.centre then
			new_w = drag.start_w + 2 * (new_w - drag.start_w)
			new_h = drag.start_h + 2 * (new_h - drag.start_h)
		end

		if not modes.aspect then
			drag.aspect_w, drag.aspect_h = nil, nil
		elseif not drag.aspect_w then
			drag.aspect_w, drag.aspect_h = size[1], size[2]
		end

		if modes.aspect and drag.aspect_w > 0 and drag.aspect_h > 0 then
			local factor = math.max(new_w / drag.aspect_w, new_h / drag.aspect_h)
			new_w = drag.aspect_w * factor
			new_h = drag.aspect_h * factor
		elseif modes.square then
			new_w = math.max(new_w, new_h)
			new_h = new_w
		end
		size[1] = math.max(1, math.min(4000, math.floor(new_w + 0.5)))
		size[2] = math.max(1, math.min(4000, math.floor(new_h + 0.5)))

		local grow_x = modes.centre and (size[1] - drag.start_w) / 2 or 0
		local grow_y = modes.centre and (size[2] - drag.start_h) / 2 or 0
		offset[1] = math.floor(drag.start_offset_x - grow_x + 0.5)
		offset[2] = math.floor(drag.start_offset_y - grow_y + 0.5)
	end,

	release = function(ctx, drag)
		local size = drag.node.style and drag.node.style.size
		local offset = drag.node.offset
		round_offset(size)
		if size and (size[1] ~= drag.start_w or size[2] ~= drag.start_h) then
			record_xy(drag.block, size, drag.start_w, drag.start_h)
			if offset[1] ~= drag.start_offset_x or offset[2] ~= drag.start_offset_y then
				record_xy(drag.block, offset, drag.start_offset_x, drag.start_offset_y)
			end
			ctx.save(drag.bi)
		end
	end,
}

---@param axis 1|2
---@param scale number
---@param pinned_share number  where the pin sits along the group: 0 = its near edge, 0.5 = its centre, 1 = its far edge
local function scale_group_axis(drag, axis, scale, pinned_share)
	local origin = drag.origin[axis] + drag.start_size[axis] * pinned_share
	local members = drag.members
	for i = 1, #members do
		local member = members[i]
		local near = math.floor(origin + (member.start_offset[axis] - origin) * scale + 0.5)
		local far = origin + (member.start_offset[axis] + member.start_size[axis] - origin) * scale
		member.offset[axis] = near
		if member.size then
			member.size[axis] = math.max(1, math.min(4000, math.floor(far + 0.5) - near))
		end
	end
end

KINDS.group_resize = {

	update = function(ctx, drag, cx, cy, ccx, ccy)
		local start_w, start_h = drag.start_size[1], drag.start_size[2]

		if drag.axis then
			local axis = drag.axis
			local opposite = opposite_modifier()
			local reversed = opposite ~= nil and ctx[opposite.held]()
			local centred = not reversed and resize_modes(ctx).centre == true
			local divisor = axis_slow_divisor(ctx, true, nil, opposite) > 1 and AXIS_RESIZE_SLOW or 1
			local travel = axis_travel(drag, ccx, ccy, divisor) / drag.block_zoom
			local start_size = drag.start_size[axis]
			local new_size = math.max(1, start_size + travel * (centred and 2 or 1))
			scale_group_axis(drag, axis, new_size / start_size, reversed and 1 or centred and 0.5 or 0)
			return
		end
		local modes = resize_modes(ctx)
		local new_w = start_w + (ccx - drag.press_x) / drag.block_zoom
		local new_h = start_h + (ccy - drag.press_y) / drag.block_zoom

		if modes.centre then
			new_w = start_w + 2 * (new_w - start_w)
			new_h = start_h + 2 * (new_h - start_h)
		end

		if not modes.aspect then
			drag.aspect_w, drag.aspect_h = nil, nil
		elseif not drag.aspect_w then
			drag.aspect_w, drag.aspect_h = drag.width, drag.height
		end

		if modes.aspect then
			local factor = math.max(new_w / drag.aspect_w, new_h / drag.aspect_h)
			new_w = drag.aspect_w * factor
			new_h = drag.aspect_h * factor
		elseif modes.square then
			new_w = math.max(new_w, new_h)
			new_h = new_w
		end
		drag.width, drag.height = math.max(1, new_w), math.max(1, new_h)
		local pinned_share = modes.centre and 0.5 or 0
		scale_group_axis(drag, 1, drag.width / start_w, pinned_share)
		scale_group_axis(drag, 2, drag.height / start_h, pinned_share)
	end,

	release = function(ctx, drag)
		local changed = false
		History.begin()
		for i = 1, #drag.members do
			local member = drag.members[i]
			local size, offset = member.size, member.offset
			if size and (size[1] ~= member.start_size[1] or size[2] ~= member.start_size[2]) then
				record_xy(drag.block, size, member.start_size[1], member.start_size[2])
				changed = true
			end
			if offset[1] ~= member.start_offset[1] or offset[2] ~= member.start_offset[2] then
				record_xy(drag.block, offset, member.start_offset[1], member.start_offset[2])
				changed = true
			end
		end
		History.commit()
		if changed then
			ctx.save(drag.bi)
		end
	end,
}

KINDS.rotate = {

	update = function(ctx, drag, cx, cy)
		local delta = (drag.press_y - cy) * C.NODE_ROTATE_DEG_PER_PX
		local deg = drag.start_rotation + delta
		if ctx.ctrl_held() then
			deg = math.floor(deg / C.NODE_ROTATE_SNAP + 0.5) * C.NODE_ROTATE_SNAP
		else
			deg = math.floor(deg + 0.5)
		end
		drag.node[drag.store].rotation = math.max(-360, math.min(360, deg))
	end,

	release = function(ctx, drag)
		local fixed = drag.node[drag.store]
		local deg = tonumber(fixed and fixed.rotation) or 0
		if deg ~= drag.start_rotation then
			History.record(
				History.call("set_key", drag.block, fixed, "rotation", drag.start_rotation),
				History.call("set_key", drag.block, fixed, "rotation", deg)
			)
			ctx.save(drag.bi)
		end
	end,
}

KINDS.blockscale = {

	update = function(ctx, drag, cx)
		local factor = drag.start_scale + (cx - drag.press_x) * C.BLOCK_SCALE_PER_PX
		if ctx.ctrl_held() then
			factor = math.floor(factor / C.BLOCK_SCALE_SNAP + 0.5) * C.BLOCK_SCALE_SNAP
		end
		factor = math.floor(factor * 100 + 0.5) / 100
		drag.block.scale.value = math.max(Block.SCALE_MIN, math.min(Block.SCALE_MAX, factor))
	end,

	release = function(ctx, drag)
		local rec = drag.block.scale
		local changed = rec ~= nil and rec.value ~= drag.start_scale

		if Block.scale_is_default(rec) then
			drag.block.scale = nil
		end
		if changed then

			History.record(
				History.call("set_key", drag.block, rec, "value", drag.start_scale),
				History.call("set_key", drag.block, rec, "value", rec.value)
			)
			History.record(
				History.call("set_block_scale", drag.block, drag.had_scale and rec or nil),
				History.call("set_block_scale", drag.block, drag.block.scale)
			)
			ctx.save(drag.index)
		end
	end,
}

KINDS.block = {
	update = function(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
		local block = Session.block_at(drag.index)
		if block then
			local off = block.offset

			if drag.axis then
				local divisor = axis_slow_divisor(ctx, false, AXIS_MOVE_SLOW_CAP)
				local start = drag.axis == 1 and drag.start_x or drag.start_y
				off[drag.axis] = start + axis_travel(drag, ccx, ccy, divisor)
				move_peers(drag, off[1] - drag.start_x, off[2] - drag.start_y)
				return
			end
			if held_still(drag, ccx, ccy) then
				return
			end

			local shift_x, shift_y = Session.shift_of(block)
			local slow_x, slow_y = slowed_cursor(ctx, drag, ccx, ccy)
			off[1] = (slow_x - dcx - shift_x) - drag.grab_x
			off[2] = (slow_y - dcy - shift_y) - drag.grab_y
			straighten(ctx, drag, off)
			if clone_on_travel(ctx, drag, off) then
				KINDS.block.update(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
				return
			end
			drag.snap_h, drag.snap_v = nil, nil
			if ctx.shift_held() then
				local hud_scale = HudScale.pct()
				local x0, y0, x1, y1 = Geometry.block_bounds(block, dcx, dcy, hud_scale)
				snap_to_guides(drag, off, x0, y0, x1, y1, hud_scale)
			end
			move_peers(drag, off[1] - drag.start_x, off[2] - drag.start_y)
		end
	end,
	release = function(ctx, drag)
		local block = Session.block_at(drag.index)
		local off = block and block.offset
		round_offset(off)
		release_peers(ctx, drag)

		if drag.cloned or moved_past_threshold(off, drag.start_x, drag.start_y, drag.axis and 0 or nil) then
			record_xy(block, off, drag.start_x, drag.start_y)
			ctx.save(drag.index)
		elseif not drag.axis then

			ctx.enter_edit_block(drag.index)
		end
		if drag.cloned then
			History.commit()
		end
	end,
	cancel = function(ctx, drag)
		if drag.cloned then
			ctx.unclone(drag)
			return true
		end
		local block = Session.block_at(drag.index)
		restore_peers(drag)
		return restore_offset(block and block.offset, drag)
	end,
}

KINDS.box_select = {

	update = function(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
		local cursor = drag.cursor
		cursor[1], cursor[2] = ccx, ccy
		drag.active = drag.active or moved_past_threshold(cursor, drag.press_x, drag.press_y, C.BOX_SELECT_THRESHOLD)
		if not drag.active then
			return
		end
		local box_x0, box_x1 = math.min(drag.press_x, ccx), math.max(drag.press_x, ccx)
		local box_y0, box_y1 = math.min(drag.press_y, ccy), math.max(drag.press_y, ccy)
		local test = BOX_SELECT_TESTS[C.BOX_SELECT_MODE]
		local hits = {}
		if drag.bi then
			local block = Session.block_at(drag.bi)
			local nodes = block and ctx.block_on_canvas(block) and block.nodes or {}
			for ni = 1, #nodes do

				if not nodes[ni].locked and not Geometry.node_pinned(nodes[ni]) and test(box_x0, box_y0, box_x1, box_y1, node_bounds(block, nodes[ni], dcx, dcy)) then
					hits[#hits + 1] = { block = block, node = nodes[ni], bi = drag.bi, ni = ni }
				end
			end
		else
			local blocks = Session.blocks()
			for i = 1, #blocks do
				local block = blocks[i]
				if
					not Geometry.block_locked(block)
					and ctx.block_on_canvas(block)
					and test(box_x0, box_y0, box_x1, box_y1, block_bounds(block, dcx, dcy))
				then
					hits[#hits + 1] = { block = block, bi = i }
				end
			end
		end
		drag.hits = hits
	end,

	release = function(ctx, drag)
		if drag.hits then
			ctx.select_members(drag.hits, drag.bi)
		elseif drag.exit_on_click then

			ctx.step_out_of_edit()
		end
	end,

	cancel = function(ctx, drag)
		return drag.active
	end,
}

local GUIDE_SHIFT_STEP = 5
KINDS.guide = {
	update = function(ctx, drag, cx, cy)
		local guide = Guides.find(drag.working, drag.axis, drag.id)
		if not guide then
			return
		end
		local cursor = drag.axis == "h" and cy or cx
		if not drag.moved and math.abs(cursor - drag.press) < C.MOVE_DRAG_THRESHOLD then
			return
		end
		local divisor = ctx.ctrl_held() and AXIS_SLOW_STEP or 1
		drag.slow = drag.slow + (cursor - drag.last) / divisor
		drag.last = cursor
		local screen_w, screen_h = HudScale.screen()
		local size = math.floor(drag.axis == "h" and screen_h or screen_w)

		local start_px = drag.press - drag.grab
		local step = ctx.shift_held() and GUIDE_SHIFT_STEP or 1
		local travel = math.floor((drag.slow - drag.press) / step + 0.5) * step
		local at = Guides.clamp(math.floor(start_px + travel + 0.5) / size)
		if at ~= guide.at then
			guide.at = at
			drag.moved = true

			Guides.sort(drag.working[drag.axis])
		end
	end,
	release = function(ctx, drag)
		if not drag.moved then
			Guides.preview(nil)
			ctx.open_guides()
			return
		end
		Guides.commit(drag.before, drag.working)
	end,

	cancel = function(ctx, drag)
		Guides.preview(nil)
		return true
	end,
}

---@return BlockDrag
DragController.block = function(index, off, ccx, ccy, dcx, dcy, peers)

	local shift_x, shift_y = Session.shift_of(Session.block_at(index))
	return {
		kind = "block",
		index = index,
		peers = arm_peers(peers),
		grab_x = (ccx - dcx - shift_x) - off[1],
		grab_y = (ccy - dcy - shift_y) - off[2],
		start_x = off[1],
		start_y = off[2],
		slow_x = ccx,
		slow_y = ccy,
		last_x = ccx,
		last_y = ccy,
	}
end

---@return NodeDrag
DragController.node = function(block, node, bi, ccx, ccy, dcx, dcy, peers)
	local block_scale = Session.scale_of(block)

	local shift_x, shift_y = Session.shift_of(block)
	local node_shift_x, node_shift_y = Session.node_shift_of(node)
	local boff = block.offset or { 0, 0 }
	local noff = node.offset
	if not noff then
		noff = { 0, 0 }
		node.offset = noff
	end
	return {
		kind = "node",
		bi = bi,
		peers = arm_peers(peers),
		block = block,
		node = node,

		block_zoom = block_scale,
		grab_x = (ccx - dcx - (boff[1] or 0) - shift_x) / block_scale - noff[1] - node_shift_x,
		grab_y = (ccy - dcy - (boff[2] or 0) - shift_y) / block_scale - noff[2] - node_shift_y,
		start_x = noff[1],
		start_y = noff[2],
		slow_x = ccx,
		slow_y = ccy,
		last_x = ccx,
		last_y = ccy,
	}
end

---@return ResizeDrag
DragController.resize = function(block, node, bi, ccx, ccy, dcx, dcy)
	local boff = block.offset or { 0, 0 }
	local noff = node.offset
	if not noff then
		noff = { 0, 0 }
		node.offset = noff
	end
	local start_w, start_h = node_extent(node)
	local style = node.style
	if not style then
		style = {}
		node.style = style
	end
	if not style.size then
		style.size = { start_w, start_h }
	end

	local block_scale = Session.scale_of(block)

	local shift_x, shift_y = Session.shift_of(block)
	local node_shift_x, node_shift_y = Session.node_shift_of(node)
	local nx = dcx + (boff[1] or 0) + shift_x + ((noff[1] or 0) + node_shift_x) * block_scale
	local ny = dcy + (boff[2] or 0) + shift_y + ((noff[2] or 0) + node_shift_y) * block_scale
	return {
		kind = "resize",
		bi = bi,
		block = block,
		node = node,
		block_zoom = block_scale,
		grab_x = ccx - (nx + start_w * block_scale),
		grab_y = ccy - (ny + start_h * block_scale),
		node_x = nx,
		node_y = ny,
		start_w = start_w,
		start_h = start_h,
		start_offset_x = noff[1] or 0,
		start_offset_y = noff[2] or 0,
	}
end

---@return GroupResizeDrag|nil
DragController.group_resize = function(block, node, bi, ccx, ccy)
	local nodes = block.nodes
	local first, last = NodeGroups.run(nodes, index_of(nodes, node) or 0)
	if not first then
		return nil
	end
	local members = {}
	local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
	for ni = first, last do
		local member = nodes[ni]
		member.offset = member.offset or { 0, 0 }
		local offset = member.offset
		local width, height = node_extent(member)
		local size
		if Geometry.node_resizable(member) then
			member.style = member.style or {}
			member.style.size = member.style.size or { width, height }
			size = member.style.size
		end
		local offset_x, offset_y = offset[1] or 0, offset[2] or 0
		members[#members + 1] = {
			offset = offset,
			size = size,
			start_offset = { offset_x, offset_y },
			start_size = { width, height },
		}
		left, top = math.min(left, offset_x), math.min(top, offset_y)
		right, bottom = math.max(right, offset_x + width), math.max(bottom, offset_y + height)
	end
	return {
		kind = "group_resize",
		bi = bi,
		block = block,
		members = members,

		block_zoom = Session.scale_of(block),
		press_x = ccx,
		press_y = ccy,
		origin = { left, top },
		start_size = { math.max(1, right - left), math.max(1, bottom - top) },
		width = math.max(1, right - left),
		height = math.max(1, bottom - top),
	}
end

---@generic T
---@param drag T
---@param axis 1|2|nil
---@return T drag
DragController.lock_axis = function(drag, axis, x, y)
	if axis then
		drag.axis = axis
		drag.axis_cursor = axis == 1 and x or y
		drag.axis_travel = 0
	end
	return drag
end

---@return RotateDrag
DragController.rotate = function(block, node, bi, cy)

	local store = Geometry.node_field_store(node, "rotation")
	local fixed = node[store]
	if not fixed then
		fixed = {}
		node[store] = fixed
	end
	return {
		kind = "rotate",
		bi = bi,
		block = block,
		node = node,
		store = store,
		press_y = cy,
		start_rotation = tonumber(fixed.rotation) or 0,
	}
end

---@return BlockScaleDrag
DragController.block_scale = function(block, index, cx)
	local rec = block.scale
	local had_scale = rec ~= nil
	if not rec then
		rec = { kind = "fixed", value = Block.SCALE_DEFAULT }
		block.scale = rec
	end
	local start = tonumber(rec.value)
	if not start then
		start = Block.SCALE_DEFAULT
		rec.value = start
	end
	return {
		kind = "blockscale",
		index = index,
		block = block,

		had_scale = had_scale,
		press_x = cx,
		start_scale = start,
	}
end

---@param alone boolean|nil
---@param picks Node[]|nil
---@return ReorderDrag
DragController.reorder_node = function(bi, node, alone, picks)

	History.suspend()
	local block = Session.block_at(bi)
	local _, ni = Session.node_index(block, node)

	local nodes = block and block.nodes or {}
	local first, last
	if not alone then
		first, last = NodeGroups.run(nodes, ni or 0)
	end
	local siblings = not alone and ni ~= nil and picks ~= nil and #picks > 1
	for i = 1, siblings and #picks or 0 do
		siblings = siblings and picks[i].group == node.group and index_of(nodes, picks[i]) ~= nil
	end

	local slots, own_group = { ni }, nil
	if siblings then
		for i = 1, #picks do
			slots[i] = index_of(nodes, picks[i])
		end
		table.sort(slots)

		own_group = first and #slots == last - first + 1 and node.group or nil
	elseif first then
		for member_ni = first, last do
			slots[member_ni - first + 1] = member_ni
		end
		own_group = node.group
	end
	local mates_below, mates_above
	if #slots > 1 then
		mates_below, mates_above = {}, {}
	end

	local from = ni and { nodes = {}, slots = {}, offsets = {}, group = node.group }
	for i = 1, #slots do
		local member_ni = slots[i]
		local member = nodes[member_ni]
		if member_ni < ni then
			mates_below[#mates_below + 1] = member
		elseif member_ni > ni then
			mates_above[#mates_above + 1] = member
		end
		local offset = member.offset or { 0, 0 }
		from.nodes[#from.nodes + 1] = member
		from.slots[#from.slots + 1] = member_ni
		from.offsets[#from.offsets + 1] = { offset[1] or 0, offset[2] or 0 }
	end
	return {
		kind = "reorder",
		bi = bi,
		node = node,
		mates_below = mates_below,
		mates_above = mates_above,
		own_group = own_group,
		picked = siblings or nil,
		changed = false,
		from_block = block,
		from = from,
	}
end

---@return ReorderDrag
DragController.reorder_block = function(block)
	History.suspend()
	return {
		kind = "reorder_block",
		block = block,
		changed = false,

		from_folder = Session.folder_of(block),
		from_index = index_of(Session.blocks(), block),
		from_trashed_from = block.trashed_from,
	}
end

---@return ReorderDrag
DragController.reorder_folder = function(name, locked)
	History.suspend()
	local order = Session.folder_order()
	local from_pos
	for i = 1, #order do
		if order[i] == name then
			from_pos = i
			break
		end
	end
	return { kind = "reorder_folder", folder = name, locked = locked, changed = false, from_pos = from_pos }
end

---@param ctrl FormControl  the handle: its `reorder` names the list and the entry
---@return ReorderListDrag
DragController.reorder_list = function(ctrl)
	local reorder = ctrl.reorder
	return {
		kind = "reorder_list",
		ctrl = ctrl,
		entry = reorder.list()[reorder.index],
		before = History.copy(reorder.snapshot.get()),
	}
end

---@return ReorderConditionDrag
DragController.reorder_condition = function(block, spec, index)
	return {
		kind = "reorder_condition",
		block = block,
		spec = spec,
		row = spec.rows[index],
		before = History.copy(spec.rows),
	}
end

---@param box table
---@param multiline boolean|nil
---@param word table|nil  a double-click's anchor run { lo, hi }
---@return TextSelDrag
DragController.textsel = function(box, multiline, word)
	if multiline then
		return { kind = "textsel", multiline = true, box = box, word = word }
	end
	return { kind = "textsel", box_x = box.x, word = word }
end

---@return ColorPickDrag
DragController.colorpick = function(ctrl, region, box)

	History.suspend()
	local start = ctrl.get and ctrl.get()
	if type(start) == "table" then
		local copy = {}
		for i = 1, #start do
			copy[i] = start[i]
		end
		start = copy
	end
	return { kind = "colorpick", ctrl = ctrl, region = region, box = box, start_value = start }
end

---@param axis "h"|"v"
---@param id integer
---@param cx number
---@param cy number
---@return GuideDrag|nil
DragController.guide = function(axis, id, cx, cy)
	local before = Guides.copy()
	local guide = Guides.find(before, axis, id)
	if not guide then
		return nil
	end
	local screen_w, screen_h = HudScale.screen()
	local size = math.floor(axis == "h" and screen_h or screen_w)
	local working = Guides.copy(before)
	Guides.preview(working)
	local press = axis == "h" and cy or cx
	return {
		kind = "guide",
		axis = axis,
		id = id,
		press = press,
		slow = press,
		last = press,
		grab = press - Guides.line_px(guide.at, size),
		before = before,
		working = working,
	}
end

---@return BoxSelectDrag
DragController.box_select = function(ccx, ccy, bi, exit_on_click)
	return { kind = "box_select", bi = bi, press_x = ccx, press_y = ccy, cursor = { ccx, ccy }, exit_on_click = exit_on_click }
end

---@return NumStepDrag
DragController.numstep = function(ctrl, dir, now)
	return { kind = "numstep", ctrl = ctrl, dir = dir, repeat_at = now + NUM_HOLD_DELAY }
end

---@param ctx DragCtx
---@param drag Drag
---@param cx number    design-space cursor (editor chrome)
---@param cy number
---@param ccx number   canvas-space cursor (zoom divided out)
---@param ccy number
---@param dcx number   design-space screen centre
---@param dcy number
DragController.update = function(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
	local entry = drag and KINDS[drag.kind]
	if entry and entry.update then
		entry.update(ctx, drag, cx, cy, ccx, ccy, dcx, dcy)
	end
end

---@param ctx DragCtx
---@param drag Drag
DragController.release = function(ctx, drag)
	local entry = drag and KINDS[drag.kind]
	if entry and entry.release then
		entry.release(ctx, drag)
	end
end

---@param ctx DragCtx
---@param drag Drag
---@return boolean cancelled
DragController.cancel = function(ctx, drag)
	local entry = drag and KINDS[drag.kind]
	if entry and entry.cancel then
		return entry.cancel(ctx, drag) and true or false
	end
	return false
end

mod.hud_studio_drag_controller = DragController

return DragController
