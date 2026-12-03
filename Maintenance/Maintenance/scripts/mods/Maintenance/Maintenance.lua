local mod = get_mod("Maintenance")

mod.version = "1.0.1"

local DangerSettings = require("scripts/settings/difficulty/danger_settings")
local MatchmakingConstants = require("scripts/settings/network/matchmaking_constants")
local Missions = require("scripts/settings/mission/mission_templates")

local DANGER_LEVELS = DangerSettings.danger_levels
local HOST_TYPES = MatchmakingConstants.HOST_TYPES
local IN_PROGRESS = "GAME_SESSION_IN_PROGRESS"
local MISSION_BOOT = "PartyImmateriumMissionSessionBoot"
local NOTIFICATION_TYPE = "matchmaking"
local LEAVE_REASON = "leave_to_hub"
local DEFAULT_LEAVE_REASON = "leave_mission"
local RETURN_TO_GRINDER = "grinder"
local GRINDER_MISSION = "tg_shooting_range"
local MISSION_SETTING = "mission"
local INTENT_GRACE = 30
local MENU_FRESH = 1
local REFRESH = 1
local RETRY_STATE = {
	hub = "in_hub",
	onboarding = "gameplay",
}
local LEAVE_STATES = {
	adventure = true,
	adventure_selected = true,
	expedition = true,
	expedition_selected = true,
}

local S = mod:persistent_table("state")

if S.mission == nil then
	local saved = mod:get(MISSION_SETTING)

	S.mission = type(saved) == "table" and type(saved.id) == "string" and type(saved.character_id) == "string" and saved or false
end

mod._menu = nil
mod._menu_seen = 0
mod._return_pending = false
mod._grinder_for = nil

local function _now()
	local time_manager = Managers.time

	return time_manager and time_manager:has_timer("main") and time_manager:time("main") or 0
end

local function _session_id(party)
	local state = party:party_game_state()

	if state.status ~= IN_PROGRESS then
		return nil
	end

	local game_session = state.game_session

	return game_session and game_session.game_session_id or nil
end

local function _connected()
	local connection = Managers.connection

	return connection ~= nil and connection:is_client() and connection:host_type() == HOST_TYPES.mission_server
end

local function _engaged()
	local session_manager = Managers.multiplayer_session
	local boot = session_manager and session_manager._session_boot

	if boot and boot.__class_name == MISSION_BOOT then
		return true
	end

	return _connected()
end

local function _intent_active(id, engaged)
	local intent = S.intent

	if not intent then
		return false
	end

	if intent.id ~= id then
		S.intent = nil

		return false
	end

	if engaged then
		intent.engaged = true

		return true
	end

	if intent.engaged or _now() > intent.deadline then
		S.intent = nil

		return false
	end

	return true
end

local function _mission(id)
	local mission = S.mission

	return mission and mission.id == id and mission or nil
end

local function _known(id)
	if id == S.known_id then
		return true
	end

	if _mission(id) then
		S.known_id = id

		return true
	end

	return false
end

local function _own_character()
	local player = Managers.player:local_player_safe(1)
	local profile = player and player:profile()
	local character_id = profile and profile.character_id

	if type(character_id) ~= "string" then
		return nil
	end

	return character_id, profile.name
end

local function _note(id, character_id, name)
	local mission = {
		id = id,
		character_id = character_id,
		name = type(name) == "string" and name or "",
	}

	S.mission = mission

	mod:set(MISSION_SETTING, mission)
end

local function _remember(id)
	if _mission(id) then
		return
	end

	local character_id, name = _own_character()

	if character_id then
		_note(id, character_id, name)
	end
end

local function _at_menu()
	return mod._menu ~= nil and _now() - mod._menu_seen < MENU_FRESH
end

local function _wrong_character(id)
	local mission = _mission(id)

	if not mission or _at_menu() then
		return nil
	end

	local character_id = _own_character()

	if not character_id or character_id == mission.character_id then
		return nil
	end

	return mission.name
end

local function _parked_id(party)
	local id = _session_id(party)

	if not id or not _known(id) then
		return nil
	end

	local engaged = _engaged()

	if _intent_active(id, engaged) or engaged then
		return nil
	end

	return id
end

local function _new_intent(id)
	local intent = {
		id = id,
		deadline = _now() + INTENT_GRACE,
	}

	S.intent = intent

	return intent
end

local function _mission_profile(menu, id)
	local mission = _mission(id)
	local profiles = mission and menu._profiles

	if type(profiles) ~= "table" then
		return nil
	end

	for i = 1, #profiles do
		local profile = profiles[i]

		if profile.character_id == mission.character_id then
			return profile
		end
	end

	return nil
end

local function _rejoin_from_menu(menu, id)
	if menu._continue then
		return
	end

	local profile = _mission_profile(menu, id)

	if profile and profile ~= menu._selected_profile then
		menu:_set_selected_profile(profile)
	end

	if not menu._selected_profile then
		return
	end

	_new_intent(id)

	menu._reconnect_pressed = true

	menu:_rejoin_game()
end

local function _rejoin_from_mechanism(id)
	local mechanism_manager = Managers.mechanism
	local wanted_state = mechanism_manager and RETRY_STATE[mechanism_manager:mechanism_name()]

	if not wanted_state or mechanism_manager:mechanism_state() ~= wanted_state then
		return
	end

	local intent = _new_intent(id)

	mechanism_manager._mechanism:_retry_join()

	if _engaged() then
		intent.engaged = true
	else
		S.intent = nil
	end
end

local function _in_mission()
	local session_manager = Managers.multiplayer_session
	local party = Managers.party_immaterium
	local mechanism_manager = Managers.mechanism

	if not session_manager or not party or not mechanism_manager then
		return false
	end

	if session_manager:is_leaving() or session_manager:is_booting_session() or not _connected() then
		return false
	end

	if not _session_id(party) then
		return false
	end

	return LEAVE_STATES[mechanism_manager:mechanism_state()] == true
end

local function _alone()
	local own_peer_id = Network.peer_id()

	for _, player in pairs(Managers.player:human_players()) do
		if player:peer_id() ~= own_peer_id then
			return false
		end
	end

	return true
end

local function _solo()
	if not _alone() then
		return false
	end

	local party = Managers.party_immaterium

	return party == nil or party:num_other_members() == 0
end

local function _replaces_leave(session_manager, reason)
	if reason ~= DEFAULT_LEAVE_REASON or mod:get("replace_leave") ~= true then
		return false
	end

	if session_manager:host_type() ~= HOST_TYPES.mission_server then
		return false
	end

	return not _solo()
end

local function _mark_return()
	mod._return_pending = _in_mission() and mod:get("return_to") == RETURN_TO_GRINDER
end

local function _grinder_challenge()
	local player = Managers.player:local_player_safe(1)
	local character_id = player and player:character_id()
	local save_data = character_id and Managers.save:character_data(character_id)
	local danger = save_data and DANGER_LEVELS[save_data.training_grounds_danger]

	return danger and danger.challenge or nil
end

local function _enter_grinder()
	local challenge = _grinder_challenge()
	local mechanism_manager = Managers.mechanism

	Managers.multiplayer_session:boot_singleplayer_session()
	mechanism_manager:change_mechanism(Missions[GRINDER_MISSION].mechanism_name, {
		mission_name = GRINDER_MISSION,
		challenge_level = challenge,
	})

	return mechanism_manager:wanted_transition()
end

local function _combo(setting_id)
	local keys = mod:get(setting_id)

	if type(keys) ~= "table" or keys[1] == nil then
		return "[ ]"
	end

	local parts = {}

	for i = #keys, 1, -1 do
		parts[#parts + 1] = string.upper(tostring(keys[i]))
	end

	return "[" .. table.concat(parts, " + ") .. "]"
end

local function _tinted(text, color)
	return "{#color(" .. color[2] .. "," .. color[3] .. "," .. color[4] .. ")}" .. text .. "{#reset()}"
end

local function _line(loc_id, setting_id)
	local key = _tinted(_combo(setting_id), Color.ui_input_color(255, true))
	local text = string.gsub(mod:localize(loc_id), "{key}", function()
		return key
	end)

	return text
end

local function _wrong_line(name)
	local tinted = _tinted(name, Color.ui_red_light(255, true))
	local text = string.gsub(mod:localize("window_wrong"), "{name}", function()
		return tinted
	end)

	return text
end

local function _texts(wrong)
	local first = wrong and _wrong_line(wrong) or _line("window_rejoin", "rejoin_key")

	return {
		mod:localize("window_title"),
		"",
		first .. "\n" .. _line("window_abandon", "abandon_key"),
	}
end

local function _hide()
	local window = S.window

	if not window then
		return
	end

	S.window = nil

	if window.notification_id then
		Managers.event:trigger("event_remove_notification", window.notification_id)
	end
end

local function _show(id)
	local now = _now()
	local wrong = _wrong_character(id) or false
	local window = S.window

	if window and (window.session_id ~= id or window.wrong ~= wrong) then
		_hide()

		window = nil
	end

	if not window then
		window = {
			session_id = id,
			wrong = wrong,
			next_update = 0,
		}
		S.window = window
	end

	if now < window.next_update then
		return
	end

	window.next_update = now + REFRESH

	local texts = _texts(wrong)

	if window.notification_id then
		Managers.event:trigger("event_update_notification_message", window.notification_id, texts)
	else
		Managers.event:trigger("event_add_notification_message", NOTIFICATION_TYPE, {
			texts = texts,
		}, function(notification_id)
			window.notification_id = notification_id
		end, nil, function()
			window.notification_id = nil
		end)
	end
end

local function _tick()
	local party = Managers.party_immaterium
	local id = party and _session_id(party)

	if not id then
		S.intent = nil

		_hide()

		return
	end

	local engaged = _engaged()
	local intent_active = _intent_active(id, engaged)

	if engaged then
		S.known_id = id
	end

	if _connected() then
		_remember(id)
	end

	if _known(id) and not engaged and not intent_active then
		_show(id)
	else
		_hide()
	end
end

local function _note_menu(menu)
	mod._menu = menu
	mod._menu_seen = _now()

	local party = Managers.party_immaterium
	local id = party and _session_id(party)

	if id then
		S.known_id = id
	end
end

mod:hook("PartyImmateriumManager", "game_session_in_progress", function(func, self)
	if _parked_id(self) then
		return false
	end

	return func(self)
end)

mod:hook_safe("Matchmaker", "fetch_queue_ticket_mission_hotjoin", function(self, game_session_id, character_id)
	if not _mission(game_session_id) then
		return
	end

	local profile = Managers.player:local_player_backend_profile()

	_note(game_session_id, character_id, profile and profile.name)
end)

mod:hook_safe("MultiplayerSessionManager", "party_immaterium_join_server", function(self, game_session_id)
	S.known_id = game_session_id

	local intent = S.intent

	if intent and intent.id == game_session_id then
		intent.engaged = true
	end
end)

mod:hook("MultiplayerSessionManager", "leave", function(func, self, reason)
	if _replaces_leave(self, reason) then
		_mark_return()

		return func(self, LEAVE_REASON)
	end

	return func(self, reason)
end)

mod:hook_safe("MechanismLeftSession", "init", function(self)
	local pending = mod._return_pending

	mod._return_pending = false
	mod._grinder_for = pending and self._context.left_session_reason == LEAVE_REASON and self or nil
end)

mod:hook("MechanismLeftSession", "wanted_transition", function(func, self)
	if mod._grinder_for == self then
		mod._grinder_for = nil

		if self._state == "init" and not self._next_state and Managers.state.game_mode and Missions[GRINDER_MISSION] then
			return false, _enter_grinder()
		end
	end

	return func(self)
end)

mod:hook("StateMainMenu", "update", function(func, self, ...)
	_note_menu(self)

	return func(self, ...)
end)

function mod.rejoin_pressed()
	local party = Managers.party_immaterium
	local id = party and _parked_id(party)

	if not id then
		return
	end

	if _at_menu() then
		_rejoin_from_menu(mod._menu, id)
	elseif not _wrong_character(id) then
		_rejoin_from_mechanism(id)
	end
end

function mod.abandon_pressed()
	local party = Managers.party_immaterium

	if party and _parked_id(party) then
		party:leave_party()
	end
end

function mod.disconnect_pressed()
	if not _in_mission() then
		return
	end

	if _alone() then
		mod:notify("%s", mod:localize("alone"))

		return
	end

	_mark_return()
	Managers.multiplayer_session:leave(LEAVE_REASON)
end

function mod.update()
	if mod:is_enabled() then
		_tick()
	end
end

function mod.on_disabled()
	S.intent = nil
	mod._return_pending = false
	mod._grinder_for = nil

	_hide()
end
