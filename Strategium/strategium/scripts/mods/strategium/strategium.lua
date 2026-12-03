local mod = get_mod("strategium")

--[[
	Strategium: the whole Mourningstar from the character select screen.

	  strategium_rooms     the deck plan: twelve rooms, one game screen each
	  strategium_services  opening services the hub's way, unlock rules,
	                       preloading, icons, the Havoc fix for the menu
	  strategium_flow      Quickplay, the Psykhanium and coming back to the menu
	  strategium_board     what is on the mission board: Maelstrom and event
	                       missions you can start, when new missions go up
	  strategium_hints     one-line live status per room, the live event
	  strategium_theme     themes: the whole character select screen
	                       recoloured, a preset of modules, each settable
	  strategium_look      the accent and scan line the Strategium paints with
	  strategium_backdrop  the scene behind the operative, its light and
	                       atmosphere, and how the operative is framed
	  strategium_deck      the widgets and the controller that drives them
	  strategium_panel     the panel on the character select screen
	  strategium_layouts   its other layouts: ledger, dock, header, one panel
	  strategium_people    the people panel on the left: its tabs, the
	                       operatives as tiles, a list or portraits, the
	                       strike team
	  strategium_chat      the game's chat, in the Strike Team tab
	  strategium_editor    Customise ([V]): the theme editor on the screen
	  strategium_view/     the full-screen Strategium (Tab, or the keybind)
--]]

local VERSION = "1.4.1"

mod.version = VERSION

local MOD_DIR = "strategium/scripts/mods/strategium/"
local VIEW_NAME = "strategium_view"
local VIEW_PATH = MOD_DIR .. "strategium_view/strategium_view"

-- Defaults for every option in strategium_data.lua (the harness checks they agree).
local DEFAULTS = {
	show_panel = true,
	team_chat = true,
	live_status = true,
	living_deck = true,
	layout = "deck",
	operative_list = "auto",
	theme = "mourningstar",
	theme_interface = "theme",
	theme_tiles = "theme",
	theme_highlight = "theme",
	theme_text = "theme",
	theme_panels = "theme",
	theme_metal = "theme",
	theme_frames = "theme",
	theme_corners = "theme",
	theme_lettering = "theme",
	theme_backdrop = "theme",
	theme_particles = "theme",
	scan_line = "theme",
	scene = "theme",
	operative_across = "layout",
	operative_distance = "game",
	operative_facing = "game",
	spread = 100,
	height = 0,
	remember_room = true,
	return_to_select = true,
	return_with_team = true,
	first_visit_videos = false,
	debug_log = false,
}

-- Stores the defaults for whatever isn't set yet. Coming back to character
-- select with a strike team became the default in 1.4.0 (as Psych Ward
-- did), but everyone from before has the old default stored, so it's
-- switched on once for them; after that the option is theirs again. The
-- scene following the theme likewise: the old default (the Mourningstar)
-- is stored for everyone from before, so it becomes the theme's once (the
-- Mourningstar's theme has the Mourningstar); a room picked stays.
local function settle_settings(m)
	for id, value in pairs(DEFAULTS) do
		if m:get(id) == nil then
			m:set(id, value)
		end
	end

	if not m:get("team_return_switched_on") then
		m:set("return_with_team", true)
		m:set("team_return_switched_on", true)
	end

	if not m:get("scene_follows_theme_switched_on") then
		if m:get("scene") == "ship" then
			m:set("scene", "theme")
		end

		m:set("scene_follows_theme_switched_on", true)
	end

	-- (Heretic is the Underhive since 1.4.0: the same look, the Hive Scum's den)
	if m:get("theme") == "heretic" then
		m:set("theme", "underhive")
	end
end

mod._strategium_internals = {
	VERSION = VERSION,
	DEFAULTS = DEFAULTS,
	VIEW_NAME = VIEW_NAME,
	settle_settings = settle_settings,
}

settle_settings(mod)

local Rooms = mod:io_dofile(MOD_DIR .. "strategium_rooms")
local Flow = mod:io_dofile(MOD_DIR .. "strategium_flow")
local Services = mod:io_dofile(MOD_DIR .. "strategium_services")
local Board = mod:io_dofile(MOD_DIR .. "strategium_board")
local Theme = mod:io_dofile(MOD_DIR .. "strategium_theme")
local Look = mod:io_dofile(MOD_DIR .. "strategium_look")
local Backdrop = mod:io_dofile(MOD_DIR .. "strategium_backdrop")
local Hints = mod:io_dofile(MOD_DIR .. "strategium_hints")
local Deck = mod:io_dofile(MOD_DIR .. "strategium_deck")
local Panel = mod:io_dofile(MOD_DIR .. "strategium_panel")
local Layouts = mod:io_dofile(MOD_DIR .. "strategium_layouts")
local People = mod:io_dofile(MOD_DIR .. "strategium_people")
local Chat = mod:io_dofile(MOD_DIR .. "strategium_chat")
local Poses = mod:io_dofile(MOD_DIR .. "strategium_poses")
local Editor = mod:io_dofile(MOD_DIR .. "strategium_editor")

local modules = {
	rooms = Rooms,
	flow = Flow,
	services = Services,
	board = Board,
	theme = Theme,
	look = Look,
	backdrop = Backdrop,
	hints = Hints,
	deck = Deck,
	panel = Panel,
	layouts = Layouts,
	people = People,
	chat = Chat,
	poses = Poses,
	editor = Editor,
}

mod.strategium_modules = modules

Services.set_deps(modules)
Board.set_deps(modules)
Look.set_deps(modules)
Backdrop.set_deps(modules)
Hints.set_deps(modules)
Deck.set_deps(modules)
Panel.set_deps(modules)
Layouts.set_deps(modules)
People.set_deps(modules)
Editor.set_deps(modules)

-- Input legend labels are localized by the game, so they live in the global table.
mod:add_global_localize_strings({
	loc_strategium_full_view = {
		en = "Strategium",
	},
	loc_strategium_close = {
		en = "Close",
	},
	loc_strategium_open_room = {
		en = "Open",
	},
	loc_strategium_operative = {
		en = "Next operative",
	},
	loc_strategium_pad_deck = {
		en = "Deck plan",
	},
	loc_strategium_pad_back = {
		en = "Operatives",
	},
	loc_strategium_customise = {
		en = "Customise",
	},
	loc_strategium_editor_done = {
		en = "Done",
	},
	loc_strategium_editor_reset = {
		en = "Reset to theme",
	},
	loc_strategium_editor_tab = {
		en = "Next tab",
	},
	loc_strategium_people_tab = {
		en = "Next tab",
	},
	loc_strategium_chat = {
		en = "Chat",
	},
})

Flow.install()
Services.install()
Hints.install()
Panel.install()
Backdrop.install()
Chat.install()
Poses.install()

-- The room icons take a while to stream in: start now, long before character
-- select is on screen.
Services.load_icons()

-- ------------------------------------------------------------------ full view

mod:add_require_path(VIEW_PATH)

local view_registered = false

if type(mod.register_view) == "function" then
	local ok, err = pcall(function ()
		mod:register_view({
			view_name = VIEW_NAME,
			view_settings = {
				init_view_function = function (ingame_ui_context)
					return true
				end,
				class = "StrategiumView",
				disable_game_world = false,
				game_world_blur = 1.1,
				load_always = true,
				load_in_hub = true,
				package = "packages/ui/views/options_view/options_view",
				path = VIEW_PATH,
				state_bound = true,
				use_transition_ui = false,
				enter_sound_events = {
					"wwise/events/ui/play_ui_enter_short",
				},
				exit_sound_events = {
					"wwise/events/ui/play_ui_back_short",
				},
			},
			view_transitions = {},
			view_options = {
				close_all = false,
				close_previous = false,
			},
		})
	end)

	view_registered = ok

	if not ok then
		mod:error("could not register the Strategium view: %s", tostring(err))
	end
end

local function in_hub()
	local game_mode = Managers.state and Managers.state.game_mode

	if not game_mode then
		return false
	end

	-- boot-safe: game_mode checked just above
	local ok, name = pcall(game_mode.game_mode_name, game_mode)

	return ok and name == "hub"
end

-- Keybind and Tab target. Opens on the character select screen (with nothing
-- else open on top of it) or in the Mourningstar (with no menu open).
mod.strategium_toggle_full_view = function ()
	local ui = Managers.ui

	if not ui or not view_registered or not mod:is_enabled() then
		return
	end

	if ui:view_active(VIEW_NAME) then
		if not ui:is_view_closing(VIEW_NAME) then
			ui:close_view(VIEW_NAME)
		end

		return
	end

	if ui:chat_using_input() then
		return
	end

	local top = ui:active_top_view()

	if Flow.on_main_menu() then
		if top ~= "main_menu_view" then
			return
		end
	elseif not in_hub() or top ~= nil then
		return
	end

	ui:open_view(VIEW_NAME, nil, false, false, nil, {}, {
		use_transition_ui = false,
	})
end

-- ------------------------------------------------------------------ commands

mod:command("strategium", mod:localize("mod_name"), function ()
	mod.strategium_toggle_full_view()
end)

mod.on_setting_changed = function (setting_id)
	if setting_id == "live_status" then
		Hints.invalidate()
	end

	-- the theme re-reads itself on the next frame
	Theme.mark_dirty()
end

-- Switched off: character select gets the game's own colours back at once
-- (the hooks that keep it themed stop with the mod).
local function restore_screen()
	local ui = Managers.ui
	local view = ui and ui:view_instance("main_menu_view")

	if not view then
		return
	end

	for _, widget in pairs(view._widgets_by_name or {}) do
		Theme.release(widget)
	end

	-- the screen's corners back to the ship's brass
	if view._widgets_by_name and view._widgets_by_name.metal_corners then
		Theme.dress_corners(view._widgets_by_name.metal_corners)
	end

	for _, widget in ipairs(view._character_list_widgets or {}) do
		Theme.release(widget)
	end

	for _, element in pairs(view._elements or {}) do
		if type(element) == "table" then
			for _, widget in pairs(element._widgets_by_name or {}) do
				Theme.release(widget)
			end

			for _, entry in ipairs(element._entries or {}) do
				if type(entry) == "table" then
					Theme.release(entry.widget)
				end
			end
		end
	end
end

mod.on_disabled = function ()
	Theme.enabled = false

	pcall(restore_screen)

	-- the chat back where the game keeps it (the hooks that place it stop)
	pcall(Chat.hand_back)

	-- and the engine's own unit scaling, if the Barber was open
	pcall(Services.guard_barber_scale, false)
end

mod.on_enabled = function ()
	Theme.enabled = true

	Theme.mark_dirty()
end

-- Every frame, on every screen: a showcase room's packages go once its
-- world is gone (the backdrop's packages).
mod.update = function (dt)
	Backdrop.update_packages()
end

mod.on_unload = function (exit_game)
	Backdrop.unload_packages(exit_game)

	if not exit_game then
		pcall(Chat.hand_back)
	end
end

-- Every mod is in: the Operative list option names another mod's list
-- ("CharacterGrid's list") when one is on.
mod.on_all_mods_loaded = function ()
	People.name_options()
end
