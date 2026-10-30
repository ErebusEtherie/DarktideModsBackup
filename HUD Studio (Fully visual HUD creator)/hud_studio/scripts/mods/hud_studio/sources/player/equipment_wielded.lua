---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_wielded then
	return mod.hud_studio_player_equipment_wielded
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			melee_is_equipped = DataTypes.field("boolean", "whether the melee weapon is currently in hand"),
			ranged_is_equipped = DataTypes.field("boolean", "whether the ranged weapon is currently in hand"),
		},
	},
	field_meta = {
		["equipment.melee_is_equipped"] = { section = "current" },
		["equipment.ranged_is_equipped"] = { section = "current" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	local unit_data = unit and Player.extensions(unit, "unit_data_system")
	local wielded_slot = unit_data and WieldedSlot.read(unit_data)
	e.melee_is_equipped = wielded_slot == WieldedSlot.MELEE
	e.ranged_is_equipped = wielded_slot == WieldedSlot.RANGED
end

mod.hud_studio_player_equipment_wielded = Field
return Field
