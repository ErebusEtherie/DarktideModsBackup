local mod = get_mod and get_mod("what_loadout")
local require_loadout = mod and mod.what_loadout_load_module or require
local I18n = mod and require_loadout("what_loadout_i18n")
	or require("what_loadout_i18n")
local Abbrev = { localize = I18n.text }

local ok_theme, Theme = pcall(require_loadout, "what_common/theme")
Theme = ok_theme and Theme or nil

-- BetterInventory abbreviations; STPW is stopping power and PWR is power output.
Abbrev.STAT = {
	loc_stats_display_ammo_stat = "wl_short_loc_stats_display_ammo_stat",
	loc_stats_display_ap_stat = "wl_short_loc_stats_display_ap_stat",
	loc_stats_display_burn_stat = "wl_short_loc_stats_display_burn_stat",
	loc_stats_display_charge_speed = "wl_short_loc_stats_display_charge_speed",
	loc_stats_display_cleave_damage_stat = "wl_short_loc_stats_display_cleave_damage_stat",
	loc_stats_display_cleave_targets_stat = "wl_short_loc_stats_display_cleave_targets_stat",
	loc_stats_display_cleave_damage_and_targets_stat = "wl_short_loc_stats_display_cleave_damage_and_targets_stat",
	loc_stats_display_control_stat_melee = "wl_short_loc_stats_display_control_stat_melee",
	loc_stats_display_control_stat_ranged = "wl_short_loc_stats_display_control_stat_ranged",
	loc_stats_display_crit_stat = "wl_short_loc_stats_display_crit_stat",
	loc_stats_display_damage_stat = "wl_short_loc_stats_display_damage_stat",
	loc_stats_display_defense_stat = "wl_short_loc_stats_display_defense_stat",
	loc_stats_display_explosion_ap_stat = "wl_short_loc_stats_display_explosion_ap_stat",
	loc_stats_display_explosion_damage_stat = "wl_short_loc_stats_display_explosion_damage_stat",
	loc_stats_display_explosion_stat = "wl_short_loc_stats_display_explosion_stat",
	loc_stats_display_finesse_stat = "wl_short_loc_stats_display_finesse_stat",
	loc_stats_display_first_saw_damage = "wl_short_loc_stats_display_first_saw_damage",
	loc_stats_display_first_target_stat = "wl_short_loc_stats_display_first_target_stat",
	loc_stats_display_flame_size_stat = "wl_short_loc_stats_display_flame_size_stat",
	loc_stats_display_heat_management = "wl_short_loc_stats_display_heat_management",
	loc_stats_display_heat_management_powersword_2h = "wl_short_loc_stats_display_heat_management_powersword_2h",
	loc_stats_display_mobility_stat = "wl_short_loc_stats_display_mobility_stat",
	loc_stats_display_power_output = "wl_short_loc_stats_display_power_output",
	loc_stats_display_power_stat = "wl_short_loc_stats_display_power_stat",
	loc_stats_display_range_stat = "wl_short_loc_stats_display_range_stat",
	loc_stats_display_reload_speed_stat = "wl_short_loc_stats_display_reload_speed_stat",
	loc_stats_display_stability_stat = "wl_short_loc_stats_display_stability_stat",
	loc_stats_display_vent_speed = "wl_short_loc_stats_display_vent_speed",
	loc_stats_display_warp_resist_stat = "wl_short_loc_stats_display_warp_resist_stat",
	loc_stats_display_arc_stat = "wl_short_loc_stats_display_arc_stat",
}

Abbrev.CURIO = {
	max_health_modifier = "wl_short_max_health_modifier",
	toughness_bonus = "wl_short_toughness_bonus",
	extra_max_amount_of_wounds = "wl_short_extra_max_amount_of_wounds",
	stamina_modifier = "wl_short_stamina_modifier",
	corruption_taken_multiplier = "wl_short_corruption_taken_multiplier",
	corruption_taken_grimoire_multiplier = "wl_short_corruption_taken_grimoire_multiplier",
	mission_reward_xp_modifier = "wl_short_mission_reward_xp_modifier",
	mission_reward_credit_modifier = "wl_short_mission_reward_credit_modifier",
	mission_reward_gear_instead_of_weapon_modifier = "wl_short_mission_reward_gear_instead_of_weapon_modifier",
	block_cost_multiplier = "wl_short_block_cost_multiplier",
	sprinting_cost_multiplier = "wl_short_sprinting_cost_multiplier",
	revive_speed_modifier = "wl_short_revive_speed_modifier",
	toughness_regen_delay_multiplier = "wl_short_toughness_regen_delay_multiplier",
	toughness_regen_rate_modifier = "wl_short_toughness_regen_rate_modifier",
	ability_cooldown_modifier = "wl_short_ability_cooldown_modifier",
	combat_ability_resource_cost_per_use_modifier = "wl_short_ability_cooldown_modifier",
	stamina_regeneration_modifier = "wl_short_stamina_regeneration_modifier",
	damage_taken_by_chaos_hound_multiplier = "wl_short_damage_taken_by_chaos_hound_multiplier",
	damage_taken_by_renegade_sniper_multiplier = "wl_short_damage_taken_by_renegade_sniper_multiplier",
	damage_taken_by_cultist_mutant_multiplier = "wl_short_damage_taken_by_cultist_mutant_multiplier",
	damage_taken_by_cultist_gunner_multiplier = "wl_short_damage_taken_by_cultist_gunner_multiplier",
	damage_taken_by_cultist_flamer_multiplier = "wl_short_damage_taken_by_cultist_flamer_multiplier",
	damage_taken_by_chaos_poxwalker_bomber_multiplier = "wl_short_damage_taken_by_chaos_poxwalker_bomber_multiplier",
	damage_taken_by_renegade_grenadier_multiplier = "wl_short_damage_taken_by_renegade_grenadier_multiplier",
}

-- Stable presentation order keeps curio columns aligned.
Abbrev.CURIO_ORDER = {
	max_health_modifier = 1,
	toughness_bonus = 2,
	extra_max_amount_of_wounds = 3,
	stamina_modifier = 4,
	stamina_regeneration_modifier = 5,
	toughness_regen_rate_modifier = 6,
	ability_cooldown_modifier = 8,
	combat_ability_resource_cost_per_use_modifier = 8,
	revive_speed_modifier = 9,
	corruption_taken_multiplier = 10,
	corruption_taken_grimoire_multiplier = 10.5,
	mission_reward_xp_modifier = 20,
	mission_reward_credit_modifier = 21,
	mission_reward_gear_instead_of_weapon_modifier = 22,
	block_cost_multiplier = 11,
	sprinting_cost_multiplier = 12,
	damage_taken_by_chaos_hound_multiplier = 13,
	damage_taken_by_renegade_sniper_multiplier = 14,
	damage_taken_by_cultist_mutant_multiplier = 15,
	damage_taken_by_cultist_gunner_multiplier = 16,
	damage_taken_by_cultist_flamer_multiplier = 17,
	damage_taken_by_chaos_poxwalker_bomber_multiplier = 18,
	damage_taken_by_renegade_grenadier_multiplier = 19,
}

-- Kept as a compatibility alias; the mapping itself belongs to the shared
-- theme so every What mod uses the same semantic categories.
Abbrev.CURIO_FAMILY = Theme and Theme.STAT_FAMILY or {}

function Abbrev.family(key)
	return Theme and Theme.family(key) or nil
end

function Abbrev.order(key)
	return Abbrev.CURIO_ORDER[key] or 99
end

-- Key perk codes by buff template; internal armor names differ from display names.
Abbrev.PERK = {
	increased_unarmored_damage = "wl_short_perk_increased_unarmored_damage",
	increased_armored_damage = "wl_short_perk_increased_armored_damage",
	increased_resistant_damage = "wl_short_perk_increased_resistant_damage",
	increased_berserker_damage = "wl_short_perk_increased_berserker_damage",
	increased_super_armor_damage = "wl_short_perk_increased_super_armor_damage",
	increased_disgustingly_resilient_damage = "wl_short_perk_increased_disgustingly_resilient_damage",
	increase_damage_elites = "wl_short_perk_increase_damage_elites",
	increase_damage_hordes = "wl_short_perk_increase_damage_hordes",
	increase_damage_specials = "wl_short_perk_increase_damage_specials",
	increase_crit_chance = "wl_short_perk_increase_crit_chance",
	increase_crit_damage = "wl_short_perk_increase_crit_damage",
	increase_damage = "wl_short_perk_increase_damage",
	increase_finesse = "wl_short_perk_increase_finesse",
	increase_impact = "wl_short_perk_increase_impact",
	increase_power = "wl_short_perk_increase_power",
	increase_stamina = "wl_short_perk_increase_stamina",
	increase_weakspot_damage = "wl_short_perk_increase_weakspot_damage",
	increased_reload_speed = "wl_short_perk_increased_reload_speed",
	reduce_sprint_cost = "wl_short_perk_reduce_sprint_cost",
	reduced_block_cost = "wl_short_perk_reduced_block_cost",
}

-- Critical chance templates require scope-sensitive handling before prefix folding.
Abbrev.PERK_EXACT = {
	weapon_trait_increase_crit_chance = "wl_short_melee_crit",
	weapon_trait_increase_crit_chance_buff = "wl_short_melee_crit",
	weapon_trait_melee_increase_crit_chance = "wl_short_melee_crit",
	weapon_trait_melee_increase_crit_chance_buff = "wl_short_melee_crit",
	weapon_trait_ranged_increase_crit_chance = "wl_short_ranged_crit",
	weapon_trait_ranged_increase_crit_chance_buff = "wl_short_ranged_crit",
}

function Abbrev.perk(trait_name)
	if type(trait_name) ~= "string" then
		return ""
	end

	local exact = Abbrev.PERK_EXACT[trait_name]

	if exact then
		return I18n.text(exact)
	end

	local key = string.gsub(trait_name, "^weapon_trait_", "")

	key = string.gsub(key, "_buff$", "")
	key = string.gsub(key, "^melee_common_wield_", "")
	key = string.gsub(key, "^ranged_common_wield_", "")
	key = string.gsub(key, "^ranged_", "")
	key = string.gsub(key, "^melee_", "")

	return I18n.text(Abbrev.PERK[key])
end

function Abbrev.stat(display_key, weapon_kind)
	if type(display_key) ~= "string" then
		return ""
	end

	if display_key == "loc_stats_display_crit_stat" then
		if weapon_kind == "melee" then
			return I18n.text("wl_short_melee_crit")
		elseif weapon_kind == "ranged" then
			return I18n.text("wl_short_ranged_crit")
		end
	end

	local mapped = Abbrev.STAT[display_key]

	if mapped then
		return I18n.text(mapped)
	end

	local tail = string.gsub(display_key, "^loc_stats_display_", "")

	tail = string.gsub(tail, "_stat$", "")

	return string.upper(string.sub(tail, 1, 4))
end

function Abbrev.curio(key)
	if type(key) ~= "string" then
		return ""
	end

	return Abbrev.CURIO[key] and I18n.text(Abbrev.CURIO[key])
		or (string.upper(string.sub(key, 1, 1)) .. string.lower(string.sub(key, 2, 6)))
end

return Abbrev
