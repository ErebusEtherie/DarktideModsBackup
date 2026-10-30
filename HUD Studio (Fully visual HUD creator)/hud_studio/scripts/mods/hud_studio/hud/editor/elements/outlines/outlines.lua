
local mod = get_mod("hud_studio")

if mod.hud_studio_outlines_component then
	return mod.hud_studio_outlines_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")
local CloseButton = mod:core(mod.hud_studio_close_button_component, "hud/editor/elements/button/close_button")

local node_label = Geometry.node_label

local EXIT_EDIT_TOOLTIP = { id = "exit_node_edit_tooltip" }
local node_bounds = Geometry.node_bounds
local group_bounds = Geometry.group_bounds
local node_resizable = Geometry.node_resizable
local node_rotatable = Geometry.node_rotatable
local resize_handle_bounds = Geometry.resize_handle_bounds
local rotate_handle_bounds = Geometry.rotate_handle_bounds
local block_bounds = Geometry.block_bounds
local block_scalable = Geometry.block_scalable
local block_scale_handle_bounds = Geometry.block_scale_handle_bounds
local exit_node_edit_rect = Geometry.exit_node_edit_rect

local FONT = mod.dl.fonts.validated("proxima_nova_bold")
local LABEL_FONT_SIZE = 15
local LABEL_W = 300
local LABEL_H = 20

local COLOR = {
	BLOCK_OUTLINE = { 75, 255, 255, 255 },
	BLOCK_OUTLINE_ACTIVE = { 125, 255, 255, 255 },
	BLOCK_LABEL = { 200, 255, 255, 255 },
	BLOCK_SCALE_HANDLE = { 160, 255, 255, 255 },

	BLOCK_OUTLINE_MOD = { 75, 255, 255, 255 },
	BLOCK_OUTLINE_MOD_ACTIVE = { 125, 255, 255, 255 },

	MULTI_OUTLINE = { 255, 255, 64, 180 },
	MULTI_LABEL = { 255, 255, 64, 180 },
	BOX_SELECT_FILL = { 30, 255, 64, 180 },

	NODE_OUTLINE_SELECTED = { 200, 8, 232, 195 },
	NODE_ROTATE_HANDLE = { 100, 8, 232, 195 },
	NODE_LABEL = { 255, 8, 232, 195 },

	FORCE_HIDDEN_OUTLINE = mod.dl.colors.to_argb(125, C.COLOR.FORCE_HIDDEN),
	FORCE_HIDDEN_OUTLINE_ACTIVE = mod.dl.colors.to_argb(220, C.COLOR.FORCE_HIDDEN),
	FORCE_HIDDEN_LABEL = mod.dl.colors.to_argb(255, C.COLOR.FORCE_HIDDEN),
	FORCE_HIDDEN_FILL = mod.dl.colors.to_argb(25, C.COLOR.FORCE_HIDDEN),
}

local FORCE_HIDDEN_SUFFIX = " " .. mod:localize("visibility_eye_force_hidden"):match("^%s*(.-)%s*$")

---@return boolean
local function block_force_hidden(block)
	return Visibility.block_eye_state(block) == "off" and Visibility.block_is_dynamic(block)
end

---@return boolean
local function node_force_hidden(node)
	return Visibility.node_eye_state(node) == "off" and Visibility.node_is_dynamic(node)
end

local GIZMO = {
	GAP = 4,

	MOVE_ARROW_LENGTH = 60,
	MOVE_ARROW_WIDTH = 44,

	MOVE_ARROW_GRAB_WIDTH = 16,

	MOVE_X_ARROW_ADJUST = { 0, -18 },
	MOVE_Y_ARROW_ADJUST = { -18, 0 },

	LABEL_DODGE = 12,
	LINE_LENGTH = 18,
	LINE_THICKNESS = 3,
	END_SQUARE = 9,

	ARROW_KEEP = 0.6,

	LEFT_ARROW_ROTATION = -90,

	COLOR = { { 190, 255, 51, 82 }, { 190, 139, 220, 0 } },
	COLOR_HOVER = { { 255, 255, 51, 82 }, { 255, 139, 220, 0 } },
	MATERIAL_MOVE = "content/ui/materials/icons/item_types/height",
}
local UV_MOVE_ARROW_UP = mod.dl.uv.clip_top(GIZMO.ARROW_KEEP)
local UV_MOVE_ARROW_DOWN = mod.dl.uv.clip_bottom(GIZMO.ARROW_KEEP)

---@param d Draw
---@param zone "move"|"resize"
---@param axis 1|2
---@return argb_table
local function gizmo_color(d, zone, axis)
	local hot = d.hot_id_prev
	local hovered = type(hot) == "table"
		and hot.axis == axis
		and (hot.zone == zone or (zone == "move" and hot.canvas_kind == "block"))
	return (hovered and GIZMO.COLOR_HOVER or GIZMO.COLOR)[axis]
end

---@param d Draw
local function draw_resize_gizmo(d, x1, y1, z, scale)
	local gap, length = GIZMO.GAP * scale, GIZMO.LINE_LENGTH * scale
	local thickness, square = GIZMO.LINE_THICKNESS * scale, GIZMO.END_SQUARE * scale

	local color = gizmo_color(d, "resize", 1)
	local centre_y = y1 - square * 0.5
	d:rect(x1 + gap, centre_y - thickness * 0.5, z, length, thickness, color)
	d:rect(x1 + gap + length, centre_y - square * 0.5, z, square, square, color)

	color = gizmo_color(d, "resize", 2)
	local centre_x = x1 - square * 0.5
	d:rect(centre_x - thickness * 0.5, y1 + gap, z, thickness, length, color)
	d:rect(centre_x - square * 0.5, y1 + gap + length, z, square, square, color)
end

---@param axis 1|2  1 = the X handle, 2 = the Y handle
---@return number x0, number y0, number x1, number y1
local function resize_gizmo_bounds(x1, y1, scale, axis)
	local gap, square = GIZMO.GAP * scale, GIZMO.END_SQUARE * scale
	local reach = gap + GIZMO.LINE_LENGTH * scale + square
	if axis == 1 then
		return x1 + gap, y1 - square, x1 + reach, y1
	end
	return x1 - square, y1 + gap, x1, y1 + reach
end

---@param axis 1|2  1 = the X arrow, 2 = the Y arrow
---@return number x0, number y0, number x1, number y1
local function move_gizmo_bounds(x0, y0, scale, axis)
	local gap, width = GIZMO.GAP * scale, GIZMO.MOVE_ARROW_WIDTH * scale
	local length = GIZMO.MOVE_ARROW_LENGTH * GIZMO.ARROW_KEEP * scale
	local half_grab = GIZMO.MOVE_ARROW_GRAB_WIDTH * scale * 0.5
	if axis == 1 then
		local adjust = GIZMO.MOVE_X_ARROW_ADJUST
		local right = x0 - gap + adjust[1] * scale
		local centre_y = y0 + width * 0.5 + adjust[2] * scale
		return right - length, centre_y - half_grab, right, centre_y + half_grab
	end
	local adjust = GIZMO.MOVE_Y_ARROW_ADJUST
	local centre_x = x0 + width * 0.5 + adjust[1] * scale
	local bottom = y0 - gap + adjust[2] * scale
	return centre_x - half_grab, bottom - length, centre_x + half_grab, bottom
end

---@param d Draw
local function draw_move_gizmo(d, x0, y0, z, scale)
	local gap, width = GIZMO.GAP * scale, GIZMO.MOVE_ARROW_WIDTH * scale
	local length = GIZMO.MOVE_ARROW_LENGTH * GIZMO.ARROW_KEEP * scale
	local material = GIZMO.MATERIAL_MOVE

	local adjust = GIZMO.MOVE_Y_ARROW_ADJUST
	local arrow_x, arrow_y = x0 + adjust[1] * scale, y0 - gap - length + adjust[2] * scale
	d:texture(material, arrow_x, arrow_y, z, width, length, gizmo_color(d, "move", 2), UV_MOVE_ARROW_UP, nil, true)

	adjust = GIZMO.MOVE_X_ARROW_ADJUST
	local centre_x = x0 - gap - length * 0.5 + adjust[1] * scale
	local centre_y = y0 + width * 0.5 + adjust[2] * scale
	d:texture(
		material,
		centre_x - width * 0.5,
		centre_y - length * 0.5,
		z,
		width,
		length,
		gizmo_color(d, "move", 1),
		UV_MOVE_ARROW_DOWN,
		GIZMO.LEFT_ARROW_ROTATION,
		true
	)
end

local Outlines = {}

Outlines.COLOR = COLOR
Outlines.resize_gizmo_bounds = resize_gizmo_bounds
Outlines.move_gizmo_bounds = move_gizmo_bounds

---@param ctx OutlinesCtx
---@return integer|nil bi
function Outlines.gizmo_block(ctx)
	local bi = ctx.sel_block
	if not bi or ctx.sel_node or not Session.block_at(bi) then
		return nil
	end
	return bi
end

---@param ctx OutlinesCtx
---@return Block|nil block
---@return Node|nil node
function Outlines.gizmo_node(ctx)
	if not (ctx.sel_node and ctx.edit_block and ctx.edit_block == ctx.sel_block) then
		return nil, nil
	end
	local block = Session.block_at(ctx.sel_block)
	local node = block and block.nodes[ctx.sel_node]

	if not node or Session.is_mod_block(block) or Geometry.node_pinned(node) then
		return nil, nil
	end
	return block, node
end

---@class OutlinesCtx
---@field sel_block integer|nil
---@field sel_node integer|nil
---@field sel_extra table[]|nil   the multi-selection's peers ({ block, node? }); each outlines like the selection
---@field sel_armed boolean|nil
---@field sel_solo boolean|nil    the selected node acts by itself, not as its group
---@field edit_block integer|nil
---@field hover_block integer|nil
---@field hover_node integer|nil
---@field hover_row table|nil     the hovered tree row; previews its block / node on the canvas
---@field box_select table|nil    the open BoxSelectDrag
---@field on_exit_edit fun()      the exit X's click
---@field on_canvas (fun(block: Block): boolean)|nil  false for a block kept off the canvas

---@param d Draw
---@param ctx OutlinesCtx
---@param dcx number   design-space screen centre
---@param dcy number
---@param z number
---@param scale number?  HUD-scale zoom about the centre (default 1)
function Outlines.draw(d, ctx, dcx, dcy, z, scale)
	scale = scale or 1
	local blocks = Session.blocks()

	local hover_row = ctx.hover_row
	local hover_row_bi
	if hover_row and hover_row.kind == "block" then
		hover_row_bi = hover_row.bi
	end

	local on_canvas = ctx.on_canvas or function()
		return true
	end

	local hovered_bi = ctx.hover_block or hover_row_bi
	local active_bi = hovered_bi or ctx.sel_block

	local peer_blocks, peer_nodes
	local extra = ctx.sel_extra

	local multi = ctx.sel_armed == true or (extra ~= nil and #extra > 0)
	for i = 1, extra and #extra or 0 do
		local peer = extra[i]
		if peer.node then
			peer_nodes = peer_nodes or {}
			peer_nodes[peer.node] = peer.block
		else
			peer_blocks = peer_blocks or {}
			peer_blocks[peer.block] = true
		end
	end

	if multi and ctx.sel_block and ctx.sel_node then
		peer_nodes = peer_nodes or {}
		local anchor_block = Session.block_at(ctx.sel_block)
		local anchor_node = anchor_block and anchor_block.nodes[ctx.sel_node]
		if anchor_node then
			peer_nodes[anchor_node] = anchor_block
		end
	end

	local gizmo_bi = Outlines.gizmo_block(ctx)
	for i = 1, #blocks do
		local block = blocks[i]
		if on_canvas(block) then
			local x0, y0, x1, y1 = block_bounds(block, dcx, dcy, scale)
			if gizmo_bi == i then
				draw_move_gizmo(d, x0, y0, z, scale)
			end

			local peer = peer_blocks ~= nil and peer_blocks[block] or false
			local member = multi and (peer or (ctx.sel_block == i and ctx.sel_node == nil))
			local active = active_bi == i or member
			local force_hidden = block_force_hidden(block)

			if force_hidden and hovered_bi == i then
				d:rect(x0, y0, z, x1 - x0, y1 - y0, COLOR.FORCE_HIDDEN_FILL)
			end
			if force_hidden and not member then
				d:outline_edges(
					x0,
					y0,
					x1,
					y1,
					z,
					active and COLOR.FORCE_HIDDEN_OUTLINE_ACTIVE or COLOR.FORCE_HIDDEN_OUTLINE,
					Session.is_mod_block(block) and "dashed" or nil
				)
			elseif Session.is_mod_block(block) then
				d:outline_edges(
					x0,
					y0,
					x1,
					y1,
					z,
					member and COLOR.MULTI_OUTLINE
						or active and COLOR.BLOCK_OUTLINE_MOD_ACTIVE
						or COLOR.BLOCK_OUTLINE_MOD,
					"dashed"
				)
			else
				d:outline_edges(
					x0,
					y0,
					x1,
					y1,
					z,
					member and COLOR.MULTI_OUTLINE or active and COLOR.BLOCK_OUTLINE_ACTIVE or COLOR.BLOCK_OUTLINE
				)
			end

			if active and not member and ctx.edit_block ~= i and block_scalable(block) then
				local hx0, hy0, hx1, hy1 = block_scale_handle_bounds(block, dcx, dcy, scale)
				d:rect(hx0, hy0, z, hx1 - hx0, hy1 - hy0, COLOR.BLOCK_SCALE_HANDLE)
			end

			local node_active = hovered_bi ~= i and ctx.sel_block == i and ctx.sel_node ~= nil
			if member or (active and not node_active) then
				local caption = block.label or block.name or "?"
				if force_hidden then
					caption = caption .. FORCE_HIDDEN_SUFFIX
				end

				local label_x = x0
				if ctx.edit_block == i or gizmo_bi == i then
					label_x = x0 + GIZMO.LABEL_DODGE * scale
				end
				d:text_left(
					caption,
					LABEL_FONT_SIZE,
					label_x,
					y0 - LABEL_H,
					z,
					LABEL_W,
					LABEL_H,
					member and COLOR.MULTI_LABEL or force_hidden and COLOR.FORCE_HIDDEN_LABEL or COLOR.BLOCK_LABEL,
					FONT,
					true
				)
			end
		end
	end

	local ob, on
	local node_hovered = false 
	local row_hovered = false 
	if ctx.edit_block and ctx.hover_node then
		ob = Session.block_at(ctx.edit_block)
		on = ob and ob.nodes[ctx.hover_node]
		node_hovered = on ~= nil
	end
	if not on and hover_row and hover_row.kind == "node" then
		ob = Session.block_at(hover_row.bi)
		on = ob and ob.nodes[hover_row.ni]
		row_hovered = on ~= nil
	end
	if not on and ctx.sel_block and ctx.sel_node then
		ob = Session.block_at(ctx.sel_block)
		on = ob and ob.nodes[ctx.sel_node]
	end

	if ob and (not on_canvas(ob) or Session.is_mod_block(ob)) then
		ob, on, node_hovered = nil, nil, false
	end

	local editing_block = ctx.edit_block and Session.block_at(ctx.edit_block) or nil

	local sel_ob = ctx.sel_block and Session.block_at(ctx.sel_block) or nil
	local selected_node = sel_ob and ctx.sel_node and sel_ob.nodes[ctx.sel_node] or nil

	if on then
		local x0, y0, x1, y1 = node_bounds(ob, on, dcx, dcy, scale)

		local member = peer_nodes ~= nil and peer_nodes[on] ~= nil
		local force_hidden = node_force_hidden(on)
		if force_hidden and (node_hovered or row_hovered) then
			d:rect(x0, y0, z + 1, x1 - x0, y1 - y0, COLOR.FORCE_HIDDEN_FILL)
		end
		d:outline_edges(
			x0,
			y0,
			x1,
			y1,
			z + 1,
			member and COLOR.MULTI_OUTLINE
				or force_hidden and COLOR.FORCE_HIDDEN_OUTLINE_ACTIVE
				or COLOR.NODE_OUTLINE_SELECTED,
			"dashed"
		)

		d:text_left(
			force_hidden and node_label(on) .. FORCE_HIDDEN_SUFFIX or node_label(on),
			LABEL_FONT_SIZE,
			x0,
			y1,
			z,
			LABEL_W,
			LABEL_H,
			member and COLOR.MULTI_LABEL or force_hidden and COLOR.FORCE_HIDDEN_LABEL or COLOR.NODE_LABEL,
			FONT,
			true
		)

		local editing = editing_block == ob
		if editing and on == selected_node then
			local r = exit_node_edit_rect(ob, on, dcx, dcy, scale)
			CloseButton.draw(d, r, z + 2, {
				id = "exit_node_edit",
				on_click = ctx.on_exit_edit,
				tooltip = EXIT_EDIT_TOOLTIP,
			})
		end

		local show_handles = editing and node_hovered
		if show_handles and node_resizable(on) then
			local solo = ctx.sel_solo and on == selected_node
			local rx0, ry0, rx1, ry1 = resize_handle_bounds(ob, on, dcx, dcy, scale, solo)
			d:rect(rx0, ry0, z + 2, rx1 - rx0, ry1 - ry0, COLOR.NODE_OUTLINE_SELECTED)
		end
		if show_handles and node_rotatable(on) then
			local tx0, ty0, tx1, ty1 = rotate_handle_bounds(ob, on, dcx, dcy, scale)
			d:rect(tx0, ty0, z + 2, tx1 - tx0, ty1 - ty0, COLOR.NODE_ROTATE_HANDLE)
		end
	end

	local gizmo_block, gizmo_node = Outlines.gizmo_node(ctx)
	if gizmo_node and on_canvas(gizmo_block) then

		local gx0, gy0, gx1, gy1, grouped = group_bounds(gizmo_block, gizmo_node, dcx, dcy, scale, ctx.sel_solo)
		if grouped then
			d:outline_edges(gx0, gy0, gx1, gy1, z + 1, COLOR.NODE_OUTLINE_SELECTED)
		end
		draw_move_gizmo(d, gx0, gy0, z + 2, scale)
		if node_resizable(gizmo_node) then
			draw_resize_gizmo(d, gx1, gy1, z + 2, scale)
		end
	end

	if peer_nodes then
		for node, block in pairs(peer_nodes) do
			if node ~= on and on_canvas(block) then
				local x0, y0, x1, y1 = node_bounds(block, node, dcx, dcy, scale)
				local force_hidden = node_force_hidden(node)
				d:outline_edges(x0, y0, x1, y1, z + 1, COLOR.MULTI_OUTLINE, "dashed")
				local label = force_hidden and node_label(node) .. FORCE_HIDDEN_SUFFIX or node_label(node)
				d:text_left(label, LABEL_FONT_SIZE, x0, y1, z, LABEL_W, LABEL_H, COLOR.MULTI_LABEL, FONT, true)
			end
		end
	end

	local box = ctx.box_select
	if box then
		local ax, ay = dcx + (box.press_x - dcx) * scale, dcy + (box.press_y - dcy) * scale
		local bx, by = dcx + (box.cursor[1] - dcx) * scale, dcy + (box.cursor[2] - dcy) * scale
		local x0, y0, x1, y1 = math.min(ax, bx), math.min(ay, by), math.max(ax, bx), math.max(ay, by)
		d:rect(x0, y0, z + 3, x1 - x0, y1 - y0, COLOR.BOX_SELECT_FILL)
		d:outline_edges(x0, y0, x1, y1, z + 3, COLOR.MULTI_OUTLINE, "dashed")
	end
end

mod.hud_studio_outlines_component = Outlines

return Outlines
