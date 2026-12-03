-- FILE: target_priority.lua
-- Enemy scanning/priority scoring (breed, Daemonhost, Desperado, Psyker-mark),
-- the reticle-on-enemy raycast check, and the aim-priority orchestrator that
-- ties them to the ballistics system to actually move the camera. Split out
-- of gambits.lua -- same reasoning/mechanism as
-- melee_defense.lua and ballistics.lua (each io_dofile'd file is its own Lua
-- chunk with its own independent 200-local budget).
local mod = get_mod("darktide-lua-gambits")

-- Game-source requires moved outright -- only this module used them.
local HitZone = require("scripts/utilities/attack/hit_zone")
local Breed = require("scripts/utilities/breed")
local Recoil = require("scripts/utilities/recoil")
local Sway = require("scripts/utilities/sway")
local PlayerUnitStatus = require("scripts/utilities/attack/player_unit_status")

-- Duplicated (not moved) -- gambits.lua still needs its own copy for
-- fixed_update's own weapon-template lookups.
local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

-- Engine aliases moved outright (only used in this module).
local math_abs = math.abs
local Vector3_normalize = Vector3.normalize
local Vector3_dot = Vector3.dot
local Unit_node = Unit.node
local Unit_world_position = Unit.world_position
local Actor_unit = Actor.unit
local PhysicsWorld_raycast = PhysicsWorld.raycast
local World_physics_world = World.physics_world
local Application_main_world = Application.main_world
local table_sort = table.sort

-- Engine aliases duplicated -- still needed elsewhere in gambits.lua too.
local math_rad = math.rad
local math_cos = math.cos
local math_atan2 = math.atan2
local math_asin = math.asin
local ScriptUnit_has_extension = ScriptUnit.has_extension
local ScriptUnit_extension = ScriptUnit.extension
local Quaternion_forward = Quaternion.forward
local pairs = pairs
local next = next

local M = {}

-- Filled in by M.set_deps(), called once from gambits.lua right after
-- io_dofile loads this module. `Ballistics` is the whole module object
-- (not individual functions) since auto_aim_priority_targets and
-- is_reticle_on_enemy already call Ballistics.foo(...) directly -- those
-- call sites don't need touching, they just need Ballistics itself to
-- resolve once this is set. Forward-declared so every function below
-- closes over the same upvalue cell.
local cached_settings
local aim_target_state
local input_state
local _unit_breed_name
local Ballistics
-- force_smooth_override itself is a plain boolean in gambits.lua (set true
-- once, on a teammate's death, never reset) -- not a table, so injecting its
-- VALUE once via set_deps would freeze it at whatever it was at load time
-- (always false, since no one has died yet). A getter closure stays live
-- since it reads the real upvalue in gambits.lua on every call instead.
local get_force_smooth_override

M.set_deps = function(deps)
    cached_settings = deps.cached_settings
    aim_target_state = deps.aim_target_state
    input_state = deps.input_state
    _unit_breed_name = deps._unit_breed_name
    Ballistics = deps.Ballistics
    get_force_smooth_override = deps.get_force_smooth_override
end

local POXBURSTER_BREEDS = {
    chaos_poxwalker_bomber = true,
}

local DAEMONHOST_BREEDS = {
    chaos_daemonhost = true,
    chaos_mutator_daemonhost = true,
}

-- Per-breed ordered aim zone list. Each zone is tried front-to-back; the first
-- one with a clear line-of-sight wins. "actor" zones use Actor.world_bounds()
-- to get the actual collision-shape center (not the actor origin/attachment);
-- "node" zones use Unit.world_position() on the named skeleton node.
local BREED_AIM_ZONES = {
    chaos_beast_of_nurgle = {
        { type = "actor", name = "c_weakspot",      top_bias = 0.5 }, -- blob on back (1.0x ranged mult)
        { type = "actor", name = "c_tonguespline03"               }, -- mid-tongue (visible when BoN faces player)
        { type = "node",  name = "j_head" },
    },
    renegade_executor = {
        { type = "node", name = "j_spine1" }, -- Mauler : vise le torse (casque résistant)
    },
    renegade_plasma_gunner = {
        { type = "node", name = "j_spine1" }, -- Plasma Gunner : torse exposé
    },
    -- Confirmed real weakspots from the game's own hit_zone_weakspot_types
    -- data: both give the SAME full finesse/crit boost as a headshot.
    -- (Explicitly NOT adding the Vanguard/Bulwark shield zone -- checked its
    -- actual damage modifier and it returns 0, meaning it's not a vulnerability
    -- at all, likely a defensive surface. Aiming there would be worse, not
    -- better, despite technically being tagged with a "weakspot" hit zone.)
    renegade_flamer = {
        { type = "actor", name = "c_renegadeflamethrowertanks" }, -- explosive backpack tank -- one-shots them
        { type = "node",  name = "j_head" },
    },
    cultist_flamer = {
        { type = "actor", name = "c_renegadeflamethrowertanks" }, -- same tank asset, shared between factions
        { type = "node",  name = "j_head" },
    },
    chaos_ogryn_houndmaster = {
        { type = "actor", name = "c_canister" }, -- confirmed real weakspot (full finesse boost, same as headshot)
        { type = "node",  name = "j_head" },
    },
}
-- Real joint names confirmed from the game's own per-breed
-- hit_zone_ragdoll_actors tables (e.g. scripts/settings/breed/breeds/
-- renegade/renegade_executor_breed.lua). Each entry lists the most specific
-- joint for that zone first, falling back to nearby joints/head if a
-- particular enemy's skeleton doesn't have it.
local BODY_PART_ZONES = {
    head            = { { type = "node", name = "j_head" }, { type = "node", name = "j_neck" } },
    neck            = { { type = "node", name = "j_neck" }, { type = "node", name = "j_head" } },
    torso           = { { type = "node", name = "j_spine1" }, { type = "node", name = "j_spine" }, { type = "node", name = "j_head" } },
    groin           = { { type = "node", name = "j_hips" }, { type = "node", name = "j_spine" } },
    upper_left_arm  = { { type = "node", name = "j_leftarm" }, { type = "node", name = "j_leftshoulder" }, { type = "node", name = "j_head" } },
    lower_left_arm  = { { type = "node", name = "j_leftforearm" }, { type = "node", name = "j_lefthand" }, { type = "node", name = "j_head" } },
    upper_right_arm = { { type = "node", name = "j_rightarm" }, { type = "node", name = "j_rightshoulder" }, { type = "node", name = "j_head" } },
    lower_right_arm = { { type = "node", name = "j_rightforearm" }, { type = "node", name = "j_righthand" }, { type = "node", name = "j_head" } },
    upper_left_leg  = { { type = "node", name = "j_leftupleg" }, { type = "node", name = "j_leftleg" }, { type = "node", name = "j_head" } },
    lower_left_leg  = { { type = "node", name = "j_leftleg" }, { type = "node", name = "j_leftfoot" }, { type = "node", name = "j_head" } },
    upper_right_leg = { { type = "node", name = "j_rightupleg" }, { type = "node", name = "j_rightleg" }, { type = "node", name = "j_head" } },
    lower_right_leg = { { type = "node", name = "j_rightleg" }, { type = "node", name = "j_rightfoot" }, { type = "node", name = "j_head" } },
}
local DEFAULT_AIM_ZONES = BODY_PART_ZONES.head

local _weakspot_scan_done_breeds = {}

local function debug_scan_weakspots(unit, breed_name)
    if not breed_name or _weakspot_scan_done_breeds[breed_name] then return end
    _weakspot_scan_done_breeds[breed_name] = true

    local ok_n, num_actors = pcall(Unit.num_actors, unit)
    if not ok_n or type(num_actors) ~= "number" then
        mod:echo(string.format(
            "[weakspot_scan] breed=%s: Unit.num_actors unavailable (%s) -- generic scan not possible on this build",
            tostring(breed_name), tostring(num_actors)
        ))
        return
    end

    local found_weakspot = false
    for i = 1, num_actors do
        local ok_a, actor = pcall(Unit.actor, unit, i)
        if ok_a and actor then
            local ok_z, zone_name = pcall(HitZone.get_name, unit, actor)
            if ok_z and zone_name then
                mod:echo(string.format("[weakspot_scan] breed=%s actor_idx=%d zone=%s", breed_name, i, tostring(zone_name)))
                if zone_name == HitZone.hit_zone_names.weakspot then
                    found_weakspot = true
                end
            end
        end
    end
    mod:echo(string.format(
        "[weakspot_scan] breed=%s: scanned %d actors, weakspot found=%s",
        breed_name, num_actors, tostring(found_weakspot)
    ))
end

local function dump_table_shallow(prefix, tbl)
    local ok = pcall(function()
        for k, v in pairs(tbl) do
            if type(v) == "table" then
                mod:echo(string.format("[attack_scan] %s.%s = <table>", prefix, tostring(k)))
                for k2, v2 in pairs(v) do
                    mod:echo(string.format("[attack_scan] %s.%s.%s = %s", prefix, tostring(k), tostring(k2), tostring(v2)))
                end
            else
                mod:echo(string.format("[attack_scan] %s.%s = %s", prefix, tostring(k), tostring(v)))
            end
        end
    end)
    if not ok then
        mod:echo(string.format("[attack_scan] could not enumerate %s (not a plain table on this build)", prefix))
    end
end

local _last_logged_attack_start_t = -1

local function debug_scan_current_attack(unit)
    local unit_data_ext = ScriptUnit_has_extension(unit, "unit_data_system")
    local wac = unit_data_ext and unit_data_ext:read_component("weapon_action")
    if not wac then return end

    local start_t = wac.start_t
    if not start_t or start_t == _last_logged_attack_start_t then return end
    _last_logged_attack_start_t = start_t

    mod:echo(string.format("[attack_scan] --- new action, start_t=%s ---", tostring(start_t)))
    dump_table_shallow("weapon_action", wac)

    local ok_wt, weapon_template = pcall(WeaponTemplate.current_weapon_template, wac)
    if not ok_wt or not weapon_template or not weapon_template.actions then return end

    -- We don't know for certain which field on weapon_action names the current
    -- action -- try the plausible candidates rather than assuming one.
    local candidate_fields = { "current_action_name", "action_name", "chain_action_name", "current_chain_action_name" }
    for _, field in ipairs(candidate_fields) do
        local action_name = wac[field]
        if action_name and weapon_template.actions[action_name] then
            mod:echo(string.format("[attack_scan] matched action via weapon_action.%s = %s", field, tostring(action_name)))
            dump_table_shallow("actions." .. tostring(action_name), weapon_template.actions[action_name])
            return
        end
    end
    mod:echo("[attack_scan] none of the candidate action-name fields matched -- may need a different field name")
end

-- Maps each priority_profile value to the setting-key prefix used in gambits_data.lua.
-- "custom" uses no prefix (the base priority_targets group).
local PROFILE_PREFIXES = {
    custom  = "",
    veteran = "veteran_",
    zealot  = "zealot_",
    psyker  = "psyker_",
    ogryn   = "ogryn_",
    adamant = "adamant_",
    broker  = "broker_",
    skitarii = "skitarii_",
}

local function get_player_archetype()
    local player = Managers.player:local_player(1)
    if not player then return nil end
    local profile = player:profile()
    return profile and profile.archetype and profile.archetype.name
end

local function normalize_archetype(name)
    if not name then return nil end
    if PROFILE_PREFIXES[name] then
        return name
    end
    if name:find("^skitari") then
        return "skitarii"
    end
    return nil
end

local math_rad = math.rad
local math_cos = math.cos
local math_atan2 = math.atan2
local math_asin = math.asin
local math_abs = math.abs
local Vector3_normalize = Vector3.normalize
local Vector3_dot = Vector3.dot
local ScriptUnit_has_extension = ScriptUnit.has_extension
local ScriptUnit_extension = ScriptUnit.extension
local Unit_node = Unit.node
local Unit_world_position = Unit.world_position
local Actor_unit = Actor.unit
local PhysicsWorld_raycast = PhysicsWorld.raycast
local World_physics_world = World.physics_world
local Application_main_world = Application.main_world
local Quaternion_forward = Quaternion.forward
local table_sort = table.sort
local pairs = pairs
local next = next

-- Priority value used for a Desperado/Psyker-mark override (see
-- get_all_enemies). Named here so the crosshair/distance comparators below
-- can also recognize and respect it -- otherwise those two sort modes
-- ignore priority entirely and the override would silently do nothing
-- whenever either of them was enabled.
local HIGHLIGHT_OVERRIDE_PRIORITY = 1000000

-- Broker (Hive Scum) chem-toxin override.
--
-- Detection is by KEYWORD, not template name. BuffSettings defines a
-- first-class "toxin" keyword, and five separate templates carry it
-- (neurotoxin_interval_buff/2/3, hordes_buff_broker_self_propagating_toxin_
-- debuff, saw_rending_debuff). Keying off the keyword covers every toxin
-- source -- weapon traits (m2_toxins/m3_toxins/needlepistol_p1_toxins) and
-- talents (broker_passive_melee_attacks_apply_toxin,
-- broker_passive_blitz_inflicts_toxin) alike -- without maintaining a name
-- list, the same reasoning behind is_psyker_marked keying off an outline name
-- rather than chasing individual talents.
--
-- The stack COUNT cannot be read the same way:
-- BuffExtensionBase.current_stacks(buff_name) indexes self._stacking_buffs by
-- template name, so there is no by-keyword equivalent -- hence the explicit
-- list below. Not to be confused with toxin_damage_debuff/_monster, which
-- despite the name are a separate talent effect reducing a toxined enemy's
-- own damage output, and carry no toxin keyword at all.
local TOXIN_STACK_TEMPLATES = {
    "neurotoxin_interval_buff",
    "neurotoxin_interval_buff2",
    "neurotoxin_interval_buff3",
}

-- The toxin override only applies while actually holding a Needle Pistol.
-- All three of its marks are covered by this one prefix
-- (needlepistol_p1_m1/m2/m3), matching the combatsword_p%d+ convention used
-- for the parry lead offset -- the mark suffix is a variant that shouldn't
-- change whether the override applies.
--
-- Those three marks are also the only weapons in the game that apply toxin at
-- all: m1 carries needlepistol_p1_toxins, m2 carries m2_toxins, m3 carries
-- m3_toxins, and nothing else references any of them. Toxin can still arrive
-- from Broker talents (broker_passive_melee_attacks_apply_toxin,
-- broker_passive_blitz_inflicts_toxin) or tox grenades, but chasing toxin
-- stacks is only useful while holding the weapon that can actually build
-- them, so the gate is on the wielded weapon rather than on toxin's source.
local function wielding_needle_pistol()
    if not Ballistics then
        return false
    end
    local ok, weapon_template = pcall(Ballistics.get_current_weapon_info)
    local name = ok and weapon_template and weapon_template.name
    return name ~= nil and name:match("^needlepistol_p%d+") ~= nil
end

-- Returns the enemy's current toxin stack count, or nil when not toxined at
-- all. Uses the MAX across the templates rather than the sum: each caps
-- independently at 30, so summing would cross the configured threshold
-- roughly twice as fast as the number implies.
local function get_toxin_stacks(unit)
    local buff_ext = ScriptUnit_has_extension(unit, "buff_system")
    if not buff_ext then
        return nil
    end
    local ok, has_toxin = pcall(buff_ext.has_keyword, buff_ext, "toxin")
    if not ok or not has_toxin then
        return nil
    end
    local best, best_template = 0, nil
    for i = 1, #TOXIN_STACK_TEMPLATES do
        local ok_stacks, count = pcall(buff_ext.current_stacks, buff_ext, TOXIN_STACK_TEMPLATES[i])
        if ok_stacks and count and count > best then
            best = count
            best_template = TOXIN_STACK_TEMPLATES[i]
        end
    end
    -- Second return is which template is actually carrying the stacks: the
    -- three differ in duration/interval, which changes how many ticks land
    -- before decay starts (see toxin_lethal_stacks).
    return best, best_template
end

-- Auto lethal-stack calculation: "how many toxin stacks does THIS target
-- still need before the DoT alone finishes it?", so the ignore threshold can
-- adapt per enemy instead of one number covering both a Poxwalker and a
-- Crusher.
--
-- Follows DamageProfileTemplates.toxin_variant_3 and
-- _power_level_scaled_damage (scripts/utilities/attack/damage_calculation.lua):
--   * the DoT's power_level is (stack_count / 30) * 500, straight out of
--     neurotoxin_interval_buff3's own interval_func. It does NOT depend on the
--     weapon held -- the weapon only decides how many stacks each hit applies,
--     so this math is identical for every toxin source.
--   * damage per tick is exactly linear in stack count (1/5/10/30 stacks give
--     11.67/58.33/116.67/350.00 before armor), so a single "damage per stack"
--     constant describes it completely.
--   * the burn runs in TWO phases, which is what interval_stack_removal
--     actually means. IntervalBuff.update only sets _should_remove_stack once
--     self._finished is true -- i.e. once the buff's full duration has elapsed
--     -- and removed_stack_by_request clears only that flag, never _finished
--     or _start_time. So:
--         phase 1: for the whole duration, it ticks every `interval` at the
--                  FULL stack count -> floor(duration/interval) ticks at N
--         phase 2: from then on one stack drops per tick -> N, N-1, ... 1
--     giving total(N) = per_stack * (F*N + N(N+1)/2), where F is the phase-1
--     tick count. An earlier version modelled only phase 2, which undercounted
--     damage several-fold and left thresholds far too high -- the aim override
--     kept pumping stacks into targets that were already dead.
--
--     Note this is the "if you stop shooting now" figure. refresh_duration_on_
--     stack = true means every fresh hit restarts phase 1, so continuing to
--     fire only ever adds more damage than this predicts -- which is the
--     conservative direction for a decision about when to STOP firing.
--
-- Excluded: boss diminishing returns (no breed currently sets
-- diminishing_returns_damage, so it would be dead code) and the rest of the
-- _calculate_damage_buff chain. toxin_power and burning_damage -- the two stat
-- buffs toxin_variant_3 itself declares -- are included, since a Broker
-- generally has at least one. Anything left out can only UNDER-estimate
-- damage, erring toward shooting slightly longer than necessary rather than
-- abandoning a target that then survives; the safety margin setting tunes it.
-- MAX_STACKS mirrors max_stacks/max_stacks_cap on every neurotoxin_interval_buff
-- template. Held here rather than as its own top-level local to stay clear of
-- this file's 200-local chunk ceiling.
local toxin_calc = { ready = false, ok = false, MAX_STACKS = 30 }

local function toxin_calc_init()
    if toxin_calc.ready then
        return toxin_calc.ok
    end
    toxin_calc.ready = true
    local ok = pcall(function()
        toxin_calc.DamageProfile = require("scripts/utilities/attack/damage_profile")
        toxin_calc.PowerLevel = require("scripts/utilities/attack/power_level")
        toxin_calc.PLS = require("scripts/settings/damage/power_level_settings")
        toxin_calc.Armor = require("scripts/utilities/attack/armor")
        toxin_calc.profile = require("scripts/settings/damage/damage_profile_templates").toxin_variant_3
        toxin_calc.ts = toxin_calc.DamageProfile.target_settings(toxin_calc.profile, 1)
        -- Needed for each stack template's own duration/interval, which set how
        -- many ticks land before stacks start decaying (see toxin_lethal_stacks).
        toxin_calc.BT = require("scripts/settings/buff/buff_templates")
        -- Distance thresholds for the damage_near/damage_far lerp.
        local DamageSettings = require("scripts/settings/damage/damage_settings")
        toxin_calc.close_range = DamageSettings.ranged_close
        toxin_calc.far_range = DamageSettings.ranged_far
        -- NOT cached here: lerp values are resolved per call instead, see
        -- toxin_current_lerp_values below for why they can't be.
    end)
    toxin_calc.ok = ok and toxin_calc.profile ~= nil and toxin_calc.ts ~= nil
    return toxin_calc.ok
end

-- Weapon-derived lerp values for the toxin profile, resolved fresh on every
-- call. Attack.execute derives these from the ATTACKING UNIT
-- (DamageProfile.lerp_values(damage_profile, attacking_unit, target_index)),
-- not from the DoT's source_item, so the local player unit is the correct
-- thing to pass when estimating what our own toxin will do.
--
-- Cannot be cached: PlayerUnitWeaponExtension.damage_profile_lerp_values reads
-- BOTH the currently wielded weapon AND the weapon action running at that
-- instant, and returns NO_LERP_VALUES whenever no action is running. So the
-- value legitimately changes on weapon swap, and also mid-action -- see the
-- note on toxin_lethal_stacks about what that means for threshold stability.
--
-- Falls back to the no-lerp table on any failure, which is exactly what the
-- game itself returns when it can't resolve a weapon or action.
local function toxin_current_lerp_values(player_unit)
    local c = toxin_calc
    if player_unit then
        local ok, lerp = pcall(c.DamageProfile.lerp_values, c.profile, player_unit, 1)
        if ok and lerp then
            return lerp
        end
    end
    local ok_nil, lerp_nil = pcall(c.DamageProfile.lerp_values, c.profile, nil, 1)
    return ok_nil and lerp_nil or nil
end

-- Damage one toxin stack contributes per tick against a given armor type.
-- Mirrors _power_level_scaled_damage, then applies the armor multiplier the
-- same way damage_calculation.lua does (its line 87), then the profile's own
-- burning_damage stat buff.
local function toxin_damage_per_stack(armor_type, attacker_stat_buffs, lerp_values)
    local c = toxin_calc
    local dmg_table = c.PLS.damage_output[armor_type]
    if not dmg_table then
        return 0
    end
    local power_level = (1 / c.MAX_STACKS) * 500
    local charge_power_level = c.PowerLevel.scale_by_charge_level(power_level, 1, c.profile.charge_level_scaler)
    -- attacker_stat_buffs is what pulls in toxin_power (the profile's own
    -- power_stat_buffs entry); passing attack_type "buff" matches how the
    -- real Attack.execute call in the interval_func classifies it.
    local attack_power_level = c.DamageProfile.power_distribution_from_power_level(
        charge_power_level, "attack", c.profile, c.ts, false, 0, armor_type, lerp_values,
        attacker_stat_buffs, "buff")
    local base = dmg_table.min + (dmg_table.max - dmg_table.min) * c.PowerLevel.power_level_percentage(attack_power_level)
    local adm = c.DamageProfile.armor_damage_modifier("attack", c.profile, c.ts, lerp_values, armor_type, false, 0, nil, 1)
    local burning = (attacker_stat_buffs and attacker_stat_buffs.burning_damage) or 1
    return base * adm * burning
end

-- Smallest stack count whose remaining burn kills this target outright,
-- clamped to the game's stack cap.
--
-- The clamp matters for high-HP targets the burn can't finish on its own (a
-- full-health Crusher needs more than the cap allows). They still get ignored
-- once they hit the cap, because at that point shooting them accomplishes
-- nothing: stacks can't go past max_stacks_cap, and the Needle Pistol's own
-- impact damage is negligible next to the DoT -- the toxin is the damage. Such
-- a target simply re-enters the pool as soon as its stacks decay below the
-- cap, the same way every other saturated target does.
-- Armor-type damage stat buffs, mirroring ARMOR_TYPE_TO_STAT_BUFF in
-- damage_calculation.lua (a local there, so it can't be required).
local TOXIN_ARMOR_STAT_BUFF = {
    unarmored = "unarmored_damage",
    armored = "armored_damage",
    resistant = "resistant_damage",
    berserker = "berserker_damage",
    super_armor = "super_armor_damage",
    disgustingly_resilient = "disgustingly_resilient_damage",
}

-- The portion of _calculate_damage_buff that actually moves the needle for a
-- toxin tick. Measured against live damage before being written: a 24-stack
-- tick on a Reaper dealt 441, and 10.50 * (1 + 0.15 + 0.25) * 1.25 = 18.375
-- per stack * 24 = 441 exactly, which is what pinned down the structure --
-- the vs-target and distance terms are ADDITIVE bonuses (each contributes
-- buff - 1), while the armor-type buff multiplies on top separately.
--
-- Omitting these was leaving the estimate ~1.75x low on a typical toxin build,
-- which inflated every threshold and kept the aim override feeding stacks into
-- targets that were already lethally poisoned.
local function toxin_damage_multiplier(unit, breed, armor_type, stat_buffs)
    if not stat_buffs then
        return 1
    end

    local additive = 0
    local tags = breed and breed.tags
    if tags then
        if tags.elite then
            additive = additive + ((stat_buffs.damage_vs_elites or 1) - 1)
        end
        if tags.special then
            additive = additive + ((stat_buffs.damage_vs_specials or 1) - 1)
        end
        if tags.monster then
            additive = additive + ((stat_buffs.damage_vs_monsters or 1) - 1)
        end
    end

    -- Distance term, same shape as damage_calculation.lua's: lerp between the
    -- near and far buffs on sqrt of the normalised distance. ranged_damage_far
    -- is deliberately absent -- it only applies to is_ranged_attack, and the
    -- DoT executes as attack_type "buff".
    local near = stat_buffs.damage_near or 1
    local far = stat_buffs.damage_far or 1
    if near ~= 1 or far ~= 1 then
        local distance = 0
        local player = Managers.player and Managers.player:local_player(1)
        local player_unit = player and player.player_unit
        local player_pos = player_unit and POSITION_LOOKUP[player_unit]
        local unit_pos = unit and POSITION_LOOKUP[unit]
        if player_pos and unit_pos then
            distance = Vector3.length(unit_pos - player_pos)
        end
        local close_range = toxin_calc.close_range or 0
        local far_range = toxin_calc.far_range or 0
        local span = far_range - close_range
        local scalar = span > 0 and math.clamp((distance - close_range) / span, 0, 1) or 0
        additive = additive + (math.lerp(near, far, math.sqrt(scalar)) - 1)
    end

    local armor_buff = 1
    local buff_name = armor_type and TOXIN_ARMOR_STAT_BUFF[armor_type]
    if buff_name then
        armor_buff = stat_buffs[buff_name] or 1
    end

    return (1 + additive) * armor_buff
end

-- Phase-1 tick count for a given stack template: how many times it fires at
-- full stack count before decay begins. Read from the template's own
-- duration/interval rather than hardcoded, since the three toxin templates
-- differ (buff3, the Needle Pistol's, is 2.6s / 0.35s -> 7).
local function toxin_full_ticks(template_name)
    local tpl = template_name and toxin_calc.BT and toxin_calc.BT[template_name]
    local duration = tpl and tpl.duration
    local interval = tpl and tpl.interval
    if type(duration) ~= "number" or type(interval) ~= "number" or interval <= 0 then
        return 7
    end
    return math.max(1, math.floor(duration / interval))
end

local function toxin_lethal_stacks(unit, breed, health_extension, margin_percent, template_name)
    if not toxin_calc_init() then
        return nil
    end
    local ok_hp, hp = pcall(health_extension.current_health, health_extension)
    if not ok_hp or not hp or hp <= 0 then
        return nil
    end
    -- Armor.armor_type rather than breed.armor_type directly: it also honours
    -- live overrides (super_armor_override and friends) that a raw breed field
    -- read would miss. nil hit zone + "buff" attack type matches how
    -- Attack.execute resolves it for this DoT.
    local ok_armor, armor_type = pcall(toxin_calc.Armor.armor_type, unit, breed, nil, "buff")
    if not ok_armor or not armor_type then
        return nil
    end

    local stat_buffs = nil
    local player = Managers.player and Managers.player:local_player(1)
    local player_unit = player and player.player_unit
    if player_unit then
        local buff_ext = ScriptUnit_has_extension(player_unit, "buff_system")
        if buff_ext then
            local ok_sb, sb = pcall(buff_ext.stat_buffs, buff_ext)
            stat_buffs = ok_sb and sb or nil
        end
    end

    -- Weapon-derived scaling of the toxin profile. Resolved per call rather
    -- than cached, since it tracks the wielded weapon and the running weapon
    -- action -- which also means the resulting threshold can shift by a stack
    -- between frames purely from what the weapon is doing at that moment.
    local lerp_values = toxin_current_lerp_values(player_unit)
    local per_stack = toxin_damage_per_stack(armor_type, stat_buffs, lerp_values)
    if per_stack and per_stack > 0 then
        per_stack = per_stack * toxin_damage_multiplier(unit, breed, armor_type, stat_buffs)
    end
    if not per_stack or per_stack <= 0 then
        return nil
    end

    local needed = hp * (1 + (margin_percent or 0) / 100)
    -- Solve per_stack * (F*N + N(N+1)/2) >= needed for N.
    -- Let K = needed/per_stack and b = F + 0.5; then N^2/2 + b*N - K >= 0, so
    --     N >= -b + sqrt(b^2 + 2K)
    -- With F = 0 this collapses to the plain triangular form (-1+sqrt(1+8K))/2.
    local full_ticks = toxin_full_ticks(template_name)
    local k = needed / per_stack
    local b = full_ticks + 0.5
    local n = math.ceil(-b + math.sqrt(b * b + 2 * k))
    if n < 1 then
        n = 1
    end
    if n > toxin_calc.MAX_STACKS then
        n = toxin_calc.MAX_STACKS
    end
    return n
end

-- Pre-allocated reusable table and comparator to reduce GC pressure.
--
-- Every comparator checks toxin_saturated FIRST: an enemy already at/above the
-- toxin threshold sorts to the bottom of the list rather than being dropped
-- from it. That is what makes "skip saturated targets" degrade gracefully --
-- while any non-saturated enemy exists the saturated ones are never chosen,
-- but if every remaining target is saturated they're still present and
-- targeting keeps working instead of going inert.
local reusable_enemies = {}
local function priority_comparator(a, b)
    if a.toxin_saturated ~= b.toxin_saturated then
        return not a.toxin_saturated
    end
    if a.priority ~= b.priority then
        return a.priority > b.priority
    end
    return a.distance_sq < b.distance_sq
end

local function crosshair_comparator(a, b)
    if a.toxin_saturated ~= b.toxin_saturated then
        return not a.toxin_saturated
    end
    local a_override = a.priority >= HIGHLIGHT_OVERRIDE_PRIORITY
    local b_override = b.priority >= HIGHLIGHT_OVERRIDE_PRIORITY
    if a_override ~= b_override then
        return a_override
    end
    return a.crosshair_dot > b.crosshair_dot
end

local function distance_comparator(a, b)
    if a.toxin_saturated ~= b.toxin_saturated then
        return not a.toxin_saturated
    end
    local a_override = a.priority >= HIGHLIGHT_OVERRIDE_PRIORITY
    local b_override = b.priority >= HIGHLIGHT_OVERRIDE_PRIORITY
    if a_override ~= b_override then
        return a_override
    end
    return a.distance_sq < b.distance_sq
end

-- Cached settings, refreshed on change
local function get_daemonhost_priority(unit, priority)
    -- If it's been damaged, it's aggroed and should be targeted
    local health_ext = ScriptUnit_extension(unit, "health_system")
    if health_ext and health_ext:current_health_percent() <= 0.98 then
        return priority
    end
    return 0
end

local POXBURSTER_EXPLOSION_RADIUS_SQ = 42 -- 6m outer explosion radius, squared

local function is_poxburster_safe_to_target(unit)
    local pox_pos = POSITION_LOOKUP[unit]
    if not pox_pos then
        return false
    end

    local human_players = Managers.player:human_players()
    for _, player in pairs(human_players) do
        if player.player_unit and player:unit_is_alive() then
            local player_pos = POSITION_LOOKUP[player.player_unit]
            if player_pos then
                local diff = pox_pos - player_pos
                if Vector3_dot(diff, diff) <= POXBURSTER_EXPLOSION_RADIUS_SQ then
                    return false
                end
            end
        end
    end

    return true
end

local function get_breed_priority(breed_name, unit)
    local profile = cached_settings.priority_profile or "auto"
    local tbl
    if profile == "auto" then
        local archetype = normalize_archetype(get_player_archetype())
        tbl = cached_settings.priority_target[archetype or "custom"]
    else
        tbl = cached_settings.priority_target[profile]
    end

    local priority = (tbl and tbl[breed_name]) or 0
    if priority > 0 and DAEMONHOST_BREEDS[breed_name] then
        return get_daemonhost_priority(unit, priority)
    end
    return priority
end

-- Enhanced Desperado / Focus Stance's enemy-highlighting mechanic, confirmed
-- from source (scripts/settings/buff/archetype_buff_templates/
-- broker_buff_templates.lua): while active, it calls the game's own
-- OutlineSystem to add an outline named "broker_proximity_target" to nearby
-- enemies. OutlineSystem.has_outline() doesn't nil-check its own extension
-- lookup (unlike add_outline, which does), so this is wrapped in pcall to
-- avoid a hard error on a unit that doesn't currently have the extension.
local DESPERADO_OUTLINE_NAME = "broker_proximity_target"
local DESPERADO_BUFF_NAMES = { "broker_focus_stance", "broker_focus_stance_improved" }

local function is_desperado_highlighted(outline_system, unit)
    if not outline_system then return false end
    local ok, result = pcall(outline_system.has_outline, outline_system, unit, DESPERADO_OUTLINE_NAME)
    return ok and result
end

local function is_desperado_ability_active(player_unit)
    local ok, active = pcall(function()
        local buff_ext = ScriptUnit_has_extension(player_unit, "buff_system")
        if not buff_ext then return false end
        for _, buff_name in ipairs(DESPERADO_BUFF_NAMES) do
            if buff_ext:current_stacks(buff_name) > 0 then
                return true
            end
        end
        return false
    end)
    return ok and active
end

-- Tracks whether the ability was active last frame, and when it most recently
-- transitioned from inactive to active, so the override window can be
-- measured from ACTIVATION time specifically -- not just "currently active",
-- since the buff's own duration can extend well past the configured override
-- window via kills.
local _desperado_was_active = false
local _desperado_activation_time = -math.huge

-- Psyker's "Marked" mechanic (Disrupt Destiny and related keystones/talents),
-- confirmed from source (scripts/settings/buff/archetype_buff_templates/
-- psyker_buff_templates.lua): uses the same OutlineSystem approach as
-- Desperado, just a different outline name -- and confirmed there's only
-- ever ONE marked target at a time (the game explicitly removes the old
-- outline before marking a new one), so no activation-timer/slider is
-- needed here the way Desperado needed one -- it's a continuous passive,
-- not a timed activated ability.
local PSYKER_MARK_OUTLINE_NAME = "psyker_marked_target"

local function is_psyker_marked(outline_system, unit)
    if not outline_system then return false end
    local ok, result = pcall(outline_system.has_outline, outline_system, unit, PSYKER_MARK_OUTLINE_NAME)
    return ok and result
end

-- The Precision stack buff has three possible internal names depending on
-- which keystone modifier is picked (base, Perfectionism = more stacks,
-- or longer refresh duration) -- confirmed from source. Only one is ever
-- active at a time, so checking all three and returning whichever has any
-- stacks gives the current count regardless of which variant is in play.
local PSYKER_STACK_BUFF_NAMES = {
    "psyker_marked_enemies_passive_bonus_stacking_increased_stacks",
    "psyker_marked_enemies_passive_bonus_stacking_increased_duration",
    "psyker_marked_enemies_passive_bonus_stacking",
}

-- Returns the current Precision stack count, or 0 on any error/missing
-- extension -- fails toward "override stays active" rather than silently
-- disabling an enabled feature.
local function get_psyker_mark_stacks(player_unit)
    local ok, result = pcall(function()
        local buff_ext = ScriptUnit_has_extension(player_unit, "buff_system")
        if not buff_ext then return 0 end
        for _, name in ipairs(PSYKER_STACK_BUFF_NAMES) do
            local current = buff_ext:current_stacks(name)
            if current > 0 then
                return current
            end
        end
        return 0
    end)
    if ok then return result end
    return 0
end

-- Confirmed from source (scripts/extension_systems/health/health_extension.lua):
-- current_health_percent() returns a 0-1 fraction, not 0-100. Reuses the
-- health_extension already fetched by the caller's per-enemy loop rather than
-- looking it up again. Fails OPEN (returns true, i.e. "within threshold,
-- override stays active") on any error -- an unreadable HP value shouldn't
-- silently disable an enabled feature.
local function is_marked_target_within_hp_threshold(health_extension, max_hp_percent)
    if not health_extension then return true end
    local ok, percent = pcall(health_extension.current_health_percent, health_extension)
    if not ok then return true end
    return (percent * 100) <= max_hp_percent
end

-- Adamant's Execution Order keystone marks the nearest valid elite/special/
-- monster/captain in front of the player with the outline name
-- "adamant_mark_target" (used inline below, not as a named constant here --
-- see the comment on that line for why), confirmed from source
-- (scripts/settings/buff/archetype_buff_templates/adamant_buff_templates.lua,
-- _adamant_mark_enemies_select_unit) -- same outline_system mechanism as
-- Desperado/Psyker, just a different name and, unlike Psyker's mark, not
-- necessarily unique (the game can mark more than one unit at once), which
-- is why the priority override below also requires the SAME unit to be the
-- dog's live pounce target, not just tagged.

local function get_all_enemies(camera_forward)
    local extension_manager = Managers.state and Managers.state.extension
    if not extension_manager then
        return reusable_enemies, 0
    end

    local entities = extension_manager:get_entities("MinionHuskLocomotionExtension")
    if not next(entities) then
        entities = extension_manager:get_entities("MinionLocomotionExtension")
        if not next(entities) then
            return reusable_enemies, 0
        end
    end

    local player = Managers.player:local_player(1)
    local player_pos = player and player.player_unit and POSITION_LOOKUP[player.player_unit]

    -- archetype.name is set directly from the archetype file name
    -- (scripts/settings/archetype/archetypes.lua), so this is exactly "broker"
    -- for Hive Scum and "psyker" for Psyker. Gates each override check to the
    -- class it applies to -- no reason to run the Psyker mark check while
    -- playing Broker or vice versa, and several of these can reasonably be
    -- enabled at once rather than being re-toggled on every character swap.
    local archetype_name = nil
    if player and player.player_unit then
        local ok, profile = pcall(player.profile, player)
        if ok and profile then
            archetype_name = profile.archetype and profile.archetype.name
        end
    end

    local outline_system = nil
    local desperado_override_active = false
    if cached_settings.prioritize_desperado_highlighted and archetype_name == "broker" then
        local now_t = (Managers.time and Managers.time:time("main")) or 0
        local is_active_now = is_desperado_ability_active(player.player_unit)

        if is_active_now and not _desperado_was_active then
            _desperado_activation_time = now_t
        end
        _desperado_was_active = is_active_now

        if is_active_now and (now_t - _desperado_activation_time) <= (cached_settings.desperado_override_duration or 20) then
            desperado_override_active = true
        end
    end

    local psyker_mark_check_active = cached_settings.prioritize_psyker_marked
        and archetype_name == "psyker"
        and get_psyker_mark_stacks(player.player_unit) < cached_settings.psyker_stop_override_at_stacks

    -- Resolved once per call (not per-enemy) same as the other two overrides.
    -- Folding the "is anyone actually pinned right now" check into the
    -- _active flag itself means the per-enemy loop below only ever does the
    -- outline lookup for the one unit that could possibly match. Reads the
    -- Cyber-Mastiff's own blackboard directly (same pattern as the
    -- Poxburster targeting check elsewhere in this file) -- confirmed from
    -- source (bt_companion_leap_action.lua sets pounce_target/
    -- has_pounce_target the instant the leap connects;
    -- bt_companion_target_pounced_action.lua clears both when the pin ends,
    -- on kill or disengage -- so this covers the whole pinned window, not
    -- just the leap animation).
    local adamant_pounced_unit = nil
    if cached_settings.prioritize_adamant_pounced and archetype_name == "adamant" then
        local ok, result = pcall(function()
            local companion_ext = ScriptUnit_has_extension(player.player_unit, "companion_spawner_system")
            local companion_units = companion_ext and companion_ext:companion_units()
            local companion_unit = companion_units and companion_units[1]
            if not companion_unit then return nil end
            local blackboard = BLACKBOARDS[companion_unit]
            local pounce = blackboard and blackboard.pounce
            return (pounce and pounce.has_pounce_target) and pounce.pounce_target or nil
        end)
        adamant_pounced_unit = ok and result or nil
    end
    local adamant_pounce_check_active = adamant_pounced_unit ~= nil

    -- Gated to Broker like the Desperado override above -- toxin is a Hive
    -- Scum mechanic, no reason to pay for the buff lookup on other classes.
    -- Evaluated once per call, not per enemy: the wielded weapon is a property
    -- of the player, and the lookup walks the inventory/action components.
    local toxin_check_active = cached_settings.prioritize_toxined_targets
        and archetype_name == "broker"
        and wielding_needle_pistol()
    local toxin_ignore_at_stacks = cached_settings.toxin_ignore_at_stacks or 15
    local toxin_auto_lethal = cached_settings.toxin_auto_lethal_stacks
    local toxin_auto_margin = cached_settings.toxin_auto_safety_margin or 10

    if (desperado_override_active or psyker_mark_check_active or adamant_pounce_check_active) and not outline_system then
        local ok, sys = pcall(function()
            return extension_manager:has_system("outline_system") and extension_manager:system("outline_system")
        end)
        outline_system = ok and sys or nil
    end

    local n = 0

    for unit, _ in pairs(entities) do
        local health_extension = ScriptUnit_has_extension(unit, "health_system")
        if health_extension and health_extension:is_alive() then
            local unit_data_ext = ScriptUnit_extension(unit, "unit_data_system")
            local breed = unit_data_ext:breed()
            if not breed or breed.breed_type == "player" or (breed.name and breed.name:find("hazard")) then
                goto next_unit
            end

            local breed_name = breed.name
            local priority = get_breed_priority(breed_name, unit)

            -- While the relevant override is active, a highlighted/marked
            -- enemy is targeted REGARDLESS of the breed's own configured
            -- priority -- including breeds explicitly set to Off -- completely
            -- overwriting normal priority behavior. Non-highlighted enemies
            -- still go through the normal priority gate unchanged.
            local is_highlighted = outline_system and (
                (desperado_override_active and is_desperado_highlighted(outline_system, unit)) or
                (psyker_mark_check_active and is_psyker_marked(outline_system, unit)
                    and is_marked_target_within_hp_threshold(health_extension, cached_settings.psyker_mark_max_hp_percent)) or
                -- No named constant for the outline name here (unlike
                -- DESPERADO_OUTLINE_NAME/PSYKER_MARK_OUTLINE_NAME above) --
                -- the file's top-level chunk is already at Lua's 200-local
                -- VM ceiling with zero headroom (confirmed by failed syntax
                -- checks; see weapon_frame_cache's history for the same
                -- constraint), so this stays a literal to avoid claiming a
                -- 201st local for a single-use string.
                (adamant_pounce_check_active and unit == adamant_pounced_unit and
                    (cached_settings.adamant_pounce_override_without_tag or (function()
                        local ok, result = pcall(outline_system.has_outline, outline_system, unit, "adamant_mark_target")
                        return ok and result
                    end)()))
            )

            -- Toxin override: below the threshold the enemy is promoted the
            -- same way a Desperado/Psyker highlight promotes one (so it also
            -- beats breeds set to Off); at or above it, the enemy keeps its
            -- normal priority but is flagged so every comparator sorts it
            -- last. Saturation deliberately does NOT rescue an Off breed --
            -- the priority <= 0 gate below still applies to it unchanged.
            local toxin_saturated = false
            local toxin_priority_boost = false
            if toxin_check_active then
                local stacks, stack_template = get_toxin_stacks(unit)
                if stacks then
                    local threshold = toxin_ignore_at_stacks
                    if toxin_auto_lethal then
                        -- Falls back to the manual number if the calculation
                        -- can't be made (missing health/armor data), rather
                        -- than silently disabling the whole override.
                        threshold = toxin_lethal_stacks(unit, breed, health_extension, toxin_auto_margin, stack_template)
                            or toxin_ignore_at_stacks
                    end
                    if stacks >= threshold then
                        toxin_saturated = true
                    else
                        toxin_priority_boost = true
                    end
                end
            end

            if is_highlighted or toxin_priority_boost then
                priority = HIGHLIGHT_OVERRIDE_PRIORITY
            elseif priority <= 0 then
                goto next_unit
            end
            do
                if POXBURSTER_BREEDS[breed_name] and not is_poxburster_safe_to_target(unit) then
                    goto next_unit
                end
                local pos = POSITION_LOOKUP[unit]
                local dist_sq = 0
                local crosshair_dot = 0
                if player_pos and pos then
                    local diff = pos - player_pos
                    dist_sq = Vector3_dot(diff, diff)
                    if camera_forward and dist_sq > 0 then
                        crosshair_dot = Vector3_dot(camera_forward, Vector3_normalize(diff))
                    end
                end
                n = n + 1
                local entry = reusable_enemies[n]
                if entry then
                    entry.unit = unit
                    entry.position = pos
                    entry.priority = priority
                    entry.breed_name = breed_name
                    entry.distance_sq = dist_sq
                    entry.crosshair_dot = crosshair_dot
                    -- Must be assigned unconditionally, not just when true --
                    -- these entry tables are recycled across calls, so a stale
                    -- `true` from a previous frame's enemy would otherwise
                    -- keep sorting an unrelated, un-toxined unit to the bottom.
                    entry.toxin_saturated = toxin_saturated
                else
                    reusable_enemies[n] = {
                        unit = unit,
                        position = pos,
                        breed_name = breed_name,
                        priority = priority,
                        distance_sq = dist_sq,
                        crosshair_dot = crosshair_dot,
                        toxin_saturated = toxin_saturated,
                    }
                end
            end

            ::next_unit::
        end
    end

    -- Clear stale trailing entries
    for i = n + 1, #reusable_enemies do
        reusable_enemies[i] = nil
    end

    if n > 1 then
        if cached_settings.crosshair_priority then
            table_sort(reusable_enemies, crosshair_comparator)
        elseif cached_settings.prioritize_closest_distance then
            table_sort(reusable_enemies, distance_comparator)
        else
            table_sort(reusable_enemies, priority_comparator)
        end
    end

    return reusable_enemies, n
end

local function is_in_fov(enemy_unit, camera_pos, camera_forward, min_dot)
    local head_node = Unit_node(enemy_unit, "j_head")
    if not head_node then
        return false
    end
    local head_pos = Unit_world_position(enemy_unit, head_node)
    return Vector3_dot(camera_forward, Vector3_normalize(head_pos - camera_pos)) >= min_dot
end

local are_teammates_dead -- forward declaration (used in look_at_aim_target, defined below)

are_teammates_dead = function()
    local local_player = Managers.player:local_player(1)
    if not local_player or not local_player.player_unit then
        return false
    end

    local human_players = Managers.player:human_players()
    local game_session_manager = Managers.state.game_session
    for _, player in pairs(human_players) do
        if player ~= local_player then
            local peer_id = player:peer_id()
            if game_session_manager:connected_to_client(peer_id) and not player:unit_is_alive() then
                return true
            end
            if player.player_unit and ScriptUnit_has_extension(player.player_unit, "unit_data_system") then
                local unit_data_extension = ScriptUnit_extension(player.player_unit, "unit_data_system")
                local character_state_component = unit_data_extension:read_component("character_state")
                if character_state_component and PlayerUnitStatus.is_hogtied(character_state_component) then
                    return true
                end
            end
        end
    end

    return false
end

-- Zone-lock hysteresis: when the preferred zone is briefly occluded by a
-- physics reaction (e.g. BoN blob dipping on hit), hold the last confirmed
-- zone for up to ZONE_GRACE_FRAMES before allowing a zone switch.
local ZONE_GRACE_FRAMES = 10

local function auto_aim_priority_targets(player_unit, dt)
    local player = Managers.player:local_player(1)
    if not player or not player.player_unit then
        aim_target_state.has_target = false
        aim_target_state.smooth_yaw   = nil
        aim_target_state.smooth_pitch = nil
        aim_target_state.smooth_locked        = false
        return
    end

    if cached_settings.disable_when_teammates_are_dead and are_teammates_dead() then
        aim_target_state.has_target = false
        aim_target_state.smooth_yaw   = nil
        aim_target_state.smooth_pitch = nil
        aim_target_state.smooth_locked        = false
        return
    end

    local teammates_dead = cached_settings.smooth_aim_when_teammate_are_dead and (get_force_smooth_override() or are_teammates_dead())
    local force_smooth = teammates_dead

    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    local first_person_component = unit_data_ext:read_component("first_person")
    local shooting_pos = first_person_component.position

    local camera_forward, min_dot
    local fov_check_enabled = cached_settings.enable_fov_check
    if fov_check_enabled then
        camera_forward = Quaternion_forward(first_person_component.rotation)
        min_dot = math_cos(math_rad(cached_settings.fov_angle * 0.5))
    end

    -- Only the projectile-prediction case gets a user-configurable body part
    -- choice now. Hitscan always uses the original default targeting logic,
    -- no override. This only affects the DEFAULT zone; breeds with their own
    -- specific BREED_AIM_ZONES override (weakspots, torso, etc.) are
    -- untouched either way.
    local is_projectile_active = false
    if cached_settings.enable_projectile_lead then
        local weapon_template, _, is_ads = Ballistics.get_current_weapon_info()
        is_projectile_active = Ballistics.get_projectile_physics(weapon_template, is_ads) ~= nil
    end
    local default_zones = DEFAULT_AIM_ZONES
    if is_projectile_active then
        default_zones = BODY_PART_ZONES[cached_settings.projectile_aim_zone] or DEFAULT_AIM_ZONES
    end

    -- Hard lock: if enabled and we already have a target, stay on it as long
    -- as it's alive and visible via ANY of its zones -- skip the normal
    -- priority re-evaluation entirely, so a higher-priority enemy becoming
    -- visible elsewhere can't steal the lock. Only falls through to normal
    -- selection once the locked target dies or line of sight is fully lost
    -- (not just its current zone, any zone).
    if cached_settings.enable_hard_lock and aim_target_state.last_unit then
        local health_ext = ScriptUnit_has_extension(aim_target_state.last_unit, "health_system")
        local locked_alive = health_ext and health_ext:is_alive()
        if locked_alive then
            local locked_breed_name = _unit_breed_name[aim_target_state.last_unit]
            local locked_zones = (locked_breed_name and BREED_AIM_ZONES[locked_breed_name]) or default_zones
            local visible, resolved_zone = Ballistics.can_see_aim_target(aim_target_state.last_unit, player, shooting_pos, locked_zones)
            if visible then
                aim_target_state.last_zone = resolved_zone
                aim_target_state.last_zone_blocked_frames = 0
                aim_target_state.has_target = true
                Ballistics.look_at_aim_target(aim_target_state.last_unit, resolved_zone, player, shooting_pos, player_unit, dt, force_smooth)
                return
            end
        end
        -- Locked target dead or fully out of sight -- release the lock and
        -- fall through to normal priority selection below.
        aim_target_state.last_unit = nil
        aim_target_state.last_zone = nil
        aim_target_state.last_zone_blocked_frames = 0
    end

    local enemies, enemy_count = get_all_enemies(camera_forward)
    for i = 1, enemy_count do
        local enemy = enemies[i]
        if not fov_check_enabled or is_in_fov(enemy.unit, shooting_pos, camera_forward, min_dot) then
            if cached_settings.enable_weakspot_debug_scan then
                debug_scan_weakspots(enemy.unit, enemy.breed_name)
            end
            local zones = (enemy.breed_name and BREED_AIM_ZONES[enemy.breed_name]) or default_zones

            local visible, resolved_zone = Ballistics.can_see_aim_target(enemy.unit, player, shooting_pos, zones)
            local has_lock = aim_target_state.last_unit == enemy.unit and aim_target_state.last_zone ~= nil

            if visible then
                -- Determine priority indices (lower index = higher priority in zones list).
                local new_idx = #zones + 1
                for k = 1, #zones do
                    if zones[k] == resolved_zone then new_idx = k; break end
                end
                local lock_idx = #zones + 1
                if has_lock then
                    for k = 1, #zones do
                        if zones[k] == aim_target_state.last_zone then lock_idx = k; break end
                    end
                end

                if has_lock and new_idx > lock_idx and aim_target_state.last_zone_blocked_frames < ZONE_GRACE_FRAMES then
                    aim_target_state.last_zone_blocked_frames = aim_target_state.last_zone_blocked_frames + 1
                    aim_target_state.has_target = true
                    Ballistics.look_at_aim_target(enemy.unit, aim_target_state.last_zone, player, shooting_pos, player_unit, dt, force_smooth)
                    return
                end
                -- Accept resolved_zone: same/higher-priority zone, grace expired, or no lock.
                if aim_target_state.last_unit ~= enemy.unit then
                    -- Nouvelle cible : réinitialiser le smooth depuis l'orientation actuelle
                    aim_target_state.smooth_yaw   = nil
                    aim_target_state.smooth_pitch = nil
                    aim_target_state.smooth_locked        = false
                end
                aim_target_state.last_unit = enemy.unit
                aim_target_state.last_zone = resolved_zone
                aim_target_state.last_zone_blocked_frames = 0
                aim_target_state.has_target = true
                Ballistics.look_at_aim_target(enemy.unit, resolved_zone, player, shooting_pos, player_unit, dt, force_smooth)
                return
            elseif has_lock and aim_target_state.last_zone_blocked_frames < ZONE_GRACE_FRAMES then
                aim_target_state.last_zone_blocked_frames = aim_target_state.last_zone_blocked_frames + 1
                aim_target_state.has_target = true
                Ballistics.look_at_aim_target(enemy.unit, aim_target_state.last_zone, player, shooting_pos, player_unit, dt, force_smooth)
                return
            end
        end
    end

    aim_target_state.last_unit = nil
    aim_target_state.last_zone = nil
    aim_target_state.last_zone_blocked_frames = 0
    -- Garder aim_target_state.smooth_yaw/pitch pour repartir de la bonne position
    aim_target_state.has_target = false
end


local function is_reticle_on_enemy()
    local player = Managers.player:local_player(1)
    if not player or not player.player_unit then
        return false
    end

    local unit_data_ext = ScriptUnit_extension(player.player_unit, "unit_data_system")
    local first_person_component = unit_data_ext:read_component("first_person")
    local shooting_pos = first_person_component.position
    local shooting_rot = first_person_component.rotation
    local action_component = unit_data_ext:read_component("weapon_action")

    local ray_rotation = shooting_rot
    local max_distance = 150

    if action_component then
        local weapon_template = WeaponTemplate.current_weapon_template(action_component)
        if weapon_template then
            -- Apply recoil and sway like action_shoot.lua does
            local recoil_component = unit_data_ext:read_component("recoil")
            local sway_component = unit_data_ext:read_component("sway")
            local movement_state_component = unit_data_ext:read_component("movement_state")
            local locomotion_component = unit_data_ext:read_component("locomotion")
            local inair_state_component = unit_data_ext:read_component("inair_state")

            if recoil_component and sway_component and movement_state_component then
                local weapon_extension = ScriptUnit_extension(player.player_unit, "weapon_system")
                if weapon_extension then
                    local recoil_template = weapon_extension:recoil_template()
                    local sway_template = weapon_extension:sway_template()

                    if recoil_template then
                        ray_rotation = Recoil.apply_weapon_recoil_rotation(recoil_template, recoil_component, movement_state_component, locomotion_component, inair_state_component, ray_rotation)
                    end

                    if sway_template then
                        ray_rotation = Sway.apply_sway_rotation(sway_template, sway_component, ray_rotation)
                    end
                end
            end

            if weapon_template.hit_scan_template and weapon_template.hit_scan_template.range then
                max_distance = weapon_template.hit_scan_template.range
            end
        end
    end

    local direction = Quaternion_forward(ray_rotation)

    local physics_world = World_physics_world(Application_main_world())
    local hits = PhysicsWorld_raycast(physics_world, shooting_pos, direction, max_distance, "all", "collision_filter", "filter_player_character_shooting_raycast")

    if not hits or #hits == 0 then
        return false
    end

    local weakspot_only = cached_settings.triggerbot_weakspot_only
    local respect_priority = cached_settings.triggerbot_respect_priority
    -- Tracks the first enemy unit the ray intersects (used by weakspot_only to prevent
    -- "looking through" one enemy's body to find a weakspot on the unit behind it).
    local weakspot_first_unit = nil

    for i = 1, #hits do
        local hit = hits[i]
        if hit then
            local actor = hit[4]
            local result = Ballistics.classify_los_hit(actor, player.player_unit, nil, nil)

            if result == "blocked" then
                return false
            elseif result == "hit" then
                local hit_unit = Actor_unit(actor)
                if not ScriptUnit_has_extension(hit_unit, "health_system") then
                    -- Solid non-health unit (prop, env piece) blocks the ray.
                    return false
                end
                local health_ext = ScriptUnit_extension(hit_unit, "health_system")
                if not health_ext:is_alive() then
                    -- Dead body (not yet ragdolled) blocks the ray.
                    return false
                end
                local breed = Breed.unit_breed_or_nil(hit_unit)
                if not breed or Breed.is_player(breed) or breed.name:find("hazard") then
                    -- Friendly or non-targetable unit blocks the ray.
                    return false
                end

                if weakspot_only then
                    local zone_name = HitZone.get_name(hit_unit, actor)
                    if zone_name ~= HitZone.hit_zone_names.head and zone_name ~= HitZone.hit_zone_names.weakspot then
                        -- Wrong zone on a valid enemy: the head actor may be a
                        -- separate hit slightly further along the same unit.
                        -- If a different enemy unit is in the way, it blocks the shot.
                        if weakspot_first_unit and hit_unit ~= weakspot_first_unit then
                            return false
                        end
                        weakspot_first_unit = hit_unit
                        goto continue_hit_loop
                    end
                    -- Correct zone, but reject if it belongs to a different enemy than
                    -- the first non-weakspot unit encountered on this ray.
                    if weakspot_first_unit and hit_unit ~= weakspot_first_unit then
                        return false
                    end
                end

                local breed_name = breed.name
                if respect_priority and get_breed_priority(breed_name, hit_unit) == 0 then
                    -- Low-priority enemy physically blocks the ray.
                    return false
                end
                if DAEMONHOST_BREEDS[breed_name] and get_daemonhost_priority(hit_unit, 1) == 0 then
                    return false
                end
                if POXBURSTER_BREEDS[breed_name] and not is_poxburster_safe_to_target(hit_unit) then
                    return false
                end
                -- Hold fire on an enemy already carrying enough toxin to
                -- finish it -- the aim override skips these, so the triggerbot
                -- shouldn't keep dumping rounds into one just because the
                -- reticle happens to be on it. Unlike the aim side there's no
                -- "unless it's the only target left" fallback here: this only
                -- suppresses shooting, it never prevents the player from
                -- firing manually, so failing toward not wasting ammo is safe.
                if cached_settings.prioritize_toxined_targets and wielding_needle_pistol() then
                    local stacks, stack_template = get_toxin_stacks(hit_unit)
                    if stacks then
                        local threshold = cached_settings.toxin_ignore_at_stacks or 15
                        if cached_settings.toxin_auto_lethal_stacks then
                            threshold = toxin_lethal_stacks(hit_unit, breed, health_ext,
                                cached_settings.toxin_auto_safety_margin or 10, stack_template) or threshold
                        end
                        if stacks >= threshold then
                            return false
                        end
                    end
                end

                return true
            end
        end

        ::continue_hit_loop::
    end

    return false
end

-- Exports needed by gambits.lua's own remaining code: fixed_update calls
-- auto_aim_priority_targets every tick, the set_deps call to melee_defense.lua
-- now sources is_reticle_on_enemy from here (its implementation moved), and
-- mod._debug_psyker_check (a standalone diagnostic left in gambits.lua) calls
-- get_breed_priority/is_psyker_marked directly.
-- True when this unit already carries enough toxin that shooting it is wasted.
-- Same rule the aim-priority pass uses to flag an enemy toxin_saturated, but
-- callable for a single unit.
--
-- Needed because the triggerbot has two fire paths (melee_defense.lua's
-- can_fire) and only ONE of them consults is_reticle_on_enemy: with Raycast
-- Mode off it fires purely on aim_target_state.has_target, so the toxin
-- hold-fire check living inside is_reticle_on_enemy never ran. That mattered
-- doubly because the aim pass deliberately keeps a saturated enemy selected
-- when nothing else is available (so aim never goes inert) -- which meant
-- has_target stayed true and the triggerbot kept emptying the magazine into a
-- target that was already dead on its feet.
M.is_toxin_saturated = function(unit)
    if not cached_settings.prioritize_toxined_targets then
        return false
    end
    if not unit or not Unit.alive(unit) then
        return false
    end
    if not wielding_needle_pistol() then
        return false
    end

    local stacks, stack_template = get_toxin_stacks(unit)
    if not stacks then
        return false
    end

    local threshold = cached_settings.toxin_ignore_at_stacks or 15
    if cached_settings.toxin_auto_lethal_stacks then
        local health_extension = ScriptUnit_has_extension(unit, "health_system")
        local unit_data_ext = ScriptUnit_has_extension(unit, "unit_data_system")
        local breed = unit_data_ext and unit_data_ext:breed()
        if health_extension and breed then
            threshold = toxin_lethal_stacks(unit, breed, health_extension,
                cached_settings.toxin_auto_safety_margin or 10, stack_template) or threshold
        end
    end

    return stacks >= threshold
end

M.auto_aim_priority_targets = auto_aim_priority_targets
M.is_reticle_on_enemy = is_reticle_on_enemy
M.get_breed_priority = get_breed_priority
M.is_psyker_marked = is_psyker_marked

return M
