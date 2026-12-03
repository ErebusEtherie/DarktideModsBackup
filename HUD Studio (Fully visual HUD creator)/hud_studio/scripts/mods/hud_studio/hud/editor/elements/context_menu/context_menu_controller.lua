
local mod = get_mod("hud_studio")

if mod.hud_studio_context_menu_controller then
	return mod.hud_studio_context_menu_controller
end

local ContextMenu = mod:core(mod.hud_studio_context_menu, "hud/editor/elements/context_menu/context_menu_panel")
local ContextMenuRegistry =
	mod:core(mod.hud_studio_context_menu_registry, "hud/editor/elements/context_menu/context_menu_registry")
local Session = mod:core(mod.hud_studio_session, "document/session")
local LibraryInsert = mod:core(mod.hud_studio_library_insert, "document/library_insert")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Selection = mod:core(mod.hud_studio_selection, "hud/editor/models/selection")
local EditorCanvas = mod:core(mod.hud_studio_editor_canvas_component, "hud/editor/elements/canvas/editor_canvas")

local to_canvas = EditorCanvas.to_canvas

---@alias ContextMenuTargetScope "canvas"|"guide"|"folder"|"trash"|"block"|"blocks"|"node"|"bin"|"delnode"

---@class ContextMenuTarget
---@field scope ContextMenuTargetScope
---@field members table[]|nil  the multi-selection the menu opened inside (Selection.members)
---@field bi integer|nil
---@field ni integer|nil
---@field di integer|nil       a deleted node's position in its block's bin
---@field folder string|nil
---@field axis "h"|"v"|nil     guide scope: the guide's axis and id
---@field id integer|nil
---@field in_panel boolean|nil the cursor is over the tree, so it names no canvas position
---@field grouping ContextMenuGrouping|nil  node scope, set as the menu opens

---@class ContextMenuCtx
---@field state table|nil  the open menu; nil = closed
---@field close fun()
---@field invoke fun(id: string): boolean|nil  runs the row's action; true keeps the menu open

local ContextMenuController = {}

---@param d Draw
---@param tree BlocksTree
---@param selection SelectionState
---@return ContextMenuTarget|nil
local function target_at(d, tree, selection)
	local owner = d.hot_owner_prev
	if owner == "blocks" or owner == "property" then
		local row = tree.hover_row
		if owner == "blocks" and row then
			local r = tree.rows[row]

			if r and (r.kind == "block" or (r.kind == "node" and Session.is_trashed(Session.block_at(r.bi)))) then
				return { scope = "block", bi = r.bi, in_panel = true }
			elseif r and r.kind == "node" then
				return { scope = "node", bi = r.bi, ni = r.ni, in_panel = true }
			elseif r and r.kind == "folder" then

				if Session.is_trash_folder(r.folder) then
					return { scope = "trash", folder = r.folder, in_panel = true }
				end
				return { scope = "folder", folder = r.folder, in_panel = true }
			elseif r and r.kind == "delnode" then
				return { scope = "delnode", bi = r.bi, di = r.di, in_panel = true }
			elseif r and r.kind == "bin" then
				return { scope = "bin", bi = r.bi, in_panel = true }
			end
		end
		return nil
	end

	local kind, hit = EditorCanvas.hit(d)
	if kind == "node" then
		local block = hit.bi == selection.edit_block and Session.block_at(hit.bi)
		if block and block.nodes[hit.ni] then
			return { scope = "node", bi = hit.bi, ni = hit.ni }
		end
	elseif (kind == "block" or kind == "scale") and Session.block_at(hit.bi) then
		return { scope = "block", bi = hit.bi }
	elseif kind == "guide" then
		return { scope = "guide", axis = hit.axis, id = hit.id }
	end
	return { scope = "canvas" }
end

---@param selection SelectionState
---@param target ContextMenuTarget
---@return boolean
local function in_block_multi(selection, target)
	if not selection.multi.extra or selection.sel_node then
		return false
	end
	if target.scope == "block" then
		return Selection.contains(selection, target.bi, nil)
	elseif target.scope ~= "folder" then
		return false
	end
	local blocks, held = Session.blocks(), false
	for bi = 1, #blocks do
		if Session.folder_of(blocks[bi]) == target.folder then
			if not Selection.contains(selection, bi, nil) then
				return false
			end
			held = true
		end
	end
	return held
end

---@param members table[]  Selection.members
---@return ContextMenuMulti
local function multi_for(members)
	local multi = { unlock = true, live = false, vis_dynamic = false }
	local mixed = false
	for i = 1, #members do
		local block, node = members[i].block, members[i].node
		local eye
		if node then
			eye = Visibility.node_eye_state(node)
			multi.vis_dynamic = multi.vis_dynamic or Visibility.node_is_dynamic(node)
		else
			eye = Visibility.block_eye_state(block)
			multi.vis_dynamic = multi.vis_dynamic or Visibility.block_is_dynamic(block)
		end
		mixed = mixed or (i > 1 and eye ~= multi.eye)
		multi.eye = eye
		multi.unlock = multi.unlock and (node or block).locked == true
		multi.live = multi.live or not Session.is_trashed(block)
	end
	if mixed then
		multi.eye = nil
	end
	return multi
end

---@return VisibilityMode|nil vis_mode, boolean vis_on, boolean vis_dynamic, table[] items
local function items_for(target)
	local block = target.bi and Session.block_at(target.bi)
	local multi = target.members and multi_for(target.members) or nil
	local vis_mode, vis_on, vis_dynamic, eye
	if multi then

		vis_mode, vis_on, vis_dynamic, eye = nil, true, multi.vis_dynamic, multi.eye
	elseif
		target.scope == "canvas"
		or target.scope == "guide"
		or target.scope == "trash"
		or target.scope == "delnode"
		or target.scope == "bin"
	then

		vis_mode, vis_on, vis_dynamic = nil, true, false
	elseif target.scope == "folder" then

		vis_mode, vis_on, vis_dynamic = nil, Session.folder_shown(target.folder), false
	elseif target.scope == "node" then
		local node = block and block.nodes[target.ni]
		vis_mode = node and Visibility.node_mode(node) or nil
		vis_on = node ~= nil and Visibility.node_shown(node)
		vis_dynamic = node ~= nil and Visibility.node_is_dynamic(node)
		eye = node and Visibility.node_eye_state(node) or nil
	else
		vis_mode = Visibility.block_mode(block)
		vis_on = Visibility.block_shown(block)
		vis_dynamic = Visibility.block_is_dynamic(block)
		eye = Visibility.block_eye_state(block)
	end

	local scripts_row
	target.scripts = nil
	if block and not Session.is_mod_block(block) then
		if target.scope == "block" then
			scripts_row, target.scripts = ContextMenuRegistry.scripts_item(block, target.bi)
		elseif target.scope == "node" and target.ni then
			scripts_row, target.scripts = ContextMenuRegistry.node_scripts_item(block, target.bi, target.ni)
		end
	end

	local items = ContextMenuRegistry.items(
		target.scope,
		vis_mode,
		vis_on,
		vis_dynamic,
		eye,

		(target.scope == "block" or target.scope == "node") and Session.is_mod_block(block)
			or target.scope == "folder" and Session.is_mod_group(target.folder)
			or false,

		target.scope == "block" and Session.is_trashed(block) or false,
		target.grouping,

		target.scope == "block" and Session.is_group_member(block) or false,

		target.scope == "block" and block ~= nil and block.locked == true,
		multi,
		scripts_row,

		LibraryInsert.shipped_entry(
			target.scope == "block" and block
				or target.scope == "folder" and LibraryInsert.group_member(target.folder)
				or nil
		) ~= nil
	)
	return vis_mode, vis_on, vis_dynamic, items
end

---@param selection SelectionState
---@param target ContextMenuTarget  node scope: `bi` and `ni` are read
---@return ContextMenuGrouping|nil
local function grouping_for(selection, target)
	local block = Session.block_at(target.bi)
	if not block or Session.is_mod_block(block) then
		return nil
	end
	local nodes = block.nodes
	local run_first, run_last = NodeGroups.run(nodes, target.ni)
	local grouping =
		{ run_first = run_first, run_last = run_last, in_tree = target.in_panel == true, indices = {}, unlock = true }
	local members = Selection.members(selection)
	local lowest, highest = math.huge, 0
	local selected = {}
	for i = 1, #members do
		local member = members[i]
		lowest = math.min(lowest, member.ni or 0)
		highest = math.max(highest, member.ni or 0)
		if member.node then
			selected[member.ni] = true
			grouping.indices[#grouping.indices + 1] = member.ni

			grouping.unlock = grouping.unlock and member.node.locked == true
		end
	end
	if run_first then
		grouping.whole = true
		for ni = run_first, run_last do
			grouping.whole = grouping.whole and selected[ni] == true
		end

		grouping.edge = not selection.multi.extra and (target.ni == run_first or target.ni == run_last)
	end

	if #members > 1 and highest - lowest + 1 == #members then
		local first, last = NodeGroups.run(nodes, lowest)
		if not (first and last >= highest) then
			grouping.first, grouping.last = lowest, highest
		end
	end
	return grouping
end

ContextMenuController.grouping_for = grouping_for

---@param menu table
function ContextMenuController.refresh(menu)
	menu.vis_mode, menu.vis_on, menu.vis_dynamic, menu.items = items_for(menu)
end

---@param cx number
---@param cy number
---@param items ContextMenuItem[]
---@return number menu_x, number menu_y
local function card_origin(cx, cy, items)
	local screen_w, screen_h = HudScale.screen()
	local rect = ContextMenu.rect(cx, cy, items)
	return math.max(0, math.min(cx, screen_w - rect.w)), math.max(0, math.min(cy, screen_h - rect.h))
end

---@class ContextMenuFieldTarget
---@field ctrl FormControl|nil
---@field can_paste boolean
---@field row RowClipboard|nil
---@field copy_row_label string|nil   what `row` holds; nil = nothing to copy
---@field paste_row_label string|nil  what the stash holds, when it fits `row`

---@field scope "field"|nil
---@field items ContextMenuItem[]|nil
---@field x number|nil
---@field y number|nil

---@param target ContextMenuFieldTarget
---@param cx number  the cursor, design px
---@param cy number
---@return ContextMenuFieldTarget|nil menu  `target`, now also the open menu; nil when it has nothing to offer
function ContextMenuController.open_field(target, cx, cy)
	target.scope = "field"
	target.items = ContextMenuRegistry.field_items(target)
	if #target.items == 0 then
		return nil
	end
	target.x, target.y = card_origin(cx, cy, target.items)
	return target
end

---@param profiles ProfileEntry[]
---@param active string?
---@param x number
---@param y number
---@return table menu
function ContextMenuController.open_profiles(profiles, active, x, y)
	local class_text = {}
	local options = Visibility.class_options()
	for i = 1, #options do
		class_text[options[i].value] = options[i].text
	end
	local items = ContextMenuRegistry.profile_items(profiles, active, class_text)
	local menu_x, menu_y = card_origin(x, y, items)
	return { scope = "profiles", items = items, x = menu_x, y = menu_y }
end

---@param d Draw
---@param tree BlocksTree
---@param selection SelectionState
---@param cx number  the cursor, design px
---@param cy number
---@return table|nil menu
function ContextMenuController.open(d, tree, selection, cx, cy)
	local screen_w, screen_h = HudScale.screen()
	local dcx, dcy = screen_w * 0.5, screen_h * 0.5

	local hud_scale = HudScale.pct()
	local ccx = to_canvas(cx, dcx, hud_scale)
	local ccy = to_canvas(cy, dcy, hud_scale)

	local target = target_at(d, tree, selection)
	if not target then
		return nil
	end

	if in_block_multi(selection, target) then
		target.scope = "blocks"
	end

	if target.scope == "canvas" or target.scope == "guide" then
	elseif target.scope == "blocks" then

		target.members = Selection.members(selection)
	elseif target.scope == "trash" or target.scope == "delnode" or target.scope == "bin" then

	elseif target.scope == "folder" then
		Selection.select_folder(selection, target.folder)
	elseif target.scope == "node" then

		if not (selection.multi.extra and Selection.contains(selection, target.bi, target.ni)) then
			Selection.set(selection, target.bi, target.ni)
		end
		Selection.enter_edit(selection, target.bi)
		target.grouping = grouping_for(selection, target)
		if selection.multi.extra then
			target.members = Selection.members(selection)
		end
	elseif target.in_panel then

		selection.edit_block = nil
		Selection.set(selection, target.bi, nil)
	else

		if selection.edit_block ~= target.bi then
			selection.edit_block = nil
		end
		Selection.set(selection, target.bi, nil)
	end

	local vis_mode, vis_on, vis_dynamic, items = items_for(target)
	local menu_x, menu_y = card_origin(cx, cy, items)

	return {
		x = menu_x,
		y = menu_y,

		place_x = (not target.in_panel) and (ccx - dcx) or nil,
		place_y = (not target.in_panel) and (ccy - dcy) or nil,

		guide_x = cx / screen_w,
		guide_y = cy / screen_h,
		guide_axis = target.axis,
		guide_id = target.id,
		scope = target.scope,
		folder = target.folder,
		bi = target.bi,
		ni = target.ni,
		di = target.di,
		in_panel = target.in_panel,
		grouping = target.grouping,
		members = target.members,

		scripts = target.scripts,
		vis_mode = vis_mode,
		vis_on = vis_on,
		vis_dynamic = vis_dynamic,
		items = items,
	}
end

---@param d Draw
---@param ctx ContextMenuCtx
---@param z number
function ContextMenuController.draw_popup(d, ctx, z)
	local state = ctx.state
	if not state then
		return
	end
	ContextMenu.draw(d, state, z, ctx)
end

mod.hud_studio_context_menu_controller = ContextMenuController

return ContextMenuController
