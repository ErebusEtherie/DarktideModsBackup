
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_script_list_component then
	return mod.hud_studio_ide_script_list_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Store = mod:core(mod.hud_studio_store, "document/store")
local ModInfo = mod:core(mod.hud_studio_mod_info, "document/mod_info")
local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")
local IdeFunction = mod:core(mod.hud_studio_ide_function_component, "hud/editor/elements/ide/ide_function")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")

local Clipboard = mod.dl.clipboard

local ScriptList = {}

local WIDTH = 240

local HEADER_H = 26 
local HEADER_TEXT_X = 8
local HEADER_LABEL = mod:localize("ide_explorer_header")
local HEAD_FONT_SIZE = 10

local MINE_LABEL = mod:localize("ide_workspace_mine")
local NO_SCRIPTS_LABEL = mod:localize("ide_workspace_no_scripts")
local MINE_KEY = "" 
local COLLAPSED_SETTING = "ide_scripts_collapsed" 
local ROW_H = 19 
local FONT_SIZE = 11
local PAD = 6
local ICON_W = 16 
local ICON_GAP = 3 
local BLOCK_INDENT = 6
local CHILD_INDENT = 28 
local FIELD_INDENT = CHILD_INDENT + ICON_W + ICON_GAP

local INDENT = { [0] = BLOCK_INDENT, CHILD_INDENT, FIELD_INDENT }

local SPINE_X = { BLOCK_INDENT + ICON_W / 2, CHILD_INDENT + ICON_W / 2 }
local TICK_GAP = 3 
local SCROLLBAR_W = 5

ScriptList.WIDTH = WIDTH
ScriptList.HEADER_H = HEADER_H

local COLOR = {
	BLOCK = { 255, 171, 178, 191 },
	BG = { 255, 33, 37, 43 },
	NODE = { 255, 171, 178, 191 },
	SCRIPT = { 200, 255, 255, 255 },
	ACTIVE_BG = { 255, 50, 56, 66 },
	HOVER_BG = { 255, 44, 49, 58 },
	SCROLL_THUMB = { 150, 59, 65, 74 },
	SCROLL_TRACK = { 0, 49, 55, 64 },
	ERROR = { 255, 220, 105, 105 }, 
	TREE_LINE = { 255, 44, 48, 54 },
	WORKSPACE_BG = { 255, 40, 44, 52 },
	NO_SCRIPTS = { 140, 255, 255, 255 },
}

local BLOCK_ICON = EditorIcons.draw_add_block_icon_simple

local NODE_ICONS = {
	rect = EditorIcons.draw_add_rect_node_icon_simple,
	text = EditorIcons.draw_add_text_node_icon_simple,
	progress_bar = EditorIcons.draw_add_progress_bar_node_icon_simple,
}

---@param row table  a ScriptList.collect() row
---@return function|nil
function ScriptList.icon(row)
	return (row.kind == "block" and BLOCK_ICON) or (row.kind == "node" and NODE_ICONS[row.node_type]) or nil
end

local function deepen(target, key, value)
	local out = {}
	for k, v in pairs(target) do
		out[k] = v
	end
	out[key] = value
	return out
end

local function emit(out, rec, target, bi, ni, cond_target)
	if not rec then
		return
	end
	if rec.kind == "code" then

		local desc = IdeTarget.describe(target)
		out[#out + 1] =
			{ kind = "script", label = desc.path, error_key = desc.error_key, target = target, bi = bi, ni = ni, rec = rec }
	elseif rec.kind == "thresholds" and rec.thresholds then
		for _, slot in ipairs({ "current", "max" }) do
			emit(out, rec.thresholds[slot], deepen(target, "threshold_slot", slot), bi, ni)
		end
	elseif (rec.kind == "conditions" or rec.kind == "sound") and rec.conditions and rec.conditions.rows then
		local base = cond_target or target
		local rows = rec.conditions.rows
		for i = 1, #rows do
			for _, slot in ipairs({ "lhs", "rhs", "rhs2" }) do
				emit(out, rows[i][slot], deepen(base, "condition_slot", i .. "." .. slot), bi, ni)
			end
		end
	end
end

---@return string?
local function row_error(block, row)
	if not (block and block.binding_error) then
		return nil
	end
	local node = row.ni and block.nodes and block.nodes[row.ni] or nil
	return block:binding_error(node, row.error_key)
end

---@return string?
local function mark_errors(block, rows)
	local first
	for i = 1, #rows do
		rows[i].error = row_error(block, rows[i])
		first = first or rows[i].error
	end
	return first
end

local function block_rows(out, block, bi)

	if block.script then
		out[#out + 1] = {
			kind = "script",
			label = mod:localize("ide_block_script"),
			error_key = "script",
			target = { block_script = true },
			bi = bi,
			rec = block.script,
		}
	end
	emit(out, block.visible, { block_visible = true }, bi, nil, { block_conditions = true })
	emit(out, block.scale, { block_scale = true }, bi, nil)
	emit(out, block.shift, { block_shift = true }, bi, nil)
	emit(out, block.opacity, { block_opacity = true }, bi, nil)
	local events = block.events
	for i = 1, #(events or {}) do
		emit(out, events[i].when, { block_event = i }, bi, nil)
	end
	local variables = block.variables
	for i = 1, #(variables or {}) do
		local binding = variables[i].binding
		emit(out, binding, { block_variable = variables[i].id }, bi, nil)

		local cases = binding.kind == "cases" and binding.cases
		for c = 1, #(cases or {}) do
			emit(
				out,
				{ kind = "conditions", conditions = cases[c].conditions },
				{ block_variable = variables[i].id, variable_case = c },
				bi,
				nil
			)
		end
	end
end

---@param block BlockData
---@param bi integer
---@return table[] block_scripts, table[] node_groups
function ScriptList.block_scripts(block, bi)
	local block_scripts = {}
	block_rows(block_scripts, block, bi)

	local node_groups = {}
	local nodes = block.nodes or {}

	for ni = #nodes, 1, -1 do
		local node = nodes[ni]
		local callbacks = node.callbacks
		local found = {}
		if callbacks then
			emit(found, callbacks.style, { style = true }, bi, ni)
			if callbacks.value then

				local fields = {}
				for field in pairs(callbacks.value) do

					if field ~= "offset" then
						fields[#fields + 1] = field
					end
				end
				table.sort(fields)
				for i = 1, #fields do
					local field = fields[i]
					emit(found, callbacks.value[field], { field = field }, bi, ni)
				end
			end
		end
		if #found > 0 then
			node_groups[#node_groups + 1] = { node = node, ni = ni, scripts = found }
		end
	end
	return block_scripts, node_groups
end

---@param node NodeData
---@return string
function ScriptList.node_label(node)
	return Geometry.node_label(node)
end

local _rows_frame = nil
local _rows_cache = nil

---@param frame integer?  the editor's frame counter (HudEditor._frame); nil walks every call
---@return table[] rows
function ScriptList.collect(frame)
	if frame and _rows_frame == frame then
		return _rows_cache
	end
	local rows = ScriptList._walk()
	if frame then
		_rows_frame = frame
		_rows_cache = rows
	end
	return rows
end

---@param key string
---@param workspace string?  the mod workspace id; nil is My Workspace
---@return table
local function new_bucket(key, workspace)
	return {
		head = {
			kind = "workspace",
			key = key,
			label = workspace and (ModInfo.read(workspace).name or workspace) or MINE_LABEL,
		},
		scripts = 0,
	}
end

---@return table[] rows
function ScriptList._walk()

	local buckets, by_key = {}, {}
	local blocks = Session.blocks()
	for bi = 1, #blocks do
		local block = blocks[bi]

		if Session.is_trashed(block) then
			goto continue
		end

		if Session.is_mod_block(block) then
			goto continue
		end

		local block_scripts, node_groups = ScriptList.block_scripts(block, bi)

		if #block_scripts > 0 or #node_groups > 0 then

			local workspace = Store.workspace_id(block.export_mod)
			local key = workspace or MINE_KEY
			local rows = by_key[key]
			if not rows then
				rows = new_bucket(key, workspace)
				by_key[key] = rows
				table.insert(buckets, workspace and #buckets + 1 or 1, rows)
			end
			rows.scripts = rows.scripts + #block_scripts
			for g = 1, #node_groups do
				rows.scripts = rows.scripts + #node_groups[g].scripts
			end

			local block_head = { kind = "block", label = block.name or "?", bi = bi }
			rows[#rows + 1] = block_head
			block_head.error = mark_errors(block, block_scripts)

			local last_child
			for i = 1, #block_scripts do
				rows[#rows + 1] = block_scripts[i]
				last_child = block_scripts[i]
			end
			for g = 1, #node_groups do
				local group = node_groups[g]
				local node_error = mark_errors(block, group.scripts)
				block_head.error = block_head.error or node_error
				last_child = {
					kind = "node",
					label = ScriptList.node_label(group.node),
					node_type = group.node.type,
					bi = bi,
					ni = group.ni,
					error = node_error,
				}
				rows[#rows + 1] = last_child
				for i = 1, #group.scripts do
					local script = group.scripts[i]
					script.last = i == #group.scripts
					script.spine = g < #node_groups
					rows[#rows + 1] = script
				end
			end
			last_child.last = true
		end

		::continue::
	end

	if not by_key[MINE_KEY] then
		buckets[#buckets + 1] = new_bucket(MINE_KEY, nil)
	end
	local workspaces = Store.list_workspaces()
	for i = 1, #workspaces do
		local id = workspaces[i].id
		if not by_key[id] then
			by_key[id] = true
			buckets[#buckets + 1] = new_bucket(id, id)
		end
	end

	for b = 1, #buckets do
		local bucket = buckets[b]
		local key = bucket.head.key
		local functions = Store.list_functions(key ~= MINE_KEY and key or nil)
		for m = #functions, 1, -1 do
			local record = functions[m]
			local target = { workspace_function = record.name, function_owner = key }
			table.insert(bucket, 1, {
				kind = "script",
				workspace_function = true,
				label = "workspace." .. record.name,
				target = target,
				error = (IdeFunction.problem(target, record)),
			})
		end
		bucket.scripts = bucket.scripts + #functions
	end

	for b = 1, #buckets do
		buckets[b].order = b
	end
	table.sort(buckets, function(a, b)
		if a.scripts ~= b.scripts then
			return a.scripts > b.scripts
		end
		return a.order < b.order
	end)

	local rows = {}
	for b = 1, #buckets do
		local bucket = buckets[b]
		local head = bucket.head
		rows[#rows + 1] = head
		if #bucket == 0 then
			rows[#rows + 1] = { kind = "no_scripts", label = NO_SCRIPTS_LABEL, head = head }
		end
		for i = 1, #bucket do
			local row = bucket[i]
			row.head = head
			head.error = head.error or row.error
			rows[#rows + 1] = row
		end
	end
	return rows
end

local _collapsed = mod:get(COLLAPSED_SETTING) or {}

local _shown_from, _shown = nil, nil

---@param all table[]  a ScriptList.collect() result
---@return table[]
local function shown(all)
	if all == _shown_from then
		return _shown
	end
	local out = {}
	for i = 1, #all do
		local row = all[i]
		if row.kind == "workspace" or not _collapsed[row.head.key] then
			out[#out + 1] = row
		end
	end
	_shown_from, _shown = all, out
	return out
end

---@param key string  a workspace heading's `key`
local function toggle_workspace(key)
	_collapsed[key] = not _collapsed[key] or nil
	_shown_from = nil
	mod:set(COLLAPSED_SETTING, _collapsed)
end

---@param rows table[]   a ScriptList.collect() result
---@return boolean
function ScriptList.any_error(rows)
	for i = 1, #rows do
		if (rows[i].kind == "block" or rows[i].workspace_function) and rows[i].error then
			return true
		end
	end
	return false
end

local ANCHOR = { block = true, node = true }

---@param row table
---@param ide IdeTarget|nil
---@return boolean
local function is_active(row, ide)
	if not ide or row.kind ~= "script" then
		return false
	end
	local block = Session.block_at(row.bi)
	if ide.block ~= block then
		return false
	end
	local node = row.ni and block and block.nodes and block.nodes[row.ni] or nil
	if ide.node ~= node then
		return false
	end
	for k, v in pairs(row.target) do
		if ide[k] ~= v then
			return false
		end
	end
	for k, v in pairs(ide) do
		if not ANCHOR[k] and row.target[k] ~= v then
			return false
		end
	end
	return true
end

---@param model table  { rows, view, ide }
---@param x number
---@param y number
---@param w number
---@param h number      the column's height (the panel frame below the title bar)
---@return table
function ScriptList.prepare(model, x, y, w, h)
	local all = shown(model.rows)
	local rows_top = y + HEADER_H
	local room = h - (rows_top - y) - PAD
	local visible = math.floor(room / ROW_H)
	if visible < 1 then
		visible = 1
	end

	local view = model.view or {}
	local max_scroll = Scroll.max(#all, visible)

	if model.ide ~= view.shown_ide then
		view.shown_ide = model.ide
		local active_index
		for i = 1, #all do
			if is_active(all[i], model.ide) then
				active_index = i
				break
			end
		end
		if active_index then

			Scroll.reveal(view, active_index - 2, active_index, visible, max_scroll)
		end
	end

	local scroll = Scroll.clamp(view, max_scroll)

	local last = #all
	if last > scroll + visible then
		last = scroll + visible
	end

	local rows = {}
	local cursor_y = rows_top
	for i = scroll + 1, last do
		local row = all[i]

		if i == scroll + 1 and row.kind ~= "workspace" then
			row = row.head
		end

		local depth = ((row.kind == "block" or row.kind == "workspace" or row.kind == "no_scripts" or row.workspace_function) and 0)
			or ((row.kind == "node" or not row.ni) and 1)
			or 2
		local text_indent = INDENT[depth] + ((row.kind ~= "script" or row.workspace_function) and ICON_W + ICON_GAP or 0)

		rows[#rows + 1] = {
			row = row,
			rect = { x = x, y = cursor_y, w = w, h = ROW_H },
			depth = depth,
			indent_x = x + INDENT[depth],
			text_x = x + text_indent,

			text_w = w - text_indent - PAD - (max_scroll > 0 and SCROLLBAR_W + 1 or 0)
				- (row.kind == "workspace" and ICON_W or 0),
			active = is_active(row, model.ide),
		}
		cursor_y = cursor_y + ROW_H
	end

	return {
		x = x,
		y = y,
		w = w,
		h = h,
		rows = rows,
		rows_rect = { x = x, y = rows_top, w = w, h = visible * ROW_H },
		empty = #all == 0,
		scroll = scroll,
		max_scroll = max_scroll,
		view = view,
	}
end

local ROW_IDS, ADD_IDS = {}, {}
local function row_id(i)
	local id = ROW_IDS[i]
	if not id then
		id = "ide_script/" .. i
		ROW_IDS[i] = id
	end
	return id
end

local function add_id(i)
	local id = ADD_IDS[i]
	if not id then
		id = "ide_script_add/" .. i
		ADD_IDS[i] = id
	end
	return id
end

local ADD_TOOLTIP = { id = "ide_function_add" }

local _fitted = {}
local function fit(ui_renderer, label, max_w, size)
	local key = size * 4096 + max_w
	local by_label = _fitted[key]
	if not by_label then
		by_label = {}
		_fitted[key] = by_label
	end
	local text = by_label[label]
	if not text then
		text = TextMetrics.ellipsize(ui_renderer, label, max_w, size)
		by_label[label] = text
	end
	return text
end
ScriptList.fit = fit

local function tree_lines(d, entry, z)
	local depth = entry.depth
	if depth == 0 then
		return
	end
	local row, r = entry.row, entry.rect
	local mid = r.y + math.floor(r.h / 2)
	if depth == 2 and row.spine then
		d:rect(r.x + SPINE_X[1], r.y, z, 1, r.h, COLOR.TREE_LINE)
	end
	local spine_x = r.x + SPINE_X[depth]
	d:rect(spine_x, r.y, z, 1, row.last and (mid - r.y) or r.h, COLOR.TREE_LINE)

	local tick_x = spine_x + (row.last and 0 or 1)
	d:rect(tick_x, mid, z, entry.indent_x - TICK_GAP - tick_x, 1, COLOR.TREE_LINE)
end

local DOUBLE_CLICK_S = 0.35
local _last_row, _last_t = nil, 0

---@param d Draw
---@param lay table
---@param z number
---@return table|nil pressed_row  the script row pressed this frame
---@return boolean double  the press was the second of a double-click on that row
---@return string|nil add_owner  a workspace heading's "+" was pressed: its function owner key
function ScriptList.draw(d, lay, z)
	if not lay then
		return nil, false, nil
	end
	local pressed_row, double, add_owner = nil, false, nil

	local rr = lay.rows_rect
	Scroll.claim(d, lay.view, rr.x, rr.y, rr.w, rr.h, z)

	d:rect(lay.x, lay.y, z, lay.w, lay.h, COLOR.BG)
	d:text_left(
		HEADER_LABEL,
		HEAD_FONT_SIZE,
		lay.x + HEADER_TEXT_X,
		lay.y,
		z + 1,
		lay.w - HEADER_TEXT_X,
		HEADER_H,
		COLOR.BLOCK,
		"proxima_nova_light"
	)

	if lay.empty then
		return nil, false, nil
	end

	for i = 1, #lay.rows do
		local entry = lay.rows[i]
		local row = entry.row
		local r = entry.rect

		local is_script = row.kind == "script"
		local is_workspace = row.kind == "workspace"
		local hovered, _, _, pressed, which = CursorState.test(d, row_id(i), r.x, r.y, r.w, r.h, z, "either")
		if row.kind == "no_scripts" then
			pressed = false
		end
		if pressed then
			if is_script and which == "left" then
				local now = d.t or 0
				local last = _last_row
				double = last ~= nil
					and (now - _last_t) <= DOUBLE_CLICK_S
					and last.bi == row.bi
					and last.ni == row.ni
					and last.label == row.label
				_last_row, _last_t = row, now
				pressed_row = row
			elseif is_workspace and which == "left" then
				toggle_workspace(row.key)
			elseif which == "right" then
				Clipboard.copy(row.label, "value")
			end
		end
		if is_workspace then
			d:rect(r.x, r.y, z, r.w, r.h, COLOR.WORKSPACE_BG)

			local add_x = entry.text_x + entry.text_w
			local add_hovered, _, _, add_pressed = CursorState.test(d, add_id(i), add_x, r.y, ICON_W, r.h, z + 1)
			if add_pressed then
				add_owner = row.key
			end
			if add_hovered then
				Tooltip.draw(d, ADD_TOOLTIP)
			end
			d:text_center("+", FONT_SIZE + 3, add_x, r.y, z + 1, ICON_W, r.h, add_hovered and COLOR.SCRIPT or COLOR.BLOCK)
		elseif entry.active then
			d:rect(r.x, r.y, z, r.w, r.h, COLOR.ACTIVE_BG)
		elseif hovered and is_script then
			d:rect(r.x, r.y, z, r.w, r.h, COLOR.HOVER_BG)
		end
		local color = (row.kind == "block" and COLOR.BLOCK)
			or (row.kind == "node" and COLOR.NODE)
			or (row.kind == "no_scripts" and COLOR.NO_SCRIPTS)
			or COLOR.SCRIPT
		if row.error then

			color = COLOR.ERROR
		end
		tree_lines(d, entry, z + 1)
		local icon_draw = ScriptList.icon(row)
			or (
				is_workspace
				and (_collapsed[row.key] and EditorIcons.draw_fold_closed_icon or EditorIcons.draw_fold_open_icon)
			)
		if icon_draw then

			icon_draw(d, entry.indent_x, r.y, z - 2, ICON_W, r.h, color)
		end

		local size = FONT_SIZE 
		local label = fit(d.ui_renderer, row.label, entry.text_w, size)
		if hovered and label ~= row.label then
			Tooltip.draw(d, row.label)
		end
		d:text_left(label, size, entry.text_x, r.y, z + 1, entry.text_w, ROW_H, color, TextMetrics.FONT)
	end

	if lay.max_scroll > 0 then
		local track = lay.rows_rect
		local sb_x = track.x + track.w - SCROLLBAR_W
		Scroll.draw_bar(
			d,
			sb_x,
			track.y,
			SCROLLBAR_W,
			lay.h - HEADER_H,
			z,
			z + 1,
			#lay.rows,
			#lay.rows + lay.max_scroll,
			lay.scroll,
			lay.max_scroll,
			nil,
			COLOR.SCROLL_THUMB,
			COLOR.SCROLL_TRACK
		)
	end

	return pressed_row, double, add_owner
end

mod.hud_studio_ide_script_list_component = ScriptList

return ScriptList
