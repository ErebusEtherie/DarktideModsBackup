-- Better Buff Management editor: view registration and open/close. The view itself edits the
-- bars / bar_configs settings and the catalog's buffs_data (see bbm_editor_view.lua).
local mod = get_mod("better_buff_management")

local Editor = {}

local VIEW_PATH = "better_buff_management/scripts/mods/better_buff_management/editor/bbm_editor_view"
local VIEW_NAME = "bbm_editor"

-- Buff icon materials. The HUD already holds this package in mission, so our reference is only a
-- refcount bump; taken once and kept until mod unload (Editor.release) so icons can't unload under an open view.
local ICON_PACKAGE = "packages/ui/hud/player_buffs/player_buffs"
local _icon_package_id = nil

Editor.register = function()
	local ok, err = pcall(function()
		mod:add_require_path(VIEW_PATH)
		mod:add_require_path(VIEW_PATH .. "_definitions")
		mod:register_view({
			view_name = VIEW_NAME,
			view_settings = {
				init_view_function = function() return true end,
				class = "BBMEditorView",
				path = VIEW_PATH,
				package = "packages/ui/views/options_view/options_view",
				display_name = "bbm_title",
				disable_game_world = false,
				game_world_blur = 1.1,
				load_always = true,
				load_in_hub = true,
				state_bound = true,
				wwise_states = { options = "ingame_menu" },
				enter_sound_events = { "wwise/events/ui/play_ui_enter_short" },
				exit_sound_events = { "wwise/events/ui/play_ui_back_short" },
			},
			view_transitions = {},
			view_options = { close_all = false, close_previous = false },
		})
		mod:io_dofile(VIEW_PATH)
	end)
	if not ok then
		mod:error("editor view registration failed: %s", tostring(err))
	end
end

Editor.is_open = function()
	local ui = Managers and Managers.ui
	return ui ~= nil and ui:view_active(VIEW_NAME)
end

-- True while one of the open editor's text fields has focus. DMF fires non-global keybinds even
-- then (keybindings.lua is_dmf_input_service_active() is a stub returning true), so the toggle
-- keybind checks this to not close the view on a typed key.
Editor.is_writing = function()
	local view = mod._bbm_view
	return view ~= nil and view._writing_input ~= nil and view:_writing_input() ~= nil
end

Editor.toggle = function()
	local ui = Managers and Managers.ui
	if not ui then
		return
	end
	if ui:view_active(VIEW_NAME) then
		pcall(ui.close_view, ui, VIEW_NAME)
		return
	end

	local packages = Managers.package
	if packages and not _icon_package_id then
		_icon_package_id = packages:load(ICON_PACKAGE, "better_buff_management", nil, true)
	end
	-- ponytail: no auto-open on load completion; only reachable when no buff HUD holds the package.
	if packages and not packages:has_loaded(ICON_PACKAGE) then
		mod:notify(mod:localize("bbm_loading"))
		return
	end

	local ok, err = pcall(function()
		ui:open_view(VIEW_NAME, nil, nil, nil, nil, { mod = mod })
	end)
	if not ok then
		mod:error("editor open failed: %s", tostring(err))
	end
end

-- Drop our icon package reference (mod unload / reload).
Editor.release = function()
	local packages = Managers and Managers.package
	if _icon_package_id and packages then
		pcall(packages.release, packages, _icon_package_id)
	end
	_icon_package_id = nil
end

Editor.close_all = function()
	local ui = Managers and Managers.ui
	if not ui then
		return
	end
	pcall(function()
		if ui:view_active(VIEW_NAME) then
			ui:close_view(VIEW_NAME)
		end
	end)
end

return Editor
