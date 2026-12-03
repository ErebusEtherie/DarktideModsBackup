---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_wielded then
	return mod.hud_studio_player_equipment_wielded
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local player_extensions, read = mod.dl.player.extensions, WieldedSlot.read
local MELEE_SLOT, RANGED_SLOT = WieldedSlot.MELEE, WieldedSlot.RANGED

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			melee_is_equipped = DataTypes.boolean({ short = "Is melee weapon in hand?" }),
			ranged_is_equipped = DataTypes.boolean({ short = "Is ranged weapon in hand?" }),
		},
	},
	field_meta = {
		["equipment.melee_is_equipped"] = { section = "current" },
		["equipment.ranged_is_equipped"] = { section = "current" },
	},
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		local unit_data = unit and player_extensions(unit, "unit_data_system")
		local wielded_slot = unit_data and read(unit_data)
		e.melee_is_equipped = wielded_slot == MELEE_SLOT
		e.ranged_is_equipped = wielded_slot == RANGED_SLOT
	end,
}

mod.hud_studio_player_equipment_wielded = Field
return Field
