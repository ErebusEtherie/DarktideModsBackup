
local mod = get_mod("hud_studio")

if mod.ide_docs_tree_component then
	return mod.ide_docs_tree_component
end

local C = mod:core(mod.editor_constants, "hud/editor/constants")

local DocsData = mod:core(mod.ide_docs_data, "hud/editor/ide_docs_data")
mod.ide_docs_data = DocsData
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/text_metrics")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local TextField = mod:core(mod.hud_studio_text_field, "hud/editor/editors/text_field")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local CodeRichText = mod:core(mod.ide_code_rich_text, "hud/editor/editors/code_editor/code_rich_text")

CodeRichText.set_custom_classes({
	"anim",
	"mod",
	"Unit",
	"ScriptUnit",
	"Managers",
	"Color",
})

CodeRichText.set_custom_global_functions({
	"get_mod",
})

local DocsTree = {}

local ROW_H = 24 
local FONT_SIZE = 12
local CRUMB_H = 16 
local CRUMB_PAD = 4 
local ROOT_TITLE = "Parameters" 
local COL_GAP = 10 
local COL1_MIN = 40 
local COL1_MAX_FRAC = 0.5 
local COL2_MAX_FRAC = 0.35 
local EDGE_H = math.floor(ROW_H * 0.75) 
local NAME_PAD = 2 
local WALK_CAP = 10 
local BACK_LABEL = "← back"
local MAX_VISIBLE = 7 
local SEARCH_W = 350 
local SEARCH_TOKEN = "hud_studio_ide_docs_search" 
local SCROLLBAR_W = 5
local LINK_SUFFIX = " "

local DOCS_ROOT = "docs"

local function open_label()
	return mod:localize("ide_docs_open") .. LINK_SUFFIX
end
DocsTree.WALK_CAP = WALK_CAP

local COLOR = {
	CRUMB = { 255, 230, 230, 242 }, 
	SCROLL_TRACK = C.COLOR.CTRL_BG,
	SCROLL_THUMB = { 255, 20, 20, 20 },
	BACK = { 255, 170, 200, 240 },
	LINK = { 255, 170, 200, 240 }, 
	LEAF = C.COLOR.ROW_TEXT, 
	NOTE = C.COLOR.NOTE_TEXT,
	HOVER_BG = { 255, 56, 56, 56 },
	EDGE_TOP = { 120, 20, 20, 20 }, 
	EDGE_BOTTOM = { 120, 20, 20, 20 }, 
	RULE = C.COLOR.PANEL_RULE,
	BG = C.COLOR.IDE_BG,
}

local function split_params(text)
	local out = {}
	local depth, start = 0, 1
	for i = 1, #text do
		local c = text:sub(i, i)
		if c == "<" or c == "(" or c == "{" then
			depth = depth + 1
		elseif c == ">" or c == ")" or c == "}" then
			depth = depth - 1
		elseif c == "," and depth == 0 then
			out[#out + 1] = text:sub(start, i - 1)
			start = i + 1
		end
	end
	out[#out + 1] = text:sub(start)
	return out
end

local function call_shape(type_text)
	local params, returns = type_text:match("^fun%((.*)%)%s*:%s*(.+)$")
	if not params then
		params = type_text:match("^fun%((.*)%)$")
		if not params then
			return type_text
		end
	end
	local names = {}
	if params:find("%S") then
		local parts = split_params(params)
		for i = 1, #parts do
			local part = parts[i]

			local name = part:match("^%s*([%w_]+)%s*[?]?%s*:") or part:match("^%s*([%w_.]+)")
			local optional = part:find("%?") ~= nil
			names[#names + 1] = (name or part) .. (optional and "?" or "")
		end
	end
	local shape = "fun(" .. table.concat(names, ", ") .. ")"
	return returns and (shape .. " : " .. returns) or shape
end

local function leaf_type(type_text)
	return type_text and call_shape(type_text) or ""
end

local function class_is_open(name)
	return name ~= nil and DocsData.classes[name] ~= nil
end

local function class_field(class_name, field_name)
	local fields = DocsData.classes[class_name]
	if not fields then
		return nil
	end
	for i = 1, #fields do
		if fields[i].name == field_name then
			return fields[i]
		end
	end
	return nil
end

local function class_entries(class_name)
	local out = {}
	local fields = DocsData.classes[class_name] or {}
	for i = 1, #fields do
		local f = fields[i]
		out[#out + 1] = {
			name = f.name,
			type = leaf_type(f.type),
			note = f.note or "",
			link = class_is_open(f.ref),
			ref = f.ref,
		}
	end
	return out
end

local function source_field_entries(fields)
	local names = {}
	for name in pairs(fields or {}) do
		names[#names + 1] = name
	end
	table.sort(names)
	local out = {}
	for i = 1, #names do
		local name = names[i]
		local shape = fields[name]
		if DataTypes.is_leaf(shape) then
			out[#out + 1] = { name = name, type = leaf_type(shape.type), note = shape.note or "", link = false }
		else
			out[#out + 1] = { name = name, type = "(group)", note = "", link = true, group = name }
		end
	end
	return out
end

local function node_type_names(node_type, which)
	if not node_type then
		return nil
	end
	if which == "value" then
		return node_type.callbacks and node_type.callbacks.value and node_type.callbacks.value.fields
	end
	return node_type.style_knobs
end

local function node_type_has(node_type, which)
	local names = node_type_names(node_type, which)
	return names ~= nil and #names > 0
end

local function root_entries(model)
	local out = {}
	for i = 1, #model.scope do
		local name = model.scope[i]
		local p = DocsData.params[name]
		local r = DocsData.runtime[name]
		if p then
			out[#out + 1] = { name = name, note = p.note or "", link = class_is_open(p.ref), ref = p.ref }
		elseif r then
			local link = false
			if name == "sources" or name == "my" then
				link = true
			elseif name == "value" or name == "style" then
				link = node_type_has(model.node_type, name)
			end
			out[#out + 1] = { name = name, note = r.note or "", link = link }
		else
			out[#out + 1] = { name = name, note = "", link = false }
		end
	end
	out[#out + 1] = { name = "globals", note = "Always available (in sandbox)", link = #DocsData.globals > 0 }
	return out
end

local function global_by_name(name)
	local globals = DocsData.globals
	for i = 1, #globals do
		if globals[i].name == name then
			return globals[i]
		end
	end
	return nil
end

local function walk_classes(class_name, path, from)
	local cur = class_name
	for i = from, #path do
		local f = class_field(cur, path[i])
		if not (f and class_is_open(f.ref)) then
			return {}
		end
		cur = f.ref
	end
	return class_entries(cur)
end

local function drill_entries(model, path)
	local head = path[1]

	if head == "my" then
		local rewritten = { "sources", "player_1" }
		for i = 2, #path do
			rewritten[#rewritten + 1] = path[i]
		end
		path = rewritten
		head = "sources"
	end

	if head == "globals" then
		if #path == 1 then
			local out = {}
			for i = 1, #DocsData.globals do
				local g = DocsData.globals[i]

				out[#out + 1] = {
					name = g.name,
					type = leaf_type(g.type),
					note = g.note or "",
					link = class_is_open(g.ref),
					ref = g.ref,
				}
			end
			return out
		end

		local g = global_by_name(path[2])
		if not (g and class_is_open(g.ref)) then
			return {}
		end
		return walk_classes(g.ref, path, 3)
	end

	if head == "sources" then
		if #path == 1 then
			local out = {}
			local all = Registry.all()
			local ids = {}
			for id in pairs(all) do
				ids[#ids + 1] = id
			end
			table.sort(ids)
			for i = 1, #ids do
				local src = all[ids[i]]
				local has = src.fields ~= nil and next(src.fields) ~= nil
				out[#out + 1] = { name = ids[i], note = src.label or "", link = has, source = ids[i] }
			end
			return out
		end
		local src = Registry.get(path[2])
		if not src or not src.fields then
			return {}
		end
		if #path == 2 then
			return source_field_entries(src.fields)
		end

		local group = src.fields[path[3]]
		if type(group) ~= "table" then
			return {}
		end
		return source_field_entries(group)
	end

	if head == "value" or head == "style" then
		local names = node_type_names(model.node_type, head)
		local out = {}
		for i = 1, #(names or {}) do
			out[#out + 1] = { name = names[i], note = "", link = false }
		end
		return out
	end

	local p = DocsData.params[head]
	if not (p and p.ref) then
		return {}
	end
	return walk_classes(p.ref, path, 2)
end

function DocsTree.search(view)
	local focused = TextField.is_focused(SEARCH_TOKEN)
	view.search_ctrl = view.search_ctrl
		or {
			token = SEARCH_TOKEN,
			get = function()
				return (TextField.is_focused(SEARCH_TOKEN) and TextField.text()) or view.query or ""
			end,
		}
	return {
		ctrl = view.search_ctrl,
		focused = focused,
		query = (focused and TextField.text()) or view.query or "",
	}
end

function DocsTree.focus_search(view)
	if TextField.is_focused(SEARCH_TOKEN) then
		return
	end
	TextField.commit()
	TextField.focus(SEARCH_TOKEN, view.query or "", function(text)
		view.query = text
	end)
end

local _memo_key = {}
local _memo_lay = nil

local function memo_hit(model, x, y, w, ui_renderer, path_key, query, focused)
	local k = _memo_key
	return _memo_lay ~= nil
		and k.scope == model.scope
		and k.node_type == model.node_type
		and k.view == model.view
		and k.path_key == path_key
		and k.query == query
		and k.focused == focused
		and k.scroll == (model.view and model.view.scroll or 0)
		and k.x == x
		and k.y == y
		and k.w == w
		and k.ui_renderer == ui_renderer
end

---@return table lay
function DocsTree.prepare(model, x, y, w, ui_renderer)

	local path_key = table.concat(model.path or {}, "\1")
	local search_probe = DocsTree.search(model.view or {})
	if memo_hit(model, x, y, w, ui_renderer, path_key, search_probe.query, search_probe.focused) then
		return _memo_lay
	end
	local lay = DocsTree._prepare(model, x, y, w, ui_renderer)
	local k = _memo_key
	k.scope, k.node_type, k.view = model.scope, model.node_type, model.view
	k.path_key, k.query, k.focused = path_key, search_probe.query, search_probe.focused

	k.scroll = model.view and model.view.scroll or 0
	k.x, k.y, k.w, k.ui_renderer = x, y, w, ui_renderer
	_memo_lay = lay
	return lay
end

function DocsTree._prepare(model, x, y, w, ui_renderer)

	local path = model.path or {}
	local sub = {}
	for i = 2, #path do
		sub[#sub + 1] = path[i]
	end
	local drilled = #sub > 0

	local entries
	if #path == 0 then

		entries = {}
	elseif drilled and #sub <= WALK_CAP then
		entries = drill_entries(model, sub)

		local links, leaves = {}, {}
		for i = 1, #entries do
			local bucket = entries[i].link and links or leaves
			bucket[#bucket + 1] = entries[i]
		end
		for i = 1, #leaves do
			links[#links + 1] = leaves[i]
		end
		entries = links
	else
		entries = root_entries(model)
	end

	local crumb_y = y
	local back_rect, crumb_rect, open_rect
	if #path > 0 then
		back_rect = { x = x, y = crumb_y, w = TextMetrics.measure(ui_renderer, BACK_LABEL) + NAME_PAD * 2, h = CRUMB_H }
		crumb_rect = { x = back_rect.x + back_rect.w + (NAME_PAD * 4), y = crumb_y, w = w, h = CRUMB_H }
	else
		open_rect =
			{ x = x, y = crumb_y, w = TextMetrics.measure(ui_renderer, open_label()) + NAME_PAD * 2, h = CRUMB_H }
	end
	local crumb = drilled and table.concat(sub, " → ") or ROOT_TITLE

	local search = DocsTree.search(model.view or {})
	local search_rect = drilled and { x = x + w - SEARCH_W, y = crumb_y, w = SEARCH_W, h = CRUMB_H } or nil
	local rule_y = crumb_y + CRUMB_H + CRUMB_PAD
	local cursor_y = rule_y + 4

	if search_rect and search.query ~= "" then
		local needle = search.query:lower()
		local kept = {}
		for i = 1, #entries do
			if entries[i].name:lower():find(needle, 1, true) then
				kept[#kept + 1] = entries[i]
			end
		end
		entries = kept
	end

	local copy_prefix = ""
	if drilled then
		local from = (sub[1] == "globals") and 2 or 1
		if #sub >= from then
			copy_prefix = table.concat(sub, ".", from) .. "."
		end
	end

	local col1_w = COL1_MIN
	for i = 1, #entries do
		local e = entries[i]
		e.label = e.link and (e.name .. LINK_SUFFIX) or e.name
		e.label_w = TextMetrics.measure(ui_renderer, e.label) + NAME_PAD * 2
		local tw = TextMetrics.measure(ui_renderer, e.name) + NAME_PAD * 2
		if tw > col1_w then
			col1_w = tw
		end
	end
	local col1_cap = w * COL1_MAX_FRAC
	if col1_w > col1_cap then
		col1_w = col1_cap
	end
	local col2_x = x + col1_w + COL_GAP

	local col2_w = 0
	for i = 1, #entries do
		local tw = (entries[i].type or "") ~= "" and TextMetrics.measure(ui_renderer, entries[i].type) or 0
		if tw > col2_w then
			col2_w = tw
		end
	end
	local col2_cap = w * COL2_MAX_FRAC
	if col2_w > col2_cap then
		col2_w = col2_cap
	end
	local col3_x = (col2_w > 0) and (col2_x + col2_w + COL_GAP) or col2_x

	local window = (#path == 0) and 0 or MAX_VISIBLE
	local view = model.view or {}
	local max_scroll = #entries - window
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
	local last = #entries
	if last > scroll + window then
		last = scroll + window
	end

	local rows = {}
	for i = scroll + 1, last do
		local e = entries[i]
		e.rect = { x = x, y = cursor_y, w = w, h = ROW_H }

		local name_w = (e.label_w < col1_w) and e.label_w or col1_w
		e.name_rect = { x = x, y = cursor_y, w = name_w, h = ROW_H }
		if not e.link then
			e.copy_path = copy_prefix .. e.name
		end
		rows[#rows + 1] = e
		cursor_y = cursor_y + ROW_H
	end

	local rows_top = rule_y + 1
	local rows_rect = { x = x, y = rows_top, w = w, h = window * ROW_H }
	local rows_bottom = rows_top + rows_rect.h

	local edge_top_rect = (scroll > 0) and { x = x, y = rows_top, w = w, h = EDGE_H } or nil
	local edge_bottom_rect = (scroll < max_scroll) and { x = x, y = rows_bottom - EDGE_H, w = w, h = EDGE_H } or nil

	local rule_end_y = (window > 0) and (rows_bottom + CRUMB_PAD + 2) or nil

	if rule_end_y then
		rows_bottom = rows_bottom + CRUMB_PAD + 2
	end

	return {
		rows = rows,
		rows_rect = rows_rect,
		edge_top_rect = edge_top_rect,
		edge_bottom_rect = edge_bottom_rect,
		max_scroll = max_scroll,
		scroll = scroll,
		search = search,
		search_rect = search_rect,
		back_rect = back_rect,
		open_rect = open_rect,
		crumb = crumb,
		crumb_rect = crumb_rect,
		rule_y = rule_y,
		rule_end_y = rule_end_y,
		col2_x = col2_x,
		col2_w = col2_w,
		col3_x = col3_x,
		x = x,
		w = w,
		h = rows_bottom - y,
	}
end

function DocsTree.hit(lay, cx, cy)
	if not lay then
		return nil, false
	end
	local function in_rect(r)
		return r and cx >= r.x and cx <= r.x + r.w and cy >= r.y and cy <= r.y + r.h
	end
	if in_rect(lay.search_rect) then
		return { search = true }, true
	end
	if in_rect(lay.back_rect) then
		return { back = true }, true
	end
	if in_rect(lay.open_rect) then
		return { descend = DOCS_ROOT }, true
	end
	for i = 1, #lay.rows do
		local e = lay.rows[i]
		if in_rect(e.rect) then
			if in_rect(e.name_rect) then
				if e.link then

					return { descend = e.source or e.group or e.name }, true
				end
				return { copy = e.copy_path }, true
			end
			return nil, true 
		end
	end
	return nil, false
end

local gradient_v = "content/ui/materials/gradients/gradient_vertical"

function DocsTree.draw(d, lay, z, hover)
	if not lay then
		return
	end
	local hx = hover and hover.cx
	local hy = hover and hover.cy
	local function hot(r)
		return r and hx and hx >= r.x and hx <= r.x + r.w and hy >= r.y and hy <= r.y + r.h
	end

	if lay.back_rect then
		if hot(lay.back_rect) then
			d:rect(lay.back_rect.x, lay.back_rect.y, z, lay.back_rect.w, lay.back_rect.h, COLOR.HOVER_BG)
		end
		d:text_left(
			BACK_LABEL,
			FONT_SIZE,
			lay.back_rect.x + NAME_PAD,
			lay.back_rect.y,
			z + 1,
			lay.back_rect.w,
			CRUMB_H,
			COLOR.BACK
		)
	end
	if lay.open_rect then
		if hot(lay.open_rect) then
			d:rect(lay.open_rect.x, lay.open_rect.y, z, lay.open_rect.w, lay.open_rect.h, COLOR.HOVER_BG)
		end
		d:text_left(
			open_label(),
			FONT_SIZE,
			lay.open_rect.x + NAME_PAD,
			lay.open_rect.y,
			z + 1,
			lay.open_rect.w,
			CRUMB_H,
			COLOR.LINK
		)
	end
	if lay.crumb and lay.crumb ~= "" and lay.crumb_rect then
		d:text_left(
			lay.crumb,
			FONT_SIZE,
			lay.crumb_rect.x,
			lay.crumb_rect.y,
			z + 1,
			lay.crumb_rect.w,
			CRUMB_H,
			COLOR.CRUMB
		)
	end
	local sr = lay.search_rect
	if sr then
		TextInput.draw(d, lay.search.ctrl, sr, lay.search.focused, hot(sr), z + 1)
	end
	if sr and lay.search.query == "" then
		d:text_left(
			mod:localize("text_inputsearch_hint"),
			FONT_SIZE,
			sr.x + 4,
			sr.y,
			z + 3,
			sr.w - 8,
			sr.h,
			C.COLOR.CTRL_TEXT_MUTED
		)
	end
	d:rect(lay.x, lay.rule_y, z, lay.w, 1, COLOR.RULE)

	for i = 1, #lay.rows do
		local e = lay.rows[i]
		local r = e.rect

		if hot(e.name_rect) then
			d:rect(e.name_rect.x, e.name_rect.y, z, e.name_rect.w, e.name_rect.h, COLOR.HOVER_BG)
		end
		d:text_left(
			e.label,
			FONT_SIZE,
			r.x + NAME_PAD,
			r.y,
			z + 1,
			lay.col2_x - r.x,
			ROW_H,
			e.link and COLOR.LINK or COLOR.LEAF
		)
		if e.type and e.type ~= "" then
			d:text_left(e.type, FONT_SIZE, lay.col2_x, r.y, z + 1, lay.col2_w, ROW_H, COLOR.NOTE)
		end
		if e.note and e.note ~= "" then
			d:text_left(e.note, FONT_SIZE, lay.col3_x, r.y, z + 1, r.x + r.w - lay.col3_x, ROW_H, COLOR.NOTE)
		end
	end

	if lay.edge_top_rect then
		local er = lay.edge_top_rect
		d:texture(gradient_v, er.x, er.y, z + 2, er.w, er.h, COLOR.BG, mod.dl.uv.flip_y())
	end
	if lay.edge_bottom_rect then
		local er = lay.edge_bottom_rect
		d:texture(gradient_v, er.x, er.y, z + 2, er.w, er.h, COLOR.BG)
	end

	if lay.rule_end_y then

		d:rect(lay.x, lay.rule_end_y, z, lay.w, 1, COLOR.RULE)
	end

	if (lay.max_scroll or 0) > 0 then
		local track = lay.rows_rect
		local sb_x = track.x + track.w - SCROLLBAR_W
		d:rect(sb_x, track.y, z, SCROLLBAR_W, track.h, COLOR.SCROLL_TRACK)
		local count = #lay.rows + lay.max_scroll
		local thumb_h = track.h * #lay.rows / count
		local frac = lay.scroll and (lay.scroll / lay.max_scroll) or 0
		d:rect(sb_x, track.y + (track.h - thumb_h) * frac, z + 1, SCROLLBAR_W, thumb_h, COLOR.SCROLL_THUMB)
	end
end

mod.ide_docs_tree_component = DocsTree

return DocsTree
