---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_signals_attack_report then
	return mod.hud_studio_signals_attack_report
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

---@type table<string, string>
local DEALT_TYPE_SIGNAL = {
	buff = "dot_hit",
	explosion = "explosion_hit",
	companion_dog = "companion_hit",
}

---@type table<string, string>
local TAKEN_TYPE_SIGNAL = {
	melee = "melee_damage_taken",
	ranged = "ranged_damage_taken",
	buff = "dot_damage_taken",
	explosion = "explosion_damage_taken",
}

---@type table<string, boolean>
local HEALTH_RESULT = { damaged = true, knock_down = true, died = true }

---@type table<string, boolean>
local TOUGHNESS_RESULT = { toughness_absorbed = true, toughness_absorbed_melee = true, toughness_broken = true }

---@type SignalFeed
local AttackReport = {
	fields = {
		hit = {
			damaged_enemy = DataTypes.field("boolean", "once per update in which a direct hit of yours damaged or killed something"),
			melee_hit = DataTypes.field("boolean", "once per update in which a melee hit of yours damaged or killed something"),
			ranged_hit = DataTypes.field("boolean", "once per update in which a ranged hit of yours damaged or killed something"),
			weakspot_hit = DataTypes.field("boolean", "once per update in which a hit of yours landed on a weakspot"),
			critical_hit = DataTypes.field("boolean", "once per update in which a hit of yours, of any kind, was a critical strike"),
			armor_blocked_hit = DataTypes.field("boolean", "once per update in which armour negated a hit of yours"),
			special_hit = DataTypes.field("boolean", "once per update in which a melee or ranged hit of yours landed with the weapon special active, damage or not"),
			dot_hit = DataTypes.field("boolean", "once per update in which a damage-over-time effect of yours (bleed, burn) ticked"),
			explosion_hit = DataTypes.field("boolean", "once per update in which an explosion of yours damaged or killed something"),
			companion_hit = DataTypes.field("boolean", "once per update in which your companion damaged or killed something"),
		},
		kill = {
			kill = DataTypes.field("boolean", "once per update in which you killed something, by any means"),
			melee_kill = DataTypes.field("boolean", "once per update in which a melee hit of yours killed"),
			ranged_kill = DataTypes.field("boolean", "once per update in which a ranged hit of yours killed"),
			weakspot_kill = DataTypes.field("boolean", "once per update in which a weakspot hit of yours killed"),
			elite_kill = DataTypes.field("boolean", "once per update in which you killed an elite"),
			special_kill = DataTypes.field("boolean", "once per update in which you killed a special"),
			monster_kill = DataTypes.field("boolean", "once per update in which you killed a monster"),
		},
		damage_taken = {
			damage_taken = DataTypes.field("boolean", "once per update in which you took health or toughness damage"),
			health_damage_taken = DataTypes.field("boolean", "once per update in which you took health damage"),
			toughness_damage_taken = DataTypes.field("boolean", "once per update in which you took toughness damage"),
			toughness_broken = DataTypes.field("boolean", "once per update in which a hit broke your toughness"),
			corruption_taken = DataTypes.field("boolean", "once per update in which a hit corrupted you"),
			melee_damage_taken = DataTypes.field("boolean", "once per update in which a melee attack damaged you"),
			ranged_damage_taken = DataTypes.field("boolean", "once per update in which a ranged attack damaged you"),
			dot_damage_taken = DataTypes.field("boolean", "once per update in which a damage-over-time effect (burn, bleed) damaged you"),
			explosion_damage_taken = DataTypes.field("boolean", "once per update in which an explosion damaged you"),
		},
		defence = {
			blocked_hit = DataTypes.field("boolean", "once per update in which you blocked an attack"),
		},
	},
	field_meta = {
		["hit.damaged_enemy"] = { label = "Damaged Enemy" },
		["hit.melee_hit"] = { label = "Melee Hit" },
		["hit.ranged_hit"] = { label = "Ranged Hit" },
		["hit.weakspot_hit"] = { label = "Weakspot Hit" },
		["hit.critical_hit"] = { label = "Critical Hit" },
		["hit.armor_blocked_hit"] = { label = "Armour Blocked Hit" },
		["hit.special_hit"] = { label = "Special Hit" },
		["hit.dot_hit"] = { label = "DoT Hit" },
		["hit.explosion_hit"] = { label = "Explosion Hit" },
		["hit.companion_hit"] = { label = "Companion Hit" },
		["kill.kill"] = { label = "Kill" },
		["kill.melee_kill"] = { label = "Melee Kill" },
		["kill.ranged_kill"] = { label = "Ranged Kill" },
		["kill.weakspot_kill"] = { label = "Weakspot Kill" },
		["kill.elite_kill"] = { label = "Elite Kill" },
		["kill.special_kill"] = { label = "Special Kill" },
		["kill.monster_kill"] = { label = "Monster Kill" },
		["damage_taken.damage_taken"] = { label = "Damage Taken" },
		["damage_taken.health_damage_taken"] = { label = "Health Damage Taken" },
		["damage_taken.toughness_damage_taken"] = { label = "Toughness Damage Taken" },
		["damage_taken.toughness_broken"] = { label = "Toughness Broken" },
		["damage_taken.corruption_taken"] = { label = "Corruption Taken" },
		["damage_taken.melee_damage_taken"] = { label = "Melee Damage Taken" },
		["damage_taken.ranged_damage_taken"] = { label = "Ranged Damage Taken" },
		["damage_taken.dot_damage_taken"] = { label = "DoT Damage Taken" },
		["damage_taken.explosion_damage_taken"] = { label = "Explosion Damage Taken" },
		["defence.blocked_hit"] = { label = "Blocked Hit" },
	},
}

local installed = false

---@type SignalSlot|nil
local reported_slot = nil

---@param pending table<string, boolean>
---@param attacked_unit Unit|nil
---@param hit_weakspot boolean
---@param damage number|nil
---@param attack_result string
---@param attack_type string|nil
---@param damage_efficiency string|nil
---@param is_critical_strike boolean
local function bank_dealt(pending, attacked_unit, hit_weakspot, damage, attack_result, attack_type, damage_efficiency, is_critical_strike)
	if damage_efficiency == "negated" then
		pending.armor_blocked_hit = true
	end
	local died = attack_result == "died"
	if not died and not (damage and damage > 0) then
		return
	end

	if is_critical_strike then
		pending.critical_hit = true
	end
	if hit_weakspot then
		pending.weakspot_hit = true
	end
	local type_signal = DEALT_TYPE_SIGNAL[attack_type]
	if type_signal then
		pending[type_signal] = true
	else
		pending.damaged_enemy = true
		if attack_type == "melee" then
			pending.melee_hit = true
		elseif attack_type == "ranged" then
			pending.ranged_hit = true
		end
	end
	if not died then
		return
	end

	pending.kill = true
	if attack_type == "melee" then
		pending.melee_kill = true
	elseif attack_type == "ranged" then
		pending.ranged_kill = true
	end
	if hit_weakspot then
		pending.weakspot_kill = true
	end

	local unit_data = attacked_unit and ScriptUnit.has_extension(attacked_unit, "unit_data_system")
	local breed = unit_data and unit_data:breed()
	local tags = breed and breed.tags
	if tags then
		if tags.elite then
			pending.elite_kill = true
		end
		if tags.special then
			pending.special_kill = true
		end
		if tags.monster then
			pending.monster_kill = true
		end
	end
end

---@param pending table<string, boolean>
---@param damage_profile table|nil
---@param attack_result string
---@param attack_type string|nil
local function bank_taken(pending, damage_profile, attack_result, attack_type)
	if attack_result == "blocked" then
		pending.blocked_hit = true
		return
	end
	local health, toughness = HEALTH_RESULT[attack_result], TOUGHNESS_RESULT[attack_result]
	if not health and not toughness then
		return
	end

	pending.damage_taken = true
	if health then
		pending.health_damage_taken = true
		local permanent_damage_ratio = damage_profile and damage_profile.permanent_damage_ratio
		if attack_result == "damaged" and permanent_damage_ratio and permanent_damage_ratio > 0 then
			pending.corruption_taken = true
		end
	else
		pending.toughness_damage_taken = true
		if attack_result == "toughness_broken" then
			pending.toughness_broken = true
		end
	end
	local type_signal = TAKEN_TYPE_SIGNAL[attack_type]
	if type_signal then
		pending[type_signal] = true
	end
end

---@type FS_HookCallback_AttackReportManager_AddAttackResult
local function on_attack_result(
	_,
	damage_profile,
	attacked_unit,
	attacking_unit,
	_,
	_,
	hit_weakspot,
	damage,
	attack_result,
	attack_type,
	damage_efficiency,
	is_critical_strike
)
	local slot = reported_slot
	local unit = slot and slot.unit
	if unit == nil then
		return
	end

	if attacked_unit == unit then
		bank_taken(slot.pending, damage_profile, attack_result, attack_type)
	elseif attacking_unit == unit then
		bank_dealt(
			slot.pending,
			attacked_unit,
			hit_weakspot == true,
			damage,
			attack_result,
			attack_type,
			damage_efficiency,
			is_critical_strike == true
		)

		if slot.watched.special_hit and (attack_type == "melee" or attack_type == "ranged") then
			local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
			if unit_data and unit_data:read_component("weapon_action").special_active_at_start then
				slot.pending.special_hit = true
			end
		end
	end
end

---@param slot SignalSlot
function AttackReport.watch(slot)
	reported_slot = slot
	if installed then
		return
	end
	installed = true

	mod:hook_safe("AttackReportManager", "add_attack_result", on_attack_result)
end

mod.hud_studio_signals_attack_report = AttackReport
return AttackReport
