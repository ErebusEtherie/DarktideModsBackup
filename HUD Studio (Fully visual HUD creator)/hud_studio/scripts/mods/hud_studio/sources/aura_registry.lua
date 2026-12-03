

local KIND_AURA = "aura"
local KIND_PROC_COOLDOWN = "proc_cooldown"

local Registry = {}

Registry.ENTRIES = {

	{ archetype = "veteran", talent = "veteran_aura_gain_ammo_on_elite_kill", base = true, kind = KIND_PROC_COOLDOWN, buffs = { "veteran_aura_gain_ammo_on_elite_kill" } },
	{ archetype = "veteran", talent = "veteran_movement_speed_coherency", kind = KIND_AURA, buffs = { "veteran_movement_speed_coherency" } },
	{ archetype = "veteran", talent = "veteran_increased_damage_coherency", kind = KIND_AURA, buffs = { "veteran_damage_coherency" } },

	{ archetype = "veteran", talent = "veteran_aura_gain_ammo_on_elite_kill_improved", kind = KIND_PROC_COOLDOWN, buffs = { "veteran_aura_gain_ammo_on_elite_kill_improved" } },

	{ archetype = "zealot", talent = "zealot_toughness_damage_coherency", base = true, kind = KIND_AURA, buffs = { "zealot_coherency_toughness_damage_resistance" } },
	{ archetype = "zealot", talent = "zealot_toughness_damage_reduction_coherency_improved", kind = KIND_AURA, buffs = { "zealot_coherency_toughness_damage_resistance_improved" } },
	{ archetype = "zealot", talent = "zealot_corruption_healing_coherency_improved", kind = KIND_AURA, buffs = { "zealot_preacher_coherency_corruption_healing_improved" } },
	{ archetype = "zealot", talent = "zealot_stamina_cost_multiplier_aura", kind = KIND_AURA, buffs = { "zealot_stamina_cost_multiplier_aura" } },

	{ archetype = "ogryn", talent = "ogryn_melee_damage_coherency", base = true, kind = KIND_AURA, buffs = { "ogryn_coherency_increased_melee_damage" } },
	{ archetype = "ogryn", talent = "ogryn_melee_damage_coherency_improved", kind = KIND_AURA, buffs = { "ogryn_melee_damage_coherency_improved" } },
	{ archetype = "ogryn", talent = "ogryn_damage_vs_suppressed_coherency", kind = KIND_AURA, buffs = { "ogryn_aura_increased_damage_vs_suppressed" } },
	{ archetype = "ogryn", talent = "ogryn_toughness_regen_aura", kind = KIND_AURA, buffs = { "ogryn_toughness_regen_aura" } },

	{ archetype = "psyker", talent = "psyker_aura_ability_cooldown", base = true, kind = KIND_AURA, buffs = { "psyker_aura_ability_cooldown" } },
	{ archetype = "psyker", talent = "psyker_aura_damage_vs_elites", kind = KIND_AURA, buffs = { "psyker_aura_damage_vs_elites" } },
	{ archetype = "psyker", talent = "psyker_cooldown_aura_improved", kind = KIND_AURA, buffs = { "psyker_aura_ability_cooldown_improved" } },
	{ archetype = "psyker", talent = "psyker_aura_crit_chance_aura", kind = KIND_AURA, buffs = { "psyker_aura_crit_chance_aura" } },

	{ archetype = "adamant", talent = "adamant_companion_aura", base = true, kind = KIND_AURA, buffs = { "adamant_companion_aura_base" } },
	{ archetype = "adamant", talent = "adamant_companion_coherency", kind = KIND_AURA, buffs = { "adamant_companion_aura" } },
	{ archetype = "adamant", talent = "adamant_reload_speed_aura", kind = KIND_AURA, buffs = { "adamant_reload_speed_aura" } },
	{ archetype = "adamant", talent = "adamant_damage_vs_staggered_aura", kind = KIND_AURA, buffs = { "adamant_damage_vs_staggered_aura" } },

	{ archetype = "broker", talent = "broker_aura_gunslinger", base = true, kind = KIND_AURA, buffs = { "broker_aura_gunslinger" } },
	{ archetype = "broker", talent = "broker_aura_gunslinger_improved", kind = KIND_AURA, buffs = { "broker_aura_gunslinger_improved" } },
	{ archetype = "broker", talent = "broker_coherency_melee_damage", kind = KIND_AURA, buffs = { "broker_coherency_melee_damage" } },
	{ archetype = "broker", talent = "broker_coherency_anarchist", kind = KIND_AURA, buffs = { "broker_coherency_critical_chance" } },

	{ archetype = "cryptic", talent = "cryptic_coherency_regen_aura", base = true, kind = KIND_AURA, buffs = { "cryptic_coherency_regen_aura" } },
	{ archetype = "cryptic", talent = "cryptic_coherency_regen_aura_improved", kind = KIND_AURA, buffs = { "cryptic_coherency_regen_aura_improved" } },

	{ archetype = "cryptic", talent = "cryptic_ammo_aura", kind = KIND_AURA, buffs = { "cryptic_coherency_empty" } },
	{ archetype = "cryptic", talent = "cryptic_aura_weapon_improved", kind = KIND_AURA, buffs = { "cryptic_aura_weapon_improved" } },
}

return Registry
