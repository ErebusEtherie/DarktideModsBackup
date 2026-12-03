
local mod = get_mod("hud_studio")

if mod.hud_studio_field_options then
	return mod.hud_studio_field_options
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Format = mod:core(mod.hud_studio_editor_format, "hud/editor/format")

local FieldOptions = {}

function FieldOptions.is_group(hint)
	return type(hint) == "table" and not DataTypes.is_leaf(hint)
end

function FieldOptions.label(source, path)
	local meta = source and source.field_meta and source.field_meta[path]
	if meta and meta.label then
		return meta.label
	end
	return mod:localize(path:match("([^.]+)$") or path)
end

local function section_folds(source, group_path, section)
	local folded = source.folded_sections
	if folded then
		return folded[group_path .. "#" .. section.id] == true
	end
	return section.group == true
end

function FieldOptions.parent_label(source, path)
	local last_dot = string.match(path, "^.*()%.")
	if not last_dot then
		return nil
	end
	local group_path = string.sub(path, 1, last_dot - 1)
	local meta = source and source.field_meta and source.field_meta[path]
	local sections = meta and meta.section and source.sections
	for i = 1, (sections and #sections or 0) do
		local section = sections[i]
		if section.id == meta.section and section_folds(source, group_path, section) then
			return section.label or section.id
		end
	end
	return FieldOptions.label(source, group_path)
end

local function sorts_before(source, a, b)
	local field_meta = source.field_meta
	local order_a = field_meta and field_meta[a] and field_meta[a].order or math.huge
	local order_b = field_meta and field_meta[b] and field_meta[b].order or math.huge
	if order_a ~= order_b then
		return order_a < order_b
	end
	return FieldOptions.label(source, a) < FieldOptions.label(source, b)
end

---@param source Source
---@param group_path string
---@param shape FieldGroup
---@param accept fun(hint: FieldShape): boolean
---@return string[] leaves, string[] groups
local function group_children(source, group_path, shape, accept)
	local leaves, groups = {}, {}
	for name, hint in pairs(shape) do
		if not FieldOptions.is_group(hint) then
			if accept(hint) then
				leaves[#leaves + 1] = name
			end
		elseif FieldOptions.any_in(hint, accept) then
			groups[#groups + 1] = name
		end
	end
	local function by_path(a, b)
		return sorts_before(source, group_path .. "." .. a, group_path .. "." .. b)
	end
	table.sort(leaves, by_path)
	table.sort(groups, by_path)
	return leaves, groups
end

local function field_row(source, path, shape, prefix)
	local text = FieldOptions.label(source, path)
	return {
		value = path,
		text = text,
		search = (prefix or "") .. text .. " " .. path,
		search_note = shape.note,
	}
end

---@param field_meta table|nil
---@param declared table<string, true>
---@param path string
---@return string
local function section_of(field_meta, declared, path)
	local meta = field_meta and field_meta[path]
	local id = meta and meta.section or ""
	return declared[id] and id or ""
end

---@param buckets table<string, string[]>
---@param id string
---@param name string
local function bucket_add(buckets, id, name)
	local bucket = buckets[id]
	if not bucket then
		bucket = {}
		buckets[id] = bucket
	end
	bucket[#bucket + 1] = name
end

local append_group

---@param rows table[]
---@param source Source
---@param group_path string
---@param shape FieldGroup
---@param accept fun(hint: FieldShape): boolean
---@param depth integer  the header's: 0 at the top
---@param prefix string  the enclosing groups' labels, for search
function append_group(rows, source, group_path, shape, accept, depth, prefix)
	local leaves, groups = group_children(source, group_path, shape, accept)
	if #leaves == 0 and #groups == 0 then
		return
	end
	local text = FieldOptions.label(source, group_path)
	rows[#rows + 1] = { value = group_path, path = group_path, text = text, group = true, depth = depth, child = depth > 0 or nil }
	prefix = prefix .. text .. " "

	local field_meta = source.field_meta
	local sections = source.sections

	local declared = {}
	for i = 1, (sections and #sections or 0) do
		declared[sections[i].id] = true
	end

	local buckets, group_buckets = {}, {}
	for i = 1, #leaves do
		bucket_add(buckets, section_of(field_meta, declared, group_path .. "." .. leaves[i]), leaves[i])
	end
	for i = 1, #groups do
		bucket_add(group_buckets, section_of(field_meta, declared, group_path .. "." .. groups[i]), groups[i])
	end

	local order = { { id = "" } }
	for i = 1, (sections and #sections or 0) do
		order[#order + 1] = sections[i]
	end

	local populated = 0
	for i = 1, #order do
		local id = order[i].id
		if (buckets[id] and #buckets[id] > 0) or group_buckets[id] then
			populated = populated + 1
		end
	end

	for i = 1, #order do
		local section = order[i]
		local bucket = buckets[section.id] or {}
		local sub_groups = group_buckets[section.id]
		if #bucket > 0 or sub_groups then
			local leaf_depth, leaf_prefix = depth + 1, prefix
			local folds = section.id ~= "" and section_folds(source, group_path, section)
			if section.id ~= "" and (folds or populated > 1) then
				local label = section.label or section.id
				if folds then

					rows[#rows + 1] = { path = group_path .. "#" .. section.id, text = label, group = true, child = true, depth = depth + 1 }
					leaf_depth, leaf_prefix = depth + 2, prefix .. label .. " "
				else
					rows[#rows + 1] = { text = label, section = true, child = true, depth = depth + 1 }
				end
			end
			for b = 1, #bucket do
				local row = field_row(source, group_path .. "." .. bucket[b], shape[bucket[b]], leaf_prefix)
				row.child = true
				row.depth = leaf_depth
				rows[#rows + 1] = row
			end

			local last_heading = nil
			for g = 1, (sub_groups and #sub_groups or 0) do
				local name = sub_groups[g]
				local path = group_path .. "." .. name
				local meta = field_meta and field_meta[path]
				local heading = meta and meta.heading
				if heading and heading ~= last_heading then
					rows[#rows + 1] = { text = heading, section = true, child = true, depth = leaf_depth }
				end
				last_heading = heading
				append_group(rows, source, path, shape[name], accept, leaf_depth, leaf_prefix)
			end
		end
	end
end

function FieldOptions.build(source_id, accept)
	local source = source_id and Registry.get(source_id)
	local out = {}
	if not (source and source.fields) then
		return out
	end

	local names = {}
	for name in pairs(source.fields) do
		names[#names + 1] = name
	end
	table.sort(names, function(a, b)
		return sorts_before(source, a, b)
	end)

	for n = 1, #names do
		local name = names[n]
		local hint = source.fields[name]
		if FieldOptions.is_group(hint) then
			append_group(out, source, name, hint, accept, 0, "")
		elseif accept(hint) then
			local row = field_row(source, name, hint)
			row.depth = 0
			out[#out + 1] = row
		end
	end
	return out
end

function FieldOptions.any_in(group, accept)
	for _, hint in pairs(group) do
		if FieldOptions.is_group(hint) then
			if FieldOptions.any_in(hint, accept) then
				return true
			end
		elseif accept(hint) then
			return true
		end
	end
	return false
end

function FieldOptions.any(source, accept)
	return source ~= nil and source.fields ~= nil and FieldOptions.any_in(source.fields, accept)
end

function FieldOptions.type_accepts(target_type, prim)
	if target_type == "number" then
		return prim == "number" or prim == "integer"
	elseif target_type == "text" then
		return prim == "string" or prim == "number" or prim == "integer"
	elseif target_type == "bool" then

		return prim == "boolean"
	elseif target_type == "color" then

		return prim == "argb"
	elseif target_type == "material" then

		return prim == "material"
	elseif target_type == "operand" then

		return prim == "string" or prim == "number" or prim == "integer" or prim == "boolean"
	end
	return false
end

local accept_by_type = {}

function FieldOptions.accept_for(target_type)
	local accept = accept_by_type[target_type]
	if not accept then
		accept = function(hint)
			return FieldOptions.type_accepts(target_type, DataTypes.type_of(hint))
		end
		accept_by_type[target_type] = accept
	end
	return accept
end

local fields_by_source = setmetatable({}, { __mode = "k" })

function FieldOptions.fields(source_id, target_type)
	local source = source_id and Registry.get(source_id)
	if not source then
		return FieldOptions.build(source_id, FieldOptions.accept_for(target_type))
	end
	local by_type = fields_by_source[source]
	if not by_type then
		by_type = {}
		fields_by_source[source] = by_type
	end
	local options = by_type[target_type]
	if not options then
		options = FieldOptions.build(source_id, FieldOptions.accept_for(target_type))
		by_type[target_type] = options
	end
	return options
end

function FieldOptions.has_any(source, target_type)
	return FieldOptions.any(source, FieldOptions.accept_for(target_type))
end

---@type table<string, FormModeId>
local MODE_OF_CATEGORY = { controls = "controls", signals = "signals" }

function FieldOptions.source_mode(source_id)
	local source = source_id and Registry.get(source_id)
	return source and MODE_OF_CATEGORY[source.category] or "source"
end

function FieldOptions.is_source_mode(mode)
	return mode == "source" or MODE_OF_CATEGORY[mode] ~= nil
end

local sources_by_key = {}
local sources_version = nil

local function category_in_mode(category, mode)
	if mode == nil then
		return true
	end
	return (MODE_OF_CATEGORY[category] or "source") == mode
end

function FieldOptions.sources(target_type, mode)
	local version = Registry.version()
	if version ~= sources_version then
		sources_by_key, sources_version = {}, version
	end
	local key = (target_type or "") .. "|" .. (mode or "")
	local cached = sources_by_key[key]
	if cached then
		return cached
	end
	local grouped = Registry.by_category()
	local cats = {}
	for cat, list in pairs(grouped) do
		if category_in_mode(cat, mode) then

			local compatible = {}
			for i = 1, #list do
				if not target_type or FieldOptions.has_any(list[i], target_type) then
					compatible[#compatible + 1] = list[i]
				end
			end
			if #compatible > 0 then
				table.sort(compatible, function(a, b)
					local order_a, order_b = a.order or math.huge, b.order or math.huge
					if order_a ~= order_b then
						return order_a < order_b
					end
					return (a.label or a.id) < (b.label or b.id)
				end)
				grouped[cat] = compatible
				cats[#cats + 1] = cat
			end
		end
	end
	table.sort(cats)

	local tiered = #cats > 1
	local out = {}
	for c = 1, #cats do
		local list = grouped[cats[c]]
		if tiered then
			out[#out + 1] = { value = cats[c], text = mod:localize("data_category_" .. cats[c]), group = true }
		end
		for i = 1, #list do
			out[#out + 1] =
				{ value = list[i].id, text = list[i].label or list[i].id, search = (list[i].label or "") .. " " .. list[i].id, child = tiered or nil }
		end
	end
	sources_by_key[key] = out
	return out
end

function FieldOptions.any_source(target_type, mode)
	for _, source in pairs(Registry.all()) do
		if category_in_mode(source.category or "misc", mode) and FieldOptions.has_any(source, target_type) then
			return true
		end
	end
	return false
end

function FieldOptions.first_value(options)
	for i = 1, #options do
		if options[i].value ~= nil and not options[i].group then
			return options[i].value
		end
	end
	return nil
end

function FieldOptions.kept_value(options, current)
	for i = 1, #options do
		if options[i].value ~= nil and not options[i].group and options[i].value == current then
			return current
		end
	end
	return FieldOptions.first_value(options)
end

local VALUE_TEXT_MAX = 40
local VALUE_TEXT_DEPTH = 4
local TRUE_TEXT = mod:localize("variable_value_true")
local FALSE_TEXT = mod:localize("variable_value_false")

---@param value any
---@param depth integer? -- nesting level, internal; callers omit it
---@return string
function FieldOptions.value_text(value, depth)
	local value_type = type(value)
	if value_type == "number" then
		return Format.number(value)
	elseif value_type == "boolean" then
		return value and TRUE_TEXT or FALSE_TEXT
	elseif value_type == "string" then
		local clipped = mod.dl.utf8.clip(value, VALUE_TEXT_MAX)
		return clipped ~= value and (clipped .. "...") or value
	elseif value_type == "table" and #value > 0 then
		depth = (depth or 0) + 1
		if depth > VALUE_TEXT_DEPTH then
			return "{ ... }"
		end
		local parts = {}
		for i = 1, #value do
			local text = FieldOptions.value_text(value[i], depth)
			parts[i] = text ~= "" and text or "?"
		end
		return "{ " .. table.concat(parts, ", ") .. " }"
	end
	return ""
end

mod.hud_studio_field_options = FieldOptions

return FieldOptions
