
local mod = get_mod("hud_studio")

if mod.hud_studio_node_row_component then
	return mod.hud_studio_node_row_component
end

local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Color = mod.dl.colors

local EMPTY = {}

local Node = {}

---@return any
local function resolved(ev_values, ev_style, values, style, field)
	local v = ev_values[field]
	if v ~= nil then
		return v
	end
	v = ev_style[field]
	if v ~= nil then
		return v
	end
	v = values[field]
	if v ~= nil then
		return v
	end
	return style[field]
end

function Node.draw(d, node, x, row_y, w, z, state)
	local values = node.values or {}
	local style = node.style or {}

	local ev = Block.last_eval(node)
	local ev_values = (ev and ev.values) or EMPTY
	local ev_style = (ev and ev.style) or EMPTY

	Row.draw(d, x, row_y, w, z, {
		label = Node.label(node, state.show_raw),
		row_color = node.row_color,

		tag = (node.row_tag or state.editing) and {
			text = node.row_tag,
			key = node,
			on_press = not state.trashed and state.on_tag_press or nil,
			block_index = state.block_index,
			node_index = state.node_index,
		} or nil,
		swatch = {
			type = node.type,

			color = Color.rgba(resolved(ev_values, ev_style, values, style, "color")),
			material = resolved(ev_values, ev_style, values, style, "material"),

			uv = ev_values.flip or resolved(ev_values, ev_style, values, style, "uv"),
		},
		lock = node.locked and {
			id = state.lock_id,
			on_unlock = state.on_unlock,
			block_index = state.block_index,
			node_index = state.node_index,
		} or nil,
		selected = state.selected,
		hovered = state.hovered,
		editing = state.editing,
		indent = state.indent or Row.ROW_INDENT,
		tree = {
			last = state.last,
			trunks = state.trunks,
			group_index = state.group_index,
			group_count = state.group_count,
			group_badge_id = state.group_badge_id,
			on_ungroup = state.on_ungroup,
			block_index = state.block_index,
			node_index = state.node_index,
		},
		eye = not state.trashed and {
			id = node,
			is_block = false,
			dynamic = Visibility.node_is_dynamic(node),
			on = Visibility.node_shown(node),
			state = Visibility.node_eye_state(node),
			on_toggle = state.on_toggle,
			on_set_state = state.on_set_state,
			error = state.script_error,
		} or nil,
	})
end

function Node.label(node, show_raw)
	if not node then
		return "?"
	end
	if show_raw then
		return node.id or node.type or "?"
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

mod.hud_studio_node_row_component = Node

return Node
