---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_source_localize then
	return mod.hud_studio_source_localize
end

local Localize = {}

---@type table<string, string|false>
local cache = {}

local cache_language = nil

local language_checked_at = -math.huge
local LANGUAGE_RECHECK_SECONDS = 1

local generation = 0

local time_now = mod.dl.time.now
local string_byte = string.byte
local string_find = string.find
local type = type

---@return string | nil
local function current_language()
	local managers = rawget(_G, "Managers")
	local localization = managers and managers.localization or nil
	if not localization or not localization.language then
		return nil
	end
	local ok, language = pcall(localization.language, localization)
	return ok and language or nil
end

local function refresh_language()
	local time = time_now()
	if time - language_checked_at >= LANGUAGE_RECHECK_SECONDS then
		language_checked_at = time
		local language = current_language()
		if language ~= cache_language then
			cache_language = language
			cache = {}
			generation = generation + 1
		end
	end
end

---@return integer
function Localize.generation()
	refresh_language()
	return generation
end

---@param id string | nil
---@return string | nil
function Localize.game(id)
	if type(id) ~= "string" or id == "" then
		return nil
	end

	refresh_language()

	local cached = cache[id]
	if cached ~= nil then
		return cached or nil
	end

	local _G = _G
	local value = nil
	local managers = rawget(_G, "Managers")

	if _G.Localize then
		value = _G.Localize(id)
	elseif managers and managers.localization then
		value = managers.localization:localize(id)
	end

	if type(value) ~= "string" or value == "" then
		cache[id] = false
		return nil
	end

	if string_byte(value) == 60 and (value == ("<" .. id .. ">") or string_find(value, '<unlocalized "', 1, true) == 1) then
		cache[id] = false
		return nil
	end

	cache[id] = value
	return value
end

mod.hud_studio_source_localize = Localize
return Localize
