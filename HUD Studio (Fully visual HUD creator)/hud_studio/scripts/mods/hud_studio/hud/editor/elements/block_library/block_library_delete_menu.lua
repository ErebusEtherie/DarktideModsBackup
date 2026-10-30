---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_delete_menu then
	return mod.hud_studio_block_library_delete_menu
end

local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")

---@class BlockLibraryDeleteMenu
local DeleteMenu = {}

local OPTIONS = {
	{ text = mod:localize("lib_confirm_delete"), value = "delete" },
}

---@param state BlockLibraryState
function DeleteMenu.reset(state)
	if state.delete_ctrl and Popups.dropdown_open(state.delete_ctrl) then
		Popups.toggle_dropdown(state.delete_ctrl)
	end
end

---@param state BlockLibraryState
---@param on_delete fun()
---@return FormControl ctrl
function DeleteMenu.ctrl(state, on_delete)
	if not state.delete_ctrl then
		state.delete_ctrl = Control.dropdown({

			plain = true,
			options = OPTIONS,
			get = function()
				return nil
			end,

			keep_open = true,
			set = function()
				DeleteMenu.reset(state)
				on_delete()
			end,
		})
	end
	return state.delete_ctrl
end

mod.hud_studio_block_library_delete_menu = DeleteMenu

return DeleteMenu
