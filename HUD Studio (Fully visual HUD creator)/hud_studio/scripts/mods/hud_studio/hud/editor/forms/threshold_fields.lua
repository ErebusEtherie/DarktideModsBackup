---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_threshold_fields then
	return mod.hud_studio_threshold_fields
end

local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

local cap_first = Bindings.cap_first
local field_cursor = Bindings.field_cursor
local get_binding = Bindings.get
local field_mode_spec = Bindings.field_mode_spec
local mode_control = Bindings.mode_control
local code_control = Bindings.code_control
local type_has_any_source = FieldOptions.any_source
local source_controls = Rows.source_controls

---@class ThresholdFields
local ThresholdFields = {}

local THRESHOLD_INPUT_DEFAULTS = { current = 0, max = 100 }

local function ensure_threshold_inputs(spec)
	spec.current = spec.current or { kind = "fixed", value = THRESHOLD_INPUT_DEFAULTS.current }
	spec.max = spec.max or { kind = "fixed", value = THRESHOLD_INPUT_DEFAULTS.max }
end

---@param spec table
---@param payload ThresholdPayload|nil  nil reads as "color"
---@return table spec
function ThresholdFields.seed_spec(spec, payload)

	spec.list = spec.list or {}
	spec.scale = spec.scale or "percent"

	spec.payload = payload or spec.payload or Thresholds.DEFAULT_PAYLOAD
	return spec
end

---@param payload ThresholdPayload|nil
---@return table entry
local function first_band(payload)
	local descriptor = Thresholds.PAYLOADS[payload or Thresholds.DEFAULT_PAYLOAD]
	local default = descriptor.default
	local value = (type(default) == "table") and table.clone(default) or default
	return { pct = 0, [descriptor.key] = value }
end

---@param payload ThresholdPayload|nil  what the field's bands hold; nil reads as "color"
---@return table spec
local function ensure_threshold_spec(node, node_type, field, payload)
	local rec = field_cursor(node, field).ensure()
	local spec = rec.thresholds
	if not spec then
		spec = { list = { first_band(payload) } }
		rec.thresholds = spec
	end
	ThresholdFields.seed_spec(spec, payload)

	local mirror = node_type and node_type.threshold_values
	if mirror and spec.mirror ~= false then
		spec.mirror = { current = mirror.current, max = mirror.max }
		spec.current, spec.max = nil, nil
	elseif not mirror then
		spec.mirror = nil
		ensure_threshold_inputs(spec)
	else

		ensure_threshold_inputs(spec)
	end
	return spec
end

---@param payload ThresholdPayload|nil
---@return table entry
function ThresholdFields.first_band(payload)
	return first_band(payload)
end

---@param spec table
function ThresholdFields.ensure_inputs(spec)
	ensure_threshold_inputs(spec)
end

---@return table|nil spec
function ThresholdFields.spec(node, field)
	local rec = node and field and get_binding(node, field)
	return rec and rec.kind == "thresholds" and rec.thresholds or nil
end

---@param slot "current"|"max"
---@return BindingCursor
local function threshold_input_cursor(spec, slot)
	return {
		get = function()
			return spec[slot]
		end,
		ensure = function()
			local rec = spec[slot]
			if not rec then
				rec = { kind = "fixed", value = THRESHOLD_INPUT_DEFAULTS[slot] }
				spec[slot] = rec
			end
			return rec
		end,
	}
end

---@param slot "current"|"max"
---@return table|nil group
function ThresholdFields.input_group(node, prefix, field, slot, label, spec)
	spec = spec or ThresholdFields.spec(node, field)
	if not spec or ThresholdFields.uses_mirror(spec) then
		return nil
	end
	local scale = ThresholdFields.scale(spec)
	local boolean_scale = scale == "boolean"

	if slot == "max" and scale ~= "percent" then
		return nil
	end

	local cursor = threshold_input_cursor(spec, slot)
	local label = label or cap_first(slot)

	local target_type = boolean_scale and "bool" or "number"
	local has_src = type_has_any_source(target_type)

	local seed_conditions = boolean_scale and function()
		Visibility.ensure_conditions(cursor.ensure())
	end or nil
	local has_var = Bindings.type_reads_variables(target_type)
	local mode_spec = field_mode_spec(
		node,
		cursor,
		field,
		target_type,
		true,
		false,
		has_src,
		false,
		nil,
		seed_conditions,
		nil,
		has_var
	)
	local mode_get = mode_spec.get

	local function fixed_hidden()
		return mode_get() ~= "fixed"
	end
	local fixed_ctrl
	if boolean_scale then

		fixed_ctrl = Control.checkbox({
			label = mod:localize("field_label_value"),
			hidden = fixed_hidden,
			get = function()
				local rec = cursor.get()
				return rec ~= nil and rec.value == true
			end,
			set = function(v)
				cursor.ensure().value = v and true or false
			end,
		})
	else
		fixed_ctrl = Control.numeric({
			label = mod:localize("field_label_value"),
			hidden = fixed_hidden,
			token = prefix .. "/thresholds." .. field .. "." .. slot,
			step = 1,
			min = 0,
			max = 100000,
			decimals = 1,
			get = function()
				local rec = cursor.get()
				return (rec and rec.value) or THRESHOLD_INPUT_DEFAULTS[slot]
			end,
			set = function(v)
				cursor.ensure().value = v
			end,
		})
	end
	local controls = { fixed_ctrl }
	if has_src then
		local sc = source_controls(cursor, target_type, mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end
	if has_var then
		controls[#controls + 1] = Bindings.variable_control(cursor, target_type, mode_get)
	end
	if seed_conditions then

		controls[#controls + 1] = Control.conditions({
			field = field,
			cb_node = node,
			cb_threshold_slot = slot,
			cb_spec = function()
				local rec = cursor.get()
				return rec and rec.kind == "conditions" and rec.conditions or nil
			end,
			hidden = function()
				return mode_get() ~= "conditions"
			end,
			get = function()
				local rec = cursor.get()
				return rec and rec.conditions or nil
			end,
		})
	end

	controls[#controls + 1] = code_control(node, field, slot, mode_get, not node)

	local group = Rows.group(field, label, mode_control(mode_spec), controls)
	group.slot = slot
	return group
end

local SCALE_OPTIONS = {
	{ value = "number", text = mod:localize("scale_number") },
	{ value = "percent", text = mod:localize("scale_percent") },
	{ value = "boolean", text = mod:localize("scale_boolean") },
}

---@return table|nil ctrl
function ThresholdFields.scale_control(node, field, spec)
	spec = spec or ThresholdFields.spec(node, field)
	if not spec then
		return nil
	end
	return {
		label = mod:localize("field_label_threshold_mode"),
		tooltip = { id = "td_scale_tooltip" },
		items = SCALE_OPTIONS,
		get = function()
			return spec.scale or "percent"
		end,
		set = function(value)
			spec.scale = value
			if value == "boolean" then

				spec.current = spec.current or { kind = "fixed", value = false }
				if type(spec.current.value) ~= "boolean" then
					spec.current.value = false
				end
			end
		end,
	}
end

local BEHAVIOUR_STEP = { value = "step", text = mod:localize("behaviour_step") }
local BEHAVIOUR_GRADIENT = { value = "gradient", text = mod:localize("behaviour_gradient") }
local BEHAVIOUR_SMOOTH = { value = "smooth", text = mod:localize("behaviour_smooth") }
local BEHAVIOUR_OPTIONS = { BEHAVIOUR_STEP, BEHAVIOUR_GRADIENT, BEHAVIOUR_SMOOTH }
local BEHAVIOUR_OPTIONS_BOOLEAN = { BEHAVIOUR_STEP, BEHAVIOUR_SMOOTH }

---@return table|nil ctrl
function ThresholdFields.behaviour_control(spec)
	if not spec or Thresholds.payload(spec).key ~= "color" then
		return nil
	end
	return Control.dropdown({
		rebinds = true,
		tooltip = { id = "td_behaviour_tooltip" },
		options = function()
			return ThresholdFields.scale(spec) == "boolean" and BEHAVIOUR_OPTIONS_BOOLEAN or BEHAVIOUR_OPTIONS
		end,
		get = function()
			return Thresholds.behaviour(spec) or "step"
		end,
		set = function(v)
			spec.behaviour = (v ~= "step") and v or nil
		end,
	})
end

local MIRROR_OPTIONS = {
	{ value = "mirror", text = mod:localize("td_ratio_from_value") },
	{ value = "custom", text = mod:localize("td_ratio_custom") },
}

---@return table binding
local function copied_input(node, field_name, fallback)
	local bound = node and node.callbacks and node.callbacks.value and node.callbacks.value[field_name]
	if type(bound) == "table" and Schema.is_resolved(bound) then
		return {
			kind = bound.kind,
			source = bound.source,
			field = bound.field,
			body = bound.body,
			variable = bound.variable,
			scope = bound.scope,
			value = bound.value,
		}
	end
	local static = node and node.values and node.values[field_name]
	return { kind = "fixed", value = (type(static) == "number") and static or fallback }
end

---@param spec table
---@return { current: table, max: table }|nil
function ThresholdFields.mirrored_inputs(node, node_type, spec)
	local mirror = spec.mirror
	if mirror == nil then
		mirror = ThresholdFields.mirror(node_type)
	end
	if not mirror or ThresholdFields.scale(spec) == "boolean" then
		return nil
	end
	return {
		current = copied_input(node, mirror.current, THRESHOLD_INPUT_DEFAULTS.current),
		max = copied_input(node, mirror.max, THRESHOLD_INPUT_DEFAULTS.max),
	}
end

---@return table|nil ctrl
function ThresholdFields.ratio_control(node, node_type, spec)
	local mirror = ThresholdFields.mirror(node_type)
	if not spec or not mirror then
		return nil
	end
	return Control.dropdown({

		rebinds = true,
		tooltip = { id = "td_ratio_tooltip" },
		options = MIRROR_OPTIONS,
		get = function()
			return (spec.mirror ~= false) and "mirror" or "custom"
		end,
		set = function(value)
			if value == "custom" then
				if spec.mirror ~= false then

					spec.current = spec.current or copied_input(node, mirror.current, THRESHOLD_INPUT_DEFAULTS.current)
					spec.max = spec.max or copied_input(node, mirror.max, THRESHOLD_INPUT_DEFAULTS.max)
				end
				spec.mirror = false
			else

				spec.mirror = { current = mirror.current, max = mirror.max }
			end
		end,
	})
end

---@return "percent"|"number"|"boolean"
function ThresholdFields.scale(spec)
	local scale = spec ~= nil and spec.scale or nil
	if scale == "number" or scale == "boolean" then
		return scale
	end
	return "percent"
end

---@return boolean
function ThresholdFields.uses_mirror(spec)

	return spec ~= nil and type(spec.mirror) == "table" and ThresholdFields.scale(spec) ~= "boolean"
end

---@return { current: string, max: string }|nil
function ThresholdFields.mirror(node_type)
	return node_type and node_type.threshold_values or nil
end

ThresholdFields.ensure_spec = ensure_threshold_spec

mod.hud_studio_threshold_fields = ThresholdFields

return ThresholdFields
