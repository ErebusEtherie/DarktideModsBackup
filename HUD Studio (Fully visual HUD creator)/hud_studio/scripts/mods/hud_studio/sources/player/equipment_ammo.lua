---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_ammo then
	return mod.hud_studio_player_equipment_ammo
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Ammo = mod:core(mod.hud_studio_ammo_fields, "sources/player/fields/equipment/ammo")
local AmmoTint = mod:core(mod.hud_studio_player_ammo_tint, "sources/player/reads/ammo_tint")

local player_extensions, write, read_tint = mod.dl.player.extensions, Ammo.write, AmmoTint.read
local RANGED_SLOT, AMMO_NOT_IN_USE_COLOR = WieldedSlot.RANGED, AmmoTint.NOT_IN_USE

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			ammo_rounds_remaining = DataTypes.integer({
				short = "Total rounds left",
				long = "Magazine + reserve",
			}),
			ammo_rounds_remaining_percent = DataTypes.percent({ short = "% of total rounds left" }),
			ammo_reserve_mags = DataTypes.number({
				short = "Reserve magazines left, as a fraction",
			}),
			ammo_mags_capacity = DataTypes.integer({ short = "Max full magazines carried" }),
			ammo_mag_remaining = DataTypes.integer({ short = "Rounds left in magazine" }),
			ammo_mag_remaining_percent = DataTypes.percent({ short = "% of magazine rounds left" }),
			ammo_mag_max = DataTypes.integer({ short = "Max rounds in magazine" }),
			ammo_reserve = DataTypes.integer({ short = "Rounds left in reserve" }),
			ammo_reserve_percent = DataTypes.percent({ short = "% of reserve rounds left" }),
			ammo_reserve_mag_remaining = DataTypes.number({
				short = "Magazines left, stepping on reload",
				long = "As ammo_mags_remaining, but steps on a reload, not with every shot",
			}),
			ammo_reserve_mag_remaining_percent = DataTypes.percent({
				short = "% of magazines left, stepping on reload",
				long = "As ammo_mags_remaining_percent, but steps on a reload, not with every shot",
			}),
			ammo_mags_remaining = DataTypes.number({
				short = "Total magazines left, as a fraction",
				long = "Current magazine included",
			}),
			ammo_mags_remaining_percent = DataTypes.percent({
				short = "% of total magazine capacity left",
			}),
			ammo_reserve_max = DataTypes.integer({ short = "Max rounds in reserve" }),
			ranged_uses_ammo = DataTypes.boolean({ short = "Does ranged weapon use ammo?" }),
			ammo_color = DataTypes.argb({
				short = "Vanilla team panel's ammo icon tint",
				long = "By total rounds left; grey when the weapon uses no ammo; nil with no weapon",
			}),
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
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		local unit_data = unit and player_extensions(unit, "unit_data_system")

		local ranged_component = unit_data and unit_data:read_component(RANGED_SLOT)
		write(e, ranged_component)

		if not ranged_component then
			e.ammo_color = nil
		elseif e.ranged_uses_ammo then
			e.ammo_color = read_tint(player, e.ammo_rounds_remaining, e.ammo_mag_max + e.ammo_reserve_max)
		else
			e.ammo_color = AMMO_NOT_IN_USE_COLOR
		end
	end,
}

mod.hud_studio_player_equipment_ammo = Field
return Field
