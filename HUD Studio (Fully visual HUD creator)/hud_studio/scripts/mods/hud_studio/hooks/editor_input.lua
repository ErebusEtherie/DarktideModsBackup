

---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_editor_input then
	return mod.hud_studio_editor_input
end

local function editor_owns_hotkeys()
	if not mod:is_enabled() then
		return false
	end
	if mod.hud_studio_editor_active ~= true then
		return false
	end
	local Gameplay = mod.dl.gameplay
	return Gameplay.is_in_gameplay() or Gameplay.is_in_hub()
end

local function editor_capturing_text()
	if not editor_owns_hotkeys() then
		return false
	end
	local tf = mod.hud_studio_text_field
	return tf ~= nil and tf.any_focused()
end

mod:hook(CLASS.UIManager, "_update_view_hotkeys", function(func, self)
	if editor_owns_hotkeys() then
		return
	end
	return func(self)
end)

mod:hook(CLASS.UIManager, "input_service", function(func, self, ...)
	local service, null_service, gamepad_active = func(self, ...)
	if editor_capturing_text() then
		return null_service, null_service, gamepad_active
	end
	return service, null_service, gamepad_active
end)

mod:hook(CLASS.UIManager, "using_input", function(func, self, ...)
	if editor_capturing_text() and not mod.hud_studio_editor_self_query then
		return true
	end
	return func(self, ...)
end)

local dmf = get_mod("DMF")
if dmf then
	mod:hook(dmf, "check_keybinds", function(next)
		if editor_capturing_text() then
			return
		end
		return next()
	end)
end

mod:hook(CLASS.CameraHandler, "update", function(func, self, dt, t, player_orientation, input)
	if input and editor_owns_hotkeys() then
		input = input:null_service()
	end
	return func(self, dt, t, player_orientation, input)
end)

---@class EditorInput
local EditorInput = {}

local OPEN_HOOKS = {
	{ CLASS.UIManager, "_update_view_hotkeys" },
	{ CLASS.CameraHandler, "update" },
}

local FOCUS_HOOKS = {
	{ CLASS.UIManager, "input_service" },
	{ CLASS.UIManager, "using_input" },
}

if dmf then
	FOCUS_HOOKS[#FOCUS_HOOKS + 1] = { dmf, "check_keybinds" }
end

---@param hooks table[]
---@param armed boolean
local function apply(hooks, armed)
	for i = 1, #hooks do
		local obj, method = hooks[i][1], hooks[i][2]
		if armed then
			mod:hook_enable(obj, method)
		else
			mod:hook_disable(obj, method)
		end
	end
end

function EditorInput.sync()
	local open = editor_owns_hotkeys()
	apply(OPEN_HOOKS, open)
	apply(FOCUS_HOOKS, open and editor_capturing_text())
end

EditorInput.sync()

mod.hud_studio_editor_input = EditorInput

return EditorInput
