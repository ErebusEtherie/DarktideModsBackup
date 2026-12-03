
local mod = get_mod("hud_studio")

if mod.hud_studio_editor_canvas_component then
	return mod.hud_studio_editor_canvas_component
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Outlines = mod:core(mod.hud_studio_outlines_component, "hud/editor/elements/outlines/outlines")
local DragController = mod:core(mod.hud_studio_drag_controller, "hud/editor/input/drag_controller")
local Selection = mod:core(mod.hud_studio_selection, "hud/editor/models/selection")
local KeyboardNav = mod:core(mod.hud_studio_keyboard_nav, "hud/editor/input/keyboard_nav")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local Guides = mod:core(mod.hud_studio_guides, "document/guides")
local GuidesDraw = mod:core(mod.hud_studio_guides_draw, "hud/editor/elements/guides/guides")

local node_bounds = Geometry.node_bounds
local node_resizable = Geometry.node_resizable
local resize_handle_bounds = Geometry.resize_handle_bounds
local node_rotatable = Geometry.node_rotatable
local rotate_handle_bounds = Geometry.rotate_handle_bounds
local block_bounds = Geometry.block_bounds
local block_scalable = Geometry.block_scalable
local block_scale_handle_bounds = Geometry.block_scale_handle_bounds
local point_in = Geometry.point_in

---@class EditorCanvasState
---@field hover_block integer|nil     block under the cursor
---@field hover_node integer|nil      node (index within the node-edited block) under the cursor
---@field deselect_armed boolean|nil  one away-press landed while a node is active; the next acts
---@field clear_armed boolean|nil     one empty-canvas press landed; the next drops the selection
---@field hover_guide CanvasHit|nil   guide whose plate is under the cursor

local EditorCanvas = {}

---@return EditorCanvasState
function EditorCanvas.new()
	return {}
end

---@param v number       cursor coordinate (design px, one axis)
---@param center number  design-space screen centre on that axis
---@param scale number   HUD-scale zoom (> 0)
---@return number
function EditorCanvas.to_canvas(v, center, scale)
	return center + (v - center) / scale
end

local to_canvas = EditorCanvas.to_canvas

---@class CanvasHit
---@field canvas_kind "block"|"scale"|"node"|"guide"
---@field zone "body"|"rotate"|"resize"|"move"|nil  node hits only
---@field bi integer   the block (for a node hit, the block being node-edited when it claimed)
---@field ni integer|nil
---@field axis 1|2|"h"|"v"|nil  a gizmo handle's hit: the axis it drags (1 = x, 2 = y); a guide's axis
---@field id integer|nil  a guide hit's guide

local CANVAS_HITS = { block = {}, scale = {}, body = {}, rotate = {}, resize = {} }

---@param pool string  a CANVAS_HITS key
---@param index integer
---@return CanvasHit
local function canvas_hit(pool, index)
	local hits = CANVAS_HITS[pool]
	local hit = hits[index]
	if not hit then
		if pool == "block" or pool == "scale" then
			hit = { canvas_kind = pool, bi = index }
		else
			hit = { canvas_kind = "node", zone = pool, ni = index }
		end
		hits[index] = hit
	end
	return hit
end

local GIZMO_HITS = { block = { {}, {} }, move = { {}, {} }, resize = { {}, {} } }

---@param zone "block"|"move"|"resize"
---@param axis 1|2
---@param index integer  the block for "block", else the node
---@return CanvasHit
local function gizmo_hit(zone, axis, index)
	local hits = GIZMO_HITS[zone][axis]
	local hit = hits[index]
	if not hit then
		if zone == "block" then
			hit = { canvas_kind = "block", bi = index, axis = axis }
		else
			hit = { canvas_kind = "node", zone = zone, ni = index, axis = axis }
		end
		hits[index] = hit
	end
	return hit
end

local CANVAS_Z = -1000000
local CANVAS_Z_SCALE = CANVAS_Z + 100000
local CANVAS_Z_NODE = CANVAS_Z + 200000

local CANVAS_Z_GIZMO = CANVAS_Z + 300000

local CANVAS_Z_GUIDE_PLATE = CANVAS_Z_GIZMO + 1

local GUIDE_HITS = { h = {}, v = {} }
local GUIDE_AXES = { "h", "v" }

---@param axis "h"|"v"
---@param id integer
---@return CanvasHit
local function guide_hit(axis, id)
	local hit = GUIDE_HITS[axis][id]
	if not hit then
		hit = { canvas_kind = "guide", axis = axis, id = id }
		GUIDE_HITS[axis][id] = hit
	end
	return hit
end

---@param d Draw
local function claim_guides(d)
	local screen_w, screen_h = HudScale.screen()
	screen_w, screen_h = math.floor(screen_w), math.floor(screen_h)
	local cx, cy = d.cx, d.cy
	local guides = Guides.get()
	for a = 1, 2 do
		local axis = GUIDE_AXES[a]
		local list = guides[axis]
		for i = 1, #list do
			local guide = list[i]
			local hit = guide_hit(axis, guide.id)
			for which = 1, 2 do
				local x, y, w, h = GuidesDraw.plate_box(axis, guide.at, which, screen_w, screen_h)
				CursorState.claim(d, hit, point_in(cx, cy, x, y, x + w, y + h), CANVAS_Z_GUIDE_PLATE)
			end
		end
	end
end

local LAYERS = {
	under = {}, 
	stack = {}, 
	count = 0,
	scope = nil, 
	depth = 0, 
}

---@param d Draw
---@param scope integer|string
---@param under integer[]  the indices under the cursor, bottom first
---@param count integer    how many of `under` are live
---@return integer|nil index  the one to lift; nil while the top one keeps the cursor
local function cycled_layer(d, scope, under, count)
	local stack = LAYERS.stack
	local same = LAYERS.scope == scope and LAYERS.count == count
	for i = 1, count do
		same = same and stack[i] == under[i]
		stack[i] = under[i]
	end
	LAYERS.scope, LAYERS.count = scope, count
	local depth = same and LAYERS.depth or 0

	if d.wheel ~= 0 and EditorCanvas.hit(d) then
		depth = depth + (d.wheel > 0 and 1 or -1)
	end
	depth = math.max(0, math.min(count - 1, depth))
	LAYERS.depth = depth
	if depth == 0 then
		return nil
	end
	return stack[count - depth]
end

EditorCanvas.cycled_layer = cycled_layer

---@param d Draw
---@param handles boolean  false on a mod block, whose nodes offer none
---@param solo_ni integer|nil  the selected node, while it acts by itself and not as its group
---@return boolean inside  the cursor is in the body
local function claim_node(d, edit_block, edit_bi, ni, z, handles, ccx, ccy, dcx, dcy, solo_ni)
	local node = edit_block.nodes[ni]
	local x0, y0, x1, y1 = node_bounds(edit_block, node, dcx, dcy)
	local inside = point_in(ccx, ccy, x0, y0, x1, y1)
	local hit = canvas_hit("body", ni)
	hit.bi = edit_bi
	CursorState.claim(d, hit, inside, z)

	if handles and node_resizable(node) then
		local rx0, ry0, rx1, ry1 = resize_handle_bounds(edit_block, node, dcx, dcy, 1, ni == solo_ni)
		hit = canvas_hit("resize", ni)
		hit.bi = edit_bi
		CursorState.claim(d, hit, point_in(ccx, ccy, rx0, ry0, rx1, ry1), z + 1)
	end
	if handles and node_rotatable(node) then
		local tx0, ty0, tx1, ty1 = rotate_handle_bounds(edit_block, node, dcx, dcy)
		hit = canvas_hit("rotate", ni)
		hit.bi = edit_bi
		CursorState.claim(d, hit, point_in(ccx, ccy, tx0, ty0, tx1, ty1), z + 2)
	end
	return inside
end

---@param ctx OutlinesCtx
---@param edit_bi integer
---@param node Node
---@param ni integer
---@return boolean
local function node_selected(ctx, edit_bi, node, ni)
	if ctx.sel_block == edit_bi and ctx.sel_node == ni then
		return true
	end
	local extra = ctx.sel_extra
	for i = 1, extra and #extra or 0 do
		if extra[i].node == node then
			return true
		end
	end
	return false
end

---@param ctx OutlinesCtx
---@param block Block
---@param bi integer
---@return boolean
local function block_selected(ctx, block, bi)
	if ctx.sel_block == bi or ctx.edit_block == bi then
		return true
	end
	local extra = ctx.sel_extra
	for i = 1, extra and #extra or 0 do
		if extra[i].block == block and extra[i].node == nil then
			return true
		end
	end
	return false
end

---@param d Draw
---@param ctx OutlinesCtx
---@param dcx number
---@param dcy number
local function claim(d, ctx, dcx, dcy)
	CursorState.claim(d, "canvas", true, -math.huge)
	claim_guides(d)

	local hud_scale = HudScale.pct()
	local ccx = to_canvas(d.cx, dcx, hud_scale)
	local ccy = to_canvas(d.cy, dcy, hud_scale)

	local edit_bi = ctx.edit_block
	local edit_block = edit_bi and Session.block_at(edit_bi) or nil

	local under, under_count = LAYERS.under, 0

	local blocks = Session.blocks()
	for i = 1, #blocks do
		local block = blocks[i]

		if ctx.on_canvas(block) and (not Geometry.block_locked(block) or block_selected(ctx, block, i)) then
			local x0, y0, x1, y1 = block_bounds(block, dcx, dcy)
			local inside = point_in(ccx, ccy, x0, y0, x1, y1)
			CursorState.claim(d, canvas_hit("block", i), inside, CANVAS_Z + i)
			if inside then
				under_count = under_count + 1
				under[under_count] = i
			end

			if not edit_block and block_scalable(block) then
				local hx0, hy0, hx1, hy1 = block_scale_handle_bounds(block, dcx, dcy)
				CursorState.claim(d, canvas_hit("scale", i), point_in(ccx, ccy, hx0, hy0, hx1, hy1), CANVAS_Z_SCALE + i)
			end
		end
	end

	if not edit_block then
		local picked = cycled_layer(d, "blocks", under, under_count)
		if picked then
			CursorState.claim(d, canvas_hit("block", picked), true, CANVAS_Z + #blocks + 1)
		end
	end

	local gizmo_bi = Outlines.gizmo_block(ctx)
	local gizmo_block = gizmo_bi and blocks[gizmo_bi]
	if gizmo_block and ctx.on_canvas(gizmo_block) then
		local x0, y0 = block_bounds(gizmo_block, dcx, dcy)
		for axis = 1, 2 do
			local gx0, gy0, gx1, gy1 = Outlines.move_gizmo_bounds(x0, y0, 1, axis)
			local hit = gizmo_hit("block", axis, gizmo_bi)
			CursorState.claim(d, hit, point_in(ccx, ccy, gx0, gy0, gx1, gy1), CANVAS_Z_GIZMO)
		end
	end

	if not (edit_block and ctx.on_canvas(edit_block)) then
		return
	end

	local handles = not Session.is_mod_block(edit_block)
	local nodes = edit_block.nodes
	local solo_ni = ctx.sel_solo and ctx.sel_node or nil
	under_count = 0
	for ni = 1, #nodes do

		if
			(not nodes[ni].locked or node_selected(ctx, edit_bi, nodes[ni], ni))
			and not Geometry.node_pinned(nodes[ni])
			and claim_node(d, edit_block, edit_bi, ni, CANVAS_Z_NODE + ni * 3, handles, ccx, ccy, dcx, dcy, solo_ni)
		then
			under_count = under_count + 1
			under[under_count] = ni
		end
	end

	local picked = cycled_layer(d, edit_bi, under, under_count)
	if picked then
		local z = CANVAS_Z_NODE + (#nodes + 1) * 3
		claim_node(d, edit_block, edit_bi, picked, z, handles, ccx, ccy, dcx, dcy, solo_ni)
	end

	local solo_node = solo_ni and ctx.sel_block == edit_bi and nodes[solo_ni]
	if handles and solo_node and node_resizable(solo_node) then
		local rx0, ry0, rx1, ry1 = resize_handle_bounds(edit_block, solo_node, dcx, dcy, 1, true)
		local hit = canvas_hit("resize", solo_ni)
		hit.bi = edit_bi
		CursorState.claim(d, hit, point_in(ccx, ccy, rx0, ry0, rx1, ry1), CANVAS_Z_NODE + (#nodes + 2) * 3)
	end

	local _, gizmo_node = Outlines.gizmo_node(ctx)
	if gizmo_node then

		local x0, y0, x1, y1 = Geometry.group_bounds(edit_block, gizmo_node, dcx, dcy, 1, ctx.sel_solo)
		for axis = 1, 2 do
			local gx0, gy0, gx1, gy1 = Outlines.move_gizmo_bounds(x0, y0, 1, axis)
			local hit = gizmo_hit("move", axis, ctx.sel_node)
			hit.bi = edit_bi
			CursorState.claim(d, hit, point_in(ccx, ccy, gx0, gy0, gx1, gy1), CANVAS_Z_GIZMO)
			if node_resizable(gizmo_node) then
				gx0, gy0, gx1, gy1 = Outlines.resize_gizmo_bounds(x1, y1, 1, axis)
				hit = gizmo_hit("resize", axis, ctx.sel_node)
				hit.bi = edit_bi
				CursorState.claim(d, hit, point_in(ccx, ccy, gx0, gy0, gx1, gy1), CANVAS_Z_GIZMO)
			end
		end
	end
end

---@param d Draw
---@return "empty"|"block"|"scale"|"node"|"guide"|nil kind
---@return CanvasHit|nil hit
function EditorCanvas.hit(d)
	local hot = d.hot_id_prev
	if hot == "canvas" then
		return "empty", nil
	end
	if type(hot) == "table" and hot.canvas_kind then
		return hot.canvas_kind, hot
	end
	return nil, nil
end

---@param d Draw
---@param state EditorCanvasState
---@param selection SelectionState
---@return table|nil drag  the drag this press armed
function EditorCanvas.interact(d, state, selection)
	local kind, hit = EditorCanvas.hit(d)
	if not kind then
		return nil
	end

	local screen_w, screen_h = HudScale.screen()
	local dcx, dcy = screen_w * 0.5, screen_h * 0.5
	local hud_scale = HudScale.pct()
	local cx, cy = d.cx, d.cy
	local ccx = to_canvas(cx, dcx, hud_scale)
	local ccy = to_canvas(cy, dcy, hud_scale)
	local pressed = d.left_pressed

	local clicked_off = pressed and TextEdit.any_focused()
	if pressed then
		TextEdit.commit()
		Popups.dismiss()
	end

	if kind == "guide" then
		state.hover_guide = hit
		if not pressed then
			return nil
		end
		return DragController.guide(hit.axis, hit.id, cx, cy)
	end

	local hit_bi = (kind == "block" or kind == "scale") and Session.block_at(hit.bi) and hit.bi or nil

	if hit_bi and hit.axis then
		if not pressed then
			return nil
		end
		local block = Session.block_at(hit_bi)
		block.offset = block.offset or { 0, 0 }
		local drag = DragController.block(hit_bi, block.offset, ccx, ccy, dcx, dcy, Selection.peers(selection, block))
		return DragController.lock_axis(drag, hit.axis, ccx, ccy)
	end

	local edit_bi = selection.edit_block
	if edit_bi then
		local block = Session.block_at(edit_bi)
		if block then

			local ni = kind == "node" and hit.bi == edit_bi and hit.ni or nil
			local node = ni and block.nodes[ni]
			if node then
				local on_rotate, on_resize = hit.zone == "rotate", hit.zone == "resize"
				state.hover_node = ni
				if not pressed then
					return nil
				end

				if on_rotate or on_resize or hit.zone == "move" then
					if not Selection.contains(selection, edit_bi, ni) then
						Selection.set(selection, edit_bi, ni)
					end
				elseif Selection.press(selection, edit_bi, ni, KeyboardNav.ctrl_held() and not KeyboardNav.shift_held()) then
					return nil
				else

					selection.solo = KeyboardNav.shift_held() or nil
				end

				if Session.is_mod_block(block) then
					return nil
				end
				if on_rotate then
					return DragController.rotate(block, node, edit_bi, cy)
				elseif on_resize then

					local drag = not selection.solo and DragController.group_resize(block, node, edit_bi, ccx, ccy)
						or DragController.resize(block, node, edit_bi, ccx, ccy, dcx, dcy)
					return DragController.lock_axis(drag, hit.axis, ccx, ccy)
				end

				local peers = Selection.peers(selection, node)
				local drag = DragController.node(block, node, edit_bi, ccx, ccy, dcx, dcy, peers)
				drag.clone = not hit.axis and not drag.peers and KeyboardNav.ctrl_held() and KeyboardNav.shift_held() or nil
				return DragController.lock_axis(drag, hit.axis, ccx, ccy)
			end

			if not pressed or clicked_off then
				return nil
			end

			if not selection.sel_node and hit_bi and KeyboardNav.ctrl_held() then
				Selection.toggle_extra(selection, hit_bi, nil)
				return nil
			end

			if
				selection.multi.armed
				and not selection.sel_node
				and hit_bi
				and Selection.contains(selection, hit_bi, nil)
			then
				local hit_block = Session.block_at(hit_bi)
				if hit_block then
					hit_block.offset = hit_block.offset or { 0, 0 }
					selection.edit_block = nil
					return DragController.block(
						hit_bi,
						hit_block.offset,
						ccx,
						ccy,
						dcx,
						dcy,
						Selection.peers(selection, hit_block)
					)
				end
			end
			local confirmed = not selection.sel_node or state.deselect_armed or mod:get("editor_single_click_deselect")

			local exit_on_click = confirmed and not hit_bi
			if not confirmed then
				state.deselect_armed = true
			elseif hit_bi == edit_bi then
				Selection.set(selection, edit_bi, nil)
			elseif hit_bi then
				Selection.set(selection, hit_bi, nil)
				Selection.enter_edit(selection, hit_bi)
				edit_bi = selection.edit_block
			end

			if not hit_bi or hit_bi == edit_bi then
				return DragController.box_select(ccx, ccy, edit_bi, exit_on_click)
			end
			return nil
		end

		selection.edit_block = nil
	end

	if hit_bi then
		local block = Session.block_at(hit_bi)
		state.hover_block = hit_bi
		if not pressed then
			return nil
		end
		if kind == "scale" then
			Selection.set(selection, hit_bi, nil)
			return DragController.block_scale(block, hit_bi, cx)
		end
		if Selection.press(selection, hit_bi, nil, KeyboardNav.ctrl_held() and not KeyboardNav.shift_held()) then
			return nil
		end

		local drag = DragController.block(hit_bi, block.offset, ccx, ccy, dcx, dcy, Selection.peers(selection, block))
		drag.clone = not drag.peers and KeyboardNav.ctrl_held() and KeyboardNav.shift_held() or nil
		return drag
	end

	if pressed and not clicked_off then
		if state.clear_armed or mod:get("editor_single_click_deselect") then
			Selection.clear(selection)
		else
			state.clear_armed = true
		end
		return DragController.box_select(ccx, ccy, nil)
	end
	return nil
end

---@param state EditorCanvasState
---@param selection SelectionState
---@param tree BlocksTree  the hovered row previews its block / node too
function EditorCanvas.publish_force_visible(state, selection, tree)
	local hover_row = tree.hover_row and tree.rows and tree.rows[tree.hover_row] or nil
	local hover_bi = state.hover_block or (hover_row and hover_row.bi)
	local hover_block = hover_bi and Session.block_at(hover_bi) or nil

	if Session.is_trashed(hover_block) then
		hover_block = nil
	end

	local block = selection.sel_block and Session.block_at(selection.sel_block)
	if block and Session.is_trashed(block) then
		block = nil
	end

	local nodes = nil

	local function force_all(b)
		if Session.is_mod_block(b) then
			local block_nodes = b.nodes
			nodes = nodes or {}
			for i = 1, #block_nodes do
				nodes[block_nodes[i]] = true
			end
		end
	end
	force_all(hover_block)
	force_all(block)

	local peers = nil
	local extra = block and selection.multi.extra
	for i = 1, extra and #extra or 0 do
		local member = extra[i]
		if member.node then
			nodes = nodes or {}
			nodes[member.node] = true
		elseif not Session.is_trashed(member.block) then
			peers = peers or {}
			peers[member.block] = true
			force_all(member.block)
		end
	end

	if not block then
		Session.set_force_visible(nil, nodes, hover_block, nil)
		return
	end

	local function force_node(ni)
		local node = ni and block.nodes[ni]
		if node then
			nodes = nodes or {}
			nodes[node] = true
		end
	end

	force_node(selection.sel_node)

	if selection.edit_block == selection.sel_block then
		force_node(state.hover_node)
	end
	if hover_row and hover_row.kind == "node" and hover_row.bi == selection.sel_block then
		force_node(hover_row.ni)
	end

	Session.set_force_visible(block, nodes, hover_block, peers)
end

---@param d Draw
---@param ctx OutlinesCtx  on_canvas is required here
---@param dcx number     design-space screen centre
---@param dcy number
---@param z number
---@param scale number   HUD-scale zoom
function EditorCanvas.draw(d, ctx, dcx, dcy, z, scale)
	claim(d, ctx, dcx, dcy)
	Outlines.draw(d, ctx, dcx, dcy, z, scale)
end

mod.hud_studio_editor_canvas_component = EditorCanvas

return EditorCanvas
