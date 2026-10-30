

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_multi_select then
	return mod.hud_studio_multi_select
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")

---@class MultiSelectMember
---@field block table
---@field node table|nil

---@class MultiSelectState
---@field extra MultiSelectMember[]|nil

---@field armed boolean|nil

---@class MultiSelect
local MultiSelect = {}

---@param state MultiSelectState
MultiSelect.clear = function(state)
	state.extra = nil
	state.armed = nil
end

---@param state MultiSelectState
---@return boolean
MultiSelect.is_multi = function(state)
	return state.armed == true or (state.extra ~= nil and #state.extra > 0)
end

---@return boolean
MultiSelect.compatible = function(anchor_block, anchor_node, block, node)
	if not anchor_block then
		return false
	end
	if (node ~= nil) ~= (anchor_node ~= nil) then
		return false
	end
	return node == nil or block == anchor_block
end

---@param state MultiSelectState
---@return integer|nil  position in state.extra
local function find(state, block, node)
	local extra = state.extra
	for i = 1, extra and #extra or 0 do
		if extra[i].block == block and extra[i].node == node then
			return i
		end
	end
	return nil
end

---@param state MultiSelectState
---@return boolean
MultiSelect.contains = function(state, anchor_block, anchor_node, block, node)
	if block == anchor_block and node == anchor_node then
		return true
	end
	return find(state, block, node) ~= nil
end

---@param state MultiSelectState
MultiSelect.toggle = function(state, anchor_block, anchor_node, block, node)
	state.armed = true
	if block == anchor_block and node == anchor_node then
		return
	end
	local i = find(state, block, node)
	if i then
		table.remove(state.extra, i)
		if #state.extra == 0 then
			state.extra = nil
		end
		return
	end
	state.extra = state.extra or {}
	state.extra[#state.extra + 1] = { block = block, node = node }
end

---@param state MultiSelectState
---@param extra MultiSelectMember[]
MultiSelect.set = function(state, extra)
	state.extra = #extra > 0 and extra or nil
	state.armed = true
end

---@return integer|nil bi, integer|nil ni
local function locate(block, node)
	local bi = block and Session.index_of(block)
	if not bi then
		return nil
	end
	if not node then
		return bi, nil
	end
	local nodes = block.nodes
	for ni = 1, nodes and #nodes or 0 do
		if nodes[ni] == node then
			return bi, ni
		end
	end
	return nil
end

---@param state MultiSelectState
---@return table[]
MultiSelect.members = function(state, anchor_block, anchor_node)
	local out = {}
	local function add(block, node)
		local bi, ni = locate(block, node)
		if bi then
			out[#out + 1] = { block = block, node = node, bi = bi, ni = ni }
		end
	end
	add(anchor_block, anchor_node)
	local extra = state.extra
	for i = 1, extra and #extra or 0 do
		add(extra[i].block, extra[i].node)
	end
	return out
end

---@param state MultiSelectState
---@param dragged table|nil
---@param ungrouped boolean|nil
---@return table[]|nil
MultiSelect.peers = function(state, anchor_block, anchor_node, dragged, ungrouped)

	if not state.extra and (ungrouped or anchor_node == nil or dragged ~= anchor_node) then
		return nil
	end
	local peers = {}
	local seen = {}
	local function add(block, bi, target)
		if target ~= dragged and not seen[target] then
			seen[target] = true
			target.offset = target.offset or { 0, 0 }
			peers[#peers + 1] = { block = block, bi = bi, off = target.offset }
		end
	end
	local members = MultiSelect.members(state, anchor_block, anchor_node)
	for i = 1, #members do
		local member = members[i]
		add(member.block, member.bi, member.node or member.block)
		if member.node and not ungrouped then
			local nodes = member.block.nodes
			local first, last = NodeGroups.run(nodes, member.ni)
			for ni = first or 1, last or 0 do
				add(member.block, member.bi, nodes[ni])
			end
		end
	end
	return #peers > 0 and peers or nil
end

mod.hud_studio_multi_select = MultiSelect

return MultiSelect
