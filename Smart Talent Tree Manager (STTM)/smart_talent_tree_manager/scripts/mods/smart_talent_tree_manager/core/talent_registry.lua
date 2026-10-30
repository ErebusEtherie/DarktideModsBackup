-- talent_registry.lua
--
-- Authoritative per-talent metadata for STTM. This is the "problematic talents"
-- registry the synergy engine consults:
--   * type        — drives reliable ability / aura / keystone detection (no longer
--                   dependent on English description keywords, which break on a
--                   localized / RU client).
--   * conditional — marks talents whose main bonus only applies when a trigger is
--                   met (low health, coherency, stacks, a marked target, ADS...).
--                   Used to flag predictive maths as "(conditional)".
--   * stacks      — max_stacks of the associated stacking buff; surfaced as a
--                   safety override (BUFF_STACK_OVERRIDES) so the potential view
--                   caps correctly even if the live BuffTemplate is mis-parsed.
--   * note        — human-readable description of hidden / non-obvious mechanics,
--                   shown in the synergy panel so the player understands what the
--                   talent actually does.
--   * buff        — buff_template_name this talent drives (for override lookups).
--
-- Data is sourced from the game's BuffTemplate schema + the talent ID tables
-- (all classes) supplied for this rewrite. Numbers are intentionally NOT
-- hard-coded here: the generic buff resolution in get_current_stats already
-- extracts real values from BuffTemplates; this registry only corrects /
-- annotates where that generic path is insufficient.
--
-- Pure data module: no engine globals, safe to load in a bare interpreter.

local TalentRegistry = {}

-- ── Per-talent metadata ──────────────────────────────────────────────────────
TalentRegistry.TALENTS = {
    -- ═══ VETERAN ═══
    veteran_frag_grenade                = { type = "blitz" },
    veteran_smoke_grenade               = { type = "blitz" },
    veteran_krak_grenade                = { type = "blitz" },
    veteran_combat_ability_stance       = { type = "ability" },
    veteran_combat_ability_shout        = { type = "ability" },
    veteran_combat_ability_stealth      = { type = "ability" },
    veteran_aura_scavenger              = { type = "aura" },
    veteran_aura_damage_resistance      = { type = "aura" },
    veteran_aura_movement_speed         = { type = "aura" },
    veteran_keystone_marksman           = { type = "keystone", conditional = true,  note = "Marksman's Focus: stacking precision buff built while Aiming Down Sights." },
    veteran_keystone_focus_target       = { type = "keystone", conditional = true,  note = "Focus Target!: damage amp requires the marked target to be engaged." },
    veteran_keystone_weapon_specialist  = { type = "keystone", conditional = true,  note = "Weapon Specialist: bonus depends on the currently equipped weapon class." },
    veteran_passive_tactical_reload     = { type = "passive" },
    veteran_passive_always_prepared      = { type = "passive" },
    veteran_passive_iron_will           = { type = "passive" },
    veteran_survivalist_cooldown_tracker = { type = "hidden", note = "Hidden: 0.25s internal cooldown gates ammo return to nearby allies." },
    veteran_stealth_suppression_immune  = { type = "hidden", conditional = true, note = "Hidden: 3s suppression immunity when leaving Stealth." },
    -- Patch 1.13 additions
    veteran_base_ranged_damage          = { type = "passive", note = "Guardsman (iconic): +25% ranged damage." },
    veteran_survivalist_passive         = { type = "passive", conditional = true, note = "Practiced Efficiency (iconic): elite/specialist kills restore ammo on a short cooldown." },

    -- ═══ ZEALOT ═══
    zealot_flash_grenade                = { type = "blitz" },
    zealot_throwing_knives              = { type = "blitz" },
    zealot_fire_grenade                 = { type = "blitz" },
    zealot_combat_ability_charge        = { type = "ability" },
    zealot_combat_ability_relic         = { type = "ability" },
    zealot_combat_ability_stealth       = { type = "ability" },
    zealot_aura_toughness_damage_reduction = { type = "aura" },
    zealot_aura_corruption_resistance   = { type = "aura" },
    zealot_aura_damage_increase         = { type = "aura" },
    zealot_keystone_martyrdom           = { type = "keystone", conditional = true, note = "Martyrdom: stacks built from missing health; bonuses scale with damage taken." },
    zealot_keystone_piety               = { type = "keystone", conditional = true, note = "Blazing Piety: crit chance built from kills; decays if you stop killing." },
    zealot_keystone_momentum            = { type = "keystone", conditional = true, note = "Inexorable Judgment: speed stacks built while sprinting/sliding; decay slowed on slide." },
    zealot_passive_until_death          = { type = "passive", conditional = true, note = "Until Death: death immunity triggers only on a lethal hit." },
    zealot_passive_holy_fortitude       = { type = "passive" },
    zealot_passive_thy_wrath            = { type = "passive" },
    zealot_passive_until_death_pre_prevent = { type = "hidden", note = "Hidden: intercepts overkill damage before death immunity engages." },
    zealot_momentum_decay_handler       = { type = "hidden", conditional = true, note = "Hidden: slows Momentum stack decay while sliding." },
    -- Patch 1.13 additions
    zealot_melee_kills_restore_toughness_to_target = { type = "passive", conditional = true, note = "Got Your Back: melee kill of an enemy targeting an ally restores Toughness to that ally." },
    zealot_weapon_special_damage        = { type = "passive", conditional = true, note = "Holy Tools: bonus damage on the next melee attack after activating your Weapon Special." },
    zealot_reduced_damage_from_ranged   = { type = "passive", note = "Wait in Line: reduced damage taken from ranged attacks." },
    zealot_dmg_vs_burning_electrocuted  = { type = "passive", note = "Purifying Hatred: bonus damage vs Burning or Electrocuted enemies." },
    zealot_resist_death_heal            = { type = "passive", conditional = true, note = "Holy Revenant (Until Death): knockback on trigger; damage during Unkillable heals up to 25% max health." },
    zealot_resist_death_ability         = { type = "passive", conditional = true, note = "Zealous Pilgrim (Until Death): using your ability grants Unkillable." },
    zealot_resist_death_fire            = { type = "passive", conditional = true, note = "Fire and Fury (Until Death): while Unkillable, attacks apply Burn stacks." },
    zealot_resist_death_golden_toughness = { type = "passive", conditional = true, note = "Risen (Until Death): while Unkillable, gain stacking Max Toughness each second." },

    -- ═══ PSYKER ═══
    psyker_brain_burst                 = { type = "blitz" },
    psyker_chain_lightning             = { type = "blitz" },
    psyker_throwing_shards             = { type = "blitz" },
    psyker_combat_ability_shout        = { type = "ability" },
    psyker_combat_ability_force_field  = { type = "ability", conditional = true, note = "Telekinetic Shield: channelled dome that blocks ranged attacks while held." },
    psyker_combat_ability_stance       = { type = "ability", conditional = true, note = "Scrier's Gaze: damage/weakspot/crit amp active while the gaze is up; ends at 100% peril." },
    psyker_aura_cooldown_reduction     = { type = "aura" },
    psyker_aura_damage_vs_elites       = { type = "aura" },
    psyker_aura_movement_speed         = { type = "aura" },
    psyker_keystone_warp_charges       = { type = "keystone", conditional = true, note = "Warp Siphon: ability cooldown relief built from kills." },
    psyker_keystone_empowered_blitz    = { type = "keystone", conditional = true, note = "Empowered Psionics: free Blitz casts while peril is managed." },
    psyker_keystone_crit_buffs         = { type = "keystone", conditional = true, note = "Disrupt Destiny: crit amp requires a marked target." },
    psyker_passive_quietude            = { type = "passive", conditional = true, note = "Quietude: toughness regen while manually venting peril." },
    psyker_passive_mettle              = { type = "passive", conditional = true, note = "Mettle: crits restore toughness and grant speed." },
    psyker_passive_inner_peace         = { type = "passive" },
    psyker_gaze_peril_overflow_buffer  = { type = "hidden", conditional = true, note = "Hidden: safety window to vent peril at 100% during Scrier's Gaze." },
    psyker_empowered_blitz_free_cost   = { type = "hidden", note = "Hidden: nulls warp-cost generation for Blitz casts." },
    -- Patch 1.13 additions
    psyker_increased_warp_damage        = { type = "passive", note = "Focused Warp: bonus Warp damage." },
    psyker_weapon_attacks_peril_equilibrium = { type = "passive", conditional = true, note = "Peril Equilibrium: non-Warp melee/ranged hits generate Peril up to 75%." },
    psyker_increased_blitz_damage       = { type = "passive", note = "Psykinetic Grip: bonus damage for Brain Rupture, Smite and Assail." },

    -- ═══ OGRYN ═══
    ogryn_grenade_box                  = { type = "blitz" },
    ogryn_grenade_cluster              = { type = "blitz" },
    ogryn_rock                         = { type = "blitz" },
    ogryn_combat_ability_charge        = { type = "ability" },
    ogryn_combat_ability_taunt         = { type = "ability" },
    ogryn_combat_ability_ranged        = { type = "ability" },
    ogryn_aura_damage_heavy_attacks    = { type = "aura" },
    ogryn_aura_damage_resistance       = { type = "aura" },
    ogryn_aura_movement_speed          = { type = "aura" },
    ogryn_keystone_heavy_attacks       = { type = "keystone", conditional = true, note = "Heavy Hitter: damage amp on heavy attacks." },
    ogryn_keystone_tank                = { type = "keystone", conditional = true, note = "Feel No Pain: toughness-based damage reduction that scales with toughness stacks." },
    ogryn_keystone_burst               = { type = "keystone", conditional = true, note = "Burst Limiter: chance to not consume ammo on fire." },
    ogryn_passive_furious_impact       = { type = "passive" },
    ogryn_passive_delight_in_destruction = { type = "passive" },
    ogryn_passive_hardcase             = { type = "passive" },
    ogryn_tank_clotting_factor         = { type = "hidden", conditional = true, note = "Hidden: healing multiplier scales with Feel No Pain toughness stacks." },
    ogryn_stagger_aoe_listener         = { type = "hidden", note = "Hidden: Furious Impact radiates micro-suppression around a staggered target." },
    -- Patch 1.13 additions
    ogryn_free_reload_after_ability     = { type = "passive", conditional = true, note = "Found Some More: replenish ammo periodically and gain a free reload after your Combat Ability." },

    -- ═══ ADAMANT (ARBITRATOR) ═══
    adamant_whistle                    = { type = "blitz" },
    adamant_grenade                    = { type = "blitz" },
    adamant_shock_mine                 = { type = "blitz" },
    adamant_area_buff_drone            = { type = "blitz" },
    adamant_shout                      = { type = "ability" },
    adamant_charge                     = { type = "ability" },
    adamant_stance                     = { type = "ability" },
    adamant_wield_speed_aura           = { type = "aura" },
    adamant_reload_speed_aura          = { type = "aura" },
    adamant_damage_vs_staggered_aura   = { type = "aura" },
    adamant_companion_aura             = { type = "aura" },
    adamant_terminus_warrant           = { type = "keystone", conditional = true, note = "Terminus Warrant: stack gauge built by hits. +20% Toughness DR is a FLAT bonus while wielding MELEE (not per-stack).", format_flat_stats = { toughness_damage_reduction = true } },
    adamant_forceful                   = { type = "keystone", conditional = true, note = "Forceful: up to 10 stacks (gained on hits received/blocks, lost on damage taken); each stack +2.5% Damage-Taken reduction (max 25%) plus impact. At full stacks unlocks block/stun bonuses." },
    adamant_exterminator               = { type = "keystone", conditional = true, note = "Exterminator: marks the target enemy; stacking +damage (self and companion) climbs with the marks on it." },
    adamant_execution_order            = { type = "keystone", conditional = true, note = "Execution Order: tagged enemy takes +damage while marked; crit/rending/cooldown-reduction benefits scale with it." },
    adamant_stance_dance               = { type = "keystone", conditional = true, note = "Stance Dance: alternates melee/ranged stance bonuses; the off-stance bonuses are shared with teammates (power/toughness share)." },

    -- ═══ BROKER (HIVE SCUM) ═══
    -- NOTE: real game IDs use the "broker_" prefix (talent_settings_broker.lua);
    -- there is no "hivescum_" prefix anywhere in the game data.
    broker_blitz_flash_grenade         = { type = "blitz" },
    broker_blitz_flash_grenade_improved = { type = "blitz" },
    broker_blitz_tox_grenade           = { type = "blitz", note = "Toxin grenade: applies the Hive Scum toxin debuff." },
    broker_blitz_missile_launcher      = { type = "blitz" },
    broker_ability_focus               = { type = "ability", conditional = true, note = "Focus: precision combat ability buff." },
    broker_ability_focus_improved      = { type = "ability", conditional = true, note = "Focus (improved): upgraded precision combat ability." },
    broker_ability_punk_rage           = { type = "ability", conditional = true, note = "Punk Rage: melee frenzy combat ability." },
    broker_ability_stimm_field         = { type = "ability", conditional = true, note = "Stimm Field: combat stimm area ability." },
    broker_aura_gunslinger             = { type = "aura" },
    broker_aura_gunslinger_improved    = { type = "aura" },
    broker_coherency_melee_damage      = { type = "aura" },
    broker_coherency_anarchist         = { type = "aura" },
    broker_keystone_vultures_mark_on_kill = { type = "keystone", conditional = true, note = "Vulture's Mark: marks an enemy on kill; bonuses build while a mark is active." },
    broker_keystone_chemical_dependency = { type = "keystone", conditional = true, note = "Chemical Dependency: toxin/chem-oriented keystone; bonuses scale with toxin stacks." },
    broker_keystone_adrenaline_junkie  = { type = "keystone", conditional = true, note = "Adrenaline Junkie: combat stimm stacks grant melee attack speed and damage." },
    broker_syringe                     = { type = "hidden", note = "Hidden: Hive Scum syringe/self-injection mechanic." },
    broker_stimm_activation_talent     = { type = "hidden", note = "Hidden: assembles the custom buff from the chosen Stimm Lab upgrades." },
    broker_stimm_description_talent    = { type = "hidden", note = "Hidden: Stimm Lab description/aggregation node." },

    -- ═══ CRYPTIC (SKITARII) ═══
    -- NOTE: real game IDs use the "cryptic_" prefix (talent_settings_cryptic.lua);
    -- there is no "skitarii_" prefix anywhere in the game data.
    cryptic_grenade_ability_arc_grenade = { type = "blitz" },
    cryptic_grenade_ability_force_field = { type = "blitz" },
    cryptic_servo_skull_order          = { type = "blitz" },
    cryptic_flamethrower               = { type = "blitz" },
    cryptic_discharge                  = { type = "ability", conditional = true, note = "Voltaic Emitter: electrifying ability whose subnodes scale with Capacitance charges." },
    cryptic_precision_stance           = { type = "ability", conditional = true, note = "Advanced Combat Doctrines: precision stance (bakes in 25% reload speed after use)." },
    cryptic_chordclaw                  = { type = "ability", conditional = true, note = "Chordclaw: melee ability; Axial Slash damage/impact scale down over multiple targets." },
    cryptic_coherency_regen_aura       = { type = "aura" },
    cryptic_aura_weapon_improved       = { type = "aura" },
    cryptic_ammo_aura                  = { type = "aura" },
    cryptic_overload_keystone          = { type = "keystone", conditional = true, note = "Overload: buildup keystone that detonates; subnodes scale with Capacitance." },
    cryptic_redline                    = { type = "keystone", conditional = true, note = "Redline: stacking strength/rending keystone." },
    cryptic_dissector                  = { type = "keystone", conditional = true, note = "Dissector: stacking damage keystone." },
    cryptic_servo_skull_improved_tagging = { type = "hidden", note = "Hidden: improved servo-skull tagging behaviour." },
}

-- ── Stacking-buff safety overrides ────────────────────────────────────────────
-- Force the potential view to cap a known stacking buff at its REAL max_stacks,
-- in case the live BuffTemplate max_stacks is misread by the generic parser.
-- (stack_offset "matryoshka" buffs like Adamant Forceful are the prime example.)
TalentRegistry.BUFF_STACK_OVERRIDES = {
    adamant_forceful_stacks = 10,
}

-- ── Hidden mechanics worth surfacing even without a simple numeric stat ───────
TalentRegistry.HIDDEN = {
    zealot_passive_until_death_pre_prevent = true,
    zealot_momentum_decay_handler = true,
    psyker_gaze_peril_overflow_buffer = true,
    psyker_empowered_blitz_free_cost = true,
    ogryn_tank_clotting_factor = true,
    ogryn_stagger_aoe_listener = true,
    veteran_survivalist_cooldown_tracker = true,
    veteran_stealth_suppression_immune = true,
    broker_syringe = true,
    broker_stimm_activation_talent = true,
    broker_stimm_description_talent = true,
    cryptic_servo_skull_improved_tagging = true,
}

-- ── Combat events / conditions (reference for conditional detection) ──────────
TalentRegistry.PROC_EVENTS = {
    "on_hit", "on_kill", "on_minion_kill", "on_crit", "on_weakspot_hit",
    "on_stagger", "on_block", "on_push", "on_dodge", "on_suppressed",
}
TalentRegistry.CONDITIONS = {
    "is_backstab", "is_alternative_fire", "is_elite", "is_special",
    "is_monster", "is_horde", "is_wielding_melee", "is_wielding_ranged",
}

-- ── Accessors (nil-safe) ─────────────────────────────────────────────────────
function TalentRegistry.get(tid)
    if not tid then return nil end
    return TalentRegistry.TALENTS[tid]
end

-- Runtime max_stacks pulled from the game's own TalentSettings (the same source
-- uptime's unique_max_stacks uses), so stacking buffs are capped at their TRUE
-- max even when the live BuffTemplate parse differs. Mirrors uptime's mapping.
local _runtime_overrides = nil
local function _ensure_runtime_overrides()
    if _runtime_overrides ~= nil then return _runtime_overrides end
    _runtime_overrides = {}
    local ok, TS = pcall(require, "scripts/settings/talent/talent_settings")
    if ok and type(TS) == "table" then
        local function get(path)
            local t = TS
            for seg in string.gmatch(path, "[^.]+") do
                if type(t) ~= "table" then return nil end
                t = t[seg]
            end
            return type(t) == "number" and t or nil
        end
        _runtime_overrides.ogryn_reduce_damage_taken_per_bleed = get("ogryn_2.defensive_1.max_stacks")
        _runtime_overrides.psyker_overcharge_stance = get("psyker.overcharge_stance.max_stacks")
        _runtime_overrides.psyker_nearby_soulblaze_reduced_damage = get("psyker.nearby_soublaze_defense.max_stacks")
        _runtime_overrides.zealot_martyrdom_base = get("zealot_2.passive_1.martyrdom_max_stacks")
        _runtime_overrides.zealot_offensive_vs_many = get("zealot.zealot_offensive_vs_many.max_stack")
        _runtime_overrides.zealot_toughness_regen_in_melee = 6
        _runtime_overrides.veteran_improved_tag = get("veteran.veteran_tag.max_stacks")
    end
    return _runtime_overrides
end

function TalentRegistry.stack_override(buff_name)
    if not buff_name then return nil end
    local v = TalentRegistry.BUFF_STACK_OVERRIDES[buff_name]
    if type(v) == "number" then return v end
    return _ensure_runtime_overrides()[buff_name]
end

function TalentRegistry.is_hidden(tid)
    if not tid then return false end
    return not not TalentRegistry.HIDDEN[tid]
end

function TalentRegistry.hidden_note(tid)
    local t = TalentRegistry.get(tid)
    if t and t.note then return t.note end
    if TalentRegistry.is_hidden(tid) then
        return "Hidden mechanic — see talent description for exact behaviour."
    end
    return nil
end

return TalentRegistry
