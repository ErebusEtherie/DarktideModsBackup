---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_controller then
	return mod.hud_studio_ide_controller
end

local CodeEditor = mod:core(mod.editor_code_editor, "hud/editor/editors/code_editor/code_editor")

local TextField = mod:core(mod.hud_studio_text_field, "hud/editor/editors/text_field")

local Session = mod:core(mod.hud_studio_session, "document/session")

local PanelHeader = mod:core(mod.panel_header_component, "hud/editor/elements/panel/panel_header")

local DocsTree = mod:core(mod.ide_docs_tree_component, "hud/editor/elements/ide/ide_docs_tree")

local Clipboard = mod:core(mod.hud_studio_clipboard, "engine/clipboard")
local Geometry = mod:core(mod.editor_geometry, "hud/editor/layout/geometry")

local ScriptList = mod:core(mod.ide_script_list_component, "hud/editor/elements/ide/ide_script_list")

local in_rect = Geometry.in_rect

---@class IdeTarget
---@field block Block?            the block this target is anchored to (stamped by open_target)
---@field node Node?              ...and the node, for a node-scoped target. Both are the OBJECTS,

---@field field string?           a value field's code binding (the common case)
---@field style boolean?          the selected node's whole-node style patch
---@field block_visible boolean?  the selected block's own visibility record
---@field block_script boolean?   the selected block's block script
---@field block_scale boolean?    the selected block's own zoom binding
---@field block_shift boolean?    the selected block's own offset-delta binding
---@field block_opacity boolean?  the selected block's own opacity binding
---@field threshold_slot string?  "current" | "max" -- the field's threshold sub-binding
---@field condition_slot string?  "<row>.<slot>" -- one rule operand on the conditions payload
---@field block_conditions boolean? the rule list hangs off block.visible, not a node field

---@class IdeHover
---@field close boolean?  the title bar's close (x) button

---@class IdeCtx
---@field ide IdeTarget?        the open target, nil when the editor is shut
---@field lay table?            this frame's laid-out geometry (see CodeEditor.layout)
---@field panel table           the floating panel box { id, title, x, y, w }
---@field docs_path string[]    breadcrumb into the field-docs tree (empty == root level)
---@field sel_block integer?    the SELECTED block index -- read only when a target is first built
---@field sel_node integer?     ...and the selected node. The open editor reads its block/node off

---@field ui_renderer table?    nil on a rendererless layout pass (docs / desc are skipped)
---@field commit fun(recompile: boolean)  persist the edited binding, recompiling when asked
---@field baseline string?      the body as it was when this target was opened ("" == no body)
---@field set_baseline fun(text: string|nil)  re-pin the baseline (open, and after a reset)
---@field on_reset fun()        the Reset Changes button's handler
---@field hover IdeHover        reset by interact each pass, read by draw
---@field cx number?            this frame's cursor, for the docs tree's wheel hit-test
---@field cy number?
---@field begin_drag fun(cx: number, cy: number)  arm a title-bar drag from the press position
---@field press_textbox fun(ctrl: table, box: table, cx: number, cy: number, multiline: boolean)
---@field scripts_view table  { scroll } for the script index's row window
---@field jump fun(bi: integer, ni: integer|nil, target: IdeTarget)  re-point the editor at another block's binding

---@class IdeController
local IdeController = {}

local function selected(ctx)
	local block = ctx.sel_block and Session.block_at(ctx.sel_block)
	local node = block and ctx.sel_node and block.nodes[ctx.sel_node]
	return node, block
end

---@param ctx IdeCtx
---@return table|nil
function IdeController.body_ctrl(ctx)
	return CodeEditor.body_ctrl(ctx)
end

---@param ctx IdeCtx
---@return table|nil
function IdeController.layout(ctx)
	return CodeEditor.layout(ctx)
end

---@param ctx IdeCtx
function IdeController.snapshot_baseline(ctx)
	local rec = CodeEditor.record(ctx)
	ctx.set_baseline((rec and rec.body) or "")
end

---@param ctx IdeCtx
---@return boolean restored
function IdeController.reset(ctx)
	local rec = CodeEditor.record(ctx)
	if not rec or not ctx.baseline then
		return false
	end
	local ctrl = CodeEditor.body_ctrl(ctx)
	if ctrl and TextField.is_focused(ctrl.token) then
		TextField.cancel()
	end

	rec.body = (ctx.baseline ~= "" and ctx.baseline) or nil
	ctx.commit(true)
	return true
end

---@param ctx IdeCtx
---@param ctrl table  the button / menu control that asked for the editor (its ide_* fields)
---@return IdeTarget?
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
		}
	end

	return IdeController.open_target(ctx, target)
end

---@param ctx IdeCtx
---@param target IdeTarget
---@return IdeTarget?
function IdeController.open_target(ctx, target)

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
	target.node = (not block_scoped) and node or nil

	local docs_path = ctx.docs_path
	for i = #docs_path, 1, -1 do
		docs_path[i] = nil
	end
	ctx.docs_view.scroll = 0
	ctx.ide = target
	IdeController.snapshot_baseline(ctx)
	return target
end

---@param ctx IdeCtx
---@param cx number
---@param cy number
---@param pressed boolean
---@return boolean consumed
---@return boolean? close_pressed
function IdeController.interact(ctx, cx, cy, pressed)
	local lay = ctx.lay
	if not lay then
		return false
	end
	ctx.hover.close = nil

	if in_rect(cx, cy, PanelHeader.close_rect(ctx.panel)) then
		ctx.hover.close = true
		return true, pressed or nil
	end
	if in_rect(cx, cy, lay.title) then
		if pressed then
			ctx.begin_drag(cx, cy)
		end
		return true
	end

	if lay.scripts then
		local row, handled = ScriptList.hit(lay.scripts, cx, cy)
		if handled then
			if pressed then
				TextField.commit()
				if row then
					ctx.jump(row.bi, row.ni, row.target)
				end
			end
			return true
		end
	end

	if lay.docs then
		local action, handled = DocsTree.hit(lay.docs, cx, cy)
		if handled then
			if pressed then
				local path = ctx.docs_path
				if action and action.search then

					DocsTree.focus_search(ctx.docs_view)
				else
					TextField.commit()
				end
				if action and action.back then
					path[#path] = nil
					ctx.docs_view.scroll = 0
				elseif action and action.descend then
					if #path >= DocsTree.WALK_CAP then
						mod:notify(mod:localize("ide_docs_max_depth_notification", DocsTree.WALK_CAP))
					else
						path[#path + 1] = action.descend

						ctx.docs_view.scroll = 0
					end
				elseif action and action.copy then
					if Clipboard.copy(action.copy) then
						mod.dl.log.notify("Copied %s", action.copy)
					end
				end
			end
			return true
		end
	end
	if in_rect(cx, cy, lay.body) then
		if pressed then
			local ctrl = IdeController.body_ctrl(ctx)
			if ctrl then
				ctx.press_textbox(ctrl, lay.body, cx, cy, false)
			end
		end
		return true
	end
	if in_rect(cx, cy, lay.frame) then

		if pressed then
			TextField.commit()
		end
		return true
	end
	return false
end

---@param ctx IdeCtx
---@param view_input table|nil
function IdeController.handle_scroll(ctx, view_input)
	local lay = ctx.lay

	local view
	local docs = lay and lay.docs
	local scripts = lay and lay.scripts
	if docs and (docs.max_scroll or 0) > 0 and in_rect(ctx.cx, ctx.cy, docs.rows_rect) then
		view = ctx.docs_view
	elseif scripts and (scripts.max_scroll or 0) > 0 and in_rect(ctx.cx, ctx.cy, scripts.rows_rect) then
		view = ctx.scripts_view
	end
	if not view then
		return
	end
	local axis = view_input and view_input:get("scroll_axis")
	local delta = (axis and axis[2] and axis[2] * 3) or 0
	if delta == 0 then
		return
	end
	view.accum = (view.accum or 0) + delta
	while view.accum >= 1 do
		view.scroll = (view.scroll or 0) - 1
		view.accum = view.accum - 1
	end
	while view.accum <= -1 do
		view.scroll = (view.scroll or 0) + 1
		view.accum = view.accum + 1
	end
end

mod.hud_studio_ide_controller = IdeController

return IdeController
