
local mod = get_mod("hud_studio")

if mod.hud_studio_deleted_row_component then
	return mod.hud_studio_deleted_row_component
end

local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")

local Deleted = {}

local chip_ids = setmetatable({}, { __mode = "k" })

local function chip_id(node)
	local id = chip_ids[node]
	if not id then
		id = {}
		chip_ids[node] = id
	end
	return id
end

function Deleted.draw_header(d, count, x, row_y, w, z, hovered, collapsed, indent, trunks)
	Row.draw(d, x, row_y, w, z, {
		label = mod:localize("deleted_row_label", count),
		caret = { open = not collapsed },
		hovered = hovered,
		indent = indent,
		tree = { last = true, trunks = trunks },
	})
end

function Deleted.draw_node(d, node, x, row_y, w, z, hovered, last, indent, trunks, trashed)
	Row.draw(d, x, row_y, w, z, {

		label = NodeRow.label(node),
		swatch = { type = node.type },
		hovered = hovered,
		indent = indent,
		tree = { last = last, trunks = trunks },
		chip = not trashed and {
			id = chip_id(node),
			text = mod:localize("chip_deleted"),
			tooltip = mod:localize("chip_deleted_tooltip"),
			show = true,
		} or nil,
	})
end

mod.hud_studio_deleted_row_component = Deleted

return Deleted
