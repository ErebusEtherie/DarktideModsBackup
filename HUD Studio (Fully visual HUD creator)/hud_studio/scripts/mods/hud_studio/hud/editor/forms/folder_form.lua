---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_folder_form then
	return mod.hud_studio_folder_form
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")

---@class FolderForm
local FolderForm = {}

---@param ref table { name: string }  the editor's live handle on which folder is selected
local function name_row(ref)
	return {
		kind = "text",
		label = mod:localize("field_label_name"),
		token = "folder/name",
		get = function()
			return ref.name or ""
		end,
		set = function(v)
			if v == "" or v == ref.name then
				return
			end
			local ok, reason = Session.folder_rename(ref.name, v)
			if not ok then
				mod.dl.log.error("failed to rename folder: %s", tostring(reason))
				return
			end

			ref.name = v
		end,
	}
end

local function name_note_row()
	return Rows.note(function()
		return mod:localize("f_form_trash_note", Session.trash_count())
	end)
end

local library_save = { folder = nil, name = nil }

---@type LibrarySaveHandle
local LIBRARY_SAVE = {
	state = library_save,
	field = "save_folder_to_library",
	token = "folder/library_name",

	action = "save_folder_to_library_form",
	label_key = "lib_save_form_save_folder",
	name_from = function()
		return library_save.folder
	end,
}

---@return string? folder, string name
function FolderForm.pending_library_save()
	return library_save.folder, Rows.library_save_name(LIBRARY_SAVE)
end

---@param ref table { name: string }
---@return FormSection[]
function FolderForm.build(ref)
	local is_trash = Session.is_trash_folder(ref.name)

	if library_save.folder ~= ref.name then
		library_save.folder, library_save.name = ref.name, nil
	end

	local rows = { (not is_trash) and name_row(ref) or name_note_row() }

	if not is_trash then
		rows[#rows + 1] = Rows.library_save_group(LIBRARY_SAVE)
	end

	return {
		{
			key = "folder",
			title = is_trash and mod:localize("f_form_trash_title") or mod:localize("f_form_title"),
			flat = true,
			rows = rows,
		},
	}
end

mod.hud_studio_folder_form = FolderForm

return FolderForm
