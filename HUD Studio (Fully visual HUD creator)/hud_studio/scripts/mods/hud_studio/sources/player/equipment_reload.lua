---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_reload then
	return mod.hud_studio_player_equipment_reload
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Reload = mod:core(mod.hud_studio_reload_fields, "sources/player/fields/equipment/reload")

local player_extensions, write, write_defaults = mod.dl.player.extensions, Reload.write, Reload.write_defaults
local read_wielded_slot = WieldedSlot.read
local MELEE_SLOT, RANGED_SLOT = WieldedSlot.MELEE, WieldedSlot.RANGED

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			is_reloading = DataTypes.boolean({ short = "Is wielded weapon reloading?" }),
			reload_total_time = DataTypes.number({
				short = "Total seconds until ammo is in magazine",
				long = "From reload start; answers while idle too; 0 when the weapon can't reload",
			}),
			reload_time_remaining_seconds = DataTypes.number({
				short = "Seconds until ammo is in magazine",
				long = "0 when not reloading",
			}),
			progress_percent_to_reload_finish = DataTypes.percent({
				short = "% progress to ammo in magazine",
				long = "0 when not reloading",
			}),
			reload_animation_total_time = DataTypes.number({
				short = "Total seconds of reload animation",
				long = "Answers while idle too; 0 when the weapon can't reload",
			}),
			reload_animation_time_remaining_seconds = DataTypes.number({
				short = "Seconds left on reload animation",
				long = "0 when not reloading",
			}),
			progress_percent_to_reload_animation_finish = DataTypes.percent({
				short = "% progress through reload animation",
				long = "0 when not reloading",
			}),
			progress_percent_to_full_reload = DataTypes.percent({
				short = "% progress to full magazine",
				long = "Across a whole reload, shotgun shells included; 0 when not reloading",
			}),
		},
	},
	field_meta = {
		["equipment.is_reloading"] = { section = "reload" },
		["equipment.reload_total_time"] = { section = "reload" },
		["equipment.reload_time_remaining_seconds"] = { section = "reload" },
		["equipment.progress_percent_to_reload_finish"] = { section = "reload" },
		["equipment.reload_animation_total_time"] = { section = "reload" },
		["equipment.reload_animation_time_remaining_seconds"] = { section = "reload" },
		["equipment.progress_percent_to_reload_animation_finish"] = { section = "reload" },
		["equipment.progress_percent_to_full_reload"] = { section = "misc" },
	},
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		local unit_data = unit and player_extensions(unit, "unit_data_system")
		if not unit_data then
			write_defaults(e)
			return
		end

		local wielded_slot = read_wielded_slot(unit_data)
		local wielded_component = (wielded_slot == RANGED_SLOT or wielded_slot == MELEE_SLOT)
				and unit_data:read_component(wielded_slot)
			or nil
		local weapon_system, buff_system = player_extensions(unit, "weapon_system", "buff_system")
		write(e, unit_data, wielded_slot, wielded_component, weapon_system, buff_system)
	end,
}

mod.hud_studio_player_equipment_reload = Field
return Field
