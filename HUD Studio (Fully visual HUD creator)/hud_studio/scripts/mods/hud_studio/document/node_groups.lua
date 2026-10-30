

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_node_groups then
	return mod.hud_studio_node_groups
end

---@class NodeGroups
local NodeGroups = {}

---@param nodes Node[]
---@param ni integer
---@return integer|nil first, integer|nil last
function NodeGroups.run(nodes, ni)
	local id = nodes[ni] and nodes[ni].group
	if not id then
		return nil
	end
	local first, last = ni, ni
	while first > 1 and nodes[first - 1].group == id do
		first = first - 1
	end
	while last < #nodes and nodes[last + 1].group == id do
		last = last + 1
	end
	if first == last then
		return nil
	end
	return first, last
end

---@param nodes Node[]
---@return integer
function NodeGroups.next_id(nodes)
	local id = 0
	for ni = 1, #nodes do
		id = math.max(id, nodes[ni].group or 0)
	end
	return id + 1
end

mod.hud_studio_node_groups = NodeGroups

return NodeGroups
