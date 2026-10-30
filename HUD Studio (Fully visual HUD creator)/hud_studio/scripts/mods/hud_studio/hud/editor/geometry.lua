
local mod = get_mod("hud_studio")

if mod.hud_studio_editor_geometry then
	return mod.hud_studio_editor_geometry
end

local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")

---@param node Node
---@return string
local function node_label(node)
	if not node then
		return "?"
	end
	if node.label and node.label ~= "" then
		return node.label
	end
	local nt = NodeTypes.get(node.type)
	if nt and nt.label then
		return nt.label
	end
	return node.type or node.id or "?"
end

---@param node Node
---@return number w, number h
local function node_extent(node)
	local size = node.style and node.style.size
	if size then
		return size[1] or 0, size[2] or 0
	end

	local node_type = NodeTypes.get(node.type)
	local extent = node_type and node_type.extent
	if type(extent) == "function" then
		return extent(node)
	end
	extent = extent or C.NODE_EXTENT_DEFAULT
	return extent[1], extent[2]
end

---@param node Node
---@return number? x0, number? y0, number? x1, number? y1
local function node_screen_bounds(node, dcx, dcy, scale)
	local nt = NodeTypes.get(node.type)
	local x, y, w, h
	if nt and nt.screen_box then
		x, y, w, h = nt.screen_box(node)
	end
	if not x then
		return nil
	end
	local screen_w, screen_h = HudScale.screen()
	local factor = (scale or 1) / HudScale.pct()
	local x0 = dcx + (x - screen_w * 0.5) * factor
	local y0 = dcy + (y - screen_h * 0.5) * factor
	return x0, y0, x0 + w * factor, y0 + h * factor
end

---@param node Node
---@return boolean
local function node_pinned(node)
	local nt = node and NodeTypes.get(node.type)
	return nt ~= nil and nt.screen_box ~= nil and nt.screen_box(node) ~= nil
end

---@param block Block
---@return boolean
local function block_locked(block)
	if block.locked then
		return true
	end
	local nodes, locked = block.nodes or {}, false
	for i = 1, #nodes do
		if not node_pinned(nodes[i]) then
			if not nodes[i].locked then
				return false
			end
			locked = true
		end
	end
	return locked
end

---@param block Block
---@param node Node
---@param scale number? design-space HUD zoom (default 1)
---@return number x0, number y0, number x1, number y1
local function node_bounds(block, node, dcx, dcy, scale)
	scale = scale or 1
	local sx0, sy0, sx1, sy1 = node_screen_bounds(node, dcx, dcy, scale)
	if sx0 then
		return sx0, sy0, sx1, sy1
	end

	local inner = scale * Session.scale_of(block)
	local boff = block.offset or { 0, 0 }
	local noff = node.offset or { 0, 0 }

	local shift_x, shift_y = Session.shift_of(block)

	local anchor_x, anchor_y = Block.scale_anchor_offset(block, Session.scale_of(block))

	local node_shift_x, node_shift_y = Session.node_shift_of(node)
	local nx = dcx + ((boff[1] or 0) + shift_x + anchor_x) * scale + ((noff[1] or 0) + node_shift_x) * inner
	local ny = dcy + ((boff[2] or 0) + shift_y + anchor_y) * scale + ((noff[2] or 0) + node_shift_y) * inner
	local w, h = node_extent(node)
	w, h = w * inner, h * inner

	local pad = C.BLOCK_GRAB_PAD * scale
	return nx - pad, ny - pad, nx + w + pad, ny + h + pad
end

---@param node Node
---@return boolean
local function node_resizable(node)
	local nt = node and NodeTypes.get(node.type)
	local knobs = nt and nt.style_knobs
	if not knobs or node_pinned(node) then
		return false
	end
	for i = 1, #knobs do
		if knobs[i] == "size" then
			return true
		end
	end
	return false
end

local group_bounds

---@return number resize_size, number rotate_size, boolean outside
local function corner_handle_sizes(x0, y0, x1, y1, scale)

	local resize_size = math.min(8 * scale, (x1 - x0) * 0.5)
	local rotate_size = C.NODE_ROTATE_HANDLE * scale
	return resize_size, rotate_size, (y1 - y0) < resize_size + rotate_size
end

---@param scale number? design-space HUD zoom (default 1)
---@param solo boolean?  the node acts by itself (see group_bounds)
---@return number x0, number y0, number x1, number y1
---@return boolean outside  the handle sits outside the node's bounds
local function resize_handle_bounds(block, node, dcx, dcy, scale, solo)
	scale = scale or 1
	local x0, y0, x1, y1 = group_bounds(block, node, dcx, dcy, scale, solo)
	local size, _, outside = corner_handle_sizes(x0, y0, x1, y1, scale)
	if outside then
		return x1 - size, y1, x1, y1 + size, true
	end
	return x1 - size, y1 - size, x1, y1, false
end

---@param node Node
---@param field string
---@return "style"|"values"
local function node_field_store(node, field)
	local nt = node and NodeTypes.get(node.type)
	local knobs = nt and nt.style_knobs
	if knobs then
		for i = 1, #knobs do
			if knobs[i] == field then
				return "style"
			end
		end
	end
	return "values"
end

---@param node Node
---@return boolean
local function node_rotatable(node)
	if not node then
		return false
	end
	local nt = NodeTypes.get(node.type)
	local fields = nt and nt.callbacks and nt.callbacks.value and nt.callbacks.value.fields
	if not fields then
		return false
	end
	local has_rotation, takes_material = false, false
	for i = 1, #fields do
		if fields[i] == "rotation" then
			has_rotation = true
		elseif fields[i] == "material" then
			takes_material = true
		end
	end
	if not has_rotation or node_pinned(node) then
		return false
	end
	if takes_material then
		local material = node.values and node.values.material
		if type(material) ~= "string" or material == "" then

			if not Schema.is_resolved(node.callbacks and node.callbacks.value and node.callbacks.value.material) then
				return false
			end
		end
	end

	local rec = node.callbacks and node.callbacks.value and node.callbacks.value.rotation
	if rec and rec.kind ~= nil and rec.kind ~= "fixed" then
		return false
	end
	return true
end

---@param scale number? design-space HUD zoom (default 1)
---@return number x0, number y0, number x1, number y1
---@return boolean outside  the handle sits outside the node's bounds
local function rotate_handle_bounds(block, node, dcx, dcy, scale)
	scale = scale or 1
	local x0, y0, x1, y1 = node_bounds(block, node, dcx, dcy, scale)
	local _, size, outside = corner_handle_sizes(x0, y0, x1, y1, scale)
	if outside then
		return x1 - size, y0 - size, x1, y0, true
	end
	return x1 - size, y0, x1, y0 + size, false
end

---@param block Block
---@param scale number? design-space HUD zoom (default 1)
---@return number x0, number y0, number x1, number y1
local function block_bounds(block, dcx, dcy, scale)
	scale = scale or 1
	local boff = block.offset or { 0, 0 }

	local shift_x, shift_y = Session.shift_of(block)

	local anchor_x, anchor_y = Block.scale_anchor_offset(block, Session.scale_of(block))
	local bx = dcx + ((boff[1] or 0) + shift_x + anchor_x) * scale
	local by = dcy + ((boff[2] or 0) + shift_y + anchor_y) * scale
	local nodes = block.nodes or {}

	local inner = scale * Session.scale_of(block)

	local pad = C.BLOCK_GRAB_PAD * scale
	if #nodes == 0 then
		local ext = C.NODE_EXTENT_DEFAULT
		return bx - pad, by - pad, bx + ext[1] * inner + pad, by + ext[2] * inner + pad
	end

	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for i = 1, #nodes do
		local node = nodes[i]

		if node_pinned(node) then
			goto continue
		end
		local noff = node.offset or { 0, 0 }

		local node_shift_x, node_shift_y = Session.node_shift_of(node)
		local nx = bx + ((noff[1] or 0) + node_shift_x) * inner
		local ny = by + ((noff[2] or 0) + node_shift_y) * inner
		local w, h = node_extent(node)
		w, h = w * inner, h * inner
		if nx < x0 then
			x0 = nx
		end
		if ny < y0 then
			y0 = ny
		end
		if nx + w > x1 then
			x1 = nx + w
		end
		if ny + h > y1 then
			y1 = ny + h
		end
		::continue::
	end

	if x0 == math.huge then
		local ext = C.NODE_EXTENT_DEFAULT
		return bx - pad, by - pad, bx + ext[1] * inner + pad, by + ext[2] * inner + pad
	end
	return x0 - pad, y0 - pad, x1 + pad, y1 + pad
end

---@param block Block?
---@return boolean
local function block_scalable(block)
	if not block then
		return false
	end
	local rec = block.scale
	return not (rec and rec.kind == "code")
end

---@param scale number? design-space HUD zoom (default 1)
---@return number x0, number y0, number x1, number y1
local function block_scale_handle_bounds(block, dcx, dcy, scale)
	scale = scale or 1
	local _, _, x1, y1 = block_bounds(block, dcx, dcy, scale)
	local s = C.BLOCK_SCALE_HANDLE * scale
	return x1, y1, x1 + s, y1 + s
end

local function point_in(px, py, x0, y0, x1, y1)
	return px >= x0 and px <= x1 and py >= y0 and py <= y1
end

---@param scale number? design-space HUD zoom (default 1)
---@return table x_button
local function exit_node_edit_rect(block, node, dcx, dcy, scale)
	scale = scale or 1
	local x0, y0, x1, y1 = node_bounds(block, node, dcx, dcy, scale)
	local size = 18 * scale
	local gap = 3 * scale

	local x_max = (dcx * 2) - gap - size
	local y_min = 0 + size + gap
	local top = y0 - gap - size
	local bottom = y1 + gap
	local left = x0 - gap - size
	local right = x1 + gap
	local x = (right > x_max or top < y_min) and left or right
	local y = (top < y_min) and bottom or top

	return {
		x = x,
		y = y,
		w = size,
		h = size,
	}
end

local function in_rect(px, py, r)
	return r and px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

---@return integer|nil
local function index_of(nodes, node)
	for i = 1, #nodes do
		if nodes[i] == node then
			return i
		end
	end
	return nil
end

---@param block Block
---@param node Node
---@param scale number?
---@param solo boolean?
---@return number x0, number y0, number x1, number y1, boolean grouped
group_bounds = function(block, node, dcx, dcy, scale, solo)
	local nodes = block.nodes
	local first, last
	if not solo then
		first, last = NodeGroups.run(nodes, index_of(nodes, node) or 0)
	end
	local x0, y0, x1, y1 = node_bounds(block, node, dcx, dcy, scale)
	for ni = first or 1, last or 0 do
		local nx0, ny0, nx1, ny1 = node_bounds(block, nodes[ni], dcx, dcy, scale)
		x0, y0, x1, y1 = math.min(x0, nx0), math.min(y0, ny0), math.max(x1, nx1), math.max(y1, ny1)
	end
	return x0, y0, x1, y1, first ~= nil
end

local Geometry = {
	group_bounds = group_bounds,
	node_label = node_label,
	node_extent = node_extent,
	node_bounds = node_bounds,
	node_pinned = node_pinned,
	block_locked = block_locked,
	node_field_store = node_field_store,
	node_resizable = node_resizable,
	resize_handle_bounds = resize_handle_bounds,
	node_rotatable = node_rotatable,
	rotate_handle_bounds = rotate_handle_bounds,
	block_bounds = block_bounds,
	block_scalable = block_scalable,
	block_scale_handle_bounds = block_scale_handle_bounds,
	point_in = point_in,
	exit_node_edit_rect = exit_node_edit_rect,
	in_rect = in_rect,
	index_of = index_of,
}

mod.hud_studio_editor_geometry = Geometry

return Geometry
