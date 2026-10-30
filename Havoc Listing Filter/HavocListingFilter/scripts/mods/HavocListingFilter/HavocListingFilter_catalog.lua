-- Builds the list of filterable Havoc missions / themes / modifiers from the live game
-- settings, so new missions and modifiers show up in the options menu without code changes.
-- Loaded once from the localization file (DMF loads localization -> data -> script).
local mod = get_mod("HavocListingFilter")

local HavocSettings = require("scripts/settings/havoc_settings")
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")

-- Fallback English names, used only if the game's Localize() isn't usable yet at mod load.
-- Normally every name comes from the game's own strings, in the player's language.
local FALLBACK_NAMES = {
	toxic_gas = "Pox Gas",
	darkness = "Power Outage",
	ventilation_purge = "Ventilation Purge",
	mutator_havoc_rotten_armor = "Rotten Armour",
	spillway = "Spillway",
}

local function _localize(loc_key, fallback)
	if loc_key and rawget(_G, "Localize") then
		local ok, text = pcall(Localize, loc_key)

		if ok and type(text) == "string" and text ~= "" and not text:find("^<") then
			return text
		end
	end

	return fallback
end

local function _prettify(key)
	return (key:gsub("^mutator_havoc_", ""):gsub("^mutator_", ""):gsub("_", " "):gsub("^%l", string.upper))
end

local function _sorted_by_name(entries)
	table.sort(entries, function (a, b)
		return a.name < b.name
	end)

	return entries
end

local catalog = {
	missions = {},
	themes = {},
	modifiers = {},
	-- circumstance key -> theme key, so a theme can be detected from the circumstance list too
	theme_by_circumstance = {},
}

-- Missions. The real Havoc mission pool lives on the server (orders arrive with
-- blueprint.template.id already chosen); HavocSettings.missions only feeds a local/dev order
-- generator and is stale (no Spillway). So offer every regular objective mission, plus anything
-- in the local pools, as a superset of what the server can pick.
local seen_missions = {}

local function _add_mission(mission_key)
	if seen_missions[mission_key] then
		return
	end

	seen_missions[mission_key] = true

	local template = MissionTemplates[mission_key]
	local fallback = FALLBACK_NAMES[mission_key] or _prettify(mission_key)

	catalog.missions[#catalog.missions + 1] = {
		key = mission_key,
		setting_id = "mission_" .. mission_key,
		name = _localize(template and template.mission_name, fallback),
	}
end

for mission_key, template in pairs(MissionTemplates) do
	if template.game_mode_name == "coop_complete_objective" then
		_add_mission(mission_key)
	end
end

for _, pool in pairs(HavocSettings.missions or {}) do
	for _, mission_key in ipairs(pool) do
		_add_mission(mission_key)
	end
end

-- Themes (Pox Gas, Power Outage, Ventilation Purge).
for _, theme_key in ipairs(HavocSettings.themes or {}) do
	local theme_circumstances = HavocSettings.circumstances_per_theme and HavocSettings.circumstances_per_theme[theme_key] or {}
	local first_circumstance = theme_circumstances[1] and CircumstanceTemplates[theme_circumstances[1]]
	local loc_key = first_circumstance and first_circumstance.ui and first_circumstance.ui.display_name

	for _, circumstance_key in pairs(theme_circumstances) do
		catalog.theme_by_circumstance[circumstance_key] = theme_key
	end

	catalog.themes[#catalog.themes + 1] = {
		key = theme_key,
		setting_id = "theme_" .. theme_key,
		name = _localize(loc_key, FALLBACK_NAMES[theme_key] or _prettify(theme_key)),
	}
end

-- "The Emperor's Fading Light" I / II: rank-based difficulty steps every Havoc listing carries,
-- so filtering on them is meaningless.
local EXCLUDED_MODIFIERS = {
	mutator_increased_difficulty = true,
	mutator_highest_difficulty = true,
}

-- Modifiers: every circumstance defined in the havoc circumstance template file.
local havoc_circumstances = require("scripts/settings/circumstance/templates/havoc_circumstance_template")

for circumstance_key, template in pairs(havoc_circumstances) do
	if not EXCLUDED_MODIFIERS[circumstance_key] then
		local loc_key = template.ui and template.ui.display_name

		catalog.modifiers[#catalog.modifiers + 1] = {
			key = circumstance_key,
			setting_id = "modifier_" .. circumstance_key,
			name = _localize(loc_key, FALLBACK_NAMES[circumstance_key] or _prettify(circumstance_key)),
		}
	end
end

_sorted_by_name(catalog.missions)
_sorted_by_name(catalog.modifiers)

mod.catalog = catalog

return catalog
