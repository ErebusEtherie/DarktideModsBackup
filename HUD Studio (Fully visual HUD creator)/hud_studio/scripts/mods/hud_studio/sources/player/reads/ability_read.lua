---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_ability_read then
	return mod.hud_studio_player_ability_read
end

local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")

local pcall, type, next, pairs, rawget = pcall, type, next, pairs, rawget
local player_profile, buff_list, buff_find_by_name, buff_remaining, clamp =
	mod.dl.player.profile, Buff.list, Buff.find_by_name, Buff.remaining, math.clamp

---@class DL_AbilityExtension
---@field equipped_abilities fun(self: DL_AbilityExtension): table<string, table>
---@field get_ability_resource_regen_progress fun(self: DL_AbilityExtension, ability_id: string): number  0..1 toward the next charge
---@field is_ability_resource_regen_paused fun(self: DL_AbilityExtension, ability_id: string): boolean
---@field missing_ability_resource_until_next_charge fun(self: DL_AbilityExtension, ability_id: string): number, number  resource (seconds of regen) missing, and as 0..1
---@field max_ability_resource fun(self: DL_AbilityExtension, ability_id: string): number
---@field remaining_ability_charges fun(self: DL_AbilityExtension, ability_id: string): integer
---@field max_ability_charges fun(self: DL_AbilityExtension, ability_id: string): integer
---@field ability_enabled fun(self: DL_AbilityExtension, ability_id: string): boolean

---@class AbilityRead
local Ability = {}

local PLAYER_ABILITIES_PATH = "scripts/settings/ability/player_abilities/player_abilities"
local ARCHETYPE_TALENTS_PATH = "scripts/settings/ability/archetype_talents/archetype_talents"

---@type table<table, { id: string, group: string | nil, talent_key: string | nil, name_loc: string | nil }> | nil
local identities = nil

---@return table<table, table>
local function ability_identities()
	if identities then
		return identities
	end

	local built = {}

	local ok_abilities, PlayerAbilities = pcall(mod.original_require, mod, PLAYER_ABILITIES_PATH)
	if not ok_abilities or type(PlayerAbilities) ~= "table" then
		return built
	end

	for ability_key, config in pairs(PlayerAbilities) do
		if type(config) == "table" then
			built[config] = { id = ability_key, group = config.ability_group }
		end
	end

	local ok_talents, ArchetypeTalents = pcall(mod.original_require, mod, ARCHETYPE_TALENTS_PATH)
	if not ok_talents or type(ArchetypeTalents) ~= "table" then
		return built
	end
	identities = built

	for _, archetype_talents in pairs(ArchetypeTalents) do
		if type(archetype_talents) == "table" then
			for talent_key, talent in pairs(archetype_talents) do
				local player_ability = type(talent) == "table" and talent.player_ability or nil
				local config = type(player_ability) == "table" and player_ability.ability or nil
				local identity = type(config) == "table" and identities[config] or nil

				if identity and (not identity.talent_key or talent_key < identity.talent_key) then
					identity.talent_key = talent_key
					identity.name_loc = talent.display_name
				end
			end
		end
	end

	return identities
end

---@type table<table, table<string, table>>
local abilities_by_profile = setmetatable({}, { __mode = "k" })

local CHARACTER_SHEET_PATH = "scripts/utilities/character_sheet"
---@type table | nil
local CharacterSheet = nil

---@param profile table
---@return table<string, table>   ability_type -> PlayerAbilities config
local function profile_abilities(profile)
	local cached = abilities_by_profile[profile]
	if cached then
		return cached
	end

	if not CharacterSheet then
		local ok, sheet = pcall(mod.original_require, mod, CHARACTER_SHEET_PATH)
		CharacterSheet = ok and type(sheet) == "table" and sheet or nil
	end

	local configs = {}
	local archetype = profile.archetype
	if not CharacterSheet or type(profile.talents) ~= "table" or type(archetype) ~= "table" then

		return configs
	end

	local loadout = {}
	local ok = pcall(CharacterSheet.class_loadout, profile, loadout, false, profile.talents, true)
	if ok then
		configs.combat_ability = loadout.combat_ability
		configs.grenade_ability = loadout.grenade_ability
	end

	if next(configs) then
		abilities_by_profile[profile] = configs
	end

	return configs
end

---@param ext DL_AbilityExtension
---@param method string
---@param ability_id string
---@return any | nil
local function call(ext, method, ability_id)
	local fn = ext[method]
	if not fn then
		return nil
	end
	local ok, result = pcall(fn, ext, ability_id)
	return ok and result or nil
end

---@param ext DL_AbilityExtension | nil
---@param ability_id string
---@param player DL_PlayerObject | nil
---@return table | nil
function Ability.config(ext, ability_id, player)
	local config = nil
	if ext then
		local equipped = call(ext, "equipped_abilities", ability_id)
		config = type(equipped) == "table" and equipped[ability_id] or nil
	end
	if not config then
		local profile = player and player_profile(player) or nil
		config = profile and profile_abilities(profile)[ability_id] or nil
	end
	return config
end

---@param config table | nil
---@return { id: string, group: string | nil, talent_key: string | nil, name_loc: string | nil } | nil
function Ability.identity(config)
	return config and ability_identities()[config] or nil
end

---@param ext DL_AbilityExtension
---@param ability_id string
---@return integer charges, integer max_charges
function Ability.charges(ext, ability_id)
	return call(ext, "remaining_ability_charges", ability_id) or 0, call(ext, "max_ability_charges", ability_id) or 0
end

---@param ext DL_AbilityExtension
---@param ability_id string
---@return number | nil progress
---@return boolean | nil paused
function Ability.regen(ext, ability_id)
	local progress = call(ext, "get_ability_resource_regen_progress", ability_id)

	local paused = call(ext, "is_ability_resource_regen_paused", ability_id)
	if paused then
		progress = 0
	end
	return progress, paused
end

local FLAT_REGEN_KEYS = {
	combat_ability = "combat_ability_resource_flat_regen",
	grenade_ability = "grenade_ability_resource_flat_regen",
}
local REGEN_MODIFIER_KEYS = {
	combat_ability = "combat_ability_resource_regen_modifier",
	grenade_ability = "grenade_ability_resource_regen_modifier",
}

---@param ext DL_AbilityExtension
---@param config table
---@param ability_id string
---@return number
local function regen_per_second(ext, config, ability_id)
	local rate = config.resource_regen_per_second or 0
	local percent = config.resource_regen_percent_per_second
	if percent then
		rate = rate + (call(ext, "max_ability_resource", ability_id) or 0) * percent
	end

	local buff_extension = rawget(ext, "_buff_extension")
	local stat_buffs = buff_extension and buff_extension:stat_buffs()
	if stat_buffs and FLAT_REGEN_KEYS[ability_id] then
		rate = (rate + (stat_buffs[FLAT_REGEN_KEYS[ability_id]] or 0))
			* (stat_buffs[REGEN_MODIFIER_KEYS[ability_id]] or 1)
	end
	return rate
end

local VETERAN_STANCE_BUFFS = {
	"veteran_combat_ability_stance_master",
	"veteran_combat_ability_stance_master_increased_duration",
}

---@param config table
---@return string | string[] | nil
local function stance_buff(config)
	local tweak_data = config.ability_template_tweak_data
	local buff_to_add = tweak_data and tweak_data.buff_to_add
	if buff_to_add then
		return buff_to_add
	end
	return config.ability_group == "volley_fire_stance" and VETERAN_STANCE_BUFFS or nil
end

---@param unit Unit
---@param tracking_buff string | string[]
---@return number | nil progress  1 -> 0 as the ability runs out, nil when no tracked buff is up
---@return number | nil seconds
local function active_duration(unit, tracking_buff)
	local buffs = buff_list(unit)
	if not buffs then
		return nil
	end

	local buff_instance = nil
	if type(tracking_buff) == "table" then
		for i = 1, #tracking_buff do
			buff_instance = buff_instance or buff_find_by_name(buffs, tracking_buff[i])
		end
	else
		buff_instance = buff_find_by_name(buffs, tracking_buff)
	end
	if not buff_instance then
		return nil
	end

	return buff_remaining(buff_instance)
end

---@param ext DL_AbilityExtension
---@param unit Unit
---@param ability_id string
---@param config table | nil
---@param paused boolean | nil   from Ability.regen
---@return boolean is_active
---@return number active_progress_percent
---@return number active_seconds
function Ability.active(ext, unit, ability_id, config, paused)

	local pause_settings = config and config.pause_cooldown_settings
	local is_active = paused == true and pause_settings ~= nil and call(ext, "ability_enabled", ability_id) == true

	local tracking_buff
	if pause_settings then
		tracking_buff = is_active and pause_settings.duration_tracking_buff
	else
		tracking_buff = config and stance_buff(config)
	end
	if tracking_buff then
		local ok, active_progress, active_seconds = pcall(active_duration, unit, tracking_buff)
		if ok and active_progress then
			return true, clamp(active_progress, 0, 1) * 100, active_seconds
		end
	end
	return is_active, 0, 0
end

---@param ext DL_AbilityExtension
---@param config table | nil
---@param ability_id string
---@return number
function Ability.seconds_to_next_charge(ext, config, ability_id)
	local missing = call(ext, "missing_ability_resource_until_next_charge", ability_id) or 0
	local rate = config and regen_per_second(ext, config, ability_id) or 0
	return rate > 0 and missing / rate or 0
end

Ability.identities = ability_identities

mod.hud_studio_player_ability_read = Ability
return Ability
