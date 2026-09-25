---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_form then
	return mod.hud_studio_block_form
end

local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Rebind = mod:core(mod.hud_studio_rebind, "document/rebind")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local TextField = mod:core(mod.hud_studio_text_field, "hud/editor/editors/text_field")
local Session = mod:core(mod.hud_studio_session, "document/session")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Store = mod:core(mod.hud_studio_store, "document/store")

local VISIBLE_MODES = { "conditions", "source", "code" }

local GAMEMODE_OPTIONS = {
	{ value = "mission", text = mod:localize("gamemode_mission") },
	{ value = "mourningstar", text = mod:localize("gamemode_hub") },
	{ value = "meatgrinder", text = mod:localize("gamemode_practice") },
}

local CLASS_OPTIONS = {
	{ value = "veteran", text = mod:localize("class_veteran") },
	{ value = "psyker", text = mod:localize("class_psyker") },
	{ value = "zealot", text = mod:localize("class_zealot") },
	{ value = "ogryn", text = mod:localize("class_vet") },
	{ value = "adamant", text = mod:localize("class_arbites") },
	{ value = "broker", text = mod:localize("class_hive_scum") },
	{ value = "cryptic", text = mod:localize("class_skitarii") },
}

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

	local mode = frozen and Rows.mode_dropdown({ mode_get() }, mode_get)
		or Rows.mode_dropdown(SCALE_MODES, mode_get, function(v)
			set_offset_mode(block, v)
		end, true)

	return Rows.group("offset", mod:localize("field_label_offset"), mode, {
		{ offset_number(block, 1, "X"), offset_number(block, 2, "Y") },
		not frozen and Rows.ide_button({
			ide_block_shift = true,
			mode_get = mode_get,
			error = function()
				return block.shift_error and block:shift_error()
			end,
		}) or nil,
	})
end

local ANCHOR_OPTIONS = {}
for i = 1, #Block.SCALE_ANCHORS do
	local id = Block.SCALE_ANCHORS[i]
	ANCHOR_OPTIONS[i] = { value = id, text = mod:localize("anchor_" .. id) }
end

local SCREEN_ANCHOR_OPTIONS = { { value = Block.SCREEN_ANCHOR_AUTO, text = mod:localize("anchor_auto") } }
for i = 1, #Block.SCREEN_ANCHORS do
	local id = Block.SCREEN_ANCHORS[i]
	SCREEN_ANCHOR_OPTIONS[i + 1] = { value = id, text = mod:localize("anchor_" .. id) }
end

---@param block Block
local function screen_anchor_row(block)
	return {
		kind = "dropdown",
		label = mod:localize("field_label_screen_anchor"),
		token = "block/export.screen_anchor",
		options = function()

			SCREEN_ANCHOR_OPTIONS[1].text =
				mod:localize("anchor_auto_derived", mod:localize("anchor_" .. Block.current_screen_anchor(block)))
			return SCREEN_ANCHOR_OPTIONS
		end,
		get = function()
			return block.screen_anchor or Block.SCREEN_ANCHOR_AUTO
		end,

		set = function(value)
			Block.set_screen_anchor(block, value)
		end,
	}
end

---@param block Block
---@param frozen boolean|nil
local function anchor_dropdown(block, frozen)
	local function current()

		return block.scale_anchor or Block.SCALE_ANCHOR_ABSENT
	end

	if frozen then

		local options = {}
		for i = 1, #ANCHOR_OPTIONS do
			if ANCHOR_OPTIONS[i].value == current() then
				options[1] = ANCHOR_OPTIONS[i]
				break
			end
		end
		return {
			kind = "dropdown",
			label = mod:localize("b_form_scale_anchor"),
			token = "block/scale.anchor",
			options = function()
				return options
			end,
			get = current,
			set = function() end,
			tooltip = mod:localize("b_form_scale_anchor_tooltip"),
		}
	end

	return {
		kind = "dropdown",
		label = mod:localize("b_form_scale_anchor"),
		token = "block/scale.anchor",

		options = function()
			return ANCHOR_OPTIONS
		end,
		get = current,

		set = function(value)
			Block.set_scale_anchor(block, value, Session.scale_of(block))
		end,
		tooltip = mod:localize("b_form_scale_anchor_tooltip"),
	}
end

---@param block Block
---@param frozen boolean|nil
local function scale_group(block, frozen)
	local function mode_get()
		local rec = block.scale
		return (rec and rec.kind == "code") and "code" or "fixed"
	end

	local mode = frozen and Rows.mode_dropdown({ mode_get() }, mode_get)
		or Rows.mode_dropdown(SCALE_MODES, mode_get, function(v)
			set_scale_mode(block, v)
		end, true)

	local controls = {
		{
			kind = "numeric",
			label = mod:localize("b_form_scale_factor"),
			token = "block/scale.value",
			step = 0.05,
			min = Block.SCALE_MIN,
			max = Block.SCALE_MAX,
			decimals = 2,
			hidden = function()
				return mode_get() ~= "fixed"
			end,
			get = function()
				return scale_value(block)
			end,

			set = function(value)
				local rec = block.scale or {}
				rec.kind = "fixed"
				rec.value = value
				block.scale = (not scale_is_default(rec)) and rec or nil
			end,
		},
	}
	if not frozen then
		controls[#controls + 1] = Rows.ide_button({
			ide_block_scale = true,
			mode_get = mode_get,
			error = function()
				return block.scale_error and block:scale_error()
			end,
		})
	end
	controls[#controls + 1] = anchor_dropdown(block, frozen)

	return Rows.group("scale", mod:localize("b_form_scale"), mode, controls)
end

local function boolean_source_options()
	return FieldOptions.sources("bool")
end

local function boolean_field_options(source_id)
	return FieldOptions.fields(source_id, "bool")
end

local function set_visible_mode(block, mode)
	if mode == "code" then
		local rec = block.visible or {}
		rec.kind = "code"
		if rec.body == nil then
			rec.body = ""
		end
		block.visible = rec
	elseif mode == "source" then
		local rec = block.visible or {}
		rec.kind = "source"
		if not rec.source then
			local srcs = boolean_source_options()
			rec.source = srcs[1] and srcs[1].value
			rec.field = FieldOptions.first_value(boolean_field_options(rec.source))
		end
		block.visible = rec
	else
		Visibility.ensure_block_conditions(block)
	end
end

local function visible_group(block)
	local function mode_get()
		return Visibility.block_mode(block)
	end

	local mode = Rows.mode_dropdown(VISIBLE_MODES, mode_get, function(v)
		set_visible_mode(block, v)
	end, true)

	local controls = Rows.source_controls(Rows.sub_handle(Rows.handle(block), "visible", {}), "bool", mode_get)

	controls[#controls + 1] = {
		kind = "conditions",
		field = "visible",
		cb_node = nil,
		hidden = function()
			return mode_get() ~= "conditions"
		end,
		get = function()
			local rec = block.visible
			return rec and rec.conditions or nil
		end,
	}

	controls[#controls + 1] = Rows.ide_button({
		ide_block_visible = true,
		mode_get = mode_get,
		error = function()
			return block.binding_error and block:binding_error(nil)
		end,
	})

	return Rows.group("visible", mod:localize("field_label_visible"), mode, controls)
end

local OPACITY_MODES = { "fixed", "thresholds", "code" }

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

local function set_opacity_mode(block, mode)

	local NodeForm = mod:core(mod.hud_studio_node_form, "hud/editor/forms/node_form")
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
				spec = { list = { NodeForm.first_threshold_band("number") } }
				rec.thresholds = spec
			end

			NodeForm.seed_threshold_spec(spec, "number")
			NodeForm.ensure_threshold_inputs(spec)
		end,
	})(mode)
end

---@param block Block
local function opacity_group(block)
	local function mode_get()
		local rec = block.opacity
		local kind = rec and rec.kind
		if kind == "code" or kind == "thresholds" then
			return kind
		end
		return "fixed"
	end

	local mode = Rows.mode_dropdown(OPACITY_MODES, mode_get, function(v)
		set_opacity_mode(block, v)
	end, true)

	return Rows.group("opacity", mod:localize("b_form_opacity"), mode, {
		{
			kind = "numeric",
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
		},

		{
			kind = "thresholds",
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
		},
		Rows.ide_button({
			ide_block_opacity = true,
			mode_get = mode_get,
			error = function()
				return block.opacity_error and block:opacity_error()
			end,
		}),
	})
end

---@param block Block
---@param field string             "gamemodes" | "classes"
---@param left_label string
---@param options table[]          { { value, text }, ... }
local function filter_checklist(block, field, left_label, options)
	local function is_on(value)
		local set = block[field]
		return set ~= nil and set[value] == true
	end

	local function toggle(value)
		local set = block[field] or {}
		set[value] = (not set[value]) or nil
		block[field] = next(set) ~= nil and set or nil
	end

	return {
		kind = "checklist",
		left_label = left_label,

		quick = {
			key = field,
			label = left_label,
			active = function()
				return block[field] ~= nil
			end,
		},
		items = options,
		is_on = is_on,
		toggle = toggle,
	}
end

---@param block Block
---@return table[] rows, FormControl action
local function visibility_rows(block)
	local handle = Rows.handle(block)
	local rows = {}

	local transitions = Rows.transitions({ get = handle.get, ensure = handle.ensure, prefix = "block" })
	for i = 1, #transitions do
		rows[#rows + 1] = transitions[i]
	end
	rows[#rows + 1] = visible_group(block)
	local quick = Visibility.player_checklists(block)
	quick[#quick + 1] = filter_checklist(block, "gamemodes", mod:localize("gamemodes"), GAMEMODE_OPTIONS)
	quick[#quick + 1] = filter_checklist(block, "classes", mod:localize("classes"), CLASS_OPTIONS)
	local action = Visibility.quick_conditions(block, quick)
	for i = 1, #quick do
		rows[#rows + 1] = quick[i]
	end

	return rows, action
end

local REBIND_WARNING = mod:localize("b_form_rebind_warning")

local rebind = { block = nil, from = nil, to = nil, code = false }

local function used_source_options()
	local ids = rebind.block and Rebind.sources_used(rebind.block) or {}
	local out = {}
	local any_player = false
	for i = 1, #ids do
		local source = Registry.get(ids[i])
		out[#out + 1] = {
			value = ids[i],
			text = source and source.label or ids[i],
		}
		any_player = any_player or string.match(ids[i], "^player_%d+$") ~= nil
	end

	if any_player then
		table.insert(out, 1, {
			value = Rebind.ANY_PLAYER,
			text = mod:localize("b_form_rebind_any_player"),
		})
	end
	return out
end

local function rebind_button_text()
	if not (rebind.from and rebind.to) or rebind.from == rebind.to then
		return mod:localize("b_form_rebind_button_text")
	end
	local changed, skipped = Rebind.run(rebind.block, rebind.from, rebind.to, rebind.code, true)
	if changed == 0 then
		return mod:localize("b_form_rebind_button_text_nothing_to_rebind")
	elseif skipped > 0 then
		return mod:localize("b_form_rebind_button_text_changed_and_skipped", changed, skipped)
	end
	return mod:localize("b_form_rebind_button_text_changed", changed)
end

local function rebind_group()
	return {
		group = true,
		field = "rebind",
		label = mod:localize("b_form_rebind_label"),
		mode = {
			kind = "dropdown",
			no_undo = true,
			options = used_source_options,
			get = function()
				return rebind.from
			end,
			set = function(v)
				rebind.from = v
			end,
		},
		controls = {
			{
				kind = "dropdown",
				no_undo = true,
				label = mod:localize("field_label_to"),
				options = function()
					return FieldOptions.sources(nil)
				end,
				get = function()
					return rebind.to
				end,
				set = function(v)
					rebind.to = v
				end,
			},
			{
				kind = "checkbox",
				no_undo = true,
				label = mod:localize("b_form_rebind_rewrite_code"),
				get = function()
					return rebind.code
				end,
				set = function(on)
					rebind.code = on and true or false
				end,
			},
			{
				kind = "button",
				text = rebind_button_text,
				action = "rebind_sources",
			},
		},
	}
end

local function rebind_warning_row()
	return Rows.note(REBIND_WARNING)
end

local library_save = { block = nil, name = nil }

---@type LibrarySaveHandle
local LIBRARY_SAVE = {
	state = library_save,
	field = "save_to_library",
	token = "block/library_name",

	action = "save_to_library",
	label_key = "lib_save_form_save",
	name_from = function()
		local block = library_save.block
		return (block and (block.label or block.name)) or ""
	end,
}

local function library_save_name()
	return Rows.library_save_name(LIBRARY_SAVE)
end

local function seed_library_save(block)
	if library_save.block ~= block then
		library_save.block, library_save.name = block, nil
	end
end

local MAX_LABEL_LENGTH = 48

local MAX_SUMMARY_LENGTH = 300

local MAX_MOD_NAME_LENGTH = 64

local MAX_CSV_ITEM_LENGTH = 48

local MAX_TAG_LENGTH = 25

local MAX_CSV_ITEMS = 24

---@param text string
---@param limit integer
---@return string
local function capped(text, limit)
	return #text > limit and text:sub(1, limit) or text
end

---@param text string?
---@return string[]?
---@param limit integer?  per-item cap, MAX_CSV_ITEM_LENGTH when omitted
local function split_csv(text, limit)
	local list = {}
	for item in tostring(text or ""):gmatch("[^,]+") do
		local trimmed = item:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed ~= "" and #list < MAX_CSV_ITEMS then
			list[#list + 1] = capped(trimmed, limit or MAX_CSV_ITEM_LENGTH)
		end
	end

	return #list > 0 and list or nil
end

---@param text string?
---@return string[]?
local function split_tags(text)
	return split_csv(text, MAX_TAG_LENGTH)
end

---@param list string[]?
---@return string
local function join_csv(list)
	return type(list) == "table" and table.concat(list, ", ") or ""
end

---@param block Block
---@param field string
---@param label string
---@param from_stored fun(value: any): string
---@param to_stored fun(text: string): any
---@param token string?  override, for a field shown on a SECOND surface at the same time: focus is

local function export_text_row(block, field, label, from_stored, to_stored, token)
	return {
		kind = "text",
		label = label,
		token = token or ("block/export." .. field),
		get = function()
			return from_stored(block[field])
		end,
		set = function(text)
			block[field] = to_stored(text)
		end,
	}
end

---@param text string
---@param limit integer
---@return string?
local function trimmed_or_nil(text, limit)
	local trimmed = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	return trimmed ~= "" and capped(trimmed, limit) or nil
end

---@param key string    loc key
---@param limit integer? the field's length cap, where the line quotes one
local function help_row(key, limit)
	return Rows.note(function()
		return limit and mod:localize(key, limit) or mod:localize(key)
	end)
end

local EXPORT_MOD_TOKEN = "block/export.export_mod"

---@param block Block?
---@return string
local function export_mod_name(block)
	return Schema.slugify((block and block.export_mod) or "")
end

---@param block Block?
---@return string path, boolean mod_exists, boolean file_exists
local function export_target(block)
	return BlockLibrary.export_target(library_save_name(), export_mod_name(block))
end

---@param block Block
local function export_button_text(block)
	return function()
		if TextField.is_focused(EXPORT_MOD_TOKEN) then
			return mod:localize("lib_save_form_await_blur")
		end
		local mod_name = export_mod_name(block)
		if mod_name == "" then
			return mod:localize("export_form_missing_mod")
		end
		local _, mod_exists, file_exists = export_target(block)
		if not mod_exists then
			return mod:localize("export_form_no_such_mod", mod_name)
		end
		if file_exists then
			return mod:localize("lib_save_form_overwrite", library_save_name() .. ".lua")
		end
		return mod:localize("export_form_export", mod_name)
	end
end

---@param block Block
local function export_rows(block)
	return {
		export_text_row(block, "label", mod:localize("field_label_label", MAX_LABEL_LENGTH), function(value)
			return tostring(value or "")
		end, function(text)

			Session.set_block_label(block, capped(tostring(text or ""), MAX_LABEL_LENGTH))
			return block.label
		end),
		help_row("field_help_label"),
		export_text_row(block, "summary", mod:localize("field_label_summary", MAX_SUMMARY_LENGTH), function(value)
			return tostring(value or "")
		end, function(text)
			return trimmed_or_nil(text, MAX_SUMMARY_LENGTH)
		end),
		help_row("field_help_summary"),
		{
			kind = "numeric",
			label = mod:localize("field_label_mod_version"),
			token = "block/export.mod_version",
			step = 1,
			min = 1,
			max = 9999,
			decimals = 0,
			get = function()
				return block.mod_version or 1
			end,
			set = function(value)

				local version = math.floor(value or 1)
				block.mod_version = version > 1 and version or nil
			end,
		},
		help_row("field_help_mod_version"),
		export_text_row(block, "requires", mod:localize("field_label_requires", MAX_CSV_ITEMS), join_csv, split_csv),
		help_row("field_help_requires"),
		export_text_row(block, "tags", mod:localize("field_label_tags", MAX_CSV_ITEMS), join_csv, split_tags),
		help_row("field_help_tags"),
		screen_anchor_row(block),
		help_row("field_help_screen_anchor"),
		{
			group = true,
			field = "export_to_mod",
			label = mod:localize("field_label_mod_name"),
			mode = {
				kind = "text",
				token = EXPORT_MOD_TOKEN,
				get = function()
					return block.export_mod or ""
				end,
				set = function(text)
					block.export_mod = trimmed_or_nil(text, MAX_MOD_NAME_LENGTH)
				end,
			},
			controls = {
				{
					kind = "button",
					text = export_button_text(block),
					action = "export_to_mod",
					disabled = function()
						if TextField.is_focused(EXPORT_MOD_TOKEN) or export_mod_name(block) == "" then
							return true
						end

						local _, mod_exists = export_target(block)
						return not mod_exists
					end,
				},
			},
		},
		help_row("field_help_mod_name"),

		Rows.note(function()
			local mod_name = export_mod_name(block)
			if mod_name == "" then
				return mod:localize("export_form_note_no_mod")
			end
			local path, mod_exists = export_target(block)
			if not mod_exists then
				return mod:localize("export_form_note_missing_mod", mod_name)
			end
			return path
		end),
	}
end

---@return Block? block, string mod_name, string name
function BlockForm.pending_export()
	return library_save.block, export_mod_name(library_save.block), library_save_name()
end

---@return Block? block, string name
function BlockForm.pending_library_save()
	return library_save.block, library_save_name()
end

---@param block Block
---@return FormSection[]
function BlockForm.library_section(block)
	seed_library_save(block)
	return {
		{
			key = "libsave",
			flat = true,

			rows = {
				export_text_row(
					block,
					"tags",
					mod:localize("field_label_tags", MAX_CSV_ITEMS),
					join_csv,
					split_tags,
					"block/libsave.tags"
				),
				help_row("field_help_tags_library"),
				Rows.library_save_group(LIBRARY_SAVE),
			},
		},
	}
end

---@param block Block
---@return boolean
function BlockForm.library_saved(block)
	seed_library_save(block)
	local name = library_save_name()
	return name ~= "" and Store.library_exists(name)
end

---@return Block? block, string? from, string? to, boolean code
function BlockForm.pending_rebind()
	return rebind.block, rebind.from, rebind.to, rebind.code
end

function BlockForm.clear_rebind()
	rebind.from, rebind.to = nil, nil
end

local function origin_note(label, value)
	return {
		kind = "note",
		label = label,
		value = function()
			return value
		end,
	}
end

local function mod_rows(block)
	local origin = block.origin or {}
	local owner = BlockLibrary.owner_info(origin.mod)
	local rows = {
		origin_note(mod:localize("b_form_mod_owner"), owner.label),
	}
	if owner.author and owner.author ~= "" then
		rows[#rows + 1] = origin_note(mod:localize("b_form_mod_author"), owner.author)
	end
	rows[#rows + 1] = origin_note(mod:localize("b_form_mod_version"), tostring(origin.version or 1))
	if not owner.installed then
		rows[#rows + 1] =
			origin_note(mod:localize("b_form_mod_owner_missing_label"), mod:localize("b_form_mod_owner_missing"))
	end

	local missing = block.missing_requires and block:missing_requires()
	if missing then
		rows[#rows + 1] = origin_note(mod:localize("b_form_mod_requires_label"), table.concat(missing, ", "))
		rows[#rows + 1] = Rows.note(mod:localize("b_form_mod_requires_note"))
	end

	rows[#rows + 1] = Rows.note(mod:localize("b_form_mod_note"))
	rows[#rows + 1] = {
		kind = "button",
		text = mod:localize("b_form_mod_duplicate"),
		action = "duplicate_to_edit",
	}
	return rows
end

---@param block Block
---@return FormSection[]
function BlockForm.build(block)

	if rebind.block ~= block then
		rebind.block, rebind.from, rebind.to = block, nil, nil
	end

	seed_library_save(block)

	if Session.is_mod_block(block) then
		return {
			{
				key = "mod",
				title = mod:localize("section_mod_block"),
				flat = true,
				rows = mod_rows(block),
			},
			{
				key = "block",
				title = mod:localize("section_blocks"),
				flat = true,
				rows = {

					offset_group(block, true),
					scale_group(block, true),

					Rows.grid_group(Rows.handle(block), "block"),
				},
			},
		}
	end

	local vis_rows, vis_action = visibility_rows(block)

	return {
		{
			key = "visibility",
			title = mod:localize("section_visibility"),
			rows = vis_rows,
			action = vis_action,
		},
		{
			key = "style",
			title = mod:localize("section_style"),
			rows = {
				offset_group(block),
				scale_group(block),
				opacity_group(block),
			},
		},

		{
			key = "tools",
			title = mod:localize("section_tools"),
			rows = {
				Rows.grid_group(Rows.handle(block), "block"),
				rebind_group(),
				rebind_warning_row(),
			},
		},

		{
			key = "export",
			title = mod:localize("section_export_to_mod"),
			rows = export_rows(block),
		},
	}
end

mod.hud_studio_block_form = BlockForm

return BlockForm
