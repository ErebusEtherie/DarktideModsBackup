
local mod = get_mod("hud_studio")

if mod.hud_studio_row_rename_component then
	return mod.hud_studio_row_rename_component
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local History = mod:core(mod.hud_studio_history, "document/history")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Commands = mod:core(mod.hud_studio_commands, "document/commands")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local BlocksPanel = mod:core(mod.hud_studio_blocks_panel_component, "hud/editor/elements/blocks_panel/blocks_panel")
local BlocksTree = mod:core(mod.hud_studio_blocks_tree, "hud/editor/models/blocks_tree")

local TOKEN = "row_rename"
---@type TextInputOpts
local INPUT_OPTS = { id = TOKEN }
local DOUBLE_CLICK_S = 0.35

---@class RowRenameTarget
---@field bi integer|nil
---@field ni integer|nil
---@field folder string|nil
---@field ctrl table

---@class RowRenameState
---@field target RowRenameTarget|nil   nil when nothing is being renamed
---@field last_click table|nil         the previous row press, { row, t }

local RowRename = {}

RowRename.TOKEN = TOKEN

---@return RowRenameState
function RowRename.new()
	return {}
end

---@param state RowRenameState
---@return boolean
function RowRename.active(state)
	return state.target ~= nil
end

local function dismiss()
	TextEdit.commit()
	Popups.dismiss()
end

---@param state RowRenameState
---@param row integer  the flat row index
---@param now number
---@return boolean is_double
function RowRename.note_click(state, row, now)
	local last = state.last_click
	local is_double = last ~= nil and last.row == row and (now - last.t) <= DOUBLE_CLICK_S
	state.last_click = { row = row, t = now }
	return is_double
end

---@param state RowRenameState
---@param tree BlocksTree
---@param bi integer
---@param ni integer|nil
function RowRename.begin(state, tree, bi, ni)
	dismiss()
	local block = Session.block_at(bi)
	if not block then
		return
	end

	if ni then
		local node = block.nodes[ni]
		if not node then
			return
		end
		state.target = {
			bi = bi,
			ni = ni,
			ctrl = {
				token = TOKEN,
				get = function()
					return node.label or ""
				end,
				set = function(v)
					node.label = (v ~= "" and v) or nil
				end,
			},
		}
		TextEdit.focus(TOKEN, node.label or "", function(text)
			local was_label, was_id = node.label, node.id
			node.label = (text ~= "" and text) or nil

			if node.label ~= was_label or not Schema.is_slug_of(node.id, node.label or node.type) then
				node.id = Session.node_id_for(block, node, node.label)
			end
			History.record(
				History.call("set_node_label", block, node, was_label, was_id),
				History.call("set_node_label", block, node, node.label, node.id)
			)
			Commands.save(bi)
			state.target = nil
		end, nil)
		TextEdit.select_all()
		return
	end

	local function label_of()
		return (block.label and block.label ~= "" and block.label) or block.name or ""
	end
	state.target = {
		bi = bi,
		ni = nil,
		ctrl = { token = TOKEN, get = label_of, set = function() end },
	}
	TextEdit.focus(TOKEN, label_of(), function(text)
		local ok, reason = Session.set_block_label(block, text)
		if not ok then
			mod.dl.log.error("failed to rename block: %s", tostring(reason))
		end

		BlocksTree.store_collapsed(tree)
		state.target = nil
	end, nil)
	TextEdit.select_all()
end

---@param state RowRenameState
---@param tree BlocksTree
---@param name string
function RowRename.begin_folder(state, tree, name)
	dismiss()

	state.target = {
		folder = name,
		ctrl = {
			token = TOKEN,
			get = function()
				return name
			end,
			set = function() end,
		},
	}
	TextEdit.focus(TOKEN, name, function(text)
		local trimmed = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed ~= "" and trimmed ~= name then
			local ok, reason = Session.folder_rename(name, trimmed)
			if ok then
				if tree.collapsed_folders[name] then
					tree.collapsed_folders[name] = nil
					tree.collapsed_folders[trimmed] = true
					BlocksTree.store_collapsed_folders(tree)
				end
			else
				mod.dl.log.error("failed to rename group: %s", tostring(reason))
			end
		end
		state.target = nil
	end, nil)
	TextEdit.select_all()
end

---@param state RowRenameState
function RowRename.update(state)
	if state.target and not TextEdit.is_focused(TOKEN) then
		state.target = nil
	end
end

---@param state RowRenameState
---@param tree BlocksTree
---@return integer|nil
function RowRename.flat_row(state, tree)
	local target = state.target
	local rows = target and tree.rows
	if not rows then
		return nil
	end
	for i = 1, #rows do
		local row = rows[i]
		if target.folder then
			if row.kind == "folder" and row.folder == target.folder then
				return i
			end
		elseif (row.kind == "block" or row.kind == "node") and row.bi == target.bi and row.ni == target.ni then
			return i
		end
	end
	return nil
end

---@param state RowRenameState
---@param tree BlocksTree
---@param panel table  the Blocks panel
---@return table|nil
local function input_box(state, tree, panel)
	local flat = RowRename.flat_row(state, tree)
	if not flat then
		return nil
	end
	local visible_index = flat - (tree.scroll or 0)
	if visible_index < 1 or visible_index > BlocksPanel.visible_rows(panel, #tree.rows) then
		return nil
	end
	local row_y = BlocksTree.row_y(tree, panel, flat)
	local indent = BlocksTree.row_indent(tree, flat)

	local target = state.target
	local has_chip = target.folder == nil and target.ni == nil and Session.hides_hidden_blocks()

	local block = target.folder == nil and target.ni == nil and Session.block_at(target.bi)
	local has_icon = target.folder ~= nil or (block and block.locked) == true

	return Row.label_rect(panel.x, row_y, panel.w, indent, true, has_chip, has_icon, true)
end

---@param d Draw
---@param state RowRenameState
---@param tree BlocksTree
---@param panel table  the Blocks panel
---@param z number
---@param press_textbox fun(ctrl: table, box: table, cx: number, cy: number, is_numeric: boolean)
function RowRename.draw(d, state, tree, panel, z, press_textbox)
	local box = input_box(state, tree, panel)
	if not box then
		return
	end
	local ctrl = state.target.ctrl
	if TextInput.draw(d, ctrl, box, TextEdit.is_focused(TOKEN), z, INPUT_OPTS) then
		press_textbox(ctrl, box, d.cx, d.cy, false)
	end
end

mod.hud_studio_row_rename_component = RowRename

return RowRename
