---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_profile_fields then
	return mod.hud_studio_profile_fields
end

local Player = mod.dl.player
local Profile = mod:core(mod.hud_studio_player_profile_read, "sources/player/reads/profile_read")
local ProgressionCache = mod:core(mod.hud_studio_progression_cache, "sources/player/cache/progression_cache")

local read_name, read_player_profile, read_account_id = Player.name, Player.profile, Player.account_id
local read_account, read_location, read_title = Profile.account, Profile.location, Profile.title
local progression_record = ProgressionCache.record

local title_item_of = setmetatable({}, { __mode = "k" })

---@class ProfileFields : FieldWriter
local ProfileFields = {}

---@param out table
local function write_defaults_local(out)
	out.name, out.account_name, out.platform_icon, out.location = nil, nil, nil, nil
	title_item_of[out] = nil
	out.title, out.title_color = nil, nil
	out.level, out.total_level, out.true_level = nil, nil, nil
	out.extra_levels, out.prestige, out.havoc_rank = 0, 0, 0
end

ProfileFields.write_defaults = write_defaults_local

---@param out table
---@param player DL_PlayerObject | nil
---@param time_now number | nil
function ProfileFields.write(out, player, time_now)

	if not player then
		return write_defaults_local(out)
	end

	local player_name = read_name(player) or nil
	out.name = player_name

	local player_profile = read_player_profile(player)
	local character_id = player_profile and player_profile.character_id
	local account_id = read_account_id(player)
	local level = player_profile and player_profile.current_level or nil
	out.account_name, out.platform_icon = read_account(account_id, time_now or 0)

	out.location = read_location(player)

	local loadout = player_profile and player_profile.loadout
	local title_item = loadout and loadout.slot_character_title or nil
	if title_item ~= title_item_of[out] then
		title_item_of[out] = title_item
		out.title, out.title_color = read_title(player_profile, title_item)
	end

	local progression = nil
	if character_id and player_name and player.is_human_controlled and player:is_human_controlled() then
		progression = progression_record(character_id, account_id, level)
	end

	out.level = progression and progression.level or level
	out.total_level = progression and progression.total_level or level
	out.extra_levels = progression and progression.extra_levels or 0
	out.prestige = progression and progression.prestige or 0
	out.havoc_rank = progression and progression.havoc_rank or 0

	out.true_level = progression and progression.total_level or level
end

mod.hud_studio_profile_fields = ProfileFields

return ProfileFields
