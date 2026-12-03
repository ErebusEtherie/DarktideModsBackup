

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_selection then
	return mod.hud_studio_selection
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local MultiSelect = mod:core(mod.hud_studio_multi_select, "hud/editor/models/multi_select")

---@class EditorFolderSelection
---@field name string

---@class SelectionState
---@field sel_block integer|nil        index into the session blocks
---@field sel_node integer|nil         node within that block; nil = block-level
---@field sel_folder EditorFolderSelection|nil  a handle: a rename writes the new name into it
---@field sel_guides true|nil         the Property panel shows the guides' form
---@field edit_block integer|nil       block in node-editing mode
---@field multi MultiSelectState       the peers around the block / node selection (the anchor)
---@field solo boolean|nil             the selected node acts by itself, not as its group (a shift press)
---@field before_set fun(bi: integer|nil, ni: integer|nil, changed: boolean)  the old selection is still in place
---@field after_set fun()

---@class Selection
local Selection = {}

---@param before_set fun(bi: integer|nil, ni: integer|nil, changed: boolean)
---@param after_set fun()
---@return SelectionState
function Selection.new(before_set, after_set)
	return { multi = {}, before_set = before_set, after_set = after_set }
end

---@param state SelectionState
---@param bi integer|nil
---@param ni integer|nil
function Selection.set(state, bi, ni)
	state.before_set(bi, ni, state.sel_block ~= bi or state.sel_node ~= ni)
	state.sel_folder = nil
	state.sel_guides = nil
	state.sel_block = bi
	state.sel_node = ni

	state.solo = nil

	MultiSelect.clear(state.multi)
	state.after_set()
end

---@param state SelectionState
function Selection.clear(state)
	state.edit_block = nil
	Selection.set(state, nil, nil)
end

---@param state SelectionState
---@param name string
function Selection.select_folder(state, name)
	Selection.clear(state)
	state.sel_folder = { name = name }
end

---@param state SelectionState
---@param bi integer
function Selection.enter_edit(state, bi)
	if Session.is_mod_block(Session.block_at(bi)) then
		state.edit_block = nil
		return
	end
	state.edit_block = bi
end

---@param state SelectionState
---@return table|nil block, table|nil node
function Selection.anchor(state)
	local block = state.sel_block and Session.block_at(state.sel_block)
	return block, block and state.sel_node and block.nodes[state.sel_node] or nil
end

---@param state SelectionState
---@param bi integer|nil
---@param ni integer|nil
---@return boolean
function Selection.contains(state, bi, ni)
	if bi == state.sel_block and ni == state.sel_node then
		return true
	end
	if not state.multi.extra or not bi then
		return false
	end
	local block = Session.block_at(bi)
	local anchor_block, anchor_node = Selection.anchor(state)
	return MultiSelect.contains(state.multi, anchor_block, anchor_node, block, block and ni and block.nodes[ni] or nil)
end

---@param state SelectionState
---@param bi integer
---@param ni integer|nil
function Selection.toggle_extra(state, bi, ni)
	local block = Session.block_at(bi)
	if not block then
		return
	end
	local node = ni and block.nodes[ni] or nil
	if ni and not node then
		return
	end
	local anchor_block, anchor_node = Selection.anchor(state)

	if not MultiSelect.compatible(anchor_block, anchor_node, block, node) then
		Selection.set(state, bi, ni)
		if ni then
			Selection.enter_edit(state, bi)
		end

		state.multi.armed = true
		return
	end

	if block == anchor_block and node == anchor_node and state.multi.extra then
		local members = Selection.members(state)
		local heir = members[#members]
		if heir and #members > 1 then
			local rest = {}
			for i = 2, #members - 1 do
				rest[#rest + 1] = { block = members[i].block, node = members[i].node }
			end
			Selection.set(state, heir.bi, heir.ni)
			MultiSelect.set(state.multi, rest)
		end
		return
	end
	MultiSelect.toggle(state.multi, anchor_block, anchor_node, block, node)
end

---@param state SelectionState
---@param bi integer
---@param ni integer|nil
---@param ctrl_held boolean
---@return boolean toggled  true = the caller should not arm a drag
function Selection.press(state, bi, ni, ctrl_held)
	if ctrl_held then
		Selection.toggle_extra(state, bi, ni)
		return true
	end
	if not Selection.contains(state, bi, ni) then
		Selection.set(state, bi, ni)
	end
	return false
end

---@param state SelectionState
---@param dragged table|nil  the grabbed block/node, excluded from the result
---@param ungrouped boolean|nil  leave a node's group mates behind; a solo selection always does
---@return table[]|nil
function Selection.peers(state, dragged, ungrouped)
	local anchor_block, anchor_node = Selection.anchor(state)
	return MultiSelect.peers(state.multi, anchor_block, anchor_node, dragged, ungrouped or state.solo)
end

---@param state SelectionState
---@return table[]
function Selection.members(state)
	local anchor_block, anchor_node = Selection.anchor(state)
	return MultiSelect.members(state.multi, anchor_block, anchor_node)
end

---@param state SelectionState
---@param members table[]
---@param bi integer|nil
function Selection.select_members(state, members, bi)
	local first = members[1]
	if bi then
		Selection.set(state, bi, first and first.ni)
		Selection.enter_edit(state, bi)
	else
		state.edit_block = nil
		Selection.set(state, first and first.bi, nil)
	end
	if not first then
		return
	end
	local extra = {}
	for i = 2, #members do
		extra[#extra + 1] = { block = members[i].block, node = members[i].node }
	end
	MultiSelect.set(state.multi, extra)
end

---@param state SelectionState
---@param wanted fun(block: table, bi: integer): boolean
---@param is_anchor fun(block: table, bi: integer): boolean
---@return boolean
local function select_blocks(state, wanted, is_anchor)
	local blocks = Session.blocks()
	local members = {}
	for bi = 1, #blocks do
		local block = blocks[bi]
		if wanted(block, bi) then
			table.insert(members, is_anchor(block, bi) and 1 or #members + 1, { block = block, bi = bi })
		end
	end
	if #members == 0 then
		return false
	end
	Selection.select_members(state, members, nil)
	return true
end

---@param state SelectionState
---@param bi integer
---@param ni integer|nil
---@return boolean ranged  false = nothing changed, the press carries on as an ordinary one
function Selection.select_range(state, bi, ni)
	local anchor_bi, anchor_ni = state.sel_block, state.sel_node
	if not anchor_bi or (ni ~= nil) ~= (anchor_ni ~= nil) or (bi == anchor_bi and ni == anchor_ni) then
		return false
	end
	local block = Session.block_at(bi)
	local anchor_block = Session.block_at(anchor_bi)
	if not block or not anchor_block then
		return false
	end

	if ni then
		if bi ~= anchor_bi then
			return false
		end
		local members = { { block = block, node = block.nodes[anchor_ni], bi = bi, ni = anchor_ni } }
		for index = math.min(ni, anchor_ni), math.max(ni, anchor_ni) do
			if index ~= anchor_ni then
				members[#members + 1] = { block = block, node = block.nodes[index], bi = bi, ni = index }
			end
		end
		Selection.select_members(state, members, bi)
		return true
	end

	local folder = Session.folder_of(anchor_block)
	if Session.folder_of(block) ~= folder then
		return false
	end
	local lowest, highest = math.min(bi, anchor_bi), math.max(bi, anchor_bi)

	return select_blocks(state, function(candidate, index)
		return index >= lowest and index <= highest and Session.folder_of(candidate) == folder
	end, function(_, index)
		return index == anchor_bi
	end)
end

---@param state SelectionState
---@param folder string
---@return boolean ranged
function Selection.select_folder_range(state, folder)
	local anchor_folder = state.sel_folder and state.sel_folder.name
	if not anchor_folder and state.sel_block and not state.sel_node then
		anchor_folder = Session.folder_of(Session.block_at(state.sel_block))
	end
	local order = Session.folder_order()
	local from, to
	for i = 1, #order do
		if order[i] == anchor_folder then
			from = i
		end
		if order[i] == folder then
			to = i
		end
	end
	if not from or not to or from == to then
		return false
	end
	local in_range = {}
	for i = math.min(from, to), math.max(from, to) do
		in_range[order[i]] = true
	end
	return select_blocks(state, function(candidate)
		local name = Session.folder_of(candidate)
		return name ~= nil and in_range[name] == true
	end, function(candidate)
		return Session.folder_of(candidate) == anchor_folder
	end)
end

mod.hud_studio_selection = Selection

return Selection
