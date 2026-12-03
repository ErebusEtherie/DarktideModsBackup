local mod = get_mod("strategium")

--[[
	Session flow from the character select screen.

	The hub normally owns three things the menu never does: starting a solo
	Psykhanium session, accepting a matched mission, and being where you land
	afterwards. Here the menu does all three:

	  * Quickplay / any mission queued from the menu: the party's game-session
	    state is watched from StateMainMenu.update and joined like the game's own
	    "reconnect" path (StateMainMenu._rejoin_game), with no popup.
	  * The Psykhanium boots a singleplayer session straight from the menu, the
	    same way TrainingGroundsOptionsView does in the hub (1.13 removed
	    SINGLEPLAY_TYPES; GameModeSettings.host_singleplay decides now). The
	    Meat Grinder button starts its mission the same way, in one press. A
	    Psykhanium session another mod starts from the menu (Hub Shortcuts
	    starts its own) counts as started here too.
	  * Afterwards: MechanismLeftSession is pointed at StateExitToMainMenu, and the
	    post-scoreboard StateMissionServerExit leaves with the game's own
	    "exit_to_main_menu" reason instead of hot-joining the hub.

	Nothing here touches the normal hub flow unless the visit started on the
	menu (flags live in a persistent table and are cleared on every menu entry
	and every hub entry).
--]]

local DangerSettings = require("scripts/settings/difficulty/danger_settings")
local PlayerProgressionUnlocks = require("scripts/settings/player/player_progression_unlocks")
local QPCode = require("scripts/utilities/qp_code")
local StateExitToMainMenu = require("scripts/game_states/game/state_exit_to_main_menu")

local DANGER_LEVELS = DangerSettings.danger_levels

local Flow = {}

local S = mod:persistent_table("strategium_flow", {
	return_to_menu = false,
	launch = nil,
	queued_from_menu = false,
	from_psykhanium = false,
})

Flow.state = S

local MENU_VIEWS = {
	"main_menu_view",
	"main_menu_background_view",
}

local function debug(fmt, ...)
	if mod:get("debug_log") then
		mod:info("[flow] " .. fmt, ...)
	end
end

Flow.on_main_menu = function ()
	local ui = Managers.ui

	if not ui then
		return false
	end

	return ui:get_current_state_name() == "StateMainMenu" or ui:view_active("main_menu_view")
end

local function party()
	return Managers.party_immaterium
end

-- "none", "matchmaking", "matchmaking_acceptance_vote", ... (PartyConstants.State)
Flow.party_state = function ()
	local p = party()

	if not p then
		return "none"
	end

	local ok, state = pcall(p.current_state, p)

	return ok and state or "none"
end

Flow.is_busy = function ()
	local p = party()

	if not p then
		return false
	end

	local state = Flow.party_state()

	if state ~= "none" then
		return true
	end

	local ok, in_progress = pcall(p.game_session_in_progress, p)

	return ok and in_progress or false
end

local function solo()
	local p = party()

	if not p then
		return true
	end

	local ok, n = pcall(p.num_other_members, p)

	return not ok or n == 0
end

-- Should a session that started from the menu come back to it? When the
-- player wants that (on by default), and with a strike team too unless they
-- turned that off (on by default since 1.4.0, as Psych Ward did; teammates
-- without the mod land in the Mourningstar, where the mission board won't
-- start while someone's on character select, but starting from character
-- select works). Returns the answer and why, for the log.
local function return_decision()
	if not S.return_to_menu then
		return false, "it didn't start on character select"
	elseif not mod:is_enabled() or not mod:get("return_to_select") then
		return false, "the option is off"
	elseif S.from_psykhanium then
		return true, "Psykhanium"
	elseif not solo() then
		if mod:get("return_with_team") then
			return true, "with your strike team, as the option asks"
		end

		return false, "you have a strike team"
	end

	return true, "solo"
end

Flow.return_decision = return_decision

local function should_return_to_menu()
	return (return_decision())
end

Flow.should_return_to_menu = should_return_to_menu

-- ------------------------------------------------------------------ difficulty

-- The game's own levels, counted as the mods load: Controlled Chaos adds a
-- level of its own to the list while the Psykhanium screen is open.
local GAME_DANGERS = #DANGER_LEVELS

Flow.danger_count = function ()
	return math.min(GAME_DANGERS, #DANGER_LEVELS)
end

-- The row's step after the game's levels: Havoc, for the Meat Grinder.
Flow.HAVOC = GAME_DANGERS + 1

Flow.danger = function (index)
	return DANGER_LEVELS[index]
end

-- The highest danger index the current character may queue for, or nil when
-- the backend data isn't there yet.
Flow.highest_unlocked = function (character_id)
	local service = Managers.data_service and Managers.data_service.mission_board

	if not service or not character_id then
		return nil
	end

	local ok, name = pcall(service.get_highest_difficulty_unlocked, service, character_id)

	if not ok or not name then
		return nil
	end

	for i = #DANGER_LEVELS, 1, -1 do
		if DANGER_LEVELS[i].name == name then
			return i
		end
	end

	return nil
end

-- ------------------------------------------------------------------ quickplay

-- Same key the mission board builds (MissionBoardViewLogic.start_quickplay_matchmaking).
Flow.quickplay_code = function (danger_index)
	local level = DANGER_LEVELS[danger_index]

	if not level then
		return nil
	end

	return QPCode.encode({
		challenge = level.challenge,
		resistance = level.resistance,
		category = {
			"common",
			"event",
		},
	})
end

-- One way in for Quickplay and for a mission picked off the board: the board
-- takes either a Quickplay key or a mission id
-- (MissionBoardViewLogic.start_quickplay_matchmaking / start_mission_matchmaking).
local function queue(key)
	local p = party()
	local board = Managers.data_service and Managers.data_service.mission_board

	if not p or not board or not key then
		return false, "status_unavailable"
	end

	if Flow.is_busy() then
		return false, "status_already_queued"
	end

	local region_service = Managers.data_service.region_latency
	local ok_region, region = pcall(region_service.get_prefered_mission_region, region_service)
	local ok, err = pcall(board.start_mission, board, p, key, false, ok_region and region or nil)

	if not ok then
		debug("queue failed: %s", tostring(err))

		return false, "status_unavailable"
	end

	if Flow.on_main_menu() then
		S.queued_from_menu = true
	end

	debug("queued %s", key)

	return true
end

Flow.start_quickplay = function (danger_index)
	return queue(Flow.quickplay_code(danger_index))
end

-- A mission from the board (Maelstrom, an event mission), by its id.
Flow.start_mission = function (mission_id)
	return queue(mission_id)
end

Flow.cancel_matchmaking = function ()
	local p = party()

	if p and Flow.party_state() == "matchmaking" then
		pcall(p.cancel_matchmaking, p)

		return true
	end

	return false
end

-- ------------------------------------------------------------------ psykhanium

Flow.psykhanium_unlocked = function ()
	local narrative = Managers.narrative

	if not narrative then
		return false
	end

	local ok, done = pcall(narrative.is_chapter_complete, narrative, "onboarding", "play_training")

	return ok and done or false
end

-- The Psykhanium screen's own start buttons (Meat Grinder, basic and advanced
-- training) hand their mechanism context here when pressed on the menu:
-- select the operative first, then StateMainMenu.update boots the session.
local function launch_from_menu(context)
	S.launch = context
	S.from_psykhanium = true

	debug("psykhanium %s challenge %s", tostring(context.mission_name), tostring(context.challenge_level))
	Managers.event:trigger("event_state_main_menu_continue")
end

-- A Psykhanium start: one of its missions (game mode "training_grounds" or
-- "shooting_range"), started the way its screen starts them, with the
-- difficulty picked there (TrainingGroundsOptionsView sets challenge_level
-- before it changes mechanism). A new operative's prologue runs the same
-- mechanism, basic combat included, but from start_singleplayer_session
-- with the mission alone, and goes on to the Mourningstar as it should.
local PSYKHANIUM_MODES = {
	shooting_range = true,
	training_grounds = true,
}

Flow.is_psykhanium_start = function (mechanism_name, context)
	if mechanism_name ~= "onboarding" or type(context) ~= "table" or context.challenge_level == nil then
		return false
	end

	local Missions = require("scripts/settings/mission/mission_templates")
	local template = context.mission_name and Missions[context.mission_name]

	return template ~= nil and PSYKHANIUM_MODES[template.game_mode_name] == true
end

-- ------------------------------------------------------------------ meat grinder

-- The Psykhanium's Meat Grinder (its "shooting range": waves at the chosen
-- difficulty), started in one press from the menu.
Flow.GRINDER_MISSION = "tg_shooting_range"

-- Why this operative can't go in yet, or nil: the Psykhanium's own rules
-- (training_grounds_view_definitions): its introduction done, and the level
-- the Meat Grinder opens at. Returns a localization id and its argument.
Flow.grinder_lock = function (profile)
	if not Flow.psykhanium_unlocked() then
		return "grinder_locked_intro"
	end

	local needed = PlayerProgressionUnlocks.shooting_range or 1
	local level = profile and profile.current_level

	if level and level < needed then
		return "grinder_locked_level", needed
	end

	return nil
end

-- ------------------------------------------------------------------ havoc

--[[
	The Meat Grinder at a Havoc rank, with the game's own Havoc. A Havoc
	mission carries one line of Havoc data (Havoc.generate_havoc_data:
	mission;rank;theme;faction;circumstances;modifiers;challenge;resistance)
	and the game sets the rank up from it: the difficulty manager takes the
	challenge and resistance, the game mode adds its Havoc extension (the
	rank's enemy health, hit mass, attack speed and damage, and your health,
	toughness and venting debuffs), and the mutator manager loads the
	circumstances. The Meat Grinder's mechanism never reads that line (only
	a mission's does), so ours hands it over (MechanismOnboarding.init,
	below).

	Fitted to the Meat Grinder: its own mission name, no theme or faction,
	and none of a mission's random circumstances. The rank's own
	circumstance (from 16 up) comes as a copy with only the mutators that
	work on enemies: its others run a mission's pacing and spawn the twins
	along its route, which the Meat Grinder doesn't have (the spawner errors
	without one). A card of ours goes first, so the line always has one.
	The tactical overlay reads every circumstance's icon and text when it
	opens, so each of ours has them.
--]]
local HAVOC_SEED = 2023062419930608
local HAVOC_CARD = "strategium_havoc_meat_grinder"
local HAVOC_COPIES = {
	mutator_increased_difficulty = "strategium_havoc_increased_difficulty",
	mutator_highest_difficulty = "strategium_havoc_highest_difficulty",
}
local HAVOC_ENEMY_MUTATORS = {
	havoc_higher_stagger_thresholds = true,
	mutator_add_resistance = true,
}

-- The game's own highest rank (one modifier set per rank).
Flow.havoc_max = function ()
	return #require("scripts/settings/havoc/havoc_modifier_config")
end

-- Controlled Chaos has a Havoc rank of its own (its Havoc Level), for its
-- Havoc on the Psykhanium screen. While it's on, ours is that same number,
-- so both always agree.
local function controlled_chaos()
	local chaos = get_mod("controlled_chaos")

	return chaos and chaos:is_enabled() and chaos or nil
end

Flow.havoc_rank = function ()
	local chaos = controlled_chaos()
	local rank = chaos and tonumber(chaos:get("havoc_level")) or tonumber(mod:get("havoc_rank"))
	local max = Flow.havoc_max()

	return math.clamp(math.floor((rank or max) + 0.5), 1, max)
end

Flow.set_havoc_rank = function (rank)
	rank = math.clamp(math.floor(rank + 0.5), 1, Flow.havoc_max())

	mod:set("havoc_rank", rank)

	local chaos = controlled_chaos()

	if chaos and tonumber(chaos:get("havoc_level")) ~= rank then
		chaos:set("havoc_level", rank, true)
	end

	return rank
end

local function split(text, separator)
	local parts, from = {}, 1

	while true do
		local at = string.find(text, separator, from, true)

		if not at then
			parts[#parts + 1] = string.sub(text, from)

			return parts
		end

		parts[#parts + 1] = string.sub(text, from, at - 1)
		from = at + 1
	end
end

-- Our circumstances, added to the game's list once: the card, and the
-- copies of the rank's own (enemy mutators only, the game's own text).
local function havoc_circumstances()
	local templates = require("scripts/settings/circumstance/circumstance_templates")

	if not templates[HAVOC_CARD] then
		templates[HAVOC_CARD] = {
			name = HAVOC_CARD,
			mutators = {},
			mission_overrides = {},
			ui = {
				background = "content/ui/materials/backgrounds/mutators/havoc_emperor_01",
				description = "strategium_havoc_card_description",
				display_name = "strategium_havoc_card",
				happening_display_name = "strategium_havoc_card",
				icon = "content/ui/materials/icons/circumstances/havoc/havoc_mutator_fading_light_1",
			},
		}
	end

	for source, copy in pairs(HAVOC_COPIES) do
		local original = templates[source]

		if original and not templates[copy] then
			local mutators = {}

			for _, name in ipairs(original.mutators or {}) do
				if HAVOC_ENEMY_MUTATORS[name] then
					mutators[#mutators + 1] = name
				end
			end

			templates[copy] = {
				name = copy,
				mutators = mutators,
				mission_overrides = {},
				ui = original.ui,
			}
		end
	end

	return templates
end

-- The rank's Havoc data for the Meat Grinder, and its challenge and
-- resistance (the game's own, from the same line).
Flow.havoc_data = function (rank)
	local Havoc = require("scripts/utilities/havoc")
	local fields = split(Havoc.generate_havoc_data(rank, HAVOC_SEED), ";")

	if #fields ~= 8 or fields[6] == "" then
		error("unexpected Havoc data: " .. table.concat(fields, ";"))
	end

	local templates = havoc_circumstances()
	local circumstances = {
		HAVOC_CARD,
	}

	for _, name in ipairs(split(fields[5], ":")) do
		local copy = HAVOC_COPIES[name]

		if copy and templates[copy] then
			circumstances[#circumstances + 1] = copy
		end
	end

	fields[1] = Flow.GRINDER_MISSION
	fields[3] = "default"
	fields[4] = "mixed"
	fields[5] = table.concat(circumstances, ":")

	return table.concat(fields, ";"), tonumber(fields[7]), tonumber(fields[8])
end

-- A launch is on its way (the session boots once the operative is synced).
Flow.launching = function ()
	return S.launch ~= nil
end

Flow.in_hub = function ()
	local game_mode = Managers.state and Managers.state.game_mode

	if not game_mode then
		return false
	end

	local ok, name = pcall(game_mode.game_mode_name, game_mode)

	return ok and name == "hub"
end

-- The Psykhanium screen asks the connection to reset its seed when hosting,
-- but this build defines no reset_seed (the screen's own call never runs:
-- it isn't the host there). Only if it's ever really there.
local function reset_seed()
	local connection = Managers.connection

	if connection and connection:is_host() and type(connection.reset_seed) == "function" then
		connection:reset_seed()
	end
end

-- In the Mourningstar (the full view opens there too): what the
-- Psykhanium screen's own Enter does
-- (TrainingGroundsOptionsView._start_training_grounds), without the screen.
local function start_in_hub(context)
	local GameModeSettings = require("scripts/settings/game_mode/game_mode_settings")
	local Missions = require("scripts/settings/mission/mission_templates")
	local mission_settings = Missions[context.mission_name]
	local game_mode_settings = GameModeSettings[mission_settings.game_mode_name]

	pcall(function ()
		local level = Managers.state.mission and Managers.state.mission:mission_level()

		if level then
			Level.trigger_event(level, "training_grounds_started")
		end
	end)

	if game_mode_settings and game_mode_settings.host_singleplay then
		Managers.multiplayer_session:reset("Hosting training grounds singleplayer mission")
		Managers.multiplayer_session:boot_singleplayer_session()
	end

	reset_seed()

	Managers.mechanism:change_mechanism(mission_settings.mechanism_name, context)
	Managers.mechanism:trigger_event("all_players_ready")
end

Flow.start_grinder = function (danger_index)
	if Flow.is_busy() or S.launch then
		return false, "status_already_queued"
	end

	local context = {
		mission_name = Flow.GRINDER_MISSION,
	}

	if danger_index == Flow.HAVOC then
		local rank = Flow.havoc_rank()
		local ok, data, challenge, resistance = pcall(Flow.havoc_data, rank)

		if not ok or not challenge or not resistance then
			mod:error("the Meat Grinder could not start at Havoc %s: %s", tostring(rank), tostring(data))

			return false, "status_unavailable"
		end

		context.challenge_level = challenge
		context.strategium_havoc = {
			rank = rank,
			data = data,
			challenge = challenge,
			resistance = resistance,
		}
	else
		local level = DANGER_LEVELS[danger_index] or DANGER_LEVELS[1]

		context.challenge_level = level.challenge
	end

	if Flow.on_main_menu() then
		launch_from_menu(context)

		return true
	elseif not Flow.in_hub() then
		return false, "status_unavailable"
	end

	local ok, err = pcall(start_in_hub, context)

	if not ok then
		mod:error("the Meat Grinder could not start: %s", tostring(err))

		return false, "status_unavailable"
	end

	debug("meat grinder from the Mourningstar, challenge %s", tostring(context.challenge_level))

	return true
end

-- ------------------------------------------------------------------ hooks

Flow.install = function ()
	-- Menu entry: forget everything from the last visit.
	mod:hook_safe(CLASS.StateMainMenu, "on_enter", function (self, parent, params, creation_context)
		S.launch = nil
		S.return_to_menu = false
		S.queued_from_menu = false
		S.from_psykhanium = false
	end)

	-- The hub was reached normally: nothing of ours applies.
	mod:hook_safe(CLASS.MechanismHub, "init", function (self, ...)
		S.return_to_menu = false
		S.queued_from_menu = false
		S.from_psykhanium = false
	end)

	mod:hook(CLASS.StateMainMenu, "update", function (func, self, main_dt, main_t)
		if not mod:is_enabled() then
			return func(self, main_dt, main_t)
		end

		local state = Flow.party_state()

		if state == "matchmaking" or state == "matchmaking_acceptance_vote" then
			S.queued_from_menu = true
		end

		-- A mission queued from here was found: join it the way the game's own
		-- reconnect button does, without the popup.
		if S.queued_from_menu and not self._reconnect_pressed and not self._continue then
			local p = party()
			local ok, in_progress = pcall(p.game_session_in_progress, p)

			if ok and in_progress then
				debug("matched from the menu, joining")

				self._reconnect_pressed = true
				S.queued_from_menu = false
				S.return_to_menu = true
				S.from_psykhanium = false

				self:_rejoin_game()
			end
		end

		-- A Psykhanium launch: the selected character is now set and synced.
		local launch = S.launch

		if launch and self._continue then
			local profiles_syncing, character_syncing = self:_waiting_for_synchronizations()

			if not profiles_syncing and not character_syncing then
				S.launch = nil
				self._continue = false
				self._onboarding_mission_name = nil

				local Missions = require("scripts/settings/mission/mission_templates")
				local mission_settings = Missions[launch.mission_name]
				local session_manager = Managers.multiplayer_session

				if mission_settings and session_manager then
					if session_manager:has_session() or session_manager:is_booting_session() then
						session_manager:reset("Strategium: Psykhanium from character select")
					end

					session_manager:boot_singleplayer_session()

					reset_seed()

					Managers.mechanism:change_mechanism(mission_settings.mechanism_name, launch)

					S.return_to_menu = true
					S.from_psykhanium = true

					debug("booted %s", launch.mission_name)

					return Managers.mechanism:wanted_transition()
				end
			end
		end

		return func(self, main_dt, main_t)
	end)

	-- A normal Play press must never pick up a stale Psykhanium launch.
	mod:hook_safe(CLASS.MainMenuView, "_on_play_pressed", function (self)
		S.launch = nil
	end)

	-- Leaving a mission, skipping the scoreboard, exiting the Psykhanium:
	-- every way out goes through MechanismLeftSession. Only these reasons
	-- lead to the Mourningstar there; any other (exit_to_main_menu, ...)
	-- already goes to character select, and quit_game quits.
	local TO_HUB = {
		failed_fetching_session_report = true,
		leave_mission = true,
		leave_mission_stay_in_party = true,
		leave_to_hub = true,
		session_completed = true,
		skip_end_of_round = true,
	}

	mod:hook_safe(CLASS.MechanismLeftSession, "init", function (self, ...)
		local reason = self._context and self._context.left_session_reason

		if not TO_HUB[reason] or not mod:is_enabled() then
			return
		end

		local back, why = return_decision()

		-- Always logged: when someone lands on the ship unexpectedly, the
		-- console log says why.
		mod:info("mission over (%s): %s (%s)", tostring(reason), back and "back to character select" or "to the Mourningstar", why)

		if back then
			self._next_state = StateExitToMainMenu
		end
	end)

	-- A Psykhanium session another mod boots from the menu started there too:
	-- Hub Shortcuts starts its own from the Psykhanium screen, and its hook
	-- runs ahead of ours, so ours never saw the press. Seen in a player's log:
	-- the Meat Grinder from character select, then the Mourningstar.
	mod:hook_safe(CLASS.MechanismManager, "change_mechanism", function (self, mechanism_name, context)
		if not mod:is_enabled() or S.return_to_menu or not Flow.on_main_menu() then
			return
		end

		if Flow.is_psykhanium_start(mechanism_name, context) then
			S.return_to_menu = true
			S.from_psykhanium = true

			debug("psykhanium %s booted from the menu", tostring(context.mission_name))
		end
	end)

	-- The Meat Grinder at a Havoc rank (Flow.start_grinder): its mechanism
	-- only takes the challenge, so the rank's Havoc data, challenge and
	-- resistance go in once it's set up. StateGameplay hands them on from
	-- there, and the game runs the rank as it runs a Havoc mission's.
	mod:hook_safe(CLASS.MechanismOnboarding, "init", function (self)
		local havoc = type(self._context) == "table" and self._context.strategium_havoc
		local data = self._mechanism_data

		if type(havoc) == "table" and type(data) == "table" then
			data.havoc_data = havoc.data
			data.challenge = havoc.challenge
			data.resistance = havoc.resistance

			debug("meat grinder at havoc %s", tostring(havoc.rank))
		end
	end)

	-- Our circumstance card's text, for the tactical overlay (circumstance
	-- text goes through the game's own Localize).
	mod:add_global_localize_strings({
		strategium_havoc_card = {
			en = mod:localize("havoc_card"),
		},
		strategium_havoc_card_description = {
			en = mod:localize("havoc_card_description"),
		},
	})

	-- Every mission joined from character select counts as started there: the
	-- ones we queue (auto-joined above) and the game's own Rejoin, which is how
	-- you get back into a mission after a crash. Missing the second once sent
	-- a player to the Mourningstar.
	mod:hook_safe(CLASS.StateMainMenu, "_rejoin_game", function (self)
		if mod:is_enabled() and self._selected_profile then
			S.return_to_menu = true
			S.from_psykhanium = false
			S.queued_from_menu = false
		end
	end)

	-- After the scoreboard times out the client hot-joins the hub directly from
	-- here, bypassing find_available_session. Leave for the menu instead.
	mod:hook(CLASS.StateMissionServerExit, "update", function (func, self, dt)
		if not DEDICATED_SERVER and not self._multiplayer_session and should_return_to_menu() then
			self._multiplayer_session = true

			debug("mission over, leaving for character select")
			Managers.multiplayer_session:leave("exit_to_main_menu")
		end

		return func(self, dt)
	end)

	-- On the menu your presence is "main_menu", so every start button that asks
	-- "is the whole party in the hub?" says no. Ask about everyone else.
	mod:hook(CLASS.PartyImmateriumManager, "are_all_members_in_hub", function (func, self)
		if not mod:is_enabled() or not Flow.on_main_menu() then
			return func(self)
		end

		for _, member in ipairs(self._other_members or {}) do
			local presence = member:presence_name()

			if presence ~= "hub" and presence ~= "training_grounds" and presence ~= "main_menu" then
				return false
			end
		end

		return true
	end)

	-- Mission votes open and close with close_all, which would also close the
	-- character select screen underneath. Keep it while a vote is running.
	mod:hook(CLASS.UIManager, "open_view", function (func, self, view_name, transition_time, close_previous, close_all, close_transition_time, context, settings_override)
		if close_all and view_name == "mission_voting_view" and mod:is_enabled() and Flow.on_main_menu() then
			self:close_all_views(false, MENU_VIEWS)

			close_all = false
		end

		return func(self, view_name, transition_time, close_previous, close_all, close_transition_time, context, settings_override)
	end)

	mod:hook(CLASS.UIManager, "close_all_views", function (func, self, force_close, optional_excepted_views)
		if mod:is_enabled() and Flow.on_main_menu() and Flow.is_busy() then
			local excepted = {}

			for _, name in ipairs(optional_excepted_views or {}) do
				excepted[#excepted + 1] = name
			end

			for _, name in ipairs(MENU_VIEWS) do
				excepted[#excepted + 1] = name
			end

			return func(self, force_close, excepted)
		end

		return func(self, force_close, optional_excepted_views)
	end)

	-- The Psykhanium's own options screen, opened from the menu: its start
	-- button reads the hub's mission level, which doesn't exist here, so ours
	-- starts it instead. Hooked as the screen's file loads: DMF holds other
	-- mods' hooks on a class until its first instance, and the newest hook
	-- runs first, so theirs (Controlled Chaos switching its Havoc on, say)
	-- wrap ours and still run, whatever order the mods load in. Ours goes
	-- last, in the game's start's place. The game requires the file on every
	-- open, so only once per class.
	local hooked_screens = {}

	mod:hook_require("scripts/ui/views/training_grounds_options_view/training_grounds_options_view", function (screen_class)
		if hooked_screens[screen_class] then
			return
		end

		hooked_screens[screen_class] = true

		mod:hook(CLASS.TrainingGroundsOptionsView, "_start_training_grounds", function (func, self, mechanism_context)
			if not mod:is_enabled() or not Flow.on_main_menu() then
				return func(self, mechanism_context)
			end

			-- Controlled Chaos's Havoc is a sixth level while its screen is open,
			-- at Auric's challenge (its hook, run before ours, switched Havoc on).
			local difficulty_stepper = self:_element("difficulty_selector")
			local danger = difficulty_stepper and difficulty_stepper:get_current_selected_difficulty() or 1
			local level = DANGER_LEVELS[danger] or DANGER_LEVELS[1]
			local context = table.clone(mechanism_context)

			context.challenge_level = level.challenge

			Managers.ui:close_all_views(false, MENU_VIEWS)
			launch_from_menu(context)
		end)
	end)
end

return Flow
