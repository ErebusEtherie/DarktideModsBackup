---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_charge then
	return mod.hud_studio_player_equipment_charge
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local ChargeLevel = mod:core(mod.hud_studio_charge_level_fields, "sources/player/fields/equipment/charge_level")

local player_extensions, write = mod.dl.player.extensions, ChargeLevel.write

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			charge_percent = DataTypes.percent({
				short = "% charge of held action",
				long = "0 when nothing is charging",
			}),
			charge_max_percent = DataTypes.number({
				short = "% charge counted as fully charged",
				long = "Usually 100; 100 for teammates and when nothing is charging",
			}),
			charge_is_active = DataTypes.boolean({ short = "Is an action charging up?" }),
			charge_is_full = DataTypes.boolean({ short = "Has the charge-up reached full?" }),
		},
	},
	field_meta = {
		["equipment.charge_percent"] = { section = "charge" },
		["equipment.charge_max_percent"] = { section = "charge" },
		["equipment.charge_is_active"] = { section = "charge" },
		["equipment.charge_is_full"] = { section = "charge" },
	},
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		write(e, unit and player_extensions(unit, "unit_data_system"))
	end,
}

mod.hud_studio_player_equipment_charge = Field
return Field
