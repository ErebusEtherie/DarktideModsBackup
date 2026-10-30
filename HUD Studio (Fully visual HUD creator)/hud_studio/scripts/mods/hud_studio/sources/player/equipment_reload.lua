---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment_reload then
	return mod.hud_studio_player_equipment_reload
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Reload = mod:core(mod.hud_studio_reload_fields, "sources/player/fields/equipment/reload")

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			is_reloading = DataTypes.field("boolean", "whether the wielded weapon is reloading right now"),
			reload_total_time = DataTypes.field(
				"number",
				"seconds from the start of a reload until the ammo is in the magazine; 0 when not reloading"
			),
			reload_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the ammo is in the magazine; 0 when not reloading"
			),
			progress_percent_to_reload_finish = DataTypes.field(
				"%",
				"% of the way to the ammo being in the magazine; 0 when not reloading"
			),
			reload_animation_total_time = DataTypes.field(
				"number",
				"seconds the whole reload animation will take; 0 when the weapon cannot reload"
			),
			reload_animation_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds left on the reload animation in progress; 0 when not reloading"
			),
			progress_percent_to_reload_animation_finish = DataTypes.field(
				"%",
				"% of the reload animation in progress completed; 0 when not reloading"
			),
			progress_percent_to_full_reload = DataTypes.field(
				"%",
				"% of the way to a full magazine across a whole reload, shotgun shells included; 0 when not reloading"
			),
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
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	local unit_data = unit and Player.extensions(unit, "unit_data_system")
	if not unit_data then
		Reload.write_defaults(e)
		return
	end

	local wielded_slot = WieldedSlot.read(unit_data)
	local wielded_component = (wielded_slot == WieldedSlot.RANGED or wielded_slot == WieldedSlot.MELEE)
			and unit_data:read_component(wielded_slot)
		or nil
	local weapon_system, buff_system = Player.extensions(unit, "weapon_system", "buff_system")
	Reload.write(e, unit_data, wielded_slot, wielded_component, weapon_system, buff_system)
end

mod.hud_studio_player_equipment_reload = Field
return Field
