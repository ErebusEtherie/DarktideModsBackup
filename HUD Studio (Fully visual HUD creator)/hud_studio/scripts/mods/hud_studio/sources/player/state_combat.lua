---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_combat then
	return mod.hud_studio_player_state_combat
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")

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

---@param unit Unit
---@return boolean attacking, boolean blocking, boolean aiming, boolean invisible
local function read_combat(unit)
	local buff_extension = ScriptUnit.has_extension(unit, "buff_system")
	local invisible = buff_extension ~= nil and buff_extension:has_keyword("invisible") == true

	local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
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

---@type PlayerField
local Field = {
	fields = {
		state = {
			attacking = DataTypes.field("boolean", "whether player is mid-attack, melee or ranged"),
			blocking = DataTypes.field("boolean", "whether player is blocking"),
			aiming = DataTypes.field("boolean", "whether player is aiming"),
			invisible = DataTypes.field("boolean", "whether enemies cannot see this player (works for teammates)"),
		},
	},

	field_meta = {
		["state.attacking"] = { section = "combat" },
		["state.blocking"] = { section = "combat" },
		["state.aiming"] = { section = "combat" },
		["state.invisible"] = { section = "combat" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local state = values.state or {}
	values.state = state

	if not unit then
		state.attacking, state.blocking, state.aiming, state.invisible = false, false, false, false
		return
	end

	local ok, attacking, blocking, aiming, invisible = pcall(read_combat, unit)
	state.attacking = ok and attacking or false
	state.blocking = ok and blocking or false
	state.aiming = ok and aiming or false
	state.invisible = ok and invisible or false
end

mod.hud_studio_player_state_combat = Field
return Field
