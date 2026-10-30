---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_save_form then
	return mod.hud_studio_block_save_form
end

local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Session = mod:core(mod.hud_studio_session, "document/session")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local TagPicker = mod:core(mod.hud_studio_tag_picker, "hud/editor/forms/tag_picker")

---@class BlockSaveForm
local BlockSaveForm = {}

local library_save = { block = nil, name = nil }

---@type LibrarySaveHandle
local LIBRARY_SAVE = {
	state = library_save,
	field = "save_to_library",
	token = "block/library_name",

	action = "save_to_library",
	label_key = "lib_save_form_save",
	name_from = function()
		return BlockLibrary.default_save_name(library_save.block)
	end,
	workspace = function()
		return BlockLibrary.workspace_of(library_save.block)
	end,
}

local function library_save_name()
	return Rows.library_save_name(LIBRARY_SAVE)
end

local MY_WORKSPACE = Store.MY_WORKSPACE

---@type FormOption[]
local workspace_options = {}
local workspace_options_of = nil

---@return FormOption[]
local function save_to_options()
	local list = Store.list_workspaces()
	if workspace_options_of ~= list then
		workspace_options_of = list
		workspace_options = { { text = mod:localize("lib_workspace_mine"), value = MY_WORKSPACE } }
		for i = 1, #list do
			workspace_options[#workspace_options + 1] = { text = list[i].id, value = list[i].id }
		end
	end
	return workspace_options
end

local function seed_library_save(block)
	if library_save.block ~= block then
		library_save.block, library_save.name = block, nil
	end
end

local MAX_LABEL_LENGTH = Schema.LIMITS.label
local MAX_SUMMARY_LENGTH = Schema.LIMITS.summary

local MAX_CSV_ITEM_LENGTH = 48
local MAX_CSV_ITEMS = 24
local MAX_TAGS = Schema.LIMITS.tags

---@param text string?
---@param limit integer?  per-item cap, MAX_CSV_ITEM_LENGTH when omitted
---@return string[]?
local function split_csv(text, limit)
	local list = {}
	for item in tostring(text or ""):gmatch("[^,]+") do
		local trimmed = TextEdit.trim(item)
		if trimmed ~= "" and #list < MAX_CSV_ITEMS then
			list[#list + 1] = TextEdit.clip(trimmed, limit or MAX_CSV_ITEM_LENGTH)
		end
	end

	return #list > 0 and list or nil
end

---@param list string[]?
---@return string
local function join_csv(list)
	return type(list) == "table" and table.concat(list, ", ") or ""
end

BlockSaveForm.split_csv = split_csv
BlockSaveForm.join_csv = join_csv

---@param block Block
---@param field string
---@param label string
---@param from_stored fun(value: any): string
---@param to_stored fun(text: string): any
---@param token string?
local function export_text_row(block, field, label, from_stored, to_stored, token)
	return Control.text({
		label = label,
		token = token or ("block/export." .. field),
		get = function()
			return from_stored(block[field])
		end,
		set = function(text)
			block[field] = to_stored(text)
		end,
	})
end

---@param text string
---@param limit integer
---@return string?
local function trimmed_or_nil(text, limit)
	local trimmed = TextEdit.trim(text)
	return trimmed ~= "" and TextEdit.clip(trimmed, limit) or nil
end

local MAX_SUMMARY_PARAGRAPHS = Schema.LIMITS.summary_paragraphs

local SUMMARY_ROWS = 8

---@param block Block|FolderData
---@param token string?
local function summary_row(block, token)
	local ctrl = export_text_row(block, "summary", mod:localize("field_label_summary"), function(value)
		return tostring(value or "")
	end, function(text)

		return trimmed_or_nil(TextEdit.clamp_paragraphs(tostring(text or ""), MAX_SUMMARY_PARAGRAPHS), MAX_SUMMARY_LENGTH)
	end, token)
	ctrl.multiline = true
	ctrl.rows = SUMMARY_ROWS
	ctrl.input_opts = {
		max_length = MAX_SUMMARY_LENGTH,
		max_paragraphs = MAX_SUMMARY_PARAGRAPHS,
		count = true,
		glyph_picker = "always",
	}
	return ctrl
end

---@param key string     loc key
---@param limit integer? the field's length cap, where the line quotes one
local function help_row(key, limit)
	return Rows.help(function()
		return limit and mod:localize(key, limit) or mod:localize(key)
	end)
end

local side_labelled = Rows.side_labelled

---@param ctrl FormControl
---@param limit integer
---@return FormControl
local function counted(ctrl, limit)
	local opts = ctrl.input_opts or {}
	opts.max_length, opts.count = limit, true
	ctrl.input_opts = opts
	return ctrl
end

---@param ctrl FormControl
---@param key string  field_hint_max | field_hint_up_to
---@param limit integer
---@return FormControl
local function with_cap(ctrl, key, limit)
	ctrl.hint = mod:localize(key, limit)
	return ctrl
end

---@param block Block|FolderData
---@return FormControl
local function tags_row(block)
	local ctrl = TagPicker.control({
		label = mod:localize("field_label_tags"),
		tags = function()
			return block.tags
		end,
		write = function(tags)
			block.tags = tags
		end,
		workspace = function()
			return BlockLibrary.workspace_of(block)
		end,
	})
	return with_cap(ctrl, "field_hint_up_to", MAX_TAGS)
end

---@param block Block|FolderData
---@param label_key string?  localization id; nil draws no label
---@param token string?
---@return FormControl
local function workspace_dropdown(block, label_key, token)
	return Control.dropdown({
		label = label_key and mod:localize(label_key),
		token = token or "block/save_to",
		options = save_to_options,

		no_undo = true,
		get = function()

			local named = block.export_mod
			return BlockLibrary.workspace_of(block) or (named ~= nil and named ~= "" and named) or MY_WORKSPACE
		end,
		set = function(value)

			Session.set_workspace(block, value ~= MY_WORKSPACE and value or nil)
		end,
	})
end

local SAVE_BUTTON_H = 28
---@type ButtonOpts
local SAVE_BUTTON_OPTS = {
	styles = { text = { neutral = { size = 13 } }, outline = { neutral = true } },
}

---@param block Block
---@return table[]
function BlockSaveForm.save_rows(block)
	return {
		side_labelled(counted(
			export_text_row(block, "label", mod:localize("field_label_block_name"), function(value)
				return tostring(value or "")
			end, function(text)

				Session.set_block_label(block, TextEdit.clip(tostring(text or ""), MAX_LABEL_LENGTH))
				return block.label
			end),
			MAX_LABEL_LENGTH
		)),
		help_row("field_help_block_name"),

		side_labelled(counted(
			export_text_row(block, "library_label", mod:localize("field_label_library_name"), function(value)
				return tostring(value or block.label or "")
			end, function(text)
				return trimmed_or_nil(text, MAX_LABEL_LENGTH)
			end),
			MAX_LABEL_LENGTH
		)),
		help_row("field_help_library_name"),
		side_labelled(summary_row(block)),
		help_row("field_help_summary"),

		side_labelled(tags_row(block)),
		help_row("field_help_tags", MAX_TAGS),
		side_labelled(workspace_dropdown(block, "field_label_save_to")),

		Control.button({
			height = SAVE_BUTTON_H,
			button_opts = SAVE_BUTTON_OPTS,
			action = LIBRARY_SAVE.action,
			text = Rows.library_save_button_text(LIBRARY_SAVE),
			disabled = function()
				return library_save_name() == ""
			end,
		}),
	}
end

---@param record Block|FolderData
---@return FormControl
function BlockSaveForm.header_workspace(record)
	return workspace_dropdown(record, nil, "header/save_to")
end

---@param record FolderData
---@param name_ctrl FormControl
---@param handle LibrarySaveHandle
---@return table[]
function BlockSaveForm.group_save_rows(record, name_ctrl, handle)
	return {
		side_labelled(name_ctrl),
		help_row("field_help_group_name"),
		side_labelled(summary_row(record, "folder/summary")),
		help_row("field_help_summary"),
		side_labelled(tags_row(record)),
		help_row("field_help_tags", MAX_TAGS),
		side_labelled(workspace_dropdown(record, "field_label_save_to", "folder/save_to")),
		Control.button({
			height = SAVE_BUTTON_H,
			button_opts = SAVE_BUTTON_OPTS,
			action = handle.action,
			text = Rows.library_save_button_text(handle),
			disabled = function()
				return Rows.library_save_name(handle) == ""
			end,
		}),
	}
end

---@return Block? block, string name
function BlockSaveForm.pending_save()
	return library_save.block, library_save_name()
end

---@param block Block
---@return string
function BlockSaveForm.quick_save_name(block)
	seed_library_save(block)
	return library_save_name()
end

---@param block Block|FolderData
---@return string?
function BlockSaveForm.saved_entry_id(block)
	local name, workspace = block.save_name, BlockLibrary.workspace_of(block)
	if not name or not Store.library_exists(name, workspace) then
		return nil
	end
	return BlockLibrary.user_entry_id(name, workspace)
end

BlockSaveForm.seed = seed_library_save

mod.hud_studio_block_save_form = BlockSaveForm

return BlockSaveForm
