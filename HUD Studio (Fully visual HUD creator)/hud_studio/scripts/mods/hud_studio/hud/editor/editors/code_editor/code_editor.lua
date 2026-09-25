
local mod = get_mod("hud_studio")

if mod.editor_code_editor then
	return mod.editor_code_editor
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Constants = mod:core(mod.editor_constants, "hud/editor/constants")
local Geometry = mod:core(mod.editor_geometry, "hud/editor/layout/geometry")
local TextField = mod:core(mod.hud_studio_text_field, "hud/editor/editors/text_field")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/text_metrics")
local IdePanel = mod:core(mod.ide_panel_component, "hud/editor/elements/ide/ide_panel")
local DocsTree = mod:core(mod.ide_docs_tree_component, "hud/editor/elements/ide/ide_docs_tree")
local FuncDesc = mod:core(mod.ide_func_desc_component, "hud/editor/elements/ide/ide_func_desc")
local ScriptList = mod:core(mod.ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local IdeTarget = mod:core(mod.ide_target_component, "hud/editor/elements/ide/ide_target")

local PANEL = Constants.PANEL
local node_label = Geometry.node_label

local DEFAULT_SCOPE = { "t", "dt", "state", "block" }

local ERROR_LABEL = "ERROR: "
local EDITOR_MIN_ROWS = 6 
local FLUFF_H = 12
local FLUFF_SIG_H = 14 
local HINTS_H = 14
local EDITOR_INDENT = 20

local CodeEditor = {}

local function selected(ctx)
	local ide = ctx.ide
	local block = ide and ide.block
	if block and not Session.index_of(block) then
		return nil, nil
	end
	local node = ide and ide.node
	if node and (not block or select(2, Session.node_index(block, node)) == nil) then
		return nil, nil
	end
	return node, block
end

---@return table|nil
local function condition_record(rec, condition_slot)
	local spec = rec and rec.conditions
	local row_index, slot = tostring(condition_slot):match("^(%d+)%.(%w+)$")
	local row = spec and row_index and spec.rows[tonumber(row_index)]
	return row and row[slot] or nil
end

---@return table|nil
function CodeEditor.record(ctx)
	local ide = ctx.ide
	if not ide then
		return nil
	end

	local rec = CodeEditor.carrier_record(ctx)
	if rec and ide.threshold_slot then
		rec = rec.thresholds and rec.thresholds[ide.threshold_slot]
	end
	if rec and ide.condition_slot then
		rec = condition_record(rec, ide.condition_slot)
	end
	return rec
end

---@return table|nil
function CodeEditor.carrier_record(ctx)
	local ide = ctx.ide
	local desc = IdeTarget.describe(ide)
	if desc.block_level then
		local _, block = selected(ctx)
		return block and block[desc.carrier]
	end
	local node = selected(ctx)
	if not node or not node.callbacks then
		return nil
	end
	if ide.style then
		return node.callbacks.style
	end
	return node.callbacks.value and node.callbacks.value[ide.field]
end

---@return table|nil
function CodeEditor.body_ctrl(ctx)
	local rec = CodeEditor.record(ctx)
	if not rec then
		return nil
	end
	local ide = ctx.ide

	local desc = IdeTarget.describe(ide)
	local slot = desc.block_level and ("block_" .. desc.carrier) or desc.carrier
	if ide.threshold_slot then
		slot = slot .. "/" .. ide.threshold_slot
	end
	if ide.condition_slot then
		slot = slot .. "/" .. ide.condition_slot
	end

	local node, block = selected(ctx)
	local bi = block and Session.index_of(block)
	local ni = node and select(2, Session.node_index(block, node))
	local token = "ide:" .. tostring(bi) .. ":" .. tostring(ni) .. ":" .. slot
	return {
		kind = "text",
		multiline = true,
		token = token,

		owner = block,

		rebinds = true, 
		get = function()
			return rec.body or ""
		end,
		set = function(v)
			rec.body = (v ~= "" and v) or nil

			if ide and (ide.style or ide.block_visible or ide.block_scale or ide.block_shift or ide.block_opacity) then
				rec.kind = "code"
			end
			ctx.commit(true, block)
		end,
	}
end

---@return table<string, argb_table>
function CodeEditor.dirty(ctx)
	if ctx.baseline == nil then
		return false
	end
	local rec = CodeEditor.record(ctx)
	if not rec then
		return false
	end
	local ctrl = CodeEditor.body_ctrl(ctx)
	local live = (ctrl and TextField.is_focused(ctrl.token)) and TextField.text() or (rec.body or "")
	return live ~= ctx.baseline
end

local function strip_error_prefix(error)
	return error:gsub("^.-%[[^%]]+%]:%d+:%s*", "")
end

---@return table|nil
function CodeEditor.layout(ctx)
	local ide = ctx.ide
	if not ide then
		return nil
	end
	local node, block = selected(ctx)

	local desc = IdeTarget.describe(ide)
	local rv, error_key, fn = desc.rv, desc.error_key, desc.fn

	local is_block_script = desc.block_level and desc.carrier == "script"

	local no_node = desc.block_level
	if not node and not no_node then
		return nil
	end
	if no_node and not block then
		return nil
	end

	local node_type = node and NodeTypes.get(node.type)

	local scope
	if no_node then

		scope = Visibility.BLOCK_SCOPE
	elseif node_type and node_type.callbacks then
		if ide.style then
			scope = node_type.callbacks.style and node_type.callbacks.style.scope
		else
			scope = node_type.callbacks.value and node_type.callbacks.value.scope
		end
	end
	scope = scope or DEFAULT_SCOPE

	local p = ctx.panel
	local ui_renderer = ctx.ui_renderer
	local x, y, w = p.x, p.y, p.w
	local pad = PANEL.PAD

	local title = { x = x, y = y, w = w, h = PANEL.TITLE_H }

	x = x + ScriptList.WIDTH
	w = w - ScriptList.WIDTH

	local cy = y + PANEL.TITLE_H + pad

	local docs = ui_renderer
			and DocsTree.prepare(
				{ scope = scope, node_type = node_type, path = ctx.docs_path, view = ctx.docs_view },
				x + pad,
				cy,
				w - pad * 2,
				ui_renderer
			)
		or nil
	if docs then
		cy = cy + docs.h
	end

	local blurb = ui_renderer
			and FuncDesc.prepare(
				{ rv = rv, target = desc, node_type = node_type, reset = CodeEditor.dirty(ctx) },
				x + pad - 2,
				cy,
				w - pad * 2,
				ui_renderer
			)
		or nil

	if blurb then
		cy = cy + blurb.h + 4
	end

	local error_text = block and block.binding_error and block:binding_error(not no_node and node or nil, error_key)
	local err = nil
	if error_text and ui_renderer then

		local content_w = w - pad * 2
		local wrap_w = TextMetrics.wrap_width(ui_renderer, content_w)
		local wrapped = TextField.wrap_text(ERROR_LABEL .. strip_error_prefix(error_text), wrap_w)
		local lines = {}
		for i = 1, #wrapped do
			lines[i] = wrapped[i]
		end
		err = { x = x + pad, y = cy, w = content_w, lines = lines }
		cy = cy + #lines * FLUFF_SIG_H + 4
	end

	local sig = { x = x + pad, y = cy }
	cy = cy + (FLUFF_SIG_H * 2) + 6

	local body_x = x + pad + EDITOR_INDENT
	local body_w = w - pad * 2 - EDITOR_INDENT
	local ctrl = CodeEditor.body_ctrl(ctx)
	local rows = EDITOR_MIN_ROWS
	if ctrl and ui_renderer then
		local rr = TextMetrics.multiline_rows(ui_renderer, ctrl, body_w - 8)
		if #rr > rows then
			rows = #rr
		end
	end
	local body_h = rows * PANEL.MULTILINE_LINE_H + PANEL.MULTILINE_PAD * 2
	local body = { x = body_x, y = cy, w = body_w, h = body_h }
	cy = cy + body_h - 6

	local ret = { x = body_x, y = cy }
	cy = cy + FLUFF_SIG_H + 4

	local end_line = { x = x + pad, y = cy }
	cy = cy + FLUFF_SIG_H + pad

	local combo_hints = { x = x + pad, y = cy }
	cy = cy + HINTS_H + pad

	local end_fluff = { x = x + pad, y = cy }
	cy = cy + FLUFF_H + pad

	local end_warning = { x = x + pad, y = cy }
	cy = cy + FLUFF_H + pad + 2

	local field_label = desc.path

	local title_text
	if no_node then
		title_text = mod:localize("ide_panel_title")
			.. string.format(" - %s > %s", (block and block.name) or "?", field_label)
	else
		title_text = mod:localize("ide_panel_title")
			.. string.format(" - %s > %s > %s", (block and block.name) or "?", node_label(node), field_label)
	end

	local frame_h = cy - y

	local scripts = ScriptList.prepare({
		rows = ScriptList.collect(ctx.frame),
		view = ctx.scripts_view,
		ide = ide,
	}, p.x, y + PANEL.TITLE_H, ScriptList.WIDTH, frame_h - PANEL.TITLE_H)

	return {
		frame = { x = p.x, y = y, w = p.w, h = frame_h },

		content_w = w,
		scripts = scripts,
		title = title,
		title_text = title_text,
		docs = docs,
		desc = blurb,
		error = err,
		sig = sig,
		sig_text = "function " .. fn .. "(" .. table.concat(scope, ", ") .. ")",

		declare_text = is_block_script and mod:localize("ide_block_script_declare") or ("local " .. rv .. " = nil"),
		body = body,
		body_token = ctrl and ctrl.token,
		ret = ret,
		ret_text = is_block_script and mod:localize("ide_block_script_return") or ("return " .. rv),
		end_line = end_line,
		combo_hints = combo_hints,
		end_fluff = end_fluff,
		end_warning = end_warning,
	}
end

function CodeEditor.draw(d, ctx, lay, dragging, z, close_hover)
	if not lay then
		return
	end

	local ctrl = CodeEditor.body_ctrl(ctx)

	IdePanel.draw(d, ctx.panel, z, lay, dragging, {
		title = lay.title_text,
		close_hover = close_hover,
		ctrl = ctrl,
		focused = ctrl ~= nil and TextField.is_focused(ctrl.token),
	})

	ScriptList.draw(d, lay.scripts, z + 2, { cx = d.cx, cy = d.cy })

	if lay.docs then
		DocsTree.draw(d, lay.docs, z + 2, { cx = d.cx, cy = d.cy })
	end

	if lay.desc then
		FuncDesc.draw(d, lay.desc, z + 2, { on_reset = ctx.on_reset })
	end
end

mod.editor_code_editor = CodeEditor

return CodeEditor
