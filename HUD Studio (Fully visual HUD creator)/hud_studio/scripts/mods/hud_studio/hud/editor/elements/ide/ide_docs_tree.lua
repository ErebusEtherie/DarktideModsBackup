
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_docs_tree_component then
	return mod.hud_studio_ide_docs_tree_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local DocsData = mod:core(mod.hud_studio_ide_docs_data, "hud/editor/elements/ide/ide_docs_data")
mod.hud_studio_ide_docs_data = DocsData
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local IdeRichText = mod:core(mod.hud_studio_ide_rich_text_component, "hud/editor/elements/ide/ide_rich_text")
local try_localize = mod.dl.loc_helpers.try_localize

IdeRichText.set_custom_classes({
	"anim",
	"Unit",
	"ScriptUnit",
	"Managers",
	"Color",
})

IdeRichText.set_custom_global_functions({
	"echo",
	"get_mod",
	"setup",
	"query_player",
	"unit_from_player_slot",
	"char_id_from_player_slot",
	"account_id_from_player_slot",
	"count_players",
	"with_options",
	"simple_asset",
	"simple_asset_gif",
})

local DocsTree = {}

local WALK_CAP = 10

DocsTree.WALK_CAP = WALK_CAP

local COLOR = {
	LINK = { 255, 170, 200, 240 }, 
	LEAF = C.COLOR.ROW_TEXT, 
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

			local optional = part:find("^%s*[%w_]+%s*%?") ~= nil or part:find("%?%s*$") ~= nil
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

			raw_type = f.type,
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

			out[#out + 1] = { name = name, type = "(group)", note = try_localize(name, ""), link = true, group = name }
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
		local next_class = f and (f.ref or f.returns)
		if not class_is_open(next_class) then
			return {}
		end
		cur = next_class
	end
	return class_entries(cur)
end

---@return { name: string, type: string }[]|nil
local function shape_fields(type_text)
	local braces = type_text and type_text:match("^%s*(%b{})%s*%??%s*$")
	if not braces then
		return nil
	end
	local out = {}
	local parts = split_params(braces:sub(2, -2))
	for i = 1, #parts do
		local name, optional, field_type = parts[i]:match("^%s*([%a_][%w_]*)%s*(%??)%s*:%s*(.-)%s*$")
		if name then
			out[#out + 1] = { name = name, type = field_type .. optional }
		end
	end
	return out
end

local BUILTIN_TYPE = { string = true, number = true, integer = true, boolean = true, table = true, any = true }

local function open_class_of(type_text)
	local class_name = type_text and (type_text:gsub("%?$", ""))
	return not BUILTIN_TYPE[class_name] and class_is_open(class_name) and class_name or nil
end

local function shape_entries(fields)
	local out = {}
	for i = 1, #fields do
		local field_type = fields[i].type
		out[i] = {
			name = fields[i].name,
			type = leaf_type(field_type),
			raw_type = field_type,
			note = "",
			link = shape_fields(field_type) ~= nil or open_class_of(field_type) ~= nil,
		}
	end
	return out
end

local function walk_type(type_text, path, from)
	for i = from, #path + 1 do
		local fields = shape_fields(type_text)
		if not fields then
			local class_name = open_class_of(type_text)
			return class_name and walk_classes(class_name, path, i) or {}
		end
		if i > #path then
			return shape_entries(fields)
		end
		type_text = nil
		for k = 1, #fields do
			if fields[k].name == path[i] then
				type_text = fields[k].type
			end
		end
	end
	return {}
end

---@param functions WorkspaceFunctionRecord[]
local function function_entries(functions)
	local out = {}
	for i = 1, #functions do
		local record = functions[i]
		local params, returns = {}, {}
		for p = 1, #record.params do
			params[p] = record.params[p].name .. ": " .. record.params[p].type
		end
		for r = 1, #record.returns do
			returns[r] = record.returns[r].type
		end
		local raw = "fun(" .. table.concat(params, ", ") .. ")" .. (#returns > 0 and (": " .. table.concat(returns, ", ")) or "")
		local first = record.returns[1]
		out[i] = { name = record.name, type = leaf_type(raw), raw_type = raw, note = first and first.description or "", link = false }
	end
	return out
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
					raw_type = g.type,
					note = g.note or "",
					link = class_is_open(g.ref),
					ref = g.ref,
				}
			end

			if model.functions and #model.functions > 0 then
				out[#out + 1] = { name = "workspace", type = "table", note = "This workspace's scripts: workspace.<name>(...)", link = true }
			end
			return out
		end
		if path[2] == "workspace" then
			local functions = model.functions or {}
			if #path == 2 then
				return function_entries(functions)
			end

			for i = 1, #functions do
				if functions[i].name == path[3] then
					local first = functions[i].returns[1]
					return first and walk_type(first.type, path, 4) or {}
				end
			end
			return {}
		end

		local g = global_by_name(path[2])
		local class_name = g and (g.ref or g.returns)
		if not class_is_open(class_name) then
			return {}
		end
		return walk_classes(class_name, path, 3)
	end

	if head == "types" then
		if #path > 1 then
			return walk_classes(path[2], path, 3)
		end
		local out = {}
		for i = 1, #DocsData.types do
			local t = DocsData.types[i]
			out[i] = { name = t.name, type = t.type, note = t.note or "", link = true, ref = t.ref }
		end
		return out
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

		local group = DataTypes.shape_at(src.fields, table.concat(path, ".", 3))
		if type(group) ~= "table" or DataTypes.is_leaf(group) then
			return {}
		end
		return source_field_entries(group)
	end

	if head == "value" or head == "style" then
		if #path > 1 then
			return {}
		end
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

DocsTree.entries = drill_entries

---@param type_text string
---@return string[]|nil params  "name: type", or the bare name; nil for a type that is not `fun(...)`
---@return string|nil returns
function DocsTree.signature(type_text)
	local params, returns = type_text:match("^fun%((.*)%)%s*:%s*(.+)$")
	if not params then
		params = type_text:match("^fun%((.*)%)$")
		if not params then
			return nil
		end
	end
	local out = {}
	if params:find("%S") then
		local parts = split_params(params)
		for i = 1, #parts do
			out[i] = parts[i]:match("^%s*(.-)%s*$"):gsub("%s*:%s*", ": ", 1)
		end
	end
	return out, returns
end

---@param row table
local function copy_path(row)
	mod.dl.clipboard.copy(row.copy_path, "value")
end

---@param model table  { scope, node_type }
---@param path string[]
---@param copy_from integer  the first path segment a leaf's copy path starts at
---@param seen table<string, true>
---@return TableRow[]
local function build_rows(model, path, copy_from, seen)
	local entries
	if #path == 0 then

		entries = root_entries(model)
	else

		local links, leaves = {}, {}
		local all = drill_entries(model, path)
		for i = 1, #all do
			local bucket = all[i].link and links or leaves
			bucket[#bucket + 1] = all[i]
		end
		for i = 1, #leaves do
			links[#links + 1] = leaves[i]
		end
		entries = links
	end

	local rows = {}
	for i = 1, #entries do
		local e = entries[i]
		path[#path + 1] = e.source or e.group or e.name
		local children = nil
		if e.link and #path < WALK_CAP and not (e.ref and seen[e.ref]) then
			if e.ref then
				seen[e.ref] = true
			end
			children = build_rows(model, path, copy_from, seen)
			if e.ref then
				seen[e.ref] = nil
			end
			if #children == 0 then
				children = nil
			end
		end

		local dotted = table.concat(path, ".", copy_from)
		local row = {
			key = table.concat(path, "."),
			cells = { { text = e.name, color = children and COLOR.LINK or COLOR.LEAF }, e.note or "", e.type or "" },
			children = children,

			search = dotted,
		}
		if not children then
			row.copy_path = dotted
			row.on_click = copy_path
		end
		path[#path] = nil
		rows[#rows + 1] = row
	end
	return rows
end

local _built = {}

---@param model table  { scope: string[]|nil, node_type: table|nil, functions: WorkspaceFunctionRecord[]|nil }
---@param root "globals"|"types"|nil
---@return TableRow[]
function DocsTree.rows(model, root)
	local slot = root or "scope"
	local built = _built[slot]

	if
		built
		and built.functions == model.functions
		and (root or (built.scope == model.scope and built.node_type == model.node_type))
	then
		return built.rows
	end
	local path = root and { root } or {}
	local copy_from = root == "types" and 3 or #path + 1
	built = {
		scope = model.scope,
		node_type = model.node_type,
		functions = model.functions,
		rows = build_rows(model, path, copy_from, {}),
	}
	_built[slot] = built
	return built.rows
end

mod.hud_studio_ide_docs_tree_component = DocsTree

return DocsTree
