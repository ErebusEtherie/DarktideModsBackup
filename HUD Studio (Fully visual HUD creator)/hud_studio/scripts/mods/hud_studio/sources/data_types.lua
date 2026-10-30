---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_data_types then
	return mod.hud_studio_data_types
end

---@alias DataType "number"|"integer"|"string"|"material"|"boolean"|"rgba"
---@alias DataTypeExtended "%"

---@class FieldShape
---@field type DataType       the primitive the editor filters + binds on
---@field note string|nil        developer-facing description
---@field range_hint string|nil        developer-facing description
---@field dictionary string|nil       the id list a fixed value compared against this leaf is picked from (see DataTypes.id_field)
---@field local_only boolean|nil       reads a constant default on any slot but the local player's (see DataTypes.local_field)
---@field long string|nil       the generated docs' full description (tools/gen_source_docs.lua)
---@field example string|nil       a code-binding snippet reading this leaf, for the generated docs

---@class FieldSpec
---@field short string       one line: the dropdown search note and the IDE docs tree's description
---@field long string|nil       full description, for the generated docs
---@field example string|nil       code-binding snippet, for the generated docs; `[[ ]]` for several lines
---@field range string|nil       the values it can hold, for the generated docs ("0 .. 1", "left | right"); defaults to the type's RANGE
---@field local_only boolean|nil       see DataTypes.local_field
---@field dictionary string|nil       see DataTypes.id_field

local DataTypes = {}

local VALID = {
	number = true, 
	integer = true, 
	string = true,

	material = true,
	boolean = true,

	rgba = true,
}

local VALID_EXTENDED = {
	["%"] = "number",
}

local RANGE = {
	number = "0.0 .. n", 
	integer = "0 .. n", 
	string = "string | nil",

	material = "string | nil",
	boolean = "true | false",

	rgba = "{ a, r, g, b }",
	["%"] = "0 .. 100",
}

DataTypes.VALID = VALID

---@param type DataType | DataTypeExtended
---@param note string|nil
---@param range string|nil
---@return FieldShape
function DataTypes.field(type, note, range)
	local range_hint = range or RANGE[type] or ""

	if not VALID[type] and VALID_EXTENDED[type] then
		type = VALID_EXTENDED[type]
	end

	if not VALID[type] then
		mod.dl.log.error(
			"hud_studio data source declared unknown field type '%s' (note: %s)",
			tostring(type),
			tostring(note)
		)
	end

	return { type = type, note = note, range_hint = range or range_hint }
end

---@param type DataType | DataTypeExtended
---@param note string|nil
---@param range string|nil
---@return FieldShape
function DataTypes.local_field(type, note, range)
	local shape = DataTypes.field(type, (note or ""), range)
	shape.local_only = true
	return shape
end

---@param dictionary string
---@param note string|nil
---@return FieldShape
function DataTypes.id_field(dictionary, note)
	local shape = DataTypes.field("string", note)
	shape.dictionary = dictionary
	return shape
end

---@param dictionary string
---@param note string|nil
---@return FieldShape
function DataTypes.local_id_field(dictionary, note)
	local shape = DataTypes.local_field("string", note)
	shape.dictionary = dictionary
	return shape
end

---@param data_type DataType | DataTypeExtended
---@return fun(spec: FieldSpec): FieldShape
local function typed(data_type)
	return function(spec)
		if type(spec) ~= "table" or type(spec.short) ~= "string" then
			mod.dl.log.error("hud_studio %s field declared without a `short` description", data_type)
			spec = type(spec) == "table" and spec or {}
		end
		local shape = DataTypes.field(data_type, spec.short, spec.range)
		shape.long = spec.long
		shape.example = spec.example
		shape.local_only = spec.local_only or nil
		shape.dictionary = spec.dictionary
		return shape
	end
end

DataTypes.boolean = typed("boolean")

DataTypes.number = typed("number")

DataTypes.integer = typed("integer")

DataTypes.string = typed("string")

DataTypes.percent = typed("%")

DataTypes.material = typed("material")

DataTypes.rgba = typed("rgba")

---@param dictionary string
---@param shape DataTypeSpecShape
---@return FieldShape
DataTypes.id = function(dictionary, shape)
	local shape = DataTypes.string(shape)
	shape.dictionary = dictionary
	return shape
end

---@param v any
---@return boolean
function DataTypes.is_leaf(v)
	return type(v) == "table" and v.type ~= nil
end

---@param shape any
---@return DataType|nil
function DataTypes.type_of(shape)
	if DataTypes.is_leaf(shape) then
		return shape.type
	end
	return nil
end

---@param id string
---@param fields table<string, any>|nil
---@param field_meta table<string, {label: string?, section: string?, order: number?}>|nil
---@param sections { id: string, label: string }[]|nil
function DataTypes.validate_fields(id, fields, field_meta, sections)
	if not fields then
		return
	end
	local declared_section = {}
	for i = 1, (sections and #sections or 0) do
		declared_section[sections[i].id] = true
	end
	for path, meta in pairs(field_meta or {}) do
		if meta.section and not declared_section[meta.section] then
			mod.dl.log.error(
				"source '%s' field_meta '%s' names section '%s', which no provider declares",
				id,
				path,
				tostring(meta.section)
			)
		end
		local group, leaf = path:match("^([^.]+)%.(.+)$")
		local target = group and (type(fields[group]) == "table" and fields[group][leaf]) or fields[path]
		if target == nil then
			mod.dl.log.error("source '%s' field_meta key '%s' names no field", id, path)
		end
	end
	for name, shape in pairs(fields) do
		if DataTypes.is_leaf(shape) then

		elseif type(shape) == "table" then

			for leaf_name, leaf in pairs(shape) do
				if not DataTypes.is_leaf(leaf) then
					mod.dl.log.error(
						"source '%s' field '%s.%s' is not a declared type -- use DataTypes.field(...)",
						id,
						name,
						leaf_name
					)
				end
			end
		else
			mod.dl.log.error("source '%s' field '%s' is not a declared type -- use DataTypes.field(...)", id, name)
		end
	end
end

mod.hud_studio_data_types = DataTypes
return DataTypes
