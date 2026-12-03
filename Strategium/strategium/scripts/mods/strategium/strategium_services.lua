local mod = get_mod("strategium")

--[[
	Opening Mourningstar services from anywhere, the hub's own way.

	The hub opens a service with
	  Managers.ui:open_view(view, nil, nil, nil, nil, { hub_interaction = true })
	(ViewInteraction._start). Its unlock checks (ViewInteraction._is_blocked)
	need a player unit and an interactee unit, which the menu doesn't have, so
	the same rules are rebuilt here from the mission board's progression data.

	The hub also preloads its screens while you walk around, so they open at
	once; character select doesn't. A room's screen is preloaded here the
	moment you hover it (Managers.ui:load_view, the same reference-counted call
	the hub uses) and released when character select closes. While character
	select is still loading your operative and its portraits, preloads wait
	(Services.hold_preloads).

	One engine fix makes the menu a safe place to open Havoc from: its play
	screen asks Managers.state.player_unit_spawn for the owner of your unit.
	On the menu there is no unit; a stand-in answers with the local player.
--]]

local PlayerProgressionUnlocks = require("scripts/settings/player/player_progression_unlocks")
local DifficultySettings = require("scripts/settings/difficulty/difficulty_settings")
local HubLocationIntroductionSettings = require("scripts/settings/cinematic_video/hub_location_introduction_settings")

local Services = {}

local Flow, Rooms
local S = mod:persistent_table("strategium_services", {
	journey_ready = false,
	journey_character = nil,
	preloaded = {},
	holding = false,
	waiting = {},
	icon_package_ids = {},
	icons_loading = false,
	icons_ready = false,
	open_event_tab = nil,
})

Services.state = S

Services.set_deps = function (deps)
	Flow, Rooms = deps.flow, deps.rooms
end

local PRELOAD_REFERENCE = "strategium_preload_"

local function debug(fmt, ...)
	if mod:get("debug_log") then
		mod:info("[services] " .. fmt, ...)
	end
end

-- ------------------------------------------------------------------ text

-- The game's own word for something, when the key resolves.
local function game_text(key, context)
	if not key then
		return nil
	end

	local ok, text = pcall(Localize, key, context ~= nil, context)

	if ok and type(text) == "string" and text ~= "" and text ~= key and not string.find(text, "^<") then
		return text
	end

	return nil
end

Services.game_text = game_text

-- ------------------------------------------------------------------ player

local function local_player()
	local players = Managers.player

	if not players then
		return nil
	end

	-- boot-safe: Strategium only runs while the menu or the hub is up, after the connection manager exists
	return players:local_player(1)
end

local function profile()
	local player = local_player()

	return player and player:profile()
end

Services.profile = profile

Services.character_id = function ()
	local player = local_player()
	local ok, id = pcall(function ()
		return player:character_id()
	end)

	return ok and id or nil
end

local function board()
	return Managers.data_service and Managers.data_service.mission_board
end

-- Unlock data is one global cache in the backend (not per character), so it
-- is refetched for every character the menu settles on.
Services.refresh_journey = function (force)
	local player = local_player()
	local service = board()

	if not player or not service then
		return
	end

	local ok_a, account_id = pcall(player.account_id, player)
	local ok_c, character_id = pcall(player.character_id, player)

	if not ok_a or not ok_c or not character_id then
		return
	end

	if S.journey_character == character_id and S.journey_ready and not force then
		return
	end

	S.journey_ready = false
	S.journey_character = character_id

	local ok, promise = pcall(service.fetch_player_journey_data, service, account_id, character_id)

	if ok and promise and promise.next then
		promise:next(function ()
			if S.journey_character == character_id then
				S.journey_ready = true
			end
		end):catch(function ()
			debug("journey data fetch failed")
		end)
	end
end

-- ------------------------------------------------------------------ locks

local function level_lock(required)
	local p = profile()
	local level = p and p.current_level

	if level and level < required then
		return true, game_text("loc_requires_level", { level = required }) or mod:localize("lock_level", required)
	end

	return false
end

local function progression_lock(kind, key)
	local service = board()

	if not service or not S.journey_ready then
		return false
	end

	local ok, reason = pcall(service.get_block_reason, service, kind, key)

	if ok and reason then
		return true, game_text(reason) or mod:localize("lock_generic")
	end

	return false
end

local LOCKS = {
	psykhanium = function ()
		if Flow and not Flow.psykhanium_unlocked() then
			return true, game_text("loc_requires_player_journey_progress") or mod:localize("lock_generic")
		end

		return false
	end,
	havoc = function ()
		return level_lock(PlayerProgressionUnlocks.havoc_missions)
	end,
	armoury = function ()
		return progression_lock("hub_facility", PlayerProgressionUnlocks.credits_vendor)
	end,
	shrine = function ()
		return progression_lock("hub_facility", PlayerProgressionUnlocks.crafting)
	end,
	melk = function ()
		return progression_lock("hub_facility", PlayerProgressionUnlocks.contracts)
	end,
	commissary = function ()
		return progression_lock("hub_facility", PlayerProgressionUnlocks.cosmetics_vendor)
	end,
	expeditions = function ()
		local locked, reason = progression_lock("game_mode", PlayerProgressionUnlocks.expeditions)

		if locked then
			return locked, reason
		end

		local service = board()
		local p = profile()

		if service and p and p.character_id and S.journey_ready then
			local ok, highest = pcall(service.get_highest_difficulty_unlocked, service, p.character_id)
			local mapping = DifficultySettings.difficulty_mapping

			if ok and highest and mapping and (mapping[highest] or -1) < (mapping.malice or 0) then
				return true, game_text("loc_hub_expedition_deadside_interaction_requirement") or mod:localize("lock_generic")
			end
		end

		return false
	end,
}

Services.LOCK_IDS = LOCKS

-- locked, reason
Services.room_lock = function (room)
	local rule = room.lock and LOCKS[room.lock]

	if rule then
		local ok, locked, reason = pcall(rule)

		if ok and locked then
			return true, reason or mod:localize("lock_generic")
		end
	end

	return false
end

-- ------------------------------------------------------------------ icons

-- The walk-up prompt icons come with the hub's HUD packages, which character
-- select doesn't load. They take about ten seconds to stream in, so they are
-- asked for as the mod loads (well before character select shows) and kept
-- for the whole game session: the hub and missions load the same packages
-- anyway, so holding a reference costs nothing extra. Tiles draw their icon
-- only once all of them are in. Not ahead of the game's own loading: they
-- queue like anything else.
Services.load_icons = function ()
	local packages = Managers.package

	if not packages or S.icons_ready or S.icons_loading then
		return
	end

	local names = Rooms.HUD_ICON_PACKAGES
	local pending = #names

	S.icons_loading = true
	S.icon_package_ids = {}

	for i, package_name in ipairs(names) do
		local ok, id = pcall(packages.load, packages, package_name, "strategium_icons_" .. i, function ()
			pending = pending - 1

			if pending == 0 then
				S.icons_ready = true
				S.icons_loading = false
			end
		end)

		if ok then
			S.icon_package_ids[#S.icon_package_ids + 1] = id
		else
			pending = pending - 1

			debug("icon package %s failed to load: %s", package_name, tostring(id))
		end
	end

	if pending == 0 and not S.icons_ready then
		S.icons_ready = #S.icon_package_ids == #names
		S.icons_loading = false
	end
end

Services.icons_ready = function ()
	return S.icons_ready
end

-- ------------------------------------------------------------------ preloading

--[[
	Character select loads your operative (its gear streams in before it
	stands there) and renders a portrait for every operative, through the
	same package loading as everything else. Strategium's own loading (the
	screens it preloads so they open at once) waits until both are in, so it
	never slows them down: what's asked for meanwhile is remembered and
	loaded after, in order. Past SETTLE_LIMIT seconds it goes ahead anyway.
--]]
local SETTLE_LIMIT = 20

Services.SETTLE_LIMIT = SETTLE_LIMIT

-- Your operative streamed in and every portrait rendered (or nothing to
-- wait for), or waited long enough.
Services.menu_settled = function (view, waited)
	if (waited or 0) >= SETTLE_LIMIT then
		return true
	end

	local list = view and view._character_list_widgets

	if not list or #list == 0 then
		return true
	end

	for _, widget in ipairs(list) do
		local portrait = widget.style and widget.style.character_portrait
		local values = portrait and portrait.material_values

		-- (1 while the game renders it: MainMenuView._request_player_icon)
		if values and values.use_placeholder_texture == 1 then
			return false
		end
	end

	local ui = Managers.ui
	local background = ui and ui:view_instance("main_menu_background_view")

	if background then
		local spawner = background._profile_spawner

		if not spawner then
			return false
		elseif type(spawner.spawned) == "function" then
			local ok, spawned = pcall(spawner.spawned, spawner)

			return ok and spawned and true or false
		end
	end

	return true
end

-- Held while character select loads; letting go loads what waited.
Services.hold_preloads = function (hold)
	S.holding = hold == true

	if S.holding then
		return
	end

	local waiting = S.waiting or {}

	S.waiting = {}

	for _, room in ipairs(waiting) do
		Services.preload(room)
	end
end

Services.preload = function (room)
	local view_name = room and room.view
	local ui = Managers.ui

	if not view_name or not ui or S.preloaded[view_name] ~= nil then
		return
	end

	if ui:view_active(view_name) then
		return
	end

	if S.holding then
		S.waiting = S.waiting or {}

		for _, waiting in ipairs(S.waiting) do
			if waiting.view == view_name then
				return
			end
		end

		S.waiting[#S.waiting + 1] = room

		return
	end

	local ok, loading = pcall(ui.load_view, ui, view_name, PRELOAD_REFERENCE .. view_name)

	-- load_view returns true when it took package references (to release later),
	-- false when the screen has nothing to load.
	S.preloaded[view_name] = ok and loading == true

	if ok then
		debug("preloading %s", view_name)
	end
end

Services.release_preloads = function ()
	local ui = Managers.ui

	for view_name, holds_references in pairs(S.preloaded) do
		if holds_references and ui then
			pcall(ui.unload_view, ui, view_name, PRELOAD_REFERENCE .. view_name, 2)
		end
	end

	S.preloaded = {}
	S.holding = false
	S.waiting = {}
end

-- ------------------------------------------------------------------ opening

local function context_for(room)
	local context = {
		hub_interaction = true,
	}

	if room.context then
		for k, v in pairs(room.context) do
			context[k] = v
		end
	end

	return context
end

-- The hub plays a short introduction the first time you use some services.
local function intro_video(view_name)
	if not mod:get("first_visit_videos") then
		return nil
	end

	local hli = HubLocationIntroductionSettings[view_name]
	local narrative = Managers.narrative

	if not hli or not narrative then
		return nil
	end

	local event = narrative.EVENTS and narrative.EVENTS[hli.narrative_event_name]
	local ok, seen = pcall(narrative.is_event_complete, narrative, event)

	if not event or not ok or seen then
		return nil
	end

	local p = profile()
	local archetype = p and p.archetype and p.archetype.name
	local by_archetype = hli.video_template_by_archetype
	local template = by_archetype and archetype and by_archetype[archetype] or hli.video_template

	return {
		allow_skip_input = true,
		template = template,
		narrative_event = hli.narrative_event_name,
	}
end

-- Returns ok, reason_text.
Services.open = function (room)
	local locked, reason = Services.room_lock(room)

	if locked then
		return false, reason
	end

	local ui = Managers.ui

	if not ui then
		return false
	end

	if ui:view_active(room.view) then
		return true
	end

	local view_name, context = room.view, context_for(room)
	local video = intro_video(view_name)

	if video then
		view_name, context = "video_view", video
	end

	local ok, result = pcall(ui.open_view, ui, view_name, nil, nil, nil, nil, context)

	if not ok then
		mod:error("could not open %s: %s", view_name, tostring(result))

		return false
	end

	debug("opened %s", view_name)

	return result ~= false
end

local EVENT_OPTION = "loc_live_events_view_title"
local EVENT_TAB_WINDOW = 10

local function main_time()
	local ok, t = pcall(function ()
		return Managers.time:time("main")
	end)

	return ok and t or nil
end

-- The live event: Melk's, straight onto its event tab (the hook below). The
-- request only holds for the Melk's screen this call opens.
Services.open_event = function ()
	local melk = Rooms.by_id.melk
	local ui = Managers.ui

	if not melk or not ui then
		return false
	end

	if ui:view_active(melk.view) then
		return true
	end

	S.open_event_tab = main_time() or 0

	local ok, reason = Services.open(melk)

	if not ok then
		S.open_event_tab = nil
	end

	return ok, reason
end

-- ------------------------------------------------------------------ hooks

local function refresh_menu_profiles()
	local ui = Managers.ui
	local menu = ui and ui:view_instance("main_menu_view")
	local menu_state = menu and menu._parent

	if not menu_state or not menu_state._set_profiles or not Managers.data_service.profiles then
		return
	end

	local current = menu_state._selected_profile and menu_state._selected_profile.character_id

	Managers.data_service.profiles:fetch_all_profiles():next(function (data)
		if not data or not data.profiles then
			return
		end

		menu_state:_set_profiles(data.profiles)

		for _, p in ipairs(data.profiles) do
			if p.character_id == current then
				menu_state:_set_selected_profile(p)

				break
			end
		end

		menu_state._gear = data.gear or menu_state._gear
	end):catch(function ()
		debug("profile refresh failed")
	end)
end

local function stand_in_owner()
	return local_player()
end

local PLAYER_UNIT_SPAWN_STAND_IN = {
	owner = function (self, unit)
		return stand_in_owner()
	end,
}

-- Unit.set_local_scale that leaves a missing (or gone) unit alone, for as
-- long as the Barber is open on character select. Put back exactly as it
-- was found, unless something else has replaced it since. Returns whether
-- it was on.
local scale_guard = mod:persistent_table("strategium_barber_scale", {
	original = nil,
	wrapper = nil,
})

Services.guard_barber_scale = function (on)
	if on and not scale_guard.wrapper and Unit and type(Unit.set_local_scale) == "function" then
		local original = Unit.set_local_scale

		scale_guard.original = original
		scale_guard.wrapper = function (unit, ...)
			if unit == nil or not Unit.alive(unit) then
				return
			end

			return original(unit, ...)
		end
		Unit.set_local_scale = scale_guard.wrapper

		return true
	elseif not on and scale_guard.wrapper then
		if Unit.set_local_scale == scale_guard.wrapper then
			Unit.set_local_scale = scale_guard.original
		end

		scale_guard.original = nil
		scale_guard.wrapper = nil

		return true
	end

	return false
end

-- Melk's opens on its option list; the event is one of the options. Pressed
-- the way its own button presses it (VendorInteractionViewBase.on_enter does
-- the same for starting_option_index).
local function press_event_option(view)
	local options = view._base_definitions and view._base_definitions.button_options_definitions

	if type(options) == "function" then
		options = options()
	end

	for index, option in ipairs(options or {}) do
		if option.display_name == EVENT_OPTION then
			view:on_option_button_pressed(index, option)

			return true
		end
	end

	return false
end

Services.press_event_option = press_event_option

Services.install = function ()
	mod:hook_safe(CLASS.ContractsBackgroundView, "on_enter", function (self)
		local asked_at = S.open_event_tab
		local t = main_time()

		S.open_event_tab = nil

		if not asked_at or t and t - asked_at > EVENT_TAB_WINDOW then
			return
		end

		local ok, err = pcall(press_event_option, self)

		if not ok then
			debug("event tab: %s", tostring(err))
		end
	end)

	-- Gear and talents saved from the menu skip the in-game profile sync, so the
	-- menu's copy of the character would stay stale. Reload it, keeping the
	-- operative that is selected on screen.
	mod:hook_safe(CLASS.InventoryBackgroundView, "on_exit", function (self)
		if Flow and Flow.on_main_menu() and mod:is_enabled() then
			refresh_menu_profiles()
		end
	end)

	-- The Barber, opened from character select. When a Mindwipe finishes (new
	-- name, face, voice...) or new looks change the height, it rescales your
	-- body in the Mourningstar (CharacterAppearanceView: Unit.set_local_scale
	-- on player.player_unit). On character select there is no body, and the
	-- engine call crashed the game (a player's report: renaming, then saving).
	-- While the Barber's screen is open there, that one call skips a missing
	-- body; afterwards the menu reloads the operatives, so the new name and
	-- looks show at once.
	mod:hook_safe("CharacterAppearanceView", "on_enter", function (self)
		if self._is_barber and Flow and Flow.on_main_menu() and mod:is_enabled() then
			Services.guard_barber_scale(true)
		end
	end)

	mod:hook_safe("CharacterAppearanceView", "on_exit", function (self)
		if Services.guard_barber_scale(false) then
			refresh_menu_profiles()
		end
	end)

	-- Havoc's play screen looks up the owner of your player unit. There is no
	-- unit on the menu; the owner it wants is simply the local player.
	--
	-- rawset/rawget, never a plain assignment: Managers.state records every key
	-- assigned through it and deletes each one when the game shuts down. A
	-- stand-in that was recorded and then removed makes that shutdown index a
	-- missing manager and crash.
	mod:hook(CLASS.HavocPlayView, "_setup_current_havoc_mission_data", function (func, self)
		local state = Managers.state

		if not state or rawget(state, "player_unit_spawn") or not (Flow and Flow.on_main_menu()) then
			return func(self)
		end

		rawset(state, "player_unit_spawn", PLAYER_UNIT_SPAWN_STAND_IN)

		local ok, err = pcall(func, self)

		rawset(state, "player_unit_spawn", nil)

		if not ok then
			error(err, 0)
		end
	end)
end

return Services
