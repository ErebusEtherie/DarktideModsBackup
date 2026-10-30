local mod = get_mod and get_mod("what_loadout")
local load = mod and mod.what_loadout_load_module or require
local Curios = load("what_loadout_curios")
local I18n = load("what_loadout_i18n")
local BuildStats = { deps = {} }
local EMPTY_TABLE = {}

local function optional(path)
	local ok, value = pcall(require, path)
	return ok and value or nil
end
BuildStats.deps.sheet = optional("scripts/utilities/character_sheet")
BuildStats.deps.buffs = optional("scripts/settings/buff/buff_templates")
BuildStats.deps.settings = optional("scripts/settings/buff/buff_settings")
BuildStats.deps.talent_settings = optional("scripts/settings/talent/talent_settings")
do
	local ok, map = pcall(load, "what_loadout_buff_map")
	map = ok and type(map) == "table" and map or EMPTY_TABLE
	BuildStats.deps.links = map.links
	BuildStats.deps.abilities = map.abilities
	BuildStats.deps.gated = map.gated
	BuildStats.deps.gear = map.gear
	BuildStats.deps.buff_reads = map.buff_reads
	BuildStats.deps.rule_gates = map.rule_gates
	local master_items = optional("scripts/backend/master_items")
	BuildStats.deps.get_item = master_items and master_items.get_item
end

-- Buff classes whose stats come only from the template maps read below.
local KNOWN_CLASSES = {
	buff = true, proc_buff = true, server_only_proc_buff = true, parent_proc_buff = true,
	interval_buff = true, stepped_stat_buff = true, veteran_stealth_bonuses_buff = true,
	psyker_passive_buff = true, zealot_passive_buff = true,
}
local READ_MAPS = {
	stat_buffs = true, conditional_stat_buffs = true, proc_stat_buffs = true, meta_stat_buffs = true,
	lerped_stat_buffs = true, conditional_lerped_stat_buffs = true, stepped_stat_buffs = true,
}

-- Labels and presentation only. Accumulation types/bases come from BuffSettings,
-- never from an identifier's spelling or a localized description.
local LABELS = {
	toughness = "wl_build_toughness_flat",
	toughness_bonus_flat = "wl_build_toughness_extra",
	max_health_multiplier = "wl_build_health_multiplier",
	critical_strike_chance = "wl_build_crit",
	melee_critical_strike_chance = "wl_build_melee_crit",
	ranged_critical_strike_chance = "wl_build_ranged_crit",
	attack_speed = "wl_build_attack_speed",
	melee_attack_speed = "wl_build_melee_speed",
	ranged_attack_speed = "wl_build_ranged_speed",
	ranged_fire_rate = "wl_build_fire_rate",
	damage = "wl_build_damage",
	melee_damage = "wl_build_melee_damage",
	ranged_damage = "wl_build_ranged_damage",
	damage_vs_elites = "wl_build_elite_damage",
	damage_vs_specials = "wl_build_special_damage",
	weakspot_damage = "wl_build_weakspot_damage",
	melee_weakspot_damage = "wl_build_melee_weakspot",
	ranged_weakspot_damage = "wl_build_ranged_weakspot",
	critical_strike_damage = "wl_build_crit_damage",
	melee_critical_strike_damage = "wl_build_melee_crit_damage",
	ranged_critical_strike_damage = "wl_build_ranged_crit_damage",
	damage_taken_multiplier = "wl_build_damage_taken",
	damage_taken_modifier = "wl_build_damage_taken_modifier",
	toughness_damage_taken_multiplier = "wl_build_toughness_taken",
	toughness_damage_taken_modifier = "wl_build_toughness_taken_modifier",
	melee_toughness_damage_taken_modifier = "wl_build_melee_toughness_taken",
	melee_toughness_damage_taken_multiplier = "wl_build_melee_toughness_taken_multiplier",
	ranged_toughness_damage_taken_modifier = "wl_build_ranged_toughness_taken",
	melee_damage_taken_multiplier = "wl_build_melee_taken",
	ranged_damage_taken_multiplier = "wl_build_ranged_taken",
	movement_speed = "wl_build_movement",
	sprint_movement_speed = "wl_build_sprint",
	reload_speed = "wl_build_reload",
	max_hit_mass_attack_modifier = "wl_build_cleave",
	max_hit_mass_impact_modifier = "wl_build_impact_cleave",
	impact_modifier = "wl_build_impact",
	coherency_radius_modifier = "wl_build_coherency",
	stamina_regeneration_delay = "wl_build_stamina_delay",
	toughness_coherency_regen_rate_modifier = "wl_build_coherency_regen",
	toughness_coherency_regen_rate_multiplier = "wl_build_coherency_regen_multiplier",
	toxin_power = "wl_build_toxin_power",
	melee_heavy_damage = "wl_build_heavy_damage",
	warp_charge_amount = "wl_build_peril_generation",
	warp_charge_amount_smite = "wl_build_brain_burst_peril_cost",
	warp_charge_dissipation_multiplier = "wl_build_peril_decay",
	vent_warp_charge_speed = "wl_build_peril_vent_speed",
	warp_charge_block_cost = "wl_build_warp_charge_block_cost",
	warp_damage = "wl_build_warp_damage",
	warp_damage_taken_multiplier = "wl_build_warp_damage_taken",
	warp_attacks_rending_multiplier = "wl_build_warp_rending",
	force_staff_melee_damage = "wl_build_force_staff_melee",
	damage_vs_ogryn_and_monsters = "wl_build_ogryn_monster_damage",
	non_warp_damage_taken_multiplier = "wl_build_non_warp_damage_taken",
	ability_extra_charges = "wl_build_ability_charges",
	combat_ability_resource_regen_modifier = "wl_build_ability_regen",
	combat_ability_resource_restored_modifier = "wl_build_ability_restored",
	combat_ability_resource_flat_cost_per_use = "wl_build_ability_cost",
	grenade_ability_resource_regen_modifier = "wl_build_grenade_regen",
	ammo_reserve_capacity = "wl_build_ammo_reserve",
	clip_size_modifier = "wl_build_clip_size",
	extra_grenade_throw_chance = "wl_build_extra_grenade_chance",
	power_level_modifier = "wl_build_power",
	melee_power_level_modifier = "wl_build_melee_power",
	ranged_power_level_modifier = "wl_build_ranged_power",
	melee_impact_modifier = "wl_build_melee_impact",
	ranged_impact_modifier = "wl_build_ranged_impact",
	rending_multiplier = "wl_build_rending",
	melee_rending_multiplier = "wl_build_melee_rending",
	ranged_rending_multiplier = "wl_build_ranged_rending",
	close_range_rending_multiplier = "wl_build_close_rending",
	critical_strike_rending_multiplier = "wl_build_critical_rending",
	ranged_critical_strike_rending_multiplier = "wl_build_ranged_critical_rending",
	melee_heavy_rending_multiplier = "wl_build_heavy_rending",
	weakspot_power_level_modifier = "wl_build_weakspot_power",
	melee_weakspot_power_modifier = "wl_build_melee_weakspot_power",
	damage_near = "wl_build_close_damage",
	damage_far = "wl_build_far_damage",
	damage_vs_healthy = "wl_build_healthy_damage",
	damage_vs_horde = "wl_build_horde_damage",
	damage_vs_monsters = "wl_build_monster_damage",
	damage_vs_staggered = "wl_build_staggered_damage",
	damage_vs_suppressed = "wl_build_suppressed_damage",
	damage_vs_ogryn = "wl_build_ogryn_damage",
	damage_vs_chaos_plague_ogryn = "wl_build_plague_ogryn_damage",
	damage_vs_captains = "wl_build_captain_damage",
	damage_vs_electrocuted = "wl_build_electrocuted_damage",
	damage_vs_burning = "wl_build_burning_damage",
	damage_vs_nonthreat = "wl_build_nonthreat_damage",
	flanking_damage = "wl_build_flanking_damage",
	backstab_damage = "wl_build_backstab_damage",
	toughness_replenish_modifier = "wl_build_toughness_replenish",
	toughness_replenish_multiplier = "wl_build_toughness_replenish_multiplier",
	toughness_melee_replenish = "wl_build_melee_toughness_replenish",
	toughness_regen_percent = "wl_build_toughness_regen_percent",
	dodge_distance_modifier = "wl_build_dodge_distance",
	dodge_speed_multiplier = "wl_build_dodge_speed",
	dodge_linger_time_modifier = "wl_build_dodge_linger",
	extra_consecutive_dodges = "wl_build_extra_dodges",
	companion_damage_modifier = "wl_build_companion_damage",
	companion_damage_multiplier = "wl_build_companion_damage_multiplier",
	companion_damage_vs_elites = "wl_build_companion_elite_damage",
	companion_damage_vs_melee = "wl_build_companion_melee_damage",
	companion_damage_vs_ranged = "wl_build_companion_ranged_damage",
	companion_damage_vs_special = "wl_build_companion_special_damage",
	stamina_regeneration_multiplier = "wl_build_stamina_regen_multiplier",
	stamina_cost_multiplier = "wl_build_stamina_cost",
	dodge_cooldown_reset_modifier = "wl_build_dodge_cooldown_reset",
	max_melee_hit_mass_attack_modifier = "wl_build_melee_cleave",
	ranged_max_hit_mass_attack_modifier = "wl_build_ranged_cleave",
	min_toughness_coherency_regen_rate_modifier = "wl_build_min_coherency_regen",
	melee_damage_taken_modifier = "wl_build_melee_damage_taken_modifier",
	ogryn_damage_taken_multiplier = "wl_build_ogryn_damage_taken",
	chain_lightning_damage = "wl_build_chain_lightning_damage",
	chain_lightning_jump_time_multiplier = "wl_build_chain_lightning_jump_time",
	chain_lightning_max_angle = "wl_build_chain_lightning_angle",
	chain_lightning_max_jumps = "wl_build_chain_lightning_jumps",
	chain_lightning_max_radius = "wl_build_chain_lightning_radius",
	psyker_smite_cost_multiplier = "wl_build_brain_burst_peril_cost",
	psyker_smite_max_hit_mass_attack_modifier = "wl_build_throwing_knife_cleave",
	psyker_smite_max_hit_mass_impact_modifier = "wl_build_throwing_knife_impact",
	melee_damage_bonus = "wl_build_melee_bonus",
	damage_vs_medium_staggered = "wl_build_medium_staggered_damage",
	assist_speed_modifier = "wl_build_assist_speed",
	leadbelcher_chance_bonus = "wl_build_leadbelcher_chance",
	ogryn_grenade_box_cluster_amount = "wl_build_grenade_box_cluster",
	frag_damage = "wl_build_frag_damage",
	krak_damage = "wl_build_krak_damage",
	weapon_special_max_activations = "wl_build_weapon_special_activations",
	critical_strike_chance_to_damage_convert = "wl_build_crit_damage_conversion",
	minion_shoot_cooldown_modifier = "wl_build_companion_shot_cooldown",
	cryptic_chordclaw_damage = "wl_build_chordclaw_damage",
	arc_grenade_extra_arcs = "wl_build_grenade_extra_arcs",
	alternate_fire_movement_speed_reduction_modifier = "wl_build_alternate_fire_movement_penalty",
	explosion_radius_modifier = "wl_build_explosion_radius",
	explosion_radius_modifier_frag = "wl_build_frag_explosion_radius",
	explosion_radius_modifier_shock = "wl_build_shock_explosion_radius",
	extra_max_amount_of_grenades = "wl_build_extra_grenade_capacity",
	lunge_distance = "wl_build_lunge_distance",
	melee_rending_vs_staggered_multiplier = "wl_build_melee_rending_staggered",
	recoil_modifier = "wl_build_recoil",
	spread_modifier = "wl_build_spread",
	suppression_dealt = "wl_build_suppression_dealt",
	weapon_action_movespeed_reduction_multiplier = "wl_build_weapon_action_movement_penalty",
	wield_speed = "wl_build_wield_speed",
	dodge_linger_time = "wl_build_dodge_linger_talent",
	fov_multiplier = "wl_build_field_of_view",
	inner_push_angle_modifier = "wl_build_inner_push_angle",
	outer_push_angle_modifier = "wl_build_outer_push_angle",
	push_cost_multiplier = "wl_build_push_cost",
	push_impact_modifier = "wl_build_push_impact",
	sprint_dodge_reduce_angle_threshold_rad = "wl_build_sprint_dodge_angle",
	syringe_duration = "wl_build_syringe_duration",
	threat_weight_multiplier = "wl_build_threat_weight",
	consumed_hit_mass_modifier = "wl_build_consumed_hit_mass",
	push_speed_modifier = "wl_build_push_speed",
	shout_radius_modifier = "wl_build_shout_radius",
	static_movement_reduction_multiplier = "wl_build_static_movement_penalty",
	sway_modifier = "wl_build_sway",
	force_staff_secondary_damage = "wl_build_force_staff_secondary_damage",
	force_staff_single_target_damage = "wl_build_force_staff_single_target_damage",
	overheat_explosion_damage_modifier = "wl_build_overheat_explosion_damage",
	overheat_explosion_radius_modifier = "wl_build_overheat_explosion_radius",
	overheat_explosion_speed_modifier = "wl_build_overheat_explosion_speed",
	psyker_throwing_knife_speed_modifier = "wl_build_throwing_knife_speed",
	psyker_throwing_knives_damage_multiplier = "wl_build_throwing_knife_damage",
	reload_decrease_movement_reduction = "wl_build_reload_movement_penalty",
	smite_attack_speed = "wl_build_brain_burst_charge_speed",
	smite_damage = "wl_build_brain_burst_damage",
	smite_damage_multiplier = "wl_build_brain_burst_damage_multiplier",
	vent_warp_charge_decrease_movement_reduction = "wl_build_vent_movement_penalty",
	smoke_fog_duration_modifier = "wl_build_smoke_duration",
	disgustingly_resilient_damage = "wl_build_resilient_damage",
	health_segment_damage_taken_multiplier = "wl_build_health_segment_resistance",
	perfect_block_timing = "wl_build_perfect_block_timing",
	resistant_damage = "wl_build_resistant_damage",
	damage_taken_by_renegade_flamer_multiplier = "wl_build_renegade_flamer_taken",
	damage_taken_by_cultist_grenadier_multiplier = "wl_build_cultist_grenadier_taken",
	damage_taken_by_renegade_flamer_mutator_multiplier = "wl_build_renegade_flamer_mutator_taken",
	damage_taken_by_chaos_hound_mutator_multiplier = "wl_build_chaos_hound_mutator_taken",
	damage_taken_by_chaos_armored_hound_multiplier = "wl_build_chaos_armored_hound_taken",
	damage_taken_by_cultist_mutant_mutator_multiplier = "wl_build_cultist_mutant_mutator_taken",
	power_level_modifier_vs_aggroed_elites = "wl_build_aggroed_elite_power",
	power_level_modifier_vs_aggroed_monsters = "wl_build_aggroed_monster_power",
	melee_weakspot_impact_modifier = "wl_build_melee_weakspot_impact",
	ranged_damage_vs_captains = "wl_build_ranged_captain_damage",
	ranged_damage_vs_monsters = "wl_build_ranged_monster_damage",
	ranged_damage_vs_ogryn = "wl_build_ranged_ogryn_damage",
	ranged_damage_far = "wl_build_ranged_far_damage",
	melee_finesse_modifier_bonus = "wl_build_melee_finesse",
	ranged_finesse_modifier_bonus = "wl_build_ranged_finesse",
	finesse_modifier_bonus = "wl_build_finesse",
	finesse_close_range_modifier = "wl_build_close_finesse",
	first_target_melee_damage_modifier = "wl_build_melee_first_target_damage",
	suppressor_decay_multiplier = "wl_build_suppressor_decay",
	damage_taken_from_toxic_gas_multiplier = "wl_build_toxic_gas_taken",
	damage_taken_from_toxin = "wl_build_toxin_taken",
	damage_taken_by_chaos_plague_ogryn_multiplier = "wl_build_plague_ogryn_taken",
	monster_damage_taken_multiplier = "wl_build_monster_damage_taken",
	max_health_damage_taken_per_hit = "wl_build_max_health_damage_per_hit",
}

-- Prefer game-owned labels where the game exposes the same stat name.
-- These keys are unparameterized display labels from the 1.13.3 game UI.
local GAME_STAT_LABELS = {
	stamina_modifier = "loc_player_stats_element_stat_title_stamina",
	stamina_regeneration_modifier = "loc_player_stats_element_stat_title_stamina_regen",
	stamina_regeneration_multiplier = "loc_player_stats_element_stat_title_stamina_regen",
	critical_strike_chance = "loc_player_stats_element_stat_title_crit_chance",
	damage = "loc_stats_display_damage_stat",
	reload_speed = "loc_stats_display_reload_speed_stat",
	power_level_modifier = "loc_stats_display_power_stat",
	finesse_modifier_bonus = "loc_stats_display_finesse_stat",
	sprint_movement_speed = "loc_player_stats_element_stat_title_sprint_speed",
}

-- In 1.13.3, legacy `smite_*` buff IDs are used by Brain Burst talents, while
-- `chain_lightning_*` IDs belong to the Smite blitz. The separate
-- `psyker_smite_max_hit_mass_*` IDs are used by throwing knives, so they are
-- deliberately outside these prefixes.
local BRAIN_BURST = { key = "loc_ability_psyker_smite", fallback = "wl_build_ability_brain_burst" }
local SMITE = { key = "loc_ability_psyker_chain_lightning", fallback = "wl_build_ability_smite" }
local GAME_ABILITY_PREFIXES = {
	{ stat_prefix = "smite_", ability = BRAIN_BURST },
	{ stat_prefix = "chain_lightning_", ability = SMITE },
}
local GAME_ABILITY_LABELS = {
	warp_charge_amount_smite = BRAIN_BURST,
	psyker_smite_cost_multiplier = BRAIN_BURST,
}

local PERCENT_VALUES = {
	critical_strike_chance = true, melee_critical_strike_chance = true,
	ranged_critical_strike_chance = true,
}
local VITALS = {
	max_health_modifier = true, max_health_multiplier = true,
	toughness = true, toughness_bonus = true, toughness_bonus_flat = true,
	stamina_modifier = true,
}
local PEAK_VITALS = {
	{ total = "peak_health", keys = { "max_health_modifier", "max_health_multiplier" } },
	{ total = "peak_toughness", keys = { "toughness", "toughness_bonus", "toughness_bonus_flat" } },
}
-- Presentation order only: related stats stay adjacent. Health/toughness
-- contributions are already in the headline totals.
local SUMMARY_GROUPS = {
	{ "extra_max_amount_of_wounds" },
	{ "damage_taken_multiplier", "damage_taken_modifier" },
	{ "toughness_damage_taken_multiplier", "toughness_damage_taken_modifier" },
	{ "melee_damage_taken_multiplier", "ranged_damage_taken_multiplier" },
	{ "melee_toughness_damage_taken_modifier", "ranged_toughness_damage_taken_modifier" },
	{ "critical_strike_chance" },
	{ "melee_critical_strike_chance", "ranged_critical_strike_chance" },
	{ "damage" }, { "melee_damage", "ranged_damage" }, { "melee_heavy_damage" },
	{ "attack_speed" }, { "melee_attack_speed", "ranged_attack_speed" },
	{ "ranged_fire_rate", "reload_speed" },
	{ "weakspot_damage", "critical_strike_damage" },
	{ "melee_weakspot_damage", "ranged_weakspot_damage" },
	{ "melee_critical_strike_damage", "ranged_critical_strike_damage" },
	{ "damage_vs_elites", "damage_vs_specials" },
	{ "max_hit_mass_attack_modifier", "max_hit_mass_impact_modifier" }, { "impact_modifier" },
	{ "movement_speed", "sprint_movement_speed" },
	{ "block_cost_multiplier", "sprinting_cost_multiplier" },
	{ "stamina_regeneration_modifier", "stamina_regeneration_delay" },
	{ "toughness_regen_rate_modifier", "toughness_regen_delay_multiplier" },
	{ "combat_ability_resource_cost_per_use_modifier", "revive_speed_modifier" },
	{ "coherency_radius_modifier", "toughness_coherency_regen_rate_modifier" },
	{ "__warp_charge_capacity_summary", "warp_charge_amount", "warp_charge_amount_smite" },
	{ "warp_charge_dissipation_multiplier", "vent_warp_charge_speed" },
	{ "warp_charge_block_cost" },
	{ "warp_damage", "warp_damage_taken_multiplier" },
	{ "warp_attacks_rending_multiplier", "force_staff_melee_damage" },
	{ "damage_vs_ogryn_and_monsters", "non_warp_damage_taken_multiplier" },
	{ "ability_extra_charges", "combat_ability_resource_regen_modifier" },
	{ "combat_ability_resource_restored_modifier", "combat_ability_resource_flat_cost_per_use" },
	{ "grenade_ability_resource_regen_modifier", "extra_grenade_throw_chance" },
	{ "ammo_reserve_capacity", "clip_size_modifier" },
	{ "power_level_modifier", "melee_power_level_modifier", "ranged_power_level_modifier" },
	{ "rending_multiplier", "melee_rending_multiplier", "ranged_rending_multiplier" },
	{ "critical_strike_rending_multiplier", "ranged_critical_strike_rending_multiplier" },
	{ "melee_impact_modifier", "ranged_impact_modifier" },
	{ "damage_near", "damage_far" },
	{ "damage_vs_healthy", "damage_vs_horde", "damage_vs_staggered" },
	{ "damage_vs_monsters", "damage_vs_ogryn", "damage_vs_chaos_plague_ogryn" },
	{ "damage_vs_captains", "damage_vs_electrocuted", "damage_vs_burning" },
	{ "flanking_damage", "backstab_damage" },
	{ "toughness_replenish_modifier", "toughness_replenish_multiplier", "toughness_melee_replenish" },
	{ "dodge_distance_modifier", "dodge_speed_multiplier", "extra_consecutive_dodges",
		"dodge_cooldown_reset_modifier", "dodge_linger_time_modifier", "dodge_linger_time" },
	{ "companion_damage_modifier", "companion_damage_multiplier" },
	{ "companion_damage_vs_elites", "companion_damage_vs_melee", "companion_damage_vs_ranged" },
	{ "companion_damage_vs_special", "damage_taken_from_toxic_gas_multiplier", "damage_taken_from_toxin" },
	{ "chain_lightning_damage", "chain_lightning_max_jumps", "chain_lightning_max_radius" },
	{ "chain_lightning_max_angle", "chain_lightning_jump_time_multiplier" },
	{ "psyker_smite_cost_multiplier", "psyker_smite_max_hit_mass_attack_modifier", "psyker_smite_max_hit_mass_impact_modifier" },
	{ "stamina_regeneration_multiplier", "stamina_cost_multiplier" },
	{ "max_melee_hit_mass_attack_modifier", "ranged_max_hit_mass_attack_modifier" },
	{ "melee_damage_bonus", "melee_damage_taken_modifier" },
	{ "melee_finesse_modifier_bonus", "ranged_finesse_modifier_bonus", "finesse_modifier_bonus" },
	{ "finesse_close_range_modifier", "first_target_melee_damage_modifier" },
	{ "melee_weakspot_power_modifier", "melee_weakspot_impact_modifier", "weakspot_power_level_modifier" },
	{ "damage_vs_medium_staggered", "damage_vs_suppressed", "damage_vs_nonthreat" },
	{ "ranged_damage_far", "ranged_damage_vs_captains", "ranged_damage_vs_monsters", "ranged_damage_vs_ogryn" },
	{ "critical_strike_chance_to_damage_convert" },
	{ "frag_damage", "krak_damage", "ogryn_grenade_box_cluster_amount", "arc_grenade_extra_arcs" },
	{ "leadbelcher_chance_bonus", "weapon_special_max_activations" },
	{ "minion_shoot_cooldown_modifier", "cryptic_chordclaw_damage", "assist_speed_modifier" },
	{ "toughness_regen_percent", "min_toughness_coherency_regen_rate_modifier" },
	{ "__gunner_resistance_summary" },
	{ "damage_taken_by_renegade_flamer_multiplier", "damage_taken_by_cultist_grenadier_multiplier" },
	{ "damage_taken_by_renegade_flamer_mutator_multiplier", "damage_taken_by_chaos_hound_mutator_multiplier" },
	{ "damage_taken_by_chaos_armored_hound_multiplier", "damage_taken_by_cultist_mutant_mutator_multiplier" },
	{ "damage_taken_by_chaos_plague_ogryn_multiplier", "monster_damage_taken_multiplier", "ogryn_damage_taken_multiplier" },
	{ "power_level_modifier_vs_aggroed_elites", "power_level_modifier_vs_aggroed_monsters" },
	{ "suppressor_decay_multiplier", "max_health_damage_taken_per_hit" },
	{ "corruption_taken_multiplier", "corruption_taken_grimoire_multiplier" },
	{ "damage_taken_by_renegade_sniper_multiplier" },
	{ "damage_taken_by_chaos_hound_multiplier", "damage_taken_by_cultist_mutant_multiplier" },
	{ "damage_taken_by_cultist_flamer_multiplier", "damage_taken_by_chaos_poxwalker_bomber_multiplier" },
	{ "damage_taken_by_renegade_grenadier_multiplier" },
	{ "mission_reward_xp_modifier", "mission_reward_credit_modifier" },
	{ "mission_reward_gear_instead_of_weapon_modifier" },
}
-- Resistance labels express damage prevented, rather than damage taken.
local RESISTANCES = {
	damage_taken_multiplier = true, damage_taken_modifier = true,
	toughness_damage_taken_multiplier = true, toughness_damage_taken_modifier = true,
	melee_toughness_damage_taken_modifier = true, ranged_toughness_damage_taken_modifier = true,
	melee_toughness_damage_taken_multiplier = true,
	melee_damage_taken_multiplier = true, ranged_damage_taken_multiplier = true,
	melee_damage_taken_modifier = true, warp_damage_taken_multiplier = true,
	non_warp_damage_taken_multiplier = true, ogryn_damage_taken_multiplier = true,
	monster_damage_taken_multiplier = true, damage_taken_from_toxic_gas_multiplier = true,
	damage_taken_from_toxin = true,
	corruption_taken_multiplier = true, corruption_taken_grimoire_multiplier = true,
	damage_taken_by_renegade_gunner_multiplier = true,
	damage_taken_by_chaos_ogryn_gunner_multiplier = true,
	damage_taken_by_cultist_gunner_multiplier = true, damage_taken_by_renegade_sniper_multiplier = true,
	damage_taken_by_chaos_hound_multiplier = true, damage_taken_by_cultist_mutant_multiplier = true,
	damage_taken_by_cultist_flamer_multiplier = true, damage_taken_by_chaos_poxwalker_bomber_multiplier = true,
	damage_taken_by_renegade_grenadier_multiplier = true,
	health_segment_damage_taken_multiplier = true,
	damage_taken_by_renegade_flamer_multiplier = true,
	damage_taken_by_cultist_grenadier_multiplier = true,
	damage_taken_by_renegade_flamer_mutator_multiplier = true,
	damage_taken_by_chaos_hound_mutator_multiplier = true,
	damage_taken_by_chaos_armored_hound_multiplier = true,
	damage_taken_by_cultist_mutant_mutator_multiplier = true,
	damage_taken_by_chaos_plague_ogryn_multiplier = true,
}
local GUNNER_SUMMARY_KEY = "__gunner_resistance_summary"
local WARP_CHARGE_CAPACITY_KEY = "__warp_charge_capacity_summary"
local GUNNER_RESISTANCE_KEYS = {
	"damage_taken_by_cultist_gunner_multiplier",
	"damage_taken_by_renegade_gunner_multiplier",
	"damage_taken_by_chaos_ogryn_gunner_multiplier",
}
local GUNNER_RESISTANCE_SET = {}
for _, key in ipairs(GUNNER_RESISTANCE_KEYS) do GUNNER_RESISTANCE_SET[key] = true end

local BONUS_CATEGORY_ORDER = { "defence", "damage", "utility" }
local BONUS_CATEGORY_LABELS = {
	defence = "wl_build_bonus_defence",
	damage = "wl_build_bonus_damage",
	utility = "wl_build_bonus_utility",
}
local DEFENCE_KEY_TERMS = {
	"damage_taken", "health", "toughness", "wound", "corruption", "resistance",
	"revive", "block_cost", "dodge", "perfect_block", "stamina_regen",
	"toughness_regen", "max_health_damage",
}
local DAMAGE_KEY_TERMS = {
	"damage", "critical", "crit", "weakspot", "attack_speed", "fire_rate", "reload_speed",
	"rending", "impact", "cleave", "max_hit_mass", "finesse", "power_level", "suppression_dealt", "toxin_power",
}

local function matches_any(text, terms)
	for _, term in ipairs(terms) do
		if text:find(term, 1, true) then return true end
	end
	return false
end

local function bonus_category(key)
	local text = tostring(key or ""):lower()
	if key == GUNNER_SUMMARY_KEY or matches_any(text, DEFENCE_KEY_TERMS) then
		return "defence"
	elseif matches_any(text, DAMAGE_KEY_TERMS) then
		return "damage"
	end
	return "utility"
end

local function new_bonus_categories()
	return { defence = {}, damage = {}, utility = {} }
end

local function add_categorized_bonus(categories, key, row)
	local category_rows = categories[bonus_category(key)]
	category_rows[#category_rows + 1] = row
end

local function finite(n)
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
-- A buff multiplier may read only the combat ability's remaining charges and
-- the build's talent tiers here; touching any other live state makes it unknown.
local function strict(fields)
	return setmetatable(fields, { __index = function(_, name) error("unsupported " .. tostring(name)) end })
end
local function multiplier_at_peak(entry, charges, tiers)
	local ability = strict({ remaining_ability_charges = function(_, ability_type)
		if ability_type ~= "combat_ability" or not finite(charges) then error("unsupported " .. tostring(ability_type)) end
		return charges
	end })
	local talent_tiers = setmetatable({}, { __index = function(_, talent) return tiers[talent] or 0 end })
	local context = strict({ template = entry.template, stack_count = entry.stack_count,
		buff = strict({ max_stacks = function() return entry.max_stacks end }) })
	local ok, value = pcall(entry.multiplier, strict({ ability_extension = ability, talent_tiers = talent_tiers }), context)
	return ok and finite(value) and value or nil
end
local function stimm_param(settings, target, field)
	for _, stimm in pairs(settings.broker_stimm or EMPTY_TABLE) do
		local data = type(stimm) == "table" and stimm.buff_data
		if type(data) == "table" and data.buff_target == target then return data.buff_params[field] end
	end
end
-- Multipliers that read combat state, at that state's extreme, by buff and stat.
-- live_peaks_spec checks each against the game's own function. false: the game
-- skips the stat for this build.
BuildStats.LIVE_PEAKS = {
	-- Peaks with the whole magazine spent since the reload.
	broker_passive_damage_on_reload_buff = function(t)
		return t.base_damage + t.damage_per_ammo_stage * math.floor(1 / t.ammo_percentage_per_stage)
	end,
	-- Melee damage peaks at empty stamina, damage resistance at full.
	broker_passive_dr_damage_tradeoff_on_stamina = {
		melee_damage = function(t) return t.damage_multiplier end,
		damage_taken_multiplier = function(t) return 1 - t.damage_reduction_multiplier end,
	},
	broker_passive_damage_after_toxined_enemies = function(_, _, settings)
		local s = settings.broker.broker_passive_damage_after_toxined_enemies
		return s.max_increase * 100 / (s.damage_per_stack * 100)
	end,
	broker_passive_crit_grants_damage = function(t) return t.max_melee_damage end,
	broker_keystone_chemical_dependency_stack = {
		critical_strike_chance = function(_, rules)
			return rules.broker_keystone_chemical_dependency_sub_1_crit_chance and 1 or false
		end,
		toughness_damage_taken_multiplier = function(_, rules)
			return rules.broker_keystone_chemical_dependency_sub_2_toughness and 1 or false
		end,
	},
	broker_syringe_melee_cooldown_buff = function(_, _, settings)
		return stimm_param(settings, "broker_syringe_cooldown_on_melee_kills", "melee_cd_regen")
	end,
	broker_syringe_ranged_cooldown_buff = function(_, _, settings)
		return stimm_param(settings, "broker_syringe_cooldown_on_ranged_kills", "ranged_cd_regen")
	end,
}
-- Stat applications at peak where the adding buff, not max_stacks, sets the
-- stack count. build_stats_spec runs the game's adds to check each.
BuildStats.PEAK_STACKS = {
	-- The keystone keeps a base stack under a full set; a talent enlarges the set.
	cryptic_dissector_stack = function(_, rules, settings)
		local s = settings.cryptic.dissector
		return s.max_stacks + (rules.cryptic_dissector_extra_max_stacks and s.extra_max_stacks or 0)
	end,
}
local function live_peak(entry, rules, settings)
	local peak = BuildStats.LIVE_PEAKS[entry.name]
	if type(peak) == "table" then peak = peak[entry.key] end
	if type(peak) ~= "function" then return nil end
	local ok, value = pcall(peak, entry.template, rules, settings or EMPTY_TABLE)
	if ok and (value == false or finite(value)) then return value end
end
local function game_text(key)
	if type(key) ~= "string" or key == "" then return nil end
	local function usable(value)
		return type(value) == "string" and value ~= "" and value ~= key
			and value ~= "<" .. key .. ">" and not value:match("^<unlocalized")
			and not value:match("^[Ll][Oo][Cc]_")
	end
	-- Game labels are bare localization keys. Read their raw value first so the
	-- formatter is not asked to process a string with missing context arguments.
	local localization = Managers and Managers.localization
	if localization and type(localization._lookup) == "function" then
		local ok, value = pcall(function() return localization:_lookup(key) end)
		if ok and usable(value) then return value end
	end
	if type(Localize) == "function" then
		local ok, value = pcall(Localize, key)
		if ok and usable(value) then return value end
	end
	return nil
end

local function game_ability(key)
	local ability = GAME_ABILITY_LABELS[key]
	if ability then return ability end
	for _, candidate in ipairs(GAME_ABILITY_PREFIXES) do
		if key:sub(1, #candidate.stat_prefix) == candidate.stat_prefix then
			return candidate.ability
		end
	end
	return nil
end

-- Stats without a game or What Loadout label are left out.
local function stat_label(key)
	local ability = game_ability(key)
	if ability and LABELS[key] then
		return I18n.format(LABELS[key], game_text(ability.key) or I18n.text(ability.fallback))
	end
	local game_label_key = GAME_STAT_LABELS[key]
	local label = game_label_key and game_text(game_label_key)
	if label then return label end
	local label_key = not ability and (LABELS[key] or Curios.LABEL[key])
	return label_key and I18n.text(label_key) or nil
end
-- Game labels resolve only in game, so their presence is what counts here.
function BuildStats.has_label(key)
	for _, vital in ipairs(PEAK_VITALS) do
		for _, vital_key in ipairs(vital.keys) do
			if key == vital_key then return true end
		end
	end
	return GAME_STAT_LABELS[key] ~= nil or stat_label(key) ~= nil
end
local function number_text(n, signed)
	if not finite(n) then return "?" end
	local value = string.format("%.1f", n):gsub("%.0$", "")
	return signed and n >= 0 and ("+" .. value) or value
end
local function plain(text)
	return tostring(text or ""):gsub("{#[^}]*}", "")
end
local function sorted_keys(t)
	local keys = {}
	for key in pairs(t or {}) do keys[#keys + 1] = key end
	table.sort(keys)
	return keys
end
local function tier(data)
	return type(data) == "table" and data.tier or tonumber(data)
end
-- WeaponTemplate.weapon_template_from_item.
local function weapon_template_name(item)
	return type(item) == "table" and (item.weapon_progression_template or item.weapon_template) or nil
end
-- The weapon templates a build carries: its weapons, unarmed (missions equip it
-- in slot_unarmed) and its abilities' items, as PlayerUnitAbilityExtension equips
-- them. nil when one cannot be resolved.
local function carried_gear(loadout, resolved, get_item)
	local names = { unarmed = true }
	for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
		local item = type(loadout) == "table" and loadout[slot] or nil
		if item ~= nil then
			local name = weapon_template_name(item)
			if not name then return nil end
			names[name] = true
		end
	end
	for _, slot in ipairs({ "combat_ability", "grenade_ability", "pocketable_ability" }) do
		local item_name = type(resolved[slot]) == "table" and resolved[slot].inventory_item_name
		if item_name then
			local ok, item = pcall(get_item, item_name)
			local name = ok and weapon_template_name(item)
			if not name then return nil end
			names[name] = true
		end
	end
	return names
end
local function lists(list, key)
	for _, value in ipairs(list) do
		if value == key then return true end
	end
	return false
end

function BuildStats.signature(profile)
	if type(profile) ~= "table" then return "unavailable" end
	local parts = { tostring(profile.archetype), tostring(profile.current_level), tostring(profile.loadout) }
	for _, id in ipairs(sorted_keys(profile.talents)) do
		local data = profile.talents[id]
		parts[#parts + 1] = id .. ":" .. tostring(tier(data)) .. ":"
			.. tostring(type(data) == "table" and data.node_name or "")
	end
	for _, slot in ipairs({ "slot_primary", "slot_secondary", "slot_attachment_1", "slot_attachment_2", "slot_attachment_3" }) do
		local item = profile.loadout and profile.loadout[slot]
		parts[#parts + 1] = slot .. ":" .. tostring(item)
		if type(item) == "table" then
			parts[#parts + 1] = tostring(item.base_stats) .. tostring(item.overclocks)
				.. tostring(item.traits) .. tostring(item.perks)
		end
	end
	return table.concat(parts, "|")
end

function BuildStats.read(profile, curios, Profile)
	local result = {
		totals = {}, sources = {}, curio_keys = {}, potential_totals = {}, potential_sources = {},
		potential_live = {}, potential_blocked = {},
		complete = true, selected = 0, missing = {}, potential_missing = {},
	}
	-- The first walk over the build's buffs only collects their names; stats are
	-- read on the second, when every gated stat's readers are known.
	local collecting = false
	local live
	local function unknown(reason)
		if collecting then return end
		result.complete = false
		result.missing[#result.missing + 1] = reason
	end
	local deps = BuildStats.deps
	local settings, buffs, sheet = deps.settings, deps.buffs, deps.sheet
	local links, ability_buffs = deps.links, deps.abilities
	local gated, gear, buff_reads = deps.gated, deps.gear, deps.buff_reads
	local archetype = type(profile) == "table" and profile.archetype
	if type(archetype) == "table" then
		result.base_health = archetype.health
		result.base_toughness = type(archetype.toughness) == "table" and archetype.toughness.max or nil
	end
	local missing_input = type(archetype) ~= "table" and "class"
		or type(profile.talents) ~= "table" and "talents"
		or (type(settings) ~= "table" or type(buffs) ~= "table" or type(links) ~= "table" or type(ability_buffs) ~= "table"
			or type(gated) ~= "table" or type(gear) ~= "table" or type(buff_reads) ~= "table"
			or not sheet or type(sheet.class_loadout) ~= "function") and "game data"
	if missing_input then
		unknown(missing_input)
		return result
	end
	local kinds, bases = {}, {}
	for key, kind in pairs(settings.stat_buff_types or {}) do kinds[key] = kind end
	for key, kind in pairs(settings.meta_stat_buff_types or {}) do kinds[key] = kind end
	for key, base in pairs(settings.stat_buff_type_base_values or {}) do bases[key] = base end
	for key, base in pairs(settings.meta_stat_buff_type_base_values or {}) do bases[key] = base end
	local function add(id, value, source)
		if collecting or not live(id) then return end
		local kind, base = kinds[id], bases[id]
		if not kind or not finite(base) or not finite(value) then
			result.totals[id] = false
			unknown(id .. " from " .. tostring(source))
		elseif result.totals[id] ~= false then
			local current = result.totals[id]
			if current == nil then current = base end
			if kind == "multiplicative_multiplier" then current = current * value
			elseif kind == "max_value" then current = math.max(current, value)
			elseif kind == "value" or kind == "additive_multiplier" then current = current + value
			else current = false; unknown(id .. " from " .. tostring(source)) end
			result.totals[id] = current
		end
		result.sources[id] = result.sources[id] or {}
		result.sources[id][#result.sources[id] + 1] = source
	end
	-- live: the game calculates the value from combat state, so it has no fixed peak.
	local function potential_unknown(id, source, live_value)
		if collecting or not live(id) then return end
		if live_value then result.potential_live[id] = true else result.potential_blocked[id] = true end
		result.potential_totals[id] = false
		result.potential_missing[#result.potential_missing + 1] = id .. " from " .. tostring(source)
	end
	local function potential_add(id, value, source, stacks)
		if collecting or not live(id) then return end
		local kind, base = kinds[id], bases[id]
		if not kind or not finite(base) or not finite(value) then
			potential_unknown(id, source)
			return
		end
		local current = result.potential_totals[id]
		if current == false then return end
		if current == nil then current = base end
		for _ = 1, stacks or 1 do
			if kind == "multiplicative_multiplier" then current = current * value
			elseif kind == "max_value" then current = math.max(current, value)
			elseif kind == "value" or kind == "additive_multiplier" then current = current + value
			else potential_unknown(id, source); return end
		end
		result.potential_totals[id] = current
		result.potential_sources[id] = result.potential_sources[id] or {}
		result.potential_sources[id][#result.potential_sources[id] + 1] = source
	end
	local function talent_name(id, points)
		local definition = archetype.talents and archetype.talents[id]
		local title = Profile.talent_name(definition, points)
		return title ~= "" and plain(title) or I18n.text("wl_build_unknown_talent")
	end
	-- Resolve replacements, base talents, shared identifiers and tiers exactly as
	-- the lobby/talent extension do. The destination is owned by this calculation.
	local resolved = { passives = {}, coherency = {}, special_rules = {}, buff_template_tiers = {},
		ability = {}, blitz = {}, pocketable = {} }
	local ok = pcall(sheet.class_loadout, profile, resolved, nil, profile.talents, true)
	if not ok then unknown("talent tree"); return result end
	if archetype.name == "psyker" and type(resolved.passives.psyker_passive_souls_from_elite_kills) == "table" then
		local increased = resolved.special_rules.psyker_increased_max_souls ~= nil
		local template_name = increased and "psyker_souls_increased_max_stacks" or "psyker_souls"
		local soul_template = buffs[template_name]
		local capacity = type(soul_template) == "table" and soul_template.max_stacks
		if not finite(capacity) then
			local talent_settings = optional("scripts/settings/talent/talent_settings")
			local psyker_settings = type(talent_settings) == "table" and talent_settings.psyker_2
			local capacity_settings = type(psyker_settings) == "table"
				and (increased and psyker_settings.offensive_2_1 or psyker_settings.passive_1)
			capacity = type(capacity_settings) == "table"
				and (increased and capacity_settings.max_souls_talent or capacity_settings.base_max_souls)
		end
		if finite(capacity) then result.warp_charge_capacity = capacity end
	end
	for _, id in ipairs(sorted_keys(profile.talents)) do
		local data = profile.talents[id]
		local points = tier(data)
		local is_node = type(data) == "table" and data.node_name
		if finite(points) and points > 0 and (is_node or not (archetype.base_talents or {})[id]) then
			result.selected = result.selected + 1
		end
	end
	local rules = {}
	for _, rule in pairs(resolved.special_rules) do rules[rule] = true end
	local ability_names = {}
	for _, slot in ipairs({ "combat_ability", "grenade_ability", "pocketable_ability" }) do
		local ability = resolved[slot]
		if type(ability) == "table" and ability.name then ability_names[ability.name] = true end
	end
	-- CompanionSpawnerExtension.should_have_companion.
	local has_companion = archetype.companion_breed ~= nil and not rules.disable_companion
	local gear_names = carried_gear(profile.loadout, resolved, deps.get_item)
	local carried_buffs = {}
	-- A gated stat applies only when something the build carries reads it.
	live = function(key)
		local gate = gated[key]
		if gate == nil then return true end
		if gate.dead then return false end
		if gate.companion and has_companion then return true end
		for _, name in ipairs(gate.abilities or EMPTY_TABLE) do
			if ability_names[name] then return true end
		end
		if not gate.gear then return false end
		if gear_names == nil then return true end
		for name in pairs(gear_names) do
			local reads = gear[name]
			if reads == nil or lists(reads, key) then return true end
		end
		for name in pairs(carried_buffs) do
			if lists(buff_reads[name] or EMPTY_TABLE, key) then return true end
		end
		return false
	end
	local charge_scaled, linked
	local read_template
	-- Stimm talents tier their own passive buff, named after the talent.
	local function talent_tier(talent)
		return resolved.buff_template_tiers[talent] or tier(profile.talents[talent]) or 0
	end
	local tiers = setmetatable({}, { __index = function(_, talent) return talent_tier(talent) end })
	-- Buffs a talent buff adds to the player at runtime, from the generated map.
	-- Each is read once: the game stacks one instance however many talents add it.
	local function read_links(name, title, peak)
		for _, link in ipairs(links[name] or EMPTY_TABLE) do
			local count = link.talent and talent_tier(link.talent)
			if not linked[link.name] and count ~= 0 then
				linked[link.name] = true
				if link.always and not peak then
					read_template(link.name, title, "passive")
				else
					read_template(link.name, title, link.once and "once" or "peak", count)
				end
			end
		end
	end
	-- mode passive: a talent's own buff. once: added a single time at start and
	-- possibly kept. peak: added by procs or abilities, so it only exists in
	-- combat. count: a known number of adds instead of the template's max stacks.
	read_template = function(name, title, mode, count)
		carried_buffs[name] = true
		local template = buffs[name]
		if type(template) ~= "table" then
			unknown("buff " .. tostring(name) .. " from " .. title)
			return
		end
		local known = KNOWN_CLASSES[template.class_name]
		local overrides = template.talent_overrides
		local rank = resolved.buff_template_tiers[name] or 1
		local override = type(overrides) == "table" and overrides[math.min(rank, #overrides)] or nil
		-- Buff.stat_buff_stacking_count: stat applications for a stack count.
		local max_stacks = tonumber(override and override.max_stacks or template.max_stacks) or 1
		local stack_cap = tonumber(template.max_stat_stacks) or max_stacks
		local stack_offset = tonumber(template.stack_offset) or 0
		local function applications(stacks)
			return math.floor(math.max(0, math.min(stacks + stack_offset, stack_cap)))
		end
		-- A talent's own buff lives all mission unless something can end it; its
		-- first stack is then always on and only the stacks above it need combat.
		local permanent = mode == "passive" and known and template.class_name ~= "stepped_stat_buff"
			and not template.duration and not template.conditional_exit_func
			and not template.conditional_stack_exit_func
		local always_count = permanent and applications(1) or 0
		local peak_stacks = count and math.min(count, max_stacks) or mode == "once" and 1 or max_stacks
		local stack_count = applications(peak_stacks)
		local stacks_known = true
		if BuildStats.PEAK_STACKS[name] then
			local ok, value = pcall(BuildStats.PEAK_STACKS[name], template, rules, deps.talent_settings or EMPTY_TABLE)
			stacks_known = ok and finite(value)
			if stacks_known then stack_count = value end
		end
		local stats = {}
		for key, value in pairs(template.stat_buffs or {}) do
			stats[key] = override and override.stat_buffs and override.stat_buffs[key] or value
		end
		local dynamic = {}
		for key, value in pairs(stats) do
			local multiplier = (template.stat_buff_multipliers or EMPTY_TABLE)[key]
			if multiplier == nil then multiplier = template.stat_buff_multiplier end
			if permanent and type(multiplier) ~= "function" then
				local numeric = finite(value) and value * (type(multiplier) == "number" and multiplier or 1)
				for _ = 1, always_count do add(key, numeric or value, title) end
				if stack_count > always_count then dynamic[key] = stack_count - always_count end
			else
				if VITALS[key] and mode ~= "peak" then
					-- Unsupported mechanics may alter a displayed vital. Do not
					-- present the remaining contributions as its complete total.
					add(key, false, title)
				end
				dynamic[key] = stack_count
			end
		end
		local function peak_value(id, value)
			if finite(value) then return value end
			if type(value) == "table" then
				local low, high = value.min, value.max
				if finite(low) and finite(high) then
					local kind, neutral = kinds[id], 0
					if kind == "multiplicative_multiplier" then
						neutral = 1
					elseif kind == "max_value" then
						neutral = bases[id]
					end
					if not finite(neutral) then return nil end
					return math.abs(low - neutral) >= math.abs(high - neutral) and low or high
				end
			end
		end
		local function potential_map(map, stacks, stat_overrides)
			if type(map) ~= "table" then return end
			local multipliers = template.stat_buff_multipliers or EMPTY_TABLE
			for key, value in pairs(map) do
				if type(stat_overrides) == "table" and stat_overrides[key] ~= nil then
					value = stat_overrides[key]
				end
				local multiplier = multipliers[key]
				if multiplier == nil then multiplier = template.stat_buff_multiplier end
				local numeric = known and stacks_known and peak_value(key, value)
				if type(multiplier) == "function" and numeric then
					charge_scaled[#charge_scaled + 1] = { key = key, value = numeric,
						multiplier = multiplier, title = title, stacks = stacks, name = name,
						template = template, stack_count = peak_stacks, max_stacks = max_stacks }
				else
					if type(multiplier) == "number" and finite(multiplier) and numeric then
						numeric = numeric * multiplier
					end
					if numeric then
						potential_add(key, numeric, title, stacks)
					else
						potential_unknown(key, title)
					end
				end
			end
		end
		local function override_of(map_name)
			return override and override[map_name]
		end
		for key, count in pairs(dynamic) do potential_map({ [key] = stats[key] }, count, nil) end
		local rule = (deps.rule_gates or EMPTY_TABLE)[name]
		if not rule or rules[rule] then
			potential_map(template.conditional_stat_buffs, stack_count, override_of("conditional_stat_buffs"))
		end
		potential_map(template.proc_stat_buffs, stack_count, override_of("proc_stat_buffs"))
		potential_map(template.meta_stat_buffs, stack_count, override_of("meta_stat_buffs"))
		potential_map(override_of("lerped_stat_buffs") or template.lerped_stat_buffs, stack_count, nil)
		potential_map(override_of("conditional_lerped_stat_buffs") or template.conditional_lerped_stat_buffs, stack_count, nil)
		-- SteppedStatBuff applies one table, chosen by the stack count clamped to
		-- max_stacks. Step functions run only in game, so they peak at the top step.
		local steps = override_of("stepped_stat_buffs") or template.stepped_stat_buffs
		if type(steps) == "table" and #steps > 0 then
			local step_funcs = template.bonus_step_func or template.min_max_step_func
			local step = step_funcs and #steps or math.min(#steps, stack_count)
			if type(steps[step]) == "table" then
				potential_map(steps[step], 1, nil)
			else
				for _, entry in pairs(steps) do
					for key in pairs(type(entry) == "table" and entry or EMPTY_TABLE) do potential_unknown(key, title) end
				end
			end
		end
		-- A stat map this reader does not apply is shown as unknown, never dropped.
		for field, map in pairs(template) do
			if type(field) == "string" and field:find("stat_buffs$") and not READ_MAPS[field] and type(map) == "table" then
				for key, value in pairs(map) do
					if type(key) == "string" then
						potential_unknown(key, title)
					elseif type(value) == "table" then
						for nested in pairs(value) do
							if type(nested) == "string" then potential_unknown(nested, title) end
						end
					end
				end
			end
		end
		read_links(name, title, mode ~= "passive")
	end
	local function rules_allow(entry)
		for _, rule in ipairs(entry.rule or EMPTY_TABLE) do
			if not rules[rule] then return false end
		end
		for _, rule in ipairs(entry.unless or EMPTY_TABLE) do
			if rules[rule] then return false end
		end
		return true
	end
	local function walk()
		charge_scaled, linked = {}, {}
		-- The player is in their own coherency, so their aura buffs apply to them.
		for _, group in ipairs({ resolved.passives, resolved.coherency }) do
			for _, id in ipairs(sorted_keys(group)) do
				local title = talent_name(id, tier(profile.talents[id]) or 1)
				for _, name in ipairs(group[id]) do
					read_template(name, title, "passive")
				end
			end
		end
		-- Buffs the build's abilities put on the player when used, from the map.
		for _, slot in ipairs({ { "combat_ability", "ability" }, { "grenade_ability", "blitz" }, { "pocketable_ability", "pocketable" } }) do
			local ability, talent = resolved[slot[1]], resolved[slot[2]].talent
			local ability_name = type(ability) == "table" and ability.name
			if ability_name then
				local title = type(talent) == "table" and talent_name(talent.name, 1) or ability_name
				for _, entry in ipairs(ability_buffs[ability_name] or EMPTY_TABLE) do
					if rules_allow(entry) and not linked[entry.name] then
						linked[entry.name] = true
						read_template(entry.name, title, "peak")
					end
				end
			end
		end
	end
	collecting = true
	walk()
	collecting = false
	walk()
	if #charge_scaled > 0 then
		-- Same formula as PlayerUnitAbilityExtension.max_ability_charges, with
		-- extra-charge talents at their peak.
		local ability = resolved.combat_ability
		local charges = type(ability) == "table" and ability.max_charges
		local stat = type(ability) == "table" and ability.stat_buff
		if finite(charges) and stat then
			local base, static, potential = bases[stat], result.totals[stat], result.potential_totals[stat]
			charges = finite(base) and static ~= false and potential ~= false
				and charges + (static or base) + (potential or base) - base or nil
		end
		for _, entry in ipairs(charge_scaled) do
			local multiplier = multiplier_at_peak(entry, charges, tiers)
			if multiplier == nil then multiplier = live_peak(entry, rules, deps.talent_settings) end
			if multiplier then
				potential_add(entry.key, entry.value * multiplier, entry.title, entry.stacks)
			elseif multiplier == nil then
				potential_unknown(entry.key, entry.title, true)
			end
		end
	end
	-- Teammates' auras are left out: a lobby profile does not establish who
	-- will be in coherency during the mission.
	curios = curios or Curios.read(profile.loadout, Profile.rating, Profile.trait_name, Profile.trait_description)
	for i, curio in ipairs(curios or {}) do
		for _, bonus in ipairs(curio.bonuses or {}) do
			for key, value in pairs(Curios.combine({ bonus })) do
				result.curio_keys[key] = true
				local base = bases[key]
				if finite(value) and kinds[key] ~= "multiplicative_multiplier" and finite(base) then value = value - base end
				add(key, value, I18n.format("wl_build_curio_source", i, Curios.label(bonus.key)))
			end
		end
	end
	for key, potential in pairs(result.potential_totals) do
		local static = result.totals[key]
		if potential == false or static == false then
			result.potential_totals[key] = false
			if static == false then result.potential_blocked[key] = true end
		else
			local base = bases[key]
			if finite(base) and finite(potential) and finite(static or base) then
				local kind = kinds[key]
				if kind == "multiplicative_multiplier" then
					result.potential_totals[key] = base ~= 0 and (static or base) * (potential / base) or false
				elseif kind == "max_value" then
					result.potential_totals[key] = math.max(static or base, potential)
				else
					result.potential_totals[key] = (static or base) + (potential - base)
				end
			else
				result.potential_totals[key] = false
				result.potential_blocked[key] = true
			end
		end
	end
	result.bases, result.kinds = bases, kinds
	local function value(id)
		if result.totals[id] == false then return nil end
		return result.totals[id] or bases[id]
	end
	local function vitals(lookup)
		local health, toughness
		local hp, hp_mul = lookup("max_health_modifier"), lookup("max_health_multiplier")
		local tough, bonus, extra = lookup("toughness"), lookup("toughness_bonus"), lookup("toughness_bonus_flat")
		if finite(archetype.health) and finite(hp) and finite(hp_mul) then
			health = math.ceil(archetype.health * hp * hp_mul)
		end
		local base_toughness = type(archetype.toughness) == "table" and archetype.toughness.max
		if finite(base_toughness) and finite(tough) and finite(bonus) and finite(extra) then
			toughness = math.ceil((base_toughness + tough) * bonus) + extra
		end
		return health, toughness
	end
	if result.complete then
		result.health, result.toughness = vitals(value)
		result.peak_health, result.peak_toughness = vitals(function(id)
			local potential = result.potential_totals[id]
			if potential == false then return nil end
			if potential ~= nil then return potential end
			return value(id)
		end)
	end
	return result
end

local function formatted(result, key, totals)
	local n = (totals or result.totals)[key]
	if n == nil then n = result.bases[key] end
	if n == false then
		local live = totals == result.potential_totals and result.potential_live[key] and not result.potential_blocked[key]
		return live and I18n.text("wl_build_live") or "?"
	end
	if not finite(n) then return "?" end
	local kind = result.kinds[key]
	local base = result.bases[key]
	local percent = kind == "additive_multiplier" or kind == "multiplicative_multiplier"
		or PERCENT_VALUES[key] or Curios.STACK_MODE[key] == "percent_value"
	n = percent and (n - base) * 100 or n
	if RESISTANCES[key] then n = -n end
	if math.abs(n) < 0.05 then n = 0 end
	local text = string.format("%+.1f", n):gsub("%.0$", "")
	return text .. (percent and "%" or "")
end

function BuildStats.summary(profile, curios, Profile)
	local result = BuildStats.read(profile, curios, Profile)
	local function gain(total, base)
		return finite(total) and finite(base) and number_text(total - base, true) or "?"
	end
	local rows = {
		{ label = I18n.text("wl_build_vitals_heading"), tone = "accent", table_heading = true,
			value_keys = { "max_health_modifier", "toughness_bonus" },
			values = { I18n.text("wl_build_health"), I18n.text("wl_build_toughness") } },
		{ label = I18n.text("wl_build_stamina_base"), tone = "muted",
			values = { number_text(result.base_health), number_text(result.base_toughness) } },
		{ label = I18n.text("wl_build_stamina_build"), tone = "value", value_tone = "accent",
			values = { gain(result.health, result.base_health), gain(result.toughness, result.base_toughness) } },
		{ label = I18n.text("wl_build_vitals_total"), tone = "total",
			values = { number_text(result.health), number_text(result.toughness) } },
	}
	local function add_row(row)
		rows[#rows + 1] = row
	end
	local has_peak, has_live = false, false
	local vital_peaks = {}
	for i, vital in ipairs(PEAK_VITALS) do
		vital_peaks[i] = ""
		for _, key in ipairs(vital.keys) do
			if result.potential_totals[key] ~= nil then vital_peaks[i] = number_text(result[vital.total]) end
		end
	end
	if vital_peaks[1] ~= "" or vital_peaks[2] ~= "" then
		has_peak = true
		add_row({ label = I18n.text("wl_build_peak"), tone = "label", value_tone = "accent", values = vital_peaks })
	end
	local function gunner_resistance(totals)
		for _, key in ipairs(GUNNER_RESISTANCE_KEYS) do
			local value = totals[key]
			if value ~= nil and (value == false or value ~= result.bases[key] or result.curio_keys[key]) then
				return formatted(result, key, totals)
			end
		end
		return ""
	end
	local function game_stamina_total(wield_slot)
		local ok_module, PlayerStats = pcall(require,
			"scripts/ui/view_elements/view_element_player_stats/view_element_player_stats")
		if not ok_module or type(PlayerStats) ~= "table" or type(PlayerStats._generate_stats) ~= "function" then
			return nil
		end
		local ok_stats, stats = pcall(PlayerStats._generate_stats, {
			_profile = profile, _wield_slot_name = wield_slot,
		})
		if ok_stats and type(stats) == "table" then
			for _, stat in ipairs(stats) do
				if stat.id == "stamina" and finite(stat.data) then
					return stat.data
				end
			end
		end
		return nil
	end
	-- The game's total above is authoritative. Reuse its weapon-template
	-- helpers only to expose the weapon's part of that total in the table.
	local function weapon_stamina_modifier(wield_slot)
		local loadout = type(profile) == "table" and profile.loadout
		local item = type(loadout) == "table" and loadout[wield_slot]
		if type(item) ~= "table" then return nil end
		local ok_template, WeaponTemplate = pcall(require, "scripts/utilities/weapon/weapon_template")
		local ok_tweaks, WeaponTweakTemplates = pcall(require,
			"scripts/extension_systems/weapon/utilities/weapon_tweak_templates")
		local ok_settings, TweakSettings = pcall(require,
			"scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings")
		if not ok_template or not ok_tweaks or not ok_settings
			or type(WeaponTemplate) ~= "table" or type(WeaponTweakTemplates) ~= "table"
			or type(TweakSettings) ~= "table" then
			return nil
		end
		local ok_weapon, weapon_template = pcall(WeaponTemplate.weapon_template_from_item, item)
		if not ok_weapon or type(weapon_template) ~= "table" then return nil end
		if not weapon_template.stamina_template then return 0 end
		local ok_lerp, lerp_values = pcall(WeaponTweakTemplates.calculate_lerp_values,
			weapon_template, item.base_stats or EMPTY_TABLE, item.overclocks or EMPTY_TABLE,
			item.perks or EMPTY_TABLE, EMPTY_TABLE, nil)
		if not ok_lerp or type(lerp_values) ~= "table" then return nil end
		local ok_create, tweaks = pcall(WeaponTweakTemplates.create, lerp_values, weapon_template)
		if not ok_create or type(tweaks) ~= "table" then return nil end
		local template_type = TweakSettings.template_types and TweakSettings.template_types.stamina
		local stamina_templates = template_type and tweaks[template_type]
		local stamina = stamina_templates and stamina_templates[weapon_template.stamina_template]
		local modifier = stamina and stamina.stamina_modifier
		return finite(modifier) and modifier or 0
	end
	local loadout = type(profile) == "table" and profile.loadout
	if type(loadout) == "table" and (loadout.slot_primary or loadout.slot_secondary) then
		local melee_total = game_stamina_total("slot_primary")
		local ranged_total = game_stamina_total("slot_secondary")
		local archetype = profile.archetype
		local class_stamina = type(archetype) == "table" and type(archetype.stamina) == "table"
			and archetype.stamina.base_stamina
		if not finite(class_stamina) then class_stamina = 1 end
		local melee_weapon = weapon_stamina_modifier("slot_primary")
		local ranged_weapon = weapon_stamina_modifier("slot_secondary")
		local function need(value, reason)
			if not finite(value) then result.missing[#result.missing + 1] = reason end
		end
		need(melee_total, "melee stamina total")
		need(ranged_total, "ranged stamina total")
		need(melee_weapon, "melee weapon stamina")
		need(ranged_weapon, "ranged weapon stamina")
		local function remainder(total, weapon)
			if finite(total) and finite(weapon) then
				return number_text(total - class_stamina - weapon, true)
			end
			return "?"
		end
		add_row({ label = I18n.text("wl_build_stamina_heading"), tone = "accent", table_heading = true,
			values = { I18n.text("wl_build_stamina_melee"), I18n.text("wl_build_stamina_ranged") } })
		add_row({ label = I18n.text("wl_build_stamina_base"), tone = "muted",
			values = { number_text(class_stamina), number_text(class_stamina) } })
		add_row({ label = I18n.text("wl_build_stamina_weapon"), tone = "label", value_tone = "accent",
			values = { number_text(melee_weapon, true), number_text(ranged_weapon, true) } })
		add_row({ label = I18n.text("wl_build_stamina_build"), tone = "value", value_tone = "accent",
			values = { remainder(melee_total, melee_weapon), remainder(ranged_total, ranged_weapon) } })
		add_row({ label = I18n.text("wl_build_stamina_total"), tone = "total",
			values = { number_text(melee_total), number_text(ranged_total) } })
		local peak_stamina = result.potential_totals.stamina_modifier
		if peak_stamina ~= nil then
			local static = result.totals.stamina_modifier
			if static == nil then static = result.bases.stamina_modifier end
			local function at_peak(total)
				return finite(total) and finite(peak_stamina) and finite(static)
					and number_text(total + peak_stamina - static) or "?"
			end
			has_peak = true
			add_row({ label = I18n.text("wl_build_peak"), tone = "label", value_tone = "accent",
				values = { at_peak(melee_total), at_peak(ranged_total) } })
		end
	end
	local seen = {}
	local bonus_categories = new_bonus_categories()
	local bonus_rows = {}
	local function shown(totals, key, curio)
		local value = totals[key]
		return value ~= nil and (value == false or value ~= result.bases[key] or curio and result.curio_keys[key])
	end
	local function bonus(key)
		if seen[key] then return end
		seen[key] = true
		local label, always, peak, stat_key
		if key == WARP_CHARGE_CAPACITY_KEY then
			label = I18n.text("wl_build_warp_charge_capacity")
			always = finite(result.warp_charge_capacity) and number_text(result.warp_charge_capacity) or ""
		elseif key == GUNNER_SUMMARY_KEY then
			for _, gunner_key in ipairs(GUNNER_RESISTANCE_KEYS) do seen[gunner_key] = true end
			label = I18n.text("wl_build_gunner_resistance")
			always, peak = gunner_resistance(result.totals), gunner_resistance(result.potential_totals)
		elseif not GUNNER_RESISTANCE_SET[key] and not VITALS[key] then
			label, stat_key = stat_label(key), key
			always = shown(result.totals, key, true) and formatted(result, key) or ""
			peak = shown(result.potential_totals, key) and formatted(result, key, result.potential_totals) or ""
		end
		peak = peak or ""
		if label and (always ~= "" or peak ~= "") then
			has_peak = has_peak or peak ~= ""
			has_live = has_live or peak == I18n.text("wl_build_live")
			local row = { label = label, stat_key = stat_key, values = { always, peak },
				value_tone = "accent", optional = true }
			add_categorized_bonus(bonus_categories, key, row)
			bonus_rows[#bonus_rows + 1] = row
		end
	end
	for _, group in ipairs(SUMMARY_GROUPS) do
		for _, key in ipairs(group) do bonus(key) end
	end
	local keys = {}
	for key in pairs(result.totals) do keys[key] = true end
	for key in pairs(result.potential_totals) do keys[key] = true end
	for _, key in ipairs(sorted_keys(keys)) do bonus(key) end
	local columns = has_peak and { I18n.text("wl_build_always"), I18n.text("wl_build_peak") } or nil
	if not has_peak then
		for _, row in ipairs(bonus_rows) do row.values = { row.values[1] } end
	end
	if #bonus_rows > 0 then
		add_row({ label = I18n.text("wl_build_bonus_section"), tone = "accent",
			summary_heading = true, summary_section = true, values = columns })
		for _, category in ipairs(BONUS_CATEGORY_ORDER) do
			local category_rows = bonus_categories[category]
			if #category_rows > 0 then
				add_row({ label = I18n.text(BONUS_CATEGORY_LABELS[category]),
					tone = "accent", summary_heading = true })
				for _, row in ipairs(category_rows) do add_row(row) end
			end
		end
	end
	return {
		title = I18n.text("wl_build_scope"), rows = rows, missing = result.missing,
		potential_missing = result.potential_missing,
		notes = has_peak and (I18n.text("wl_build_talent_peak_note")
			.. (has_live and " " .. I18n.text("wl_build_live_note") or "")) or nil,
	}
end

return BuildStats
