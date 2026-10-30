-- stat_model.lua
-- Single source of truth for STTM stat handling:
--   * classification (flat / percentage / armor)
--   * damage-reduction & multiplier normalization math
--   * player-facing labels
--   * category assignment (defensive / offensive / utility)
--   * value formatting
--
-- Pure module: no dependency on _G.STTM, get_mod, or any engine global,
-- so it can be unit-tested in a bare Lua interpreter.

local StatModel = {}

-- ═══════════════════════════════════════════════════════════════════════════
-- CLASSIFICATION SETS
-- ═══════════════════════════════════════════════════════════════════════════

-- Stats that are genuinely flat (absolute, not a fraction/percentage) and must
-- NOT be scaled by 100.
local FLAT_ABS = {
    max_health = true, max_health_modifier = false,
    max_health_damage_taken = true,        -- True Grit: cap HP damage per hit (absolute HP, NOT a %)
    max_toughness = true, toughness = true,
    stamina = true,
    stamina_max = true,                    -- max-stamina grants are absolute stamina points
    stamina_modifier = true,               -- Veteran Stamina Boost: +1 stamina SEGMENT (absolute), NOT x100
    wounds = true,
    ammo_max = true, ammo_reserve = true,
    extra_consecutive_dodges = true,
    health_on_kill = true,
    coherency_regen = true,
    -- Integer / flat classes verified against live BuffTemplates values
    -- (ability_extra_charges = 1, extra_max_amount_of_grenades = 1,
    --  weapon_special_max_activations = 1, toughness_bonus_flat = 50,
    --  ability_cooldown_flat_reduction = -5). These are counts/amounts, NOT
    -- fractions — scaling them by 100 produced absurd "+100%" rows.
    ability_extra_charges = true,
    extra_max_amount_of_grenades = true,
    extra_max_amount_of_wounds = true,
    weapon_special_max_activations = true,
    ability_cooldown_flat_reduction = true,
    toughness_bonus_flat = true,
    chain_lightning_max_jumps = true,
    -- Flat/absolute stats whose buff_settings.stat_buff_types field type is
    -- "value"/"max_value": counts, durations, distances, radians — NOT fractions
    -- (default %-scaling would produce absurd "+500%" rows).
    arc_grenade_extra_arcs = true,
    chain_lightning_max_angle = true,
    chain_lightning_max_radius = true,
    coherency_stickiness_time_value = true,
    critical_strike_chance_to_damage_convert = true,
    lunge_distance = true,
    max_health_damage_taken_per_hit = true,
    ogryn_grenade_box_cluster_amount = true,
    sprint_dodge_reduce_angle_threshold_rad = true,
    syringe_duration = true,
    toughness_regen_percent = true,
}

-- Display units for flat stats that represent absolute resource/HP amounts.
-- Keyed by player-facing target (the key under flat_stats). Everything else
-- in the flat bucket stays unit-less (counts, angles, distances).
local FLAT_UNITS = {
    max_health = "Health",
    max_health_damage_taken = "Health",
    stamina = "Stamina",
    stamina_max = "Stamina",
    stamina_modifier = "Stamina",
    toughness_bonus_flat = "Toughness",
}

-- Raw stat keys that actually mean the SAME player-facing stat and must be
-- collapsed into one (otherwise one talent produces several near-identical rows).
-- Verified against live BuffTemplates output, e.g.:
--   * "cleave boost" -> max_hit_mass_attack_modifier + max_hit_mass_impact_modifier
--   * companion focus -> companion_damage_vs_special + companion_damage_vs_elites
local ALIASES = {
    max_hit_mass_attack_modifier  = "cleave",
    max_hit_mass_impact_modifier  = "cleave",
    max_hit_mass_attack           = "cleave",
    max_hit_mass_modifier         = "cleave",
    max_hit_mass                  = "cleave",
    max_melee_hit_mass_attack_modifier = "cleave",
    max_melee_hit_mass_impact_modifier = "cleave",
    max_melee_hit_mass_attack     = "cleave",
    max_melee_hit_mass_impact     = "cleave",
    max_melee_hit_mass_modifier   = "cleave",
    max_melee_hit_mass            = "cleave",
    ranged_max_hit_mass_attack_modifier = "ranged_cleave",
    ranged_max_hit_mass_impact_modifier = "ranged_cleave",
    ranged_max_hit_mass_attack    = "ranged_cleave",
    ranged_max_hit_mass_impact    = "ranged_cleave",
    ranged_max_hit_mass_modifier  = "ranged_cleave",
    ranged_max_hit_mass           = "ranged_cleave",
    melee_max_hit_mass_attack_modifier = "melee_cleave",
    melee_max_hit_mass_impact_modifier = "melee_cleave",
    melee_max_hit_mass_attack     = "melee_cleave",
    melee_max_hit_mass_impact     = "melee_cleave",
    melee_max_hit_mass_modifier   = "melee_cleave",
    melee_max_hit_mass            = "melee_cleave",
    companion_damage_vs_special   = "companion_damage",
    companion_damage_vs_elites    = "companion_damage",
    companion_damage_vs_elite     = "companion_damage",
    companion_damage_vs_specialist = "companion_damage",
    companion_damage_vs_melee       = "companion_damage",
    companion_damage_vs_ranged      = "companion_damage",
    impact_modifier               = "impact",
    stagger_duration_modifier     = "stagger",
    knockback_power_modifier      = "stagger",
    -- Merges chosen by the player: same player-facing stat under a family id.
    -- Attack/movement speeds are stored as 0.x fractions, so the target keeps the
    -- generic fraction handling instead of any *_multiplier formula.
    ranged_attack_speed           = "attack_speed",
    sprint_movement_speed         = "movement_speed",
    damage_vs_elites              = "elite_damage",
    krak_damage                   = "grenade_damage",
    damage_vs_ogryn_and_monsters  = "ogryn_damage",
}

-- Internal buff-system keys renamed to their player-facing stat, with the
-- correct normalization formula. These capture the many DR/cost forms Darktide
-- actually emits, including post-combat-talent variants.
--   mod_dr  : additive negative fraction -> DR% = -value*100 (value<0)
--   mul_dr  : multiplicative <1 -> DR% = (1-value)*100
--   mul_red : cost multiplier -> -reduction% = (1-value)*100
--   mul_ben : base-1 beneficial multiplier -> (value-1)*100
local SPECIAL = {
    -- Damage taken as additive modifiers (value<0 means reduction)
    toughness_damage_taken_modifier            = { target = "toughness_damage_reduction", kind = "mod_dr" },
    melee_toughness_damage_taken_modifier      = { target = "toughness_damage_reduction", kind = "mod_dr" },
    ranged_toughness_damage_taken_modifier     = { target = "toughness_damage_reduction", kind = "mod_dr" },
    damage_taken_modifier                      = { target = "damage_reduction", kind = "mod_dr" },
    melee_damage_taken_modifier                = { target = "damage_reduction", kind = "mod_dr" },
    ranged_damage_taken_modifier               = { target = "damage_reduction", kind = "mod_dr" },
    corruption_damage_taken_modifier           = { target = "damage_reduction", kind = "mod_dr" },
    -- Damage taken as multipliers (<1 means reduction)
    toughness_damage_taken_multiplier          = { target = "toughness_damage_reduction", kind = "mul_dr" },
    melee_toughness_damage_taken_multiplier    = { target = "toughness_damage_reduction", kind = "mul_dr" },
    ranged_toughness_damage_taken_multiplier   = { target = "toughness_damage_reduction", kind = "mul_dr" },
    damage_taken_multiplier                    = { target = "damage_reduction", kind = "mul_dr" },
    melee_damage_taken_multiplier              = { target = "damage_reduction", kind = "mul_dr" },
    ranged_damage_taken_multiplier             = { target = "damage_reduction", kind = "mul_dr" },
    damage_taken_from_toxic_gas_multiplier     = { target = "toxic_gas_resistance", kind = "mul_dr" },
    -- Cost reductions as multipliers (<1 means cheaper)
    block_cost_multiplier                      = { target = "block_cost", kind = "mul_red" },
    stamina_cost_multiplier                    = { target = "stamina_cost", kind = "mul_red" },
    dodge_cost_multiplier                      = { target = "dodge_cost", kind = "mul_red" },
    sprinting_cost_multiplier                  = { target = "sprint_cost", kind = "mul_red" },
    -- Attack speeds are VERIFIED additive fractions in Darktide buff templates
    -- (attack_speed = 0.1, melee_attack_speed = 0.1/0.15, ranged_attack_speed =
    -- 0.01/0.25) — competing *_multiplier buffs (e.g. dodge_speed_multiplier)
    -- are the ones stored as 1.x base-1 multipliers. Treat as +val*100.
    attack_speed                               = { target = "attack_speed", kind = "mod_add" },
    melee_attack_speed                         = { target = "attack_speed", kind = "mod_add" },
    ranged_fire_rate_modifier                  = { target = "attack_speed", kind = "mod_add" },
    stamina_regeneration_multiplier            = { target = "stamina_regen", kind = "mul_ben" },
    toughness_regen_rate_multiplier            = { target = "toughness_regen", kind = "mul_ben" },
    toughness_replenish_multiplier             = { target = "toughness_replenish", kind = "mul_ben" },
    toughness_coherency_regen_rate_multiplier  = { target = "coherency_regen", kind = "mul_ben" },
    movement_speed_modifier                    = { target = "movement_speed", kind = "mul_ben" },
    sprint_speed_modifier                      = { target = "movement_speed", kind = "mul_ben" },
    -- Plain additive-fraction modifiers remapped to their base target.
    crit_chance_modifier                        = { target = "crit_chance", kind = "mod_add" },
    power_modifier                              = { target = "power", kind = "mod_add" },
    block_cost_modifier                         = { target = "block_cost", kind = "mod_add" },
    -- cleave == max hit mass: one talent often emits BOTH keys for the same
    -- +X% bonus. Aliased via ALIASES below, kept here for clarity.
    max_hit_mass_attack_modifier                = { target = "cleave", kind = "mod_pct" },
    max_hit_mass_impact_modifier                = { target = "cleave", kind = "mod_pct" },
    -- Archetype-buff stats classed "multiplicative_multiplier" by
    -- buff_settings.stat_buff_types (values stored 1.x; sign depends on stat):
    --   mul_ben : >1 is the bonus         (slow-down reduction, smite gen)
    --   mul_red : <1 is the bonus         (vent speed up, warp block cost down)
    reload_decrease_movement_reduction          = { target = "reload_move_slow_reduction", kind = "mul_ben" },
    vent_warp_charge_decrease_movement_reduction = { target = "vent_move_slow_reduction", kind = "mul_ben" },
    vent_warp_charge_speed                      = { target = "vent_warp_charge_speed", kind = "mul_red" },
    warp_charge_amount_smite                    = { target = "warp_charge_amount_smite", kind = "mod_add" },
    warp_charge_block_cost                      = { target = "warp_charge_block_cost", kind = "mul_red" },
}

-- Internal buff-system keys already in additive-modifier form. Darktide stores
-- "X% better" bonuses as small fractions (0.1 = +10%) and reductions as
-- negatives (-0.15 = -15% / 15% reduction). These are normalized with /100.
local MOD_KEYWORDS = { "_modifier" }
local MUL_KEYWORDS = { "_multiplier" }
local DR_HINTS = { "damage_taken", "damage_reduction", "damage_resistance", "_dr", "reduction" }
local COST_HINTS = { "cost" }

StatModel.FLAT_ABS = FLAT_ABS
StatModel.SPECIAL = SPECIAL
StatModel.MOD_KEYWORDS = MOD_KEYWORDS
StatModel.MUL_KEYWORDS = MUL_KEYWORDS

-- Generic fallback keys that describe ABSOLUTE measurements rather than
-- fractions. Talents reference game values by many ad-hoc keys (durations,
-- distances, counts, radii, arc angles) that are not worth listing in FLAT_ABS
-- individually; a dry key like smoke_fog_duration or stamina_max must render
-- as a flat number (e.g. "+1") instead of an absurd "+10000%".
-- Only consulted in the LAST-chance fallback branch, so *_modifier/_multiplier
-- buff keys and known SPECIAL/FLAT_ABS keys keep their percentages.
local FALLBACK_FLAT = {
    "duration", "time", "distance", "radius", "angle",
    "arcs", "jumps", "amount", "count", "charges", "delay",
}

-- ═══════════════════════════════════════════════════════════════════════════
-- LABELS
-- ═══════════════════════════════════════════════════════════════════════════

local LABELS = {
    toughness_damage_reduction       = "Toughness DR",
    damage_reduction                 = "Damage Reduction",
    damage_resistance                = "Damage Reduction",
    max_toughness_modifier           = "Max Toughness",
    max_toughness                    = "Max Toughness",
    toughness                        = "Toughness",
    max_health_modifier              = "Max Health",
    max_health                       = "Max Health",
    max_health_damage_taken          = "Max HP Dmg/Hit",
    health                           = "Health",
    health_on_kill                   = "Health on Kill",
    attack_speed                     = "Attack Speed",
    melee_attack_speed               = "Melee Attack Speed",
    ranged_fire_rate_modifier        = "Ranged Fire Rate",
    crit_chance                      = "Crit Chance",
    crit_damage                      = "Crit Damage",
    critical_strike_chance           = "Crit Chance",
    critical_strike_damage           = "Crit Damage",
    melee_critical_strike_chance     = "Melee Crit Chance",
    ranged_critical_strike_chance    = "Ranged Crit Chance",
    melee_critical_strike_damage     = "Melee Crit Damage",
    ranged_critical_strike_damage    = "Ranged Crit Damage",
    melee_crit_chance_modifier       = "Melee Crit Chance",
    ranged_crit_chance_modifier      = "Ranged Crit Chance",
    melee_crit_chance                = "Melee Crit Chance",
    ranged_crit_chance               = "Ranged Crit Chance",
    melee_crit_damage                = "Melee Crit Damage",
    ranged_crit_damage               = "Ranged Crit Damage",
    power                            = "Power",
    power_modifier                   = "Power",
    power_level_modifier             = "Power",
    melee_power_modifier             = "Melee Power",
    melee_power_level_modifier       = "Melee Power",
    ranged_power_modifier            = "Ranged Power",
    ranged_power_level_modifier      = "Ranged Power",
    melee_damage                     = "Melee Damage",
    ranged_damage                    = "Ranged Damage",
    melee_damage_modifier            = "Melee Damage",
    ranged_damage_modifier           = "Ranged Damage",
    stamina                          = "Stamina",
    stamina_max                      = "Stamina",
    stamina_modifier                 = "Stamina",
    stamina_regen                    = "Stamina Regen",
    stamina_regen_modifier           = "Stamina Regen",
    stamina_regeneration_modifier    = "Stamina Regen",
    stamina_regeneration_multiplier  = "Stamina Regen",
    extra_consecutive_dodges         = "Effective Dodges",
    dodge_distance_modifier          = "Dodge Distance",
    dodge_distance                   = "Dodge Distance",
    dodge_speed_modifier             = "Dodge Speed",
    dodge_linger_time_modifier       = "Dodge Duration",
    toughness_regen                  = "Tough. Regen/s",
    toughness_regen_rate             = "Tough. Regen/s",
    toughness_regen_rate_modifier    = "Tough. Regen/s",
    toughness_regen_rate_multiplier  = "Tough. Regen/s",
    toughness_regen_modifier         = "Tough. Regen/s",
    toughness_regen_per_second       = "Tough. Regen/s",
    toughness_regeneration           = "Tough. Regen/s",
    toughness_extra_regen_rate       = "Tough. Extra Regen",
    toughness_replenishment          = "Tough. Replenish",
    toughness_replenish              = "Tough. Replenish",
    toughness_melee_replenish        = "Tough. on Melee Kill",
    toughness_replenish_multiplier   = "Tough. Replenish Mult",
    toughness_regen_delay_modifier   = "Tough. Regen Delay",
    toughness_coherency_regen_rate_modifier = "Coherency Regen",
    cooldown_reduction               = "Cooldown Reduction",
    combat_ability_cooldown_modifier = "Ability CDR",
    rending                          = "Rending",
    weakspot_damage                  = "Weakspot Damage",
    sprint_speed_modifier            = "Sprint Speed",
    movement_speed_modifier          = "Movement Speed",
    movement_speed                   = "Movement Speed",
    cleave_target_modifier           = "Cleave Targets",
    cleave_power_modifier            = "Cleave Power",
    cleave                           = "Cleave",
    cleave_target                    = "Cleave Targets",
    cleave_power                     = "Cleave Power",
    block_cost_modifier              = "Block Cost",
    block_cost_multiplier             = "Block Cost",
    block_cost                       = "Block Cost Reduction",
    stamina_cost                     = "Stamina Cost",
    dodge_cost                       = "Dodge Cost",
    sprint_cost                      = "Sprint Cost",
    corruption_damage_taken_modifier = "Corruption Resist",
    toughness_regen_delay_multiplier = "Tough. Regen Delay",
    melee_toughness_damage_taken_modifier   = "Melee Toughness DR",
    ranged_toughness_damage_taken_modifier  = "Ranged Toughness DR",
    sprinting_cost_multiplier        = "Sprint Cost",
    toxic_gas_resistance             = "Gas Resist",
    damage_taken_from_toxic_gas_multiplier = "Gas Resist",
    hit_mass_modifier                = "Hit Mass",
    max_hit_mass_attack_modifier     = "Cleave Targets",
    impact_modifier                  = "Impact",
    stagger_duration_modifier        = "Stagger Duration",
    knockback_power_modifier         = "Knockback",
    reload_speed_modifier            = "Reload Speed",
    tactical_reload_speed_modifier   = "Tactical Reload",
    warp_charge_speed_modifier       = "Warp Charge Speed",
    warp_charge_generation_modifier  = "Warp Charge Gen",
    peril_generation_modifier        = "Peril Generation",
    peril_accumulation_modifier      = "Peril Accumulation",
    peril_modifier                   = "Peril",
    coherency_regen_modifier         = "Coherency Regen",
    ammo_modifier                    = "Ammo",
    ammo_max_modifier                = "Clip Size",
    ammo_max                         = "Max Ammo",
    ammo_reserve                     = "Ammo Reserve",
    ammo_reserve_modifier            = "Ammo Reserve",
    bleed_damage_modifier            = "Bleed Damage",
    burn_damage_modifier             = "Burn Damage",
    bleed_damage                     = "Bleed Damage",
    burn_damage                      = "Burn Damage",
    warp_damage                      = "Warp Damage",
    suppression_resistance_modifier  = "Suppression Res",
    suppression_resistance           = "Suppression Res",
    grenade_damage                   = "Grenade Damage",
    wounds                           = "Wounds",
    unyielding_damage                = "Unyielding Dmg",
    unyielding_damage_modifier       = "Unyielding Dmg",
    carapace_damage                  = "Carapace Dmg",
    carapace_damage_modifier         = "Carapace Dmg",
    unarmored_damage                 = "Unarmored Dmg",
    unarmored_damage_modifier        = "Unarmored Dmg",
    flak_damage                      = "Flak Dmg",
    flak_damage_modifier             = "Flak Dmg",
    maniac_damage                    = "Maniac Dmg",
    maniac_damage_modifier           = "Maniac Dmg",
    specialist_damage                = "Specialist Dmg",
    specialist_damage_modifier       = "Specialist Dmg",
    elite_damage                     = "Elite Dmg",
    elite_damage_modifier            = "Elite Dmg",
    suppression_damage               = "Suppression Dmg",
    cleave                           = "Cleave",
    ranged_cleave                    = "Ranged Cleave",
    melee_cleave                     = "Melee Cleave",
    stamina_percent                  = "Stamina",
    companion_damage                 = "Companion Dmg",
    companion_damage_vs_special      = "Companion Dmg (Special)",
    companion_damage_vs_elites       = "Companion Dmg (Elite)",
    -- Coverage labels for the audit's 29 talent-reachable stat ids.
    ability_cooldown_flat_reduction  = "Ability CDR (flat)",
    ability_extra_charges            = "Ability Charges",
    ammo_reserve_capacity            = "Ammo Reserve",
    backstab_damage                  = "Backstab Dmg",
    chain_lightning_max_jumps        = "Chain Lightning Jumps",
    damage                           = "Damage",
    damage_near                      = "Close Range Dmg",
    damage_far                       = "Long Range Dmg",
    damage_vs_elites                 = "Elite Dmg",
    damage_vs_ogryn_and_monsters     = "Ogryn/Monstro Dmg",
    dodge_linger_time                = "Dodge Duration",
    extra_grenade_throw_chance       = "Grenade Reuse Chance",
    extra_max_amount_of_grenades     = "Max Grenades",
    extra_max_amount_of_wounds       = "Wounds",
    flanking_damage                  = "Flanking Dmg",
    frag_damage                      = "Frag Grenade Dmg",
    krak_damage                      = "Krak Grenade Dmg",
    melee_heavy_damage               = "Heavy Attack Dmg",
    ogryn_damage                     = "Ogryn/Monstrosity Dmg",
    perfect_block_timing             = "Block Timing Window",
    ranged_attack_speed              = "Ranged Attack Speed",
    reload_speed                     = "Reload Speed",
    smite_attack_speed               = "Smite Attack Speed",
    smite_damage                     = "Smite Damage",
    sprint_movement_speed            = "Sprint Speed",
    stamina_regeneration_delay       = "Stamina Regen Delay",
    suppression_dealt                = "Suppression",
    toughness_bonus_flat             = "Toughness Bonus",
    toxin_power                      = "Toxin Power",
    warp_charge_amount               = "Warp Charge",
    weapon_special_max_activations   = "Weapon Special Charges",
    wield_speed                      = "Weapon Swap Speed",
    -- C-option: complete coverage of the remaining archetype-buff-only stats.
    -- Mechanic per buff_settings.stat_buff_types (add = fractions, default OK;
    -- val/max = flat via FLAT_ABS; mul = SPECIAL above).
    arc_grenade_extra_arcs           = "Arc Grenade Arcs",
    chain_lightning_damage           = "Chain Lightning Dmg",
    chain_lightning_max_angle        = "Chain Lightning Arc",
    chain_lightning_max_radius       = "Chain Lightning Range",
    coherency_stickiness_time_value  = "Coherency Stick Time",
    companion_damage_vs_melee        = "Companion Dmg (Melee)",
    companion_damage_vs_ranged       = "Companion Dmg (Ranged)",
    critical_strike_chance_to_damage_convert = "Crit→Dmg Convert",
    cryptic_chordclaw_damage         = "Chordclaw Dmg",
    damage_taken_from_toxin          = "Toxin Damage Taken",
    damage_vs_chaos_plague_ogryn     = "Dmg vs Chaos Plague Ogryn",
    damage_vs_electrocuted           = "Dmg vs Electrocuted",
    damage_vs_healthy                = "Dmg vs Healthy",
    damage_vs_horde                  = "Dmg vs Horde",
    damage_vs_medium_staggered       = "Dmg vs Med. Stagger",
    damage_vs_monsters               = "Dmg vs Monsters",
    damage_vs_nonthreat              = "Dmg vs Non-Threat",
    damage_vs_ogryn                  = "Dmg vs Ogryn",
    damage_vs_specials               = "Dmg vs Specialists",
    damage_vs_staggered              = "Dmg vs Staggered",
    damage_vs_suppressed             = "Dmg vs Suppressed",
    disgustingly_resilient_damage    = "Dmg vs Disgust.",
    force_staff_melee_damage         = "Staff Melee Dmg",
    force_staff_secondary_damage     = "Staff Secondary Dmg",
    force_staff_single_target_damage = "Staff Single-target Dmg",
    lunge_distance                   = "Lunge Distance",
    max_health_damage_taken_per_hit  = "Max HP Dmg/Hit",
    ogryn_grenade_box_cluster_amount = "Ogryn Grenade Box",
    ranged_damage_far                = "Ranged Dmg (Far)",
    ranged_damage_vs_captains        = "Ranged Dmg vs Captains",
    ranged_damage_vs_monsters        = "Ranged Dmg vs Monsters",
    ranged_damage_vs_ogryn           = "Ranged Dmg vs Ogryn",
    reload_decrease_movement_reduction = "Move Slow− (Reload)",
    reload_move_slow_reduction         = "Move Slow− (Reload)",
    resistant_damage                 = "Dmg vs Resistant",
    sprint_dodge_reduce_angle_threshold_rad = "Sprint Dodge Angle",
    syringe_duration                 = "Syringe Duration",
    toughness_regen_percent          = "Toughness Regen",
    vent_warp_charge_decrease_movement_reduction = "Move Slow− (Vent)",
    vent_move_slow_reduction           = "Move Slow− (Vent)",
    vent_warp_charge_speed           = "Vent Speed",
    warp_charge_amount_smite         = "Warp Charge (Smite)",
    warp_charge_block_cost           = "Warp Block Cost",
}

StatModel.LABELS = LABELS

function StatModel.label(stat_name)
    if not stat_name then return "" end
    local raw = LABELS[stat_name] or (tostring(stat_name):gsub("_", " "))
    -- Localize hook: plain English labels pass through unchanged (Localize returns
    -- the input for non-keys), but a matching loc key resolves to the game locale.
    -- The <unlocalized "...": string not found> sentinel the game emits for
    -- missing keys must NEVER reach the UI, so only accept clean results.
    if raw ~= "" and raw:sub(1, 4) ~= "LOC_" and Localize then
        local ok_loc, loc = pcall(Localize, raw)
        if ok_loc and loc and loc ~= "" and loc ~= raw
            and not loc:match("^<unlocalized") and not loc:find("<[Uu]nlocalized") then
            return loc
        end
    end
    return raw
end

-- Collapse raw keys that mean the same player-facing stat (see ALIASES).
function StatModel.normalize_stat(stat_name)
    if type(stat_name) ~= "string" then return stat_name end
    return ALIASES[stat_name] or stat_name
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════════════════════════════════════

function StatModel.extract_numeric(v)
    if type(v) == "number" then return v end
    if type(v) == "table" then
        local keys = { "value", "modifier", "amount", "multiplier" }
        for i = 1, #keys do
            if type(v[keys[i]]) == "number" then return v[keys[i]] end
        end
    end
    return nil
end

-- Classify a raw (stat_name, value) pair into a normalized player-facing
-- contribution. Returns nil for unknown/zero/non-numeric; otherwise a table:
--   { target = <display key>, bucket = "flat"|"pct"|"armor", value = <number> }
--
-- Bucketing & math are inferred from the stat name using Darktide conventions
-- so that stats not explicitly listed are still handled sensibly:
--   * SPECIAL keys have an explicit normalization formula (incl. DR).
--   * *_multiplier keys: base-1 multiplier -> (value-1)*100, unless they are
--     a known reduction (cost/damage-taken) -> (1-value)*100.
--   * *_modifier keys: additive fraction -> value*100.
--   * FLAT_ABS keys: kept as absolute numbers.
--   * everything else: treated as a percentage fraction (value*100).
function StatModel.classify(stat_name, val)
    if type(val) ~= "number" or val == 0 then return nil end
    if type(stat_name) ~= "string" then return nil end
    stat_name = ALIASES[stat_name] or stat_name
    local lower = string.lower(stat_name)

    -- True Grit family (per-hit HP cap talents): cap max HP damage per hit in
    -- ABSOLUTE HP (buff_settings.stat_buff_types marks *_per_hit styles as
    -- flat "value"). Uses the actual value from data (50) instead of a hardcode.
    if string.find(lower, "max_health_damage") then
        return { target = "max_health_damage_taken", bucket = "flat", value = val }
    end

    local sp = SPECIAL[stat_name]
    if sp then
        local value
        if sp.kind == "mod_dr" then
            value = -val * 100          -- negative fn => positive reduction
        elseif sp.kind == "mul_dr" then
            value = (1 - val) * 100      -- <1 => positive reduction
        elseif sp.kind == "mul_red" then
            value = (1 - val) * 100      -- <1 => cost reduction (negative)
        elseif sp.kind == "mod_add" then
            value = val * 100            -- additive fraction -> percent (target remapped)
        elseif sp.kind == "mod_pct" then
            value = val * 100            -- additive fraction -> percent (target remapped)
        else -- mul_ben
            value = (val - 1) * 100
        end
        return { target = sp.target, bucket = "pct", value = value }
    end

    if FLAT_ABS[stat_name] then
        return { target = stat_name, bucket = "flat", value = val }
    end

    if string.find(lower, "_multiplier", 1, true) then
        local is_reduction = false
        for i = 1, #COST_HINTS do
            if string.find(lower, COST_HINTS[i], 1, true) then is_reduction = true; break end
        end
        if not is_reduction then
            for i = 1, #DR_HINTS do
                if string.find(lower, DR_HINTS[i], 1, true) then is_reduction = true; break end
            end
        end
        if is_reduction then
            return { target = stat_name, bucket = "pct", value = (1 - val) * 100 }
        end
        return { target = stat_name, bucket = "pct", value = (val - 1) * 100 }
    end

    if string.find(lower, "_modifier", 1, true) then
        -- Darktide stores additive fractions (0.1 = +10%). But some talents
        -- (e.g. True Grit) emit an already-scaled percentage (50 == 50%).
        -- Treat values > 1 as already-percent to avoid 5000% blow-ups.
        if math.abs(val) > 1 then
            return { target = stat_name, bucket = "pct", value = val }
        end
        return { target = stat_name, bucket = "pct", value = val * 100 }
    end

    -- Fallback: most Darktide bonuses are fractions; scale to percent, unless
    -- the key clearly describes an absolute measurement (see FALLBACK_FLAT),
    -- in which case it stays a flat number.
    for i = 1, #FALLBACK_FLAT do
        if string.find(lower, FALLBACK_FLAT[i], 1, true) then
            return { target = stat_name, bucket = "flat", value = val }
        end
    end
    return { target = stat_name, bucket = "pct", value = val * 100 }
end

-- ═══════════════════════════════════════════════════════════════════════════
-- CATEGORIZATION
-- ═══════════════════════════════════════════════════════════════════════════

StatModel.CATEGORY_ORDER = { "offensive", "defensive", "utility" }

StatModel.CATEGORY_KEYWORDS = {
    defensive = { "damage_taken", "toughness", "health", "resistance", "reduction", "armor", "wounds", "hit_mass_modifier", "knockback", "stagger", "suppression_resistance", "corruption", "block", "toxic", "gas" },
    offensive = { "power", "crit", "elite", "unarmored", "rending", "weakspot", "bleed", "burn", "warp_damage", "carapace", "flak", "maniac", "specialist", "unyielding", "suppression_damage", "attack_speed", "melee_attack_speed", "ranged_fire_rate", "cleave", "max_hit_mass_attack", "melee_damage", "ranged_damage", "melee_damage_modifier", "ranged_damage_modifier", "melee_power", "ranged_power", "impact", "ogryn", "monstrosity", "companion", "damage_vs", "force_staff", "resistant", "resilient", "chordclaw", "chain_lightning_damage" },
    utility   = { "stamina", "perception", "coherency", "reload", "ammo", "cooldown", "cdr", "ultimate", "ability", "active", "dodge", "peril", "warp_charge", "warp", "grenade", "melee", "ranged", "speed", "movement_speed" },
}

-- Return the category ("defensive"|"offensive"|"utility") for a stat name.
function StatModel.category_for(stat_name)
    local lower = string.lower(stat_name or "")
    for _, cat in ipairs(StatModel.CATEGORY_ORDER) do
        local keywords = StatModel.CATEGORY_KEYWORDS[cat]
        if keywords then
            for i = 1, #keywords do
                if string.find(lower, keywords[i], 1, true) then
                    return cat
                end
            end
        end
    end
    return "utility"
end

local STAT_MERGE_MAP = {
    melee_attack_speed = "attack_speed",
    ranged_fire_rate_modifier = "attack_speed",
    -- critical_strike_* variants collapse into the same player-facing crit stats.
    critical_strike_chance = "crit_chance",
    critical_strike_damage = "crit_damage",
    melee_critical_strike_chance = "melee_crit_chance",
    melee_critical_strike_damage = "melee_crit_damage",
    ranged_critical_strike_chance = "ranged_crit_chance",
    ranged_critical_strike_damage = "ranged_crit_damage",
    -- Weakspot damage variants are the same stat regardless of weapon family.
    melee_weakspot_damage = "weakspot_damage",
    melee_weakspot_damage_modifier = "weakspot_damage",
    ranged_weakspot_damage = "weakspot_damage",
    ranged_weakspot_damage_modifier = "weakspot_damage",
    -- Staggered-target rending is just rending for the current target.
    rending_vs_staggered = "rending",
    -- power_level_* is the same flat damage bonus as power_modifier.
    power_level_modifier = "power_modifier",
    melee_power_level_modifier = "melee_power_modifier",
    ranged_power_level_modifier = "ranged_power_modifier",
}

StatModel.STAT_MERGE_MAP = STAT_MERGE_MAP

-- Flatten a computed stats result into category buckets.
-- `stats` shape: { flat_stats = {name={value=}}, percentage_stats = {...}, armor_type_bonuses = {...} }
function StatModel.categorize(stats)
    local all_stats = {}

    local function collect(src, stat_type)
        for name, entry in pairs(src or {}) do
            local value = entry.value or 0
            if value ~= 0 then
                local sources = {}
                if type(entry.sources) == "table" then
                    for _, s in ipairs(entry.sources) do
                        sources[#sources + 1] = s
                    end
                end
                all_stats[name] = { name = name, value = value, type = stat_type, sources = sources }
            end
        end
    end

    local function merge_sources(target, src)
        if type(src.sources) ~= "table" then return end
        target.sources = target.sources or {}
        for _, s in ipairs(src.sources) do
            local key = type(s) == "table" and (s.node_id or s.tid or s.name) or s
            local dup = false
            for _, t in ipairs(target.sources) do
                local k2 = type(t) == "table" and (t.node_id or t.tid or t.name) or t
                if k2 == key then dup = true; break end
            end
            if not dup then target.sources[#target.sources + 1] = s end
        end
    end

    collect(stats.flat_stats, "flat")
    collect(stats.percentage_stats, "percentage")
    collect(stats.armor_type_bonuses, "percentage")

    for source, target in pairs(STAT_MERGE_MAP) do
        if all_stats[source] and all_stats[target] then
            local src = all_stats[source]
            all_stats[target].value = all_stats[target].value + src.value
            all_stats[target].merged_notes = all_stats[target].merged_notes or {}
            table.insert(all_stats[target].merged_notes, { name = src.name, value = src.value })
            merge_sources(all_stats[target], src)
            all_stats[source] = nil
        elseif all_stats[source] and not all_stats[target] then
            all_stats[source].name = target
            all_stats[source].merged_notes = { { name = source, value = all_stats[source].value } }
            all_stats[target] = all_stats[source]
            all_stats[source] = nil
        end
    end

    local categories = { offensive = {}, defensive = {}, utility = {} }
    for _, stat in pairs(all_stats) do
        table.insert(categories[StatModel.category_for(stat.name)], stat)
    end

    return categories
end

-- ═══════════════════════════════════════════════════════════════════════════
-- FORMATTING
-- ═══════════════════════════════════════════════════════════════════════════

function StatModel.format_value(stat)
    local base
    if stat.type == "percentage" then
        base = string.format("+%.1f%%", stat.value)
    elseif stat.type == "flat" then
        local suffix = FLAT_UNITS[stat.name] and (" " .. FLAT_UNITS[stat.name]) or ""
        if stat.value >= 0 then
            base = string.format("+%.0f%s", stat.value, suffix)
        else
            base = string.format("%.0f%s", stat.value, suffix)
        end
    else
        base = tostring(stat.value)
    end

    if stat.merged_notes and #stat.merged_notes > 0 then
        local parts = {}
        for _, n in ipairs(stat.merged_notes) do
            table.insert(parts, string.format("%.0f%% %s", n.value, StatModel.label(n.name)))
        end
        base = base .. " (" .. table.concat(parts, ", ") .. ")"
    end

    return base
end

return StatModel
