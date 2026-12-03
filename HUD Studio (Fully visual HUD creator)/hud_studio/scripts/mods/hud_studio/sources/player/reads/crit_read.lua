---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_crit_read then
	return mod.hud_studio_player_crit_read
end

local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local CriticalStrike = mod:original_require("scripts/utilities/attack/critical_strike")
local player_extensions, read_wielded_slot = mod.dl.player.extensions, WieldedSlot.read
local critical_strike_chance = CriticalStrike.chance
local MELEE_SLOT, RANGED_SLOT = WieldedSlot.MELEE, WieldedSlot.RANGED

local EMPTY_TABLE = {}

---@class CritRead
local CritRead = {}

---@param player DL_PlayerObject
---@param unit Unit
---@return number chance  0..1
function CritRead.chance(player, unit)
	local weapon_extension = player_extensions(unit, "weapon_system")
	local buff_extension = player_extensions(unit, "buff_system")
	if not weapon_extension or not weapon_extension.weapon_handling_template or not buff_extension then
		return 0
	end

	local wielded_slot = read_wielded_slot(player_extensions(unit, "unit_data_system"))
	local is_melee = wielded_slot == MELEE_SLOT
	local is_ranged = wielded_slot == RANGED_SLOT

	if buff_extension:has_keyword("prevent_critical_strike") then
		return 0
	end
	if
		buff_extension:has_keyword("guaranteed_critical_strike")
		or (is_ranged and buff_extension:has_keyword("guaranteed_ranged_critical_strike"))
		or (is_melee and buff_extension:has_keyword("guaranteed_melee_critical_strike"))
	then
		return 1
	end

	local weapon_handling_template = weapon_extension:weapon_handling_template() or EMPTY_TABLE
	return critical_strike_chance(player, weapon_handling_template, is_ranged, is_melee, false)
end

mod.hud_studio_player_crit_read = CritRead

return CritRead
