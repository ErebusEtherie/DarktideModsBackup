---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_ranged_special then
	return mod.hud_studio_player_equipment_ranged_special
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local WeaponSpecial = mod:core(mod.hud_studio_weapon_special, "sources/player/fields/equipment/weapon_special")

local player_extensions, write = mod.dl.player.extensions, WeaponSpecial.write
local RANGED_SLOT = WieldedSlot.RANGED

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			ranged_special_thresholds_max = DataTypes.integer({
				short = "Thresholds the ranged special can cross",
			}),
			ranged_special_thresholds_current = DataTypes.integer({
				short = "Last ranged special threshold crossed",
				long = "0 when none crossed",
			}),
			ranged_special_has_thresholds = DataTypes.boolean({
				short = "Can ranged special cross thresholds?",
			}),
			ranged_special_active = DataTypes.boolean({
				short = "Is ranged weapon special active?",
			}),
			ranged_special_charges = DataTypes.integer({
				short = "Available ranged special charges",
			}),
			ranged_special_charges_max = DataTypes.integer({
				short = "Max ranged special charges",
			}),
			ranged_special_charge_time_remaining_seconds = DataTypes.number({
				short = "Seconds until next ranged special charge",
				long = "0 when full; 0 with no timer (kill/hit-fed charges, teammates' cooldown weapons)",
			}),
			progress_percent_to_ranged_special_charge = DataTypes.percent({
				short = "% progress to next ranged special charge",
				long = "100 when full; 0 with no timer",
			}),
			progress_percent_to_ranged_special_charges = DataTypes.percent({
				short = "% progress to max ranged special charges",
				long = "Includes the charge in flight; 100 when full",
			}),
			ranged_uses_special_charges = DataTypes.boolean({
				short = "Does ranged weapon use special charges?",
			}),
			ranged_has_alternate_or_special_mode = DataTypes.boolean({
				short = "Does ranged weapon have alternate mode or special?",
			}),
		},
	},
	field_meta = {
		["equipment.ranged_special_active"] = { section = "ranged_special", label = mod:localize("special_active") },
		["equipment.ranged_special_charges"] = { section = "ranged_special", label = mod:localize("special_charges") },
		["equipment.ranged_uses_special_charges"] = {
			section = "ranged_special",
			label = mod:localize("uses_special_charges"),
		},
		["equipment.ranged_has_alternate_or_special_mode"] = {
			section = "ranged_special",
			label = mod:localize("has_alternate_or_special_mode"),
		},
		["equipment.ranged_special_charges_max"] = {
			section = "ranged_special",
			label = mod:localize("special_charges_max"),
		},
		["equipment.ranged_special_charge_time_remaining_seconds"] = {
			section = "ranged_special",
			label = mod:localize("special_charge_time_remaining_seconds"),
		},
		["equipment.ranged_special_thresholds_max"] = {
			section = "ranged_special",
			label = mod:localize("special_thresholds_max"),
		},
		["equipment.ranged_special_thresholds_current"] = {
			section = "ranged_special",
			label = mod:localize("special_thresholds_current"),
		},
		["equipment.ranged_special_has_thresholds"] = {
			section = "ranged_special",
			label = mod:localize("special_has_thresholds"),
		},
		["equipment.progress_percent_to_ranged_special_charge"] = {
			section = "ranged_special",
			label = mod:localize("progress_percent_to_special_charge"),
		},
		["equipment.progress_percent_to_ranged_special_charges"] = {
			section = "ranged_special",
			label = mod:localize("progress_percent_to_special_charges"),
		},
	},
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		local unit_data, visual_loadout_system, weapon_system
		if unit then
			unit_data, visual_loadout_system, weapon_system =
				player_extensions(unit, "unit_data_system", "visual_loadout_system", "weapon_system")
		end

		write(e, RANGED_SLOT, unit_data and unit_data:read_component(RANGED_SLOT), visual_loadout_system, weapon_system)
	end,
}

mod.hud_studio_player_equipment_ranged_special = Field
return Field
