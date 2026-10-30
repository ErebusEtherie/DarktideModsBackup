---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_variables_form then
	return mod.hud_studio_variables_form
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")
local Rebind = mod:core(mod.hud_studio_rebind, "document/rebind")
local History = mod:core(mod.hud_studio_history, "document/history")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Toggles = mod:core(mod.hud_studio_toggles_component, "hud/editor/elements/field/toggles")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")

local MAX_VARIABLES = Variables.MAX
local MAX_CASES = Variables.MAX_CASES

local UP_GLYPH = mod.dl.icons.icons.caret_up
local DOWN_GLYPH = mod.dl.icons.icons.caret_down

local QUIET_STYLES = Button.styles.quiet
local MOVE_OPTS = { styles = QUIET_STYLES }
local REMOVE_OPTS = { icon = EditorIcons.draw_trash_icon, styles = QUIET_STYLES }
local DRAG_OPTS = { icon = EditorIcons.draw_drag_handle_icon_centred, styles = QUIET_STYLES }

local DUPLICATE_TEXT = mod:localize("chip_duplicate")

local DUPLICATE_OPTS = {
	styles = C.COLOR.CTRL_PALETTE,
}

local READ_OFF_OPTS = { icon = EditorIcons.draw_node_group_icon_flipped, styles = Toggles.OFF_STYLES }
local READ_ON_OPTS = { icon = EditorIcons.draw_node_group_icon_flipped, styles = Toggles.ON_STYLES }
local READ_SOURCE_OPTS = { icon = EditorIcons.draw_section_value_icon, styles = Toggles.ON_STYLES }

local READ_CYCLE = { "value", "variable", "source" }

local NUMBER_LIMIT = 100000
local NUMBER_DECIMALS = 2

local VALUE_TEXT_MAX = 40

local NO_VARIABLES = {}

local TYPE_OPTIONS = {}
for i = 1, #Variables.TYPES do
	local variable_type = Variables.TYPES[i]
	TYPE_OPTIONS[i] = { value = variable_type, text = mod:localize("variable_type_" .. variable_type) }
end

local TRUE_TEXT = mod:localize("variable_value_true")
local FALSE_TEXT = mod:localize("variable_value_false")

---@class VariablesForm
local VariablesForm = {}

---@type table<Block, { revision: integer, uses: table<string, integer> }>
local uses_by_block = setmetatable({}, { __mode = "k" })

---@param block Block|FolderData  the block, or the group's record
---@param id string
---@param group string?  the group's name, when `block` is its record
---@return integer
local function uses_of(block, id, group)
	local revision = Session.revision()
	local memo = uses_by_block[block]
	if not memo or memo.revision ~= revision then
		local uses
		if group then
			uses = {}
			local members = Session.folder_members(group)
			for m = 1, #members do
				for key, count in pairs(Rebind.variable_uses_by_id(members[m])) do
					local member_id, is_group = Variables.unkey(key)
					if is_group then
						uses[member_id] = (uses[member_id] or 0) + count
					end
				end
			end
		else
			uses = Rebind.variable_uses_by_id(block)
		end
		memo = { revision = revision, uses = uses }
		uses_by_block[block] = memo
	end
	return memo.uses[id] or 0
end

---@type TextInputOpts
local GLYPHS_ON_FOCUS = { glyph_picker = "focus" }

---@param value any
---@return string
local function value_text(value)
	local value_type = type(value)
	if value_type == "table" then
		return "{ " .. table.concat(value, ", ") .. " }"
	elseif value_type == "boolean" then
		return value and TRUE_TEXT or FALSE_TEXT
	elseif value_type == "number" then
		return (string.format("%." .. NUMBER_DECIMALS .. "f", value):gsub("%.?0+$", ""))
	elseif value_type == "string" then
		local clipped = mod.dl.utf8.clip(value, VALUE_TEXT_MAX)
		return clipped ~= value and (clipped .. "...") or value
	end
	return ""
end

---@param block Block|FolderData
---@param group string?  the group's name, when `block` is its record: saved to the canvas file
---@return FormControl
local function variables_snapshot(block, group)
	return {
		rebinds = true,
		owner = not group and block,
		get = function()
			return block.variables or NO_VARIABLES
		end,
		set = function(variables)
			block.variables = #variables > 0 and History.copy(variables) or nil
		end,
	}
end

---@param block Block|FolderData
---@param index integer
---@param snapshot FormControl  the variables list's undo pair
---@param group string?  the group's name, when `block` is its record: Fixed only, read as `group_vars`
---@return FormControl card
local function variable_card(block, index, snapshot, group)
	local token = "block/variable." .. index .. "."
	local field = "variable_" .. index

	local function variable()
		local variables = block.variables
		return variables and variables[index]
	end

	local function absent()
		return variable() == nil
	end

	local function id()
		local record = variable()
		return record and record.id
	end

	local function binding()
		local record = variable()
		return record and record.binding
	end

	local function type_get()
		local record = variable()
		return record and record.type or Variables.TYPES[1]
	end

	local function mode_get()
		local kind = (binding() or NO_VARIABLES).kind
		return (kind == "code" or kind == "cases") and kind or "fixed"
	end

	local function cases()
		local record = binding()
		return record and record.kind == "cases" and record.cases or nil
	end

	local function case_count()
		return #(cases() or NO_VARIABLES)
	end

	local function count()
		return #(block.variables or NO_VARIABLES)
	end

	---@type FormControl
	local variable_snapshot = {
		rebinds = true,
		owner = not group and block,
		get = variable,
		set = function(record)
			local variables = block.variables
			if variables and variables[index] then
				local previous_id = variables[index].id
				variables[index] = History.copy(record)

				if previous_id ~= record.id then
					Rebind.rename_variable(block, previous_id, record.id)
				end
			end
		end,
	}

	local id_box = Control.text({
		label = mod:localize("variable_id"),
		tooltip = { id = "variable_id_tooltip" },
		token = token .. "id",
		disabled = true,
		no_undo = true,
		get = function()
			return (group and "group_vars." or "vars.") .. tostring(id())
		end,
		set = function() end,
	})

	local result = Control.text({
		label = mod:localize("variable_preview"),
		tooltip = { id = "variable_current_tooltip" },
		token = token .. "result",
		disabled = true,
		no_undo = true,
		hidden = function()
			return type_get() == "color"
		end,
		get = function()
			local variable_id = id()
			if not (variable_id and block.variable_value) then
				return ""
			end
			return value_text(block:variable_value(variable_id))
		end,
		set = function() end,
	})

	local read_memo = { revision = nil, options = NO_VARIABLES }
	---@return FormOption[]
	local function read_options()
		local revision = Session.revision()
		if read_memo.revision ~= revision then
			local options, own_type = {}, type_get()
			local variables = block.variables or NO_VARIABLES
			local folder = not group and block.folder and Session.folder_record(block.folder)
			local shared = folder and folder.variables or NO_VARIABLES
			local tagged = #shared > 0
			for i = 1, math.min(index - 1, #variables) do
				local other = variables[i]
				if other.type == own_type then
					local text = other.label or other.id
					options[#options + 1] = { value = other.id, text = tagged and ("[B] " .. text) or text }
				end
			end
			for i = 1, #shared do
				local other = shared[i]
				if other.type == own_type then
					options[#options + 1] = {
						value = Variables.key({ variable = other.id, scope = "group" }),
						text = "[G] " .. (other.label or other.id),
					}
				end
			end
			read_memo.revision, read_memo.options = revision, options
		end
		return read_memo.options
	end

	local function move(step, glyph, tooltip_id)

		local blocked_revision, blocked = nil, false
		return Control.button({
			field = field .. "/move." .. step,
			action = "apply_field",
			text = glyph,
			button_opts = MOVE_OPTS,
			tooltip = { id = tooltip_id },
			undo_snapshot = snapshot,
			rebinds = true,
			disabled = function()
				local target = index + step

				if target < 1 or target > count() or index > count() then
					return true
				end
				local revision = Session.revision()
				if blocked_revision ~= revision then
					local variables = block.variables
					local upper, lower = variables[math.min(index, target)], variables[math.max(index, target)]
					blocked_revision, blocked = revision, Rebind.reads_variable(lower, upper.id)
				end
				return blocked
			end,
			get = function()
				return index
			end,
			press_value = function()
				return index + step
			end,
			set = function(target)
				local variables = block.variables
				if variables and variables[index] and variables[target] then
					variables[index], variables[target] = variables[target], variables[index]
				end
			end,
		})
	end

	local remove = Control.button({
		field = field .. "/remove",
		action = "apply_field",
		text = "",
		button_opts = REMOVE_OPTS,

		tooltip = function()
			local variable_id = id()
			local uses = variable_id and uses_of(block, variable_id, group) or 0
			if uses > 0 then
				return mod:localize("variable_delete_used_tooltip", uses)
			end
			return mod:localize("variable_delete_tooltip")
		end,
		undo_snapshot = snapshot,
		rebinds = true,
		get = count,
		press_value = function()
			return count() - 1
		end,
		set = function()
			local variables = block.variables
			if variables and variables[index] then
				table.remove(variables, index)
			end
		end,
	})

	local duplicate = Control.button({
		field = field .. "/duplicate",
		action = "apply_field",
		text = DUPLICATE_TEXT,
		button_opts = DUPLICATE_OPTS,

		tooltip = { id = "variable_duplicate_tooltip" },
		undo_snapshot = snapshot,
		rebinds = true,
		disabled = function()
			return count() >= MAX_VARIABLES
		end,
		get = count,
		press_value = function()
			return count() + 1
		end,
		set = function()
			local variables = block.variables
			local record = variables and variables[index]
			if record then
				local copy = History.copy(record)
				copy.id, copy.label = Variables.copy_name(variables, record)
				table.insert(variables, index + 1, copy)
			end
		end,
	})

	local name = Control.text({
		label = mod:localize("variable_name"),
		tooltip = { id = "variable_name_tooltip" },
		token = token .. "name",
		undo_snapshot = variable_snapshot,
		rebinds = true,
		get = function()
			local record = variable()
			return record and (record.label or record.id) or ""
		end,
		set = function(value)
			local record = variable()
			if not record then
				return
			end
			if uses_of(block, record.id, group) == 0 then
				local wanted = Variables.unique_id(block.variables, Variables.slug(value), index)
				if wanted ~= record.id then
					Rebind.rename_variable(block, record.id, wanted)
					record.id = wanted
				end
			end

			record.label = (value ~= "" and value ~= record.id) and value or nil
		end,
	})

	local variable_type = Control.dropdown({
		label = mod:localize("variable_type"),
		tooltip = { id = "variable_type_tooltip" },
		undo_snapshot = variable_snapshot,
		rebinds = true,
		options = TYPE_OPTIONS,
		disabled = function()
			local variable_id = id()
			return variable_id ~= nil and uses_of(block, variable_id, group) > 0
		end,
		get = type_get,
		set = function(value)
			local record = variable()
			if record and record.type ~= value then
				record.type = value

				record.binding.value = Variables.default_value(value)

				record.binding.read = nil

				if value == "enum" then
					record.binding.kind = "fixed"
				end
				local list = record.binding.cases
				for i = 1, #(list or NO_VARIABLES) do
					list[i].value = Variables.default_value(value)
					list[i].read = nil
				end
			end
		end,
	})

	local mode = Rows.mode_dropdown(Variables.MODES, mode_get, function(value)
		local record = binding()
		if record then
			record.kind = value

			if value == "code" and record.body == nil then
				record.body = ""
			elseif value == "cases" and record.cases == nil then
				record.cases = { Variables.new_case(type_get()) }
			end
		end
	end, true)
	mode.label = mod:localize("variable_mode")

	mode.disabled = function()
		return group ~= nil or type_get() == "enum"
	end

	local function has_sources()
		local variable_type = type_get()
		return variable_type ~= "enum" and FieldOptions.first_value(FieldOptions.sources(variable_type, "source")) ~= nil
	end

	---@param line FormControl[]
	---@param stem string
	---@param slot fun(): (Binding|VariableCase)?
	---@param label string?
	---@param tooltip TooltipSpec
	---@param bare boolean?
	local function value_controls(line, stem, slot, label, tooltip, bare)
		local function value_get()
			local record = slot()
			return record and record.value
		end
		local function value_set(value)
			local record = slot()
			if record then
				record.value = value
			end
		end
		local function text_get()
			local value = value_get()
			return type(value) == "string" and value or ""
		end
		local function reading()
			local record = slot()
			return record ~= nil and record.read ~= nil
		end

		local function read_mode()
			local record = slot()
			local read = record and record.read
			if not read then
				return "value"
			end
			return read.kind == "source" and "source" or "variable"
		end

		---@param variable_type VariableType
		local function no_literal(variable_type)
			return function()
				return type_get() ~= variable_type or reading()
			end
		end
		---@type table<VariableType, FormControl>
		local by_type = {
			number = Control.numeric({
				label = label,
				tooltip = tooltip,
				token = stem .. "number",
				step = 1,
				min = -NUMBER_LIMIT,
				max = NUMBER_LIMIT,
				decimals = NUMBER_DECIMALS,
				get = function()
					local value = value_get()
					return type(value) == "number" and value or 0
				end,
				set = value_set,
			}),
			text = Control.text({
				label = label,
				tooltip = tooltip,
				token = stem .. "text",
				input_opts = GLYPHS_ON_FOCUS,
				get = text_get,
				set = value_set,
			}),
			bool = Control.checkbox({
				label = label,
				tooltip = tooltip,
				get = function()
					return value_get() == true
				end,
				set = value_set,
			}),
			color = Control.rgba({
				label = label,
				tooltip = tooltip,
				token = stem .. "color",
				bare_channels = bare,
				get = function()
					local value = value_get()
					return type(value) == "table" and value or nil
				end,
				set = value_set,
			}),
			material = Control.text({
				label = label,
				tooltip = tooltip,
				token = stem .. "material",
				get = text_get,
				set = value_set,
			}),

			enum = Control.dropdown({
				label = label,
				tooltip = tooltip,
				options = function()
					local record = variable()
					return record and VariablesForm.enum_options(record) or NO_VARIABLES
				end,
				get = text_get,
				set = value_set,
			}),
		}
		for i = 1, #Variables.TYPES do
			local row_type = Variables.TYPES[i]
			by_type[row_type].hidden = no_literal(row_type)
			line[#line + 1] = by_type[row_type]
		end

		line[#line + 1] = Control.dropdown({
			label = label,
			tooltip = { id = "variable_read_tooltip" },
			rebinds = true,
			options = read_options,
			hidden = function()
				return read_mode() ~= "variable"
			end,
			get = function()
				local record = slot()
				return record and record.read and Variables.key(record.read)
			end,
			set = function(value)
				local record = slot()
				if record and record.read then
					local id, is_group = Variables.unkey(value)
					record.read.variable, record.read.scope = id, is_group and "group" or nil
				end
			end,
		})

		local read_alpha = Bindings.alpha_control(function()
			local record = slot()
			return record and record.read
		end, stem .. "alpha", function()
			return read_mode() ~= "variable" or type_get() ~= "color"
		end)
		read_alpha.label = nil
		line[#line + 1] = read_alpha

		local read_cursor = {
			get = function()
				local record = slot()
				return record and record.read
			end,
		}
		for i = 1, #Variables.TYPES do
			local row_type = Variables.TYPES[i]
			if row_type ~= "enum" then
				local source_pickers = Rows.source_controls(read_cursor, row_type, function()
					return type_get() == row_type and read_mode() or "value"
				end)
				source_pickers[1].label = label
				source_pickers[2].label = nil
				source_pickers[2].below = true
				line[#line + 1] = source_pickers[1]
				line[#line + 1] = source_pickers[2]
			end
		end

		line[#line + 1] = Control.button({
			field = stem .. "material/browse",
			text = "...",
			tooltip = { id = "texture_browser_open_tooltip" },
			trailing = true,
			action = "open_texture_browser",
			browse = by_type.material,
			hidden = no_literal("material"),
		})

		local function available(mode)
			if mode == "variable" then
				return #read_options() > 0
			elseif mode == "source" then
				return has_sources()
			end
			return true
		end
		local function next_mode()
			local current = read_mode()
			local at = 1
			for i = 1, #READ_CYCLE do
				if READ_CYCLE[i] == current then
					at = i
				end
			end
			for step = 1, #READ_CYCLE do
				local mode = READ_CYCLE[(at + step - 1) % #READ_CYCLE + 1]
				if available(mode) then
					return mode
				end
			end
			return "value"
		end
		line[#line + 1] = Control.button({
			field = stem .. "read",
			action = "apply_field",
			text = "",
			button_opts = function()
				local mode = read_mode()
				return mode == "source" and READ_SOURCE_OPTS or mode == "variable" and READ_ON_OPTS or READ_OFF_OPTS
			end,

			tooltip = { id = "variable_read_toggle_tooltip" },
			trailing = true,

			hidden = function()
				return group ~= nil or type_get() == "enum"
			end,
			undo_snapshot = variable_snapshot,
			rebinds = true,
			disabled = function()
				return next_mode() == read_mode()
			end,
			get = read_mode,
			press_value = next_mode,
			set = function(mode)
				local record = slot()
				if not record then
					return
				end
				if mode == "variable" then
					local first = read_options()[1]
					local id, is_group = Variables.unkey(first and first.value)
					record.read = { kind = "variable", variable = first and id, scope = is_group and "group" or nil }
				elseif mode == "source" then
					local variable_type = type_get()
					local source = FieldOptions.first_value(FieldOptions.sources(variable_type, "source"))
					record.read = {
						kind = "source",
						source = source,
						field = FieldOptions.first_value(FieldOptions.fields(source, variable_type)),
					}
				else
					record.read = nil
				end
			end,
		})
	end

	local options_box = Control.text({
		label = mod:localize("variable_options"),
		tooltip = { id = "variable_options_tooltip" },
		token = token .. "options",
		undo_snapshot = variable_snapshot,
		hidden = function()
			return type_get() ~= "enum"
		end,
		get = function()
			local record = variable()
			return record and table.concat(Variables.options(record), ", ") or ""
		end,
		set = function(text)
			local record = variable()
			if not record then
				return
			end
			local options = {}
			for item in tostring(text or ""):gmatch("[^,]+") do
				local trimmed = item:match("^%s*(.-)%s*$")
				if trimmed ~= "" then
					options[#options + 1] = trimmed
				end
			end
			record.options = #options > 0 and options or nil
			local current = record.binding.value
			for i = 1, #options do
				if options[i] == current then
					return
				end
			end
			record.binding.value = options[1] or ""
		end,
	})

	local default_line = { mode, options_box }
	value_controls(
		default_line,
		token .. "default.",
		binding,
		mod:localize("variable_default"),
		{ id = "variable_default_tooltip" }
	)

	local code = Rows.ide_button({
		field = field .. "/code",

		ide_block_variable = id,
		error = function()
			local variable_id = id()
			return variable_id and block.variable_error and block:variable_error(variable_id)
		end,
	})

	local swatch = Control.color_swatch({
		label = mod:localize("variable_preview"),
		tooltip = { id = "variable_current_tooltip" },
		disabled = true,
		hidden = function()
			return type_get() ~= "color"
		end,
		get = function()
			local variable_id = id()
			local value = variable_id and block.variable_value and block:variable_value(variable_id)
			return type(value) == "table" and value or nil
		end,
	})

	local code_branch = { code, swatch, result }
	code_branch.hidden = function()
		return mode_get() ~= "code"
	end

	---@type FormControl
	local card

	local function case_middle(case_index)
		local middles = card and card.branch_middles
		return middles and middles[case_index + 1]
	end

	---@param case_index integer
	---@return FormControl[] branch
	local function case_branch(case_index)
		local case_field = field .. "/case." .. case_index

		local function case()
			local list = cases()
			return list and list[case_index]
		end

		local function rules()
			local record = case()
			return record and record.conditions
		end

		local first = case_index == 1
		local branch = {
			Control.conditions({
				label = first and mod:localize("variable_case") or nil,
				hint = first and mod:localize("field_hint_max", MAX_CASES) or nil,
				field = case_field,
				cb_spec = rules,
				cb_variable = id,
				cb_case = case_index,
				get = rules,
			}),
		}

		local label = first and mod:localize("variable_case_value") or nil
		value_controls(
			branch,
			token .. "case." .. case_index .. ".",
			case,
			label,
			{ id = "variable_case_value_tooltip" },
			true
		)

		branch.tail = {

			Control.button({
				field = case_field .. "/move",
				action = "reorder_list",
				text = "",
				button_opts = DRAG_OPTS,
				tooltip = { id = "variable_case_drag_tooltip" },
				reorder = { list = cases, index = case_index, snapshot = variable_snapshot, middle = case_middle },
			}),
			Control.button({
				field = case_field .. "/remove",
				action = "apply_field",
				text = "",
				button_opts = REMOVE_OPTS,
				tooltip = { id = "variable_case_delete_tooltip" },
				undo_snapshot = variable_snapshot,
				rebinds = true,
				get = case_count,
				press_value = function()
					return case_count() - 1
				end,
				set = function()
					local list = cases()
					if list and list[case_index] then
						table.remove(list, case_index)
					end
				end,
			}),
		}
		branch.hidden = function()
			return case() == nil
		end
		return branch
	end

	local branches = { code_branch }
	for case_index = 1, MAX_CASES do
		branches[#branches + 1] = case_branch(case_index)
	end

	local add_branch = {
		Control.button({
			field = field .. "/case.add",
			action = "apply_field",
			text = mod:localize("variable_case_add"),
			tooltip = { id = "variable_case_add_tooltip" },
			undo_snapshot = variable_snapshot,
			rebinds = true,
			get = case_count,
			press_value = function()
				return case_count() + 1
			end,
			set = function()
				local list = cases()
				if list then
					list[#list + 1] = Variables.new_case(type_get())
				end
			end,
		}),
	}

	add_branch.hidden = function()
		return mode_get() ~= "cases" or case_count() >= MAX_CASES
	end
	branches[#branches + 1] = add_branch

	card = Control.variable_card({
		hidden = absent,
		head = { variable_type, name, id_box },
		buttons = {
			move(-1, UP_GLYPH, "variable_move_up_tooltip"),
			move(1, DOWN_GLYPH, "variable_move_down_tooltip"),
			remove,
		},
		default = default_line,
		branches = branches,
		duplicate = duplicate,

		uses = function()
			local variable_id = id()
			return variable_id and uses_of(block, variable_id, group) or 0
		end,

		bare_default = function()
			return mode_get() == "fixed" and type_get() ~= "enum"
		end,

		exposed = function()
			local record = variable()
			return record ~= nil and record.exposed == true and Variables.exposable(record)
		end,

		winner = function()
			local variable_id = id()
			local variable_mode = mode_get()
			if variable_mode == "fixed" or not (variable_id and block.variable_winner) then
				return 0
			end
			local won = block:variable_winner(variable_id)
			return (variable_mode == "cases" and won > 0) and won + 1 or won
		end,
	})
	return card
end

---@param record VariableData
---@return FormOption[]
function VariablesForm.enum_options(record)
	local options, list = {}, Variables.options(record)
	for i = 1, #list do
		options[i] = { value = list[i], text = list[i] }
	end
	return options
end

local PICKED_MARK = mod.dl.icons.icons.check .. " "

local PICK_PREFIX = "\1"

---@param blocks fun(): (Block|BlockData)[]
---@param opts { undo_snapshot: FormControl?, plain: boolean? }
---@return FormControl
function VariablesForm.expose_picker(blocks, opts)
	local function each(visit)
		local list = blocks()
		for b = 1, #list do
			local variables = list[b].variables or NO_VARIABLES
			for i = 1, #variables do
				if Variables.exposable(variables[i]) then
					visit(list[b], b, variables[i], #list > 1)
				end
			end
		end
	end
	return Control.dropdown({
		plain = opts.plain,
		undo_snapshot = opts.undo_snapshot,
		keep_open = true,
		tooltip = { id = "variable_exposed_tooltip" },
		disabled = function()
			local any = false
			each(function()
				any = true
			end)
			return not any
		end,
		options = function()
			local options = {}
			each(function(owner, b, record, named)
				local text = record.label or record.id
				if named then
					text = tostring(owner.label or owner.name) .. ": " .. text
				end
				options[#options + 1] = {
					text = (record.exposed and PICKED_MARK or "") .. text,
					value = PICK_PREFIX .. b .. ":" .. record.id,
				}
			end)
			return options
		end,

		get = function()
			local count = 0
			each(function(_, _, record)
				count = count + (record.exposed and 1 or 0)
			end)
			return count == 0 and mod:localize("variable_exposed_none") or mod:localize("variable_exposed_count", count)
		end,
		set = function(value)
			local b, id = tostring(value):match("^" .. PICK_PREFIX .. "(%d+):(.+)$")
			local owner = b and blocks()[tonumber(b)]
			local record = owner and Variables.find(owner.variables, id)
			if record then
				record.exposed = not record.exposed or nil
			end
		end,
	})
end

---@param block Block
---@return table[] rows
function VariablesForm.user_rows(block)
	local rows = {}
	local variables = block.variables or NO_VARIABLES
	for index = 1, #variables do
		local record = variables[index]
		if record.exposed and Variables.exposable(record) then
			local id = record.id
			local token = "block/user_variable." .. id
			local function get()
				local own = Variables.user_value(record, block.variable_values)
				if own ~= nil then
					return own
				end
				return block.variable_value and block:variable_value(id) or record.binding.value
			end
			local function set(value)
				block.variable_values = block.variable_values or {}
				block.variable_values[id] = History.copy(value)
			end
			local function text_get()
				local value = get()
				return (type(value) == "string" or type(value) == "number") and tostring(value) or ""
			end
			local by_type = {
				number = Control.numeric({
					token = token,
					step = 1,
					min = -NUMBER_LIMIT,
					max = NUMBER_LIMIT,
					decimals = NUMBER_DECIMALS,
					get = function()
						local value = get()
						return type(value) == "number" and value or 0
					end,
					set = set,
				}),
				text = Control.text({ token = token, input_opts = GLYPHS_ON_FOCUS, get = text_get, set = set }),
				bool = Control.checkbox({
					get = function()
						return get() == true
					end,
					set = set,
				}),
				color = Control.rgba({
					token = token,
					get = function()
						local value = get()
						return type(value) == "table" and value or nil
					end,
					set = set,
				}),
				material = Control.text({ token = token, get = text_get, set = set }),
				enum = Control.dropdown({
					options = VariablesForm.enum_options(record),
					get = text_get,
					set = set,
				}),
			}
			local control = by_type[record.type] or by_type.text
			control.tooltip = { id = "variable_user_value_tooltip" }
			rows[#rows + 1] = Rows.group(token, record.label or id, nil, { control })
		end
	end
	return rows
end

---@param block Block|FolderData
---@param group string?
---@return table[] rows
function VariablesForm.rows(block, group)
	local snapshot = variables_snapshot(block, group)

	local function count()
		return #(block.variables or NO_VARIABLES)
	end

	local rows = {
		Control.variables_alert({
			note = mod:localize(group and "group_variable_note" or "variable_note"),

			copy = Control.button({
				field = "variables/copy",
				text = mod:localize("variable_copy"),
				tooltip = { id = "variable_copy_tooltip" },
				disabled = function()
					return count() == 0
				end,
				on_click = function()
					mod.hud_studio_variables_stash = History.copy(block.variables)
					mod:notify(mod:localize("variable_copied", count()))
				end,
			}),

			paste = Control.button({
				field = "variables/paste",
				action = "apply_field",
				text = mod:localize("variable_paste"),
				tooltip = { id = "variable_paste_tooltip" },
				rebinds = true,
				disabled = function()
					return mod.hud_studio_variables_stash == nil
				end,
				get = snapshot.get,
				set = snapshot.set,
				press_value = function()
					local stash = mod.hud_studio_variables_stash
					if not (group and stash) then
						return stash
					end

					local fixed = History.copy(stash)
					for i = 1, #fixed do
						local binding = fixed[i].binding
						binding.kind, binding.read, binding.body, binding.cases = "fixed", nil, nil, nil
					end
					return fixed
				end,
			}),
		}),
	}
	rows[#rows + 1] = Rows.group("variables/exposed", mod:localize("variable_exposed"), nil, {
		VariablesForm.expose_picker(function()
			return { block }
		end, { undo_snapshot = snapshot }),
	})
	for index = 1, MAX_VARIABLES do
		local card = variable_card(block, index, snapshot, group)
		rows[#rows + 1] = card

		rows[#rows + 1] = Control.rule({ hidden = card.hidden })
	end

	rows[#rows + 1] = Control.button({
		lead = C.PANEL.FIELD_GAP,
		gap = 0,
		field = "variables/add",
		action = "apply_field",
		text = mod:localize("variable_add"),
		tooltip = { id = "variable_add_tooltip" },
		undo_snapshot = snapshot,
		rebinds = true,
		disabled = function()
			return count() >= MAX_VARIABLES
		end,
		get = count,
		press_value = function()
			return count() + 1
		end,
		set = function()
			block.variables = block.variables or {}
			block.variables[#block.variables + 1] = Variables.new(block.variables)
		end,
	})

	return rows
end

mod.hud_studio_variables_form = VariablesForm

return VariablesForm
