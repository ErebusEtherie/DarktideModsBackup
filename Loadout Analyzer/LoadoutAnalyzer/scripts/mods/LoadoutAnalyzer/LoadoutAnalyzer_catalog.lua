local mod = get_mod("LoadoutAnalyzer")

-- BreedLoader loads every breed on any non-hub mission, so all of them can spawn here.
-- The window's Wave column fits four rows above Scenarios; move OPTIONS_TOP before adding more.
mod.catalog = {
    scenarios = {
        {
            id = "horde",
            spawns = {
                { breed = "chaos_poxwalker", count = 30 },
            },
        },
        {
            id = "executioners",
            spawns = {
                { breed = "renegade_executor", count = 5 },
                { breed = "chaos_ogryn_executor", count = 3 },
            },
        },
        {
            id = "ragers",
            spawns = {
                { breed = "renegade_berzerker", count = 5 },
                { breed = "cultist_berzerker", count = 5 },
            },
        },
        -- Its spawns come from the Custom Wave page: see mod.wave_scenario.
        { id = "custom", spawns = {}, opens_wave_menu = true },
    },
    default_time_limit = 60,
    time_limits = { step = 15, min = 15, max = 600 },
    wave_limits = { total = 100, per_enemy = 30 },
    -- One tab per group. An enemy's `name` is the fallback for Localize. `curio` is the Damage Resistance
    -- curio that covers the enemy (gadget_traits_common.lua), a key under curio_: "Bombers"
    -- are grenadiers and "Poxbursters" are the game's bombers. `boss` means on or off.
    -- Left out: the mutator-only variants of hounds, mutants and flamers, chaos_daemonhost_torment,
    -- and renegade_wizard, which is driven by its mission's boss script. chaos_mutator_daemonhost
    -- and chaos_mutator_ritualist crash commonly according to creature_spawner's blacklist.
    wave_groups = {
        {
            id = "horde",
            enemies = {
                { breed = "chaos_poxwalker", name = "Poxwalker" },
                { breed = "chaos_newly_infected", name = "Groaner" },
                { breed = "chaos_mutated_poxwalker", name = "Mutated Poxwalker" },
                { breed = "chaos_lesser_mutated_poxwalker", name = "Lesser Mutated Poxwalker" },
                { breed = "chaos_armored_infected", name = "Armored Infected" },
            },
        },
        {
            id = "infantry",
            enemies = {
                { breed = "cultist_melee", name = "Dreg Bruiser" },
                { breed = "cultist_assault", name = "Dreg Stalker" },
                { breed = "cultist_vanguard", name = "Dreg Vanguard" },
                { breed = "cultist_ritualist", name = "Dreg Ritualist" },
                { breed = "renegade_melee", name = "Scab Bruiser" },
                { breed = "renegade_assault", name = "Scab Stalker" },
                { breed = "renegade_rifleman", name = "Scab Shooter" },
                { breed = "renegade_vanguard", name = "Scab Vanguard" },
            },
        },
        {
            id = "melee_elites",
            enemies = {
                { breed = "renegade_executor", name = "Scab Mauler" },
                { breed = "renegade_berzerker", name = "Scab Rager" },
                { breed = "cultist_berzerker", name = "Dreg Rager" },
                { breed = "chaos_ogryn_executor", name = "Crusher" },
                { breed = "chaos_ogryn_bulwark", name = "Bulwark" },
            },
        },
        {
            id = "ranged_elites",
            enemies = {
                { breed = "cultist_gunner", name = "Dreg Gunner", curio = "gunners" },
                { breed = "renegade_gunner", name = "Scab Gunner", curio = "gunners" },
                { breed = "chaos_ogryn_gunner", name = "Reaper", curio = "gunners" },
                { breed = "cultist_shocktrooper", name = "Dreg Shotgunner" },
                { breed = "renegade_shocktrooper", name = "Scab Shotgunner" },
                { breed = "renegade_plasma_gunner", name = "Scab Plasma Gunner" },
                { breed = "renegade_radio_operator", name = "Scab Radio Operator" },
            },
        },
        {
            id = "specials",
            enemies = {
                { breed = "cultist_flamer", name = "Dreg Tox Flamer", curio = "flamers" },
                { breed = "renegade_flamer", name = "Scab Flamer", curio = "flamers" },
                { breed = "cultist_grenadier", name = "Dreg Tox Bomber", curio = "bombers" },
                { breed = "renegade_grenadier", name = "Scab Bomber", curio = "bombers" },
                { breed = "chaos_poxwalker_bomber", name = "Poxburster", curio = "poxbursters" },
                { breed = "renegade_sniper", name = "Scab Sniper", curio = "snipers" },
                { breed = "cultist_mutant", name = "Mutant", curio = "mutants" },
                { breed = "chaos_hound", name = "Pox Hound", curio = "pox_hounds" },
                { breed = "chaos_armored_hound", name = "Armored Pox Hound", curio = "pox_hounds" },
                { breed = "renegade_netgunner", name = "Scab Trapper" },
            },
        },
        {
            id = "bosses",
            enemies = {
                { breed = "chaos_plague_ogryn", name = "Plague Ogryn", boss = true },
                { breed = "chaos_beast_of_nurgle", name = "Beast of Nurgle", boss = true },
                { breed = "chaos_spawn", name = "Chaos Spawn", boss = true },
                { breed = "chaos_daemonhost", name = "Daemonhost", boss = true },
                { breed = "chaos_ogryn_houndmaster", name = "Houndmaster", boss = true },
                { breed = "renegade_captain", name = "Scab Captain", boss = true },
                { breed = "cultist_captain", name = "Dreg Captain", boss = true },
                { breed = "renegade_twin_captain", name = "Rodin Karnak", boss = true },
                { breed = "renegade_twin_captain_two", name = "Rinda Karnak", boss = true },
            },
        },
    },
    boosts = {
        { id = "none" },
        { id = "power", loc = "loc_pickup_syringe_pocketable_03", fallback = "Power Stimm", buff = "syringe_power_boost_buff" },
        { id = "speed", loc = "loc_pickup_syringe_pocketable_04", fallback = "Speed Stimm", buff = "syringe_speed_boost_buff" },
        { id = "ability", loc = "loc_pickup_syringe_pocketable_02", fallback = "Concentration Stimm", buff = "syringe_ability_boost_buff" },
    },
    -- The aura nodes of the talent trees (type = "aura" in the talent builder layouts). `buffs` is
    -- what a teammate with the talent gives you. Ammunition Deposit's effect comes from its owner's
    -- passive rather than coherency, so it's listed by hand. Recheck after a game update.
    coherency_groups = {
        {
            loc = "loc_class_veteran_name",
            fallback = "Veteran",
            auras = {
                { id = "veteran_movement_speed_coherency", loc = "loc_talent_veteran_movement_speed_coherency", fallback = "Close and Kill", buffs = { "veteran_movement_speed_coherency" } },
                { id = "veteran_increased_damage_coherency", loc = "loc_talent_veteran_damage_coherency", fallback = "Fire Team", buffs = { "veteran_damage_coherency" } },
                { id = "veteran_aura_gain_ammo_on_elite_kill_improved", loc = "loc_talent_veteran_elite_kills_grant_ammo_coop_improved", fallback = "Survivalist", buffs = { "veteran_aura_gain_ammo_on_elite_kill_improved" } },
            },
        },
        {
            loc = "loc_class_zealot_name",
            fallback = "Zealot",
            auras = {
                { id = "zealot_toughness_damage_reduction_coherency_improved", loc = "loc_talent_zealot_aura_efficiency", fallback = "Benediction", buffs = { "zealot_coherency_toughness_damage_resistance_improved" } },
                { id = "zealot_corruption_healing_coherency_improved", loc = "loc_talent_zealot_corruption_healing_coherency_improved", fallback = "Beacon of Purity", buffs = { "zealot_preacher_coherency_corruption_healing_improved" } },
                { id = "zealot_stamina_cost_multiplier_aura", loc = "loc_talent_zealot_stamina_cost_multiplier_aura", fallback = "Zealous", buffs = { "zealot_stamina_cost_multiplier_aura" } },
            },
        },
        {
            loc = "loc_class_psyker_name",
            fallback = "Psyker",
            auras = {
                { id = "psyker_aura_damage_vs_elites", loc = "loc_talent_psyker_base_3", fallback = "Kinetic Presence", buffs = { "psyker_aura_damage_vs_elites" } },
                { id = "psyker_cooldown_aura_improved", loc = "loc_talent_psyker_cooldown_aura_improved", fallback = "Seer's Presence", buffs = { "psyker_aura_ability_cooldown_improved" } },
                { id = "psyker_aura_crit_chance_aura", loc = "loc_ability_psyker_gunslinger_aura", fallback = "Prescience", buffs = { "psyker_aura_crit_chance_aura" } },
            },
        },
        {
            loc = "loc_class_ogryn_name",
            fallback = "Ogryn",
            auras = {
                { id = "ogryn_melee_damage_coherency_improved", loc = "loc_talent_damage_aura", fallback = "Bonebreaker's Aura", buffs = { "ogryn_melee_damage_coherency_improved" } },
                { id = "ogryn_damage_vs_suppressed_coherency", loc = "loc_talent_ogryn_damage_vs_suppressed", fallback = "Coward Culling", buffs = { "ogryn_aura_increased_damage_vs_suppressed" } },
                { id = "ogryn_toughness_regen_aura", loc = "loc_talent_ogryn_toughness_regen_aura", fallback = "Stay Close!", buffs = { "ogryn_toughness_regen_aura" } },
            },
        },
        {
            loc = "loc_class_adamant_name",
            fallback = "Arbites",
            auras = {
                { id = "adamant_companion_coherency", loc = "loc_talent_adamant_companion_coherency", fallback = "Part of the Squad", buffs = { "adamant_companion_aura" } },
                { id = "adamant_reload_speed_aura", loc = "loc_talent_adamant_wield_speed_aura", fallback = "Ruthless Efficiency", buffs = { "adamant_reload_speed_aura" } },
                { id = "adamant_damage_vs_staggered_aura", loc = "loc_talent_adamant_damage_vs_staggered_aura", fallback = "Breaking Dissent", buffs = { "adamant_damage_vs_staggered_aura" } },
            },
        },
        {
            loc = "loc_class_broker_name",
            fallback = "Hive Scum",
            auras = {
                { id = "broker_aura_gunslinger_improved", loc = "loc_talent_broker_aura_gunslinger_improved", fallback = "Gunslinger Improved", buffs = { "broker_aura_gunslinger_improved" } },
                { id = "broker_coherency_melee_damage", loc = "loc_talent_broker_aura_ruffian", fallback = "Ruffian", buffs = { "broker_coherency_melee_damage" } },
                { id = "broker_coherency_anarchist", loc = "loc_talent_broker_aura_anarchist", fallback = "Anarchist", buffs = { "broker_coherency_critical_chance" } },
            },
        },
        {
            loc = "loc_class_cryptic_name",
            fallback = "Skitarii",
            auras = {
                { id = "cryptic_coherency_regen_aura_improved", loc = "loc_talent_cryptic_coherency_regen_aura", fallback = "Resurgence", buffs = { "cryptic_coherency_regen_aura_improved" } },
                { id = "cryptic_ammo_aura", loc = "loc_talent_cryptic_ammo_aura", fallback = "Ammunition Deposit", buffs = { "cryptic_coherency_empty", "cryptic_ammo_aura_effect" } },
                { id = "cryptic_aura_weapon_improved", loc = "loc_talent_cryptic_aura_weapon_improved", fallback = "Foe-Render Creed", buffs = { "cryptic_aura_weapon_improved" } },
            },
        },
    },
    difficulties = {
        -- From DangerSettings. Auric has Damnation's enemy health: challenge sets health.
        { id = "uprising", loc = "loc_mission_board_danger_low", fallback = "Uprising", challenge = 2, resistance = 2 },
        { id = "malice", loc = "loc_mission_board_danger_medium", fallback = "Malice", challenge = 3, resistance = 3 },
        { id = "heresy", loc = "loc_mission_board_danger_high", fallback = "Heresy", challenge = 4, resistance = 4 },
        { id = "damnation", loc = "loc_mission_board_danger_highest", fallback = "Damnation", challenge = 5, resistance = 4 },
        { id = "auric", loc = "loc_group_finder_difficulty_auric", fallback = "Auric", challenge = 5, resistance = 5 },
        -- Challenge and resistance come from the rank: see mod.havoc_difficulty.
        { id = "havoc", opens_havoc_menu = true },
    },
    report_tabs = {
        { id = "summary" },
        { id = "ranged" },
        { id = "melee" },
        { id = "other" },
        { id = "defense" },
        { id = "breakdown" },
        { id = "setup" },
    },
    -- `chances` names the entry in HavocMutatorLocalSettings that says which breeds can have it.
    havoc_modifiers = {
        { id = "rotten_armor", name = "Rotten Armor", loc = "loc_havoc_rotten_armor_name",
            buff = "mutator_rotten_armor", chances = "mutator_havoc_rotten_armor" },
        { id = "tough_skin", name = "Toughened Skin", loc = "loc_havoc_tougher_skin_name",
            buff = "havoc_toughened_skin", chances = "mutator_havoc_tougher_skin" },
        { id = "bolstering", name = "Bolstering", loc = "loc_havoc_bolstering_enemies_name",
            buff = "havoc_bolstering", chances = "bolstering_minions_01", max_stacks = 5 },
        { id = "corrupted", name = "Corrupted Enemies", loc = "loc_havoc_enemies_corrupted_name",
            buff = "havoc_corrupted_enemies", chances = "mutator_havoc_enemies_corrupted" },
        { id = "cranial", name = "Cranial Corruption", loc = "loc_havoc_enemies_parasite_headshot_name",
            buff = "headshot_parasite_enemies", chances = "mutator_havoc_enemies_parasite_headshot" },
        { id = "enraged", name = "Enraged", loc = "loc_havoc_mutator_enraged_name",
            buff = "havoc_enraged_enemies_trigger", chances = "mutator_havoc_enraged" },
        { id = "garden", name = "Encroaching Garden", loc = "loc_havoc_encroaching_garden_name",
            buff = "havoc_encroaching_garden", chances = "mutator_encroaching_garden" },
        { id = "armored_infected", name = "Armored Infected", loc = "loc_havoc_armored_infected_name",
            replace = { chaos_poxwalker = "chaos_armored_infected" } },
    },
}

-- The game's own translation, or `fallback` if it has no such string.
function mod.game_text(loc_key, fallback)
    local ok, text = pcall(Localize, loc_key)
    if ok and type(text) == "string" and text ~= "" and not text:find("^<") then return text end
    return fallback
end

-- Fills in each entry's `name` in the player's language. Localize may not work this early in
-- loading, so the window runs this again when it opens.
function mod.catalog_localize()
    local catalog = mod.catalog
    local function own(list, prefix)
        for _, entry in ipairs(list) do entry.name = mod:localize(prefix .. entry.id) end
    end
    own(catalog.scenarios, "scenario_")
    own(catalog.wave_groups, "wave_group_")
    own(catalog.report_tabs, "report_tab_")
    for _, boost in ipairs(catalog.boosts) do
        boost.name = boost.loc and (mod.game_text(boost.loc, boost.fallback) .. " (15s)") or mod:localize("boost_" .. boost.id)
    end
    for _, difficulty in ipairs(catalog.difficulties) do
        difficulty.name = difficulty.loc and mod.game_text(difficulty.loc, difficulty.fallback) or mod:localize("difficulty_" .. difficulty.id)
    end
    for _, group in ipairs(catalog.coherency_groups) do
        group.name = mod.game_text(group.loc, group.fallback)
        for _, aura in ipairs(group.auras) do aura.name = mod.game_text(aura.loc, aura.fallback) end
    end
end

mod.catalog_localize()

local function by_id(list, id)
    for i = 1, #list do
        if list[i].id == id then return list[i] end
    end
end

function mod.catalog_entry(kind, id)
    return by_id(mod.catalog[kind], id)
end
