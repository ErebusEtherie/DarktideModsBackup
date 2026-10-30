---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_profile then
	return mod.hud_studio_player_profile
end

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local SynRead = mod:core(mod.hud_studio_player_syn_read, "sources/player/reads/state_your_name_read")
local TlRead = mod:core(mod.hud_studio_player_tl_read, "sources/player/reads/true_level_read")
local ProgressionCache = mod:core(mod.hud_studio_progression_cache, "sources/player/cache/progression_cache")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")

local ProfileUtils = require("scripts/utilities/profile_utils")
local RaritySettings = require("scripts/settings/item/rarity_settings")
local PresenceSettings = require("scripts/settings/presence/presence_settings")

local title_item_of = setmetatable({}, { __mode = "k" })

local PRESENCE_OF_GAME_MODE = {
	hub = "hub",
	hub_singleplay = "hub",
	prologue_hub = "hub",
	shooting_range = "training_grounds",
	training_grounds = "training_grounds",
	prologue = "onboarding",
}

---@param player DL_PlayerObject
---@return string|nil
local function location(player)
	local presence = player.presence_name and player:presence_name()
	if not presence then
		local game_mode_name = mod.dl.gameplay.game_mode_name()
		presence = game_mode_name and (PRESENCE_OF_GAME_MODE[game_mode_name] or "mission")
	end
	local settings = presence and PresenceSettings.settings[presence]
	return settings and Localize.game(settings.hud_localization) or nil
end

local ACCOUNT_NAME_SECONDS = 5

---@type table<string, string|false>
local account_names = {}
---@type table<string, string|false>
local account_icons = {}
---@type table<string, number>
local account_names_at = {}

---@param account_id string
---@return string|false name  false when the game has no name for the account
---@return string|false icon  the platform glyph (Steam, Xbox, PlayStation, cross-network), false when none
local function read_account(account_id)
	local social = Managers.data_service and Managers.data_service.social
	local info = social and social:get_player_info_by_account_id(account_id)

	local name = info and info:user_display_name(false, true)
	if type(name) ~= "string" then
		return false, false
	end

	local icon = info:platform_icon()
	icon = type(icon) == "string" and icon:gsub("{#.-}", "") or false

	name = name:gsub("#%d%d%d%d$", "")
	return name ~= "" and name ~= "N/A" and name or false, icon ~= "" and icon
end

---@param account_id string|nil
---@param time_now number
---@return string|nil name
---@return string|nil icon
local function account(account_id, time_now)
	if not account_id or account_id == "" then
		return nil
	end
	local read_at = account_names_at[account_id]
	if not read_at or time_now - read_at >= ACCOUNT_NAME_SECONDS then
		account_names_at[account_id] = time_now

		local ok, name, icon = pcall(read_account, account_id)
		account_names[account_id] = ok and name or false
		account_icons[account_id] = ok and icon or false
	end
	return account_names[account_id] or nil, account_icons[account_id] or nil
end

---@type PlayerField
local Field = {
	fields = {
		profile = {
			name = DataTypes.field("string", "character name of player in this slot"),
			account_name = DataTypes.field(
				"string",
				"platform account name of the player in this slot (Steam persona, Xbox gamertag); nil for a bot"
			),
			platform_icon = DataTypes.field(
				"string",
				"icon glyph of the platform the player in this slot plays on (Steam, Xbox, PlayStation, or the cross-network one); nil for a bot"
			),
			syn_display_name = DataTypes.field("string", "character name with State Your Name's formatting"),
			tl_display_name = DataTypes.field("string", "character name with True Level's level suffix"),
			level = DataTypes.field("integer", "[0..30|nil] character level, clamped at the level cap"),
			total_level = DataTypes.field("integer", "character level including levels earned past the cap"),
			extra_levels = DataTypes.field("integer", "levels earned past the level cap"),
			prestige = DataTypes.field("integer", "number of times total XP covers the entire level track"),
			havoc_rank = DataTypes.field("integer", "[0..40] highest Havoc rank reached in the current cadence"),
			title = DataTypes.field("string", "the character title this player has equipped, nil when none"),
			title_color = DataTypes.field(
				"rgba",
				"the title's rarity colour (the desaturated variant the game tints titles with); nil for no title or a title with no rarity"
			),
			location = DataTypes.field(
				"string",
				"where the player is, as the game names it: Mourningstar, mission, Psykhanium... (a party member elsewhere reports their own)"
			),
		},
	},
	sections = {
		{ id = "name", label = "Name" },
		{ id = "levels", label = "Levels" },
		{ id = "title", label = "Title" },
		{ id = "location", label = "Location" },
		{ id = "mods", label = "Mods" },
	},
	field_meta = {
		["profile.name"] = { section = "name" },
		["profile.account_name"] = { section = "name" },
		["profile.platform_icon"] = { section = "name" },
		["profile.syn_display_name"] = { section = "mods" },
		["profile.tl_display_name"] = { section = "mods" },
		["profile.level"] = { section = "levels" },
		["profile.extra_levels"] = { section = "levels" },
		["profile.total_level"] = { section = "levels" },
		["profile.prestige"] = { section = "levels" },
		["profile.havoc_rank"] = { section = "levels" },
		["profile.title"] = { section = "title" },
		["profile.title_color"] = { section = "title" },
		["profile.location"] = { section = "location" },
	},
	write = function(values, player, unit, time_now)
		local profile = values.profile or {}
		values.profile = profile
		local player_name = player and Player.name(player) or nil
		profile.name = player_name

		local player_profile = player and Player.profile(player)
		local character_id = player_profile and player_profile.character_id
		local account_id = player and Player.account_id(player)
		local level = player_profile and player_profile.current_level or nil
		profile.account_name, profile.platform_icon = account(account_id, time_now or 0)

		profile.location = player and location(player) or nil

		local loadout = player_profile and player_profile.loadout
		local title_item = loadout and loadout.slot_character_title or nil
		if title_item ~= title_item_of[profile] then
			title_item_of[profile] = title_item

			local ok, title = false, nil
			if title_item then
				ok, title = pcall(ProfileUtils.character_title_no_color, player_profile)
			end
			profile.title = ok and title ~= "" and title or nil
			local rarity = title_item and title_item.rarity
			local rarity_settings = profile.title and rarity and rarity > 0 and RaritySettings[rarity]

			profile.title_color = rarity_settings and rarity_settings.color_desaturated or nil
		end

		local progression = nil
		if
			not (player_profile and character_id)
			or not player_name
			or not (player.is_human_controlled and player:is_human_controlled())
		then
			profile.syn_display_name = player_name
			profile.tl_display_name = player_name
			profile.level = level
			profile.total_level = level
			profile.extra_levels = nil
			profile.prestige = nil
			profile.havoc_rank = nil
		else
			profile.syn_display_name = SynRead.read(player, character_id, player_name, time_now)
			profile.tl_display_name = TlRead.read(character_id, player_name, time_now)
			progression = ProgressionCache.record(character_id, account_id, level)
		end

		profile.level = progression and progression.level or level
		profile.total_level = progression and progression.total_level or level
		profile.extra_levels = progression and progression.extra_levels or 0
		profile.prestige = progression and progression.prestige or 0
		profile.havoc_rank = progression and progression.havoc_rank or 0

		profile.true_level = progression and progression.total_level or level
	end,
}

mod.hud_studio_player_profile = Field
return Field
