---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_ranged_overheat then
	return mod.hud_studio_player_equipment_ranged_overheat
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Overheat = mod:core(mod.hud_studio_overheat_fields, "sources/player/fields/equipment/overheat")

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			ranged_overheat_lockout = DataTypes.field("boolean", "whether ranged weapon is currently in lockout state"),
			ranged_overheats = DataTypes.field("boolean", "whether ranged weapon can overheat"),
			ranged_overheat_percent = DataTypes.field("%", "% ranged weapon overheat"),
		},
	},
	field_meta = {
		["equipment.ranged_overheat_lockout"] = { section = "overheat" },
		["equipment.ranged_overheats"] = { section = "overheat" },
		["equipment.ranged_overheat_percent"] = { section = "overheat" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	local unit_data, visual_loadout_system
	if unit then
		unit_data, visual_loadout_system = Player.extensions(unit, "unit_data_system", "visual_loadout_system")
	end

	Overheat.write(
		e,
		WieldedSlot.RANGED,
		unit_data and unit_data:read_component(WieldedSlot.RANGED),
		visual_loadout_system
	)
end

mod.hud_studio_player_equipment_ranged_overheat = Field
return Field
