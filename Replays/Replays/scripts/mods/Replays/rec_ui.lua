local mod = get_mod("Replays")

local UI = {}

UI.hud_hidden = false
UI.hide_group_name = "replays_hide_hud"
UI.leave_text = "loc_leave_mission_display_name"
UI.hotkey_cache = setmetatable({}, { __mode = "k" })

UI.own_profile_views = {
	inventory_background_view = true,
	credits_vendor_background_view = true,
	contracts_background_view = true,
	crafting_view = true,
	cosmetics_vendor_background_view = true,
	store_view = true,
	barber_vendor_background_view = true,
	penance_overview_view = true,
	training_grounds_view = true,
	mission_board_view = true,
	havoc_background_view = true,
	group_finder_view = true,
	social_menu_view = true,
	expedition_view = true,
}

UI.hub_hotkey_views = {
	activate_credits_vendor_background_view = "credits_vendor_background_view",
	activate_contracts_background_view = "contracts_background_view",
	activate_crafting_view = "crafting_view",
	activate_commissary_view = "cosmetics_vendor_background_view",
	activate_store_view = "store_view",
	activate_barber_vendor_background_view = "barber_vendor_background_view",
	activate_penance_overview_view = "penance_overview_view",
	activate_training_grounds_view = "training_grounds_view",
	activate_mission_board_view = "mission_board_view",
	activate_havoc_background_view = "havoc_background_view",
	activate_group_finder_view = "group_finder_view",
	activate_social_view = "social_menu_view",
}

local function PLAY()
	return mod.rec.playback
end

function UI.playing()
	local play = PLAY()

	return play ~= nil and play.state == "playing"
end

function UI.hide_validation()
	return UI.hud_hidden == true and UI.playing()
end

function UI.add_hide_group(visibility_groups)
	for i = 1, #visibility_groups do
		local group = visibility_groups[i]

		if group.name == UI.hide_group_name then
			group.validation_function = UI.hide_validation

			return false
		end
	end

	table.insert(visibility_groups, 1, {
		name = UI.hide_group_name,
		validation_function = UI.hide_validation,
	})

	return true
end

function UI.extend_hud(elements, visibility_groups)
	local groups = {}

	for i = 1, #visibility_groups do
		groups[i] = visibility_groups[i]
	end

	UI.add_hide_group(groups)

	local list = {}

	for i = 1, #elements do
		list[i] = elements[i]
	end

	local menu = mod.rec.menu

	if menu then
		menu.add_element(list, groups)
	end

	return list, groups
end

function UI.toggle_hud()
	if not UI.playing() then
		return false
	end

	local settings = mod.settings

	if settings and settings.toggle_hud == false then
		return false
	end

	UI.hud_hidden = not UI.hud_hidden

	return true
end

function UI.end_replay()
	if Managers.ui:view_active("system_view") then
		Managers.ui:close_view("system_view")
	end

	local play = PLAY()

	if not play then
		return false
	end

	local X = mod.rec.compat

	if X and X.as_game then
		return X.as_game(play.end_replay)
	end

	return play.end_replay()
end

function UI.end_entry()
	return {
		type = "button",
		icon = "content/ui/materials/icons/system/escape/leave_mission",
		dev_text = mod:localize("end_replay"),
		replays_end_replay = true,
		validation_function = function()
			return UI.playing()
		end,
		trigger_function = function()
			UI.end_replay()
		end,
	}
end

function UI.with_end_replay(content)
	local out = {}
	local playing = UI.playing()

	for key, list in pairs(content) do
		if type(list) == "table" and #list > 0 then
			local rebuilt = {}
			local placed = false

			for i = 1, #list do
				local entry = list[i]

				if type(entry) == "table" and entry.replays_end_replay then
					placed = true
					rebuilt[#rebuilt + 1] = entry
				elseif type(entry) == "table" and entry.text == UI.leave_text then
					if not placed then
						placed = true
						rebuilt[#rebuilt + 1] = UI.end_entry()
					end

					if not playing then
						rebuilt[#rebuilt + 1] = entry
					end
				else
					rebuilt[#rebuilt + 1] = entry
				end
			end

			out[key] = rebuilt
		else
			out[key] = list
		end
	end

	return out
end

function UI.replay_hotkeys(base)
	local made = UI.hotkey_cache[base]

	if made then
		return made
	end

	local hotkeys, lookup, disabled = {}, {}, {}

	for k, v in pairs(base.hotkeys or {}) do
		hotkeys[k] = v
	end

	for k, v in pairs(base.lookup or {}) do
		lookup[k] = v
	end

	for k, v in pairs(base.hotkeys_disabled_on_gamepad or {}) do
		disabled[k] = v
	end

	if not hotkeys.hotkey_inventory then
		hotkeys.hotkey_inventory = "inventory_background_view"
		lookup.inventory_background_view = "hotkey_inventory"
		disabled.hotkey_inventory = true
	end

	made = {
		hotkeys = hotkeys,
		lookup = lookup,
		hotkeys_disabled_on_gamepad = disabled,
	}

	UI.hotkey_cache[base] = made

	return made
end

function UI.open_hub_view(view_name, close_with_hotkey)
	local ui_manager = Managers.ui

	if not ui_manager then
		return false
	end

	if ui_manager:chat_using_input() then
		return false
	end

	if ui_manager:view_active(view_name) then
		if close_with_hotkey then
			ui_manager:close_all_views()
		end

		return false
	end

	ui_manager:open_view(view_name, nil, nil, nil, nil, {
		hub_interaction = true,
	})

	return true
end

function UI.install_hub_hotkeys()
	if UI.hub_hotkeys_installed then
		return true
	end

	local other = get_mod("hub_hotkey_menus")

	if not other then
		return false
	end

	UI.hub_hotkeys_installed = true

	for function_name, view_name in pairs(UI.hub_hotkey_views) do
		if type(rawget(other, function_name)) == "function" then
			mod:hook(other, function_name, function(func, self, ...)
				if UI.playing() then
					local close = other:get("close_menu_with_hotkey") ~= false

					UI.open_hub_view(view_name, close)

					return
				end

				return func(self, ...)
			end)
		end
	end

	return true
end

function UI.own_profile_wanted()
	if not UI.playing() then
		return false
	end

	local ui_manager = Managers.ui

	if not ui_manager then
		return false
	end

	local views = ui_manager:active_views()

	for i = 1, #views do
		if UI.own_profile_views[views[i]] then
			return true
		end
	end

	return false
end

function UI.own_body_seen_from_outside(play)
	if play.pov_mode == "free" then
		return true
	end

	local unit = play.local_unit
	local fp = unit and ScriptUnit.has_extension(unit, "first_person_system")

	if not fp or not fp.is_in_first_person_mode then
		return false
	end

	return fp:is_in_first_person_mode() == false
end

function UI.own_nameplate_wanted(my_player)
	local play = PLAY()

	if not play or play.state ~= "playing" then
		return nil
	end

	local player = play.viewer_player

	if not player or player ~= my_player then
		return nil
	end

	local unit = play.local_unit
	local alive = rawget(_G, "ALIVE")

	if not unit or not alive or not alive[unit] then
		return nil
	end

	if not UI.own_body_seen_from_outside(play) then
		return nil
	end

	return unit, player
end

function UI.sync_own_nameplate(element)
	local parent = rawget(element, "_parent")
	local my_player = parent and parent:player()
	local unit, player = UI.own_nameplate_wanted(my_player)
	local own = rawget(element, "_replays_own_plate")

	if own and own.unit ~= unit then
		if own.id then
			Managers.event:trigger("remove_world_marker", own.id)
		end

		own.removed = true
		own = nil

		rawset(element, "_replays_own_plate", nil)
	end

	if unit and not own then
		own = { unit = unit }

		rawset(element, "_replays_own_plate", own)

		Managers.event:trigger("add_world_marker_unit", "nameplate_party", unit, function(id)
			if own.removed then
				Managers.event:trigger("remove_world_marker", id)
			else
				own.id = id
			end
		end, player)
	end

	return unit ~= nil
end

function UI.tick(dt)
	local play = PLAY()

	if not play then
		return
	end

	if not UI.playing() then
		UI.hud_hidden = false

		return
	end

	if play.show_own_profile then
		play.show_own_profile(UI.own_profile_wanted())
	end
end

function UI.install()
	if UI.installed then
		return
	end

	UI.installed = true

	mod:hook(CLASS.UIHud, "init", function(func, self, elements, visibility_groups, ...)
		if type(elements) == "table" and type(visibility_groups) == "table" then
			local list, groups = UI.extend_hud(elements, visibility_groups)

			return func(self, list, groups, ...)
		end

		return func(self, elements, visibility_groups, ...)
	end)

	mod:hook(CLASS.SystemView, "_setup_content_widgets", function(func, self, content, scenegraph_id, callback_name, ...)
		if type(content) == "table" then
			return func(self, UI.with_end_replay(content), scenegraph_id, callback_name, ...)
		end

		return func(self, content, scenegraph_id, callback_name, ...)
	end)

	mod:hook(CLASS.StateMainMenu, "update", function(func, self, main_dt, main_t, ...)
		local play = PLAY()

		if play and play.main_menu_transition then
			local next_state, next_context = play.main_menu_transition(self)

			if next_state then
				return next_state, next_context
			end
		end

		return func(self, main_dt, main_t, ...)
	end)

	PLAY().replay_hook(CLASS.HudElementNameplates, "_nameplate_extension_scan", function(func, self, ...)
		func(self, ...)
		UI.sync_own_nameplate(self)
	end)

	PLAY().replay_hook(CLASS.UIManager, "handle_view_hotkeys", function(func, self, hotkey_settings, ...)
		if type(hotkey_settings) == "table" and UI.playing() then
			return func(self, UI.replay_hotkeys(hotkey_settings), ...)
		end

		return func(self, hotkey_settings, ...)
	end)
end

return UI
