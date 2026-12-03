---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_form_rows then
	return mod.hud_studio_form_rows
end

local Store = mod:core(mod.hud_studio_store, "document/store")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local History = mod:core(mod.hud_studio_history, "document/history")
local PANEL = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants").PANEL
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

local BOLT_GLYPH = mod.dl.icons.icons.bolt
local RATE_CYCLER_BOLTS = {
	frame = mod.dl.str.rich_text(BOLT_GLYPH .. BOLT_GLYPH, { color = Color.red(255, true) }),
	animation = mod.dl.str.rich_text(BOLT_GLYPH .. BOLT_GLYPH, { color = Color.orange(255, true) }),
	data = mod.dl.str.rich_text(BOLT_GLYPH, { color = Color.yellow(255, true) }),
	auto = BOLT_GLYPH,
}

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
				sub = History.copy(seed)
				carrier[key] = sub
			end
			return sub
		end,
	}
end

---@param text string|fun():string, boolean?
---@return FormControl
function Rows.note(text)
	local value = type(text) == "function" and text or function()
		return text
	end
	return Control.note({ wrap = true, value = value })
end

---@param text string|fun():string
---@return FormControl
function Rows.help(text)
	local ctrl = Rows.note(text)
	ctrl.help = true
	return ctrl
end

---@param ctrl FormControl
---@return FormSplit
function Rows.side_labelled(ctrl)
	return { ctrl, side_label = true }
end

---@param handle FormHandle
---@param key string|integer
---@param opts NumericOpts
---@return FormControl
function Rows.number(handle, key, opts)
	return Control.numeric({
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
	})
end

---@param field string
---@param label string
---@param mode FormControl
---@param controls FormControl[]
---@return FormGroup
function Rows.group(field, label, mode, controls)
	return { group = true, field = field, label = label, mode = mode, controls = controls }
end

---@param controls (FormControl|FormSplit)[]
---@param fn fun(control: FormControl)
function Rows.each_control(controls, fn)
	for i = 1, #controls do
		local control = controls[i]
		if control.kind == nil then
			Rows.each_control(control, fn)
		else
			fn(control)
		end
	end
end

---@param controls (FormControl|FormSplit)[]
---@return FormControl[] members
local function value_members(controls)
	local members = {}
	Rows.each_control(controls, function(control)
		if control.get and control.set then
			members[#members + 1] = control
		end
	end)
	return members
end

---@param controls (FormControl|FormSplit)[]
---@param labels string[]
---@return string[] labels
local function shown_labels(controls, labels)
	for i = 1, #controls do
		local control = controls[i]
		if not (control.hidden and control.hidden()) then
			if control.kind == nil then
				shown_labels(control, labels)
			elseif control.get and control.set and control.label and not control.preview then
				labels[#labels + 1] = control.label
			end
		end
	end
	return labels
end

---@param control FormControl
---@return boolean
local function refuses(control)
	local disabled = control.disabled
	if type(disabled) == "function" then
		return disabled() and true or false
	end
	return disabled and true or false
end

---@param controls (FormControl|FormSplit)[]
---@return boolean
local function all_refuse(controls)
	for i = 1, #controls do
		local control = controls[i]
		if control.kind == nil then
			if not all_refuse(control) then
				return false
			end
		elseif not refuses(control) then
			return false
		end
	end
	return true
end

---@param shape string  groups of one shape may trade values
---@param name string  the group's name
---@param controls (FormControl|FormSplit)[]  the group's controls, all modes
---@param record BindingRecordSlot
---@param statics (FormControl|FormSplit)[]  the fixed controls
---@param accepts (fun(value: RowClipboardValue): boolean)|nil  the group's veto (a mode it does not offer)
---@return RowClipboard
function Rows.binding_clipboard(shape, name, controls, record, statics, accepts)
	local members = value_members(statics)
	return {
		shape = shape,
		name = name,
		label = function()
			local labels = shown_labels(controls, {})
			return #labels > 0 and table.concat(labels, " + ") or name
		end,
		accepts = accepts,
		rebinds = true,
		disabled = function()
			return all_refuse(controls)
		end,
		get = function()
			local values = {}
			for i = 1, #members do
				values[i] = members[i].get()
			end
			return { record = record.get(), statics = values }
		end,
		set = function(value)
			record.set(History.copy(value.record))
			for i = 1, #members do
				local member, static = members[i], value.statics[i]

				if type(static) == "number" and member.min and member.max then
					static = math.max(member.min, math.min(member.max, static))
				end

				if not refuses(member) then
					member.set(History.copy(static))
				end
			end
		end,
	}
end

---@type table<FormModeId, string>
local MODE_TEXT = {
	fixed = mod:localize("field_mode_fixed"),
	fill = mod:localize("field_mode_fill"),
	image = mod:localize("field_mode_image"),
	font = mod:localize("field_mode_font"),
	screen = mod:localize("field_mode_screen"),
	localized = mod:localize("field_mode_localized"),
	source = mod:localize("field_mode_data_source"),
	controls = mod:localize("field_mode_controls"),
	signals = mod:localize("field_mode_signals"),
	code = mod:localize("field_mode_code"),
	variable = mod:localize("field_mode_variable"),
	cases = mod:localize("field_mode_cases"),
	thresholds = mod:localize("field_mode_thresholds"),
	conditions = mod:localize("field_mode_conditions"),
	sound = mod:localize("field_mode_sound"),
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

---@type TooltipSpec
Rows.MODE_TOOLTIP = { id = "field_mode_tooltip" }

---@param ids FormModeId[]
---@param get fun():FormModeId
---@param set fun(mode: FormModeId)|nil  nil for a single-mode field
---@param rebinds boolean|nil            the switch changes what block:recompile compiles
---@return FormControl
function Rows.mode_dropdown(ids, get, set, rebinds)
	return Control.dropdown({
		rebinds = rebinds,

		tooltip = set and #ids > 1 and Rows.MODE_TOOLTIP or nil,
		options = Rows.mode_options(ids),
		get = get,
		set = set or function() end,
	})
end

---@class RowsIdeButtonOpts
---@field error (fun(): any)|nil        reports the script's failure; flags the button's face
---@field mode_get (fun(): string)|nil  hides the button outside Code mode
---@field loc_keys string[]|nil         the face's own { ok, error } loc keys
---@field [string] any

local IDE_BUTTON_TOOLTIP = { id = "ide_open_tooltip" }

---@param opts RowsIdeButtonOpts
---@return FormControl
function Rows.ide_button(opts)
	local has_error = opts.error
	local ok_key, err_key = "ide_open", "ide_open_with_errors"
	if opts.loc_keys then
		ok_key, err_key = opts.loc_keys[1], opts.loc_keys[2]
	end
	local mode_get = opts.mode_get
	local control = Control.button({
		action = "open_ide",
		text = function()
			return (has_error and has_error()) and mod:localize(err_key) or mod:localize(ok_key)
		end,
		button_opts = {
			has_error = has_error,

			tooltip = function()
				local err = has_error and has_error()
				return type(err) == "string" and err or IDE_BUTTON_TOOLTIP
			end,
		},
		hidden = mode_get and function()
			return mode_get() ~= "code"
		end or nil,
	})

	for key, value in pairs(opts) do
		if key ~= "error" and key ~= "mode_get" and key ~= "loc_keys" then
			control[key] = value
		end
	end
	return control
end

---@param handle LibrarySaveHandle
---@return string
function Rows.library_save_name(handle)
	local typed = handle.state.name
	if typed and typed ~= "" then
		return Schema.slugify(typed)
	end

	return Schema.address(handle.name_from() or "")
end

---@param handle LibrarySaveHandle
---@return fun(): string
function Rows.library_save_button_text(handle)
	return function()
		if TextEdit.is_focused(handle.token) then
			return mod:localize("lib_save_form_await_blur")
		end
		local name = Rows.library_save_name(handle)
		if name == "" then
			return mod:localize("lib_save_form_missing_name")
		end
		if Store.library_exists(name, handle.workspace and handle.workspace()) then
			return mod:localize("lib_save_form_overwrite", name)
		end
		return mod:localize(handle.label_key)
	end
end

local FADE_MAX = 2

local HOLD_MAX = 600

local EASE_OPTIONS = {
	{ text = mod:localize("easing_linear"), value = "linear" },
	{ text = mod:localize("easing_in_out"), value = "in_out" },
}

---@param handle TransitionHandle
---@return FormControl[]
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

	local function seconds(key, label, tooltip, step, max)
		return Control.numeric({
			label = label,
			tooltip = tooltip,
			token = prefix .. "/transition." .. key,
			step = step,
			min = 0,
			max = max,
			decimals = 2,
			unit = "s",
			get = function()
				local tr = transition()
				return (tr and tr[key]) or 0
			end,
			set = function(value)
				ensure_transition()[key] = value > 0 and value or nil
			end,
		})
	end

	local fade_tooltip = { id = "fade_duration_tooltip" }

	local card = Control.timing({
		title = mod:localize("field_label_timing"),
		hidden = handle.hidden,
		ease = Control.dropdown({
			tooltip = { id = "fade_ease_tooltip" },
			token = prefix .. "/transition.ease",
			get = function()
				local tr = transition()
				return (tr and tr.ease) or "linear"
			end,
			set = function(value)

				ensure_transition().ease = value ~= "linear" and value or nil
			end,
			options = EASE_OPTIONS,
		}),
		members = {
			seconds("fade_in", mod:localize("field_label_fade_in"), fade_tooltip, 0.05, FADE_MAX),
			seconds("fade_out", mod:localize("field_label_fade_out"), fade_tooltip, 0.05, FADE_MAX),
			seconds("linger", mod:localize("field_label_linger"), { id = "cb_linger_tooltip" }, 0.1, HOLD_MAX),
			seconds("delay", mod:localize("field_label_delay"), { id = "cb_delay_tooltip" }, 0.1, HOLD_MAX),
		},
	})

	local inputs = { card.ease }
	for i = 1, #card.members do
		inputs[#inputs + 1] = card.members[i]
	end
	---@type RowClipboard
	card.clipboard = {
		shape = "timing",
		name = card.title,
		disabled = function()
			return all_refuse(inputs)
		end,
		get = function()
			local values = {}
			for i = 1, #inputs do
				values[i] = inputs[i].get()
			end
			return values
		end,
		set = function(values)
			for i = 1, #inputs do
				if values[i] ~= nil and not refuses(inputs[i]) then
					inputs[i].set(values[i])
				end
			end
		end,
	}

	return { card }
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

local NO_VALUE_TEXT = mod:localize("field_preview_none")

---@param cursor BindingCursor
---@param target_type string
---@param mode_get fun():FormModeId
---@return FormControl[]
function Rows.source_controls(cursor, target_type, mode_get)

	local function hidden()
		return not FieldOptions.is_source_mode(mode_get())
	end
	local function current_value()
		local mode = mode_get()
		if mode ~= "source" and mode ~= "controls" then
			return nil
		end
		local rec = cursor.get()
		if not (rec and rec.kind == "source" and rec.source and rec.field) then
			return nil
		end
		local text = FieldOptions.value_text(Registry.resolve_field(rec.source, rec.field))
		return mod:localize("field_preview_current", text ~= "" and text or NO_VALUE_TEXT)
	end

	return {
		Control.dropdown({
			label = mod:localize("field_label_source"),
			tooltip = { id = "field_source_tooltip" },
			rebinds = true,
			options = function()
				return FieldOptions.sources(target_type, mode_get())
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
		}),
		Control.dropdown({
			label = mod:localize("field_label_field"),
			tooltip = { id = "field_field_tooltip", live = current_value },
			rebinds = true,
			searchable = true,

			open_value_group = false,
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
		}),
	}
end

local MAX_LEAF_OPTIONS = DataTypes.MAX_LEAF_OPTIONS

local OPTION_GRID = { columns = 5 }

local PICKERS = {
	buff = mod:core(mod.hud_studio_buff_picker, "hud/editor/elements/buff_picker/buff_picker").new,
}

local text_tooltips = {}
---@param option LeafOption
---@return TooltipSpec
local function text_option_tooltip(option)
	local stem = option.loc or option.id
	local spec = text_tooltips[stem]
	if not spec then
		spec = { id = "option_" .. stem .. "_tooltip" }
		text_tooltips[stem] = spec
	end
	return spec
end

---@param descriptor table
---@return DropdownGridSlotDrawCallback
local function option_slot_draw(descriptor)
	return function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
		local d = slot_state.draw
		if not MaterialDeps.ready_to_draw(descriptor.material) then
			return
		end
		local material = CompositeMaterial.resolve(d.ui_renderer, descriptor)
		if material then
			d:texture(material, slot_x, slot_y, slot_z, slot_w, slot_h)
		end
	end
end

---@param cursor BindingCursor
---@param mode_get fun():FormModeId
---@param token string
---@return FormControl[]
function Rows.source_option_controls(cursor, mode_get, token)
	local function leaf()
		local rec = cursor.get()
		if not (rec and rec.kind == "source" and FieldOptions.is_source_mode(mode_get())) then
			return nil, nil
		end
		return Registry.leaf_options(rec.source, rec.field) or nil, rec
	end
	local controls = {}
	for index = 1, MAX_LEAF_OPTIONS do
		local function axis()
			local entry, rec = leaf()
			return entry and entry.shape.options[index], entry, rec
		end
		local function get_choice()
			local option, entry, rec = axis()
			return option and DataTypes.intern_options(entry.shape, rec.options)[option.id]
		end
		local function set_choice(value)
			local option, entry, rec = axis()
			if not option then
				return
			end
			local picked = {}
			for id, choice in pairs(rec.options or picked) do
				picked[id] = choice
			end
			picked[option.id] = value
			rec.options = DataTypes.clean_options(entry.shape, picked)
		end

		local rows_by_axis = setmetatable({}, { __mode = "k" })
		local control = Control.dropdown({
			rebinds = true,

			searchable = true,
			hidden = function()
				local option = axis()
				return option == nil or option.text == true
			end,
			options = function()
				local option = axis()
				if not (option and option.choices) then
					return {}
				end
				local rows = rows_by_axis[option]
				if not rows then
					rows = {}
					for i = 1, #option.choices do
						local choice = option.choices[i]
						local text = option.labels and option.labels[choice]
						local descriptor = option.previews and option.previews[choice]
						rows[i] = {
							value = choice,
							text = text or mod:localize("option_" .. (option.loc or option.id) .. "_" .. choice),
							slot_draw = descriptor and option_slot_draw(descriptor),
						}
					end
					rows_by_axis[option] = rows
				end

				if option.refresh then
					option.refresh()
				end
				return rows
			end,
			get = get_choice,
			set = set_choice,
		})
		local side_specs = {}

		local text_box
		text_box = Control.text({
			rebinds = true,
			token = token .. index,
			hidden = function()
				local option = axis()
				return not (option and option.text)
			end,
			get = function()
				return get_choice() or ""
			end,
			set = set_choice,

			side_panel = function()
				local option = axis()
				local new = option and option.picker and PICKERS[option.picker]
				if not new then
					return nil
				end
				local spec = side_specs[new]
				if not spec then
					spec = new(text_box)
					side_specs[new] = spec
				end
				return spec
			end,
		})

		local function label(_, key)
			if key == "label" then
				local option = axis()
				return option and mod:localize("option_" .. (option.loc or option.id))
			elseif key == "tooltip" then
				local option = axis()
				return option and option.text and text_option_tooltip(option) or nil
			elseif key == "dropdown_grid" then
				local option = axis()
				return option and option.previews and OPTION_GRID or nil
			end
		end
		controls[#controls + 1] = setmetatable(control, { __index = label })
		controls[#controls + 1] = setmetatable(text_box, { __index = label })
	end
	return controls
end

local TRUE_FN = function()
	return true
end

---@param group string  FormTabs.group
---@param tab string
---@param text string
---@return FormControl
function Rows.tab_button(group, tab, text)
	return Control.button({
		text = text,
		height = PANEL.TAB_H,
		field = "tab/" .. tab,
		action = "select_form_tab",
		tab = tab,
		tab_group = group,
	})
end

---@param weight number?  its share of the row (nil = 1)
---@return FormControl
function Rows.tab_spacer(weight)
	return Control.button({ hidden = TRUE_FN, weight = weight })
end

---@param rate string|nil  "animation" | "data" | "frame" | anything else = Auto
---@return string band  "frame" | "animation" | "data" | "auto"
---@return number hz
local function rate_band(rate)
	if rate == "frame" then
		return "frame", 0
	elseif rate ~= "animation" and rate ~= "data" then
		return "auto", 0
	end
	local hz = tonumber(mod:get("hud_animation_rate")) or 0
	if rate == "data" then
		local data = tonumber(mod:get("hud_data_rate")) or 0
		if data > 0 and (hz <= 0 or data < hz) then
			hz = data
		end
	end
	if hz <= 0 then
		return "frame", 0
	end
	return rate, hz
end

---@param rate string|nil  "animation" | "data" | "frame" | anything else = Auto
---@return string
function Rows.rate_hz_text(rate)
	local band, hz = rate_band(rate)
	if band == "frame" then
		return RATE_CYCLER_BOLTS.frame .. " " .. mod:localize("update_rate_frame")
	elseif band == "auto" then
		return RATE_CYCLER_BOLTS.auto .. " " .. mod:localize("rate_cap_hz_auto")
	end
	return RATE_CYCLER_BOLTS[band] .. " " .. mod:localize("rate_cap_hz", hz)
end

---@param tint argb_table
---@param tint_hover argb_table
---@return ButtonOpts
local function rate_button_opts(tint, tint_hover)
	return {
		styles = {
			text = { neutral = { size = PANEL.TAB_CORNER_TEXT_SIZE, color = { 255, 255, 255, 255 } } },
			backing = { neutral = { color = tint }, hover = { color = tint_hover } },
		},
	}
end

---@type table<string, ButtonOpts>
local RATE_BUTTON_OPTS = {
	frame = rate_button_opts({ 200, 176, 48, 48 }, { 200, 200, 62, 62 }),
	animation = rate_button_opts({ 200, 184, 108, 32 }, { 200, 208, 126, 44 }),
	data = rate_button_opts({ 200, 160, 146, 30 }, { 200, 182, 168, 42 }),

	auto = rate_button_opts({ 0, 0, 0, 0 }, { 255, 56, 56, 56 }),
}

---@param ctrl FormControl
---@param carrier string    what the tooltip says is being paced ("block" / "node")
---@param resolve (fun(): string|nil)|nil  the tier Auto actually runs at, shown as "Auto [20hz]"
---@return FormControl
function Rows.performance_tab(ctrl, carrier, resolve)

	local function tier_text(tier)
		local band, hz = rate_band(tier)
		return band == "frame" and mod:localize("update_rate_frame") or mod:localize("rate_cap_hz", hz)
	end

	local function resolved_text()
		local resolved = resolve and resolve()
		return resolved and tier_text(resolved) or nil
	end

	---@type TooltipSpec
	local tooltip = {}
	return Control.button({
		field = "tab/performance",
		height = PANEL.TAB_CORNER_H,
		action = "cycle_field",
		options = ctrl.options,
		get = ctrl.get,
		set = ctrl.set,
		rebinds = ctrl.rebinds,
		text = function()
			local rate = ctrl.get()
			local text = Rows.rate_hz_text(rate)
			if rate_band(rate) == "auto" then

				return mod:localize("form_tab_performance_auto", text .. (resolved_text() or ""))
			end
			return mod:localize("form_tab_performance", text)
		end,
		button_opts = {
			tooltip = function()
				tooltip.text = mod:localize(
					"form_tab_performance_tooltip",
					resolved_text() or mod:localize("update_rate_auto"),
					carrier
				)
				tooltip.description = mod:localize(
					"form_tab_performance_tooltip_description",
					tier_text("data"),
					tier_text("animation")
				)
				return tooltip
			end,
		},

		tab_opts = function()
			return RATE_BUTTON_OPTS[rate_band(ctrl.get())]
		end,
	})
end

---@param block Block
---@param key string  the localization key taking the count
---@return FormControl
function Rows.frame_nodes_note(block, key)
	return Control.note({
		wrap = true,
		hidden = function()
			return block:tier_counts().frame == 0
		end,
		value = function()
			return mod:localize(key, block:tier_counts().frame)
		end,
	})
end

mod.hud_studio_form_rows = Rows

return Rows
