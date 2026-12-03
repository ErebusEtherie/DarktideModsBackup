---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_profile_read then
	return mod.hud_studio_player_profile_read
end

local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")

local ProfileUtils = require("scripts/utilities/profile_utils")
local RaritySettings = require("scripts/settings/item/rarity_settings")
local PresenceSettings = require("scripts/settings/presence/presence_settings")

local character_title_no_color, game_mode_name = ProfileUtils.character_title_no_color, mod.dl.gameplay.game_mode_name
local localize, presence_settings = Localize.game, PresenceSettings.settings
local pcall, type = pcall, type

local PRESENCE_OF_GAME_MODE = {
	hub = "hub",
	hub_singleplay = "hub",
	prologue_hub = "hub",
	shooting_range = "training_grounds",
	training_grounds = "training_grounds",
	prologue = "onboarding",
}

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

---@class ProfileRead
local Profile = {}

---@param player DL_PlayerObject
---@return string|nil
function Profile.location(player)
	local presence = player.presence_name and player:presence_name()
	if not presence then
		local mode_name = game_mode_name()
		presence = mode_name and (PRESENCE_OF_GAME_MODE[mode_name] or "mission")
	end
	local settings = presence and presence_settings[presence]
	return settings and localize(settings.hud_localization) or nil
end

---@param account_id string|nil
---@param time_now number
---@return string|nil name
---@return string|nil icon
function Profile.account(account_id, time_now)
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

---@param player_profile table | nil
---@param title_item table | nil   the profile's slot_character_title item
---@return string|nil title
---@return table|nil title_color
function Profile.title(player_profile, title_item)
	if not title_item then
		return nil, nil
	end

	local ok, title = pcall(character_title_no_color, player_profile)
	title = ok and title ~= "" and title or nil
	local rarity = title_item.rarity
	local rarity_settings = title and rarity and rarity > 0 and RaritySettings[rarity]

	return title, rarity_settings and rarity_settings.color_desaturated or nil
end

mod.hud_studio_player_profile_read = Profile
return Profile
