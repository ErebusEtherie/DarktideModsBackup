---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_ammo then
	return mod.hud_studio_player_equipment_ammo
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Ammo = mod:core(mod.hud_studio_ammo_fields, "sources/player/fields/equipment/ammo")
local AmmoTint = mod:core(mod.hud_studio_player_ammo_tint, "sources/player/reads/ammo_tint")

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			ammo_rounds_remaining = DataTypes.field("integer", "number of rounds left in total"),
			ammo_rounds_remaining_percent = DataTypes.field("%", "% of total rounds remaining"),
			ammo_reserve_mags = DataTypes.field("number", "number of reserve magazines remaining as a fraction"),
			ammo_mags_capacity = DataTypes.field("integer", "maximum number of full magazines you can carry"),
			ammo_mag_remaining = DataTypes.field("integer", "number of rounds remaining in magazine"),
			ammo_mag_remaining_percent = DataTypes.field("%", "% of magazine rounds remaining"),
			ammo_mag_max = DataTypes.field("integer", "maximum number of rounds in magazine"),
			ammo_reserve = DataTypes.field("integer", "number of rounds remaining in reserve"),
			ammo_reserve_percent = DataTypes.field("%", "% of reserve rounds remaining"),
			ammo_reserve_mag_remaining = DataTypes.field(
				"number",
				"as ammo_mags_remaining, but only stepping on a reload rather than with every shot"
			),
			ammo_reserve_mag_remaining_percent = DataTypes.field(
				"%",
				"as ammo_mags_remaining_percent, but only stepping on a reload rather than with every shot"
			),
			ammo_mags_remaining = DataTypes.field(
				"number",
				"magazines worth of ammo left in total, current magazine included, as a fraction"
			),
			ammo_mags_remaining_percent = DataTypes.field("%", "% of the total magazine capacity still held"),
			ammo_reserve_max = DataTypes.field("integer", "maximum number of rounds held in reserve"),
			ranged_uses_ammo = DataTypes.field("boolean", "does the ranged weapon use ammo?"),
			ammo_color = DataTypes.field(
				"rgba",
				"the vanilla team panel's ammo icon tint: by total rounds left, grey for a weapon that uses no ammo"
			),
		},
	},
	field_meta = {
		["equipment.ammo_rounds_remaining"] = { section = "ammo" },
		["equipment.ammo_rounds_remaining_percent"] = { section = "ammo" },
		["equipment.ammo_reserve_mags"] = { section = "ammo" },
		["equipment.ammo_mags_capacity"] = { section = "mag" },
		["equipment.ammo_mag_remaining"] = { section = "mag" },
		["equipment.ammo_mag_remaining_percent"] = { section = "mag" },
		["equipment.ammo_mag_max"] = { section = "mag" },
		["equipment.ammo_reserve"] = { section = "ammo" },
		["equipment.ammo_reserve_percent"] = { section = "ammo" },
		["equipment.ammo_reserve_mag_remaining"] = { section = "mag" },
		["equipment.ammo_reserve_mag_remaining_percent"] = { section = "mag" },
		["equipment.ammo_mags_remaining"] = { section = "mag" },
		["equipment.ammo_mags_remaining_percent"] = { section = "mag" },
		["equipment.ammo_reserve_max"] = { section = "ammo" },
		["equipment.ranged_uses_ammo"] = { section = "ammo" },
		["equipment.ammo_color"] = { section = "ammo" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	local unit_data = unit and Player.extensions(unit, "unit_data_system")

	local ranged_component = unit_data and unit_data:read_component(WieldedSlot.RANGED)
	Ammo.write(e, ranged_component)

	if not ranged_component then
		e.ammo_color = nil
	elseif e.ranged_uses_ammo then
		e.ammo_color = AmmoTint.read(player, e.ammo_rounds_remaining, e.ammo_mag_max + e.ammo_reserve_max)
	else
		e.ammo_color = AmmoTint.NOT_IN_USE
	end
end

mod.hud_studio_player_equipment_ammo = Field
return Field
