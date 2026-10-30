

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
	local tf = mod.hud_studio_text_edit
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

mod:hook(
	"HudElementSmartTagging",
	"_handle_com_wheel",
	function(func, self, t, ui_renderer, render_settings, input_service)
		if input_service and editor_owns_hotkeys() then
			input_service = input_service:null_service()
		end
		return func(self, t, ui_renderer, render_settings, input_service)
	end
)

local function input_in_use()
	return true
end

mod:hook("HudElementTacticalOverlay", "update", function(func, self, ...)
	if not editor_owns_hotkeys() then
		return func(self, ...)
	end
	local ui = Managers.ui
	ui.using_input = input_in_use
	local ok, err = pcall(func, self, ...)
	ui.using_input = nil
	if not ok then
		error(err, 0)
	end
end)

local dmf = get_mod("DMF")
local InputUtils = require("scripts/managers/input/input_utils")
local MODIFIERS = { "ctrl", "shift", "alt" }
local MODIFIER_SIDES = { "keyboard_left ", "keyboard_right " }

---@param global_name string
---@return table? device, number? index
local function key_device(global_name)
	local device_type = InputUtils.key_device_type(global_name)
	local device = device_type and Managers.input:_find_active_device(device_type)
	local index = device and device:button_index(global_name)
	if index then
		return device, index
	end
end

---@return boolean
local function editor_toggle_pressed()
	local keys = dmf.local_keys_to_keywatch_result(mod:get("editor_toggle"))
	if not (keys and keys.main) then
		return false
	end
	local device, index = key_device(keys.main)
	if not (device and device:raw_device().pressed(index)) then
		return false
	end
	local bound_keys = keys.main
	for i = 1, #keys.enablers do
		local enabler = keys.enablers[i]
		local enabler_device, enabler_index = key_device(enabler)
		if not (enabler_device and enabler_device:held(enabler_index)) then
			return false
		end
		bound_keys = bound_keys .. enabler
	end

	for i = 1, #MODIFIERS do
		local modifier = MODIFIERS[i]
		if not string.find(bound_keys, modifier, 1, true) then
			for _, side in ipairs(MODIFIER_SIDES) do
				local modifier_device, modifier_index = key_device(side .. modifier)
				if modifier_device and modifier_device:held(modifier_index) then
					return false
				end
			end
		end
	end
	return true
end

if dmf then
	mod:hook(dmf, "check_keybinds", function(next)
		if not editor_owns_hotkeys() then
			return next()
		end
		if not editor_capturing_text() and editor_toggle_pressed() then
			mod:toggle_editor(true)
		end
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
	OPEN_HOOKS[#OPEN_HOOKS + 1] = { dmf, "check_keybinds" }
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
