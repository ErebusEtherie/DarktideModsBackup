---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_edit_form then
	return mod.hud_studio_block_library_edit_form
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Commands = mod:core(mod.hud_studio_commands, "document/commands")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local TagPicker = mod:core(mod.hud_studio_tag_picker, "hud/editor/forms/tag_picker")
local EditRows =
	mod:core(mod.hud_studio_block_library_edit_rows, "hud/editor/elements/block_library/block_library_edit_rows")

---@class LibraryEditState
---@field label string
---@field summary string
---@field tags string[]?
---@field record BlockData?  the copy of the saved record a save writes back, nil when it failed to load
---@field before BlockData?  the saved record the copy was taken from, unedited
---@field rows LibraryEditRow[]?  the one-line rows over its fields, a mod workspace's only

---@alias LibraryEditKey "label"|"summary"|"tags"

---@class BlockLibraryEditForm
local EditForm = {}

local LIMITS = Schema.LIMITS
local FIELDS = {
	{
		key = "label",
		token = "block_library/edit_label",
		label_key = "field_label_library_name",
		hint_key = "field_hint_max",
		max = LIMITS.label,
	},
	{
		key = "summary",
		token = "block_library/edit_summary",
		label_key = "field_label_summary",
		hint_key = "field_hint_max",
		max = LIMITS.summary,

		multiline = true,
	},
	{
		key = "tags",
		token = "block_library/edit_tags",
		label_key = "field_label_tags",
		hint_key = "field_hint_up_to",
		max = LIMITS.tags,
	},
}

local trimmed = TextEdit.trim

---@param state BlockLibraryState
local function commit_fields(state)
	for i = 1, #FIELDS do
		TextEdit.commit_if(FIELDS[i].token)
	end
	local rows = state.edit and state.edit.rows
	for i = 1, rows and #rows or 0 do
		if rows[i].ctrl.kind ~= "dropdown" then
			TextEdit.commit_if(rows[i].ctrl.token)
		end
	end
end

---@param block table
---@return table
local function editable_copy(block)
	local copy = BlockLibrary.record_copy(block)
	if block.variables then
		copy.variables = {}
		for i = 1, #block.variables do
			copy.variables[i] = BlockLibrary.record_copy(block.variables[i])
		end
	end
	return copy
end

---@param state BlockLibraryState
---@param entry LibraryCatalogueEntry  the selected entry, a user one
function EditForm.open(state, entry)
	state.editing = true

	local data = BlockLibrary.load(state.selected)
	state.edit = { label = entry.label or entry.name, summary = entry.summary or "", tags = data and data.tags or nil }
	if not data then
		return
	end

	local record = editable_copy(data)

	if data.blocks then
		record.blocks = {}
		for i = 1, #data.blocks do
			record.blocks[i] = editable_copy(data.blocks[i])
		end
	end
	local spec = BlockLibrary.read_from_of(BlockLibrary.blocks_of(record))
	record.read_from = next(spec) ~= nil and BlockLibrary.record_copy(spec) or nil
	state.edit.record = record

	state.edit.before = data

	state.edit.rows = entry.workspace and EditRows.rows(record) or nil
end

---@param state BlockLibraryState
function EditForm.close(state)
	commit_fields(state)
	state.editing = nil
	state.edit = nil
end

---@param state BlockLibraryState
---@param entry LibraryCatalogueEntry  the entry being edited
---@return boolean? ok  nil: the record never loaded, so nothing was written
---@return string? reason  why the save was refused
function EditForm.write_back(state, entry)
	commit_fields(state)
	local edit = state.edit

	local data = edit.record
	if not data then
		return nil
	end

	local label = TextEdit.clip(trimmed(edit.label), FIELDS[1].max)
	if label == "" then
		label = entry.label or entry.name
	end
	local summary =
		TextEdit.clip(trimmed(TextEdit.clamp_paragraphs(edit.summary, LIMITS.summary_paragraphs)), FIELDS[2].max)
	local tags = edit.tags or {}

	if data.kind == "folder" then
		data.label = label
	else
		data.library_label = label
	end
	data.summary = summary ~= "" and summary or nil
	data.tags = #tags > 0 and tags or nil

	local ok, reason
	if data.kind == "folder" then
		ok, reason = Store.save_library_folder(

			edit.rows and EditRows.with_read_from(data.blocks, data.read_from) or data.blocks,
			entry.name,
			label,
			data.summary,
			data.tags,
			entry.workspace,
			data.mod_version,
			data.variables
		)
	else
		ok, reason = Store.save_library(data, entry.name, label, entry.workspace)
	end
	if not ok then
		mod.dl.log.error("block library: could not save edits to '%s': %s", entry.name, tostring(reason))
		return false, reason
	end

	if data.kind == "folder" and edit.rows then
		data.blocks = EditRows.with_read_from(data.blocks, data.read_from)
	end
	Commands.write_back_library_edit(edit.before, data, entry.name, entry.workspace)
	return true
end

---@param state BlockLibraryState
---@return FormControl[]
function EditForm.ctrls(state)

	if state.edit_ctrls then
		return state.edit_ctrls
	end
	local ctrls = {}
	state.edit_ctrls = ctrls
	for i = 1, #FIELDS do
		local field = FIELDS[i]
		if field.key == "tags" then

			ctrls[i] = TagPicker.control({
				plain = true,
				tags = function()
					return state.edit and state.edit.tags
				end,
				write = function(tags)
					if state.edit then
						state.edit.tags = tags
					end
				end,
				workspace = function()
					local entry = state.selected and BlockLibrary.get(state.selected)
					return entry and entry.workspace
				end,
			})
		else
			ctrls[i] = {
				token = field.token,

				plain = true,
				multiline = field.multiline,
				input_opts = field.multiline
						and { max_length = field.max, max_paragraphs = LIMITS.summary_paragraphs }
					or nil,
				get = function()
					return state.edit and state.edit[field.key] or ""
				end,
				set = function(text)
					if state.edit then
						state.edit[field.key] = text
					end
				end,
			}
		end
	end
	return ctrls
end

---@param state BlockLibraryState
---@return string[]
function EditForm.labels(state)
	local labels = {}
	for i = 1, #FIELDS do
		local field = FIELDS[i]
		local hint = field.multiline and TextInput.count_hint(EditForm.ctrls(state)[i])
			or mod:localize(field.hint_key, field.max)
		labels[i] = mod:localize(field.label_key) .. "  " .. hint
	end
	return labels
end

---@return integer?
function EditForm.focused()
	for i = 1, #FIELDS do
		if TextEdit.is_focused(FIELDS[i].token) then
			return i
		end
	end
	return nil
end

mod.hud_studio_block_library_edit_form = EditForm

return EditForm
