---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_condition_fields then
	return mod.hud_studio_condition_fields
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local Dictionary = mod:core(mod.hud_studio_dictionary, "sources/dictionary")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

local cap_first = Bindings.cap_first
local get_binding = Bindings.get
local field_mode_spec = Bindings.field_mode_spec
local mode_control = Bindings.mode_control
local binding_error = Bindings.error
local type_has_any_source = FieldOptions.any_source
local source_controls = Rows.source_controls

---@class ConditionFields
local ConditionFields = {}

---@return table|nil spec
function ConditionFields.spec(node, field)
	if not (node and field) then
		return nil
	end

	if field == Visibility.FIELD then
		return Visibility.node_conditions(node)
	end
	local rec = get_binding(node, field)
	return rec and rec.kind == "conditions" and rec.conditions or nil
end

---@param slot "lhs"|"rhs"|"rhs2"
---@return BindingCursor
local function condition_operand_cursor(spec, row_index, slot)
	return {
		get = function()
			local row = spec.rows[row_index]
			return row and row[slot]
		end,
		ensure = function()
			local row = spec.rows[row_index]
			local rec = row[slot]
			if not rec then
				rec = { kind = "fixed" }
				row[slot] = rec
			end
			return rec
		end,
	}
end

local OPERAND_SLOTS = { "lhs", "rhs", "rhs2" }

local DICTIONARY_EXTRA_W = 150
local NO_OPTIONS = {}

local LOCAL_PLAYER_SOURCE = "player_1"

---@class IdLeaf
---@field field string       dotted field path
---@field dictionary string
---@field equipped string|nil  its group's `equipped` leaf, when it has one

---@type table<table, IdLeaf[]>
local id_leaves_by_source = setmetatable({}, { __mode = "k" })

local function by_field(a, b)
	return a.field < b.field
end

---@param leaves IdLeaf[]
---@param group FieldGroup
---@param prefix string  the group's path and a dot ("" at the top)
local function collect_id_leaves(leaves, group, prefix)
	for key, shape in pairs(group) do
		if shape.dictionary then
			local equipped_shape = group.equipped
			leaves[#leaves + 1] = {
				field = prefix .. key,
				dictionary = shape.dictionary,
				equipped = DataTypes.is_leaf(equipped_shape) and prefix .. "equipped" or nil,
			}
		elseif not DataTypes.is_leaf(shape) then
			collect_id_leaves(leaves, shape, prefix .. key .. ".")
		end
	end
end

---@return IdLeaf[]
local function id_leaves(source)
	local leaves = id_leaves_by_source[source]
	if leaves then
		return leaves
	end
	leaves = {}
	collect_id_leaves(leaves, source.fields or NO_OPTIONS, "")

	table.sort(leaves, by_field)
	id_leaves_by_source[source] = leaves
	return leaves
end

---@type DictionaryEquipped
local equipped = { ids = {}, kinds = {}, count = 0 }

---@param source_id string
---@return DictionaryEquipped
local function read_equipped(source_id)
	local source = Registry.get(source_id)
	local leaves = source and id_leaves(source) or NO_OPTIONS
	local count = 0
	for i = 1, #leaves do
		local leaf = leaves[i]
		local ok, id = pcall(Registry.resolve_field, source_id, leaf.field)
		if ok and leaf.equipped then
			local read, held = pcall(Registry.resolve_field, source_id, leaf.equipped)
			ok = read and held ~= false
		end
		if ok and type(id) == "string" and id ~= "" then
			count = count + 1
			equipped.ids[count], equipped.kinds[count] = id, leaf.dictionary
		end
	end
	equipped.count = count
	return equipped
end

---@param slot "lhs"|"rhs"|"rhs2"
---@return FormOption[] options
local function dictionary_options(spec, row_index, slot)
	local row = spec.rows[row_index]
	for i = 1, row and #OPERAND_SLOTS or 0 do
		local other = OPERAND_SLOTS[i]
		local binding = other ~= slot and row[other] or nil
		if binding and binding.kind == "source" then
			local shape = Bindings.source_field_hint(Registry.get(binding.source), binding.field)
			if shape and shape.dictionary then
				return Dictionary.options(shape.dictionary, read_equipped(binding.source))
			end
			if shape and shape.type ~= "string" then
				return NO_OPTIONS
			end
		end
	end
	return Dictionary.all(read_equipped(LOCAL_PLAYER_SOURCE))
end

local function dictionary_collapsed(options, current)
	local collapsed = Dropdown.default_collapsed(options, current)
	collapsed[mod:localize("dictionary_equipped")] = nil
	return collapsed
end

---@param binding Binding|nil
---@param block Block|nil
---@return string|nil
function ConditionFields.operand_type(binding, block)
	local variable = Bindings.read_variable(binding, block)
	if variable then
		return Variables.PRIMITIVE[variable.type]
	end
	return Bindings.source_primitive(binding)
end

---@param block Block|nil
---@param host { variable: (fun(): string?)? }|nil
---@return VariableScope|nil
local function variable_scope(block, host)
	if not block then
		return nil
	end
	local owner = host and host.variable
	return {
		block = block,
		limit = owner and function()
			local _, index = Variables.find(block.variables, owner())
			return index and (index - 1) or 0
		end or nil,
	}
end

---@param slot "lhs"|"rhs"|"rhs2"
---@param threshold_slot "current"|"max"|nil
---@param host { event: integer?, variable: (fun(): string?)?, case: integer? }|nil
---@param block Block|nil  the rule list's block: whose variables the operand may read
---@return table|nil group
function ConditionFields.operand_group(node, prefix, field, spec, row_index, slot, threshold_slot, host, block)
	if not spec or not spec.rows[row_index] then
		return nil
	end
	local event_index = host and host.event
	local variable, case_index = host and host.variable, host and host.case
	local cursor = condition_operand_cursor(spec, row_index, slot)
	local slot_key = row_index .. "." .. slot

	local error_field = threshold_slot and (field .. "/" .. threshold_slot) or field
	local error_key = (node or threshold_slot) and (error_field .. "/" .. slot_key) or slot_key
	if event_index then
		error_key = "event/" .. event_index .. "/" .. slot_key
	end
	local target_type = "operand"
	local has_src = type_has_any_source(target_type)
	local scope = variable_scope(block, host)
	local mode_spec =
		field_mode_spec(node, cursor, field, target_type, true, false, has_src, false, nil, nil, nil, scope ~= nil, scope)
	local mode_get = mode_spec.get

	if slot == "lhs" then
		local stock_options = mode_spec.options
		local filtered, filtered_from = nil, nil
		mode_spec.options = function()
			local options = stock_options()
			if mode_get() == "fixed" then
				return options
			end

			if options ~= filtered_from then
				filtered_from, filtered = options, {}
				for i = 1, #options do
					if options[i].value ~= "fixed" then
						filtered[#filtered + 1] = options[i]
					end
				end
			end
			return filtered
		end
	end

	local value_get = function()
		local rec = cursor.get()
		return rec and rec.value ~= nil and tostring(rec.value) or ""
	end
	local value_set = function(v)

		cursor.ensure().value = tonumber(v) or v
	end
	local controls = {
		Control.text({
			label = mod:localize("field_label_value"),
			token = prefix .. "/conditions." .. field .. "." .. slot_key,
			hidden = function()
				return mode_get() ~= "fixed"
			end,
			get = value_get,
			set = value_set,

			dictionary = {
				searchable = true,
				popup_extra_w = DICTIONARY_EXTRA_W,
				default_collapsed = dictionary_collapsed,
				options = function()
					return dictionary_options(spec, row_index, slot)
				end,
				get = value_get,
				set = value_set,
			},
		}),
	}
	if has_src then
		local sc = source_controls(cursor, target_type, mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end
	if scope then
		controls[#controls + 1] = Bindings.variable_control(cursor, target_type, mode_get, scope)
	end

	local case_key = nil
	if variable then
		local key_id, key = nil, nil
		local suffix = "/case/" .. case_index .. "/" .. slot_key
		case_key = function()
			local id = variable()
			if id ~= key_id or key == nil then
				key_id, key = id, "variable/" .. tostring(id) .. suffix
			end
			return key
		end
	end

	controls[#controls + 1] = Rows.ide_button({
		ide_field = field,
		ide_condition_slot = slot_key,
		ide_threshold_slot = threshold_slot,
		ide_block_conditions = node == nil and threshold_slot == nil and event_index == nil and variable == nil,
		ide_block_opacity = node == nil and threshold_slot ~= nil,
		ide_block_event = event_index,
		ide_block_variable = variable,
		ide_variable_case = case_index,
		mode_get = mode_get,
		error = case_key and binding_error(nil, case_key) or binding_error(node, error_key),
	})

	local group = Rows.group(field, cap_first(slot), mode_control(mode_spec), controls)
	group.slot = slot_key
	return group
end

---@param binding Binding|nil
---@return boolean
function ConditionFields.operand_empty(binding)
	if Schema.is_resolved(binding) then
		return false
	end
	local v = binding and binding.value
	return v == nil or tostring(v) == ""
end

---@param binding Binding|nil
---@param block Block|nil
---@return string
function ConditionFields.operand_summary(binding, block)
	local kind = binding and binding.kind
	if kind == "variable" then
		local variable = Bindings.read_variable(binding, block)
		local name = variable and (variable.label or variable.id)
			or mod:localize("field_variable_missing", tostring(binding.variable))
		return mod:localize("field_mode_variable") .. "  " .. name
	end
	if kind == "source" then

		local source = Registry.get(binding.source)
		local source_id = binding.source
		local player_slot = type(source_id) == "string" and string.match(source_id, "^player_(%d)$")
		local summary = player_slot and ("P" .. player_slot)
			or source_id == "player_spectated" and "SP"
			or source and (source.label or source.id)
			or "?"
		local field = type(binding.field) == "string" and binding.field or nil
		local parent = field and FieldOptions.parent_label(source, field)
		if parent then
			summary = summary .. "  " .. parent
		end
		return summary .. "  " .. (field and FieldOptions.label(source, field) or "?")
	elseif kind == "code" then
		return mod:localize("field_mode_code")
	end
	return ConditionFields.operand_empty(binding) and "" or tostring(binding.value)
end

mod.hud_studio_condition_fields = ConditionFields

return ConditionFields
