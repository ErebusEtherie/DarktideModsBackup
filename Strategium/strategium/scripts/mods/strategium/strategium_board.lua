local mod = get_mod("strategium")

--[[
	What is on the mission board right now, read from the board's own fetch
	(MissionBoardService.fetch, the call the Mission Board screen makes).

	A board mission can be started from here only when the Mission Board screen
	would let you start it (MissionBoardViewLogic: _filter_backend_missions,
	_should_show_mission, _mission_passes_filter, is_mission_locked):
	  * the map and its circumstance exist in this build of the game
	  * it is on a board page: its challenge and resistance are a danger level,
	    and that level is unlocked for the operative
	  * the operative's mission unlock data has it, unlocked
	  * it has started, and has at least LEFT_AT_LEAST seconds to go

	Maelstrom missions carry flags.flash (the board's "Maelstrom" banner),
	event missions flags.event or the "event" category.
--]]

local DangerSettings = require("scripts/settings/difficulty/danger_settings")

local Board = {}

local Flow, Services

Board.set_deps = function (deps)
	Flow, Services = deps.flow, deps.services
end

local DANGER_LEVELS = DangerSettings.danger_levels
local LEFT_AT_LEAST = 30
local WHITELIST = {
	common = true,
	event = true,
	maelstrom = true,
	story = true,
}

local B = mod:persistent_table("strategium_board", {
	missions = nil,
	refresh_at = nil,
})

Board.state = B

local function server_ms()
	local backend = Managers.backend
	local time = Managers.time

	if not backend or not time then
		return nil
	end

	local ok, ms = pcall(function ()
		return backend:get_server_time(time:time("main"))
	end)

	return ok and tonumber(ms) or nil
end

Board.server_ms = server_ms

-- The result of MissionBoardService.fetch.
Board.store = function (result)
	local missions = result and type(result.missions) == "table" and result.missions or nil
	local kept = missions and {}

	for _, mission in ipairs(missions or {}) do
		if type(mission) == "table" then
			kept[#kept + 1] = mission
		end
	end

	B.missions = kept
	B.refresh_at = result and tonumber(result.refreshAt) or nil
end

Board.clear = function ()
	B.missions = nil
	B.refresh_at = nil
end

Board.has_data = function ()
	return B.missions ~= nil
end

Board.is_maelstrom = function (mission)
	return mission.flags and mission.flags.flash and true or mission.category == "maelstrom"
end

Board.is_event = function (mission)
	return mission.flags and mission.flags.event and true or mission.category == "event"
end

Board.danger_of = function (mission)
	for i = 1, #DANGER_LEVELS do
		local level = DANGER_LEVELS[i]

		if level.challenge == mission.challenge and level.resistance == mission.resistance then
			return i
		end
	end

	return nil
end

local function exists_locally(mission)
	local ok, found = pcall(function ()
		local MissionTemplates = require("scripts/settings/mission/mission_templates")

		if not rawget(MissionTemplates, mission.map) then
			return false
		end

		if mission.circumstance then
			local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")

			return CircumstanceTemplates[mission.circumstance] ~= nil
		end

		return true
	end)

	return ok and found or false
end

-- The operative's unlock entry for a mission, the way the board resolves it.
local function unlock_entry(mission)
	local service = Managers.data_service and Managers.data_service.mission_board

	if not service then
		return nil
	end

	local ok, entry = pcall(function ()
		local data = service:get_filtered_missions_data()
		local by_category = data and data[mission.category]
		local raw = by_category and by_category[mission.map]
		local MissionBoard = require("scripts/backend/mission_board")

		return raw and MissionBoard.resolve_for_campaign(raw, mission.campaign) or raw
	end)

	return ok and entry or nil
end

-- now_ms: server time. max_danger: the operative's highest unlocked level.
Board.playable = function (mission, now_ms, max_danger)
	if type(mission) ~= "table" or not mission.id or not WHITELIST[mission.category] then
		return false
	end

	local danger = Board.danger_of(mission)

	if not danger or not max_danger or danger > max_danger then
		return false
	end

	local start, expiry = tonumber(mission.start), tonumber(mission.expiry)

	if not now_ms or start and now_ms < start or not expiry or expiry - now_ms < LEFT_AT_LEAST * 1000 then
		return false
	end

	if not exists_locally(mission) then
		return false
	end

	local entry = unlock_entry(mission)

	return entry ~= nil and entry.unlocked == true
end

-- The context every "can I play this" question needs: server time and the
-- operative's highest level, or nil while the operative's data isn't in.
local function context()
	if not B.missions or not Services or not Flow then
		return nil
	end

	local state = Services.state
	local cid = Services.character_id()

	if not cid or not state.journey_ready or state.journey_character ~= cid then
		return nil
	end

	local now_ms = server_ms()
	local max_danger = Flow.highest_unlocked(cid)

	if not now_ms or not max_danger then
		return nil
	end

	return now_ms, max_danger
end

-- Is there enough to answer "can I play this" (the board and the operative's
-- unlocks are in)?
Board.ready = function ()
	return context() ~= nil
end

-- The board holds a couple of hundred missions and several lines ask about
-- them every frame, so the playable ones are worked out at most once a
-- second (and again whenever the board, the operative or their level
-- changes).
local playable_cache = {
	key = nil,
	missions = {},
}

local function playable_now()
	local now_ms, max_danger = context()

	if not now_ms then
		return {}
	end

	local key = table.concat({
		tostring(B.missions),
		math.floor(now_ms / 1000),
		max_danger,
		tostring(Services.character_id()),
	}, "|")

	if playable_cache.key ~= key then
		local found = {}

		for _, mission in ipairs(B.missions) do
			if Board.playable(mission, now_ms, max_danger) then
				found[#found + 1] = mission
			end
		end

		playable_cache.key = key
		playable_cache.missions = found
	end

	return playable_cache.missions
end

-- Every playable mission that passes `filter`.
Board.list = function (filter)
	local found = {}

	for _, mission in ipairs(playable_now()) do
		if not filter or filter(mission) then
			found[#found + 1] = mission
		end
	end

	return found
end

Board.maelstrom_missions = function (danger)
	return Board.list(function (mission)
		return Board.is_maelstrom(mission) and (not danger or Board.danger_of(mission) == danger)
	end)
end

Board.event_missions = function ()
	return Board.list(Board.is_event)
end

-- Danger levels with at least one playable Maelstrom mission: a set and a
-- sorted list.
Board.maelstrom_dangers = function ()
	local set, list = {}, {}

	for _, mission in ipairs(Board.maelstrom_missions()) do
		local danger = Board.danger_of(mission)

		if danger and not set[danger] then
			set[danger] = true
			list[#list + 1] = danger
		end
	end

	table.sort(list)

	return set, list
end

-- One Maelstrom mission at the level, picked at random.
Board.pick_maelstrom = function (danger, random)
	local missions = Board.maelstrom_missions(danger)

	if #missions == 0 then
		return nil
	end

	return missions[(random or math.random)(#missions)]
end

-- The event mission closest to the level (the lower one on a tie).
Board.pick_event = function (danger)
	local best, best_distance, best_danger

	for _, mission in ipairs(Board.event_missions()) do
		local d = Board.danger_of(mission)
		local distance = math.abs(d - (danger or d))

		if not best or distance < best_distance or distance == best_distance and d < best_danger then
			best, best_distance, best_danger = mission, distance, d
		end
	end

	return best, best_danger
end

-- Seconds until a mission that hasn't started yet goes up on the board, else
-- until the board itself refreshes; nil when unknown.
Board.next_new_in = function ()
	local now_ms = server_ms()

	if not B.missions or not now_ms then
		return nil
	end

	local soonest

	for _, mission in ipairs(B.missions) do
		local start = tonumber(mission.start)

		if start and start > now_ms and (not soonest or start < soonest) then
			soonest = start
		end
	end

	soonest = soonest or B.refresh_at

	if not soonest or soonest <= now_ms then
		return nil
	end

	return (soonest - now_ms) / 1000
end

-- Should the board be fetched again? The fetch already lists the missions
-- that go up later (they become playable as their start passes), so only when
-- the board's own refresh time has passed.
Board.stale = function ()
	local now_ms = server_ms()

	return B.missions ~= nil and B.refresh_at ~= nil and now_ms ~= nil and now_ms >= B.refresh_at
end

local function localized(key)
	if not key then
		return nil
	end

	local ok, text = pcall(Localize, key)

	if ok and type(text) == "string" and text ~= "" and not string.find(text, "^<") then
		return text
	end

	return nil
end

-- A Maelstrom's description reads "Lights Out. Waves of Specialist Enemies.
-- Monstrous Specialists (Chance that Specialists become ...)." The names are
-- what matter at a glance: drop the bracketed explanations and list them.
local function modifier_names(text)
	if not text then
		return nil
	end

	local names = {}

	for sentence in string.gmatch((string.gsub(text, "%b()", "")), "[^%.]+") do
		local name = string.gsub(string.gsub(sentence, "^%s+", ""), "%s+$", "")

		if name ~= "" then
			names[#names + 1] = name
		end
	end

	return #names > 0 and table.concat(names, " · ") or text
end

Board.modifier_names = modifier_names

-- What the board shows for a mission (ViewElementMissionBoardObjectivesInfo):
--   name         its map's name
--   left         seconds it has left on the board
--   modifiers    its circumstance's description: for a Maelstrom, the list of
--                modifiers in the game's own words (the circumstance's title is
--                only a code name such as "Maelstrom Mission A-I-II")
--   title        that circumstance title
--   icon         the circumstance's mission board icon
Board.describe = function (mission)
	local name, ui

	pcall(function ()
		local MissionTemplates = require("scripts/settings/mission/mission_templates")
		local template = rawget(MissionTemplates, mission.map)

		name = template and localized(template.mission_name)
	end)

	if mission.circumstance and mission.circumstance ~= "default" then
		pcall(function ()
			local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")
			local template = CircumstanceTemplates[mission.circumstance]

			ui = template and template.ui
		end)
	end

	local now_ms = server_ms()
	local expiry = tonumber(mission.expiry)

	return {
		name = name or mission.map,
		left = now_ms and expiry and math.max(0, (expiry - now_ms) / 1000) or nil,
		modifiers = ui and modifier_names(localized(ui.description)) or nil,
		title = ui and localized(ui.display_name) or nil,
		icon = ui and (ui.mission_board_icon or ui.icon) or nil,
	}
end

return Board
