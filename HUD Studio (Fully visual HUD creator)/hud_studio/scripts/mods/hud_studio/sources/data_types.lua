---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_data_types then
	return mod.hud_studio_data_types
end

---@alias DataType "number"|"integer"|"string"|"material"|"boolean"|"argb"
---@alias DataTypeExtended "%"

---@class FieldShape
---@field type DataType       the primitive the editor filters + binds on
---@field note string|nil        developer-facing description
---@field range_hint string|nil        developer-facing description
---@field dictionary string|nil       the id list a fixed value compared against this leaf is picked from (see DataTypes.id_field)
---@field local_only boolean|nil       reads a constant default on any slot but the local player's (see DataTypes.local_field)
---@field long string|nil       the generated docs' full description (tools/gen_source_docs.lua)
---@field example string|nil       a code-binding snippet reading this leaf, for the generated docs

---@class FieldGroup
---@field [string] FieldShape|FieldGroup

---@class FieldSection
---@field id string
---@field label string
---@field group boolean|nil  draw as a folding sub-menu instead of a flat heading (paths unchanged)

---@class FieldMeta
---@field label string|nil              shown instead of the localized key
---@field section string|nil            the FieldSection id it sits under
---@field order number|nil              sorts ahead of the label, lower first
---@field heading string|nil            a subgroup only: a flat heading drawn above it when it differs from the previous subgroup's (talents' Base Auras / Talent Tree Auras); keep same-heading subgroups adjacent by `order`
---@field hand_written_docs boolean|nil a group whose docs page is written by hand

---@class FieldSpec
---@field short string       one line: the dropdown search note and the IDE docs tree's description
---@field long string|nil       full description, for the generated docs
---@field example string|nil       code-binding snippet, for the generated docs; `[[ ]]` for several lines
---@field range string|nil       the values it can hold, for the generated docs ("0 .. 1", "left | right"); defaults to the type's RANGE
---@field local_only boolean|nil       see DataTypes.local_field
---@field dictionary string|nil       see DataTypes.id_field
---@field options LeafOption[]|nil       static enum axes a binding picks (shape, fill...); needs `resolve`
---@field remote_options LeafOption[]|nil  what player_2..4 offer instead (no buffs arrive for a teammate, so no state-driven choices); sources/players.lua swaps it in
---@field resolve (fun(group: table, options: table<string, string>): any)|nil  the leaf's value for an interned options table, off its parent group's resolved table

---@class LeafOption
---@field id string
---@field loc string|nil  the loc-key stem, when two leaves share an id but not its wording
---@field choices string[]|nil  nil on a `text` option
---@field picker string|nil  a text option's lookup beside the box (rows.lua PICKERS key)
---@field text boolean|nil  free text (a buff ID) instead of a choice
---@field default string
---@field labels table<string, string>|nil  choice -> shown text, for a long generated list; else the loc keys
---@field previews table<string, table>|nil  choice -> a placeholder material descriptor; set = the picker is a grid of them
---@field refresh fun()|nil  re-points previews that follow live state; called each time the picker lists

local DataTypes = {}

local VALID = {
	number = true, 
	integer = true, 
	string = true,

	material = true,
	boolean = true,

	argb = true,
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

	argb = "{ a, r, g, b }",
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
		shape.options = spec.options
		shape.remote_options = spec.remote_options
		shape.resolve = spec.resolve
		return shape
	end
end

DataTypes.boolean = typed("boolean")

DataTypes.number = typed("number")

DataTypes.integer = typed("integer")

DataTypes.string = typed("string")

DataTypes.percent = typed("%")

DataTypes.material = typed("material")

DataTypes.argb = typed("argb")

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

---@param fields FieldGroup|nil
---@param path string
---@return FieldShape|FieldGroup|nil
function DataTypes.shape_at(fields, path)
	local shape = fields
	for segment in string.gmatch(path, "[^.]+") do
		if type(shape) ~= "table" or DataTypes.is_leaf(shape) then
			return nil
		end
		shape = shape[segment]
	end
	return shape
end

DataTypes.TEXT_OPTION_MAX = 128

---@param axis LeafOption
---@param choice any
---@return string|nil
local function normalize_choice(axis, choice)
	if type(choice) ~= "string" then
		return nil
	end
	if axis.text then
		choice = choice:match("^%s*(.-)%s*$")
		if #choice > DataTypes.TEXT_OPTION_MAX or choice:find("[,=]") then
			return nil
		end
		return choice
	end
	local choices = axis.choices
	for i = 1, #choices do
		if choices[i] == choice then
			return choice
		end
	end
	return nil
end

local interned_by_key = {}

local interned_by_saved = setmetatable({}, { __mode = "k" })

---@param shape FieldShape
---@param saved table<string, string>|nil
---@return table<string, string>|nil
function DataTypes.intern_options(shape, saved)
	local axes = shape.options
	if not axes then
		return nil
	end
	local memo_key = saved or shape
	local memo = interned_by_saved[memo_key]
	if memo and memo[1] == shape then
		return memo[2]
	end
	local full, parts = {}, {}
	for i = 1, #axes do
		local axis = axes[i]
		local choice = normalize_choice(axis, saved and saved[axis.id]) or axis.default
		full[axis.id] = choice
		parts[i] = axis.id .. "=" .. choice
	end
	local key = table.concat(parts, ",")
	local interned = interned_by_key[key]
	if not interned then
		interned = full
		interned_by_key[key] = interned
	end
	interned_by_saved[memo_key] = { shape, interned }
	return interned
end

---@param shape FieldShape|nil
---@param options table<string, string>|nil
---@return table<string, string>|nil
function DataTypes.clean_options(shape, options)
	local axes = shape and shape.options
	if not (axes and options) then
		return nil
	end
	local out = nil
	for i = 1, #axes do
		local axis = axes[i]
		local choice = normalize_choice(axis, options[axis.id])
		if choice ~= nil and choice ~= axis.default then
			out = out or {}
			out[axis.id] = choice
		end
	end
	return out
end

---@type LeafOption[]
DataTypes.VARIANT_OPTIONS = { { id = "variant", choices = { "detailed", "simple" }, default = "detailed" } }

---@param group table
---@param options table<string, string>
---@return string|nil
function DataTypes.resolve_icon_variant(group, options)
	if options.variant == "simple" then
		return group._icon_small
	end
	return group.icon
end

DataTypes.MAX_LEAF_OPTIONS = 4

---@param id string
---@param path string
---@param shape FieldShape
local function check_options(id, path, shape)
	local axes = shape.options
	if not axes then
		return
	end
	if type(shape.resolve) ~= "function" then
		mod.dl.log.error("source '%s' field '%s' declares options without a resolve function", id, path)
	end
	if #axes > DataTypes.MAX_LEAF_OPTIONS then
		mod.dl.log.error(
			"source '%s' field '%s' declares %d options; the editor shows %d",
			id,
			path,
			#axes,
			DataTypes.MAX_LEAF_OPTIONS
		)
	end
	for i = 1, #axes do
		local axis = axes[i]
		if normalize_choice(axis, axis.default) ~= axis.default then
			mod.dl.log.error(
				"source '%s' field '%s' option '%s' default '%s' is not one of its choices",
				id,
				path,
				tostring(axis.id),
				tostring(axis.default)
			)
		end
	end
end

---@param id string
---@param group table
---@param prefix string  the group's path and a dot ("" at the top)
local function check_group(id, group, prefix)
	for name, shape in pairs(group) do
		if DataTypes.is_leaf(shape) then

			check_options(id, prefix .. name, shape)
		elseif type(shape) == "table" then
			check_group(id, shape, prefix .. name .. ".")
		else
			mod.dl.log.error(
				"source '%s' field '%s%s' is not a declared type -- use DataTypes.field(...)",
				id,
				prefix,
				name
			)
		end
	end
end

---@param id string
---@param fields table<string, any>|nil
---@param field_meta table<string, FieldMeta>|nil
---@param sections FieldSection[]|nil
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
		if DataTypes.shape_at(fields, path) == nil then
			mod.dl.log.error("source '%s' field_meta key '%s' names no field", id, path)
		end
	end
	check_group(id, fields, "")
end

mod.hud_studio_data_types = DataTypes
return DataTypes
