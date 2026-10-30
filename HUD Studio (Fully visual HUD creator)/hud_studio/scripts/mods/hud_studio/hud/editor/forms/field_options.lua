
local mod = get_mod("hud_studio")

if mod.hud_studio_field_options then
	return mod.hud_studio_field_options
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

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

local function sorts_before(source, a, b)
	local field_meta = source.field_meta
	local order_a = field_meta and field_meta[a] and field_meta[a].order or math.huge
	local order_b = field_meta and field_meta[b] and field_meta[b].order or math.huge
	if order_a ~= order_b then
		return order_a < order_b
	end
	return FieldOptions.label(source, a) < FieldOptions.label(source, b)
end

local function group_leaves(source, group_name, shape, accept)
	local names = {}
	for name, hint in pairs(shape) do
		if accept(hint) then
			names[#names + 1] = name
		end
	end
	table.sort(names, function(a, b)
		return sorts_before(source, group_name .. "." .. a, group_name .. "." .. b)
	end)
	return names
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

local function leaf_row(source, group_name, leaf, shape)
	local row = field_row(source, group_name .. "." .. leaf, shape, FieldOptions.label(source, group_name) .. " ")
	row.child = true
	return row
end

local function group_rows(source, group_name, shape, accept)
	local leaves = group_leaves(source, group_name, shape, accept)
	local field_meta = source.field_meta
	local sections = source.sections

	local declared = {}
	for i = 1, (sections and #sections or 0) do
		declared[sections[i].id] = true
	end

	local buckets = {}
	for i = 1, #leaves do
		local meta = field_meta and field_meta[group_name .. "." .. leaves[i]]
		local id = meta and meta.section or ""
		if not declared[id] then
			id = ""
		end
		buckets[id] = buckets[id] or {}
		local bucket = buckets[id]
		bucket[#bucket + 1] = leaves[i]
	end

	local order = { { id = "" } }
	local sections = source.sections
	for i = 1, (sections and #sections or 0) do
		order[#order + 1] = sections[i]
	end

	local rows = {}
	for i = 1, #order do
		local section = order[i]
		local bucket = buckets[section.id]
		if bucket then
			if section.id ~= "" then
				rows[#rows + 1] = { text = section.label or section.id, section = true, child = true }
			end
			for b = 1, #bucket do
				rows[#rows + 1] = leaf_row(source, group_name, bucket[b], shape[bucket[b]])
			end
		end
	end
	return rows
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
			local rows = group_rows(source, name, hint, accept)
			if #rows > 0 then
				out[#out + 1] = { value = name, text = FieldOptions.label(source, name), group = true }
				for r = 1, #rows do
					out[#out + 1] = rows[r]
				end
			end
		elseif accept(hint) then
			out[#out + 1] = field_row(source, name, hint)
		end
	end
	return out
end

function FieldOptions.any(source, accept)
	if not (source and source.fields) then
		return false
	end
	for _, hint in pairs(source.fields) do
		if FieldOptions.is_group(hint) then
			for _, leaf in pairs(hint) do
				if accept(leaf) then
					return true
				end
			end
		elseif accept(hint) then
			return true
		end
	end
	return false
end

function FieldOptions.type_accepts(target_type, prim)
	if target_type == "number" then
		return prim == "number" or prim == "integer"
	elseif target_type == "text" then
		return prim == "string" or prim == "number" or prim == "integer"
	elseif target_type == "bool" then

		return prim == "boolean"
	elseif target_type == "color" then

		return prim == "rgba"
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

mod.hud_studio_field_options = FieldOptions

return FieldOptions
