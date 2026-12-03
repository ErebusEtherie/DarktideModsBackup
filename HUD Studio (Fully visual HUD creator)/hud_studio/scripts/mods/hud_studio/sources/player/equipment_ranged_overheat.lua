---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_ranged_overheat then
	return mod.hud_studio_player_equipment_ranged_overheat
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Overheat = mod:core(mod.hud_studio_overheat_fields, "sources/player/fields/equipment/overheat")

local player_extensions, write = mod.dl.player.extensions, Overheat.write
local RANGED_SLOT = WieldedSlot.RANGED

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			ranged_overheat_lockout = DataTypes.boolean({
				short = "Is ranged weapon in overheat lockout?",
			}),
			ranged_overheats = DataTypes.boolean({ short = "Can ranged weapon overheat?" }),
			ranged_overheat_percent = DataTypes.percent({ short = "% ranged weapon overheat" }),
		},
	},
	field_meta = {
		["equipment.ranged_overheat_lockout"] = { section = "overheat" },
		["equipment.ranged_overheats"] = { section = "overheat" },
		["equipment.ranged_overheat_percent"] = { section = "overheat" },
	},
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		local unit_data, visual_loadout_system
		if unit then
			unit_data, visual_loadout_system = player_extensions(unit, "unit_data_system", "visual_loadout_system")
		end

		write(e, RANGED_SLOT, unit_data and unit_data:read_component(RANGED_SLOT), visual_loadout_system)
	end,
}

mod.hud_studio_player_equipment_ranged_overheat = Field
return Field
