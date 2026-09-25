---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_node_form then
	return mod.hud_studio_node_form
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local Session = mod:core(mod.hud_studio_session, "document/session")

---@class NodeForm
local NodeForm = {}

local function ensure_style(node)
	node.style = node.style or {}
	return node.style
end

local function ensure_values(node)
	node.values = node.values or {}
	return node.values
end

local function cap_first(s)
	return (s:gsub("^%l", string.upper))
end

local function node_color(node)
	local style, values = node.style or {}, node.values or {}
	return style.color or values.color
end

local function set_node_color(node, color)
	local style = ensure_style(node)
	style.color = color
end

---@return FormHandle
local function style_handle(node)
	return {
		get = function()
			return node.style
		end,
		ensure = function()
			return ensure_style(node)
		end,
	}
end

---@return FormHandle
local function values_handle(node)
	return {
		get = function()
			return node.values
		end,
		ensure = function()
			return ensure_values(node)
		end,
	}
end

local function style_number(node, prefix, field, label, opts)
	return Rows.number(style_handle(node), field, {
		label = label,
		token = prefix .. "/style." .. field,
		step = opts.step,
		min = opts.min,
		max = opts.max,
		decimals = opts.decimals,
		default = opts.default,
	})
end

local function value_number(node, prefix, field, label, opts)
	return Rows.number(values_handle(node), field, {
		label = label,
		token = prefix .. "/value." .. field,
		step = opts.step or 1,
		min = opts.min,
		max = opts.max,
		decimals = opts.decimals,
		default = opts.default,
	})
end

local function style_size_number(node, prefix, index, label)
	return Rows.number(Rows.sub_handle(style_handle(node), "size", { 0, 0 }), index, {
		label = label,
		token = prefix .. "/style.size." .. index,
		step = 1,
		min = 0,
		max = 4000,
		decimals = 0,
	})
end

local POSITION_LIMIT = 10000

local function offset_number(node, prefix, index, label)
	return Rows.number(Rows.sub_handle(Rows.handle(node), "offset", { 0, 0 }), index, {
		label = label,
		token = prefix .. "/offset." .. index,
		step = 1,
		min = -POSITION_LIMIT,
		max = POSITION_LIMIT,
		decimals = 0,
	})
end

local FIELD_TYPES = {
	visible = "bool",
	color = "color",
	bg_color = "color",
	outline_color = "color",
	size = "vector",

	offset = "vector",

	shift = "vector",
	font_type = "enum",
	font_size = "number",
	text = "text",
	material = "material",

	material_fallback = "material",
	color_fallback = "color",
	current = "number",
	max = "number",
	segments = "number",
	segment_gap = "number",
	orientation = "enum",
	shape = "enum",
	align = "enum",
	uvs = "dropdown",
	clip = "clip",
	rotation = "number",
	shadow = "bool",
	shrink_to_fit = "bool",

	full_color_range = "bool",
}

local FIELD_LABELS = {
	visible = mod:localize("field_label_visible"),
	color = mod:localize("field_label_color"),
	bg_color = mod:localize("field_label_bg_color"),
	outline_color = mod:localize("field_label_outline_color"),
	size = mod:localize("field_label_size"),
	offset = mod:localize("field_label_offset"),
	shift = mod:localize("field_label_offset"),
	font_type = mod:localize("field_label_font_type"),
	font_size = mod:localize("field_label_font_size"),
	text = mod:localize("field_label_text"),
	material = mod:localize("field_label_material"),
	material_fallback = mod:localize("field_label_material_fallback"),
	color_fallback = mod:localize("field_label_color_fallback"),
	current = mod:localize("field_label_current"),
	max = mod:localize("field_label_max"),
	segments = mod:localize("field_label_segments"),
	segment_gap = mod:localize("field_label_segment_gap"),
	orientation = mod:localize("field_label_orientation"),
	shape = mod:localize("field_label_shape"),
	align = mod:localize("field_label_align"),
	uvs = mod:localize("field_label_uvs"),
	clip = mod:localize("field_label_clip"),
	rotation = mod:localize("field_label_rotation"),
	shadow = mod:localize("field_label_shadow"),
	shrink_to_fit = mod:localize("field_label_shrink_to_fit"),
	full_color_range = mod:localize("field_label_full_color_range"),
}

local FIELD_TOOLTIPS = {
	full_color_range = mod:localize("field_tooltip_full_color_range"),
}

local THRESHOLD_TYPES = {
	color = true,
}

local function has_material(node)
	local m = node.values and node.values.material
	if m ~= nil and m ~= "" then
		return true
	end

	local bind = node.callbacks and node.callbacks.value and node.callbacks.value.material
	return bind ~= nil and (bind.kind == "source" or bind.kind == "code")
end

local function material_is_source(node)
	local bind = node.callbacks and node.callbacks.value and node.callbacks.value.material
	return bind ~= nil and bind.kind == "source"
end

local function is_curved(node)
	return node.style ~= nil and node.style.shape == "curved"
end

local function is_progress_bar(node)
	return node.type == "progress_bar"
end

local FIELD_VISIBLE_WHEN = {
	uvs = has_material,
	clip = has_material,
	rotation = function(node)
		return has_material(node) or is_progress_bar(node)
	end,

	material_fallback = material_is_source,
	color_fallback = material_is_source,
	outline_color = is_curved,
	full_color_range = is_curved,
}

local function shape_prim(shape)
	return DataTypes.type_of(shape)
end

local function source_field_hint(source, field_path)
	if not (source and source.fields and field_path) then
		return nil
	end
	local group, leaf = field_path:match("^([^.]+)%.(.+)$")
	if group then
		local g = source.fields[group]
		return (type(g) == "table" and g[leaf]) or nil
	end
	return source.fields[field_path]
end

local source_field_options = FieldOptions.fields
local first_field_value = FieldOptions.first_value
local kept_field_value = FieldOptions.kept_value

local function uv_dropdown_options()
	local uv_values = {
		"flip_none",
		"flip_x",
		"flip_y",
		"flip_xy",
	}

	local uvs = {}

	for idx, value in ipairs(uv_values) do
		uvs[#uvs + 1] = {
			value = value,
			text = mod:localize(value),
		}
	end

	return uvs
end

local function clip_dropdown_options()
	local clip_values = {
		"clip_none",
		"clip_left",
		"clip_right",
		"clip_top",
		"clip_bottom",
		"clip_top_left",
		"clip_top_right",
		"clip_bottom_left",
		"clip_bottom_right",
		"clip_center",
		"clip_inset",
	}

	local clips = {}

	for _, value in ipairs(clip_values) do
		clips[#clips + 1] = {
			value = value,
			text = mod:localize(value),
		}
	end

	return clips
end

---@param node table
---@return NodeType?
local function node_type_of(node)
	local registry = mod.hud_studio_node_registry
	return registry and node.type and registry.get(node.type) or nil
end

---@param node table
---@param field string
---@return any|nil
local function field_default(node, field)
	local node_type = node_type_of(node)
	local default_fn = node_type and node_type["default_" .. field]
	return default_fn and default_fn() or nil
end

local STRAIGHT_ORIENTATIONS = {
	"left_right",
	"right_left",
	"top_bottom",
	"bottom_top",
	"center",
	"center_vertical",
}

---@param node table?
---@return table[]
local function orientation_dropdown_options(node)
	local values = STRAIGHT_ORIENTATIONS
	if node and node.style and node.style.shape == "curved" then
		local node_type = node_type_of(node)
		values = (node_type and node_type.curved_orientations and node_type.curved_orientations()) or values
	end

	local orientations = {}

	for _, value in ipairs(values) do
		orientations[#orientations + 1] = {
			value = value,
			text = mod:localize(value),
		}
	end

	return orientations
end

---@param node table
---@param shape string
local function reset_orientation_for_shape(node, shape)
	local node_type = node_type_of(node)
	if not node_type or not node_type.default_orientation then
		return
	end
	local style = ensure_style(node)
	style.orientation = node_type.default_orientation(shape)
end

local function shape_dropdown_options()
	local shape_values = {
		"straight",
		"curved",
	}

	local shapes = {}

	for _, value in ipairs(shape_values) do
		shapes[#shapes + 1] = {
			value = value,

			text = mod:localize("shape_" .. value),
		}
	end

	return shapes
end

local function align_dropdown_options()
	return {
		{ value = "top_left", text = mod:localize("align_top_left") },
		{ value = "top_center", text = mod:localize("align_top_center") },
		{ value = "top_right", text = mod:localize("align_top_right") },

		{ value = "center_left", text = mod:localize("align_center_left") },
		{ value = "center_center", text = mod:localize("align_center_center") },
		{ value = "center_right", text = mod:localize("align_center_right") },

		{ value = "bottom_left", text = mod:localize("align_bottom_left") },
		{ value = "bottom_center", text = mod:localize("align_bottom_center") },
		{ value = "bottom_right", text = mod:localize("align_bottom_right") },
	}
end

local _font_options = nil
local function font_dropdown_options()
	if _font_options then
		return _font_options
	end
	local font_types = mod.dl.fonts.font_types()
	if not font_types or #font_types == 0 then
		return {}
	end
	local options = {}
	for i = 1, #font_types do
		local name = font_types[i].font_type
		options[i] = { value = name, text = name }
	end
	_font_options = options
	return options
end

local ENUM_FIELDS = {

	orientation = {
		options = orientation_dropdown_options,
		default = function(node)
			local node_type = node_type_of(node)
			if node_type and node_type.default_orientation then
				return node_type.default_orientation(node.style and node.style.shape)
			end
			return "left_right"
		end,
		store = "style",
	},

	shape = {
		options = shape_dropdown_options,
		default = "straight",
		store = "style",

		on_set = reset_orientation_for_shape,
	},

	align = { options = align_dropdown_options, default = "top_left", store = "style" },

	font_type = { options = font_dropdown_options, default = "proxima_nova_bold", store = "style" },
}

local source_options = FieldOptions.sources
local type_has_any_source = FieldOptions.any_source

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
	end
	return "source"
end

local THRESHOLD_INPUT_DEFAULTS = { current = 0, max = 100 }

local function ensure_threshold_inputs(spec)
	spec.current = spec.current or { kind = "fixed", value = THRESHOLD_INPUT_DEFAULTS.current }
	spec.max = spec.max or { kind = "fixed", value = THRESHOLD_INPUT_DEFAULTS.max }
end

---@param spec table
---@param payload ThresholdPayload|nil  nil reads as "color"
---@return table spec
function NodeForm.seed_threshold_spec(spec, payload)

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

---@return table spec
local function ensure_threshold_spec(node, node_type, field)
	local rec = field_cursor(node, field).ensure()
	local spec = rec.thresholds
	if not spec then
		spec = { list = { first_band("color") } }
		rec.thresholds = spec
	end
	NodeForm.seed_threshold_spec(spec, nil)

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
function NodeForm.first_threshold_band(payload)
	return first_band(payload)
end

---@param spec table
function NodeForm.ensure_threshold_inputs(spec)
	ensure_threshold_inputs(spec)
end

---@return table|nil spec
function NodeForm.threshold_spec(node, field)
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

---@param cursor BindingCursor
---@param seed_thresholds fun()|nil
---@param seed_conditions fun()|nil
local function set_mode(cursor, mode, target_type, seed_thresholds, seed_conditions)
	if mode == "source" then
		local rec = cursor.ensure()
		rec.kind = "source"
		if not rec.source then
			local srcs = source_options(target_type)
			rec.source = srcs[1] and srcs[1].value
			rec.field = first_field_value(source_field_options(rec.source, target_type))
		end
	elseif mode == "code" then
		local rec = cursor.ensure()
		rec.kind = "code"
		if rec.body == nil then
			rec.body = ""
		end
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

local function fixed_controls(node, prefix, field, is_knob)
	local ftype = FIELD_TYPES[field] or "text"
	local label = FIELD_LABELS[field] or cap_first(field)

	if ftype == "color" then
		if field == "color" then

			return {
				{
					kind = "rgba",
					label = label,
					get = function()
						return node_color(node)
					end,
					set = function(c)
						set_node_color(node, c)
					end,
				},
			}
		end

		return {
			{
				kind = "rgba",
				label = label,
				get = function()
					local tbl = is_knob and node.style or node.values
					local stored = tbl and tbl[field]
					if stored ~= nil then
						return stored
					end
					return field_default(node, field)
				end,
				set = function(c)
					local tbl = is_knob and ensure_style(node) or ensure_values(node)
					tbl[field] = c
				end,
			},
		}
	elseif field == "font_size" then
		return { style_number(node, prefix, "font_size", label, { min = 4, max = 240, default = 22, step = 1 }) }
	elseif ftype == "vector" then
		if field == "offset" then
			return {
				{ offset_number(node, prefix, 1, "X"), offset_number(node, prefix, 2, "Y") },
			}
		elseif field == "shift" then

			return {}
		end
		return {
			{
				style_size_number(node, prefix, 1, mod:localize("field_label_width")),
				style_size_number(node, prefix, 2, mod:localize("field_label_height")),
			},
		}
	elseif ftype == "number" then
		local opts = { min = 0, max = 100000, step = 1, default = (field == "max") and 100 or 0 }
		if field == "segments" then

			opts.min, opts.max, opts.default = 1, 200, 1
		elseif field == "segment_gap" then

			local node_type = node_type_of(node)
			opts.min, opts.max = 0, 64
			opts.default = (node_type and node_type.default_segment_gap and node_type.default_segment_gap()) or 3
		elseif field == "rotation" then

			opts.min, opts.max, opts.default = -360, 360, 0
		end
		if is_knob then
			return { style_number(node, prefix, field, label, opts) }
		end
		return { value_number(node, prefix, field, label, opts) }
	elseif ftype == "enum" then

		local enum = ENUM_FIELDS[field] or {
			options = function()
				return {}
			end,
		}
		local store_style = enum.store == "style" or (enum.store == nil and is_knob)
		return {
			{
				kind = "dropdown",
				label = label,

				options = function()
					return enum.options(node)
				end,
				get = function()
					local tbl = store_style and node.style or node.values
					local stored = tbl and tbl[field]
					if stored ~= nil then
						return stored
					end

					if type(enum.default) == "function" then
						return enum.default(node)
					end
					return enum.default
				end,
				set = function(v)
					local tbl = store_style and ensure_style(node) or ensure_values(node)
					tbl[field] = v

					if enum.on_set then
						enum.on_set(node, v)
					end
				end,
			},
		}
	elseif ftype == "bool" then

		return {
			{
				kind = "checkbox",
				label = label,
				tooltip = FIELD_TOOLTIPS[field],
				get = function()
					local tbl = is_knob and node.style or node.values
					return (tbl and tbl[field]) or false
				end,
				set = function(v)
					local tbl = is_knob and ensure_style(node) or ensure_values(node)
					tbl[field] = v and true or nil
				end,
			},
		}
	elseif ftype == "material" then

		return {
			{
				kind = "text",
				label = label,
				token = prefix .. "/value." .. field,
				get = function()
					return (node.values and node.values[field]) or ""
				end,
				set = function(v)
					ensure_values(node)[field] = (v ~= "" and v) or nil
				end,
			},

			{
				kind = "button",
				text = "...",
				tooltip = mod:localize("texture_browser_open_tooltip"),
				trailing = true,
				action = "open_texture_browser",
				field = field,
			},
		}
	elseif ftype == "dropdown" then
		return {
			{
				kind = "dropdown",
				label = label,
				rebinds = true,
				options = uv_dropdown_options,
				get = function()
					return (node.values and node.values.uv) or "flip_none"
				end,
				set = function(v)
					ensure_values(node).uv = v or nil
				end,
			},
		}
	elseif ftype == "clip" then

		return {
			{
				{
					kind = "dropdown",

					label = mod:localize("field_label_preset"),
					rebinds = true,
					options = clip_dropdown_options,

					get = function()
						return (node.values and node.values.clip_mode) or "clip_none"
					end,
					set = function(v)
						ensure_values(node).clip_mode = (v ~= "clip_none" and v) or nil
					end,
				},
				{
					kind = "numeric",
					label = mod:localize("field_label_amount"),
					token = prefix .. "/value.clip_amount",
					step = 1,
					min = 0,
					max = 100,
					decimals = 0,

					hidden = function()
						return not (node.values and node.values.clip_mode)
					end,
					get = function()
						return (node.values and node.values.clip_amount) or 50
					end,
					set = function(v)
						ensure_values(node).clip_amount = v
					end,
				},
			},
		}
	end
	return {}
end

local NO_FIXED = { [Visibility.FIELD] = true }

local NO_DATA_SOURCE = { rotation = true }

local DEFAULT_MODE = { [Visibility.FIELD] = "conditions" }

local source_controls = Rows.source_controls

local _form_block = nil

---@param node Node|nil     nil = the block's own visibility binding
---@param field string|nil  the value field name, or "style"
---@return fun(): any
local function binding_error(node, field)
	return function()
		local block = _form_block
		return block and block.binding_error and block:binding_error(node, field)
	end
end

local function code_control(node, field, slot, mode_get)
	return Rows.ide_button({
		ide_field = field,
		ide_threshold_slot = slot,
		mode_get = mode_get,
		error = binding_error(node, slot and (field .. "/" .. slot) or field),
	})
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
		return "source"
	elseif b and b.kind == "code" then
		return "code"
	end
	local m = node.values and node.values[seg_mode_slot(field)]
	return (m == "localized") and "localized" or "fixed"
end

local function set_text_mode(node, field, v, target_type)
	local mode_slot = seg_mode_slot(field)
	if v == "source" or v == "code" then
		set_mode(field_cursor(node, field), v, target_type)

		ensure_values(node)[mode_slot] = "fixed"
	else
		set_mode(field_cursor(node, field), "fixed", target_type)
		ensure_values(node)[mode_slot] = (v == "localized") and "localized" or "fixed"
	end
end

local function text_value_control(node, prefix, label, mode_name, store_field, mode_get)
	return {
		kind = "text",
		label = label,
		token = prefix .. "/value." .. store_field,
		hidden = function()
			return mode_get() ~= mode_name
		end,
		get = function()
			return (node.values and node.values[store_field]) or ""
		end,
		set = function(v)
			ensure_values(node)[store_field] = (v ~= "" and v) or nil
		end,
	}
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
	default_mode
)

	if node and is_text_field(field) then
		return {
			options = function()

				local ids = { "fixed" }

				if has_src then
					ids[#ids + 1] = "source"
				end
				ids[#ids + 1] = "code"
				return Rows.mode_options(ids)
			end,
			get = function()
				return text_mode(node, field)
			end,
			set = function(v)
				set_text_mode(node, field, v, target_type)
			end,
		}
	end

	return {
		options = function()
			local ids = {}
			if not no_fixed then
				ids[#ids + 1] = "fixed"
			end
			if seed_conditions and default_mode == "conditions" then

				ids[#ids + 1] = "conditions"
			end
			if has_src then
				ids[#ids + 1] = "source"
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
		end,
		get = function()
			local m = binding_mode(cursor, default_mode)
			if m == "fixed" and no_fixed then

				return has_src and "source" or "code"
			end
			return m
		end,
		set = function(v)
			set_mode(cursor, v, target_type, seed_thresholds, seed_conditions)
		end,
	}
end

local function mode_control(spec)
	return { kind = "dropdown", rebinds = true, options = spec.options, get = spec.get, set = spec.set }
end

local function field_group(node, node_type, prefix, field, bindable, is_knob)
	local target_type = FIELD_TYPES[field] or "text"
	local label = FIELD_LABELS[field] or cap_first(field)
	local no_fixed = NO_FIXED[field] == true
	local default_mode = DEFAULT_MODE[field]
	local has_src = bindable and not NO_DATA_SOURCE[field] and type_has_any_source(target_type)
	local has_thr = bindable and THRESHOLD_TYPES[target_type] == true
	local cursor = field_cursor(node, field)
	local seed_thresholds = has_thr and function()
		ensure_threshold_spec(node, node_type, field)
	end or nil

	local seed_conditions = (bindable and field == Visibility.FIELD)
			and function()
				Visibility.ensure_conditions(cursor.ensure())
			end
		or nil

	if no_fixed and not default_mode and binding_mode(cursor) == "fixed" then
		set_mode(cursor, has_src and "source" or "code", target_type)
	end

	local spec = field_mode_spec(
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
		default_mode
	)
	local mode_get = spec.get
	local controls = {}

	local visible_when = FIELD_VISIBLE_WHEN[field]
	local group_hidden = visible_when and function()
		return not visible_when(node)
	end or nil

	if is_text_field(field) then

		controls[#controls + 1] =
			text_value_control(node, prefix, mod:localize("field_label_value"), "fixed", field, mode_get)
		controls[#controls + 1] = text_value_control(
			node,
			prefix,
			mod:localize("field_label_loc_id"),
			"localized",
			seg_loc_slot(field),
			mode_get
		)
	elseif not no_fixed then
		local fixed = fixed_controls(node, prefix, field, is_knob)
		for i = 1, #fixed do
			local c = fixed[i]

			if c.label == label then
				c.label = nil
			end
			c.hidden = function()
				return mode_get() ~= "fixed"
			end
			controls[#controls + 1] = c
		end
	end

	if has_src then
		local sc = source_controls(cursor, target_type, mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end
	if has_thr then

		controls[#controls + 1] = {
			kind = "thresholds",
			field = field,
			hidden = function()
				return mode_get() ~= "thresholds"
			end,
			get = function()
				local rec = cursor.get()
				return rec and rec.thresholds and rec.thresholds.list
			end,

			band_scale = function()
				local rec = cursor.get()
				return NodeForm.threshold_scale(rec and rec.thresholds)
			end,
		}
	end
	if seed_conditions then

		controls[#controls + 1] = {
			kind = "conditions",
			field = field,
			cb_node = node,
			hidden = function()
				return mode_get() ~= "conditions"
			end,
			get = function()
				local rec = cursor.get()
				return rec and rec.conditions or nil
			end,
		}
	end
	if bindable then
		controls[#controls + 1] = code_control(node, field, nil, mode_get)
	end

	local group = Rows.group(field, label, mode_control(spec), controls)
	group.hidden = group_hidden
	return group
end

---@param node Node
local function position_group(node, node_type, prefix, bindable)
	local group = field_group(node, node_type, prefix, "shift", bindable, true)

	group.label = FIELD_LABELS.offset

	table.insert(group.controls, 1, { offset_number(node, prefix, 1, "X"), offset_number(node, prefix, 2, "Y") })
	return group
end

---@param slot "current"|"max"
---@return table|nil group
function NodeForm.threshold_input_group(node, prefix, field, slot, label, spec)
	spec = spec or NodeForm.threshold_spec(node, field)
	if not spec or NodeForm.threshold_uses_mirror(spec) then
		return nil
	end
	local boolean_scale = NodeForm.threshold_scale(spec) == "boolean"
	if boolean_scale and slot == "max" then
		return nil
	end

	local cursor = threshold_input_cursor(spec, slot)
	local label = label or cap_first(slot)

	local target_type = boolean_scale and "bool" or "number"
	local has_src = type_has_any_source(target_type)

	local seed_conditions = boolean_scale and function()
		Visibility.ensure_conditions(cursor.ensure())
	end or nil
	local mode_spec =
		field_mode_spec(node, cursor, field, target_type, true, false, has_src, false, nil, seed_conditions)
	local mode_get = mode_spec.get

	local fixed_ctrl
	if boolean_scale then

		fixed_ctrl = {
			kind = "checkbox",
			label = mod:localize("field_label_value"),
			get = function()
				local rec = cursor.get()
				return rec ~= nil and rec.value == true
			end,
			set = function(v)
				cursor.ensure().value = v and true or false
			end,
		}
	else
		fixed_ctrl = {
			kind = "numeric",
			label = mod:localize("field_label_value"),
			token = prefix .. "/thresholds." .. field .. "." .. slot,
			step = 1,
			min = 0,
			max = 100000,
			decimals = 0,
			get = function()
				local rec = cursor.get()
				return (rec and rec.value) or THRESHOLD_INPUT_DEFAULTS[slot]
			end,
			set = function(v)
				cursor.ensure().value = v
			end,
		}
	end
	fixed_ctrl.hidden = function()
		return mode_get() ~= "fixed"
	end
	local controls = { fixed_ctrl }
	if has_src then
		local sc = source_controls(cursor, target_type, mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end
	if seed_conditions then

		controls[#controls + 1] = {
			kind = "conditions",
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
		}
	end
	controls[#controls + 1] = code_control(node, field, slot, mode_get)
	if not node then

		controls[#controls].ide_block_opacity = true
	end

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
function NodeForm.threshold_scale_control(node, field, spec)
	spec = spec or NodeForm.threshold_spec(node, field)
	if not spec then
		return nil
	end
	return {
		kind = "checklist",
		label = mod:localize("field_label_threshold_mode"),
		left_label = "",
		items = SCALE_OPTIONS,
		is_on = function(value)
			return (spec.scale or "percent") == value
		end,
		toggle = function(value)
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

local MIRROR_OPTIONS = {
	{ value = "mirror", text = mod:localize("td_ratio_from_value") },
	{ value = "custom", text = mod:localize("td_ratio_custom") },
}

---@return table binding
local function copied_input(node, field_name, fallback)
	local bound = node and node.callbacks and node.callbacks.value and node.callbacks.value[field_name]
	if type(bound) == "table" and (bound.kind == "source" or bound.kind == "code") then
		return { kind = bound.kind, source = bound.source, field = bound.field, body = bound.body, value = bound.value }
	end

	local static = node and node.values and node.values[field_name]
	return { kind = "fixed", value = (type(static) == "number") and static or fallback }
end

---@return table|nil ctrl
function NodeForm.threshold_ratio_control(node, node_type, spec)
	local mirror = NodeForm.threshold_mirror(node_type)
	if not spec or not mirror then
		return nil
	end
	return {
		kind = "checklist",
		label = mod:localize("field_label_threshold_ratio"),
		left_label = "",
		items = MIRROR_OPTIONS,
		is_on = function(value)
			local mirroring = spec.mirror ~= false
			return (mirroring and "mirror" or "custom") == value
		end,
		toggle = function(value)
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
	}
end

---@return "percent"|"number"|"boolean"
function NodeForm.threshold_scale(spec)
	local scale = spec ~= nil and spec.scale or nil
	if scale == "number" or scale == "boolean" then
		return scale
	end
	return "percent"
end

---@return boolean
function NodeForm.threshold_uses_mirror(spec)

	return spec ~= nil and type(spec.mirror) == "table" and NodeForm.threshold_scale(spec) ~= "boolean"
end

---@return { current: string, max: string }|nil
function NodeForm.threshold_mirror(node_type)
	return node_type and node_type.threshold_values or nil
end

---@return table|nil spec
function NodeForm.condition_spec(node, field)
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

---@param binding Binding|nil
---@return string|nil
function NodeForm.condition_operand_type(binding)
	if not binding or binding.kind ~= "source" then
		return nil
	end
	return shape_prim(source_field_hint(Registry.get(binding.source), binding.field))
end

---@param slot "lhs"|"rhs"|"rhs2"
---@param threshold_slot "current"|"max"|nil
---@return table|nil group
function NodeForm.condition_operand_group(node, prefix, field, spec, row_index, slot, threshold_slot)
	if not spec or not spec.rows[row_index] then
		return nil
	end
	local cursor = condition_operand_cursor(spec, row_index, slot)
	local slot_key = row_index .. "." .. slot

	local error_field = threshold_slot and (field .. "/" .. threshold_slot) or field
	local target_type = "operand"
	local has_src = type_has_any_source(target_type)
	local mode_spec = field_mode_spec(node, cursor, field, target_type, true, false, has_src, false, nil, nil)
	local mode_get = mode_spec.get

	local controls = {
		{
			kind = "text",
			label = mod:localize("field_label_value"),
			token = prefix .. "/conditions." .. field .. "." .. slot_key,
			hidden = function()
				return mode_get() ~= "fixed"
			end,
			get = function()
				local rec = cursor.get()
				return rec and rec.value ~= nil and tostring(rec.value) or ""
			end,
			set = function(v)

				cursor.ensure().value = tonumber(v) or v
			end,
		},
	}
	if has_src then
		local sc = source_controls(cursor, target_type, mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end

	controls[#controls + 1] = Rows.ide_button({
		ide_field = field,
		ide_condition_slot = slot_key,
		ide_threshold_slot = threshold_slot,
		ide_block_conditions = node == nil and threshold_slot == nil,
		ide_block_opacity = node == nil and threshold_slot ~= nil,
		mode_get = mode_get,
		error = binding_error(node, (node or threshold_slot) and (error_field .. "/" .. slot_key) or slot_key),
	})

	local group = Rows.group(field, cap_first(slot), mode_control(mode_spec), controls)
	group.slot = slot_key
	return group
end

---@param binding Binding|nil
---@return string
function NodeForm.condition_operand_summary(binding)
	local kind = binding and binding.kind
	if kind == "source" then
		local field = binding.field and (tostring(binding.field)):match("^[^.]+%.([^.]+)")
		return mod:localize(binding.source or "?") .. "  " .. mod:localize(field or "?")
	elseif kind == "code" then
		return mod:localize("field_mode_code")
	end
	local v = binding and binding.value
	return (v ~= nil and tostring(v) ~= "") and tostring(v) or "-"
end

---@return string
function NodeForm.value_summary(node, field)
	local b = get_binding(node, field)
	local kind = b and b.kind
	if kind == "source" then
		return tostring(b.source or "?") .. "." .. tostring(b.field or "?")
	elseif kind == "code" then
		return mod:localize("field_mode_code")
	elseif kind == "thresholds" then
		return mod:localize("field_mode_thresholds")
	end
	local v = node.values and node.values[field]
	return (v ~= nil) and tostring(v) or "-"
end

local STYLE_PATCH_W = 100
local STYLE_PATCH_ERROR_W = 142

local function style_patch_button(node)
	local patch_error = binding_error(node, "style")
	return Rows.ide_button({
		ide_style = true,
		error = patch_error,
		loc_keys = { "panel_node_edit_style_script", "panel_node_edit_style_script_error" },
		width = function()
			return patch_error() and STYLE_PATCH_ERROR_W or STYLE_PATCH_W
		end,
	})
end

local MAX_TEXT_SEGMENTS = 10

local function seg_field(i)
	return (i == 1) and "text" or ("text" .. i)
end

local function value_mode(node)
	return (node.values and node.values.value_mode == "chain") and "chain" or "single"
end

local function set_value_mode(node, v)
	ensure_values(node).value_mode = (v == "chain") and "chain" or nil
end

local VALUE_MODE_OPTIONS = {
	{ value = "single", text = mod:localize("value_mode_single") },
	{ value = "chain", text = mod:localize("value_mode_chain") },
}

local VALUE_MODE_W = 104

local function value_mode_action(node)
	return {
		kind = "button",
		action = "open_menu",
		width = VALUE_MODE_W,
		text = function()
			return mod:localize("value_mode_action", mod:localize("value_mode_" .. value_mode(node)))
		end,
		button_opts = {
			tooltip = mod:localize("value_mode_tooltip"),
		},
		options = VALUE_MODE_OPTIONS,
		get = function()
			return value_mode(node)
		end,
		set = function(v)
			set_value_mode(node, v)
		end,
	}
end

local function segment_has_value(node, field)
	local values = node.values
	if values then
		local literal = values[field]
		if literal ~= nil and literal ~= "" then
			return true
		end
		local loc = values[seg_loc_slot(field)]
		if loc ~= nil and loc ~= "" then
			return true
		end
	end
	local b = get_binding(node, field)
	return b ~= nil and (b.kind == "source" or b.kind == "code")
end

local function segment_is_numeric(node, field)
	local b = get_binding(node, field)
	if not (b and b.kind == "source") then
		return false
	end
	local source = b.source and Registry.get(b.source)
	local prim = shape_prim(source_field_hint(source, b.field))
	return prim == "number" or prim == "integer"
end

local function decimals_control(node, prefix, i, segment_hidden)
	local field = (i == 1) and "decimals" or ("decimals" .. i)
	local ctrl = style_number(
		node,
		prefix,
		field,
		mod:localize("field_label_decimals"),
		{ min = 0, max = 5, step = 1, default = 0 }
	)

	ctrl.right_column = true
	ctrl.hidden = function()

		if segment_hidden and segment_hidden() then
			return true
		end
		return not segment_is_numeric(node, seg_field(i))
	end
	return ctrl
end

local function text_value_rows(node, node_type, prefix)
	local rows = {}

	for i = 1, MAX_TEXT_SEGMENTS do
		local field = seg_field(i)

		local group = field_group(node, node_type, prefix, field, true, false)
		if i > 1 then
			group.label = mod:localize("n_form_segment", i)
			local previous = seg_field(i - 1)
			group.hidden = function()
				if value_mode(node) ~= "chain" then
					return true
				end
				return not (segment_has_value(node, previous) or segment_has_value(node, field))
			end
		end
		rows[#rows + 1] = group
		rows[#rows + 1] = decimals_control(node, prefix, i, group.hidden)
	end

	return rows
end

local function bindable_set(node_type)
	local set = {}
	local cb = node_type and node_type.callbacks and node_type.callbacks.value
	if cb and cb.fields then
		for i = 1, #cb.fields do
			set[cb.fields[i]] = true
		end
	end
	return set
end

---@param node Node
---@param node_type NodeType|nil
---@param prefix string
---@param block Block|nil
---@return FormSection[]

local function NOOP_SET() end
local function TRUE_FN()
	return true
end

---@param value any
---@param seen table
local function mark_document(value, seen)
	if type(value) ~= "table" or seen[value] then
		return seen
	end
	seen[value] = true
	for _, v in pairs(value) do
		mark_document(v, seen)
	end
	return seen
end

local function freeze(value, seen)
	if type(value) ~= "table" or seen[value] then
		return
	end
	seen[value] = true
	if value.set ~= nil then
		value.set = NOOP_SET
	end

	if type(value.kind) == "string" then
		value.disabled = TRUE_FN
	end
	for _, v in pairs(value) do
		freeze(v, seen)
	end
end

function NodeForm.build(node, node_type, prefix, block)

	_form_block = block

	local frozen = Session.is_mod_block(block)
	local sections = {}

	if node.type == "progress_bar" then
		local v = ensure_values(node)
		if v.current == nil and v.max == nil and v.progress == nil then
			v.current, v.max = 60, 100
		end
	end

	local bindable = bindable_set(node_type)
	local is_style_knob = {}

	is_style_knob["visible"] = true
	local visibility_rows = {}

	local style = style_handle(node)
	local transition_rows = Rows.transitions({ get = style.get, ensure = style.ensure, prefix = prefix })

	for i = 1, #transition_rows do
		visibility_rows[#visibility_rows + 1] = transition_rows[i]
	end

	visibility_rows[#visibility_rows + 1] =
		field_group(node, node_type, prefix, "visible", bindable["visible"] == true, true)

	local player_rows = Visibility.player_checklists(node)
	local quick_action = Visibility.quick_conditions(node, player_rows)
	for i = 1, #player_rows do
		visibility_rows[#visibility_rows + 1] = player_rows[i]
	end

	sections[#sections + 1] = {
		key = "visibility",
		title = mod:localize("section_visibility"),
		rows = visibility_rows,
		action = quick_action,
	}

	if node_type and node_type.style_knobs and #node_type.style_knobs > 0 then
		local rows = {}

		is_style_knob["offset"] = true
		rows[#rows + 1] = position_group(node, node_type, prefix, bindable["offset"] == true)
		for i = 1, #node_type.style_knobs do
			local knob = node_type.style_knobs[i]

			if knob ~= "visible" and knob ~= "offset" then
				is_style_knob[knob] = true
				rows[#rows + 1] = field_group(node, node_type, prefix, knob, bindable[knob] == true, true)
			end
		end
		local has_patch = node_type.callbacks and node_type.callbacks.style ~= nil
		sections[#sections + 1] = {
			key = "style",
			title = mod:localize("section_style"),
			rows = rows,
			action = has_patch and style_patch_button(node) or nil,
		}
	end

	local value_cb = node_type and node_type.callbacks and node_type.callbacks.value
	if value_cb and value_cb.fields then
		local rows

		local value_action
		if node.type == "text" then

			rows = text_value_rows(node, node_type, prefix)
			value_action = value_mode_action(node)
		else
			rows = {}
			for i = 1, #value_cb.fields do
				local field = value_cb.fields[i]
				if not is_style_knob[field] then
					rows[#rows + 1] = field_group(node, node_type, prefix, field, true, false)
				end
			end
		end
		if #rows > 0 then
			sections[#sections + 1] =
				{ key = "value", title = mod:localize("section_value"), rows = rows, action = value_action }
		end
	end

	if frozen then
		freeze(sections, mark_document(node, {}))
	end

	return sections
end

mod.hud_studio_node_form = NodeForm

return NodeForm
