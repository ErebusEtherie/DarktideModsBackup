---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_tree_press then
	return mod.hud_studio_tree_press
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Selection = mod:core(mod.hud_studio_selection, "hud/editor/models/selection")
local RowRename = mod:core(mod.hud_studio_row_rename_component, "hud/editor/elements/blocks_panel/row_rename")
local DragController = mod:core(mod.hud_studio_drag_controller, "hud/editor/input/drag_controller")
local KeyboardNav = mod:core(mod.hud_studio_keyboard_nav, "hud/editor/input/keyboard_nav")
local BlocksTree = mod:core(mod.hud_studio_blocks_tree, "hud/editor/models/blocks_tree")

---@class TreePress
local TreePress = {}

---@param tree BlocksTree
---@param selection SelectionState
---@param rename RowRenameState
---@param row integer  the flat row index
---@param now number
---@return table|nil drag  the reorder drag this press armed
function TreePress.row(tree, selection, rename, row, now)
	local r = tree.rows[row]

	if not r or r.kind == "slot" or r.kind == "pad" or r.kind == "delnode" then
		return nil
	end

	if r.kind == "bin" then
		BlocksTree.toggle_bin_open(tree, Session.block_at(r.bi))
		return nil
	end

	if KeyboardNav.shift_held() and not KeyboardNav.ctrl_held() then
		local ranged
		if r.kind == "folder" then
			ranged = Selection.select_folder_range(selection, r.folder)
		else
			ranged = Selection.select_range(selection, r.bi, r.ni)
		end
		if ranged then
			return nil
		end
	end

	local is_double = RowRename.note_click(rename, row, now)
		and not (KeyboardNav.shift_held() or KeyboardNav.ctrl_held() or KeyboardNav.alt_held())

	if r.kind == "folder" then

		if Session.is_trash_folder(r.folder) then
			BlocksTree.toggle_folder_collapsed(tree, r.folder)
		elseif is_double and not Session.is_mod_group(r.folder) then

			RowRename.begin_folder(rename, tree, r.folder)
		else
			Selection.select_folder(selection, r.folder)
			return DragController.reorder_folder(r.folder, Session.is_trash_folder(r.folder))
		end
	elseif r.kind == "block" then
		local block = Session.block_at(r.bi)
		if is_double and not Session.is_mod_block(block) then
			RowRename.begin(rename, tree, r.bi, nil)
		else

			selection.edit_block = nil

			if Selection.press(selection, r.bi, nil, KeyboardNav.ctrl_held()) then
				return nil
			end

			if block then
				return DragController.reorder_block(block)
			end
		end
	elseif is_double then
		RowRename.begin(rename, tree, r.bi, r.ni)
	else

		if Selection.press(selection, r.bi, r.ni, KeyboardNav.ctrl_held()) then
			return nil
		end
		Selection.enter_edit(selection, r.bi)
		local block = Session.block_at(r.bi)
		local node = block and block.nodes[r.ni]

		local picks
		if node and selection.multi.extra then
			local members = Selection.members(selection)
			picks = {}
			for i = 1, #members do
				picks[i] = members[i].node
				if members[i].node == node then
					table.insert(members, 1, table.remove(members, i))
				end
			end
			Selection.select_members(selection, members, r.bi)
		end

		selection.solo = KeyboardNav.shift_held() or nil

		if node and not Session.is_mod_block(block) then

			return DragController.reorder_node(r.bi, node, KeyboardNav.shift_held(), picks)
		end
	end
	return nil
end

---@param tree BlocksTree
---@param selection SelectionState
---@param direction -1|1
---@param skip boolean|nil
---@return integer|nil row  the flat row the selection landed on
function TreePress.step(tree, selection, direction, skip)
	local rows = tree.rows
	local only_kind = skip and (selection.sel_folder and "folder" or "block") or nil

	local current = BlocksTree.selected_row(tree, selection) or (direction > 0 and 0 or #rows + 1)

	for i = current + direction, direction > 0 and #rows or 1, direction do
		local row = rows[i]
		if only_kind and row.kind ~= only_kind then

		elseif row.kind == "folder" then
			if not Session.is_trash_folder(row.folder) then
				Selection.select_folder(selection, row.folder)
				return i
			end
		elseif (row.kind == "block" or row.kind == "node") and not Session.is_trashed(Session.block_at(row.bi)) then
			if row.kind == "block" then
				selection.edit_block = nil
				Selection.set(selection, row.bi, nil)
			else
				Selection.set(selection, row.bi, row.ni)
				Selection.enter_edit(selection, row.bi)
			end
			return i
		end
	end
	return nil
end

---@param tree BlocksTree
---@param selection SelectionState
---@param collapse boolean
function TreePress.fold(tree, selection, collapse)
	if selection.sel_folder then
		local name = selection.sel_folder.name
		if BlocksTree.folder_collapsed(tree, name) ~= collapse then
			BlocksTree.toggle_folder_collapsed(tree, name)
		end
		return
	end

	local bi = selection.sel_block
	local block = bi and Session.block_at(bi)
	if not block then
		return
	end
	if collapse and selection.sel_node then
		selection.edit_block = nil
		Selection.set(selection, bi, nil)
	end
	if (tree.collapsed[block] == true) ~= collapse then
		tree.collapsed[block] = collapse or nil
		BlocksTree.store_collapsed(tree)
	end
end

mod.hud_studio_tree_press = TreePress

return TreePress
