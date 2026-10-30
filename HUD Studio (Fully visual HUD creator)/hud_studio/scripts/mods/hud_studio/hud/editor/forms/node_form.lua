---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_node_form then
	return mod.hud_studio_node_form
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Pacing = mod:core(mod.hud_studio_pacing, "blocks/pacing")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local ThresholdFields = mod:core(mod.hud_studio_threshold_fields, "hud/editor/forms/threshold_fields")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local History = mod:core(mod.hud_studio_history, "document/history")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

local cap_first = Bindings.cap_first
local shape_prim = Bindings.shape_prim
local source_field_hint = Bindings.source_field_hint
local field_cursor = Bindings.field_cursor
local get_binding = Bindings.get
local binding_mode = Bindings.mode
local set_mode = Bindings.set_mode
local is_text_field = Bindings.is_text_field
local seg_loc_slot = Bindings.text_loc_slot
local field_mode_spec = Bindings.field_mode_spec
local mode_control = Bindings.mode_control
local binding_error = Bindings.error
local code_control = Bindings.code_control
local ensure_threshold_spec = ThresholdFields.ensure_spec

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

---@type table<string, ThresholdPayload>
local THRESHOLD_TYPES = {
	color = "color",
}

---@param ids string[]  loc keys, each also the stored value
---@return fun(): table[]
local function loc_options(ids)
	local options
	return function()
		if not options then
			options = {}
			for index = 1, #ids do
				options[index] = { value = ids[index], text = mod:localize(ids[index]) }
			end
		end
		return options
	end
end

local uv_dropdown_options = loc_options({ "flip_none", "flip_x", "flip_y", "flip_xy" })

local clip_dropdown_options = loc_options({
	"clip_none",
	"clip_left",
	"clip_right",
	"clip_top",
	"clip_bottom",
	"clip_center_x",
	"clip_center_y",
	"clip_top_left",
	"clip_top_right",
	"clip_bottom_left",
	"clip_bottom_right",
	"clip_top_center",
	"clip_bottom_center",
	"clip_left_center",
	"clip_right_center",
	"clip_center",
	"clip_inset",
})

local two_axis_clip_modes = {
	clip_top_left = true,
	clip_top_right = true,
	clip_bottom_left = true,
	clip_bottom_right = true,
	clip_top_center = true,
	clip_bottom_center = true,
	clip_left_center = true,
	clip_right_center = true,
	clip_center = true,
	clip_inset = true,
}

---@param node table
---@return NodeType?
local function node_type_of(node)
	local registry = mod.hud_studio_node_registry
	return registry and node.type and registry.get(node.type) or nil
end
NodeForm.node_type_of = node_type_of

---@param node table
---@param field string
---@return any|nil
local function field_default(node, field)
	local node_type = node_type_of(node)
	local default_fn = node_type and node_type["default_" .. field]
	return default_fn and default_fn() or nil
end

---@type table<string, FieldSpec>
local FIELDS = {

	[Visibility.FIELD] = {
		type = "bool",
		label = mod:localize("field_label_visible"),
		no_fixed = true,
		default_mode = "conditions",
	},
	color = { type = "color", label = mod:localize("field_label_color") },
	size = { type = "vector", label = mod:localize("field_label_size") },

	offset = { type = "vector", label = mod:localize("field_label_offset") },

	shift = { type = "vector", label = mod:localize("field_label_offset") },

	rotation = {
		type = "number",
		label = mod:localize("field_label_rotation"),
		tooltip = { id = "field_rotation_tooltip" },
		number = { min = -360, max = 360, default = 0 },
		no_data_source = true,
	},

	uvs = {
		type = "dropdown",
		label = mod:localize("field_label_uvs"),
		tooltip = { id = "field_uvs_tooltip", perf = "none" },
	},

	opacity = {
		type = "number",
		label = mod:localize("field_label_opacity"),
		number = { min = 0, max = 1, step = 0.05, decimals = 2, default = 1 },
		no_data_source = true,
		thresholds = "number",
	},
}

---@type FieldSpec
local NO_SPEC = { type = "text" }
---@type FieldNumberSpec
local STOCK_NUMBER = {}
---@type FieldEnumSpec
local NO_ENUM = {
	options = function()
		return {}
	end,
}

---@param node_type NodeType|nil
---@param field string
---@return FieldSpec
local function field_spec(node_type, field)
	local own = node_type and node_type.fields
	return (own and own[field]) or FIELDS[field] or NO_SPEC
end

local type_has_any_source = FieldOptions.any_source

---@alias FixedControlsBuilder fun(node: Node, prefix: string, field: string, is_knob: boolean, spec: FieldSpec, label: string): table[]
---@type table<string, FixedControlsBuilder>
local FIXED_CONTROLS = {}

FIXED_CONTROLS.color = function(node, prefix, field, is_knob, spec, label)
	if field == "color" then

		return {
			Control.rgba({
				label = label,
				token = prefix .. "/color." .. field,
				get = function()
					return node_color(node)
				end,
				set = function(c)
					set_node_color(node, c)
				end,
			}),
		}
	end

	return {
		Control.rgba({
			label = label,
			token = prefix .. "/color." .. field,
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
		}),
	}
end

FIXED_CONTROLS.vector = function(node, prefix, field, is_knob, spec, label)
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
end

FIXED_CONTROLS.number = function(node, prefix, field, is_knob, spec, label)
	local number = spec.number or STOCK_NUMBER
	local default = number.default
	if type(default) == "function" then
		default = default(node)
	end
	local opts = {
		min = number.min or 0,
		max = number.max or 100000,
		step = number.step or 1,
		decimals = number.decimals,
		default = default or 0,
	}
	if is_knob or spec.store == "style" then
		return { style_number(node, prefix, field, label, opts) }
	end
	return { value_number(node, prefix, field, label, opts) }
end

local image_controls

FIXED_CONTROLS.enum = function(node, prefix, field, is_knob, spec, label)
	local enum = spec.enum or NO_ENUM
	local store_style = enum.store == "style" or (enum.store == nil and is_knob)
	local controls = {
		Control.dropdown({
			label = label,

			options = function()
				return enum.options(node)
			end,
			dropdown_grid = enum.dropdown_grid,
			get = function()
				local tbl = store_style and node.style or node.values
				local stored = tbl and tbl[field]
				if stored ~= nil then

					return (enum.aliases and enum.aliases[stored]) or stored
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
		}),
	}
	if enum.trailing then
		controls[2] = enum.trailing(node)
	end
	return controls
end

FIXED_CONTROLS.bool = function(node, prefix, field, is_knob, spec, label)

	return {
		Control.checkbox({
			label = label,
			get = function()
				local tbl = is_knob and node.style or node.values
				return (tbl and tbl[field]) or false
			end,
			set = function(v)
				local tbl = is_knob and ensure_style(node) or ensure_values(node)
				tbl[field] = v and true or nil
			end,
		}),
	}
end

FIXED_CONTROLS.material = function(node, prefix, field, is_knob, spec, label)

	local path_box = Control.text({
		label = label,
		token = prefix .. "/value." .. field,
		get = function()
			return (node.values and node.values[field]) or ""
		end,
		set = function(v)
			ensure_values(node)[field] = (v ~= "" and v) or nil
		end,
	})
	return {
		path_box,

		Control.button({
			text = "...",
			tooltip = { id = "texture_browser_open_tooltip" },
			trailing = true,
			action = "open_texture_browser",
			field = field,
			browse = path_box,
		}),
	}
end

FIXED_CONTROLS.dropdown = function(node, prefix, field, is_knob, spec, label)
	return {
		Control.dropdown({
			label = label,
			rebinds = true,
			options = uv_dropdown_options,
			get = function()
				local tbl = is_knob and node.style or node.values
				return (tbl and tbl.uv) or "flip_none"
			end,
			set = function(v)
				local tbl = is_knob and ensure_style(node) or ensure_values(node)
				tbl.uv = v or nil
			end,
		}),
	}
end

FIXED_CONTROLS.clip = function(node, prefix, field, is_knob, spec, label)

	return {
		{
			Control.dropdown({

				rebinds = true,

				weight = 2,
				options = clip_dropdown_options,
				get = function()
					return (node.values and node.values.clip_mode) or "clip_none"
				end,
				set = function(v)
					ensure_values(node).clip_mode = (v ~= "clip_none" and v) or nil
				end,
			}),
			Control.numeric({
				label = mod:localize("field_label_amount"),
				tooltip = { id = "field_clip_amount_tooltip" },
				token = prefix .. "/value.clip_amount",

				absorb_hidden_next = true,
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
			}),

			Control.numeric({
				label = mod:localize("field_label_amount_y"),
				tooltip = { id = "field_clip_amount_y_tooltip" },
				token = prefix .. "/value.clip_amount_y",
				step = 1,
				min = 0,
				max = 100,
				decimals = 0,
				hidden = function()
					return not two_axis_clip_modes[node.values and node.values.clip_mode]
				end,
				get = function()
					local values = node.values
					return (values and (values.clip_amount_y or values.clip_amount)) or 50
				end,
				set = function(v)
					ensure_values(node).clip_amount_y = v
				end,
			}),
		},
	}
end

local function fixed_controls(node, prefix, field, is_knob)
	local spec = field_spec(node_type_of(node), field)
	local builder = FIXED_CONTROLS[spec.type]
	if not builder then
		return {}
	end
	local controls = builder(node, prefix, field, is_knob, spec, spec.label or cap_first(field))

	if spec.tooltip then
		local first = controls[1]
		first = first and first[1] or first
		if first and first.tooltip == nil then
			first.tooltip = spec.tooltip
		end
	end
	return controls
end

local source_controls = Rows.source_controls

---@type TextInputOpts
local GLYPHS_ON_FOCUS = { glyph_picker = "focus" }

---@param input_opts TextInputOpts?
---@param tooltip TooltipSpec?
local function text_value_control(node, prefix, label, mode_name, store_field, mode_get, input_opts, tooltip)
	return Control.text({
		label = label,
		input_opts = input_opts,
		tooltip = tooltip,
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
	})
end

---@type table[]|nil
local image_mod_options_cache = nil

local function image_mod_options()
	if not image_mod_options_cache then
		local File = mod.dl.file
		image_mod_options_cache = {}
		local enabled_mods = mod.dl.mods.enabled()
		for i = 1, #enabled_mods do
			local name = enabled_mods[i]:get_name()
			local option = { value = name, text = name }

			if enabled_mods[i] == mod then
				table.insert(image_mod_options_cache, 1, option)
			elseif File.is_dir(File.mods(name .. "/assets")) or File.is_dir(File.user_mods(name .. "/assets")) then
				image_mod_options_cache[#image_mod_options_cache + 1] = option
			end
		end
	end
	return image_mod_options_cache
end

---@param reference string
---@return DropdownGridSlotDrawCallback
local function image_slot_draw(reference)
	return function(x, y, z, w, h, slot_state)
		local d = slot_state.draw
		local descriptor = SimpleAssets.resolve(reference)
		if descriptor and MaterialDeps.ready_to_draw(descriptor.material) then
			local material = CompositeMaterial.resolve(d.ui_renderer, descriptor)
			if material then
				d:texture(material, x, y, z, w, h)
			end
		end
	end
end

local function image_file_options(parts)
	local memo_files, memo_path, memo_options = nil, nil, nil
	return function()
		local mod_name, path = parts()
		local files, listed = SimpleAssets.files(mod_name)
		if files == memo_files and path == memo_path then
			return memo_options
		end
		local options = {}
		local found = path == ""
		for i = 1, #files do
			options[i] = {
				value = files[i],
				text = files[i],
				slot_draw = image_slot_draw(SimpleAssets.join(mod_name, files[i])),
			}
			found = found or files[i] == path
		end

		if listed and not found then
			table.insert(options, 1, { value = path, text = mod:localize("image_file_missing", path) })
		end
		if #options == 0 then

			local key = (not SimpleAssets.available() and "image_simple_assets_missing")
				or (listed and "image_files_none")
				or "image_files_loading"
			options[1] = { value = "", text = mod:localize(key), disabled = true }
		end
		memo_files, memo_path, memo_options = files, path, options
		return options
	end
end

local function font_file_options(parts)
	local memo_files, memo_path, memo_landed, memo_options = nil, nil, nil, nil
	return function()
		local mod_name, path = parts()
		local files = SimpleAssets.font_files(mod_name)
		local landed = SimpleAssets.fonts_landed()
		if files == memo_files and path == memo_path and landed == memo_landed then
			return memo_options
		end
		local options = {}
		local found = path == ""
		for i = 1, #files do
			local file = files[i]
			options[i] = {
				value = file,
				text = (file:sub(#SimpleAssets.FONTS_FOLDER + 1):gsub("%.[sS][lL][uU][gG]$", "")),
				font = SimpleAssets.font(SimpleAssets.join(mod_name, file)),
			}
			found = found or file == path
		end

		if not found then
			table.insert(options, 1, { value = path, text = mod:localize("image_file_missing", path) })
		end
		if #options == 0 then
			options[1] = { value = "", text = mod:localize("font_files_none"), disabled = true }
		end
		memo_files, memo_path, memo_landed, memo_options = files, path, landed, options
		return options
	end
end

---@param get fun(): any
---@param set fun(reference: string)
---@param hidden? fun(): boolean
---@param trailing? FormControl  rides at the row's end (the fill's Flip)
---@param fonts? boolean  pick a .slug font from the mod's fonts folder instead (a Text node's Custom font)
function image_controls(get, set, hidden, trailing, fonts)
	local function parts()
		return SimpleAssets.split(get())
	end
	local row = {
		Control.dropdown({
			searchable = true,
			weight = 2,
			tooltip = { id = fonts and "font_mod_tooltip" or "image_mod_tooltip" },
			options = image_mod_options,
			get = function()
				local mod_name = parts()
				return mod_name
			end,

			set = function(v)
				set(SimpleAssets.join(v, ""))
			end,
		}),
		Control.dropdown({
			weight = 3,
			dropdown_grid = not fonts and { columns = 5, close_on_click = true } or nil,
			tooltip = { id = fonts and "font_file_tooltip" or "image_file_tooltip" },
			options = fonts and font_file_options(parts) or image_file_options(parts),
			get = function()
				local _, path = parts()
				return path
			end,
			set = function(v)
				local mod_name = parts()
				set(SimpleAssets.join(mod_name, v))
			end,
		}),
	}
	if trailing then
		trailing.weight = 2
		row[3] = trailing
	end
	row.hidden = hidden
	return row
end

local OWN_OPTIONS_TYPES = { enum = true, dropdown = true, clip = true }

---@param rec table|nil
---@return FormModeId
local function record_mode(rec)
	return binding_mode({
		get = function()
			return rec
		end,
	})
end

---@param node Node
---@param node_type NodeType
---@param field string
---@param label string
---@param controls (FormControl|FormSplit)[]  the group's controls
---@param target_type string
---@param statics (FormControl|FormSplit)[]
---@param mode_options fun(): table[]  the group's mode dropdown options
---@return RowClipboard
local function binding_clipboard(node, node_type, field, label, controls, target_type, statics, mode_options)
	local shape = "binding:" .. target_type .. (OWN_OPTIONS_TYPES[target_type] and (":" .. field) or "")
	local clipboard = Rows.binding_clipboard(shape, label, controls, {
		get = function()
			return get_binding(node, field)
		end,

		set = function(rec)
			if rec then
				node.callbacks = node.callbacks or {}
				node.callbacks.value = node.callbacks.value or {}
				node.callbacks.value[field] = rec
			elseif get_binding(node, field) then
				node.callbacks.value[field] = nil
			end
		end,
	}, statics, function(value)
		local mode = record_mode(value.record)
		if mode == "fixed" then
			return true
		end
		local options = mode_options()
		for i = 1, #options do
			if options[i].value == mode then
				return true
			end
		end
		return false
	end)

	local own_get = clipboard.get
	clipboard.get = function()
		local value = own_get()
		local spec = value.record and value.record.thresholds
		if spec then
			value.ratio = ThresholdFields.mirrored_inputs(node, node_type, spec)
			value.own_ratio = ThresholdFields.mirror(node_type) == nil or nil
		end
		return value
	end

	clipboard.import = function(from_shape, value)
		if from_shape ~= shape then
			local foreign = type(value) == "table" and value.record
			if
				from_shape:sub(1, 8) ~= "binding:"
				or type(foreign) ~= "table"
				or foreign.kind ~= "source"
				or not FieldOptions.type_accepts(target_type, Bindings.source_primitive(foreign))
			then
				return nil
			end

			local own = own_get()
			local rec = History.copy(own.record) or {}
			rec.kind, rec.source, rec.field = "source", foreign.source, foreign.field
			return { record = rec, statics = own.statics }
		end
		local spec = value.record and value.record.thresholds
		if spec then
			if ThresholdFields.mirror(node_type) then
				if value.own_ratio then
					spec.mirror = false
				end
			else
				if value.ratio then
					spec.current, spec.max = value.ratio.current, value.ratio.max
				end
				spec.mirror = nil
			end
		end
		return value
	end
	return clipboard
end

---@param group FormGroup
---@param predicate fun(): boolean
---@param disabled_id string?
local function disable_group_when(group, predicate, disabled_id)
	local function gate(control)
		local own = control.disabled
		control.disabled = function()
			return predicate() or own == true or (type(own) == "function" and own() and true or false)
		end
		if disabled_id and type(control.tooltip) == "table" then
			local tooltip = {}
			for key, value in pairs(control.tooltip) do
				tooltip[key] = value
			end
			tooltip.disabled_id = disabled_id
			control.tooltip = tooltip
		end
	end
	gate(group.mode)
	for i = 1, #group.controls do
		local control = group.controls[i]
		if control.kind == nil and control[1] then
			for j = 1, #control do
				gate(control[j])
			end
		else
			gate(control)
		end
	end
end

local function field_group(node, node_type, prefix, field, bindable, is_knob)
	local definition = field_spec(node_type, field)
	local target_type = definition.type
	local label = definition.label or cap_first(field)
	local no_fixed = definition.no_fixed == true
	local default_mode = definition.default_mode

	local enum = definition.enum
	local fonts = enum ~= nil and enum.font_file == true
	local image_store = (target_type == "material" and "values")
		or (enum and (enum.image or fonts) and SimpleAssets.available() and (
			(enum.store == "style" or (enum.store == nil and is_knob)) and "style" or "values"
		))
		or nil
	local has_src = bindable and not definition.no_data_source and type_has_any_source(target_type)
	local threshold_payload = definition.thresholds or THRESHOLD_TYPES[target_type]
	local has_thr = bindable and threshold_payload ~= nil
	local has_var = bindable and Bindings.type_reads_variables(target_type)
	local cursor = field_cursor(node, field)
	local seed_thresholds = has_thr and function()
		ensure_threshold_spec(node, node_type, field, threshold_payload)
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
		default_mode,
		has_var,
		nil,
		image_store,
		definition.screen == true,
		fonts and "font" or "image"
	)
	local mode_get = spec.get
	local controls = {}

	local statics = {}

	local visible_when = definition.visible_when
	local group_hidden = visible_when and function()
		return not visible_when(node)
	end or nil

	if is_text_field(field) then
		local fixed_text =
			text_value_control(node, prefix, mod:localize("field_label_value"), "fixed", field, mode_get, GLYPHS_ON_FOCUS)
		controls[#controls + 1] = fixed_text
		controls[#controls + 1] = text_value_control(
			node,
			prefix,
			mod:localize("field_label_loc_id"),
			"localized",
			seg_loc_slot(field),
			mode_get,
			nil,
			{ id = "field_loc_id_tooltip" }
		)
		statics = { fixed_text, controls[#controls] }
	elseif not no_fixed then
		local fixed = fixed_controls(node, prefix, field, is_knob)
		statics = fixed
		for i = 1, #fixed do
			local c = fixed[i]

			if c.label == label then
				c.label = nil
			end

			local own_hidden = c.hidden
			c.hidden = function()
				return mode_get() ~= "fixed" or (own_hidden ~= nil and own_hidden())
			end
			controls[#controls + 1] = c
		end
		if image_store then
			local function slots(ensure)
				if image_store == "style" then
					return ensure and ensure_style(node) or node.style
				end
				return ensure and ensure_values(node) or node.values
			end
			controls[#controls + 1] = image_controls(function()
				local tbl = slots()
				return tbl and tbl[field]
			end, function(reference)
				slots(true)[field] = reference
			end, function()
				return mode_get() ~= (fonts and "font" or "image")
			end, enum and enum.trailing and enum.trailing(node), fonts)
		end
	end

	if has_src then
		local sc = source_controls(cursor, target_type, mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end
	if has_var then
		controls[#controls + 1] =
			Bindings.variable_control(cursor, target_type, mode_get, nil, prefix .. "/variable_alpha." .. field)
	end
	if has_thr then

		controls[#controls + 1] = Control.thresholds({
			field = field,
			hidden = function()
				return mode_get() ~= "thresholds"
			end,
			get = function()
				local rec = cursor.get()
				return rec and rec.thresholds and rec.thresholds.list
			end,

			td_spec = function()
				local rec = cursor.get()
				return rec and rec.thresholds
			end,

			band_scale = function()
				local rec = cursor.get()
				return ThresholdFields.scale(rec and rec.thresholds)
			end,
		})
	end
	if seed_conditions then

		controls[#controls + 1] = Control.conditions({
			field = field,
			cb_node = node,
			hidden = function()
				return mode_get() ~= "conditions"
			end,
			get = function()
				local rec = cursor.get()
				return rec and rec.conditions or nil
			end,
		})
	end
	if bindable then
		controls[#controls + 1] = code_control(node, field, nil, mode_get)
	end

	local group = Rows.group(field, label, mode_control(spec), controls)
	group.hidden = group_hidden
	group.clipboard = binding_clipboard(node, node_type, field, label, controls, target_type, statics, spec.options)
	local disabled_when = definition.disabled_when
	if disabled_when then
		disable_group_when(group, function()
			return disabled_when(node)
		end, definition.disabled_id)
	end
	return group
end

local POSITION_PINNED_TOOLTIP = { id = "field_position_pinned_tooltip" }

---@param group FormGroup
local function disable_while_pinned(group, node, node_type)
	disable_group_when(group, function()
		return node_type.screen_box(node) ~= nil
	end)
	for i = 1, #group.controls do
		local control = group.controls[i]

		if control.kind == nil and control[1] then
			for j = 1, #control do
				control[j].tooltip = POSITION_PINNED_TOOLTIP
			end
		end
	end
end

---@param node Node
local function position_group(node, node_type, prefix, bindable)
	local group = field_group(node, node_type, prefix, "shift", bindable, true)

	group.label = FIELDS.offset.label

	local origin = { offset_number(node, prefix, 1, "X"), offset_number(node, prefix, 2, "Y") }
	table.insert(group.controls, 1, origin)

	group.clipboard = binding_clipboard(
		node,
		node_type,
		"shift",
		group.label,
		group.controls,
		FIELDS.shift.type,
		{ origin },
		group.mode.options
	)
	if node_type and node_type.screen_box then
		disable_while_pinned(group, node, node_type)
	end
	return group
end

local MIRROR_TOOLTIP = { id = "td_mirror_tooltip" }
local function always_disabled()
	return true
end

---@param label string  the Designer's name for the column (Current / Max)
---@return FormGroup
function NodeForm.mirror_group(node, node_type, prefix, field, label)
	local group = field_group(node, node_type, prefix, field, true, false)
	group.label = label
	group.mode.disabled = always_disabled
	group.mode.tooltip = MIRROR_TOOLTIP
	for i = 1, #group.controls do
		group.controls[i].disabled = always_disabled
		group.controls[i].tooltip = MIRROR_TOOLTIP
	end
	return group
end

local STYLE_PATCH_W = 80
local STYLE_PATCH_ERROR_W = 128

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

local VALUE_MODE_W = 90

local function value_mode_action(node)
	return Control.button({
		action = "open_menu",
		width = VALUE_MODE_W,
		text = function()
			return mod:localize("value_mode_action", mod:localize("value_mode_" .. value_mode(node)))
		end,
		button_opts = {
			tooltip = { id = "value_mode_tooltip" },
		},
		options = VALUE_MODE_OPTIONS,
		get = function()
			return value_mode(node)
		end,
		set = function(v)
			set_value_mode(node, v)
		end,
	})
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
	return Schema.is_resolved(get_binding(node, field))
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
	ctrl.tooltip = { id = "field_decimals_tooltip" }

	ctrl.right_column = true
	ctrl.hidden = function()

		if segment_hidden and segment_hidden() then
			return true
		end
		return not segment_is_numeric(node, seg_field(i))
	end
	return ctrl
end

---@param node Node
---@param prefix string
---@param block Block|nil
---@return FormControl
local function update_rate_row(node, prefix, block)
	local options = {}
	for i = 1, #Pacing.NODE_RATES do
		options[i] = { value = Pacing.NODE_RATES[i] }
	end

	local resolved = block and block.tier_of and block:tier_of(node)
	return Control.dropdown({
		label = mod:localize("field_label_update_rate"),
		token = prefix .. "/update_rate",
		rebinds = true,
		options = function()

			for i = 1, #options do
				local option = options[i]
				if option.value == "auto" then
					option.text = resolved and mod:localize("update_rate_auto_derived", Rows.rate_hz_text(resolved))
						or mod:localize("update_rate_auto")
				else
					option.text = Rows.rate_hz_text(option.value)
				end
			end
			return options
		end,
		get = function()
			return Pacing.node_tier(node)
		end,
		set = function(value)
			node.update_rate = value ~= "auto" and value or nil
		end,
		tooltip = { id = "field_update_rate_tooltip" },
	})
end

local function text_value_rows(node, node_type, prefix)
	local function in_chain()
		return value_mode(node) == "chain"
	end
	local function in_single()
		return value_mode(node) ~= "chain"
	end

	local group = field_group(node, node_type, prefix, seg_field(1), true, false)
	group.hidden = in_chain

	local chain_preview = node_type.chain_preview
	local empty_text = mod:localize("text_chain_empty")
	local chain = NodeForm.chain_snapshot(node, node_type.value_segments)
	return {
		group,
		decimals_control(node, prefix, 1, in_chain),
		Control.readonly({
			label = mod:localize("field_label_text_chain"),
			hidden = in_single,

			value = function()
				return chain_preview and chain_preview(node) or empty_text
			end,
		}),
		{
			Control.button({
				text = mod:localize("text_chain_open"),
				tooltip = { id = "text_chain_open_tooltip" },
				action = "open_text_chain",
				weight = 2,
			}),

			Control.button({
				field = "text_chain/copy",
				text = mod:localize("text_chain_copy"),
				tooltip = { id = "text_chain_copy_tooltip" },
				on_click = function()
					mod.hud_studio_text_chain_stash = chain.get()
					mod:notify(mod:localize("text_chain_copied"))
				end,
			}),

			Control.button({
				field = "text_chain/paste",
				action = "apply_field",
				text = mod:localize("text_chain_paste"),
				tooltip = { id = "text_chain_paste_tooltip" },
				rebinds = true,
				disabled = function()
					return mod.hud_studio_text_chain_stash == nil
				end,
				get = chain.get,
				set = chain.set,
				press_value = function()
					return mod.hud_studio_text_chain_stash
				end,
			}),
			hidden = in_single,
		},
	}
end

---@param base string
---@param slot integer
---@return string
local function segment_key(base, slot)
	return (slot == 1) and base or (base .. slot)
end
NodeForm.segment_key = segment_key

---@param ctrl FormControl
---@param max_length integer
local function cap_text(ctrl, max_length)
	ctrl.input_opts = { glyph_picker = GLYPHS_ON_FOCUS.glyph_picker, max_length = max_length }
	ctrl.hint = mod:localize("field_hint_max", max_length)
end

local AFFIX_MAX_CHARS = 8
local SEPARATOR_MAX_CHARS = 4

local function style_text(node, prefix, key, label, max_length)
	local ctrl = Control.text({
		label = label,
		token = prefix .. "/style." .. key,
		get = function()
			return (node.style and node.style[key]) or ""
		end,
		set = function(v)
			ensure_style(node)[key] = (v ~= "" and v) or nil
		end,
	})
	cap_text(ctrl, max_length)

	ctrl.input_opts.placeholder = false
	return ctrl
end

local function segment_visibility_group(node, slot)
	local field = segment_key("segment_visible", slot)
	local cursor = field_cursor(node, field)
	local has_src = type_has_any_source("bool")
	local seed_conditions = function()
		Visibility.ensure_conditions(cursor.ensure())
	end
	local spec = field_mode_spec(node, cursor, field, "bool", true, false, has_src, false, nil, seed_conditions)
	local mode_get = spec.get
	local stock_options = spec.options
	spec.options = function()
		local options = stock_options()
		for i = 1, #options do
			if options[i].value == "fixed" then
				options[i].text = mod:localize("field_mode_always")
			end
		end
		return options
	end

	local controls = {}
	if has_src then
		local sc = source_controls(cursor, "bool", mode_get)
		for i = 1, #sc do
			controls[#controls + 1] = sc[i]
		end
	end

	controls[#controls + 1] = Control.conditions({
		field = field,
		cb_node = node,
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
	controls[#controls + 1] = code_control(node, field, nil, mode_get)

	return Rows.group(field, mod:localize("field_label_visible_if"), mode_control(spec), controls)
end

local SEGMENT_COLOR_OPTIONS = {
	{ value = "node", text = mod:localize("segment_color_node") },
	{ value = "custom", text = mod:localize("segment_color_custom") },
}

---@return FormControl mode
---@return FormControl swatch
---@return FormControl[] binding  the Data source pickers and the Code button
local function segment_color_controls(node, node_type, prefix, slot)
	local key = segment_key("segment_color", slot)
	local function custom()
		local stored = node.style and node.style[key]
		return type(stored) == "table" and stored or nil
	end
	local cursor = field_cursor(node, key)
	local has_src = type_has_any_source("color")
	local spec = field_mode_spec(node, cursor, key, "color", true, false, has_src, true, function()
		ensure_threshold_spec(node, node_type, key, "color")
	end)
	local function mode_get()
		local mode = spec.get()
		if mode ~= "fixed" then
			return mode
		end
		return custom() and "custom" or "node"
	end

	local color_options, built_from
	local mode = mode_control({
		label = mod:localize("field_label_color"),
		options = function()
			local stock = spec.options()
			if built_from ~= stock then
				color_options, built_from = { SEGMENT_COLOR_OPTIONS[1], SEGMENT_COLOR_OPTIONS[2] }, stock
				for i = 1, #stock do
					if stock[i].value ~= "fixed" then
						color_options[#color_options + 1] = stock[i]
					end
				end
			end
			return color_options
		end,
		get = mode_get,
		set = function(v)
			if v ~= "node" and v ~= "custom" then

				spec.set(v)
				return
			end
			spec.set("fixed")
			if v == "node" then
				ensure_style(node)[key] = nil
			elseif not custom() then

				ensure_style(node)[key] = table.clone(node_color(node) or { 255, 255, 255, 255 })
			end
		end,
	})
	local swatch = Control.rgba({
		token = prefix .. "/color." .. key,
		hidden = function()
			return mode_get() ~= "custom"
		end,
		get = custom,
		set = function(c)
			ensure_style(node)[key] = c
		end,
	})
	local binding = has_src and source_controls(cursor, "color", mode_get) or {}

	binding[#binding + 1] = Control.thresholds({
		field = key,
		hidden = function()
			return mode_get() ~= "thresholds"
		end,
		get = function()
			local rec = cursor.get()
			return rec and rec.thresholds and rec.thresholds.list
		end,
		td_spec = function()
			local rec = cursor.get()
			return rec and rec.thresholds
		end,
		band_scale = function()
			local rec = cursor.get()
			return ThresholdFields.scale(rec and rec.thresholds)
		end,
	})
	binding[#binding + 1] = code_control(node, key, nil, mode_get)
	return mode, swatch, binding
end

---@class ChainSegmentControls
---@field content FormGroup      the segment's value: mode + its controls
---@field visibility FormGroup   "Visible if": mode + its controls
---@field prefix FormControl
---@field suffix FormControl
---@field separator FormControl
---@field color_mode FormControl
---@field color FormControl      hidden unless the colour is the segment's own
---@field color_binding FormControl[]  the colour's Data source pickers and Code button
---@field size FormControl       percent of the node's drawn size
---@field decimals FormControl   hidden unless the segment is bound to a numeric source
---@field hide_zero FormControl  hidden unless the value can be a number (numeric source, or Code)

---@param node Node
---@param node_type NodeType|nil
---@param prefix string
---@param slot integer
---@return ChainSegmentControls
local function segment_controls(node, node_type, prefix, slot)
	local content = field_group(node, node_type, prefix, seg_field(slot), true, false)

	local max_chars = node_type and node_type.segment_max_chars
	if max_chars then
		for i = 1, #content.controls do
			local ctrl = content.controls[i]
			if ctrl.kind == "text" and ctrl.input_opts == GLYPHS_ON_FOCUS then
				cap_text(ctrl, max_chars)
				ctrl.input_opts.placeholder = false
			end
		end
	end
	local color_mode, color, color_binding = segment_color_controls(node, node_type, prefix, slot)
	local decimals = decimals_control(node, prefix, slot, nil)
	decimals.right_column = nil
	local hide_key = segment_key("hide_when", slot)
	return {
		content = content,
		visibility = segment_visibility_group(node, slot),
		prefix = style_text(
			node,
			prefix,
			segment_key("prefix", slot),
			mod:localize("field_label_prefix"),
			AFFIX_MAX_CHARS
		),
		suffix = style_text(
			node,
			prefix,
			segment_key("suffix", slot),
			mod:localize("field_label_suffix"),
			AFFIX_MAX_CHARS
		),
		separator = style_text(
			node,
			prefix,
			segment_key("separator", slot),
			mod:localize("field_label_separator"),
			SEPARATOR_MAX_CHARS
		),
		color_mode = color_mode,
		color = color,
		color_binding = color_binding,
		size = style_number(
			node,
			prefix,
			segment_key("segment_size", slot),
			mod:localize("field_label_segment_size"),
			{ min = 10, max = 400, step = 5, default = 100 }
		),
		decimals = decimals,
		hide_zero = Control.checkbox({
			label = mod:localize("field_label_hide_zero"),
			tooltip = { id = "field_hide_zero_tooltip" },

			hidden = function()
				local field = seg_field(slot)
				local binding = get_binding(node, field)
				return not (segment_is_numeric(node, field) or (binding ~= nil and binding.kind == "code"))
			end,
			get = function()
				return (node.style and node.style[hide_key]) == "zero"
			end,
			set = function(v)
				ensure_style(node)[hide_key] = v and "zero" or nil
			end,
		}),
	}
end

local SEGMENT_STYLE_KEYS = { "prefix", "suffix", "separator", "hide_when", "segment_color", "segment_size", "decimals" }
local SEGMENT_VALUE_KEYS = { "text", "loc_id", "mode" }
local SEGMENT_BINDING_KEYS = { "text", "segment_visible", "segment_color" }

---@param node Node
---@param slot integer
function NodeForm.clear_segment(node, slot)
	local function clear(carrier, keys)
		if carrier then
			for i = 1, #keys do
				carrier[segment_key(keys[i], slot)] = nil
			end
		end
	end
	clear(node.values, SEGMENT_VALUE_KEYS)
	clear(node.style, SEGMENT_STYLE_KEYS)
	clear(node.callbacks and node.callbacks.value, SEGMENT_BINDING_KEYS)
end

---@param node Node
---@param slots integer
---@return FormControl
function NodeForm.chain_snapshot(node, slots)
	local carriers = {
		{ "values", SEGMENT_VALUE_KEYS },
		{ "style", SEGMENT_STYLE_KEYS },
		{ "bindings", SEGMENT_BINDING_KEYS },
	}
	local function carrier_of(name)
		if name == "bindings" then
			return node.callbacks and node.callbacks.value
		end
		return node[name]
	end
	return {
		rebinds = true,
		get = function()
			local snapshot = { values = {}, style = {}, bindings = {} }
			for carrier_index = 1, #carriers do
				local name, keys = carriers[carrier_index][1], carriers[carrier_index][2]
				local carrier = carrier_of(name)
				if carrier then
					for slot = 1, slots do
						for i = 1, #keys do
							local key = segment_key(keys[i], slot)
							snapshot[name][key] = History.copy(carrier[key])
						end
					end
				end
			end
			snapshot.style.segment_order = History.copy(node.style and node.style.segment_order)
			return snapshot
		end,
		set = function(snapshot)
			for slot = 1, slots do
				NodeForm.clear_segment(node, slot)
			end
			if node.style then
				node.style.segment_order = nil
			end
			for key, value in pairs(snapshot.values) do
				ensure_values(node)[key] = History.copy(value)
			end
			for key, value in pairs(snapshot.style) do
				ensure_style(node)[key] = History.copy(value)
			end
			if next(snapshot.bindings) then
				node.callbacks = node.callbacks or {}
				node.callbacks.value = node.callbacks.value or {}
				for key, value in pairs(snapshot.bindings) do
					node.callbacks.value[key] = History.copy(value)
				end
			end
		end,
	}
end

---@param node Node
---@param slot integer
---@return boolean
function NodeForm.segment_has_value(node, slot)
	return segment_has_value(node, seg_field(slot))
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

---@param node Node
---@param node_type NodeType|nil
---@param prefix string
---@param slot integer
---@param block Block|nil  the node's owning block
---@return ChainSegmentControls
function NodeForm.segment(node, node_type, prefix, slot, block)
	Bindings.set_block(block)
	local controls = segment_controls(node, node_type, prefix, slot)
	if block and Session.is_mod_block(block) then
		freeze(controls, mark_document(node, {}))
	end
	return controls
end

---@param node_type NodeType|nil
---@param key string
---@return string
local function section_title(node_type, key)
	local title = mod:localize(key)
	if not (node_type and node_type.label) then
		return title
	end
	return mod:localize("section_title_owned", node_type.label, title)
end

---@param node Node
---@param node_type NodeType|nil
---@param prefix string
---@param block Block|nil  the node's owning block
---@return FormSection[]
function NodeForm.build(node, node_type, prefix, block)
	Bindings.set_block(block)

	image_mod_options_cache = nil
	SimpleAssets.refresh_listings()

	local frozen = Session.is_mod_block(block)

	local sections = { Visibility.filter_section(node) }

	local bindable = bindable_set(node_type)
	local is_style_knob = {}

	is_style_knob["visible"] = true

	local player_rows = Visibility.player_toggles(node)
	local quick_action = Visibility.quick_conditions(node, player_rows, "quick_conditions")
	local visibility_rows = {}
	for i = 1, #player_rows do
		visibility_rows[i] = player_rows[i]
	end
	visibility_rows[#visibility_rows + 1] =
		field_group(node, node_type, prefix, "visible", bindable["visible"] == true, true)

	is_style_knob["opacity"] = true
	visibility_rows[#visibility_rows + 1] = field_group(node, node_type, prefix, "opacity", true, false)

	local style = style_handle(node)
	local transition_rows = Rows.transitions({
		get = style.get,
		ensure = style.ensure,
		prefix = prefix,
		hidden = function()
			return not Visibility.node_has_timing(node)
		end,
	})
	for i = 1, #transition_rows do
		visibility_rows[#visibility_rows + 1] = transition_rows[i]
	end

	sections[#sections + 1] = {
		key = "visibility",
		title = section_title(node_type, "section_visibility"),
		icon = EditorIcons.draw_section_visibility_icon,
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
			title = section_title(node_type, "section_style"),
			icon = EditorIcons.draw_section_style_icon,
			rows = rows,
			action = has_patch and style_patch_button(node) or nil,
		}
	end

	local value_cb = node_type and node_type.callbacks and node_type.callbacks.value
	if value_cb and value_cb.fields then
		local rows
		local value_action
		if node_type.value_segments then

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
			sections[#sections + 1] = {
				key = "value",
				title = section_title(node_type, "section_value"),
				icon = EditorIcons.draw_section_value_icon,
				rows = rows,
				action = value_action,
			}
		end
	end

	local tabs = {
		group = "node",
		default = "properties",
		Rows.tab_button("node", "properties", " " .. mod:localize("form_tab_properties")),
		Rows.tab_spacer(),
		Rows.tab_spacer(),
		corner = Rows.performance_tab(update_rate_row(node, prefix, block), "node", function()
			return block and block.auto_tier_of and block:auto_tier_of(node)
		end),
	}

	if frozen then
		local doc = mark_document(node, {})
		freeze(sections, doc)
		freeze(tabs.corner, doc)
	end
	sections.tabs = tabs

	return sections
end

mod.hud_studio_node_form = NodeForm

return NodeForm
