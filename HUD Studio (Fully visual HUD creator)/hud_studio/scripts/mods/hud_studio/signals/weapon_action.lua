---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_signals_weapon_action then
	return mod.hud_studio_signals_weapon_action
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")
local Ammo = mod:original_require("scripts/utilities/ammo")

---@type table<string, string>
local START_SIGNAL = {
	sweep = "melee_attack",
	push = "push",
	toggle_special = "weapon_special",
	toggle_special_with_block = "weapon_special",
	activate_special = "weapon_special",
	ranged_load_special = "weapon_special",
	reload_state = "reload_started",
	reload_shotgun = "reload_started",
	vent_warp_charge = "peril_vented",
	vent_overheat = "overheat_vented",
	flamer_gas = "ranged_attack",
	flamer_gas_burst = "ranged_attack",
	chain_lightning = "ranged_attack",
	spawn_projectile = "ranged_attack",
	trigger_explosion = "ranged_attack",
}

---@type table<string, true>
local RANGED_SLOT_ONLY = {
	spawn_projectile = true,
	trigger_explosion = true,
}

---@type SignalFeed
local WeaponAction = {
	fields = {
		attack = {
			ranged_attack = DataTypes.field("boolean", "once per shot that leaves the ranged weapon"),
			melee_attack = DataTypes.field("boolean", "once per melee swing as it starts, hit or miss"),
			heavy_attack = DataTypes.field("boolean", "once per heavy melee swing as it starts, hit or miss"),
			push = DataTypes.field("boolean", "once per push as it starts"),
			weapon_special = DataTypes.field("boolean", "once per weapon special action as it starts"),
			reload_started = DataTypes.field("boolean", "once per reload as it starts"),
			reload_finished = DataTypes.field("boolean", "once per reload that put ammo in; a cancelled reload does not count"),
			round_loaded = DataTypes.field("boolean", "once per round loaded by a weapon that reloads one round at a time"),
			peril_vented = DataTypes.field("boolean", "once per peril vent as it starts"),
			overheat_vented = DataTypes.field("boolean", "once per heat vent as it starts"),
		},
	},
	field_meta = {
		["attack.ranged_attack"] = { label = "Ranged Attack" },
		["attack.melee_attack"] = { label = "Melee Attack" },
		["attack.heavy_attack"] = { label = "Heavy Attack" },
		["attack.push"] = { label = "Push" },
		["attack.weapon_special"] = { label = "Weapon Special" },
		["attack.reload_started"] = { label = "Reload Started" },
		["attack.reload_finished"] = { label = "Reload Finished" },
		["attack.round_loaded"] = { label = "Single Round Loaded" },
		["attack.peril_vented"] = { label = "Peril Vented" },
		["attack.overheat_vented"] = { label = "Overheat Vented" },
	},
}

---@param action_settings table
---@return boolean
local function is_heavy(action_settings)
	local sweeps = action_settings.sweeps
	local damage_profile = action_settings.damage_profile or (sweeps and sweeps[1] and sweeps[1].damage_profile)
	return damage_profile ~= nil and damage_profile.melee_attack_strength == "heavy"
end

---@param slot SignalSlot
---@param clock number
local function read_actions(slot, clock)
	local unit_data = ScriptUnit.has_extension(slot.unit, "unit_data_system")
	if not unit_data then
		return
	end
	local fired_at = slot.fired_at

	local weapon_action = unit_data:read_component("weapon_action")
	local action_name, start_t = weapon_action.current_action_name, weapon_action.start_t
	local new_action = action_name ~= slot.last_action_name or start_t ~= slot.last_action_start_t

	local shots = unit_data:read_component("action_shoot").num_shots_fired
	if shots > slot.last_shots or (new_action and shots > 0) then
		fired_at.ranged_attack = clock
	end
	slot.last_shots = shots

	if slot.reloading then
		local magazine = Ammo.current_ammo_in_clips(unit_data:read_component("slot_secondary"))
		if magazine > slot.reload_magazine then
			if slot.reloading_per_shell then
				slot.reload_loaded = true
				fired_at.round_loaded = clock
			else
				fired_at.reload_finished = clock
			end
		end
		slot.reload_magazine = magazine
	end

	if not new_action then
		return
	end
	slot.last_action_name, slot.last_action_start_t = action_name, start_t
	local weapon_template = action_name ~= "none" and WeaponTemplates[weapon_action.template_name]
	local action_settings = weapon_template and weapon_template.actions[action_name]
	local kind = action_settings and action_settings.kind
	local signal = START_SIGNAL[kind]
	if RANGED_SLOT_ONLY[kind] and WieldedSlot.read(unit_data) ~= WieldedSlot.RANGED then
		signal = nil
	end

	local was_reloading = slot.reloading
	local reloading = signal == "reload_started"
	slot.reloading = reloading
	if reloading then
		slot.reloading_per_shell = kind == "reload_shotgun"
		if was_reloading then
			return
		end
		slot.reload_magazine = Ammo.current_ammo_in_clips(unit_data:read_component("slot_secondary"))
	elseif slot.reload_loaded then
		slot.reload_loaded = false
		fired_at.reload_finished = clock
	end
	if not signal then
		return
	end
	fired_at[signal] = clock
	if signal == "melee_attack" and is_heavy(action_settings) then
		fired_at.heavy_attack = clock
	end
end

---@param slot SignalSlot
function WeaponAction.watch(slot)
	slot.weapon_action_watched = true
end

---@param slot SignalSlot
---@param clock number
function WeaponAction.sample(slot, clock)
	if slot.weapon_action_watched and slot.unit then
		pcall(read_actions, slot, clock)
	end
end

mod.hud_studio_signals_weapon_action = WeaponAction
return WeaponAction
