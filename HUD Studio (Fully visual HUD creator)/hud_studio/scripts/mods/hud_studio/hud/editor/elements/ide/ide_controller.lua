---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_controller then
	return mod.hud_studio_ide_controller
end

local IdeLayout = mod:core(mod.hud_studio_ide_layout_component, "hud/editor/elements/ide/ide_layout")
local IdePanel = mod:core(mod.hud_studio_ide_panel_component, "hud/editor/elements/ide/ide_panel")
local FuncDesc = mod:core(mod.hud_studio_ide_func_desc_component, "hud/editor/elements/ide/ide_func_desc")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local IdeSidebar = mod:core(mod.hud_studio_ide_sidebar_component, "hud/editor/elements/ide/ide_sidebar")
local IdeTabs = mod:core(mod.hud_studio_ide_tabs_component, "hud/editor/elements/ide/ide_tabs")
local ScriptTabs = mod:core(mod.hud_studio_ide_script_tabs_component, "hud/editor/elements/ide/ide_script_tabs")
local ScriptTabsController =
	mod:core(mod.hud_studio_ide_script_tabs_controller, "hud/editor/elements/ide/ide_script_tabs_controller")
local IdeAutocompletePopup =
	mod:core(mod.hud_studio_ide_autocomplete_popup_component, "hud/editor/elements/ide/ide_autocomplete_popup")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")
local IdeFunction = mod:core(mod.hud_studio_ide_function_component, "hud/editor/elements/ide/ide_function")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")

---@class IdeTarget
---@field block Block?            the anchor block (stamped by open_target)
---@field node Node?              ...and node, for a node-scoped target
---@field empty boolean?          open on no script (IdeController.EMPTY)
---@field field string?           a node value field's binding
---@field style boolean?          the node's whole-node style patch
---@field block_visible boolean?  the block's visibility record
---@field block_script boolean?   the block script
---@field block_scale boolean?    the block's zoom binding
---@field block_shift boolean?    the block's offset-delta binding
---@field block_opacity boolean?  the block's opacity binding
---@field threshold_slot string?  "current" | "max": a threshold sub-binding
---@field condition_slot string?  "<row>.<slot>": one rule operand
---@field block_conditions boolean? the block's rule list (off block.visible)
---@field block_event integer?    the block's event at this index: its trigger
---@field block_variable string?  the block's variable with this id: its value binding
---@field variable_case integer?  ...that variable's case at this index

---@class IdeCtx
---@field ide IdeTarget?        the open target
---@field lay IdeLayoutRects?   this frame's geometry
---@field panel table           the floating panel box { id, title, x, y, w }
---@field sel_block integer?    the selected block index
---@field sel_node integer?     ...and node index
---@field ui_renderer table?    nil on a rendererless layout pass
---@field frame integer?        the editor's frame counter (memoises ScriptList.collect)
---@field press_textbox fun(ctrl: table, box: table, cx: number, cy: number, is_numeric: boolean)
---@field close fun()           the header's close button
---@field scripts_view ScrollView  the script index's row window
---@field complete IdeCompleteState  the suggestion list under the body's caret
---@field on_pick_script fun(row: table)  a script-index row was pressed
---@field on_pin_script fun(row: table)   ...double-clicked
---@field on_pick_hit fun(hit: IdeScriptSearchHit|IdeScriptSearchGroup)  a script-search line or heading was pressed
---@field on_script_tab fun(tab: IdeScriptTab, action: IdeScriptTabAction)
---@field on_add_function fun(owner: string)       a workspace heading's "+": the Add Function dialog
---@field on_edit_signature fun(target: IdeTarget)  a function's generated header was pressed

---@class IdeController
local IdeController = {}

---@type IdeTarget
IdeController.EMPTY = { empty = true }

---@param ctx IdeCtx
---@return Node|nil node, Block|nil block
local function selected(ctx)
	local block = ctx.sel_block and Session.block_at(ctx.sel_block)
	local node = block and ctx.sel_node and block.nodes[ctx.sel_node]
	return node, block
end

---@param ide IdeTarget  a function target
---@param field "setup"|"body"
---@return table
local function function_ctrl(ide, field)
	return Control.text({
		multiline = true,
		code = true,
		token = "ide:function:" .. ide.function_owner .. ":" .. ide.workspace_function .. ":" .. field,
		owner = false,
		get = function()
			local rec = IdeTarget.record(ide)
			return rec and rec[field] or ""
		end,
		set = function(v)
			local rec = IdeTarget.record(ide)
			if not rec or v == rec[field] then
				return
			end
			ScriptTabsController.edited(ide)
			local ok, reason = IdeFunction.write(ide, { [field] = v })
			if not ok then
				mod:notify("workspace.%s not saved: %s", ide.workspace_function, tostring(reason))
			end
		end,
	})
end

---@param ctx IdeCtx
---@return table|nil
function IdeController.setup_ctrl(ctx)
	local ide = ctx.ide
	if not (ide and ide.workspace_function and IdeTarget.record(ide)) then
		return nil
	end
	return function_ctrl(ide, "setup")
end

---@param ctx IdeCtx
---@return table|nil
function IdeController.body_ctrl(ctx)
	local ide = ctx.ide
	local rec = IdeTarget.record(ide)
	if not rec then
		return nil
	end
	if ide.workspace_function then
		return function_ctrl(ide, "body")
	end

	local desc = IdeTarget.describe(ide)
	local slot = desc.block_level and ("block_" .. desc.carrier) or desc.carrier
	if ide.block_event then
		slot = slot .. ide.block_event
	end
	if ide.block_variable then
		slot = slot .. ide.block_variable
	end
	if ide.variable_case then
		slot = slot .. "/case" .. ide.variable_case
	end
	if ide.threshold_slot then
		slot = slot .. "/" .. ide.threshold_slot
	end
	if ide.condition_slot then
		slot = slot .. "/" .. ide.condition_slot
	end
	local node, block = IdeTarget.anchor(ide)
	local block_index = block and Session.index_of(block)
	local node_index = node and select(2, Session.node_index(block, node))
	local token = "ide:" .. tostring(block_index) .. ":" .. tostring(node_index) .. ":" .. slot
	return Control.text({
		multiline = true,
		code = true,
		token = token,

		owner = block,
		rebinds = true, 
		get = function()
			return rec.body or ""
		end,
		set = function(v)
			if v == (rec.body or "") then
				return
			end
			rec.body = (v ~= "" and v) or nil

			ScriptTabsController.edited(ide)

			if ide.style or ide.block_visible or ide.block_scale or ide.block_shift or ide.block_opacity then
				rec.kind = "code"
			end

		end,
	})
end

---@param ctx IdeCtx
---@return IdeLayoutRects|nil
function IdeController.layout(ctx)
	return IdeLayout.layout(ctx, IdeController.body_ctrl(ctx), IdeController.setup_ctrl(ctx))
end

---@param ctx IdeCtx
---@return IdeCompleteModel
local function complete_model(ctx)
	local ide, lay = ctx.ide, ctx.lay
	local node, block = IdeTarget.anchor(ide)
	local own_record = IdeTarget.record(ide)
	local block_index = block and Session.index_of(block)
	local state_peers, block_state_peers = {}, {}

	local rows = block and ScriptList.collect(ctx.frame) or {}
	for i = 1, #rows do
		local row = rows[i]
		if row.kind == "script" and row.bi == block_index then

			local target = { block = block, node = row.ni and block.nodes[row.ni] or nil }
			for key, value in pairs(row.target) do
				target[key] = value
			end
			local record = IdeTarget.record(target)
			local body = record and record ~= own_record and record.body
			if body and row.target.block_script then
				block_state_peers[#block_state_peers + 1] = { text = body, head = "state" }
			elseif body then
				block_state_peers[#block_state_peers + 1] = { text = body, head = "block.state" }
				if ide.block_script then
					state_peers[#state_peers + 1] = { text = body, head = "block.state" }
				elseif node and target.node == node then
					state_peers[#state_peers + 1] = { text = body, head = "state" }
				end
			end
		end
	end

	local vars = {}
	local variables = block and block.variables or {}
	for i = 1, #variables do
		vars[i] = { id = variables[i].id, type = variables[i].type, label = variables[i].label }
	end

	local setup_ctrl = IdeController.setup_ctrl(ctx)
	local prelude = setup_ctrl and not TextEdit.is_focused(setup_ctrl.token) and own_record.setup or nil

	return {
		prelude = prelude,
		scope = lay and lay.scope,
		rv = lay and lay.rv,
		node_type = lay and lay.node_type,
		functions = lay and lay.functions,
		vars = vars,
		peers = { state = state_peers, ["block.state"] = block_state_peers },
	}
end

---@type IdePanelCtx
local PANEL_CTX = {}
---@type IdeTabsCtx
local TABS_CTX = {}

---@param d Draw
---@param ctx IdeCtx
---@param lay IdeLayoutRects|nil
---@param dragging boolean  lights the title bar
---@param z number
function IdeController.draw(d, ctx, lay, dragging, z)
	if not lay then
		return
	end

	local ctrl = IdeController.body_ctrl(ctx)
	local focused = ctrl ~= nil and TextEdit.is_focused(ctrl.token)
	local setup_ctrl = IdeController.setup_ctrl(ctx)
	local setup_focused = setup_ctrl ~= nil and TextEdit.is_focused(setup_ctrl.token)

	local panel_ctx = PANEL_CTX
	panel_ctx.ctrl = ctrl
	panel_ctx.focused = focused
	panel_ctx.setup_ctrl = setup_ctrl
	panel_ctx.setup_focused = setup_focused
	panel_ctx.on_close_panel = ctx.close
	local body_pressed, scaffold_pressed, setup_pressed, header_pressed =
		IdePanel.draw(d, ctx.panel, z, lay, dragging, panel_ctx)
	if body_pressed then

		if scaffold_pressed then
			TextEdit.commit()
		end
		ctx.press_textbox(ctrl, lay.body, d.cx, d.cy, false)
	elseif setup_pressed then
		ctx.press_textbox(setup_ctrl, lay.setup.body, d.cx, d.cy, false)
	elseif header_pressed then
		TextEdit.commit()
		ctx.on_edit_signature(ctx.ide)
	end

	local picked, picked_twice, add_owner, hit = IdeSidebar.draw(d, lay.scripts, z + 2, ctx.press_textbox)
	if picked_twice then
		ctx.on_pin_script(picked)
	elseif picked then
		ctx.on_pick_script(picked)
	elseif add_owner then
		ctx.on_add_function(add_owner)
	elseif hit then
		ctx.on_pick_hit(hit)
	end

	if lay.empty then
		return
	end

	local tab, tab_action = ScriptTabs.draw(d, lay.script_tabs, z + 2)
	if tab then
		ctx.on_script_tab(tab, tab_action)
	end

	local tabs_ctx = TABS_CTX
	tabs_ctx.on_pick_script = ctx.on_pick_script
	tabs_ctx.press_textbox = ctx.press_textbox
	IdeTabs.draw(d, lay.tabs, z + 2, tabs_ctx)

	if lay.desc then
		FuncDesc.draw(d, lay.desc, z + 2, lay.window)
	end

	if setup_focused then
		IdeAutocompletePopup.draw(d, ctx.complete, lay.setup.body, setup_ctrl.token, complete_model, ctx)
	else
		IdeAutocompletePopup.draw(d, ctx.complete, lay.body, focused and ctrl.token or nil, complete_model, ctx)
	end
end

---@param ctx IdeCtx
---@param ctrl table  the button / menu control that asked for the editor (its ide_* fields)
---@return IdeTarget?  nil on a mod block
function IdeController.open(ctx, ctrl)

	local _, sel_block = selected(ctx)
	if Session.is_mod_block(sel_block) then
		return nil
	end

	local target
	if ctrl.ide_block_visible then
		local block = ctx.sel_block and Session.block_at(ctx.sel_block)
		if block then

			local rec = block.visible or {}
			rec.kind = "code"
			rec.body = rec.body or ""
			block.visible = rec
		end
		target = { block_visible = true }
	elseif ctrl.ide_block_script then
		local block = ctx.sel_block and Session.block_at(ctx.sel_block)
		if block then

			local rec = block.script or {}
			rec.body = rec.body or ""
			block.script = rec
		end
		target = { block_script = true }
	elseif ctrl.ide_block_scale then
		local block = ctx.sel_block and Session.block_at(ctx.sel_block)
		if block then

			local rec = block.scale or {}
			rec.kind = "code"
			rec.body = rec.body or ""
			block.scale = rec
		end
		target = { block_scale = true }
	elseif ctrl.ide_block_shift then
		local block = ctx.sel_block and Session.block_at(ctx.sel_block)
		if block then

			local rec = block.shift or {}
			rec.kind = "code"
			rec.body = rec.body or ""
			block.shift = rec
		end
		target = { block_shift = true }
	elseif ctrl.ide_block_opacity and not ctrl.ide_condition_slot and not ctrl.ide_threshold_slot then
		local block = ctx.sel_block and Session.block_at(ctx.sel_block)
		if block then

			local rec = block.opacity or {}
			rec.kind = "code"
			rec.body = rec.body or ""
			block.opacity = rec
		end
		target = { block_opacity = true }
	elseif ctrl.ide_style then
		local node = selected(ctx)
		if node then
			node.callbacks = node.callbacks or {}
			local s = node.callbacks.style or {}

			s.kind = "code"
			s.body = s.body or ""
			node.callbacks.style = s
		end
		target = { style = true }
	else

		target = {
			field = ctrl.ide_field,
			threshold_slot = ctrl.ide_threshold_slot,
			condition_slot = ctrl.ide_condition_slot,
			block_conditions = ctrl.ide_block_conditions,
			block_opacity = ctrl.ide_block_opacity,
			block_event = ctrl.ide_block_event,

			block_variable = ctrl.ide_block_variable and ctrl.ide_block_variable() or nil,
			variable_case = ctrl.ide_variable_case,
		}
	end

	return IdeController.open_target(ctx, target)
end

---@param ctx IdeCtx
---@param target IdeTarget
---@return IdeTarget?  nil on a mod block
function IdeController.open_target(ctx, target)

	if target.workspace_function then
		ctx.ide = target
		ScriptTabsController.opened(target)
		ScriptList.reveal_open(ctx.scripts_view)
		return target
	end
	local node, block = selected(ctx)

	if Session.is_mod_block(block) then
		return nil
	end
	target.block = block

	local block_scoped = target.block_visible
		or target.block_script
		or target.block_scale
		or target.block_shift
		or target.block_opacity
		or target.block_conditions
		or target.block_event
		or target.block_variable
	target.node = (not block_scoped) and node or nil

	ctx.ide = target
	ScriptTabsController.opened(target)
	ScriptList.reveal_open(ctx.scripts_view)
	return target
end

---@param ctx IdeCtx
---@param mode "explorer"|"search"
function IdeController.show_sidebar(ctx, mode)
	IdeSidebar.show(ctx.scripts_view, mode)
end

---@param ctx IdeCtx
---@param d Draw
---@return boolean moved
function IdeController.handle_scroll(ctx, d)
	local lay = ctx.lay
	local tab_table = lay and lay.tabs and lay.tabs.table
	local scripts_moved = IdeSidebar.wheel(d, lay and lay.scripts)
	local table_moved = tab_table ~= nil and Scroll.wheel(d, tab_table.model.view, tab_table.max_scroll, 3)
	local code_moved = lay ~= nil and lay.view ~= nil and Scroll.wheel(d, lay.view, lay.max_scroll, 3)
	if code_moved then
		ScriptTabsController.scrolled()
		ctx.complete.result, ctx.complete.hint = nil, nil
	end
	return scripts_moved or table_moved or code_moved
end

mod.hud_studio_ide_controller = IdeController

return IdeController
