---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_ability_read then
	return mod.hud_studio_player_ability_read
end

local Player = mod.dl.player
local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")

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

---@param out table
---@param config table | nil
function Ability.apply_config(out, config)

	local identity = config and ability_identities()[config] or nil
	out.id = identity and identity.id or nil
	out.group = identity and identity.group or nil
	out.talent_key = identity and identity.talent_key or nil
	out.name_loc = identity and identity.name_loc or nil

	out.icon = config and config.hud_icon or nil
	out.icon_mask = config and config.hud_icon_mask or nil
	out.icon_ramp = config and config.hud_icon_ramp or nil

	out.inventory_item_name = config and config.inventory_item_name or nil

	out.icon_frame = config and config.hud_icon_frame or nil
	out.icon_frame_glow = config and config.hud_icon_frame_glow or nil
	out.icon_frame_glow_spin = config and config.hud_icon_frame_glow_spin or nil

	return config
end

---@param ext DL_AbilityExtension | nil
---@param ability_id string
---@param player DL_PlayerObject | nil
---@return table | nil
local function resolve_config(ext, ability_id, player)
	local config = nil
	if ext then
		local equipped = call(ext, "equipped_abilities", ability_id)
		config = type(equipped) == "table" and equipped[ability_id] or nil
	end
	if not config then
		local profile = player and Player.profile(player) or nil
		config = profile and profile_abilities(profile)[ability_id] or nil
	end
	return config
end

---@param unit Unit | nil
---@param ability_id string
---@param out table | nil
---@param player DL_PlayerObject | nil
---@return table out, table | nil config
function Ability.read_config(unit, ability_id, out, player)
	out = out or {}
	local ext = unit and Player.extensions(unit, "ability_system") or nil
	local config = resolve_config(ext, ability_id, player)
	Ability.apply_config(out, config)
	return out, config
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
		rate = (rate + (stat_buffs[FLAT_REGEN_KEYS[ability_id]] or 0)) * (stat_buffs[REGEN_MODIFIER_KEYS[ability_id]] or 1)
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
	local buffs = Buff.list(unit)
	if not buffs then
		return nil
	end

	local buff_instance = nil
	if type(tracking_buff) == "table" then
		for i = 1, #tracking_buff do
			buff_instance = buff_instance or Buff.find_by_name(buffs, tracking_buff[i])
		end
	else
		buff_instance = Buff.find_by_name(buffs, tracking_buff)
	end
	if not buff_instance then
		return nil
	end

	return Buff.remaining(buff_instance)
end

---@param unit Unit | nil                 the player's live unit, or nil when dead/absent
---@param ability_id string               "combat_ability" | "grenade_ability"
---@param out table | nil                 previous per-slot table for this field, or nil
---@param player DL_PlayerObject | nil    the slot's occupant, for the no-unit profile fallback
---@return table
function Ability.read(unit, ability_id, out, player)
	out = out or {}

	---@type DL_AbilityExtension | nil
	local ext = unit and Player.extensions(unit, "ability_system") or nil
	if not ext then

		local config = resolve_config(nil, ability_id, player)
		Ability.apply_config(out, config)

		local known = config ~= nil
		out.progress_percent_to_next_charge = known and 100 or 0
		out.progress_percent_to_max_charges = known and 100 or 0
		out.cooldown_seconds_to_next_charge = 0
		out.charges, out.max_charges = 0, 0
		out.has_cooldown = false
		out.is_ready = false
		out.is_active = false
		out.active_progress_percent, out.active_seconds = 0, 0
		return out
	end

	local config = resolve_config(ext, ability_id, player)

	Ability.apply_config(out, config)

	out.charges = call(ext, "remaining_ability_charges", ability_id) or 0
	out.max_charges = call(ext, "max_ability_charges", ability_id) or 0

	out.has_cooldown = config ~= nil and not config.only_uses_charges

	local progress = call(ext, "get_ability_resource_regen_progress", ability_id)

	local paused = call(ext, "is_ability_resource_regen_paused", ability_id)
	if paused then
		progress = 0
	end

	local pause_settings = config and config.pause_cooldown_settings
	out.is_active = paused == true and pause_settings ~= nil and call(ext, "ability_enabled", ability_id) == true
	out.active_progress_percent, out.active_seconds = 0, 0

	local tracking_buff
	if pause_settings then
		tracking_buff = out.is_active and pause_settings.duration_tracking_buff
	else
		tracking_buff = config and stance_buff(config)
	end
	if tracking_buff then
		local ok, active_progress, active_seconds = pcall(active_duration, unit, tracking_buff)
		if ok and active_progress then
			out.is_active = true
			out.active_progress_percent = math.clamp(active_progress, 0, 1) * 100
			out.active_seconds = active_seconds
		end
	end

	if progress == nil then
		out.cooldown_seconds_to_next_charge = 0
		out.progress_percent_to_next_charge = 100
		out.progress_percent_to_max_charges = 100
	else
		out.progress_percent_to_next_charge = math.clamp(progress, 0, 1) * 100

		local missing = call(ext, "missing_ability_resource_until_next_charge", ability_id) or 0
		local rate = config and regen_per_second(ext, config, ability_id) or 0
		out.cooldown_seconds_to_next_charge = rate > 0 and missing / rate or 0

		if out.charges and out.max_charges and out.max_charges > 0 then
			out.progress_percent_to_max_charges =
				math.clamp(((out.charges + progress) / out.max_charges) * 100, 0, 100)
		else
			out.progress_percent_to_max_charges = 100
		end
	end

	out.is_ready = out.charges and out.charges ~= 0

	return out
end

Ability.identities = ability_identities

mod.hud_studio_player_ability_read = Ability
return Ability
