---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_combat_read then
	return mod.hud_studio_player_state_combat_read
end

local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")

local has_extension = ScriptUnit.has_extension

local ATTACK_ACTION_KINDS = {
	sweep = true,
	windup = true,
	push = true,
	melee_explosive = true,
	shoot_hit_scan = true,
	shoot_pellets = true,
	shoot_projectile = true,
	spawn_projectile = true,
	throw_grenade = true,
	weapon_throw = true,
	charge = true,
	charge_ammo = true,
	chain_lightning = true,
	flamer_gas = true,
	flamer_gas_burst = true,
	damage_target = true,
	overload_charge = true,
	overload_explosion = true,
	trigger_explosion = true,
}

---@class StateCombatRead
local StateCombatRead = {}

---@param unit Unit
---@return boolean attacking, boolean blocking, boolean aiming, boolean invisible
function StateCombatRead.read(unit)
	local buff_extension = has_extension(unit, "buff_system")
	local invisible = buff_extension ~= nil and buff_extension:has_keyword("invisible") == true

	local unit_data = has_extension(unit, "unit_data_system")
	if not unit_data then
		return false, false, false, invisible
	end

	local attacking = false
	local weapon_action = unit_data:read_component("weapon_action")
	local action_name = weapon_action and weapon_action.current_action_name or "none"
	if action_name ~= "none" then
		local weapon_template = WeaponTemplates[weapon_action.template_name]
		local action_settings = weapon_template and weapon_template.actions[action_name]
		attacking = action_settings ~= nil and ATTACK_ACTION_KINDS[action_settings.kind] == true
	end

	local block = unit_data:read_component("block")
	local blocking = block ~= nil and block.is_blocking == true

	local alternate_fire = unit_data:read_component("alternate_fire")
	local aiming = alternate_fire ~= nil and alternate_fire.is_active == true

	return attacking, blocking, aiming, invisible
end

mod.hud_studio_player_state_combat_read = StateCombatRead

return StateCombatRead
