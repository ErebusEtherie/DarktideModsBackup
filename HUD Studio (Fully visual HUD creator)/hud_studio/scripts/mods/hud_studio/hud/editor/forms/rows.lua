---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_form_rows then
	return mod.hud_studio_form_rows
end

local Store = mod:core(mod.hud_studio_store, "document/store")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local TextField = mod:core(mod.hud_studio_text_field, "hud/editor/editors/text_field")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")

---@class Rows
local Rows = {}

---@param carrier table
---@return FormHandle
function Rows.handle(carrier)
	local function get()
		return carrier
	end
	return { get = get, ensure = get }
end

---@param parent FormHandle
---@param key string
---@param seed table
---@return FormHandle
function Rows.sub_handle(parent, key, seed)
	return {
		get = function()
			local carrier = parent.get()
			return carrier and carrier[key]
		end,
		ensure = function()
			local carrier = parent.ensure()
			local sub = carrier[key]
			if not sub then
				sub = {}
				for i = 1, #seed do
					sub[i] = seed[i]
				end
				carrier[key] = sub
			end
			return sub
		end,
	}
end

---@param text string|fun():string
---@return FormControl
function Rows.note(text)
	local value = type(text) == "function" and text or function()
		return text
	end
	return { kind = "note", wrap = true, value = value }
end

---@param handle FormHandle
---@param key string|integer
---@param opts NumericOpts
---@return FormControl
function Rows.number(handle, key, opts)
	return {
		kind = "numeric",
		label = opts.label,
		token = opts.token,
		step = opts.step,
		min = opts.min,
		max = opts.max,
		decimals = opts.decimals or 0,
		hidden = opts.hidden,
		get = function()
			local carrier = handle.get()
			return (carrier and carrier[key]) or opts.default or 0
		end,
		set = function(value)
			handle.ensure()[key] = value
		end,
	}
end

---@param field string
---@param label string
---@param mode FormControl
---@param controls FormControl[]
---@return FormGroup
function Rows.group(field, label, mode, controls)
	return { group = true, field = field, label = label, mode = mode, controls = controls }
end

---@type table<FormModeId, string>
local MODE_TEXT = {
	fixed = mod:localize("field_mode_fixed"),
	localized = mod:localize("field_mode_localized"),
	source = mod:localize("field_mode_data_source"),
	code = mod:localize("field_mode_code"),
	thresholds = mod:localize("field_mode_thresholds"),
	conditions = mod:localize("field_mode_conditions"),
}

---@param ids FormModeId[]
---@return table[]
function Rows.mode_options(ids)
	local options = {}
	for i = 1, #ids do
		options[i] = { value = ids[i], text = MODE_TEXT[ids[i]] or ids[i] }
	end
	return options
end

---@param ids FormModeId[]
---@param get fun():FormModeId
---@param set fun(mode: FormModeId)|nil   nil for a single-mode (Fixed-only) field, which has nothing to switch
---@param rebinds boolean|nil             the switch changes what block:recompile compiles
---@return FormControl
function Rows.mode_dropdown(ids, get, set, rebinds)
	return {
		kind = "dropdown",
		rebinds = rebinds,
		options = Rows.mode_options(ids),
		get = get,
		set = set or function() end,
	}
end

---@param opts table  { error: fun():any|nil, mode_get: fun():string|nil, loc_keys: string[]|nil, ...ide flags }
---@return FormControl
function Rows.ide_button(opts)
	local control = { kind = "button", action = "open_ide" }
	for key, value in pairs(opts) do
		if key ~= "error" and key ~= "mode_get" and key ~= "loc_keys" then
			control[key] = value
		end
	end
	local has_error = opts.error
	local ok_key, err_key = "ide_open", "ide_open_with_errors"
	if opts.loc_keys then
		ok_key, err_key = opts.loc_keys[1], opts.loc_keys[2]
	end
	control.text = function()
		return (has_error and has_error()) and mod:localize(err_key) or mod:localize(ok_key)
	end

	control.button_opts = {
		has_error = has_error,
	}

	local mode_get = opts.mode_get
	if mode_get then
		control.hidden = function()
			return mode_get() ~= "code"
		end
	end
	return control
end

local GRID_MIN = 0
local GRID_MAX = 100

local function fixed_mode()
	return "fixed"
end

---@param handle FormHandle
---@param prefix string   focus-token namespace ("block" / "canvas")
---@return FormGroup
function Rows.grid_group(handle, prefix)
	return Rows.group("grid", mod:localize("grid"), Rows.mode_dropdown({ "fixed" }, fixed_mode), {
		Rows.grid_row(handle, prefix),
	})
end

---@param handle FormHandle
---@param prefix string   focus-token namespace ("block" / "canvas")
---@return FormControl[]
function Rows.grid_row(handle, prefix)
	local function axis(key, label)
		return Rows.number(handle, key, {
			label = label,
			token = prefix .. "/grid." .. key,
			step = 1,
			min = GRID_MIN,
			max = GRID_MAX,
			decimals = 0,
		})
	end

	return { axis("grid_rows", mod:localize("rows")), axis("grid_cols", mod:localize("columns")) }
end

---@param handle LibrarySaveHandle
---@return string
function Rows.library_save_name(handle)
	local typed = handle.state.name
	if typed and typed ~= "" then
		return Schema.slugify(typed)
	end
	return Schema.slugify(handle.name_from() or "")
end

---@param handle LibrarySaveHandle
local function library_save_button_text(handle)
	return function()
		if TextField.is_focused(handle.token) then
			return mod:localize("lib_save_form_await_blur")
		end
		local name = Rows.library_save_name(handle)
		if name == "" then
			return mod:localize("lib_save_form_missing_name")
		end
		if Store.library_exists(name) then
			return mod:localize("lib_save_form_overwrite", name)
		end
		return mod:localize(handle.label_key)
	end
end

---@param handle LibrarySaveHandle
---@return FormGroup
function Rows.library_save_group(handle)
	local state = handle.state
	return Rows.group(handle.field, mod:localize("lib_save_form_save"), {
		kind = "text",
		token = handle.token,
		no_undo = true,
		get = function()
			return state.name or ""
		end,
		set = function(value)
			state.name = value
		end,
	}, {
		{
			kind = "button",
			text = library_save_button_text(handle),
			action = handle.action,
			disabled = function()
				return TextField.is_focused(handle.token) or Rows.library_save_name(handle) == ""
			end,
		},
		{
			kind = "button",
			trailing = true,
			text = "...",
			tooltip = mod:localize("lib_open_tooltip"),
			action = "open_block_library",
		},
	})
end

local FADE_DEFAULT = 0.2

local EASE_OPTIONS = {
	{ text = mod:localize("easing_linear"), value = "linear" },
	{ text = mod:localize("easing_in_out"), value = "in_out" },
}

---@param handle TransitionHandle
---@return FormSplit[]
function Rows.transitions(handle)
	local prefix = handle.prefix

	local function transition()
		local carrier = handle.get()
		return carrier and carrier.transition
	end

	local function ensure_transition()
		local carrier = handle.ensure()
		carrier.transition = carrier.transition or {}
		return carrier.transition
	end

	local function fade(row, key, label)
		row[#row + 1] = {
			kind = "checkbox",
			label = label,
			token = prefix .. "/transition." .. key .. ".enabled",
			get = function()
				local tr = transition()
				return tr and tr[key] and true or false
			end,
			set = function(enabled)
				local tr = ensure_transition()
				tr[key] = enabled and (tr[key] or FADE_DEFAULT) or nil
			end,
		}
		row[#row + 1] = {
			kind = "numeric",
			label = " ",
			token = prefix .. "/transition." .. key .. ".duration",
			step = 0.05,
			min = 0.05,
			max = 2,
			decimals = 2,
			get = function()
				local tr = transition()
				return (tr and tr[key]) or FADE_DEFAULT
			end,
			set = function(value)
				ensure_transition()[key] = value > 0 and value or nil
			end,
		}
	end

	local row = {}

	fade(row, "fade_in", mod:localize("field_label_fade_in"))
	fade(row, "fade_out", mod:localize("field_label_fade_out"))

	row[#row + 1] = {
		kind = "dropdown",
		label = " ",
		token = prefix .. "/transition.ease",
		get = function()
			local tr = transition()
			return (tr and tr.ease) or "linear"
		end,
		set = function(value)

			ensure_transition().ease = value ~= "linear" and value or nil
		end,
		options = EASE_OPTIONS,
	}

	return { row }
end

---@param carrier table
---@param key string
---@param opts RecordOpts
---@return fun(mode: FormModeId)
function Rows.record(carrier, key, opts)
	return function(mode)
		local rec = carrier[key] or {}
		if opts.value then
			rec.value = opts.value()
		end

		if mode == "fixed" then
			rec.kind = "fixed"
			carrier[key] = (not opts.is_default(rec)) and rec or nil
			return
		end

		rec.kind = mode

		if mode == "code" and rec.body == nil then
			rec.body = ""
		end
		if opts.seed then
			opts.seed(rec, mode)
		end
		carrier[key] = rec
	end
end

---@param cursor BindingCursor
---@param target_type string
---@param mode_get fun():FormModeId
---@return FormControl[]
function Rows.source_controls(cursor, target_type, mode_get)
	local function hidden()
		return mode_get() ~= "source"
	end

	return {
		{
			kind = "dropdown",
			label = mod:localize("field_label_source"),
			rebinds = true,
			options = function()
				return FieldOptions.sources(target_type)
			end,
			hidden = hidden,
			get = function()
				local rec = cursor.get()
				return rec and rec.source
			end,
			set = function(v)
				local rec = cursor.get()
				if not rec or rec.kind ~= "source" then
					return
				end
				local previous_field = rec.field
				rec.source = v

				rec.field = FieldOptions.kept_value(FieldOptions.fields(v, target_type), previous_field)
			end,
		},
		{
			kind = "dropdown",
			label = mod:localize("field_label_field"),
			rebinds = true,

			searchable = true,
			options = function()
				local rec = cursor.get()
				return (rec and FieldOptions.fields(rec.source, target_type)) or {}
			end,
			hidden = hidden,
			get = function()
				local rec = cursor.get()
				return rec and rec.field
			end,
			set = function(v)
				local rec = cursor.get()
				if rec and rec.kind == "source" then
					rec.field = v
				end
			end,
		},
	}
end

mod.hud_studio_form_rows = Rows

return Rows
