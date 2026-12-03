---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_profile_form then
	return mod.hud_studio_profile_form
end

local Store = mod:core(mod.hud_studio_store, "document/store")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")

local NAME_TOKEN = "profile_form/name"

local NO_CLASS = ""

---@class ProfileFormActions
---@field save fun(label: string, archetype: string?, copy: boolean): boolean, string?  create or update
---@field duplicate fun()?   edit only: a copy of the profile, switched to
---@field remove fun()?      edit only: hide the profile, back to Default
---@field block_count integer?  edit only: how many blocks Remove takes off the list

---@class ProfileForm
local ProfileForm = {}

---@param archetype string
---@param own_id string?
---@return ProfileEntry?
local function class_owner(archetype, own_id)
	local id = Store.profile_for_archetype(archetype)
	return id and id ~= own_id and Store.profile(id) or nil
end

---@param profile ProfileEntry?
---@param actions ProfileFormActions
---@return ModalSpec
function ProfileForm.modal(profile, actions)
	local own_id = profile and profile.id
	local draft = { label = profile and profile.label or "", archetype = profile and profile.archetype or NO_CLASS, start = "empty" }
	local remove_armed = false

	local function typed_label()
		return TextEdit.trim(TextEdit.is_focused(NAME_TOKEN) and TextEdit.text() or draft.label)
	end
	local function taken_by()
		return draft.archetype ~= NO_CLASS and class_owner(draft.archetype, own_id) or nil
	end

	local rows = {
		Rows.side_labelled(Control.text({
			label = mod:localize("field_label_profile_name"),
			token = NAME_TOKEN,
			plain = true,
			input_opts = { placeholder = mod:localize("profile_form_name_placeholder") },
			get = function()
				return draft.label
			end,
			set = function(text)
				draft.label = TextEdit.trim(text)
			end,
		})),
		Rows.side_labelled(Control.dropdown({
			label = mod:localize("field_label_profile_class"),
			token = "profile_form/class",
			plain = true,
			no_undo = true,

			options = function()
				local out = { { value = NO_CLASS, text = mod:localize("profile_form_no_class") } }
				local classes = Visibility.class_options()
				for i = 1, #classes do
					local owner = class_owner(classes[i].value, own_id)
					out[#out + 1] = {
						value = classes[i].value,
						text = owner and mod:localize("profile_form_class_taken_option", classes[i].text, owner.label) or classes[i].text,
					}
				end
				return out
			end,
			get = function()
				return draft.archetype
			end,
			set = function(value)
				draft.archetype = value
			end,
		})),
		Rows.help(function()
			local owner = taken_by()
			return owner and mod:localize("profile_form_class_taken", owner.label) or mod:localize("profile_form_class_help")
		end),
	}

	if not profile then
		rows[#rows + 1] = Rows.side_labelled(Control.dropdown({
			label = mod:localize("field_label_profile_start"),
			token = "profile_form/start",
			plain = true,
			no_undo = true,
			options = {
				{ value = "empty", text = mod:localize("profile_form_start_empty") },
				{ value = "copy", text = mod:localize("profile_form_start_copy") },
			},
			get = function()
				return draft.start
			end,
			set = function(value)
				draft.start = value
			end,
		}))
	else
		rows[#rows + 1] = Control.rule()
		rows[#rows + 1] = Rows.side_labelled(Control.button({
			label = mod:localize("field_label_profile_duplicate"),
			field = "profile_form/duplicate",
			text = mod:localize("profile_form_duplicate"),
			on_click = actions.duplicate,
		}))

		rows[#rows + 1] = Rows.side_labelled(Control.button({
			label = mod:localize("field_label_profile_remove"),
			field = "profile_form/remove",
			text = function()
				return remove_armed and mod:localize("profile_form_remove_confirm", actions.block_count or 0)
					or mod:localize("profile_form_remove")
			end,
			on_click = function()
				if remove_armed then
					actions.remove()
				else
					remove_armed = true
				end
			end,
		}))
		rows[#rows + 1] = Rows.help(function()
			return mod:localize("profile_form_remove_help")
		end)
	end

	local function can_commit()
		return typed_label() ~= "" and taken_by() == nil
	end

	return {
		rows = rows,
		commit_text = function()
			if typed_label() == "" then
				return mod:localize("profile_form_needs_name")
			end
			return mod:localize(profile and "profile_form_save" or "profile_form_create")
		end,
		can_commit = can_commit,
		on_commit = function()
			local archetype = draft.archetype ~= NO_CLASS and draft.archetype or nil
			local ok, reason = actions.save(typed_label(), archetype, draft.start == "copy")
			if not ok then
				mod:notify(mod:localize("profile_form_failed", tostring(reason)))
			end
			return ok
		end,
		focus = rows[1][1],
	}
end

mod.hud_studio_profile_form = ProfileForm

return ProfileForm
