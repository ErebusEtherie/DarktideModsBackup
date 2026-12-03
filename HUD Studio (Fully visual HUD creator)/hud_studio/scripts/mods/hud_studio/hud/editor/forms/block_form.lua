---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_form then
	return mod.hud_studio_block_form
end

local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Follow = mod:core(mod.hud_studio_follow, "blocks/follow")
local Session = mod:core(mod.hud_studio_session, "document/session")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local UnsavedIndicator =
	mod:core(mod.hud_studio_unsaved_indicator_component, "hud/editor/elements/block_library/unsaved_indicator")

local BlockRebindForm = mod:core(mod.hud_studio_block_rebind_form, "hud/editor/forms/block_rebind_form")
local BlockSaveForm = mod:core(mod.hud_studio_block_save_form, "hud/editor/forms/block_save_form")
local AnchorGrids = mod:core(mod.hud_studio_anchor_grids, "hud/editor/forms/anchor_grids")
local BlockEventsForm = mod:core(mod.hud_studio_block_events_form, "hud/editor/forms/block_events_form")
local VariablesForm = mod:core(mod.hud_studio_variables_form, "hud/editor/forms/variables_form")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local ToolbarConstants = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")

local EDIT_SCRIPT_TOOLTIP = { id = "panel_block_edit_script_tooltip" }

local VISIBLE_MODES = { "conditions", "source", "controls", "signals", "code" }
local VISIBLE_MODE_OPTIONS = Rows.mode_options(VISIBLE_MODES)

---@class BlockForm
local BlockForm = {}

local SCALE_MODES = { "fixed", "code" }

local SCALE_DEFAULT = Block.SCALE_DEFAULT

local scale_is_default = Block.scale_is_default

local function scale_value(block)
	local rec = block.scale
	local value = rec and rec.value
	return (type(value) == "number" and value) or SCALE_DEFAULT
end

---@param field "visible"|"opacity"|"scale"|"shift"
---@return fun(): any
local function block_value(block, field)
	if field == "shift" then
		local pair = {}
		return function()
			if block._shift_x_now == nil then
				return nil
			end
			pair[1], pair[2] = block._shift_x_now, block._shift_y_now
			return pair
		end
	end
	local key = field == "opacity" and "_opacity" or ("_" .. field .. "_now")
	return function()
		return block[key]
	end
end

local function set_scale_mode(block, mode)
	return Rows.record(block, "scale", {
		value = function()
			return scale_value(block)
		end,
		is_default = scale_is_default,
	})(mode)
end

local OFFSET_LIMIT = 4000

local function offset_number(block, i, label)
	return Rows.number(Rows.sub_handle(Rows.handle(block), "offset", { 0, 0 }), i, {
		label = label,
		token = "block/offset." .. i,
		step = 1,
		min = -OFFSET_LIMIT,
		max = OFFSET_LIMIT,
		decimals = 0,
	})
end

local function shift_is_default(rec)
	if not rec then
		return true
	end
	return not (rec.body and rec.body:find("%S"))
end

local function set_offset_mode(block, mode)
	return Rows.record(block, "shift", { is_default = shift_is_default })(mode)
end

---@param block Block
---@param frozen boolean|nil
local function offset_group(block, frozen)
	local function mode_get()
		local rec = block.shift
		return (rec and rec.kind == "code") and "code" or "fixed"
	end

	local mode = not frozen
			and Rows.mode_dropdown(SCALE_MODES, mode_get, function(v)
				set_offset_mode(block, v)
			end, true)
		or nil

	local origin = { offset_number(block, 1, "X"), offset_number(block, 2, "Y") }
	local group = Rows.group("offset", mod:localize("field_label_offset"), mode, {
		origin,
		not frozen and Bindings.code_row(
			Rows.ide_button({
				ide_block_shift = true,
				mode_get = mode_get,
				error = function()
					return block.shift_error and block:shift_error()
				end,
			}),
			block_value(block, "shift"),
			"vector",
			mode_get,
			"block/code_preview.shift"
		) or nil,
	})

	if not frozen then
		group.clipboard = Rows.binding_clipboard("binding:vector", group.label, group.controls, {
			get = function()
				return block.shift
			end,
			set = function(rec)
				block.shift = (not shift_is_default(rec)) and rec or nil
			end,
		}, { origin }, function(value)

			local kind = value.record and value.record.kind
			return kind == nil or kind == "fixed" or kind == "code"
		end)
	end
	return group
end

---@param block Block
---@param frozen boolean|nil
local function scale_group(block, frozen)
	local function mode_get()
		local rec = block.scale
		return (rec and rec.kind == "code") and "code" or "fixed"
	end

	local mode = not frozen
			and Rows.mode_dropdown(SCALE_MODES, mode_get, function(v)
				set_scale_mode(block, v)
			end, true) 
		or nil

	local number = Control.numeric({
		label = mod:localize("b_form_scale_factor"),
		token = "block/scale.value",
		step = 0.05,
		min = Block.SCALE_MIN,
		max = Block.SCALE_MAX,
		decimals = 2,
		disabled = frozen and mode_get() ~= "fixed" and true or false,
		tooltip = frozen and {
			id = "b_form_scale_anchor_frozen_tooltip",
			disabled = true,
		} or nil,
		get = function()
			return scale_value(block)
		end,

		set = function(value)
			local rec = block.scale or {}
			rec.kind = "fixed"
			rec.value = value
			block.scale = (not scale_is_default(rec)) and rec or nil
		end,
	})
	if frozen then
		return Rows.group("scale", mod:localize("b_form_scale"), mode, { { number } })
	end

	local anchor = AnchorGrids.scale_anchor_dropdown(block)
	number.weight = 2
	local fixed_row = { number, anchor }
	fixed_row.hidden = function()
		return mode_get() ~= "fixed"
	end
	local code = Bindings.code_row(
		Rows.ide_button({
			ide_block_scale = true,
			mode_get = mode_get,
			error = function()
				return block.scale_error and block:scale_error()
			end,
		}),
		block_value(block, "scale"),
		"number",
		mode_get,
		"block/code_preview.scale"
	)
	code[3] = anchor
	code.hidden = function()
		return mode_get() ~= "code"
	end

	return Rows.group("scale", mod:localize("b_form_scale"), mode, { fixed_row, code })
end

local FOLLOW_STRENGTH_MAX = 5
local FOLLOW_DELAY_MAX = 2

local FOLLOW_DEFAULTS = {
	camera = false,
	camera_strength = Block.FOLLOW_CAMERA_STRENGTH_DEFAULT,
	camera_delay = Block.FOLLOW_DELAY_DEFAULT,
	motion = false,
	crosshair = false,
	crosshair_strength = Block.FOLLOW_STRENGTH_DEFAULT,
}

---@param block Block
---@param key string
---@return any
local function follow_value(block, key)
	local value = block.follow and block.follow[key]
	if value == nil then
		return FOLLOW_DEFAULTS[key]
	end
	return value
end

---@param block Block
---@param key string
---@param value any
local function set_follow(block, key, value)
	if value == FOLLOW_DEFAULTS[key] then
		value = nil
	end
	local follow = block.follow
	if follow == nil and value == nil then
		return
	end
	follow = follow or {}
	follow[key] = value
	block.follow = next(follow) ~= nil and follow or nil
end

---@return FormControl
local function follow_mode()
	local mode = Rows.mode_dropdown({ "fixed" }, function()
		return "fixed"
	end)
	mode.disabled = true
	return mode
end

---@param block Block
---@param key string
---@param hidden (fun(): boolean)|nil
---@return FormGroup
local function follow_checkbox_group(block, key, hidden)
	local label = mod:localize("b_form_follow_" .. key)
	local group = Rows.group("follow_" .. key, label, follow_mode(), {
		Control.checkbox({
			label = label,
			tooltip = { id = "b_form_follow_" .. key .. "_tooltip" },
			get = function()
				return follow_value(block, key)
			end,
			set = function(on)
				set_follow(block, key, on and true or false)
			end,
		}),
	})
	group.hidden = hidden
	return group
end

---@param block Block
---@param key string
---@param max number
---@param unit string|nil
---@param hidden fun(): boolean
---@return FormGroup
local function follow_number_group(block, key, max, unit, hidden)
	local label = mod:localize("b_form_follow_" .. key)
	local group = Rows.group("follow_" .. key, label, follow_mode(), {
		Control.numeric({
			label = label,
			token = "block/follow." .. key,
			step = 0.05,
			min = 0,
			max = max,
			decimals = 2,
			unit = unit,
			get = function()
				return follow_value(block, key)
			end,
			set = function(value)
				set_follow(block, key, value)
			end,
		}),
	})
	group.hidden = hidden
	return group
end

---@param block Block
---@return "off"|"motion"|"crosshair"
local function motion_choice(block)
	if follow_value(block, "crosshair") then
		return "crosshair"
	end
	return follow_value(block, "motion") and "motion" or "off"
end

local MOTION_OPTIONS = {
	{ value = "off", text = mod:localize("b_form_follow_motion_off") },
	{ value = "motion", text = mod:localize("b_form_follow_motion_motion") },
	{ value = "crosshair", text = mod:localize("b_form_follow_motion_crosshair") },
}

---@param block Block
---@return FormGroup
local function motion_group(block)
	local function is_sway()
		return motion_choice(block) == "motion"
	end
	return Rows.group("follow_motion", mod:localize("b_form_follow_motion"), follow_mode(), {
		{
			Control.dropdown({
				tooltip = { id = "b_form_follow_motion_tooltip" },
				options = MOTION_OPTIONS,
				absorb_hidden_next = true,
				get = function()
					return motion_choice(block)
				end,
				set = function(choice)
					set_follow(block, "motion", choice == "motion")
					set_follow(block, "crosshair", choice == "crosshair")
				end,
			}),
			Control.numeric({
				label = mod:localize("b_form_follow_intensity"),
				token = "block/follow.crosshair_strength",
				tooltip = { id = "b_form_follow_intensity_tooltip" },
				hidden = function()
					return motion_choice(block) == "off"
				end,
				disabled = is_sway,
				step = 0.05,
				min = 0,
				max = FOLLOW_STRENGTH_MAX,
				decimals = 2,
				get = function()
					if is_sway() then
						return Follow.sway_intensity()
					end
					return follow_value(block, "crosshair_strength")
				end,
				set = function(value)
					if not is_sway() then
						set_follow(block, "crosshair_strength", value)
					end
				end,
			}),
		},
	})
end

---@param block Block
---@param off fun(): boolean  the switch above is off
---@return FormControl
local function follow_user_note(block, off)
	local note = Rows.help(mod:localize("b_form_follow_user_note"))
	note.hidden = function()
		return off() or BlockLibrary.workspace_of(block) == nil
	end
	return note
end

---@param block Block
---@param on_mod_block boolean|nil
---@return (FormGroup|FormControl)[]
local function follow_rows(block, on_mod_block)
	local function camera_off()
		return not follow_value(block, "camera")
	end
	local function motion_off()
		return motion_choice(block) == "off"
	end
	local rows = {}
	local function add(row)
		rows[#rows + 1] = row
	end
	add(follow_checkbox_group(block, "camera"))
	if not on_mod_block then
		add(follow_user_note(block, camera_off))
	end
	add(follow_number_group(block, "camera_strength", FOLLOW_STRENGTH_MAX, nil, camera_off))
	add(follow_number_group(block, "camera_delay", FOLLOW_DELAY_MAX, "s", camera_off))
	add(motion_group(block))
	if not on_mod_block then
		add(follow_user_note(block, motion_off))
	end
	return rows
end

---@param block Block
---@return (FormControl|FormSplit|FormGroup)[]
local function style_rows(block)
	local rows = follow_rows(block)
	table.insert(rows, 1, scale_group(block))
	table.insert(rows, 1, offset_group(block))
	return rows
end

---@param mode FormModeId  "source" | "controls"
local function boolean_source_options(mode)
	return FieldOptions.sources("bool", mode)
end

local function boolean_field_options(source_id)
	return FieldOptions.fields(source_id, "bool")
end

---@param scope VariableScope
local function set_visible_mode(block, mode, scope)
	if mode == "variable" then
		Bindings.set_mode(Rows.sub_handle(Rows.handle(block), "visible", {}), mode, "bool", nil, nil, scope)
	elseif mode == "code" then
		local rec = block.visible or {}
		rec.kind = "code"
		if rec.body == nil then
			rec.body = ""
		end
		block.visible = rec
	elseif FieldOptions.is_source_mode(mode) then
		local rec = block.visible or {}
		rec.kind = "source"

		if not rec.source or FieldOptions.source_mode(rec.source) ~= mode then
			local srcs = boolean_source_options(mode)
			rec.source = FieldOptions.first_value(srcs)
			rec.field = FieldOptions.first_value(boolean_field_options(rec.source))
		end
		block.visible = rec
	else
		Visibility.ensure_block_conditions(block)
	end
end

local function visible_group(block)
	local function mode_get()
		local mode = Visibility.block_mode(block)
		if mode == "source" then
			return FieldOptions.source_mode(block.visible.source)
		end
		return mode
	end

	local scope = { block = block }
	local mode = Control.dropdown({
		rebinds = true,
		tooltip = Rows.MODE_TOOLTIP,
		options = Bindings.mode_list(function()
			return VISIBLE_MODE_OPTIONS
		end, true, "bool", mode_get, scope),
		get = mode_get,
		set = function(v)
			set_visible_mode(block, v, scope)
		end,
	})

	local cursor = Rows.sub_handle(Rows.handle(block), "visible", {})
	local controls = Rows.source_controls(cursor, "bool", mode_get)
	controls[#controls + 1] = Bindings.variable_control(cursor, "bool", mode_get, scope)

	controls[#controls + 1] = Control.conditions({
		field = "visible",
		cb_node = nil,
		hidden = function()
			return mode_get() ~= "conditions"
		end,
		get = function()
			local rec = block.visible
			return rec and rec.conditions or nil
		end,
	})

	controls[#controls + 1] = Bindings.code_row(
		Rows.ide_button({
			ide_block_visible = true,
			mode_get = mode_get,
			error = function()
				return block.binding_error and block:binding_error(nil)
			end,
		}),
		block_value(block, "visible"),
		"bool",
		mode_get,
		"block/code_preview.visible"
	)

	return Rows.group("visible", mod:localize("field_label_visible"), mode, controls)
end

local OPACITY_MODES = { "fixed", "thresholds", "code" }
local OPACITY_MODE_OPTIONS = Rows.mode_options(OPACITY_MODES)

local OPACITY_DEFAULT = 1

local function opacity_value(block)
	local rec = block.opacity
	local value = rec and rec.value
	return (type(value) == "number" and value) or OPACITY_DEFAULT
end

local function opacity_is_default(rec)
	return rec.kind == "fixed"
		and (rec.value == nil or rec.value == OPACITY_DEFAULT)
		and rec.body == nil
		and rec.thresholds == nil
end

local function opacity_spec(block)
	local rec = block.opacity
	return (rec and rec.kind == "thresholds" and rec.thresholds) or nil
end

---@param scope VariableScope
local function set_opacity_mode(block, mode, scope)
	if mode == "variable" then
		Bindings.set_mode(Rows.sub_handle(Rows.handle(block), "opacity", {}), mode, "number", nil, nil, scope)
		return
	end

	local ThresholdFields = mod:core(mod.hud_studio_threshold_fields, "hud/editor/forms/threshold_fields")
	return Rows.record(block, "opacity", {
		value = function()
			return opacity_value(block)
		end,
		is_default = opacity_is_default,
		seed = function(rec, entered)
			if entered ~= "thresholds" then
				return
			end
			local spec = rec.thresholds
			if not spec then
				spec = { list = { ThresholdFields.first_band("number") } }
				rec.thresholds = spec
			end

			ThresholdFields.seed_spec(spec, "number")
			ThresholdFields.ensure_inputs(spec)
		end,
	})(mode)
end

---@param block Block
local function opacity_group(block)
	local function mode_get()
		local rec = block.opacity
		local kind = rec and rec.kind
		if kind == "code" or kind == "thresholds" or kind == "variable" then
			return kind
		end
		return "fixed"
	end

	local scope = { block = block }
	local mode = Control.dropdown({
		rebinds = true,
		tooltip = Rows.MODE_TOOLTIP,
		options = Bindings.mode_list(function()
			return OPACITY_MODE_OPTIONS
		end, true, "number", mode_get, scope),
		get = mode_get,
		set = function(v)
			set_opacity_mode(block, v, scope)
		end,
	})

	return Rows.group("opacity", mod:localize("b_form_opacity"), mode, {
		Bindings.variable_control(Rows.sub_handle(Rows.handle(block), "opacity", {}), "number", mode_get, scope),
		Control.numeric({
			label = mod:localize("b_form_opacity_value"),
			token = "block/opacity.value",
			step = 0.05,
			min = 0,
			max = 1,
			decimals = 2,
			hidden = function()
				return mode_get() ~= "fixed"
			end,
			get = function()
				return opacity_value(block)
			end,

			set = function(value)
				local rec = block.opacity or {}
				rec.kind = "fixed"
				rec.value = value
				block.opacity = (not opacity_is_default(rec)) and rec or nil
			end,
		}),

		Control.thresholds({
			field = "opacity",
			td_block = true,
			hidden = function()
				return mode_get() ~= "thresholds"
			end,
			get = function()
				local spec = opacity_spec(block)
				return spec and spec.list
			end,
			td_spec = function()
				return opacity_spec(block)
			end,
			band_scale = function()
				local spec = opacity_spec(block)
				return spec and spec.scale or "percent"
			end,
		}),
		Bindings.code_row(
			Rows.ide_button({
				ide_block_opacity = true,
				mode_get = mode_get,
				error = function()
					return block.opacity_error and block:opacity_error()
				end,
			}),
			block_value(block, "opacity"),
			"number",
			mode_get,
			"block/code_preview.opacity"
		),
	})
end

---@param block Block
---@return table[] rows, FormControl action
local function visibility_rows(block)
	local handle = Rows.handle(block)
	local player_rows = Visibility.player_toggles(block)
	local action = Visibility.quick_conditions(block, player_rows, "quick_conditions")
	local rows = {}
	for i = 1, #player_rows do
		rows[i] = player_rows[i]
	end
	rows[#rows + 1] = visible_group(block)
	rows[#rows + 1] = opacity_group(block)

	local transitions = Rows.transitions({
		get = handle.get,
		ensure = handle.ensure,
		prefix = "block",
		hidden = function()
			return not Visibility.block_has_timing(block)
		end,
	})

	for i = 1, #transitions do
		rows[#rows + 1] = transitions[i]
	end

	return rows, action
end

local RATE_CAP_OPTIONS = {
	{ text = mod:localize("rate_cap_none"), value = "none" },
	{ value = "data" },
	{ value = "animation" },
}

---@param block Block
---@return FormControl
local function rate_cap_row(block)
	return Control.dropdown({
		label = mod:localize("b_form_rate_cap"),
		token = "block/rate_cap",
		options = function()

			for i = 2, #RATE_CAP_OPTIONS do
				RATE_CAP_OPTIONS[i].text = Rows.rate_hz_text(RATE_CAP_OPTIONS[i].value)
			end
			return RATE_CAP_OPTIONS
		end,
		get = function()
			return block.rate_cap or "none"
		end,
		set = function(value)
			block.rate_cap = Block.RATE_CAPS[value] and value or nil
		end,
		tooltip = { id = "b_form_rate_cap_tooltip" },
	})
end

---@param block Block
---@return fun(): string|nil
local function fastest_tier(block)
	return function()
		local counts = block:tier_counts()
		if counts.frame > 0 then
			return "frame"
		elseif counts.animation > 0 or block:ticks_fast(true) then
			return "animation"
		end
		return counts.data > 0 and "data" or nil
	end
end

---@param block Block
---@return FormControl
local function tier_summary_row(block)
	return Rows.note(function()
		local counts = block:tier_counts()
		return mod:localize("tier_summary", #block.nodes, counts.data, counts.animation, counts.frame)
	end)
end

---@param block Block
---@return FormControl[]
local function performance_rows(block)
	return { tier_summary_row(block), Rows.frame_nodes_note(block, "tier_frame_warning") }
end

local SAVE_TOOLTIP = { id = "panel_block_save_library_tooltip" }
local SAVE_TOOLTIP_UNSAVED =
	{ id = "panel_block_save_library_tooltip", is_on = true, chip_id = "unsaved_changes_tooltip_chip" }

---@param block Block
---@return FormControl[]
function BlockForm.toolbar_actions(block)
	local function script_error()
		return block.script_error and block:script_error()
	end

	local function saved_has_changes()
		return Session.block_unsaved(block)
	end

	if Session.is_mod_block(block) then
		return {
			Control.button({
				id = "property_save_library",
				action = "quick_save_library",
				w = ToolbarConstants.ICON_BUTTON_W,
				tooltip = { id = "panel_mod_block_save_library_tooltip" },
				button_opts = { icon = EditorIcons.draw_save_icon },
			}),
		}
	end
	return {
		Control.button({
			id = "property_save_library",
			action = "quick_save_library",
			w = ToolbarConstants.ICON_BUTTON_W,
			tooltip = function()
				return saved_has_changes() and SAVE_TOOLTIP_UNSAVED or SAVE_TOOLTIP
			end,
			button_opts = {
				icon = EditorIcons.draw_save_icon,
				slot_draw = function(slot_x, slot_y, slot_z, state, d)
					if saved_has_changes() then
						UnsavedIndicator.draw(d, slot_x, slot_y, slot_z + 10, ToolbarConstants.ICON_BUTTON_W)
					end
				end,
			},
		}),

		Control.button({
			id = "property_show_in_library",
			action = "show_in_library",
			w = ToolbarConstants.ICON_BUTTON_W,
			tooltip = { id = "panel_block_show_in_library_tooltip" },
			disabled = function()
				return BlockSaveForm.saved_entry_id(block) == nil
			end,
			button_opts = { icon = EditorIcons.draw_library_icon },
		}),

		Control.button({
			id = "property_edit_script",
			action = "open_ide",
			ide_block_script = true,
			w = ToolbarConstants.ICON_BUTTON_W,

			tooltip = function()
				local err = script_error()
				return type(err) == "string" and err or EDIT_SCRIPT_TOOLTIP
			end,
			button_opts = {
				icon = EditorIcons.draw_block_script_icon,
				has_error = function()
					return script_error() and true or false
				end,
			},
		}),
	}
end

local function origin_note(label, value)
	return Control.note({
		label = label,
		value = function()
			return value
		end,
	})
end

---@param block Block
---@return FormSection[]
local function mod_sections(block)
	local origin = block.origin or {}
	local owner = BlockLibrary.owner_info(origin.mod)
	local credit = owner.label
	if owner.author and owner.author ~= "" then
		credit = mod:localize("b_form_mod_by", owner.label, owner.author)
	end
	local rows = {
		Control.note({
			value = function()
				return credit
			end,
		}),
	}
	if not owner.installed then
		rows[#rows + 1] =
			origin_note(mod:localize("b_form_mod_owner_missing_label"), mod:localize("b_form_mod_owner_missing"))
	end

	local missing = block.missing_requires and block:missing_requires()
	if missing then
		rows[#rows + 1] = origin_note(mod:localize("b_form_mod_requires_label"), table.concat(missing, ", "))
		rows[#rows + 1] = Rows.note(mod:localize("b_form_mod_requires_note"))
	end
	rows[#rows + 1] = offset_group(block, true)
	rows[#rows + 1] = scale_group(block, true)
	local follow = follow_rows(block, true)
	for i = 1, #follow do
		rows[#rows + 1] = follow[i]
	end
	rows[#rows + 1] = Rows.frame_nodes_note(block, "tier_frame_warning")

	rows[#rows + 1] = Control.button({
		text = mod:localize(origin.member and "b_form_mod_duplicate_group" or "b_form_mod_duplicate"),
		action = "duplicate_to_edit",
		tooltip = { id = "b_form_mod_note" },
	})
	local sections = {
		tabs = {
			group = "mod_block",
			default = "properties",
			Rows.tab_button("mod_block", "properties", " " .. mod:localize("form_tab_properties")),
			Rows.tab_spacer(),
			corner = Rows.performance_tab(rate_cap_row(block), "block", fastest_tier(block)),
		},
		{
			key = "mod",
			tab = "properties",
			flat = true,
			rows = rows,
		},
	}
	local user_rows = VariablesForm.user_rows(block)
	if #user_rows > 0 then
		sections[2] = {
			key = "user_variables",
			tab = "properties",
			title = mod:localize("section_customise"),
			icon = EditorIcons.draw_section_value_icon,
			rows = user_rows,
		}
	end
	return sections
end

---@param key string
---@return string
local function section_title(key)
	return mod:localize("section_title_owned", mod:localize("section_owner_block"), mod:localize(key))
end

---@param block Block
---@return FormTabs
local function block_tabs(block)
	return {
		group = "block",

		per_row = 3,
		default = "properties",
		Rows.tab_button("block", "properties", " " .. mod:localize("form_tab_properties")),
		Rows.tab_button("block", "details", mod:localize("form_tab_details")),
		Rows.tab_button("block", "variables", mod:localize("form_tab_variables")),
		Rows.tab_button("block", "events", mod:localize("section_events")),
		Rows.tab_button("block", "tools", " " .. mod:localize("section_tools")),
		corner = Rows.performance_tab(rate_cap_row(block), "block", fastest_tier(block)),
	}
end

---@param block Block
---@return FormSection[]
function BlockForm.build(block)

	BlockRebindForm.seed(block)
	BlockSaveForm.seed(block)

	if Session.is_mod_block(block) then
		return mod_sections(block)
	end

	local visibility, visibility_action = visibility_rows(block)

	local sections = {
		Visibility.filter_section(block),
		{
			key = "visibility",
			title = section_title("section_visibility"),
			icon = EditorIcons.draw_section_visibility_icon,
			rows = visibility,
			action = visibility_action,
		},
		{
			key = "style",
			title = section_title("section_style"),
			icon = EditorIcons.draw_section_style_icon,
			rows = style_rows(block),
		},
		{
			key = "variables",
			tab = "variables",

			flat = true,
			rows = VariablesForm.rows(block),
		},
		{
			key = "events",
			tab = "events",

			flat = true,
			rows = BlockEventsForm.rows(block),
		},

		{
			key = "mass_update",
			tab = "tools",
			title = section_title("section_mass_update"),
			rows = BlockRebindForm.rows(),
		},
		{
			key = "performance",
			tab = "tools",
			title = section_title("section_performance_info"),
			rows = performance_rows(block),
		},
		{
			key = "save",
			tab = "details",
			flat = true,
			pad_top = 16,
			rows = BlockSaveForm.save_rows(block),
		},
	}
	sections.tabs = block_tabs(block)
	return sections
end

mod.hud_studio_block_form = BlockForm

return BlockForm
