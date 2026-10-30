---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_workspace_form then
	return mod.hud_studio_workspace_form
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local ModInfo = mod:core(mod.hud_studio_mod_info, "document/mod_info")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")

local ID_TOKEN = "workspace_form/mod_id"
local NAME_TOKEN = "workspace_form/mod_name"
local AUTHOR_TOKEN = "workspace_form/mod_author"

local LIMITS = Schema.LIMITS

local HIGHLIGHT = { 255, 226, 199, 126 }

local SUMMARY_INDENT = "   "

local BUTTON = {
	invalid = "lib_workspace_new_none_button",
	reserved = "lib_workspace_new_none_button",
	taken = "lib_workspace_new_none_button",
	too_long = "lib_workspace_new_too_long_button",
	create = "lib_workspace_new_create_button",
	adopt = "lib_workspace_new_adopt_button",
}

---@class WorkspaceForm
local WorkspaceForm = {}

local trimmed = TextEdit.trim
local side_labelled = Rows.side_labelled
local help_row = Rows.help

---@param text string?
---@return string
function WorkspaceForm.mod_id(text)
	return (trimmed(text):gsub("%s+", "_"))
end

---@param text string
---@return string
local function highlighted(text)
	return mod.dl.str.rich_text(text, { color = HIGHLIGHT })
end

---@param on_done fun(ok: boolean, kind_or_reason: string, id: string)
---@return ModalSpec
function WorkspaceForm.modal(on_done)
	local draft = { id = "", name = "", author = "" }

	---@param token string
	---@param stored string
	---@return string
	local function typed(token, stored)
		return TextEdit.is_focused(token) and TextEdit.text() or stored
	end
	local function typed_id()
		return WorkspaceForm.mod_id(typed(ID_TOKEN, draft.id))
	end

	local seen = { id = nil, kind = "invalid", existing_name = nil }

	local info_json = mod:localize("workspace_form_info_json_description")
	local name_tip = { id = "workspace_form_mod_name_tooltip", description = info_json }
	local author_tip = { id = "workspace_form_author_tooltip", description = info_json }

	local function look()
		local id = typed_id()
		if id ~= seen.id then
			seen.id = id
			seen.kind = BlockLibrary.new_workspace_kind(id)

			local unusable = seen.kind ~= "create" and seen.kind ~= "adopt"
			local why = id == "" and "workspace_form_needs_id" or unusable and "workspace_form_id_help_" .. seen.kind or nil

			if seen.kind == "too_long" then
				why = "workspace_form_id_too_long"
			end
			name_tip.disabled_id, author_tip.disabled_id = why, why
			seen.existing_name = seen.kind == "adopt" and ModInfo.read(id).name or nil
		end
		return seen
	end

	local function export_folder()
		local id = look().id
		return (id ~= "" and id or mod:localize("workspace_form_id_stand_in")) .. "/" .. BlockLibrary.EXPORT_DIR
	end

	local function not_asked()
		return look().kind ~= "create"
	end

	local function no_summary()
		local kind = look().kind
		return not (kind == "create" or kind == "adopt")
	end

	---@return string? loc_key
	local function missing()
		if look().kind ~= "create" then
			return nil
		end
		if trimmed(typed(NAME_TOKEN, draft.name)) == "" then
			return "lib_workspace_new_name_button"
		end
		if trimmed(typed(AUTHOR_TOKEN, draft.author)) == "" then
			return "lib_workspace_new_author_button"
		end
		return nil
	end
	local function can_commit()
		return not no_summary() and missing() == nil
	end

	---@param value fun(found: table): string
	---@return FormControl
	local function summary_row(value)
		return Control.note({
			hidden = function()
				return not can_commit()
			end,
			value = function()
				return value(look())
			end,
		})
	end

	return {
		rows = {
			side_labelled(Control.text({
				label = mod:localize("field_label_mod_id"),
				token = ID_TOKEN,
				plain = true,
				input_opts = { placeholder = mod:localize("workspace_form_id_placeholder") },
				get = function()
					return draft.id
				end,
				set = function(text)
					draft.id = WorkspaceForm.mod_id(text)
				end,
			})),
			help_row(function()
				local kind = look().kind
				if kind == "too_long" then
					return mod:localize("workspace_form_id_help_too_long", LIMITS.mod_id)
				end
				return mod:localize("workspace_form_id_help_" .. kind)
			end),
			side_labelled(Control.text({
				label = mod:localize("field_label_export_folder"),
				token = "workspace_form/export_folder",
				plain = true,
				tooltip = { id = "workspace_form_folder_tooltip" },
				disabled = true,
				get = export_folder,
				set = function() end,
			})),
			help_row(function()
				return mod:localize("workspace_form_folder_help")
			end),
			side_labelled(Control.text({
				label = mod:localize("field_label_readable_name"),
				token = NAME_TOKEN,
				plain = true,
				tooltip = name_tip,
				input_opts = { placeholder = mod:localize("workspace_form_name_placeholder"), max_length = LIMITS.mod_name },
				disabled = not_asked,

				get = function()
					return not_asked() and "" or draft.name
				end,
				set = function(text)
					draft.name = TextEdit.clip(trimmed(text), LIMITS.mod_name)
				end,
			})),
			side_labelled(Control.text({
				label = mod:localize("field_label_mod_author"),
				token = AUTHOR_TOKEN,
				plain = true,
				tooltip = author_tip,
				input_opts = { placeholder = mod:localize("workspace_form_author_placeholder"), max_length = LIMITS.mod_author },
				disabled = not_asked,
				get = function()
					return not_asked() and "" or draft.author
				end,
				set = function(text)
					draft.author = TextEdit.clip(trimmed(text), LIMITS.mod_author)
				end,
			})),

			summary_row(function(found)
				if found.kind == "adopt" then
					return mod:localize("workspace_form_summary_adopt", found.existing_name or found.id)
				end
				local name = trimmed(typed(NAME_TOKEN, draft.name))
				return mod:localize("workspace_form_summary_create", name ~= "" and name or found.id)
			end),
			summary_row(function(found)
				return mod:localize(found.kind == "adopt" and "workspace_form_summary_untouched" or "workspace_form_summary_creates")
			end),
			summary_row(function(found)
				return SUMMARY_INDENT .. highlighted("Darktide/mods/" .. found.id .. "/")
			end),
			summary_row(function()
				return mod:localize("workspace_form_summary_exports")
			end),
			summary_row(function(found)
				return SUMMARY_INDENT .. highlighted("Darktide/mods/" .. found.id .. "/" .. BlockLibrary.EXPORT_DIR .. "/")
			end),
		},
		commit_text = function()
			return mod:localize(missing() or BUTTON[look().kind])
		end,
		can_commit = can_commit,
		on_commit = function()
			local id = typed_id()

			local adopting = seen.id == id and seen.kind == "adopt"
			local details = adopting and { name = "", author = "" } or { name = draft.name, author = draft.author }
			local ok, result = BlockLibrary.new_workspace(id, details)

			seen.id = nil
			on_done(ok, result, id)
			return ok
		end,
	}
end

---@class ManageWorkspaceActions
---@field copy_snippet fun()  put the registration code on the clipboard
---@field copy_nexus fun()    put the Nexus page's install instructions on the clipboard
---@field remove fun()        unlist the workspace and close the dialog
---@field unadopted fun(): integer  blocks the mod registers that the workspace does not hold
---@field bring_in fun()      bring those blocks into the workspace

---@param workspace string  the workspace's id
---@param actions ManageWorkspaceActions
---@return ModalSpec
function WorkspaceForm.manage_modal(workspace, actions)
	local info = ModInfo.read(workspace)
	local info_json = mod:localize("workspace_form_info_json_description")

	---@param label_key string
	---@param value string
	---@param tooltip TooltipSpec?
	---@return FormSplit
	local function locked(label_key, value, tooltip)
		return side_labelled(Control.text({
			label = mod:localize(label_key),
			token = "workspace_form/manage/" .. label_key,
			plain = true,
			tooltip = tooltip,
			disabled = true,
			get = function()
				return value
			end,
			set = function() end,
		}))
	end

	local function nothing_to_bring()
		return actions.unadopted() == 0
	end
	local bring_in = side_labelled(Control.button({
		label = mod:localize("field_label_bring_in"),
		field = "workspace_form/bring_in",
		text = function()
			return mod:localize("workspace_form_bring_in", actions.unadopted())
		end,
		on_click = actions.bring_in,
	}))
	bring_in.hidden = nothing_to_bring
	local bring_in_help = help_row(function()
		return mod:localize("workspace_form_bring_in_help")
	end)
	bring_in_help.hidden = nothing_to_bring

	return {
		rows = {
			locked("field_label_mod_id", workspace),
			locked("field_label_export_folder", workspace .. "/" .. BlockLibrary.EXPORT_DIR, { id = "workspace_form_folder_tooltip" }),
			locked("field_label_readable_name", info.name or "", { id = "workspace_form_mod_name_tooltip", description = info_json }),
			locked("field_label_mod_author", info.author or "", { id = "workspace_form_author_tooltip", description = info_json }),
			Control.rule(),
			side_labelled(Control.button({
				label = mod:localize("field_label_registration_snippet"),
				field = "workspace_form/copy_snippet",
				text = mod:localize("workspace_form_copy_snippet"),
				on_click = actions.copy_snippet,
			})),
			help_row(function()
				return mod:localize("workspace_form_copy_snippet_help", workspace)
			end),
			side_labelled(Control.button({
				label = mod:localize("field_label_nexus_snippet"),
				field = "workspace_form/copy_nexus",
				text = mod:localize("workspace_form_copy_nexus"),
				on_click = actions.copy_nexus,
			})),
			help_row(function()
				return mod:localize("workspace_form_copy_nexus_help")
			end),
			bring_in,
			bring_in_help,
			side_labelled(Control.button({
				label = mod:localize("field_label_remove_workspace"),
				field = "workspace_form/remove",
				text = mod:localize("workspace_form_remove"),
				on_click = actions.remove,
			})),
			help_row(function()
				return mod:localize("workspace_form_remove_help")
			end),
		},
		commit_text = mod:localize("workspace_form_close"),
		on_commit = function() end,
	}
end

mod.hud_studio_workspace_form = WorkspaceForm

return WorkspaceForm
