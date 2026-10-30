---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_ranged_special then
	return mod.hud_studio_player_equipment_ranged_special
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local WeaponSpecial = mod:core(mod.hud_studio_weapon_special, "sources/player/fields/equipment/weapon_special")

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			ranged_special_thresholds_max = DataTypes.field(
				"integer",
				"the number of thresholds the ranged special can cross"
			),
			ranged_special_thresholds_current = DataTypes.field(
				"integer",
				"the currently crossed ranged special threshold"
			),
			ranged_special_has_thresholds = DataTypes.field(
				"boolean",
				"whether the ranged weapon special can cross any thresholds"
			),
			ranged_special_active = DataTypes.field("boolean", "whether ranged weapon special is currently active"),
			ranged_special_charges = DataTypes.field("integer", "number of currently available ranged special charges"),
			ranged_special_charges_max = DataTypes.field("integer", "maximum number of ranged special charges"),
			ranged_special_charge_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the ranged weapon regains its next special charge"
			),
			progress_percent_to_ranged_special_charge = DataTypes.field(
				"%",
				"% to the ranged weapon's next special charge"
			),
			progress_percent_to_ranged_special_charges = DataTypes.field(
				"%",
				"% to the ranged weapon's max special charges"
			),
			ranged_uses_special_charges = DataTypes.field("boolean", "ranged weapon use special charges?"),
			ranged_has_alternate_or_special_mode = DataTypes.field(
				"boolean",
				"whether ranged weapon has an alternate mode toggle"
			),
		},
	},
	field_meta = {
		["equipment.ranged_special_thresholds_max"] = { section = "special" },
		["equipment.ranged_special_thresholds_current"] = { section = "special" },
		["equipment.ranged_special_has_thresholds"] = { section = "special" },
		["equipment.ranged_special_active"] = { section = "special" },
		["equipment.ranged_special_charges"] = { section = "special" },
		["equipment.ranged_special_charges_max"] = { section = "special" },
		["equipment.ranged_special_charge_time_remaining_seconds"] = { section = "special" },
		["equipment.progress_percent_to_ranged_special_charge"] = { section = "special" },
		["equipment.progress_percent_to_ranged_special_charges"] = { section = "special" },
		["equipment.ranged_uses_special_charges"] = { section = "special" },
		["equipment.ranged_has_alternate_or_special_mode"] = { section = "special" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	local unit_data, visual_loadout_system, weapon_system
	if unit then
		unit_data, visual_loadout_system, weapon_system =
			Player.extensions(unit, "unit_data_system", "visual_loadout_system", "weapon_system")
	end

	WeaponSpecial.write(
		e,
		WieldedSlot.RANGED,
		unit_data and unit_data:read_component(WieldedSlot.RANGED),
		visual_loadout_system,
		weapon_system
	)
end

mod.hud_studio_player_equipment_ranged_special = Field
return Field
