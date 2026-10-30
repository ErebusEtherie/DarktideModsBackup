---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_crit then
	return mod.hud_studio_player_crit
end

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local CriticalStrike = mod:original_require("scripts/utilities/attack/critical_strike")

local EMPTY_TABLE = {}

---@param player DL_PlayerObject
---@param unit Unit
---@return number chance  0..1
local function read_chance(player, unit)
	local weapon_extension = Player.extensions(unit, "weapon_system")
	local buff_extension = Player.extensions(unit, "buff_system")
	if not weapon_extension or not weapon_extension.weapon_handling_template or not buff_extension then
		return 0
	end

	local wielded_slot = WieldedSlot.read(Player.extensions(unit, "unit_data_system"))
	local is_melee = wielded_slot == WieldedSlot.MELEE
	local is_ranged = wielded_slot == WieldedSlot.RANGED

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
	return CriticalStrike.chance(player, weapon_handling_template, is_ranged, is_melee, false)
end

---@type PlayerField
local Field = {
	fields = {
		status = {
			crit_chance_percent = DataTypes.local_field("%", "% critical strike chance with the wielded weapon"),
		},
	},
	sections = {
		{ id = "combat", label = "Combat" },
	},
	field_meta = {
		["status.crit_chance_percent"] = { section = "combat" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local status = values.status or {}
	values.status = status

	if not unit or not player then
		status.crit_chance_percent = 0
		return
	end

	local ok, chance = pcall(read_chance, player, unit)
	status.crit_chance_percent = ok and chance and chance * 100 or 0
end

mod.hud_studio_player_crit = Field
return Field
