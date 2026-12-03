---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_form_bindings then
	return mod.hud_studio_form_bindings
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")

---@class Bindings
local Bindings = {}

local _form_block = nil

local source_field_options = FieldOptions.fields
local first_field_value = FieldOptions.first_value
local source_options = FieldOptions.sources
local type_has_any_source = FieldOptions.any_source

local function cap_first(s)
	return (s:gsub("^%l", string.upper))
end

local function ensure_values(node)
	node.values = node.values or {}
	return node.values
end

local function shape_prim(shape)
	return DataTypes.type_of(shape)
end

local function source_field_hint(source, field_path)
	if not (source and source.fields and field_path) then
		return nil
	end
	return DataTypes.shape_at(source.fields, field_path)
end

---@param binding Binding|nil
---@return string|nil
local function source_primitive(binding)
	if not binding or binding.kind ~= "source" then
		return nil
	end
	return shape_prim(source_field_hint(Registry.get(binding.source), binding.field))
end

---@param binding Binding|nil
---@param block Block|nil
---@return VariableData|nil
local function read_variable(binding, block)
	if not (binding and binding.kind == "variable" and block) then
		return nil
	end
	if binding.scope == "group" then
		return Variables.find(Bindings.group_variables(block), binding.variable)
	end
	return Variables.find(block.variables, binding.variable)
end

---@return BindingCursor
local function field_cursor(node, field)
	return {
		get = function()
			local value = node.callbacks and node.callbacks.value
			return value and value[field]
		end,
		ensure = function()
			node.callbacks = node.callbacks or {}
			node.callbacks.value = node.callbacks.value or {}
			local rec = node.callbacks.value[field]
			if not rec then
				rec = {}
				node.callbacks.value[field] = rec
			end
			return rec
		end,
	}
end

local function get_binding(node, field)
	local value = node.callbacks and node.callbacks.value
	return value and value[field]
end

---@param cursor BindingCursor
---@param default_mode string|nil
local function binding_mode(cursor, default_mode)
	local b = cursor.get()
	if not b or b.kind == "fixed" or b.kind == nil then
		return default_mode or "fixed"
	elseif b.kind == "code" then
		return "code"
	elseif b.kind == "thresholds" then
		return "thresholds"
	elseif b.kind == "conditions" then
		return "conditions"
	elseif b.kind == "variable" then
		return "variable"
	elseif b.kind == "screen" then
		return "screen"
	end
	return FieldOptions.source_mode(b.source)
end

local NO_VARIABLES = {}

---@class VariableScope
---@field block Block
---@field limit (fun(): integer)|nil  how many of the block's leading variables are in reach; nil = all

---@param block Block|BlockData|nil
---@return VariableData[]
function Bindings.group_variables(block)

	local Session = mod.hud_studio_session
	local record = Session and block and block.folder and Session.folder_record(block.folder)
	return record and record.variables or NO_VARIABLES
end

---@param variables VariableData[]
local function memo_part(variables)
	local part = { list = variables, ids = {}, labels = {}, types = {} }
	for i = 1, #variables do
		local variable = variables[i]
		part.ids[i], part.labels[i], part.types[i] = variable.id, variable.label or variable.id, variable.type
	end
	return part
end

---@param part table  a memo_part
---@param variables VariableData[]
---@return boolean
local function memo_fresh(part, variables)
	if part.list ~= variables or #part.ids ~= #variables then
		return false
	end
	for i = 1, #variables do
		local variable = variables[i]
		if
			part.ids[i] ~= variable.id
			or part.labels[i] ~= (variable.label or variable.id)
			or part.types[i] ~= variable.type
		then
			return false
		end
	end
	return true
end

---@type table<string, { own: table, group: table, limit: integer|nil, options: FormOption[] }>
local variable_options_by_type = {}

---@param target_type string
---@param scope VariableScope|nil
---@return FormOption[]
local function variable_options(target_type, scope)
	local block = scope and scope.block or _form_block
	local variables = block and block.variables or NO_VARIABLES
	local group = Bindings.group_variables(block)
	local limit = scope and scope.limit and scope.limit() or nil
	local memo = variable_options_by_type[target_type]
	if not (memo and memo.limit == limit and memo_fresh(memo.own, variables) and memo_fresh(memo.group, group)) then
		memo = { own = memo_part(variables), group = memo_part(group), limit = limit, options = {} }
		local tagged = #group > 0
		local function add(list, reach, scope_name)
			for i = 1, #list do
				local variable = list[i]
				if (reach == nil or i <= reach) and FieldOptions.type_accepts(target_type, Variables.PRIMITIVE[variable.type]) then
					local label = variable.label or variable.id
					memo.options[#memo.options + 1] = {
						value = Variables.key({ variable = variable.id, scope = scope_name }),
						text = tagged and ((scope_name and "[G] " or "[B] ") .. label) or label,
					}
				end
			end
		end
		add(variables, limit, nil)

		add(group, nil, "group")
		variable_options_by_type[target_type] = memo
	end
	return memo.options
end

---@param rec Binding
---@param key string?
local function set_variable_key(rec, key)
	if key == nil then
		rec.variable, rec.scope = nil, nil
		return
	end
	local id, group = Variables.unkey(key)
	rec.variable, rec.scope = id, group and "group" or nil
end
Bindings.set_variable_key = set_variable_key

---@param target_type string
---@return boolean
local function type_reads_variables(target_type)
	for i = 1, #Variables.TYPES do
		if FieldOptions.type_accepts(target_type, Variables.PRIMITIVE[Variables.TYPES[i]]) then
			return true
		end
	end
	return false
end

---@param key "alpha"|"lightness"
local function read_percent_control(key, label_id, tooltip_id, step, max, get_rec, token, hidden)
	return Control.numeric({
		label = mod:localize(label_id),
		tooltip = { id = tooltip_id },
		token = token,
		step = step,
		min = 0,
		max = max,
		decimals = 0,
		unit = "%",
		rebinds = true,
		hidden = hidden,
		get = function()
			local rec = get_rec()
			return rec and rec[key] or 100
		end,
		set = function(v)
			local rec = get_rec()
			if rec then
				rec[key] = v ~= 100 and v or nil
			end
		end,
	})
end

---@param get_rec fun(): table|nil   the read record (a `variable` binding, or a slot's `read`)
---@param token string
---@param hidden fun(): boolean
---@return FormControl
local function alpha_control(get_rec, token, hidden)
	return read_percent_control("alpha", "field_label_variable_alpha", "field_variable_alpha_tooltip", 1, 100, get_rec, token, hidden)
end
Bindings.alpha_control = alpha_control

---@param get_rec fun(): table|nil
---@param token string
---@param hidden fun(): boolean
---@return FormControl
local function lightness_control(get_rec, token, hidden)
	return read_percent_control(
		"lightness",
		"field_label_shadow_lightness",
		"field_variable_lightness_tooltip",
		5,
		400,
		get_rec,
		token,
		hidden
	)
end
Bindings.lightness_control = lightness_control

---@param cursor BindingCursor
---@param target_type string
---@param mode_get fun(): FormModeId
---@param scope VariableScope|nil
---@param token string|nil  the Opacity box's focus id; nil = no box
---@return FormControl|FormSplit
local function variable_control(cursor, target_type, mode_get, scope, token)

	local with_missing, missing_stock, missing_id = nil, nil, nil
	local function hidden()
		return mode_get() ~= "variable"
	end
	local picker = Control.dropdown({
		label = mod:localize("field_label_variable"),
		tooltip = { id = "field_variable_tooltip" },
		rebinds = true,
		options = function()
			local stock = variable_options(target_type, scope)
			local rec = cursor.get()
			local id = rec and rec.variable
			if id == nil then
				return stock
			end

			if rec.kind == "variable" and read_variable(rec, scope and scope.block or _form_block) then
				return stock
			end
			local key = Variables.key(rec)
			if missing_stock ~= stock or missing_id ~= key then
				with_missing = { { value = key, text = mod:localize("field_variable_missing", tostring(id)) } }
				for i = 1, #stock do
					with_missing[#with_missing + 1] = stock[i]
				end
				missing_stock, missing_id = stock, key
			end
			return with_missing
		end,
		hidden = hidden,
		get = function()
			local rec = cursor.get()
			return rec and Variables.key(rec)
		end,
		set = function(v)
			local rec = cursor.get()
			if rec and rec.kind == "variable" then
				set_variable_key(rec, v)
			end
		end,
	})
	if not (token and target_type == "color") then
		return picker
	end
	picker.weight = 2
	return {
		picker,
		lightness_control(cursor.get, token .. ".lightness", hidden),
		alpha_control(cursor.get, token, hidden),
		hidden = hidden,
	}
end

---@param stock_options fun(): table[]
---@return fun(): table[]
local function with_variable_mode(stock_options)
	local options, built_from
	return function()
		local stock = stock_options()
		if built_from ~= stock then
			options, built_from = {}, stock
			local variable = Rows.mode_options({ "variable" })[1]
			local placed = false
			for i = 1, #stock do
				if stock[i].value == "code" then
					options[#options + 1] = variable
					placed = true
				end
				options[#options + 1] = stock[i]
			end
			if not placed then
				options[#options + 1] = variable
			end
		end
		return options
	end
end

---@param stock_options fun(): table[]
---@param has_var boolean|nil
---@param target_type string
---@param mode_get fun(): FormModeId
---@param scope VariableScope|nil
---@return fun(): table[]
local function mode_list(stock_options, has_var, target_type, mode_get, scope)
	if not has_var then
		return stock_options
	end
	local with_variable = with_variable_mode(stock_options)
	return function()
		if #variable_options(target_type, scope) > 0 or mode_get() == "variable" then
			return with_variable()
		end
		return stock_options()
	end
end

---@param cursor BindingCursor
---@param seed_thresholds fun()|nil
---@param seed_conditions fun()|nil
---@param scope VariableScope|nil
local function set_mode(cursor, mode, target_type, seed_thresholds, seed_conditions, scope)
	if FieldOptions.is_source_mode(mode) then
		local rec = cursor.ensure()
		rec.kind = "source"
		if not rec.source or FieldOptions.source_mode(rec.source) ~= mode then
			local srcs = source_options(target_type, mode)
			rec.source = first_field_value(srcs)
			rec.field = first_field_value(source_field_options(rec.source, target_type))
		end
	elseif mode == "code" then
		local rec = cursor.ensure()
		rec.kind = "code"
		if rec.body == nil then
			rec.body = ""
		end
	elseif mode == "variable" then
		local rec = cursor.ensure()
		rec.kind = "variable"

		set_variable_key(rec, FieldOptions.kept_value(variable_options(target_type, scope), Variables.key(rec)))
	elseif mode == "screen" then
		local rec = cursor.ensure()
		rec.kind = "screen"

		rec.screen = rec.screen or { align = "center", width = 100, height = 100 }
	elseif mode == "thresholds" and seed_thresholds then
		cursor.ensure().kind = "thresholds"
		seed_thresholds()
	elseif mode == "conditions" and seed_conditions then
		cursor.ensure().kind = "conditions"
		seed_conditions()
	else

		local rec = cursor.get()
		if rec then
			rec.kind = "fixed"
		end
	end
end

---@param block Block|nil
function Bindings.set_block(block)
	_form_block = block
end

---@param node Node|nil     nil = the block's own visibility binding
---@param field string|(fun(): string)|nil  the value field name or "style"; a getter where the key can change
---@return fun(): any
local function binding_error(node, field)
	return function()
		local block = _form_block
		local key = field
		if type(key) == "function" then
			key = key()
		end
		return block and block.binding_error and block:binding_error(node, key)
	end
end

---@param block_opacity boolean?  the carrier is the block's own opacity record, not a node's
local function code_control(node, field, slot, mode_get, block_opacity)
	return Rows.ide_button({
		ide_field = field,
		ide_threshold_slot = slot,
		ide_block_opacity = block_opacity or nil,
		mode_get = mode_get,
		error = binding_error(node, slot and (field .. "/" .. slot) or field),
	})
end

---@return fun(): any
local function node_value(node, field)
	return function()
		local block = _form_block
		local ev = block and block.last_eval and block.last_eval(node)
		if not ev then
			return nil
		end
		if field == "visible" then
			return not ev.hidden
		end
		return ev.values and ev.values[field]
	end
end

local NIL_SHAPE = {
	vector = "{ ?, ? }",
	clip = "{ { ?, ? }, { ?, ? } }",
}

local PREVIEW_LABEL = mod:localize("field_label_value_preview")
local UNSET_TEXT = mod:localize("field_preview_unset")

local function no_set() end

local function read_as(read, lua_type)
	return function()
		local v = read()
		return type(v) == lua_type and v or nil
	end
end

---@param read fun(): any  the result, nil for none
---@param target_type string
---@param token string
---@return FormControl
local function code_preview(read, target_type, mode_get, token)
	local spec = {
		label = PREVIEW_LABEL,
		token = token,
		preview = true,
		disabled = true,
		no_undo = true,
		set = no_set,
		hidden = function()
			return mode_get() ~= "code"
		end,
	}
	if target_type == "number" then
		spec.decimals = 2
		spec.get = read_as(read, "number")
		return Control.numeric(spec)
	elseif target_type == "color" then

		spec.get = read_as(read, "table")
		spec.bare_channels = true
		return Control.rgba(spec)
	elseif target_type == "bool" then
		spec.unset_text = UNSET_TEXT
		spec.get = read
		return Control.checkbox(spec)
	end
	local nil_shape = NIL_SHAPE[target_type] or ""
	spec.get = function()
		local v = read()
		return v == nil and nil_shape or FieldOptions.value_text(v)
	end
	return Control.text(spec)
end

---@param ide FormControl  the binding's Rows.ide_button
---@return FormControl[]   a split row
local function code_row(ide, read, target_type, mode_get, token)
	local preview = code_preview(read, target_type, mode_get, token)

	if target_type == "color" then
		ide.weight = 2
		preview.weight = 3
	end
	return { ide, preview }
end

local function is_text_field(field)
	return field == "text" or field:match("^text%d+$") ~= nil
end

local function seg_mode_slot(field)
	return (field == "text") and "mode" or ("mode" .. field:match("%d+"))
end

local function seg_loc_slot(field)
	return (field == "text") and "loc_id" or ("loc_id" .. field:match("%d+"))
end

local function text_mode(node, field)
	local b = get_binding(node, field)
	if b and b.kind == "source" then
		return FieldOptions.source_mode(b.source)
	elseif b and b.kind == "code" then
		return "code"
	elseif b and b.kind == "variable" then
		return "variable"
	end
	local m = node.values and node.values[seg_mode_slot(field)]
	return (m == "localized") and "localized" or "fixed"
end

local function set_text_mode(node, field, v, target_type)
	local mode_slot = seg_mode_slot(field)
	if FieldOptions.is_source_mode(v) or v == "code" or v == "variable" then
		set_mode(field_cursor(node, field), v, target_type)

		ensure_values(node)[mode_slot] = "fixed"
	else
		set_mode(field_cursor(node, field), "fixed", target_type)
		ensure_values(node)[mode_slot] = (v == "localized") and "localized" or "fixed"
	end
end

---@param ids FormModeId[]
---@param target_type string
local function add_source_modes(ids, target_type)
	if type_has_any_source(target_type, "source") then
		ids[#ids + 1] = "source"
	end
	if type_has_any_source(target_type, "controls") then
		ids[#ids + 1] = "controls"
	end
	if type_has_any_source(target_type, "signals") then
		ids[#ids + 1] = "signals"
	end
end

---@param build fun(): table[]
---@return fun(): table[]
local function memo_by_registry(build)
	local options, built_at
	return function()
		local version = Registry.version()
		if built_at ~= version then
			options, built_at = build(), version
		end
		return options
	end
end

---@param cursor BindingCursor
local function field_mode_spec(
	node,
	cursor,
	field,
	target_type,
	bindable,
	no_fixed,
	has_src,
	has_thr,
	seed_thresholds,
	seed_conditions,
	default_mode,
	has_var,
	variable_scope,
	image_store,
	has_screen,
	image_mode,
	tint_key
)

	if node and is_text_field(field) then
		local function text_mode_get()
			return text_mode(node, field)
		end
		return {
			options = mode_list(
				memo_by_registry(function()

					local ids = { "fixed" }

					if has_src then
						add_source_modes(ids, target_type)
					end
					ids[#ids + 1] = "code"
					return Rows.mode_options(ids)
				end),
				has_var,
				target_type,
				text_mode_get
			),
			get = text_mode_get,
			set = function(v)
				set_text_mode(node, field, v, target_type)
			end,
		}
	end

	if target_type == "material" then
		image_store = image_store or "values"
	end
	local has_image = node ~= nil and image_store ~= nil and not no_fixed

	image_mode = image_mode or "image"
	local function image_slots(ensure)
		if image_store == "style" then
			if ensure then
				node.style = node.style or {}
			end
			return node.style
		end
		return ensure and ensure_values(node) or node.values
	end

	local function mode_get()
		local m = binding_mode(cursor, default_mode)
		if m == "fixed" and no_fixed then

			return has_src and "source" or "code"
		end

		if m == "fixed" and tint_key and node.style and node.style[tint_key] == "fill" then
			return "fill"
		end
		if m == "fixed" and has_image and SimpleAssets.is_ref((image_slots() or {})[field]) then
			return image_mode
		end
		return m
	end

	return {
		options = mode_list(
			memo_by_registry(function()
				local ids = {}
				if not no_fixed then
					ids[#ids + 1] = "fixed"
				end
				if tint_key then
					ids[#ids + 1] = "fill"
				end
				if has_image then
					ids[#ids + 1] = image_mode
				end
				if has_screen then
					ids[#ids + 1] = "screen"
				end
				if seed_conditions and default_mode == "conditions" then

					ids[#ids + 1] = "conditions"
				end
				if has_src then
					add_source_modes(ids, target_type)
				end
				if has_thr then
					ids[#ids + 1] = "thresholds"
				end
				if seed_conditions and default_mode ~= "conditions" then
					ids[#ids + 1] = "conditions"
				end
				if bindable then
					ids[#ids + 1] = "code"
				end
				return Rows.mode_options(ids)
			end),
			has_var,
			target_type,
			mode_get,
			variable_scope
		),
		get = mode_get,
		set = function(v)
			if tint_key then
				local to_fill = v == "fill"
				if to_fill or node.style then
					node.style = node.style or {}
					node.style[tint_key] = to_fill and "fill" or nil
				end
				if to_fill then
					v = "fixed"
				end
			end
			if has_image then

				local values = image_slots(true)
				local is_image = SimpleAssets.is_ref(values[field])
				local to_image = v == image_mode
				if (to_image or v == "fixed") and to_image ~= is_image then
					local rec = cursor.ensure()
					local parked = rec[SimpleAssets.PARKED_KEY]

					rec[SimpleAssets.PARKED_KEY] = values[field] ~= SimpleAssets.ref("") and values[field] or nil
					if to_image then
						values[field] = SimpleAssets.is_ref(parked) and parked or SimpleAssets.ref("")
					else
						values[field] = not SimpleAssets.is_ref(parked) and parked or nil
					end
				end
				if to_image then
					v = "fixed"
				end
			end
			set_mode(cursor, v, target_type, seed_thresholds, seed_conditions, variable_scope)
		end,
	}
end

local function mode_control(spec)
	return Control.dropdown({
		label = spec.label,
		rebinds = true,

		tooltip = #spec.options() > 1 and Rows.MODE_TOOLTIP or nil,
		options = spec.options,
		get = spec.get,
		set = spec.set,
	})
end

Bindings.cap_first = cap_first
Bindings.shape_prim = shape_prim
Bindings.source_field_hint = source_field_hint
Bindings.source_primitive = source_primitive
Bindings.read_variable = read_variable
Bindings.field_cursor = field_cursor
Bindings.get = get_binding
Bindings.mode = binding_mode
Bindings.set_mode = set_mode
Bindings.is_text_field = is_text_field
Bindings.text_loc_slot = seg_loc_slot
Bindings.field_mode_spec = field_mode_spec
Bindings.mode_control = mode_control
Bindings.error = binding_error
Bindings.code_control = code_control
Bindings.code_row = code_row
Bindings.node_value = node_value
Bindings.variable_control = variable_control
Bindings.mode_list = mode_list
Bindings.type_reads_variables = type_reads_variables

mod.hud_studio_form_bindings = Bindings

return Bindings
