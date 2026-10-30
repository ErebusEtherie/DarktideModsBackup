---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_registration then
	return mod.hud_studio_registration
end

local CanvasConstants = mod:core(mod.hud_studio_canvas_constants, "hud/canvas/constants")
local EditorConstants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local EditorInput = mod:core(mod.hud_studio_editor_input, "hooks/editor_input")

local compatibility_patches = {
	curve_your_hud = {
		patch = function()
			local external_mod = get_mod("curve_your_hud")
			if external_mod and external_mod.enable and external_mod.disable then
				if mod.hud_studio_editor_active then
					external_mod.disable()
				else
					external_mod.enable()
				end
			end
		end,
	},
}

mod:register_hud_element({
	class_name = CanvasConstants.CLASS_NAME,
	filename = "hud_studio/scripts/mods/hud_studio/hud/canvas/HudCanvas",
	use_hud_scale = false,
	visibility_groups = CanvasConstants.VISIBILITY_GROUPS,
})

mod:register_hud_element({
	class_name = EditorConstants.CLASS_NAME,
	filename = "hud_studio/scripts/mods/hud_studio/hud/editor/HudEditor",
	use_hud_scale = false,
	visibility_groups = EditorConstants.VISIBILITY_GROUPS,
})

---@param is_pressed boolean
function mod.toggle_editor(self, is_pressed, from_news)
	local chat_is_open = Managers.ui and Managers.ui.chat_using_input and Managers.ui:chat_using_input()

	if chat_is_open then

		mod.hud_studio_editor_active = false
		EditorInput.sync()
	end

	if
		is_pressed == false
		or chat_is_open
		or (not from_news and Managers.ui and Managers.ui.has_active_view and Managers.ui:has_active_view())
	then
		return
	end

	local Gameplay = mod.dl.gameplay
	if not (Gameplay.is_in_gameplay() or Gameplay.is_in_hub()) then
		return
	end

	if not mod.hud_studio_editor_active and mod:core(mod.hud_studio_news, "hud/news/news").maybe_intercept_editor() then
		return
	end

	mod.hud_studio_editor_active = not mod.hud_studio_editor_active

	EditorInput.sync()
	for key, value in pairs(compatibility_patches) do
		value.patch()
	end

	if mod.hud_studio_editor_active and mod.hud_studio_simple_assets then
		mod.hud_studio_simple_assets.refresh()
	end

	if mod.hud_studio_editor_active and mod.hud_studio_simple_audio then
		mod.hud_studio_simple_audio.refresh()
	end

end

if mod:get("debug_auto_open_editor") then
	mod:toggle_editor(true, false)
end

---@class HudRegistration
local Registration = {}

mod.hud_studio_registration = Registration

return Registration
