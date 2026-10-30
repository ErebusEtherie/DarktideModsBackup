---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_folder_form then
	return mod.hud_studio_folder_form
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local BlockSaveForm = mod:core(mod.hud_studio_block_save_form, "hud/editor/forms/block_save_form")
local ToolbarConstants = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")
local VariablesForm = mod:core(mod.hud_studio_variables_form, "hud/editor/forms/variables_form")

---@class FolderForm
local FolderForm = {}

---@param ref table { name: string }  the editor's live handle on which folder is selected
local function name_row(ref)
	return Control.text({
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
				mod.dl.log.error("failed to rename group: %s", tostring(reason))
				return
			end

			ref.name = v
		end,
	})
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
		local record = Session.folder_record(library_save.folder)

		return record and record.save_name or Schema.slugify(library_save.folder or "")
	end,
	workspace = function()
		return BlockLibrary.workspace_of(Session.folder_record(library_save.folder))
	end,
}

---@return string? folder, string name
function FolderForm.pending_library_save()
	return library_save.folder, Rows.library_save_name(LIBRARY_SAVE)
end

---@param record FolderData  the group's own record
---@return FormControl[]
function FolderForm.toolbar_actions(record)
	return {
		Control.button({
			id = "property_save_group",
			action = "quick_save_folder",
			w = ToolbarConstants.ICON_BUTTON_W,
			tooltip = { id = "panel_group_save_library_tooltip" },
			button_opts = { icon = EditorIcons.draw_save_icon },
		}),

		Control.button({
			id = "property_show_group_in_library",
			action = "show_in_library",
			w = ToolbarConstants.ICON_BUTTON_W,
			tooltip = { id = "panel_group_show_in_library_tooltip" },
			disabled = function()
				return BlockSaveForm.saved_entry_id(record) == nil
			end,
			button_opts = { icon = EditorIcons.draw_library_icon },
		}),
	}
end

---@param name string
---@return FolderData?
function FolderForm.savable_record(name)
	if Session.is_trash_folder(name) or Session.is_mod_group(name) then
		return nil
	end
	return Session.folder_record(name)
end

---@param ref table { name: string }
---@return FormSection[]
function FolderForm.build(ref)
	local is_trash = Session.is_trash_folder(ref.name)

	if library_save.folder ~= ref.name then
		library_save.folder, library_save.name = ref.name, nil
	end

	local record = FolderForm.savable_record(ref.name)
	if not record then
		local rows
		if is_trash then

			rows = { name_note_row() }
		elseif Session.is_mod_group(ref.name) then

			rows = { Rows.note(function()
				return mod:localize("f_form_mod_group_note")
			end) }
			local shipped = Session.folder_record(ref.name)
			local user_rows = shipped and VariablesForm.user_rows(shipped) or {}
			for i = 1, #user_rows do
				rows[#rows + 1] = user_rows[i]
			end
		else

			rows = { name_row(ref) }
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

	return {
		tabs = {
			group = "folder",
			default = "details",
			Rows.tab_button("folder", "properties", " " .. mod:localize("form_tab_properties")),
			Rows.tab_button("folder", "details", mod:localize("form_tab_details")),
		},
		{
			key = "folder_properties",
			tab = "properties",
			flat = true,
			pad_top = 16,

			rows = VariablesForm.rows(record, ref.name),
		},
		{
			key = "folder",
			tab = "details",
			flat = true,
			pad_top = 16,
			rows = BlockSaveForm.group_save_rows(record, name_row(ref), LIBRARY_SAVE),
		},
	}
end

mod.hud_studio_folder_form = FolderForm

return FolderForm
