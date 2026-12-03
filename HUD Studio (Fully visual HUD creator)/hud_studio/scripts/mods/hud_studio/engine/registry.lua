---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_source_registry then
	return mod.hud_studio_source_registry
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local type = type

---@alias SourceKind "pull"|"event"

---@class Source
---@field id string                       key code binds by, and the accessor key (e.g. "health")
---@field kind SourceKind              "pull" reads state each frame; "event" subscribes + accumulates
---@field category string?                top-level grouping for the editor's cascading dropdown (e.g. "player")
---@field label string?                   human name for the dropdown / palette
---@field order number?                   position among its category's sources in the dropdown: lower first, any ordered source ahead of an unordered one, label breaks ties
---@field fields FieldGroup?             the declared shape: what the Field dropdown and code palette list
---@field sections FieldSection[]?        Field-dropdown headings, in order; unsectioned leaves list first
---@field folded_sections table<string, true>?  "<group>#<section id>" folds; overrides FieldSection.group (players.lua)
---@field field_meta table<string, FieldMeta>?  overrides by field path, checked against `fields` at register
---@field example string?                 example expression, for the code palette
---@field hand_written_docs boolean?      tools/script-parts/gen_source_docs.lua skips it; its page in scripts/docs/sources is written by hand
---@field setup fun(bus: any)?            event sources: subscribe here (mission start)
---@field teardown fun()?                 event sources: unsubscribe here (mission end)
---@field resolve fun(ctx: Context): table  produce this source's value table (fields -> values)

---@class SourceRegistry
local Registry = {}

---@type table<string, Source>
local sources = {}
local version = 0

---@type table<string, { source: string, group: string|nil }>
local aliases = {}

local resolved = {}
local resolved_at = {}
local resolved_frame = -1
local resolved_serial = 0
---@type Context?
local current_ctx = nil

---@param source Source
function Registry.register(source)
	DataTypes.validate_fields(source.id, source.fields, source.field_meta, source.sections)
	sources[source.id] = source
	version = version + 1
end

---@param id string
---@param source_id string
---@param group string|nil
function Registry.alias(id, source_id, group)
	aliases[id] = { source = source_id, group = group }
end

---@return integer
function Registry.version()
	return version
end

---@param id string
---@return Source?
function Registry.get(id)
	return sources[id]
end

---@return table<string, Source>
function Registry.all()
	return sources
end

---@param frame_id number
---@param ctx Context
function Registry.begin_frame(frame_id, ctx)

	ctx.frame_id = frame_id
	current_ctx = ctx
	if frame_id ~= resolved_frame then
		resolved_frame = frame_id
		resolved_serial = resolved_serial + 1
	end
end

---@param id string
---@return table? values
function Registry.resolve(id)
	if resolved_at[id] == resolved_serial then
		return resolved[id]
	end

	local source = sources[id]
	if not source then
		local alias = aliases[id]
		local values = alias and Registry.resolve(alias.source)
		if values and alias.group then
			return values[alias.group]
		end
		return values
	end
	if not current_ctx then
		return nil
	end

	local values = source.resolve(current_ctx)
	resolved[id], resolved_at[id] = values, resolved_serial
	return values
end

---@param id string
---@param field string
---@return any
function Registry.resolve_field(id, field)
	local value = Registry.resolve(id)
	if not value then
		return nil
	end
	if not string.find(field, ".", 1, true) then
		return value[field]
	end
	for segment in string.gmatch(field, "[^.]+") do
		if type(value) ~= "table" then
			return nil
		end
		value = value[segment]
	end
	return value
end

---@param field string
---@return string|string[]|nil
function Registry.compile_field(field)
	if type(field) ~= "string" then
		return nil
	end
	if not string.find(field, ".", 1, true) then
		return field
	end
	local segments = {}
	for segment in string.gmatch(field, "[^.]+") do
		segments[#segments + 1] = segment
	end
	return segments
end

---@param id string
---@param compiled string|string[]|nil
---@return any
function Registry.resolve_compiled(id, compiled)
	if compiled == nil then
		return nil
	end
	local value = Registry.resolve(id)
	if value == nil then
		return nil
	end
	if type(compiled) == "string" then
		return value[compiled]
	end
	for i = 1, #compiled do
		if type(value) ~= "table" then
			return nil
		end
		value = value[compiled[i]]
		if value == nil then
			return nil
		end
	end
	return value
end

local leaf_entries = {}
local leaf_entries_version = -1

---@class LeafEntry
---@field shape FieldShape
---@field resolve fun(group: table, options: table<string, string>): any
---@field parent string|string[]|nil  the parent group's path, compiled; nil for a top-level leaf

---@param id string
---@param field string
---@return LeafEntry|false
function Registry.leaf_options(id, field)
	if leaf_entries_version ~= version then
		leaf_entries, leaf_entries_version = {}, version
	end
	local by_field = leaf_entries[id]
	if not by_field then
		by_field = {}
		leaf_entries[id] = by_field
	end
	local entry = by_field[field]
	if entry ~= nil then
		return entry
	end
	entry = false
	local source = sources[id]
	local shape = source and type(field) == "string" and DataTypes.shape_at(source.fields, field)
	if DataTypes.is_leaf(shape) and shape.options and shape.resolve then
		local parent = string.match(field, "^(.*)%.[^.]+$")
		entry = { shape = shape, resolve = shape.resolve, parent = parent and Registry.compile_field(parent) }
	end
	by_field[field] = entry
	return entry
end

---@param id string
---@param entry LeafEntry
---@param interned table<string, string>
---@return any
function Registry.resolve_leaf(id, entry, interned)
	local group
	if entry.parent then
		group = Registry.resolve_compiled(id, entry.parent)
	else
		group = Registry.resolve(id)
	end
	if type(group) ~= "table" then
		return nil
	end
	return entry.resolve(group, interned)
end

local group_shapes = setmetatable({}, { __mode = "k" })

---@param group table
---@param shape FieldGroup|nil
function Registry.describe_group(group, shape)
	group_shapes[group] = shape
end

---@param group any
---@param leaf string
---@param options table<string, string>|nil
---@return any
function Registry.with_options(group, leaf, options)
	if type(group) ~= "table" then
		return nil
	end
	local fields = group_shapes[group]
	local shape = fields and fields[leaf]
	if not (DataTypes.is_leaf(shape) and shape.options and shape.resolve) then
		return group[leaf]
	end
	return shape.resolve(group, DataTypes.intern_options(shape, type(options) == "table" and options or nil))
end

---@return table<string, Source[]>
function Registry.by_category()
	local grouped = {}
	for _, source in pairs(sources) do
		local category = source.category or "misc"
		grouped[category] = grouped[category] or {}
		grouped[category][#grouped[category] + 1] = source
	end
	return grouped
end

mod.hud_studio_source_registry = Registry

return Registry
