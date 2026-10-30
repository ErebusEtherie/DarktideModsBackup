---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_charge then
	return mod.hud_studio_player_equipment_charge
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local ChargeLevel = mod:core(mod.hud_studio_charge_level_fields, "sources/player/fields/equipment/charge_level")

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			charge_percent = DataTypes.field("%", "% charge of the action being held"),
			charge_max_percent = DataTypes.field("number", "% charge that counts as fully charged"),
			charge_is_active = DataTypes.field("boolean", "whether an action is charging up right now"),
			charge_is_full = DataTypes.field("boolean", "whether the charge-up has reached full"),
		},
	},
	field_meta = {
		["equipment.charge_percent"] = { section = "charge" },
		["equipment.charge_max_percent"] = { section = "charge" },
		["equipment.charge_is_active"] = { section = "charge" },
		["equipment.charge_is_full"] = { section = "charge" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	ChargeLevel.write(e, unit and Player.extensions(unit, "unit_data_system"))
end

mod.hud_studio_player_equipment_charge = Field
return Field
