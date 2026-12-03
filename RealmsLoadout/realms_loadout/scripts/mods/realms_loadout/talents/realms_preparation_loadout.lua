-- Preparation rows represent committed state. A saved selection is not shown
-- as active until the host-authoritative BD transaction has reached the native
-- profile synchronizer and remained stable.
local mod = get_mod("realms_loadout")
if mod._realms_preparation_loadout then return mod._realms_preparation_loadout end

local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local state = { installed = false }

local function local_player()
	return Managers.player and Managers.player:local_player_safe(1)
end

local preparation, dispatching

local function finish_action(ok, ...)
	dispatching = false
	if not ok then error((...), 0) end
	return ...
end

local function dispatch_action(handler, ...)
	if dispatching or not preparation or not mod:is_enabled() or not preparation.is_waiting() then
		return handler(...)
	end
	-- A single click can dispatch through both a grid and its owning view.
	preparation.notify_loadout_changed()
	dispatching = true
	return finish_action(pcall(handler, ...))
end

local actions = {
	select_page = true, _request_close = true, _preview_element = true,
	_select_individual_widget_index = true, _switch_to_rank_tab = true,
	cb_switch_tab = true, cb_preview_voice = true, cb_activate_weapon_info = true,
	cb_on_toggle_item_compare = true, _on_entry_pressed_cb = true,
	cb_add_new_profile_preset = true, on_profile_preset_index_change = true,
	on_profile_preset_index_customize = true, _remove_profile_preset = true,
}

local function bind_actions(instance)
	instance._rl_preparation_actions = true
	local class = getmetatable(instance)
	for name, handler in pairs(class) do
		if type(handler) == "function" and (actions[name] or name:match("_pressed$")
			or name:match("^_?cb_.*_toggled$") or name:match("^cb_on_forge_")
			or name:match("^cb_on_profile_preset_") and not name:match("_changed$")) then
			instance[name] = function(...)
				return dispatch_action(class[name], ...)
			end
		end
	end
end

mod:hook_safe("BaseView", "init", function(view, _, settings)
	if settings.path and settings.path:match("^realms_loadout/") then bind_actions(view) end
end)

mod:hook_safe("ViewElementBase", "init", function(element, parent)
	if parent and parent._rl_preparation_actions then bind_actions(element) end
end)

-- The native popup dispatches both the confirm button and the back hotkey here.
mod:hook("ConstantElementPopupHandler", "_cb_on_button_pressed", function(func, popup, ...)
	local ui = Managers.ui
	local top = ui:active_top_view()
	local view = top and ui:view_instance(top)
	if view and view._rl_preparation_actions then return dispatch_action(func, popup, ...) end
	return func(popup, ...)
end)

local function install()
	if state.installed then
		return true
	end

	local realms = get_mod("Realms")
	if not realms or not realms._preparation or not realms._preparation.player_loadout then return false end
	preparation = realms._preparation
	mod:hook(preparation, "player_loadout", function(func, profile, player)
		if profile and player == local_player() and mod.realms_loadout_committed_profile then
			local committed = mod.realms_loadout_committed_profile()
			if committed and committed.character_id == profile.character_id and committed.loadout then
				profile = table.shallow_copy(profile)
				profile.loadout = committed.loadout
				local loadout = func(profile, player)
				state.cache_weapons = loadout.weapons
				return loadout
			end
		end
		return func(profile, player)
	end)

	state.installed = true

	return true
end

mod:command("realms_prep_display", "Realms preparation loadout display status", function ()
	local player = local_player()
	local profile = player and player:profile()
	local saved = profile and Storage.get_active_loadout(profile)

	mod:echo("Realms preparation loadout display")
	mod:echo("  installed=" .. tostring(state.installed) .. " cached=" .. tostring(state.cache_weapons ~= nil))
	mod:echo("  active_loadout=" .. tostring(saved and saved.id) .. " character=" .. tostring(profile and profile.character_id))

	local weapons = state.cache_weapons

	if weapons then
		mod:echo("  primary=" .. tostring(weapons[1] and weapons[1].item and weapons[1].item.name))
		mod:echo("  secondary=" .. tostring(weapons[2] and weapons[2].item and weapons[2].item.name))
	end
end)

install()

mod._realms_preparation_loadout = {
	install = install,
	state = state,
}

return mod._realms_preparation_loadout
