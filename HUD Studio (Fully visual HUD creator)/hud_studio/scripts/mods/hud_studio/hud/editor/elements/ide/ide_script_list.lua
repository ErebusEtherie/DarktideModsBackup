
local mod = get_mod("hud_studio")

if mod.ide_script_list_component then
	return mod.ide_script_list_component
end

local C = mod:core(mod.editor_constants, "hud/editor/constants")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Geometry = mod:core(mod.editor_geometry, "hud/editor/layout/geometry")
local IdeTarget = mod:core(mod.ide_target_component, "hud/editor/elements/ide/ide_target")

local ScriptList = {}

local WIDTH = 240 
local ROW_H = 15 
local GROUP_H = 17 
local FONT_SIZE = 11
local HEAD_FONT_SIZE = 12
local PAD = 6
local NODE_INDENT = 8
local ROW_INDENT = 16
local SCROLLBAR_W = 4
local TITLE_H = 24 
local TITLE_GAP = 4

ScriptList.WIDTH = WIDTH

local COLOR = {
	TITLE = C.COLOR.NOTE_TEXT,
	BLOCK = C.COLOR.ROW_TEXT,
	NODE = C.COLOR.NOTE_TEXT,
	SCRIPT = { 255, 170, 200, 240 },
	ACTIVE_BG = C.COLOR.ROW_SELECTED,
	HOVER_BG = { 255, 56, 56, 56 },
	RULE = C.COLOR.PANEL_RULE,
	SCROLL_TRACK = C.COLOR.CTRL_BG,
	SCROLL_THUMB = { 255, 20, 20, 20 },
	EMPTY = C.COLOR.NOTE_TEXT,
	ERROR = { 255, 220, 105, 105 }, 
}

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
			{ kind = "script", label = desc.path, error_key = desc.error_key, target = target, bi = bi, ni = ni }
	elseif rec.kind == "thresholds" and rec.thresholds then
		for _, slot in ipairs({ "current", "max" }) do
			emit(out, rec.thresholds[slot], deepen(target, "threshold_slot", slot), bi, ni)
		end
	elseif rec.kind == "conditions" and rec.conditions and rec.conditions.rows then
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
	if block.script and (block.script.body or "") ~= "" then
		out[#out + 1] =
			{ kind = "script", label = "Script", error_key = "script", target = { block_script = true }, bi = bi }
	end
	emit(out, block.visible, { block_visible = true }, bi, nil, { block_conditions = true })
	emit(out, block.scale, { block_scale = true }, bi, nil)
	emit(out, block.shift, { block_shift = true }, bi, nil)
	emit(out, block.opacity, { block_opacity = true }, bi, nil)
end

local _rows_frame = nil
local _rows_cache = nil

---@param frame integer?  the editor's frame counter (HudEditor._frame)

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

function ScriptList._walk()
	local rows = {}
	local blocks = Session.blocks()
	for bi = 1, #blocks do
		local block = blocks[bi]

		if Session.is_trashed(block) then
			goto continue
		end

		if Session.is_mod_block(block) then
			goto continue
		end

		local block_scripts = {}
		block_rows(block_scripts, block, bi)

		local node_groups = {}
		local nodes = block.nodes or {}
		for ni = 1, #nodes do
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

		if #block_scripts > 0 or #node_groups > 0 then

			local block_head = { kind = "block", label = block.name or "?", bi = bi }
			rows[#rows + 1] = block_head
			block_head.error = mark_errors(block, block_scripts)
			for i = 1, #block_scripts do
				rows[#rows + 1] = block_scripts[i]
			end
			for g = 1, #node_groups do
				local group = node_groups[g]
				local node_error = mark_errors(block, group.scripts)
				block_head.error = block_head.error or node_error
				rows[#rows + 1] = {
					kind = "node",
					label = group.node.id or Geometry.node_label(group.node),
					bi = bi,
					ni = group.ni,
					error = node_error,
				}
				for i = 1, #group.scripts do
					rows[#rows + 1] = group.scripts[i]
				end
			end
		end

		::continue::
	end
	return rows
end

---@param rows table[]   a ScriptList.collect() result
---@return boolean
function ScriptList.any_error(rows)
	for i = 1, #rows do
		if rows[i].kind == "block" and rows[i].error then
			return true
		end
	end
	return false
end

local ANCHOR = { block = true, node = true }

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

function ScriptList.prepare(model, x, y, w, h)
	local all = model.rows
	local title = { x = x + PAD, y = y + PAD, w = w - PAD * 2, h = TITLE_H }
	local rows_top = title.y + TITLE_H + TITLE_GAP
	local room = h - (rows_top - y) - PAD
	local visible = math.floor(room / ROW_H)
	if visible < 1 then
		visible = 1
	end

	local view = model.view or {}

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
			local at = math.floor(view.scroll or 0)

			if active_index <= at then
				at = active_index - 1
			elseif active_index > at + visible then
				at = active_index - visible
			end
			view.scroll = at
			view.accum = 0
		end
	end

	local max_scroll = #all - visible
	if max_scroll < 0 then
		max_scroll = 0
	end
	local scroll = math.floor(view.scroll or 0)
	if scroll < 0 then
		scroll = 0
	elseif scroll > max_scroll then
		scroll = max_scroll
	end
	view.scroll = scroll

	local last = #all
	if last > scroll + visible then
		last = scroll + visible
	end

	local rows = {}
	local cursor_y = rows_top
	for i = scroll + 1, last do
		local row = all[i]
		local indent = (row.kind == "block" and 0) or (row.kind == "node" and NODE_INDENT) or ROW_INDENT

		rows[#rows + 1] = {
			row = row,
			rect = { x = x + PAD, y = cursor_y, w = w - PAD * 2, h = ROW_H },
			text_x = x + PAD + indent,
			active = is_active(row, model.ide),
		}
		cursor_y = cursor_y + ROW_H
	end

	return {
		x = x,
		y = y,
		w = w,
		h = h,
		title = title,
		rows = rows,
		rows_rect = { x = x, y = rows_top, w = w, h = visible * ROW_H },
		empty = #all == 0,
		scroll = scroll,
		max_scroll = max_scroll,
	}
end

function ScriptList.hit(lay, cx, cy)
	if not lay or cx < lay.x or cx > lay.x + lay.w or cy < lay.y or cy > lay.y + lay.h then
		return nil, false
	end
	for i = 1, #lay.rows do
		local entry = lay.rows[i]
		local r = entry.rect
		if entry.row.kind == "script" and cx >= r.x and cx <= r.x + r.w and cy >= r.y and cy <= r.y + r.h then
			return entry.row, true
		end
	end
	return nil, true
end

function ScriptList.draw(d, lay, z, hover)
	if not lay then
		return
	end
	local hx = hover and hover.cx
	local hy = hover and hover.cy

	d:text_left(
		mod:localize("ide_scripts_title"),
		HEAD_FONT_SIZE,
		lay.title.x,
		lay.title.y,
		z + 1,
		lay.title.w,
		TITLE_H,
		COLOR.TITLE
	)
	d:rect(lay.x + PAD, lay.title.y + TITLE_H - 2, z, lay.w - PAD * 2, 1, COLOR.RULE)

	d:rect(lay.x + lay.w - 1, lay.y, z, 1, lay.h, COLOR.RULE)

	if lay.empty then
		d:text_left(
			mod:localize("ide_scripts_empty"),
			FONT_SIZE,
			lay.x + PAD,
			lay.title.y + TITLE_H + 4,
			z + 1,
			lay.w - PAD * 2,
			ROW_H,
			COLOR.EMPTY
		)
		return
	end

	for i = 1, #lay.rows do
		local entry = lay.rows[i]
		local row = entry.row
		local r = entry.rect
		if entry.active then
			d:rect(r.x, r.y, z, r.w, r.h, COLOR.ACTIVE_BG)
		elseif row.kind == "script" and hx and hx >= r.x and hx <= r.x + r.w and hy >= r.y and hy <= r.y + r.h then
			d:rect(r.x, r.y, z, r.w, r.h, COLOR.HOVER_BG)
		end
		local color = (row.kind == "block" and COLOR.BLOCK) or (row.kind == "node" and COLOR.NODE) or COLOR.SCRIPT
		if row.error then

			color = COLOR.ERROR
		end
		local size = (row.kind == "script") and FONT_SIZE or HEAD_FONT_SIZE
		d:text_left(row.label, size, entry.text_x, r.y, z + 1, r.x + r.w - entry.text_x, ROW_H, color)
	end

	if lay.max_scroll > 0 then
		local track = lay.rows_rect
		local sb_x = track.x + track.w - SCROLLBAR_W - 1
		d:rect(sb_x, track.y, z, SCROLLBAR_W, track.h, COLOR.SCROLL_TRACK)
		local count = #lay.rows + lay.max_scroll
		local thumb_h = track.h * #lay.rows / count
		d:rect(
			sb_x,
			track.y + (track.h - thumb_h) * (lay.scroll / lay.max_scroll),
			z + 1,
			SCROLLBAR_W,
			thumb_h,
			COLOR.SCROLL_THUMB
		)
	end
end

mod.ide_script_list_component = ScriptList

return ScriptList
