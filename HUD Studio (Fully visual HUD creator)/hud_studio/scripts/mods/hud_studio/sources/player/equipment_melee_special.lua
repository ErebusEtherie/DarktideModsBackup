---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_melee_special then
	return mod.hud_studio_player_equipment_melee_special
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local WeaponSpecial = mod:core(mod.hud_studio_weapon_special, "sources/player/fields/equipment/weapon_special")

local player_extensions, write = mod.dl.player.extensions, WeaponSpecial.write
local MELEE_SLOT = WieldedSlot.MELEE

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			melee_special_active = DataTypes.boolean({ short = "Is melee weapon special active?" }),
			melee_special_charges = DataTypes.integer({
				short = "Available melee special charges",
			}),
			melee_uses_special_charges = DataTypes.boolean({
				short = "Does melee weapon use special charges?",
			}),
			melee_has_alternate_or_special_mode = DataTypes.boolean({
				short = "Does melee weapon have alternate mode or special?",
			}),
			melee_special_charges_max = DataTypes.integer({ short = "Max melee special charges" }),
			melee_special_charge_time_remaining_seconds = DataTypes.number({
				short = "Seconds until next melee special charge",
				long = "0 when full; 0 with no timer (kill/hit-fed charges, teammates' cooldown weapons)",
			}),
			melee_special_thresholds_max = DataTypes.integer({
				short = "Thresholds the melee special can cross",
			}),
			melee_special_thresholds_current = DataTypes.integer({
				short = "Last melee special threshold crossed",
				long = "0 when none crossed",
			}),
			melee_special_has_thresholds = DataTypes.boolean({
				short = "Can melee special cross thresholds?",
			}),
			progress_percent_to_melee_special_charge = DataTypes.percent({
				short = "% progress to next melee special charge",
				long = "100 when full; 0 with no timer",
			}),
			progress_percent_to_melee_special_charges = DataTypes.percent({
				short = "% progress to max melee special charges",
				long = "Includes the charge in flight; 100 when full",
			}),
		},
	},
	field_meta = {
		["equipment.melee_special_active"] = { section = "melee_special", label = mod:localize("special_active") },
		["equipment.melee_special_charges"] = { section = "melee_special", label = mod:localize("special_charges") },
		["equipment.melee_uses_special_charges"] = {
			section = "melee_special",
			label = mod:localize("uses_special_charges"),
		},
		["equipment.melee_has_alternate_or_special_mode"] = {
			section = "melee_special",
			label = mod:localize("has_alternate_or_special_mode"),
		},
		["equipment.melee_special_charges_max"] = {
			section = "melee_special",
			label = mod:localize("special_charges_max"),
		},
		["equipment.melee_special_charge_time_remaining_seconds"] = {
			section = "melee_special",
			label = mod:localize("special_charge_time_remaining_seconds"),
		},
		["equipment.melee_special_thresholds_max"] = {
			section = "melee_special",
			label = mod:localize("special_thresholds_max"),
		},
		["equipment.melee_special_thresholds_current"] = {
			section = "melee_special",
			label = mod:localize("special_thresholds_current"),
		},
		["equipment.melee_special_has_thresholds"] = {
			section = "melee_special",
			label = mod:localize("special_has_thresholds"),
		},
		["equipment.progress_percent_to_melee_special_charge"] = {
			section = "melee_special",
			label = mod:localize("progress_percent_to_special_charge"),
		},
		["equipment.progress_percent_to_melee_special_charges"] = {
			section = "melee_special",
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

		write(e, MELEE_SLOT, unit_data and unit_data:read_component(MELEE_SLOT), visual_loadout_system, weapon_system)
	end,
}

mod.hud_studio_player_equipment_melee_special = Field
return Field
