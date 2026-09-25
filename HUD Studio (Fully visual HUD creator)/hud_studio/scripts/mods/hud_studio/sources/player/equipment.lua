---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local LoadoutCache = mod:core(mod.hud_studio_player_loadout_cache, "sources/player/cache/loadout_cache")

local ChargeLevel = mod:core(mod.hud_studio_charge_level_fields, "sources/player/fields/equipment/charge_level")
local write_charge, write_charge_defaults = ChargeLevel.write, ChargeLevel.write_defaults
local Ammo = mod:core(mod.hud_studio_ammo_fields, "sources/player/fields/equipment/ammo")
local write_ammo, write_ammo_defaults = Ammo.write, Ammo.write_defaults
local Overheat = mod:core(mod.hud_studio_overheat_fields, "sources/player/fields/equipment/overheat")
local write_overheat, write_overheat_defaults = Overheat.write, Overheat.write_defaults
local WeaponSpecial = mod:core(mod.hud_studio_weapon_special, "sources/player/fields/equipment/weapon_special")
local write_weapon_special, write_weapon_special_defaults = WeaponSpecial.write, WeaponSpecial.write_defaults
local Reload = mod:core(mod.hud_studio_reload_fields, "sources/player/fields/equipment/reload")
local write_reload, write_reload_defaults = Reload.write, Reload.write_defaults

local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local MELEE_SLOT = WieldedSlot.MELEE
local RANGED_SLOT = WieldedSlot.RANGED

---@class VisualLoadoutExtension : EditorDoc
---@field weapon_template_from_slot fun(self: VisualLoadoutExtension, slot: string): table | nil

---@type PlayerField
local Field = {
	fields = {
		equipment = {

			melee_is_equipped = DataTypes.field("boolean", "whether the melee weapon is currently in hand"),
			ranged_is_equipped = DataTypes.field("boolean", "whether the ranged weapon is currently in hand"),

			melee_icon = DataTypes.field("material", " path of material to melee weapon icon"),
			melee_special_active = DataTypes.field("boolean", "whether melee weapon special is currently active"),
			melee_overheat_lockout = DataTypes.field("boolean", "whether melee weapon is currently in lockout state"),
			melee_overheats = DataTypes.field("boolean", "whether melee weapon can overheat"),
			melee_overheat_percent = DataTypes.field("%", "% melee weapon overheat"),
			melee_special_charges = DataTypes.field("integer", "number of currently available melee special charges"),
			melee_uses_special_charges = DataTypes.field("boolean", "does the melee weapon have special charges?"),
			melee_has_alternate_or_special_mode = DataTypes.field(
				"boolean",
				"whether melee weapon has an alternate mode toggle or special"
			),

			melee_special_charges_max = DataTypes.field("integer", "maximum number of melee special charges"),
			melee_special_charge_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the melee weapon regains its next special charge"
			),
			melee_special_thresholds_max = DataTypes.field(
				"integer",
				"the number of thresholds the melee special can cross"
			),
			melee_special_thresholds_current = DataTypes.field(
				"integer",
				"the currently crossed melee special threshold"
			),
			melee_special_has_thresholds = DataTypes.field(
				"boolean",
				"whether the melee weapon special can cross any thresholds"
			),
			progress_percent_to_melee_special_charge = DataTypes.field("%", "% to melee weapon's next special charge"),
			progress_percent_to_melee_special_charges = DataTypes.field("%", "% to melee weapon's max special charges"),
			ranged_icon = DataTypes.field("material", "path of material to ranged weapon icon"),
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
			ranged_overheat_lockout = DataTypes.field("boolean", "whether ranged weapon is currently in lockout state"),

			ranged_overheats = DataTypes.field("boolean", "whether ranged weapon can overheat"),

			ranged_overheat_percent = DataTypes.field("%", "% ranged weapon overheat"),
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

			charge_percent = DataTypes.field("%", "% charge of the action being held"),
			charge_max_percent = DataTypes.field("number", "% charge that counts as fully charged"),
			charge_is_active = DataTypes.field("boolean", "whether an action is charging up right now"),
			charge_is_full = DataTypes.field("boolean", "whether the charge-up has reached full"),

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
		},
	},
	sections = {
		{ id = "current", label = "Currently Equipped" },
		{ id = "charge", label = "Charge" },
		{ id = "special", label = "Special Charges / Alt Mode" },
		{ id = "overheat", label = "Overheat" },
		{ id = "icons", label = "Icons" },
		{ id = "ammo", label = "Reserve Ammo" },
		{ id = "mag", label = "Magazine" },
		{ id = "reload", label = "Reload" },
		{ id = "misc", label = "Misc." },
	},
	field_meta = {
		["equipment.melee_is_equipped"] = { section = "current" },
		["equipment.ranged_is_equipped"] = { section = "current" },
		["equipment.melee_icon"] = { section = "icons" },
		["equipment.ranged_icon"] = { section = "icons" },
		["equipment.melee_overheat_lockout"] = { section = "overheat" },
		["equipment.melee_overheat_percent"] = { section = "overheat" },
		["equipment.melee_overheats"] = { section = "overheat" },
		["equipment.ranged_overheat_lockout"] = { section = "overheat" },
		["equipment.ranged_overheat_percent"] = { section = "overheat" },
		["equipment.ranged_overheats"] = { section = "overheat" },
		["equipment.melee_special_active"] = { section = "special" },
		["equipment.melee_special_charges"] = { section = "special" },
		["equipment.melee_uses_special_charges"] = { section = "special" },
		["equipment.melee_has_alternate_or_special_mode"] = { section = "special" },
		["equipment.melee_special_charges_max"] = { section = "special" },
		["equipment.melee_special_charge_time_remaining_seconds"] = { section = "special" },
		["equipment.progress_percent_to_melee_special_charge"] = { section = "special" },
		["equipment.progress_percent_to_melee_special_charges"] = { section = "special" },
		["equipment.ranged_special_charge_time_remaining_seconds"] = { section = "special" },
		["equipment.progress_percent_to_ranged_special_charge"] = { section = "special" },
		["equipment.progress_percent_to_ranged_special_charges"] = { section = "special" },
		["equipment.ranged_special_active"] = { section = "special" },
		["equipment.ranged_special_charges"] = { section = "special" },
		["equipment.ranged_special_charges_max"] = { section = "special" },
		["equipment.ranged_uses_special_charges"] = { section = "special" },
		["equipment.ranged_has_alternate_or_special_mode"] = { section = "special" },
		["equipment.melee_special_thresholds_max"] = { section = "special" },
		["equipment.melee_special_thresholds_current"] = { section = "special" },
		["equipment.melee_special_has_thresholds"] = { section = "special" },
		["equipment.ranged_special_thresholds_max"] = { section = "special" },
		["equipment.ranged_special_thresholds_current"] = { section = "special" },
		["equipment.ranged_special_has_thresholds"] = { section = "special" },
		["equipment.ammo_rounds_remaining"] = { section = "ammo" },
		["equipment.ammo_rounds_remaining_percent"] = { section = "ammo" },
		["equipment.ammo_reserve_mags"] = { section = "ammo" },
		["equipment.ammo_reserve"] = { section = "ammo" },
		["equipment.ammo_reserve_percent"] = { section = "ammo" },
		["equipment.ammo_reserve_mag_remaining"] = { section = "mag" },
		["equipment.ammo_reserve_mag_remaining_percent"] = { section = "mag" },
		["equipment.ammo_mags_remaining"] = { section = "mag" },
		["equipment.ammo_mags_remaining_percent"] = { section = "mag" },
		["equipment.ammo_reserve_max"] = { section = "ammo" },
		["equipment.ranged_uses_ammo"] = { section = "ammo" },
		["equipment.charge_percent"] = { section = "charge" },
		["equipment.charge_max_percent"] = { section = "charge" },
		["equipment.charge_is_active"] = { section = "charge" },
		["equipment.charge_is_full"] = { section = "charge" },
		["equipment.is_reloading"] = { section = "reload" },
		["equipment.reload_total_time"] = { section = "reload" },
		["equipment.reload_time_remaining_seconds"] = { section = "reload" },
		["equipment.progress_percent_to_reload_finish"] = { section = "reload" },
		["equipment.reload_animation_total_time"] = { section = "reload" },
		["equipment.reload_animation_time_remaining_seconds"] = { section = "reload" },
		["equipment.progress_percent_to_reload_animation_finish"] = { section = "reload" },
		["equipment.ammo_mags_capacity"] = { section = "mag" },
		["equipment.ammo_mag_remaining"] = { section = "mag" },
		["equipment.ammo_mag_remaining_percent"] = { section = "mag" },
		["equipment.ammo_mag_max"] = { section = "mag" },
	},
	write = function(values, player, unit)
		values.equipment = values.equipment or {}
		local e = values.equipment

		local unit_data_system, visual_loadout_system =
			Player.extensions(unit, "unit_data_system", "visual_loadout_system")

		local item_melee = LoadoutCache.item(player, visual_loadout_system, MELEE_SLOT)
		local item_ranged = LoadoutCache.item(player, visual_loadout_system, RANGED_SLOT)

		e.melee_icon = item_melee and (item_melee.hud_icon or item_melee.icon)
		e.ranged_icon = item_ranged and (item_ranged.hud_icon or item_ranged.icon)

		if not unit or not unit_data_system then
			e.ranged_is_equipped = false
			e.melee_is_equipped = false

			write_weapon_special_defaults(e)
			write_ammo_defaults(e)
			write_charge_defaults(e)
			write_overheat_defaults(e)
			write_reload_defaults(e)

			return
		end

		local wielded_slot = WieldedSlot.read(unit_data_system)

		e.melee_is_equipped = wielded_slot == MELEE_SLOT
		e.ranged_is_equipped = wielded_slot == RANGED_SLOT

		local weapon_system, buff_system = Player.extensions(unit, "weapon_system", "buff_system")

		write_charge(e, unit_data_system)

		local melee_component = unit_data_system:read_component(MELEE_SLOT)
		local component_ranged = unit_data_system:read_component(RANGED_SLOT)

		write_overheat(e, MELEE_SLOT, melee_component, visual_loadout_system)
		write_overheat(e, RANGED_SLOT, component_ranged, visual_loadout_system)
		write_ammo(e, component_ranged)

		write_weapon_special(e, MELEE_SLOT, melee_component, visual_loadout_system, weapon_system)
		write_weapon_special(e, RANGED_SLOT, component_ranged, visual_loadout_system, weapon_system)

		local wielded_component = wielded_slot == RANGED_SLOT and component_ranged
			or wielded_slot == MELEE_SLOT and melee_component
			or nil

		write_reload(e, unit_data_system, wielded_slot, wielded_component, weapon_system, buff_system)

	end,
}

mod.hud_studio_player_equipment = Field
return Field
