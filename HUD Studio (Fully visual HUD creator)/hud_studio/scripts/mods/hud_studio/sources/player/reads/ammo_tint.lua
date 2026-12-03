---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_ammo_tint then
	return mod.hud_studio_player_ammo_tint
end

local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")

local math_ceil = math.ceil

local FULL = UIHudSettings.color_tint_ammo_full
local LOW = UIHudSettings.color_tint_ammo_low
local MEDIUM = UIHudSettings.color_tint_ammo_medium
local HIGH = UIHudSettings.color_tint_ammo_high

---@class AmmoTint
local AmmoTint = {}

AmmoTint.NOT_IN_USE = UIHudSettings.color_tint_ammo_not_in_use

---@param player DL_PlayerObject | nil
---@param current number
---@param maximum number
---@return number[] color   { a, r, g, b }
function AmmoTint.read(player, current, maximum)
	if maximum <= 0 or (player and player.is_human_controlled and not player:is_human_controlled()) then
		return FULL
	end

	local status = math_ceil(current / maximum / (1 / 3))
	if status <= 0 then
		return HIGH
	elseif status <= 1 then
		return MEDIUM
	elseif status <= 2 then
		return LOW
	end
	return FULL
end

mod.hud_studio_player_ammo_tint = AmmoTint
return AmmoTint
