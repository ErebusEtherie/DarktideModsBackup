-- FILE: ballistics.lua
-- Projectile physics, aim-lead/latency compensation, spread/crit prediction,
-- weapon fire-mode detection, and line-of-sight target visibility. Split out
-- of gambits.lua -- same reasoning and mechanism as
-- melee_defense.lua's own header (each io_dofile'd file is its own Lua
-- chunk with its own independent 200-local budget).
local mod = get_mod("darktide-lua-gambits")

-- Game-source requires moved outright -- only this module used them, so
-- gambits.lua no longer needs its own copies.
local Health = require("scripts/utilities/health")
local Suppression = require("scripts/utilities/attack/suppression")
local WeaponMovementState = require("scripts/extension_systems/weapon/utilities/weapon_movement_state")
local CriticalStrike = require("scripts/utilities/attack/critical_strike")
local DamageProfile = require("scripts/utilities/attack/damage_profile")
local DamageCalculation = require("scripts/utilities/attack/damage_calculation")
local PowerLevelSettings = require("scripts/settings/damage/power_level_settings")
local BuffSettings = require("scripts/settings/buff/buff_settings")

-- Duplicated (not moved) -- gambits.lua still needs its own copies for
-- unrelated code. require() caches by path, so this is a cheap lookup, not
-- a re-parse.
local HitZone = require("scripts/utilities/attack/hit_zone")
local Breed = require("scripts/utilities/breed")
local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

-- Engine aliases moved outright (only used in this module).
local math_max = math.max
local math_min = math.min
local math_sin = math.sin
local math_tan = math.tan
local Vector3_length = Vector3.length
local Vector3_cross = Vector3.cross
local Actor_world_bounds = Actor.world_bounds
local PI_2 = math.pi * 2

-- Engine aliases duplicated -- still needed elsewhere in gambits.lua too.
local math_abs = math.abs
local math_asin = math.asin
local math_atan2 = math.atan2
local math_cos = math.cos
local Vector3_normalize = Vector3.normalize
local ScriptUnit_has_extension = ScriptUnit.has_extension
local ScriptUnit_extension = ScriptUnit.extension
local Unit_node = Unit.node
local Unit_world_position = Unit.world_position
local Actor_unit = Actor.unit
local PhysicsWorld_raycast = PhysicsWorld.raycast
local World_physics_world = World.physics_world
local Application_main_world = Application.main_world
local Quaternion_forward = Quaternion.forward
local HALF_PI = math.pi / 2

local M = {}

-- Filled in by M.set_deps(), called once from gambits.lua right after
-- io_dofile loads this module. cached_settings is gambits.lua's live
-- settings cache; aim_target_state is the aim-priority system's own
-- smooth-yaw/pitch/lock state, which look_at_aim_target reads and writes
-- directly (not just as a passed argument). Forward-declared so every
-- function below closes over the same upvalue cell.
local cached_settings
local aim_target_state

M.set_deps = function(deps)
    cached_settings = deps.cached_settings
    aim_target_state = deps.aim_target_state
end

local SPREAD_DEFAULT_MIN_RATIO = 0.25
local SPREAD_DEFAULT_RANDOM_RATIO = 0.75
local SPREAD_DEFAULT_FIRST_SHOT_MIN_RATIO = 0.25
local SPREAD_DEFAULT_FIRST_SHOT_RANDOM_RATIO = 0.4
local SPREAD_DEFAULT_MAX_YAW_DELTA = 2
local SPREAD_DEFAULT_MAX_PITCH_DELTA = 3

-- Deterministically predict the spread offset that randomized_spread will apply
-- on the next shot.  Reads component data directly via read_component to avoid
-- accessing write-handle fields outside the spread system's update phase.
-- Returns the offset quaternion (pitch_rot * yaw_rot), or nil when no spread
-- template is active.
local function predict_spread_offset(player_unit)
    local weapon_ext = ScriptUnit_has_extension(player_unit, "weapon_system")
    if not weapon_ext then
        return nil
    end

    local spread_template = weapon_ext:spread_template()
    if not spread_template then
        return nil
    end

    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    local movement_state = unit_data_ext:read_component("movement_state")
    local locomotion = unit_data_ext:read_component("locomotion")
    local inair_state = unit_data_ext:read_component("inair_state")
    local weapon_movement_state = WeaponMovementState.translate_movement_state_component(movement_state, locomotion, inair_state)
    local spread_settings = spread_template[weapon_movement_state]

    if not spread_settings then
        return nil
    end

    local rs = spread_settings.randomized_spread or {}
    local spread_control = unit_data_ext:read_component("spread_control")
    local spread = unit_data_ext:read_component("spread")
    local shooting_status = unit_data_ext:read_component("shooting_status")
    local suppression = unit_data_ext:read_component("suppression")

    local buff_ext = ScriptUnit_extension(player_unit, "buff_system")
    local spread_modifier = buff_ext:stat_buffs().spread_modifier or 1
    local current_pitch = spread.pitch * spread_modifier
    local current_yaw = spread.yaw * spread_modifier

    current_pitch, current_yaw = Suppression.apply_suppression_offsets_to_spread(suppression, current_pitch, current_yaw)

    local first_shot = shooting_status.num_shots == 0
    local min_ratio = first_shot and (rs.first_shot_min_ratio or SPREAD_DEFAULT_FIRST_SHOT_MIN_RATIO) or (rs.min_ratio or SPREAD_DEFAULT_MIN_RATIO)
    local random_ratio = first_shot and (rs.first_shot_random_ratio or SPREAD_DEFAULT_FIRST_SHOT_RANDOM_RATIO) or (rs.random_ratio or SPREAD_DEFAULT_RANDOM_RATIO)

    local seed = spread_control.seed
    local previous_yaw = spread_control.previous_yaw_offset
    local previous_pitch = spread_control.previous_pitch_offset

    local random_value
    seed, random_value = math.next_random(seed)
    local multiplier = min_ratio + random_ratio * random_value

    seed, random_value = math.next_random(seed)
    local roll = random_value * PI_2
    local yaw_offset = math_sin(roll) * current_yaw * multiplier
    local pitch_offset = math_cos(roll) * current_pitch * multiplier

    if first_shot then
        previous_yaw = yaw_offset
        previous_pitch = pitch_offset
    end

    -- Replicate _rotation_from_offset (confirmed against the real source,
    -- player_unit_weapon_spread_extension.lua): the game's lerp ratio is
    -- min(max_delta, 1) -- it does NOT divide by the offset difference.
    -- Since the default max deltas are 2 (yaw) and 3 (pitch), the ratio is
    -- simply 1 and each shot applies its new offset in full; only a template
    -- that explicitly sets max_*_delta below 1 ever lerps partially. The old
    -- "max_delta / diff" replica smoothed large shot-to-shot spread changes
    -- that the real game applies instantly, so the compensation undershot
    -- exactly on the shots where spread jumped the most.
    local max_yaw_delta = rs.max_yaw_delta or SPREAD_DEFAULT_MAX_YAW_DELTA
    local yaw_diff = math_abs(previous_yaw - yaw_offset)
    local yaw_t = yaw_diff == 0 and 1 or math_min(max_yaw_delta, 1)
    local lerped_yaw = math.lerp(previous_yaw, yaw_offset, yaw_t)
    local yaw_rot = Quaternion(Vector3.up(), math.degrees_to_radians(lerped_yaw))

    local max_pitch_delta = rs.max_pitch_delta or SPREAD_DEFAULT_MAX_PITCH_DELTA
    local pitch_diff = math_abs(previous_pitch - pitch_offset)
    local pitch_t = pitch_diff == 0 and 1 or math_min(max_pitch_delta, 1)
    local lerped_pitch = math.lerp(previous_pitch, pitch_offset, pitch_t)
    local pitch_rot = Quaternion(Vector3.right(), math.degrees_to_radians(lerped_pitch))

    -- final = input * pitch * yaw  =>  offset = pitch * yaw
    return Quaternion.multiply(pitch_rot, yaw_rot)
end

-- Fallback constants for Surgical (chance_based_on_aim_time) prediction.
-- Real values are read from the buff template at runtime; see predict_crit_wait.
local SURGICAL_MAX_STACKS_FALLBACK = 10
local SURGICAL_CHANCE_PER_STEP_FALLBACK = 0.05

-- Delegates to CriticalStrike.is_critical_strike, which lazy-requires
-- PseudoRandomDistribution at runtime (when NetworkConstants is available).
-- On the first call we probe with pcall; if it succeeds we replace ourselves
-- with a zero-overhead direct call; if it fails we fall back to always-false
-- (safe: predict_crit_wait will fire immediately rather than waiting).
local prd_would_crit
local function _prd_direct(chance, state, seed)
    return (CriticalStrike.is_critical_strike(chance, state, seed))
end
local function _prd_fallback()
    return false
end
local function _prd_probe(chance, state, seed)
    local ok, result = pcall(CriticalStrike.is_critical_strike, chance, state, seed)
    if ok then
        prd_would_crit = _prd_direct
        return result
    end
    prd_would_crit = _prd_fallback
    return false
end
prd_would_crit = _prd_probe


-- Estimates normal damage per hit against target_unit using
-- the current weapon's damage profile and the target's armor type.
-- Returns nil when the required data is unavailable.
local function _estimate_shot_damage(player_unit, target_unit)
    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    if not unit_data_ext then return nil end

    local weapon_action_comp = unit_data_ext:read_component("weapon_action")
    if not weapon_action_comp then return nil end

    local weapon_template = WeaponTemplate.current_weapon_template(weapon_action_comp)
    if not weapon_template or not weapon_template.actions then return nil end

    -- Prefer the zoomed (ADS) shoot action; fall back to hip-fire
    local actions = weapon_template.actions
    local shoot_action = actions.action_shoot_zoomed or actions.action_shoot_hip
    if not shoot_action then return nil end

    local fire_config = shoot_action.fire_configuration
    if not fire_config then return nil end

    local hst = fire_config.hit_scan_template
    local damage_profile = hst and hst.damage and hst.damage.impact
                           and hst.damage.impact.damage_profile
    if not damage_profile or not damage_profile.targets then return nil end

    local power_level = (hst and hst.power_level) or PowerLevelSettings.default_power_level

    local breed = Breed.unit_breed_or_nil(target_unit)
    local armor_type = (breed and breed.armor_type) or "unarmored"

    local target_settings = damage_profile.targets[1] or damage_profile.targets.default_target
    if not target_settings then return nil end

    local lerp_values = DamageProfile.lerp_values(damage_profile, player_unit)

    local base_dmg = DamageCalculation.base_ui_damage(
        damage_profile, target_settings, power_level, nil, nil, lerp_values)
    if not base_dmg or base_dmg <= 0 then return nil end

    local adm_normal = DamageProfile.armor_damage_modifier(
        "attack", damage_profile, target_settings, lerp_values,
        armor_type, false, nil, false, 0)

    return base_dmg * adm_normal
end

-- Predicts whether the next shot will crit, and if not, whether waiting for
-- additional Surgical stacks (aim-time crit chance) can produce one.
--
-- Reads the critical_strike component's seed and prd_state, then simulates
-- the PRD flip_coin at increasing chance values (one per hypothetical
-- additional Surgical stack).
--
-- Returns:
--   "fire"          -- current chance already crits, or no Surgical / not
--                      aiming / waiting won't help; fire to advance the seed
--   "wait"          -- hold fire until the next Surgical stack produces a crit
local function predict_crit_wait(player_unit)
    local player = Managers.player:local_player(1)
    if not player or not player.player_unit then
        return "fire"
    end

    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    local buff_ext = ScriptUnit_extension(player_unit, "buff_system")

    -- Early-out: guaranteed or prevented crits
    if buff_ext:has_keyword("guaranteed_critical_strike") or
       buff_ext:has_keyword("guaranteed_ranged_critical_strike") then
        return "fire"
    end
    if buff_ext:has_keyword("prevent_critical_strike") then
        return "fire"
    end

    local critical_strike_comp = unit_data_ext:read_component("critical_strike")
    local seed = critical_strike_comp.seed
    local prd_state = critical_strike_comp.prd_state

    local weapon_ext = ScriptUnit_has_extension(player_unit, "weapon_system")
    if not weapon_ext then
        return "fire"
    end
    local weapon_handling_template = weapon_ext:weapon_handling_template() or {}

    -- Current crit chance (all active buffs including current Surgical stacks)
    local current_chance = CriticalStrike.chance(player, weapon_handling_template, true, false, false)
    local rounded = math.round_with_precision(current_chance, 2)

    -- Check if the next shot already crits at current chance
    if prd_would_crit(rounded, prd_state, seed) then
        return "fire"
    end

    -- Must be aiming to gain stacks
    local alternate_fire = unit_data_ext:read_component("alternate_fire")
    if not alternate_fire or not alternate_fire.is_active then
        return "fire"
    end

    -- Read current Surgical stack count and per-step constants from the buff.
    -- No buff found means the perk isn't equipped — fire immediately.
    local current_stacks = nil
    local max_steps = SURGICAL_MAX_STACKS_FALLBACK
    local chance_per_step = SURGICAL_CHANCE_PER_STEP_FALLBACK
    local buffs = buff_ext:buffs()
    for i = 1, #buffs do
        local buff = buffs[i]
        local name = buff:template().name
        if name and name:find("crit_chance_based_on_aim_time", 1, true) then
            current_stacks = buff:visual_stack_count()
            local tmpl = buff:template()
            -- Per-step crit chance: check template_override_data first (set per
            -- weapon tier/level), then fall back to the base template value.
            local crit_key = BuffSettings.stat_buffs.critical_strike_chance
            local ctx_override = buff._template_context and buff._template_context.template_override_data
            chance_per_step = (ctx_override and ctx_override.conditional_stat_buffs and ctx_override.conditional_stat_buffs[crit_key])
                           or (tmpl.conditional_stat_buffs and tmpl.conditional_stat_buffs[crit_key])
                           or SURGICAL_CHANCE_PER_STEP_FALLBACK
            -- Max visual steps: call min_max_step_func if present.
            if tmpl.min_max_step_func then
                local ok, _, m = pcall(tmpl.min_max_step_func, buff._template_data, buff._template_context)
                if ok and m then max_steps = m end
            end
            break
        end
    end

    if current_stacks == nil then
        return "fire"
    end

    -- Simulate each additional stack to see if any produces a crit
    for extra = 1, max_steps - current_stacks do
        local test_chance = math.clamp(current_chance + extra * chance_per_step, 0, 1)
        if prd_would_crit(math.round_with_precision(test_chance, 2), prd_state, seed) then
            -- Need extra more stacks; check if waiting is damage-efficient
            if aim_target_state.last_unit then
                local health_ext = ScriptUnit_has_extension(aim_target_state.last_unit, "health_system")
                if health_ext and health_ext:is_alive() then
                    local hp = health_ext:current_health()
                    local n_dmg = _estimate_shot_damage(player_unit, aim_target_state.last_unit)
                    if n_dmg and n_dmg > 0 then
                        local breed = Breed.unit_breed_or_nil(aim_target_state.last_unit)
                        local armor_type = breed and breed.armor_type
                        -- For carapace (super_armor, base ADM=0→crit floors at 0.25) and flak
                        -- (armored, base ADM=0.5, crit adds finesse ~1.5x), crits are valuable
                        -- enough that we only skip the wait if a single normal shot already kills.
                        local bypass_shots = (armor_type == "super_armor" or armor_type == "armored") and 1 or 2
                        if math.ceil(hp / n_dmg) <= bypass_shots then
                            return "fire"
                        end
                    end
                end
            end

            return "wait"
        end
    end

    -- No reachable stack count produces a crit; fire to advance the seed
    return "fire"
end

-- Returns the world-space aim position for a zone descriptor, or nil if the
-- actor/node doesn't exist on this unit. Actor zones with a top_bias field
-- offset upward by (top_bias * z_half_extent) from the AABB center, placing
-- the aim point in the visible upper portion of the collision volume.
local function get_aim_position(unit, zone)
    if zone.type == "actor" then
        local actor = Unit.actor(unit, zone.name)
        if not actor then return nil end
        if zone.top_bias and Actor.is_dynamic(actor) then
            local center, half = Actor_world_bounds(actor)
            return Vector3(center.x, center.y, center.z + half.z * zone.top_bias)
        end
        return Actor.is_dynamic(actor) and Actor.center_of_mass(actor) or Actor.position(actor)
    else
        local node = Unit_node(unit, zone.name)
        if not node then return nil end
        return Unit_world_position(unit, node)
    end
end

-- Classifies a single raycast hit actor for LOS / enemy-detection purposes.
-- Handles the universal pre-checks shared by can_see_aim_target and
-- is_reticle_on_enemy so neither caller duplicates the logic.
--   enemy_unit     if non-nil, only a hit on this unit counts as "hit"; any
--                  other solid unit returns "blocked".
--   target_actor   only meaningful when enemy_unit is non-nil; when set the
--                  hit actor must also match exactly to return "hit".
-- Returns "skip", "blocked", or "hit".
local function classify_los_hit(actor, player_unit, enemy_unit, target_actor)
    if not actor then return "skip" end

    local hit_unit = Actor_unit(actor)
    if not hit_unit then
        return "blocked"
    end
    local zone_name = HitZone.get_name(hit_unit, actor)

    if zone_name == HitZone.hit_zone_names.afro then
        return "skip"
    end
    if zone_name == HitZone.hit_zone_names.shield or
       zone_name == HitZone.hit_zone_names.captain_void_shield then
        return "blocked"
    end
    if hit_unit == player_unit then
        return "skip"
    end
    if Health.is_ragdolled(hit_unit) then
        return "skip"
    end

    if enemy_unit then
        if hit_unit ~= enemy_unit then
            return "blocked"
        end
        if target_actor and actor ~= target_actor then
            return "blocked"
        end
    end

    return "hit"
end

-- Iterates the ordered zones list and returns (true, zone) for the first zone
-- with an unobstructed line of sight from shooting_pos, or (false, nil).
local function can_see_aim_target(enemy_unit, player, shooting_pos, zones)
    local physics_world = World_physics_world(Application_main_world())
    for _, zone in ipairs(zones) do
        local aim_pos = get_aim_position(enemy_unit, zone)
        if not aim_pos then
            goto next_zone
        end

        -- For actor zones pre-fetch the exact actor so we can confirm LOS by
        -- actor identity. This avoids relying on hit_zone_names enums which may
        -- not contain breed-specific zone names (e.g. BoN "tongue").
        local target_actor = zone.type == "actor" and Unit.actor(enemy_unit, zone.name) or nil

        do
            local dir = aim_pos - shooting_pos
            local dist = Vector3_length(dir)
            dir = Vector3_normalize(dir)

            local hits = PhysicsWorld_raycast(physics_world, shooting_pos, dir, dist, "all", "collision_filter", "filter_player_character_shooting_raycast")

            if not hits then
                return true, zone
            end

            local blocked = false
            for i = 1, #hits do
                local result = classify_los_hit(hits[i][4], player.player_unit, enemy_unit, target_actor)
                if result == "hit" then
                    return true, zone
                elseif result == "blocked" then
                    blocked = true
                    break
                end
            end

            if not blocked then
                return true, zone
            end
        end

        ::next_zone::
    end
    return false, nil
end

local function smooth_step(delta, max_delta, ease_window)
    local dist = math_abs(delta)
    if dist < 0.00001 then return 0 end
    local window = max_delta * ease_window
    local t = math.clamp(dist / window, 0, 1)
    local ease = t * t * (3 - 2 * t)
    local step = math.clamp(ease * max_delta * 2, 0.00001, dist)
    return (delta > 0 and step or -step)
end


-- Throttle for the fire-mode debug print below: log once per distinct weapon
-- template, not on every single shot.
local _debug_logged_template = {}

local function get_weapon_fire_mode(weapon_template, is_ads)
    if not weapon_template or not weapon_template.actions then
        return "full_auto"
    end

    local shoot_action
    if is_ads then
        shoot_action = weapon_template.actions.action_shoot_zoomed or
                       weapon_template.actions.action_zoom_shoot_charged or
                       weapon_template.actions.action_shoot_zoomed_start
    else
        shoot_action = weapon_template.actions.action_shoot_hip or
                       weapon_template.actions.action_shoot_hip_charged or
                       weapon_template.actions.action_shoot_hip_start or
                       weapon_template.actions.action_shoot or
                       weapon_template.actions.action_shoot_charged
    end

    -- Fallback for weapons using non-standard action names -- confirmed real:
    -- the Force Staff's basic left-click shot is named "rapid_left", none of
    -- the names above, so it was never found here at all and silently fell
    -- through to "full_auto" -- meaning the triggerbot tried to hold the
    -- button down continuously on a weapon that actually needs a fresh press
    -- per shot, explaining why it wasn't firing correctly. Scans every action
    -- for a recognized shoot-kind instead, same approach already proven safe
    -- for projectile detection. Only runs when the standard names above found
    -- nothing, so it can't change behavior for any weapon already working.
    if not shoot_action then
        for _, action in pairs(weapon_template.actions) do
            if action.kind == "shoot_projectile" or action.kind == "spawn_projectile" or action.kind == "shoot_hit_scan" then
                local input_name = action.start_input or action.input_entry
                if input_name and input_name:find("shoot", 1, true) then
                    shoot_action = action
                    break
                end
                shoot_action = shoot_action or action
            end
        end
    end

    if not shoot_action then
        if mod:get("gambits_debug_fire_mode") and not _debug_logged_template[weapon_template] then
            _debug_logged_template[weapon_template] = true
            mod:echo("[fire_mode_dbg] shoot_action=nil -> result=full_auto")
        end
        return "full_auto"
    end

    local result
    local specific_key, input_check
    if shoot_action.kind == "charge_ammo" then
        result = "charge"
    else
        -- Resolve the SPECIFIC action_inputs entry tied to this shoot action via
        -- its own input_entry/start_input field (same resolution pattern already
        -- proven for parry/power-special detection), rather than scanning every
        -- entry indiscriminately -- a broad scan previously misclassified
        -- Infantry Autogun and the Helbore as semi_auto, because some unrelated
        -- action on those weapons (reload/wield/inspect etc.) also happened to
        -- use a "_pressed" input, even though their actual shoot action doesn't.
        -- The plasma gun's shoot action has neither input_entry nor start_input
        -- set (confirmed directly from real debug data), so that field-based
        -- resolution doesn't work for it. Instead, scan only action_inputs keys
        -- containing "shoot" -- narrow enough to exclude wield/reload/inspect/
        -- vent/brace (the exact cross-contamination that broke Infantry Autogun
        -- and the Helbore last time), but broad enough to catch non-standard
        -- names like "shoot_braced" without needing an exact hardcoded match.
        local action_inputs = weapon_template.action_inputs
        if action_inputs then
            specific_key = shoot_action.input_entry or shoot_action.start_input
            input_check = (is_ads and action_inputs.zoom_shoot)
                       or (specific_key and action_inputs[specific_key])
                       or action_inputs.shoot_pressed
            local resolved_via_targeted = input_check and input_check.input_sequence
            if resolved_via_targeted then
                for _, input_seq in ipairs(input_check.input_sequence) do
                    if input_seq.input and (input_seq.input == "action_one_pressed" or input_seq.input:find("_pressed")) then
                        result = "semi_auto"
                        break
                    end
                end
            end
            -- Only fall back to the broad "any shoot-named entry" scan when the
            -- targeted resolution above found genuinely NOTHING to examine, not
            -- whenever it examined a real entry and determined "not semi_auto".
            -- Verified with the Spearhead Boltgun: the targeted path
            -- correctly resolves hipfire to its own "shoot_pressed" entry (which
            -- uses action_one_hold, i.e. genuinely full_auto) -- but this loop,
            -- gated on `not result` instead of `not resolved_via_targeted`, used
            -- to run anyway and find the UNRELATED "zoom_shoot" entry (its key
            -- also contains "shoot") using action_one_pressed for ADS, wrongly
            -- overwriting the correct hip classification with "semi_auto". That
            -- silently broke hipfire triggerbot for this weapon (ADS worked by
            -- coincidence, since ADS actually IS semi_auto). Same root cause as
            -- the Infantry Autogun/Helbore bug this scan was already narrowed
            -- for once before -- the narrowing wasn't enough on its own.
            if not resolved_via_targeted then
                for key, ai in pairs(action_inputs) do
                    if key:find("shoot", 1, true) and ai.input_sequence then
                        for _, input_seq in ipairs(ai.input_sequence) do
                            if input_seq.input and (input_seq.input == "action_one_pressed" or input_seq.input:find("_pressed")) then
                                result = "semi_auto"
                                break
                            end
                        end
                    end
                    if result then break end
                end
            end
        end
        result = result or "full_auto"
    end

    if mod:get("gambits_debug_fire_mode") and not _debug_logged_template[weapon_template] then
        _debug_logged_template[weapon_template] = true
        local action_keys, input_keys = {}, {}
        for k in pairs(weapon_template.actions) do action_keys[#action_keys + 1] = k end
        if weapon_template.action_inputs then
            for k in pairs(weapon_template.action_inputs) do input_keys[#input_keys + 1] = k end
        end
        mod:echo(string.format(
            "[fire_mode_dbg] is_ads=%s shoot_action.kind=%s shoot_action.input_entry=%s shoot_action.start_input=%s resolved_key=%s -> result=%s actions=%s action_inputs=%s",
            tostring(is_ads),
            tostring(shoot_action.kind),
            tostring(shoot_action.input_entry),
            tostring(shoot_action.start_input),
            tostring(specific_key),
            result,
            table.concat(action_keys, ","),
            table.concat(input_keys, ",")
        ))
    end

    return result
end

local function get_current_weapon_info()
    local player = Managers.player:local_player_safe(1)
    if not player or not player.player_unit then
        return nil, "full_auto", false
    end

    local unit_data_ext = ScriptUnit_extension(player.player_unit, "unit_data_system")
    if not unit_data_ext then
        return nil, "full_auto", false
    end

    local weapon_action_component = unit_data_ext:read_component("weapon_action")
    if not weapon_action_component then
        return nil, "full_auto", false
    end

    local alternate_fire_component = unit_data_ext:read_component("alternate_fire")
    local is_ads = alternate_fire_component and alternate_fire_component.is_active or false

    local weapon_template = WeaponTemplate.current_weapon_template(weapon_action_component)

    if not weapon_template then
        return nil, "full_auto", is_ads
    end

    -- The weapon_action component's template_name can resolve to a GRENADE
    -- item, not just the player's actual equipped ranged/melee weapon --
    -- confirmed real from the game's own WeaponTemplate.is_grenade() helper,
    -- which exists specifically because grenade items share this same
    -- template lookup. Without this check, a grenade momentarily lingering in
    -- weapon_action_component got read as if it were the real equipped
    -- weapon, causing e.g. flash grenade ballistics to be applied while
    -- actually firing a completely unrelated hitscan pistol.
    if WeaponTemplate.is_grenade(weapon_template) then
        return nil, "full_auto", is_ads
    end

    return weapon_template, get_weapon_fire_mode(weapon_template, is_ads), is_ads
end

-- Real data confirmed from the game's own decompiled source (weapon actions
-- with kind == "shoot_projectile" reference a projectile_locomotion_template
-- name, resolved here for its real speed and gravity). Kept as a separate,
-- standalone resolver rather than folding into get_weapon_fire_mode, since
-- that function was already the source of several hard-won fixes this
-- session and touching it again for an unrelated feature isn't worth the risk.
local ProjectileLocomotionTemplates = require("scripts/settings/projectile_locomotion/projectile_locomotion_templates")

-- Resolves a physics table {speed, gravity, drag, offset_forward/right/up}
-- if the current weapon fires a real physical projectile, or nil if not
-- (hitscan, melee, or unresolvable).
-- gravity is used DIRECTLY as an acceleration (m/s^2) by the real
-- integrator (confirmed: scripts/extension_systems/locomotion/utilities/
-- projectile_integration.lua does "new_velocity += dt * gravity" with no
-- extra scaling) -- NOT a 0-1 multiplier against real-world 9.81.
--
-- Confirmed from real weapon data that projectile weapons are NOT
-- standardized: the missile launcher uses action name "action_shoot_hip",
-- kind "shoot_projectile", and a projectile_locomotion_template STRING needing
-- a lookup; the Voidblast Force Staff uses action name "rapid_left", kind
-- "spawn_projectile", and a projectile_template FIELD that's already a
-- resolved TABLE (not a string). Speed even lives in a different sub-table
-- between the two (trajectory_parameters.shoot.speed_maximal vs
-- spawn_projectile_parameters.initial_speed). Rather than hardcode one
-- weapon's convention (which is what broke this the first time), this scans
-- every action generically for either known projectile kind and checks both
-- known data shapes.
local PROJECTILE_ACTION_KINDS = { shoot_projectile = true, spawn_projectile = true }

-- Ability-slot actions (combat ability, grenade ability, pocketable) get
-- merged onto EVERY weapon's actions table regardless of which weapon is
-- actually equipped, since abilities are usable no matter what's in hand --
-- confirmed directly from a live action dump: a Laspistol (100% hitscan)
-- showed "grenade_ability_quick_flash_grenade=spawn_projectile" sitting right
-- alongside its own real "action_shoot_hip=shoot_hit_scan" entry. Scanning
-- indiscriminately picked up the equipped grenade ability's data and applied
-- it as if it were the gun's own ballistics. These prefixes must be skipped.
local ABILITY_ACTION_NAME_PREFIXES = { "combat_ability", "grenade_ability", "pocketable_ability" }

local function is_ability_slot_action(action_name)
    for _, prefix in ipairs(ABILITY_ACTION_NAME_PREFIXES) do
        if action_name:sub(1, #prefix) == prefix then
            return true
        end
    end
    return false
end

-- Physics parameters are immutable per weapon template, so the resolved
-- result is cached (weak-keyed so swapped-out templates can be collected;
-- false is cached for "not a projectile weapon" so hitscan weapons don't
-- rescan their whole actions table every frame either).
local _projectile_physics_cache = setmetatable({}, { __mode = "k" })

local function _physics_from_action(shoot_action)
    if not shoot_action then return nil end

    local locomotion_template
    local template_name = shoot_action.projectile_locomotion_template
    if template_name then
        locomotion_template = ProjectileLocomotionTemplates[template_name]
    else
        -- Confirmed a third real convention on the Grenadier Gauntlet (and
        -- live-confirmed on the Rumbler's zoomed action): the projectile
        -- reference is nested inside a fire_configuration sub-table rather
        -- than being a direct field on the action itself.
        local projectile_template = shoot_action.projectile_template or
            (shoot_action.fire_configuration and shoot_action.fire_configuration.projectile)
        locomotion_template = projectile_template and projectile_template.locomotion_template
    end
    if not locomotion_template then return nil end

    local speed
    local offset_forward, offset_right, offset_up = 0, 0, 0
    local shoot_params = locomotion_template.trajectory_parameters and locomotion_template.trajectory_parameters.shoot
    if shoot_params then
        -- Confirmed from the game's AimProjectile.aim_parameters: it clamps
        -- speed_maximal UP to speed_initial before use, and with
        -- speed_charge_duration == 0 (true for every current projectile gun)
        -- the launch speed is exactly that clamped maximum. The old
        -- "speed_maximal or speed_initial" read inverted this for the
        -- missile launcher, whose template says speed_initial=76 /
        -- speed_maximal=24: the REAL launch speed is 76, but the old read
        -- returned 24 -- three times too slow, so lead and drop were both
        -- computed for a projectile far slower than the one actually fired.
        speed = math_max(shoot_params.speed_initial or 0, shoot_params.speed_maximal or 0)
        if speed <= 0 then speed = nil end
        -- Launch offset in the aim frame (right/forward/up), applied by the
        -- game at fire time (AimProjectile.aim_parameters rotates it by the
        -- shot rotation). The Thumper and Gauntlet spawn a full 1.5m in
        -- front of the camera, the missile launchers 0.5m -- ignoring this
        -- overestimated the flight distance and therefore the drop.
        offset_forward = shoot_params.offset_forward or 0
        offset_right = shoot_params.offset_right or 0
        offset_up = shoot_params.offset_up or 0
    end
    if not speed then
        local spawn_params = locomotion_template.spawn_projectile_parameters
        speed = spawn_params and spawn_params.initial_speed
        -- spawn_projectile path (ActionSpawnProjectile._fire_projectile):
        -- spawn_offset is a Vector3Box holding the same local right/forward/up
        -- offset convention as the shoot params above.
        local offset_box = spawn_params and spawn_params.spawn_offset
        if offset_box and offset_box.unbox then
            local ok, v = pcall(offset_box.unbox, offset_box)
            if ok and v then
                offset_right, offset_forward, offset_up = v.x, v.y, v.z
            end
        end
    end

    local integrator = locomotion_template.integrator_parameters
    local gravity_accel = (integrator and integrator.gravity) or 0

    -- air_drag coefficient, computed with the EXACT formula confirmed from
    -- scripts/extension_systems/locomotion/utilities/projectile_integration_data.lua
    -- (0.5 * drag_coefficient * cross-sectional area * air_density / mass).
    -- Confirmed via real weapon data that ignoring this is a serious error:
    -- the Ogryn Thumper's aimed shot needed ~4.8m of aim compensation at 40m
    -- range where the old no-drag formula only gave ~1.06m -- drag slows the
    -- real projectile enough that its true time-of-flight, and therefore its
    -- true drop, is far more than a no-drag estimate assumes.
    local air_drag = 0
    if integrator and integrator.drag_coefficient and integrator.drag_coefficient > 0 then
        local radius = integrator.radius or 0
        local mass = integrator.mass or 1
        local air_density = integrator.air_density or 0
        if mass > 0 then
            air_drag = 0.5 * integrator.drag_coefficient * (math.pi * radius * radius) * air_density / mass
        end
    end

    if not speed or speed <= 0 then return nil end

    return {
        speed = speed,
        gravity = gravity_accel,
        drag = air_drag,
        offset_forward = offset_forward,
        offset_right = offset_right,
        offset_up = offset_up,
    }
end

-- Hip-fire and ADS can fire DIFFERENT projectiles -- live-confirmed on the
-- Rumbler: action_shoot_hip fires ogryn_thumper_grenade at 95 m/s while
-- action_shoot_zoomed fires ogryn_thumper_grenade_aim at 105 m/s. The old
-- resolver took an is_ads parameter but never used it, and its scan stopped
-- at the first shoot-input action found (always the hip one), so ADS drop
-- was computed ~20% long at range. Actions are classified by "zoom" in the
-- action name; within each class an action whose own input mentions "shoot"
-- is preferred (same heuristic already proven safe for fire-mode detection).
local function _build_projectile_physics(weapon_template)
    if not weapon_template.actions then return nil end

    local hip_action, hip_shootish, ads_action, ads_shootish
    for action_name, action in pairs(weapon_template.actions) do
        if PROJECTILE_ACTION_KINDS[action.kind] and not is_ability_slot_action(action_name) then
            local input_name = action.start_input or action.input_entry
            local shootish = (input_name and input_name:find("shoot", 1, true)) and true or false
            if action_name:find("zoom", 1, true) then
                if not ads_action or (shootish and not ads_shootish) then
                    ads_action, ads_shootish = action, shootish
                end
            else
                if not hip_action or (shootish and not hip_shootish) then
                    hip_action, hip_shootish = action, shootish
                end
            end
        end
    end

    local hip_phys = _physics_from_action(hip_action)
    local ads_phys = _physics_from_action(ads_action)
    if not hip_phys and not ads_phys then return nil end

    -- Weapons with only one projectile mode (staves, or hitscan-when-zoomed
    -- hybrids) fall back to whichever mode resolved.
    return {
        hip = hip_phys or ads_phys,
        ads = ads_phys or hip_phys,
    }
end

-- Returns the physics table for the current weapon's projectile in the given
-- fire mode, or nil for hitscan/melee/unresolvable weapons. Called at least
-- twice per frame while aiming, hence the cache.
local function get_projectile_physics(weapon_template, is_ads)
    if not weapon_template then return nil end
    local cached = _projectile_physics_cache[weapon_template]
    if cached == nil then
        cached = _build_projectile_physics(weapon_template) or false
        _projectile_physics_cache[weapon_template] = cached
    end
    if not cached then return nil end
    return is_ads and cached.ads or cached.hip
end

-- Simulates the projectile's flight (matching the real game's own
-- Velocity-Verlet-style integrator formula, confirmed from
-- projectile_integration.lua) for a given launch pitch, returning the height
-- (relative to launch) at the moment it crosses the given horizontal
-- distance, plus the time that took. Returns nil if it never reaches that
-- distance within max_time (out of range at this angle/speed).
local function simulate_projectile_height_at_distance(target_dist, speed, pitch, gravity, drag, dt_step, max_time)
    local pos_x, pos_z = 0, 0
    local vel_x = speed * math_cos(pitch)
    local vel_z = speed * math_sin(pitch)
    -- The game initializes integration_data.acceleration to Vector3.zero()
    -- (confirmed: projectile_integration_data.lua), so the real first step
    -- has no gravity/drag in its position term. Starting from zero here
    -- keeps the simulated first step identical instead of half a step ahead.
    local acc_x, acc_z = 0, 0
    local t = 0
    while t < max_time do
        local old_ax, old_az = acc_x, acc_z
        local new_x = pos_x + dt_step * vel_x + dt_step * dt_step * 0.5 * acc_x
        local new_z = pos_z + dt_step * vel_z + dt_step * dt_step * 0.5 * acc_z

        if new_x >= target_dist then
            local frac = (target_dist - pos_x) / (new_x - pos_x)
            return pos_z + frac * (new_z - pos_z), t + frac * dt_step
        end

        if drag > 0 then
            local spd = math.sqrt(vel_x * vel_x + vel_z * vel_z)
            acc_x = -drag * spd * vel_x
            acc_z = -drag * spd * vel_z - gravity
        else
            acc_x = 0
            acc_z = -gravity
        end
        vel_x = vel_x + dt_step * 0.5 * (old_ax + acc_x)
        vel_z = vel_z + dt_step * 0.5 * (old_az + acc_z)
        pos_x, pos_z = new_x, new_z
        t = t + dt_step
    end
    return nil, nil
end

-- Finds the launch pitch (elevation angle) that hits a target at the given
-- horizontal distance and height difference. Weapons without drag get an
-- exact closed-form solution; only the drag weapons (Thumper/Gauntlet
-- family) need the bisection search over the simulated flight, since drag
-- makes a closed-form solution impossible. The sim timestep matches the
-- game's ~60Hz frame integration -- affordable now that the drag-free
-- weapons no longer run the simulation at all, and the integrator's
-- half-step gravity lag (from its zero initial acceleration) scales with
-- dt, so matching dt reproduces the real flight more closely than the old
-- coarser 0.03 step did.
local PROJECTILE_SIM_DT = 1 / 60
local PROJECTILE_SIM_MAX_TIME = 3
local PROJECTILE_SIM_ITERATIONS = 10

-- Closed-form ballistic solution for drag-free projectiles. The game's
-- Velocity-Verlet integrator is exact for constant acceleration, so for
-- weapons with zero drag (both missile launchers and the force staves --
-- everything except the Thumper/Gauntlet family) this matches the real
-- flight without any simulation loop at all. Picks the low arc, same as a
-- player would.
local function solve_pitch_analytic(target_dist, target_height, speed, gravity)
    if gravity < 0.001 then
        local pitch = math.atan(target_height / target_dist)
        local dist_3d = math.sqrt(target_dist * target_dist + target_height * target_height)
        return pitch, dist_3d / speed
    end
    local v2 = speed * speed
    local disc = v2 * v2 - gravity * (gravity * target_dist * target_dist + 2 * target_height * v2)
    if disc < 0 then
        return nil, nil -- genuinely out of range at this speed
    end
    local pitch = math.atan((v2 - math.sqrt(disc)) / (gravity * target_dist))
    return pitch, target_dist / (speed * math_cos(pitch))
end

local function solve_projectile_pitch(target_dist, target_height, speed, gravity, drag)
    if target_dist <= 0 then return 0, 0 end
    if drag <= 0 then
        return solve_pitch_analytic(target_dist, target_height, speed, gravity)
    end

    -- Symmetric range covering roughly +-80 degrees. The old range
    -- (-0.3 to 1.0, i.e. -17 to +57 degrees) was heavily asymmetric and
    -- confirmed broken for real cases: a target 15m below over 10m
    -- horizontal distance needs -56 degrees, but the old lower bound
    -- couldn't search past -17 degrees and got stuck there -- aiming far
    -- too high relative to the real target. Kept short of +-90 to avoid
    -- the tan() singularity there.
    local low, high = -1.4, 1.4
    local best_pitch, best_time

    for _ = 1, PROJECTILE_SIM_ITERATIONS do
        local pitch = (low + high) * 0.5
        local height, flight_time = simulate_projectile_height_at_distance(target_dist, speed, pitch, gravity, drag, PROJECTILE_SIM_DT, PROJECTILE_SIM_MAX_TIME)
        if not height then
            -- This angle doesn't reach the target distance at all within the
            -- simulated time -- try a FLATTER angle. (Steeper isn't always
            -- farther: past a certain point more energy goes into vertical
            -- motion and less into horizontal distance, especially with drag
            -- involved, so "the steepest angle" is the wrong assumption for
            -- "maximum possible range" -- checked and confirmed this the hard
            -- way when it broke an already-working case.)
            high = pitch
        else
            -- Remember the last reachable sample: by the final iterations the
            -- bracket has collapsed, so this is the converged answer. Reusing
            -- its flight time also removes the extra full simulation the old
            -- version ran after the loop just to recover it.
            best_pitch, best_time = pitch, flight_time
            if height < target_height then
                low = pitch
            else
                high = pitch
            end
        end
    end

    if not best_pitch then
        -- No angle tried during the search ever reached this distance --
        -- genuinely out of effective range for this weapon/speed. Don't
        -- commit to an extreme, distracting throw that would still miss.
        return nil, nil
    end

    return best_pitch, best_time
end

-- Computes an adjusted aim position accounting for (a) target lead based on
-- its current velocity, and (b) the projectile's real flight arc (gravity AND
-- drag) via direct simulation rather than a closed-form approximation, since
-- drag makes a closed-form solution impossible. Lead and arc are coupled --
-- how long the projectile is airborne depends on the arc, and where to lead
-- the target depends on how long it's airborne -- so this refines both
-- together over a couple of iterations rather than solving each once.

-- By the time we read an enemy's position/velocity it's already roughly half
-- our round-trip ping stale (the game's own client/server clock sync uses
-- the same "rtt * 0.5" one-way estimate) -- AND the projectile itself is
-- spawned and simulated on the SERVER (confirmed from source:
-- ActionShootProjectile._shoot only spawns under self._is_server), so our
-- fire command spends ANOTHER half round trip in transit before the
-- projectile even exists. Both halves are enemy movement our aim never saw,
-- so the correct total shift is the FULL round trip -- the old half-RTT
-- version systematically under-led moving targets when playing as a client.
-- At 120ms ping a 5 m/s strafing gunner is 0.6m from where the old code
-- aimed. Refreshed on a timer rather than every frame, since ping doesn't
-- change meaningfully frame to frame.
local _cached_lag_compensation = 0
local _last_latency_check_t = -math.huge

local function get_lag_compensation_time()
    if not cached_settings.enable_latency_auto_adjust then
        return 0
    end
    local now_t = (Managers.time and Managers.time:time("main")) or 0
    if now_t - _last_latency_check_t < cached_settings.latency_check_interval then
        return _cached_lag_compensation
    end
    _last_latency_check_t = now_t

    local ok, result = pcall(function()
        local connection_manager = Managers.connection
        if not connection_manager or not connection_manager:is_client() then
            return 0
        end
        local host_peer_id = connection_manager:host()
        if not host_peer_id then
            return 0
        end
        return Network.ping(host_peer_id) or 0
    end)

    _cached_lag_compensation = (ok and result) or 0
    return _cached_lag_compensation
end

local function compute_projectile_lead_position(aim_pos, shooting_pos, enemy_unit, phys, lead_compensation_percent)
    local loco_ext = ScriptUnit_has_extension(enemy_unit, "locomotion_system")
    local enemy_velocity = loco_ext and loco_ext:current_velocity()
    if not enemy_velocity then return aim_pos end

    local projectile_speed = phys.speed
    local gravity_accel = phys.gravity
    local air_drag = phys.drag or 0

    -- Shift the reference position forward to where the target will be when
    -- the server actually spawns our projectile (stale husk state + fire
    -- command travel time -- see get_lag_compensation_time), before leading
    -- further for the projectile's own flight time below.
    local lag_time = get_lag_compensation_time()
    if lag_time > 0 then
        aim_pos = aim_pos + enemy_velocity * lag_time
    end

    -- The projectile does not launch from the camera: the game offsets the
    -- spawn point in the aim frame (Thumper/Gauntlet a full 1.5m forward).
    -- The aim frame is built from the direct-to-target direction here; the
    -- final compensated direction differs by at most a few degrees, which
    -- moves the launch point by only a few centimeters -- not worth
    -- iterating over.
    local launch_pos = shooting_pos
    do
        local off_f, off_r, off_u = phys.offset_forward or 0, phys.offset_right or 0, phys.offset_up or 0
        if off_f ~= 0 or off_r ~= 0 or off_u ~= 0 then
            local fwd = aim_pos - shooting_pos
            local fwd_len = Vector3_length(fwd)
            if fwd_len > 0.001 then
                fwd = fwd * (1 / fwd_len)
                local right = Vector3_cross(fwd, Vector3.up())
                local right_len = Vector3_length(right)
                if right_len > 0.001 then
                    right = right * (1 / right_len)
                    local up = Vector3_cross(right, fwd)
                    launch_pos = shooting_pos + fwd * off_f + right * off_r + up * off_u
                else
                    launch_pos = shooting_pos + fwd * off_f
                end
            end
        end
    end

    local t_guess = Vector3_length(aim_pos - launch_pos) / projectile_speed

    local predicted_pos = aim_pos
    local pitch
    for _ = 1, 2 do
        predicted_pos = aim_pos + enemy_velocity * t_guess
        local to_predicted = predicted_pos - launch_pos
        local horizontal_dist = math.sqrt(to_predicted.x * to_predicted.x + to_predicted.y * to_predicted.y)
        local height_diff = to_predicted.z

        local new_pitch, flight_time = solve_projectile_pitch(horizontal_dist, height_diff, projectile_speed, gravity_accel, air_drag)
        if not new_pitch then
            -- Target is out of effective range at this speed/angle -- rather
            -- than commit to an extreme, distracting near-vertical throw that
            -- would still miss, leave the aim unadjusted.
            return aim_pos
        end
        pitch = new_pitch
        t_guess = flight_time
    end

    -- Manual fine-tune on top of the automatic corrections above: scales the
    -- horizontal lead offset itself (not a fixed distance), so it stays
    -- proportional whether the situation calls for a little lead or a lot.
    -- 0 = no change, positive = lead further ahead, negative = lead less.
    local lead_offset = predicted_pos - aim_pos
    local multiplier = 1 + (lead_compensation_percent or 0) / 100
    local final_pos = aim_pos + lead_offset * multiplier

    -- Convert the solved LAUNCH pitch into an aim point on the camera ray:
    -- the launch direction equals the camera direction (the spawn offset
    -- shifts position only), so place the point at the target's horizontal
    -- distance from the CAMERA at the elevation that yields that pitch.
    local to_final = final_pos - shooting_pos
    local final_horizontal_dist = math.sqrt(to_final.x * to_final.x + to_final.y * to_final.y)
    local required_z = shooting_pos.z + final_horizontal_dist * math_tan(pitch)

    return Vector3(final_pos.x, final_pos.y, required_z)
end

local _projectile_lead_debug_last_t = -math.huge

local function look_at_aim_target(enemy_unit, zone, player, shooting_pos, player_unit, dt, force_smooth)
    local aim_pos = get_aim_position(enemy_unit, zone)
    if not aim_pos then return end

    if cached_settings.enable_projectile_lead then
        local weapon_template, _, is_ads = get_current_weapon_info()
        local phys = get_projectile_physics(weapon_template, is_ads)
        if phys then
            local adjusted_pos = compute_projectile_lead_position(aim_pos, shooting_pos, enemy_unit, phys, cached_settings.projectile_lead_compensation_percent)

            if mod:get("enable_projectile_lead_debug") then
                local now_t = Managers.time:time("main") or 0
                if now_t - (_projectile_lead_debug_last_t or -math.huge) >= 0.5 then
                    _projectile_lead_debug_last_t = now_t
                    local delta = adjusted_pos - aim_pos
                    local dist = Vector3_length(aim_pos - shooting_pos)
                    mod:echo(string.format(
                        "[projectile_lead_dbg] speed=%.1f gravity=%.2f drag=%.5f dist=%.1fm delta=(%.2f,%.2f,%.2f) |delta|=%.2f is_ads=%s",
                        phys.speed, phys.gravity, phys.drag or 0, dist, delta.x, delta.y, delta.z, Vector3_length(delta), tostring(is_ads)
                    ))
                end
            end

            aim_pos = adjusted_pos
        elseif mod:get("enable_projectile_lead_debug") then
            local now_t = Managers.time:time("main") or 0
            if now_t - (_projectile_lead_debug_last_t or -math.huge) >= 0.5 then
                _projectile_lead_debug_last_t = now_t
                mod:echo("[projectile_lead_dbg] no projectile weapon detected (get_projectile_physics returned nil)")
            end
        end
    end

    local dir = Vector3_normalize(aim_pos - shooting_pos)
    local base_pitch = math_asin(dir.z)
    local base_yaw = math_atan2(dir.y, dir.x) - HALF_PI

    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    local recoil_component = unit_data_ext:read_component("recoil")
    local sway_component = unit_data_ext:read_component("sway")

    if cached_settings.enable_spread_compensation then
        local spread_offset = predict_spread_offset(player_unit)
        if spread_offset then
            local desired_rot = Quaternion.look(dir, Vector3.up())
            local compensated_rot = Quaternion.multiply(desired_rot, Quaternion.inverse(spread_offset))
            local comp_fwd = Quaternion_forward(compensated_rot)
            base_pitch = math_asin(comp_fwd.z)
            base_yaw = math_atan2(comp_fwd.y, comp_fwd.x) - HALF_PI
        end
    end

    local final_yaw   = base_yaw   - recoil_component.yaw_offset   - sway_component.offset_x
    local final_pitch = base_pitch  - recoil_component.pitch_offset  - sway_component.offset_y

    local smooth_active = cached_settings.enable_smooth_aim or force_smooth
    if smooth_active and dt and dt > 0 then
        -- smooth_aim_speed is in degrees/second (1 = very slow, 360 = instant-ish)
        local max_delta = math.rad(cached_settings.smooth_aim_speed or 90) * dt

        -- Toujours lire l'orientation actuelle du joueur comme base si pas encore initialisé
        if aim_target_state.smooth_yaw == nil then
            local ud = ScriptUnit_extension(player_unit, "unit_data_system")
            local fp_comp = ud and ud:read_component("first_person")
            if fp_comp and fp_comp.rotation then
                local ok, fwd = pcall(Quaternion_forward, fp_comp.rotation)
                if ok and fwd then
                    aim_target_state.smooth_pitch = math_asin(math.clamp(fwd.z, -1, 1))
                    aim_target_state.smooth_yaw   = math_atan2(fwd.y, fwd.x) - HALF_PI
                else
                    aim_target_state.smooth_yaw   = final_yaw
                    aim_target_state.smooth_pitch = final_pitch
                end
            else
                aim_target_state.smooth_yaw   = final_yaw
                aim_target_state.smooth_pitch = final_pitch
            end

        end

        -- Wrap yaw delta to [-pi, pi] to avoid spinning the long way around
        local yaw_delta   = final_yaw   - aim_target_state.smooth_yaw
        if yaw_delta >  math.pi then yaw_delta = yaw_delta - 2 * math.pi end
        if yaw_delta < -math.pi then yaw_delta = yaw_delta + 2 * math.pi end

        local pitch_delta = final_pitch - aim_target_state.smooth_pitch

        -- Courbe ease-in-out (smoothstep 3t²-2t³) : lent au départ, accélère, ralentit à l'arrivée
        -- smooth_aim_ease contrôle la taille de la fenêtre : plus grand = plus doux au départ
        local ease_window = cached_settings.smooth_aim_ease or 8

        aim_target_state.smooth_yaw   = aim_target_state.smooth_yaw   + smooth_step(yaw_delta, max_delta, ease_window)
        aim_target_state.smooth_pitch = aim_target_state.smooth_pitch + smooth_step(pitch_delta, max_delta, ease_window)

        -- Détecter l'arrivée sur la cible : delta résiduel < 0.5°
        if not aim_target_state.smooth_locked then
            local remaining_yaw   = math_abs(final_yaw   - aim_target_state.smooth_yaw)
            local remaining_pitch = math_abs(final_pitch - aim_target_state.smooth_pitch)
            if remaining_yaw < math.rad(0.5) and remaining_pitch < math.rad(0.5) then
                aim_target_state.smooth_locked = true
            end
        end

        player:set_orientation(aim_target_state.smooth_yaw, aim_target_state.smooth_pitch, 0)
    else
        aim_target_state.smooth_yaw   = nil
        aim_target_state.smooth_pitch = nil
        player:set_orientation(final_yaw, final_pitch, 0)
    end
end

local function get_fire_interval()
    local current_time = Managers.time:time("main") or 0
    local min_interval = cached_settings.enable_tap_fire and ((cached_settings.trigger_min_interval_ms or 1) * 0.001) or 0

    local player = Managers.player:local_player(1)
    if not player then
        return math_max(0.1, min_interval), current_time
    end

    local peer_id = player:peer_id()
    if not peer_id then
        return math_max(0.1, min_interval), current_time
    end

    local rtt = Network.ping(peer_id)
    if not rtt or rtt == 0 then
        return math_max(0.1, min_interval), current_time
    end

    return math_max(rtt * 2, min_interval), current_time
end

-- Exports needed by gambits.lua's own remaining code (auto_aim_priority_targets,
-- fixed_update's weapon-cache refresh) and by melee_defense.lua (via gambits.lua's
-- set_deps call to that module, redirected here from where these used to live).
M.can_see_aim_target = can_see_aim_target
M.classify_los_hit = classify_los_hit
M.get_current_weapon_info = get_current_weapon_info
M.get_projectile_physics = get_projectile_physics
M.look_at_aim_target = look_at_aim_target
M.get_fire_interval = get_fire_interval
M.get_lag_compensation_time = get_lag_compensation_time
M.predict_crit_wait = predict_crit_wait

return M
