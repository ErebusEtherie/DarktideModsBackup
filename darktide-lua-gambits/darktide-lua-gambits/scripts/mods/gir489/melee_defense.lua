-- FILE: melee_defense.lua
-- Auto-guard, parry-assist, and Poxburster attack_lunge push-reaction
-- detection. Split out of gambits.lua to free up headroom
-- against Lua's 200-local top-level-chunk ceiling -- each file loaded via
-- mod:io_dofile is its own separate Lua chunk with its own independent
-- 200-local budget, so this doesn't share gambits.lua's own locals (or its
-- ceiling) at all. Loaded from gambits.lua the same way gambits.lua already
-- loads itself for hot-reload.
local mod = get_mod("darktide-lua-gambits")

-- Engine aliases, re-declared here since this file doesn't inherit
-- gambits.lua's own top-level locals (see header comment above).
local math_max = math.max
local Vector3_normalize = Vector3.normalize
local Vector3_dot = Vector3.dot
local ScriptUnit_has_extension = ScriptUnit.has_extension
local ScriptUnit_extension = ScriptUnit.extension
local Quaternion_forward = Quaternion.forward

-- Game-source requires this module actually uses. Duplicated here (not
-- moved) since gambits.lua still needs its own copies for unrelated code --
-- require() caches by path, so a second require of the same module is a
-- cheap table lookup, not a re-parse.
local Breed = require("scripts/utilities/breed")
local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")
local DamageProfile = require("scripts/utilities/attack/damage_profile")
local DamageCalculation = require("scripts/utilities/attack/damage_calculation")
local PowerLevelSettings = require("scripts/settings/damage/power_level_settings")

-- These two, unlike the ones above, were ONLY ever used by melee-defense
-- code -- moved outright rather than duplicated, since gambits.lua no
-- longer needs them at all.
local Dodge = require("scripts/extension_systems/character_state_machine/character_states/utilities/dodge")
local AttackSettings = require("scripts/settings/damage/attack_settings")
local melee_attack_strengths = AttackSettings.melee_attack_strength

local M = {}

-- Filled in by M.set_deps(), called once from gambits.lua right after
-- io_dofile loads this module (see the bottom of gambits.lua) -- these are
-- values owned by gambits.lua's own top-level chunk (the live settings
-- cache, a couple of shared functions/tables also used by the aim-priority
-- system), not something this file can look up on its own the way `mod`
-- above can. Forward-declared so every function below closes over the same
-- upvalue cell; set_deps() always runs before any hook below can actually
-- fire (hooks only fire later, during real gameplay), so nothing here ever
-- reads these before they're populated.
local cached_settings
local is_reticle_on_enemy
local is_toxin_saturated
local get_lag_compensation_time
local _unit_breed_name
-- The triggerbot side of the shared InputService._get/_get_simulate hook
-- (see _get further down) also needs these three -- they stay owned by
-- gambits.lua's aim-priority system since it's their primary user.
local aim_target_state
local input_state
local get_fire_interval
local predict_crit_wait

M.set_deps = function(deps)
    cached_settings = deps.cached_settings
    is_reticle_on_enemy = deps.is_reticle_on_enemy
    is_toxin_saturated = deps.is_toxin_saturated
    get_lag_compensation_time = deps.get_lag_compensation_time
    _unit_breed_name = deps.unit_breed_name
    aim_target_state = deps.aim_target_state
    input_state = deps.input_state
    get_fire_interval = deps.get_fire_interval
    predict_crit_wait = deps.predict_crit_wait
end

-- These used to be declared elsewhere in gambits.lua (shared with unrelated
-- systems in that file) but were only ever actually read from within this
-- module -- moved here outright rather than duplicated, since gambits.lua
-- itself no longer needs them.
local HEAVY_COMMIT_DEFAULT = 0.3   -- seconds
local AUTO_FIRE_PULSE_DURATION = 0.05
local MELEE_DEBUG = true
local _melee_debug_last_unit = nil
local _breed_attack_idx_cache = {}
local last_semi_auto_fire_time = 0
local last_auto_fire_pulse_t = 0

-- Auto guard state: true when a nearby enemy is executing a power attack.
-- Historical note: this used to sit ~1700 lines below its first use back
-- when it lived inside gambits.lua directly, and a diagnostic added far
-- above that point once read it as an undefined global instead (Lua locals
-- aren't hoisted), which crashed outright. Being declared
-- at the top of its own file now sidesteps that permanently, regardless of
-- where in gambits.lua this module gets loaded from.
local guard_state = {
    blocking = false,
    pushing = false,
    push_pulse_last_t = -math.huge,
    skip_for_input = false,
    player_attack_chain_active = false,
    -- Narrower than player_attack_chain_active (which also covers ordinary
    -- light/heavy attacks): true only while the running action is a riposte
    -- specifically. Used to let the block-cancel attempt proceed even when
    -- guard_state.blocking (an imminent-threat detection) is false -- safe
    -- because a riposte is involuntary follow-up after a landed parry, not
    -- an attack the player chose mid-combo, so there's no offense to
    -- interrupt by canceling into block early. Must NOT be used for
    -- light/heavy: doing so would cancel the player's own combo attacks
    -- into block with no threat present.
    player_mid_riposte = false,
    -- Per-tick cache for weapon-equip queries that InputService._get/
    -- _get_simulate would otherwise redo dozens of times per tick (the engine
    -- polls a large number of distinct input actions every fixed_update, each
    -- independently recomputing is_melee_weapon_equipped/get_current_weapon_info/
    -- weapon_has_parry/get_parry_input_key -- live-measured at ~85
    -- InputService._get calls per tick). Nested here rather than as its own
    -- top-level local: the file's top-level chunk is already at Lua's 200-local
    -- VM ceiling, so this reuses guard_state's existing slot instead of
    -- claiming a 201st. Refreshed once
    -- per tick, inlined directly in fixed_update below (see there for why that
    -- refresh isn't its own named function either).
    weapon_cache = {
        weapon_template = nil,
        fire_mode = "full_auto",
        is_ads = false,
        is_melee_equipped = false,
        is_main_equipped = false,
        has_parry = false,
        parry_input_key = "special_action_pressed",
    },
    -- "Attack canceling" state: while mid-attack/riposte (no direct chain
    -- into a fresh parry for at least the Duelling Sword), hold block first
    -- to interrupt, then switch to parry once block's own minimum_hold_time
    -- has elapsed. active=false means "inject parry directly", matching the
    -- pre-existing behavior for whenever a direct chain IS available (e.g.
    -- already idle, or already mid another action_parry_special).
    parry_cancel = {
        active = false,
        block_start_t = nil,
    },
    -- Nested here rather than as top-level locals/functions -- the file is
    -- already at the 200-local ceiling.
    -- Action names that mean "currently mid a riposte that cannot chain
    -- directly into a fresh action_parry_special." Duelling Sword only
    -- (action_attack_special_riposte / _psyker) -- confirmed from source it
    -- has no direct special_action chain at all. Deliberately does NOT
    -- include the Devil's Claw's own riposte (action_attack_special): it
    -- DOES have a direct chain (0.45s chain_time, identical across all 3
    -- marks) and never needed this technique -- see want_parry_input's own
    -- weapon check for the full exclusion (this table alone wouldn't be
    -- enough, since light/heavy attacks are detected separately by
    -- substring and aren't weapon-specific).
    riposte_action_names = {
        action_attack_special_riposte = true,
        action_attack_special_riposte_psyker = true,
    },
    -- action_block's own minimum_hold_time, keyed by weapon pattern. Only
    -- the Duelling Sword ever reaches this lookup now (Devil's Claw is
    -- excluded earlier in want_parry_input), but kept keyed rather than a
    -- single value in case a future weapon needs the same technique.
    block_min_hold_time = {
        combatsword_p3 = 0.2,
    },
}
-- Rather than build two different code paths per weapon, this always uses
-- the block-cancel technique while genuinely mid-attack (light/heavy attack
-- or riposte -- see guard_state.riposte_action_names for why) -- confirmed
-- both from a real player-written parry guide ("Attack Canceling": block to
-- interrupt an attack, then parry the instant the block animation begins)
-- and directly from source (action_block.allowed_chain_actions.special_action
-- has no chain_time at all beyond action_block's own minimum_hold_time).
--
-- Tracked directly off start_action (fires for every new action, chain or
-- not) instead of _finish_action's reason field: ActionHandler fires
-- "new_interrupting_action" -- not "action_complete" -- for ordinary chain
-- transitions (action_handler.lua:258, called from start_action itself
-- whenever a running_action is being replaced). "action_complete" only
-- fires when an action naturally times out with nothing chained in, which
-- barely happens mid-combat. Gating the reset on that reason left this
-- flag stuck true for the rest of the fight after the first attack, so
-- every later auto-parry paid the cancel-sequence delay even when already
-- idle/blocking with nothing to cancel out of.
mod:hook_safe("ActionHandler", "start_action", function(self, id, action_objects, action_name, action_params, action_settings, used_input, t, transition_type, condition_func_params, automatic_input, reset_combo_override)
    local player = Managers.player:local_player(1)
    if not player or self._unit ~= player.player_unit then return end
    guard_state.player_mid_riposte = action_name ~= nil and guard_state.riposte_action_names[action_name] == true
    guard_state.player_attack_chain_active = action_name ~= nil
        and (action_name:find("light", 1, true) ~= nil
            or action_name:find("heavy", 1, true) ~= nil
            or guard_state.player_mid_riposte)
end)

local function should_skip_guard_for_user_input(unit)
    if not cached_settings.enable_no_interrupt_input then return false end

    local unit_data_ext = ScriptUnit_has_extension(unit, "unit_data_system")
    if not unit_data_ext then return false end

    if cached_settings.no_interrupt_while_sprinting then
        local ok, sprint_comp = pcall(unit_data_ext.read_component, unit_data_ext, "sprint_character_state")
        if ok and sprint_comp and sprint_comp.is_sprinting then
            return true
        end
    end

    if cached_settings.no_interrupt_while_moving then
        local ok, move_comp = pcall(unit_data_ext.read_component, unit_data_ext, "movement_state")
        if ok and move_comp and move_comp.method and move_comp.method ~= "idle" then
            return true
        end
    end

    if cached_settings.no_interrupt_while_attacking and guard_state.player_attack_chain_active then
        return true
    end

    return false
end

-- Poxburster auto-push state: unit -> scheduled fire timestamp. Cleared once
-- fired or once the unit is no longer a valid target (dead/out of range).
-- Single reaction mode: snap to face the Poxburster, hold through the push,
-- then snap back to the EXACT orientation captured the instant the reaction
-- began. A gradual (interpolated turn) mode used to exist alongside it, but a
-- Lua gotcha -- `A and B and pcall(...)` silently drops pcall's second return
-- value once destructured into two locals -- left the captured "current
-- orientation" always nil, so the turn always started already AT the target
-- regardless of the turn-speed setting. Being effectively instant anyway, the
-- toggle and its turn-speed slider were removed rather than carrying the
-- complexity forward.
local poxburster_state = {
    pending = {},
    push_pulse_active = false,
    push_pulse_last_t = -math.huge,
    reacting_unit = nil,
    original_yaw = nil,
    original_pitch = nil,
    target_yaw = nil,
    target_pitch = nil,
}
local PUSH_PULSE_DURATION = 0.05  -- seconds to hold the push inputs true (mirrors MELEE_PRESS_DURATION)
local PUSH_PULSE_COOLDOWN = 0.6   -- minimum gap between push pulses, so it can't spam every frame

local PUSH_INPUT_NAMES = { "action_two_hold", "action_one_hold", "action_one_pressed" }

-- True when an enemy is within the player's weapon reach
local melee_state = {
    enemy_in_range = false,
    heavy_phase = 0,
    heavy_start_t = 0,
    heavy_charge_time = HEAVY_COMMIT_DEFAULT, -- minimum hold to commit to heavy (cached)
    target_unit = nil,
    target_needs_heavy = false, -- true when target is boss/elite/special
    target_needs_thrust = false, -- true when target warrants waiting for full thrust stacks + activation
    activating = false,
    activate_start_t = 0,
    activate_input_key = "weapon_extra_action",
}
-- Melee auto-attack pulse: simulate press→release so the game sees a rising edge each cycle
local melee_press_last_t = 0
local MELEE_PRESS_CYCLE    = 0.35  -- seconds between press pulses
local MELEE_PRESS_DURATION = 0.05  -- seconds to hold the press true

local DEFAULT_MELEE_REACH = 2.5  -- matches bot DEFAULT_MAXIMAL_MELEE_RANGE
local DEFAULT_ENEMY_RADIUS = 0.5 -- matches bot DEFAULT_ENEMY_HITBOX_RADIUS_APPROXIMATION
-- Enemies must be within this dot-product of the camera forward to count as
-- "in range" for auto-attack.  0.0 = front hemisphere (180° total cone).
local MELEE_FOV_DOT = 0.0

-- Heavy attack timing constants.
-- HEAVY_COMMIT_DEFAULT: fallback minimum hold needed for the game to commit to a
--   power attack rather than a light tap. The real value is read from the weapon
--   template's action_inputs at runtime (the duration field on action_one_hold).
-- HEAVY_SWING_BUFFER: flat post-release wait for the strike animation to complete.
--   Releasing at the commit point fires the strike immediately (the remaining
--   windup is skipped), so only the strike animation itself needs to be covered.
-- Extra hold past commit_time before releasing. light_attack and heavy_attack share
-- the same threshold (light_to_heavy_timing): releasing at EXACTLY commit_time
-- completes both sequences on the same frame and light_attack wins (listed first in
-- the action_input_hierarchy).  Holding for commit_time + SLACK ensures light's
-- time_window has expired so only heavy_attack can complete on release.
local HEAVY_COMMIT_SLACK    = 0.05  -- ~1.5 fixed-update ticks at 30 hz
local HEAVY_SWING_BUFFER    = 0.6   -- seconds (safety fallback for phase-2 expiry)

-- Breeds whose boss void-shield determines the melee attack type: light when the
-- shield is up (chip away at it), heavy when the shield is down (punish the opening).
local VOID_SHIELD_BREEDS = {
    cultist_captain           = true, -- Admonition Champion
    renegade_captain          = true, -- Scab Captain
    renegade_twin_captain     = true, -- Rodin Karnak
    renegade_twin_captain_two = true, -- Rinda Karnak
}

-- Heavy attack state machine: 0 = idle, 1 = charging (holding), 2 = recovering (released)
-- Set by check_enemy_in_melee_range to the closest valid target in range.


-- Returns true when the equipped melee weapon has a power-activation weapon special
-- (e.g. thunder hammer, power sword) that must fire before a heavy attack.
-- Checks both that the weapon has a weapon_extra_action input binding AND that one of
-- its actions has an activation kind; this avoids false-positives on push/utility specials.
local function weapon_has_power_special(weapon_template)
    if not weapon_template or not weapon_template.actions then return false end
    for _, action in pairs(weapon_template.actions) do
        local k = action.kind
        if k == "activate_weapon" or k == "activatable_weapon_push" or k == "activate_special" then
            return true
        end
    end
    return false
end

-- Returns the raw InputService input name used to trigger the activation action
-- (e.g. "weapon_extra_pressed").  Resolves through two layers:
--   1. Find the action_inputs table key for the activate action (e.g. "weapon_extra_action").
--   2. Read action_inputs[key].input_sequence[1].input for the raw input name that
--      InputService._get is actually called with.
local function get_power_special_input_key(weapon_template)
    if not weapon_template or not weapon_template.actions then return "weapon_extra_pressed" end

    -- Layer 1: find the action_inputs key for the activation action.
    local action_input_key = nil
    for _, action in pairs(weapon_template.actions) do
        local k = action.kind
        if k == "activate_weapon" or k == "activatable_weapon_push" or k == "activate_special" then
            if action.input_entry then action_input_key = action.input_entry end
            break
        end
    end
    if not action_input_key and weapon_template.action_inputs then
        if weapon_template.action_inputs.weapon_extra_action then
            action_input_key = "weapon_extra_action"
        else
            for key in pairs(weapon_template.action_inputs) do
                if key:find("extra", 1, true) or key:find("activate", 1, true) then
                    action_input_key = key
                    break
                end
            end
        end
    end

    -- Layer 2: resolve the action_inputs entry to the raw input name.
    if action_input_key and weapon_template.action_inputs then
        local ai = weapon_template.action_inputs[action_input_key]
        local seq = ai and ai.input_sequence
        if seq and seq[1] and seq[1].input then
            return seq[1].input
        end
    end

    return "weapon_extra_pressed"
end

local function weapon_has_parry(weapon_template)
    if not weapon_template or not weapon_template.actions then return false end
    for _, action in pairs(weapon_template.actions) do
        if action.parry_block == true then
            return true
        end
    end
    return false
end

local function get_parry_input_key(weapon_template)
    if not weapon_template or not weapon_template.actions then return "special_action_pressed" end

    local action_input_key = nil
    for _, action in pairs(weapon_template.actions) do
        if action.parry_block == true then
            action_input_key = action.input_entry or action.start_input
            break
        end
    end
    if not action_input_key and weapon_template.action_inputs then
        if weapon_template.action_inputs.special_action then
            action_input_key = "special_action"
        else
            for key in pairs(weapon_template.action_inputs) do
                if key:find("special", 1, true) or key:find("parry", 1, true) then
                    action_input_key = key
                    break
                end
            end
        end
    end

    if action_input_key and weapon_template.action_inputs then
        local ai = weapon_template.action_inputs[action_input_key]
        local seq = ai and ai.input_sequence
        if seq and seq[1] and seq[1].input then
            return seq[1].input
        end
    end

    return "special_action_pressed"
end

-- Per-tick cache for weapon-equip queries that InputService._get/_get_simulate
-- would otherwise redo dozens of times per tick: the engine polls a large
-- number of distinct input actions every fixed_update, and each poll used to
-- independently recompute is_melee_weapon_equipped/get_current_weapon_info/
-- weapon_has_parry/get_parry_input_key -- live-measured at ~85 InputService._get
-- calls per single player fixed_update tick, so this was ~85x (170x when both
-- the standalone auto-guard and melee-auto-fight branches ran the same lookup)
-- more component reads and weapon-action table scans than needed. Nothing
-- about the equipped weapon can change mid-tick, so refreshing this once per
-- tick (see PlayerUnitFirstPersonExtension.fixed_update below, first line)
-- and reading it from _get is exactly as accurate as recomputing every time.
-- Returns true when the wielded weapon's special_active flag is set, meaning the
-- thunder hammer (or power sword) is currently powered up and ready to deliver
-- an energised strike.  Reads the inventory slot component directly so the
-- check is always in sync with what the game engine reports.
local function _is_weapon_special_active(player_unit)
    local unit_data_ext = ScriptUnit_has_extension(player_unit, "unit_data_system")
    if not unit_data_ext then return false end
    local inventory_comp = unit_data_ext:read_component("inventory")
    if not inventory_comp then return false end
    local wielded_slot = inventory_comp.wielded_slot
    if not wielded_slot or wielded_slot == "" then return false end
    local slot_comp = unit_data_ext:read_component(wielded_slot)
    return slot_comp ~= nil and slot_comp.special_active == true
end

-- Activation phase: true while waiting for the weapon-special animation to complete.

local function get_melee_reach(player_unit)
    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    if not unit_data_ext then return DEFAULT_MELEE_REACH end
    local weapon_action_component = unit_data_ext:read_component("weapon_action")
    if not weapon_action_component then return DEFAULT_MELEE_REACH end
    local weapon_template = WeaponTemplate.current_weapon_template(weapon_action_component)
    if not weapon_template then return DEFAULT_MELEE_REACH end
    -- weapon_box[3] is the OBB z-half-extent used for sweep collision geometry, not
    -- the reach from player to target. The bot reads attack_meta_data.max_range instead
    -- (bt_bot_melee_action.lua:_calculate_melee_range). Player melee weapons never define
    -- attack_meta_data, so they always fall through to DEFAULT_MELEE_REACH (2.5 m),
    -- matching DEFAULT_MAXIMAL_MELEE_RANGE in bt_bot_melee_action.lua.
    local attack_meta_data = weapon_template.attack_meta_data
    if attack_meta_data then
        local light = attack_meta_data.light_attack
        if light and light.max_range then
            return light.max_range
        end
    end
    return DEFAULT_MELEE_REACH
end

-- Returns the commit_time
-- before the game registers a heavy_attack input (action_input_parser.lua evaluates
-- element.duration as the required hold time; when elapsed while holding,
-- element_completed = true and the sequence advances to the release step).
-- Reads heavy_attack.input_sequence[1].duration directly — iterating all action_inputs
-- via pairs() risks matching push_follow_up which has the same field.
local function get_heavy_timings(weapon_template)
    local commit_time = HEAVY_COMMIT_DEFAULT

    if weapon_template then
        local action_inputs = weapon_template.action_inputs
        local heavy_atk = action_inputs and action_inputs.heavy_attack
        local seq1 = heavy_atk and heavy_atk.input_sequence and heavy_atk.input_sequence[1]
        if seq1 and seq1.duration and seq1.duration > 0 then
            commit_time = seq1.duration
        end
    end

    return commit_time
end

-- Returns true when the captain-class void shield is active on unit.
-- The void shield is implemented as the captain's toughness (toughness_armor_type
-- = void_shield), which is what the HUD shield bar reads.  Shield is up as long
-- as toughness_percent > 0; at 0 it has been destroyed.
local function is_void_shield_active(unit)
    local toughness_ext = ScriptUnit_has_extension(unit, "toughness_system")
    return toughness_ext ~= nil and toughness_ext:current_toughness_percent() > 0
end

-- Estimates damage per swing for light (want_heavy=false) or heavy (want_heavy=true)
-- attacks against target_unit using the current melee weapon's damage profile and
-- the target's armor type. Returns nil when the required data is unavailable.
local function _estimate_melee_damage(player_unit, target_unit, want_heavy)
    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    if not unit_data_ext then return nil end
    local weapon_action_comp = unit_data_ext:read_component("weapon_action")
    if not weapon_action_comp then return nil end
    local weapon_template = WeaponTemplate.current_weapon_template(weapon_action_comp)
    if not weapon_template or not weapon_template.actions then return nil end

    local target_strength = want_heavy and melee_attack_strengths.heavy or melee_attack_strengths.light
    local damage_profile = nil
    local action_power_level = nil

    for _, action in pairs(weapon_template.actions) do
        if action.kind == "sweep" then
            local dp = action.damage_profile
            if dp and dp.melee_attack_strength == target_strength then
                damage_profile = dp
                action_power_level = action.power_level
                break
            end
        end
    end

    if not damage_profile or not damage_profile.targets then return nil end

    local power_level = action_power_level or PowerLevelSettings.default_power_level
    local breed = Breed.unit_breed_or_nil(target_unit)
    local armor_type = (breed and breed.armor_type) or "unarmored"
    local target_settings = damage_profile.targets[1] or damage_profile.targets.default_target
    if not target_settings then return nil end

    local lerp_values = DamageProfile.lerp_values(damage_profile, player_unit)
    local base_dmg = DamageCalculation.base_ui_damage(
        damage_profile, target_settings, power_level, nil, nil, lerp_values)
    if not base_dmg or base_dmg <= 0 then return nil end

    local adm = DamageProfile.armor_damage_modifier(
        "attack", damage_profile, target_settings, lerp_values,
        armor_type, false, nil, false, 0)
    local result = base_dmg * adm
    return result > 0 and result or nil
end

-- Returns the current visual stack count of the Thrust (windup_increases_power)
-- perk child buff, or nil if the perk is not equipped on this weapon. Parent buff
-- presence is required so an absent child (0 stacks) is distinguished from the perk
-- being entirely missing. At 3 stacks the power modifier is maxed; the charge is
-- held until this point before releasing.
local function _get_windup_power_stacks(player_unit)
    local buff_ext = ScriptUnit_has_extension(player_unit, "buff_system")
    if not buff_ext then return nil end
    local buffs = buff_ext:buffs()
    local has_parent = false
    local stack_count = 0
    for i = 1, #buffs do
        local buff = buffs[i]
        local tmpl = buff:template()
        local name = tmpl and tmpl.name
        if name then
            if name:find("windup_increases_power_parent", 1, true) then
                has_parent = true
            elseif name:find("windup_increases_power_child", 1, true) then
                stack_count = buff:visual_stack_count()
            end
        end
    end
    return has_parent and stack_count or nil
end

local function check_enemy_in_melee_range(player_unit)
    melee_state.target_unit = nil
    local player_pos = POSITION_LOOKUP[player_unit]
    if not player_pos then return false, false end

    local reach = get_melee_reach(player_unit)
    -- Captains with an active void shield are fought at slightly longer range
    -- since the player needs to close distance to start stripping the shield.
    local VOID_SHIELD_REACH_BONUS = 1.5
    local void_shield_reach = reach + VOID_SHIELD_REACH_BONUS

    -- Get camera forward once for the FOV check below.
    local unit_data_ext = ScriptUnit_extension(player_unit, "unit_data_system")
    local forward = unit_data_ext and
        Quaternion_forward(unit_data_ext:read_component("first_person").rotation)

    local extension_manager = Managers.state and Managers.state.extension
    if not extension_manager then return false, false end

    local entities = extension_manager:get_entities("MinionHuskLocomotionExtension")
    if not next(entities) then
        entities = extension_manager:get_entities("MinionLocomotionExtension")
        if not next(entities) then return false, false end
    end

    -- Track the closest valid enemy and count regular (non-priority) enemies in range.
    -- Priority = boss / elite / special / void-shield captain.
    local best_unit       = nil
    local best_dist_sq    = math.huge
    local best_breed      = nil
    local regular_in_range = 0  -- count of non-priority enemies in melee range

    for unit, _ in pairs(entities) do
        local health_ext = ScriptUnit_has_extension(unit, "health_system")
        if not (health_ext and health_ext:is_alive()) then goto continue_range end

        local enemy_pos = POSITION_LOOKUP[unit]
        if not enemy_pos then goto continue_range end

        local enemy_data_ext = ScriptUnit_has_extension(unit, "unit_data_system")
        local enemy_radius = DEFAULT_ENEMY_RADIUS
        local breed = enemy_data_ext and enemy_data_ext:breed()
        if breed then
            enemy_radius = breed.bot_hitbox_radius_approximation or DEFAULT_ENEMY_RADIUS
        end

        local diff = enemy_pos - player_pos
        local dist_sq = Vector3_dot(diff, diff)
        local effective_reach = (breed and VOID_SHIELD_BREEDS[breed.name]) and void_shield_reach or reach
        if dist_sq <= (effective_reach + enemy_radius) ^ 2 then
            -- Reject enemies outside the front hemisphere so we don't swing at
            -- things directly behind the player.
            if forward and Vector3_dot(forward, Vector3_normalize(diff)) >= MELEE_FOV_DOT then
                local is_priority = breed and (
                    VOID_SHIELD_BREEDS[breed.name] or
                    breed.is_boss == true or
                    (breed.tags ~= nil and (breed.tags.elite == true or breed.tags.special == true))
                )
                if not is_priority then
                    regular_in_range = regular_in_range + 1
                end
                if dist_sq < best_dist_sq then
                    best_dist_sq = dist_sq
                    best_unit    = unit
                    best_breed   = breed
                end
            end
        end

        ::continue_range::
    end

    if best_unit then
        melee_state.target_unit = best_unit
        local needs_heavy  = false
        local needs_thrust = false
        if best_breed then
            if VOID_SHIELD_BREEDS[best_breed.name] then
                -- Light while shield is up (faster DPS in practice despite lower per-hit modifier).
                -- Switch to heavy + activation + thrust once the shield breaks.
                local shield_up = is_void_shield_active(best_unit)
                needs_heavy  = not shield_up
                needs_thrust = not shield_up
            elseif best_breed.is_boss == true or
                   (best_breed.tags ~= nil and (best_breed.tags.elite == true or best_breed.tags.special == true)) then
                -- Priority target: full heavy + activation + thrust stacks.
                needs_heavy  = true
                needs_thrust = true
            end
            -- Regular enemies: light by default; basic heavy cleave if 3+ are in range.
            -- No thrust wait and no activation in either case.
            if not needs_heavy and regular_in_range >= 3 then
                needs_heavy = true
                -- needs_thrust stays false: release as soon as commit time elapses
            end
        end
        melee_state.target_needs_thrust = needs_thrust
        local tag_needs_heavy = needs_heavy
        -- Damage-based refinement: only for priority targets (boss/elite/special).
        -- Regular enemies always get light (or horde cleave), never upgraded by math.
        local dbg_hp, dbg_light, dbg_heavy
        local is_priority_target = best_breed and (
            VOID_SHIELD_BREEDS[best_breed.name] or
            best_breed.is_boss == true or
            (best_breed.tags ~= nil and (best_breed.tags.elite == true or best_breed.tags.special == true))
        )
        if is_priority_target and not (best_breed and VOID_SHIELD_BREEDS[best_breed.name]) then
            local hp_ext = ScriptUnit_has_extension(best_unit, "health_system")
            local hp = hp_ext and hp_ext:current_health()
            dbg_hp = hp
            if hp and hp > 0 then
                local light_dmg = _estimate_melee_damage(player_unit, best_unit, false)
                dbg_light = light_dmg
                if light_dmg and light_dmg >= hp then
                    -- Light can 1-shot the target; no charge needed regardless of tags.
                    needs_heavy  = false
                    needs_thrust = false
                    melee_state.target_needs_thrust = false
                elseif light_dmg and light_dmg > 0 then
                    local heavy_dmg = _estimate_melee_damage(player_unit, best_unit, true)
                    dbg_heavy = heavy_dmg
                    if heavy_dmg and heavy_dmg > 0 then
                        local light_shots = math.ceil(hp / light_dmg)
                        local heavy_shots = math.ceil(hp / heavy_dmg)
                        if heavy_shots < light_shots then
                            needs_heavy = true
                        elseif heavy_shots > light_shots then
                            needs_heavy  = false
                            needs_thrust = false
                            melee_state.target_needs_thrust = false
                        end
                    end
                end
            end
        end
        if MELEE_DEBUG and best_unit ~= _melee_debug_last_unit then
            _melee_debug_last_unit = best_unit
            local bn  = best_breed and best_breed.name or "nil"
            local tgs = best_breed and best_breed.tags
            mod:info("[melee_dbg] target=%s is_boss=%s elite=%s special=%s tag_heavy=%s final_heavy=%s",
                bn, tostring(best_breed and best_breed.is_boss),
                tostring(tgs and tgs.elite), tostring(tgs and tgs.special),
                tostring(tag_needs_heavy), tostring(needs_heavy))
            mod:info("[melee_dbg] hp=%s light_dmg=%s heavy_dmg=%s",
                tostring(dbg_hp), tostring(dbg_light), tostring(dbg_heavy))
            -- Dump every weapon action: kind + damage_profile.melee_attack_strength
            local wac2 = unit_data_ext:read_component("weapon_action")
            local wt2  = wac2 and WeaponTemplate.current_weapon_template(wac2)
            if wt2 and wt2.actions then
                mod:info("[melee_dbg] enum: heavy=%s light=%s",
                    tostring(melee_attack_strengths.heavy), tostring(melee_attack_strengths.light))
                for aname, action in pairs(wt2.actions) do
                    if action.kind then
                        local dp = action.damage_profile
                        mod:info("[melee_dbg]   [%s] kind=%s dp_strength=%s input_entry=%s",
                            tostring(aname), tostring(action.kind),
                            dp and tostring(dp.melee_attack_strength) or "nil",
                            tostring(action.input_entry))
                    end
                end
                    mod:info("[melee_dbg] has_power_special=%s raw_input_key=%s",
                        tostring(weapon_has_power_special(wt2)),
                        tostring(get_power_special_input_key(wt2)))
                else
                    mod:info("[melee_dbg] no weapon template found")
                end
            end
        return true, needs_heavy
    end
    _melee_debug_last_unit = nil
    return false, false
end

-- Per-unit animation attack window tracking.
local unit_attack_end_times   = {}  -- unit -> expiry time (main clock seconds)
local unit_attack_is_heavy    = {}  -- unit -> true when event was a moving/running swing
local unit_attack_start_times = {}  -- unit -> time the anim event first fired
local ATTACK_ANIM_WINDOW = 3.0   -- seconds; exceeds the longest enemy attack damage timing
-- Guard window: Layer A fires when animation_get_time[1] (elapsed in the charge state)
-- is in [GUARD_START_T, GUARD_END_T].  The attack event fires ~218 ms into the charge
-- state; the hit frame arrives ~1.2-1.3 s after the event = ~1.42-1.52 s from state entry.
local GUARD_START_T = 1.4  -- seconds from state entry → guard raises
local GUARD_END_T   = 1.5  -- seconds from state entry → guard drops

-- Per-weapon-pattern early-trigger offset for the guard/parry window above.
-- Measured directly in-game: the real-world delay between the mod injecting the parry
-- input and the actual action_parry_special action starting is NOT uniform
-- across weapons -- combatsword_p1 (Devil's Claw) averaged ~0.545s across 16
-- samples, combatsword_p3 (the Duelling Sword) averaged ~0.847s across 26
-- samples, a consistent ~300ms gap. Since the enemy-side trigger window
-- (GUARD_START_T/GUARD_END_T, or the per-breed Tier 0 equivalent) is
-- otherwise identical regardless of weapon, a weapon whose own parry takes
-- longer to actually start needs to be triggered that much earlier in the
-- enemy's attack timeline to land its universal 0.3s perfect-block window
-- (see PERFECT_BLOCK_WINDOW in the game's own block.lua) before the hit
-- connects. p1 is the calibration baseline (0 offset, already confirmed
-- working perfectly live against 5 simultaneous Scab Ragers); only p3 gets
-- an adjustment. Keyed by weapon_template.name's pattern prefix (confirmed
-- live: e.g. "combatsword_p3_m2"), not the full name, since the mark suffix
-- is a perk/trait variant that shouldn't affect base action timing.
local PARRY_TRIGGER_LEAD_OFFSET = {
    combatsword_p3 = 0.3,
}

local function get_parry_trigger_lead_offset(weapon_template)
    local name = weapon_template and weapon_template.name
    if not name then return 0 end
    local pattern = name:match("^(combatsword_p%d+)_")
    return (pattern and PARRY_TRIGGER_LEAD_OFFSET[pattern]) or 0
end

-- Per-breed attack-state signatures: maps state node index → true.
-- Pre-seeded for known breeds; new indices learned at runtime via _on_attack_anim_event.
local _breed_attack_state_sigs = {}

-- Charge-state indices for chaos_newly_infected; states 103/108 excluded (fire during
-- locomotion transitions → false positives).  attack_run_01 learned at runtime.
_breed_attack_state_sigs["chaos_newly_infected"] = { [93]=true, [94]=true, [98]=true }

local BREED_ATTACK_TIMINGS = {
    chaos_armored_infected = {
        [41] = { guard_start = 1.167, guard_end = 1.337 }, -- attack_01
        [45] = { guard_start = 1.144, guard_end = 1.314 }, -- attack_02
        [47] = { guard_start = 0.593, guard_end = 0.763 }, -- attack_06
        [48] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [49] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [50] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [93] = { guard_start = 1.186, guard_end = 1.356 }, -- attack_run_02
        [94] = { guard_start = 1.13, guard_end = 1.3 }, -- attack_run_03
        [95] = { guard_start = 0.724, guard_end = 0.894 }, -- attack_move_01
        [96] = { guard_start = 0.88, guard_end = 1.05 }, -- attack_move_02
        [97] = { guard_start = 0.88, guard_end = 1.05 }, -- attack_move_03
        [98] = { guard_start = 0.836, guard_end = 1.006 }, -- attack_move_04
    },
    chaos_beast_of_nurgle = {
        [10] = { guard_start = 1.089, guard_end = 1.548 }, -- attack_tail_whip_right
    },
    chaos_daemonhost = {
        [22] = { guard_start = 0.297, guard_end = 0.66 }, -- attack_move_01
        [23] = { guard_start = 0.297, guard_end = 0.713 }, -- attack_move_02
        [24] = { guard_start = 0.783, guard_end = 1.02 }, -- attack_move_03
        [31] = { guard_start = 0.35, guard_end = 2.353 }, -- attack_combo_3
    },
    chaos_lesser_mutated_poxwalker = {
        [70] = { guard_start = 1.584, guard_end = 1.754 }, -- attack_01
        [71] = { guard_start = 1.287, guard_end = 1.457 }, -- attack_02
        [78] = { guard_start = 0.868, guard_end = 1.038 }, -- attack_05
        [79] = { guard_start = 1.139, guard_end = 1.309 }, -- attack_03
        [80] = { guard_start = 1.115, guard_end = 1.285 }, -- attack_04
        [87] = { guard_start = 1.658, guard_end = 1.828 }, -- attack_move_01
        [88] = { guard_start = 1.627, guard_end = 1.797 }, -- attack_move_02
        [89] = { guard_start = 1.658, guard_end = 1.828 }, -- attack_move_03
        [90] = { guard_start = 2.162, guard_end = 2.332 }, -- attack_run_01
        [91] = { guard_start = 1.726, guard_end = 1.896 }, -- attack_run_02
    },
    chaos_mutated_poxwalker = {
        [70] = { guard_start = 1.584, guard_end = 1.754 }, -- attack_01
        [71] = { guard_start = 1.287, guard_end = 1.457 }, -- attack_02
        [78] = { guard_start = 0.868, guard_end = 1.038 }, -- attack_05
        [79] = { guard_start = 1.139, guard_end = 1.309 }, -- attack_03
        [80] = { guard_start = 1.115, guard_end = 1.285 }, -- attack_04
        [87] = { guard_start = 1.658, guard_end = 1.828 }, -- attack_move_01
        [88] = { guard_start = 1.627, guard_end = 1.797 }, -- attack_move_02
        [89] = { guard_start = 1.658, guard_end = 1.828 }, -- attack_move_03
        [90] = { guard_start = 2.162, guard_end = 2.332 }, -- attack_run_01
        [91] = { guard_start = 1.726, guard_end = 1.896 }, -- attack_run_02
    },
    chaos_newly_infected = {
        [41] = { guard_start = 1.167, guard_end = 1.337 }, -- attack_01
        [45] = { guard_start = 1.144, guard_end = 1.314 }, -- attack_02
        [47] = { guard_start = 0.593, guard_end = 0.763 }, -- attack_06
        [48] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [49] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [50] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [95] = { guard_start = 0.724, guard_end = 0.894 }, -- attack_move_01
        [96] = { guard_start = 0.88, guard_end = 1.05 }, -- attack_move_02
        [97] = { guard_start = 0.88, guard_end = 1.05 }, -- attack_move_03
    },
    chaos_ogryn_bulwark = {
        [0] = { guard_start = 0.859, guard_end = 1.202 }, -- attack_01
        [13] = { guard_start = 0.796, guard_end = 1.174 }, -- attack_02
        [15] = { guard_start = 1.417, guard_end = 1.753 }, -- attack_03
        [19] = { guard_start = 1.011, guard_end = 1.323 }, -- attack_move_01
    },
    chaos_ogryn_executor = {
        [10] = { guard_start = 1.351, guard_end = 1.521 }, -- attack_01
        [19] = { guard_start = 0.947, guard_end = 1.117 }, -- attack_down_01
        [24] = { guard_start = 1.19, guard_end = 1.36 }, -- attack_02
        [25] = { guard_start = 0.607, guard_end = 0.777 }, -- attack_03
        [26] = { guard_start = 0.455, guard_end = 0.625 }, -- attack_04
        [29] = { guard_start = 0.501, guard_end = 0.671 }, -- attack_05
        [30] = { guard_start = 0.386, guard_end = 0.556 }, -- attack_06
        [34] = { guard_start = 0.374, guard_end = 0.544 }, -- attack_pommel_01
        [35] = { guard_start = 0.621, guard_end = 0.791 }, -- attack_push_kick_01
        [36] = { guard_start = 0.324, guard_end = 0.494 }, -- attack_push_punch_01
        [38] = { guard_start = 1.466, guard_end = 1.636 }, -- attack_08
        [40] = { guard_start = 1.535, guard_end = 1.705 }, -- attack_07
        [43] = { guard_start = 0.399, guard_end = 0.569 }, -- attack_push_punch_02
        [44] = { guard_start = 0.3, guard_end = 0.47 }, -- attack_push_punch_03
        [45] = { guard_start = 0.571, guard_end = 0.741 }, -- attack_push_punch_05
        [46] = { guard_start = 0.574, guard_end = 0.744 }, -- attack_push_punch_06
        [50] = { guard_start = 1.411, guard_end = 1.581 }, -- attack_move_01
        [52] = { guard_start = 1.213, guard_end = 1.383 }, -- attack_move_02
        [53] = { guard_start = 0.936, guard_end = 1.106 }, -- attack_move_03
    },
    chaos_ogryn_gunner = {
        [31] = { guard_start = 0.448, guard_end = 0.618 }, -- attack_push_punch_01
        [32] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_push_kick_01
        [33] = { guard_start = 0.571, guard_end = 0.741 }, -- attack_push_01
    },
    chaos_ogryn_houndmaster = {
        [13] = { guard_start = 0.647, guard_end = 0.817 }, -- attack_03
        [14] = { guard_start = 0.713, guard_end = 0.883 }, -- attack_04
        [15] = { guard_start = 0.713, guard_end = 0.883 }, -- attack_05
    },
    chaos_plague_ogryn = {
        [11] = { guard_start = 0.532, guard_end = 0.702 }, -- attack_slam
        [12] = { guard_start = 0.941, guard_end = 1.111 }, -- attack_stomp
        [24] = { guard_start = 0.705, guard_end = 0.875 }, -- attack_catapult
    },
    chaos_poxwalker = {
        [70] = { guard_start = 1.584, guard_end = 1.754 }, -- attack_01
        [71] = { guard_start = 1.287, guard_end = 1.457 }, -- attack_02
        [78] = { guard_start = 0.868, guard_end = 1.038 }, -- attack_05
        [79] = { guard_start = 1.139, guard_end = 1.309 }, -- attack_03
        [80] = { guard_start = 1.115, guard_end = 1.285 }, -- attack_04
        [87] = { guard_start = 1.658, guard_end = 1.828 }, -- attack_move_01
        [88] = { guard_start = 1.627, guard_end = 1.797 }, -- attack_move_02
        [89] = { guard_start = 1.658, guard_end = 1.828 }, -- attack_move_03
        [90] = { guard_start = 2.162, guard_end = 2.332 }, -- attack_run_01
        [91] = { guard_start = 1.726, guard_end = 1.896 }, -- attack_run_02
    },
    chaos_spawn = {
        [55] = { guard_start = 0.547, guard_end = 0.717 }, -- attack_melee_claw
    },
    cultist_assault = {
        [180] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [181] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [216] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
        [217] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_02
        [218] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_03
        [219] = { guard_start = 0.942, guard_end = 1.112 }, -- attack_move_04
    },
    cultist_berzerker = {
        [0] = { guard_start = 0.313, guard_end = 0.483 }, -- attack_01
        [1] = { guard_start = 0.347, guard_end = 0.517 }, -- attack_02
        [3] = { guard_start = 0.347, guard_end = 0.517 }, -- attack_03
        [7] = { guard_start = 0.447, guard_end = 0.617 }, -- attack_04
        [8] = { guard_start = 0.417, guard_end = 0.987 }, -- attack_combo_standing_06
        [20] = { guard_start = 0.422, guard_end = 2.603 }, -- attack_move_combo_04_fast
        [21] = { guard_start = 0.45, guard_end = 2.909 }, -- attack_move_combo_08_fast
        [22] = { guard_start = 0.617, guard_end = 2.972 }, -- attack_move_combo_01_fast
    },
    cultist_captain = {
        [425] = { guard_start = 1.397, guard_end = 1.567 }, -- attack_01
        [429] = { guard_start = 1.19, guard_end = 1.36 }, -- attack_02
        [442] = { guard_start = 0.493, guard_end = 0.663 }, -- attack_knee_01
        [443] = { guard_start = 0.307, guard_end = 0.477 }, -- attack_kick_02
        [455] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
    },
    cultist_flamer = {
        [140] = { guard_start = 0.275, guard_end = 0.445 }, -- attack_push_kick_01
    },
    cultist_grenadier = {
        [61] = { guard_start = 0.574, guard_end = 0.744 }, -- attack_kick_01
        [62] = { guard_start = 0.324, guard_end = 0.494 }, -- attack_kick_02
    },
    cultist_gunner = {
        [164] = { guard_start = 0.455, guard_end = 0.625 }, -- attack_bayonet_01
        [165] = { guard_start = 0.639, guard_end = 0.809 }, -- attack_bayonet_02
        [167] = { guard_start = 1.102, guard_end = 1.272 }, -- attack_bayonet_04
        [168] = { guard_start = 1.213, guard_end = 1.383 }, -- attack_bayonet_05
    },
    cultist_melee = {
        [173] = { guard_start = 0.593, guard_end = 0.763 }, -- attack_06
        [174] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [175] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [176] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [219] = { guard_start = 0.613, guard_end = 0.783 }, -- attack_run_01
        [220] = { guard_start = 1.447, guard_end = 1.617 }, -- attack_run_02
        [221] = { guard_start = 1.38, guard_end = 1.55 }, -- attack_run_03
        [222] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
        [223] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_02
        [224] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_03
        [225] = { guard_start = 0.942, guard_end = 1.112 }, -- attack_move_04
    },
    cultist_shocktrooper = {
        [227] = { guard_start = 0.455, guard_end = 0.625 }, -- attack_bayonet_01
        [228] = { guard_start = 0.639, guard_end = 0.809 }, -- attack_bayonet_02
        [229] = { guard_start = 1.102, guard_end = 1.272 }, -- attack_bayonet_04
        [230] = { guard_start = 1.213, guard_end = 1.383 }, -- attack_bayonet_05
    },
    cultist_vanguard = {
        [40] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_01
        [44] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_02
        [46] = { guard_start = 0.779, guard_end = 0.949 }, -- attack_06
        [49] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [79] = { guard_start = 0.613, guard_end = 0.783 }, -- attack_run_01
        [82] = { guard_start = 0.981, guard_end = 1.151 }, -- attack_move_01
        [83] = { guard_start = 1.184, guard_end = 1.354 }, -- attack_move_02
        [180] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_01
        [184] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_02
        [186] = { guard_start = 0.779, guard_end = 0.949 }, -- attack_06
        [189] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [220] = { guard_start = 0.613, guard_end = 0.783 }, -- attack_run_01
        [223] = { guard_start = 0.981, guard_end = 1.151 }, -- attack_move_01
        [224] = { guard_start = 1.184, guard_end = 1.354 }, -- attack_move_02
    },
    renegade_assault = {
        [180] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [181] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [216] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
        [217] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_02
        [218] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_03
        [219] = { guard_start = 0.942, guard_end = 1.112 }, -- attack_move_04
    },
    renegade_berzerker = {
        [0] = { guard_start = 0.313, guard_end = 0.483 }, -- attack_01
        [1] = { guard_start = 0.347, guard_end = 0.517 }, -- attack_02
        [3] = { guard_start = 0.347, guard_end = 0.517 }, -- attack_03
        [5] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_down_01
        [7] = { guard_start = 0.447, guard_end = 0.617 }, -- attack_04
        [8] = { guard_start = 0.417, guard_end = 0.987 }, -- attack_combo_standing_06
        [17] = { guard_start = 0.697, guard_end = 3.327 }, -- attack_combo_01
        [18] = { guard_start = 0.517, guard_end = 3.12 }, -- attack_combo_04
        [19] = { guard_start = 0.55, guard_end = 3.487 }, -- attack_combo_08
    },
    renegade_captain = {
        [148] = { guard_start = 0.509, guard_end = 2.149 }, -- attack_swing_combo_04
        [429] = { guard_start = 1.19, guard_end = 1.36 }, -- attack_02
        [431] = { guard_start = 0.526, guard_end = 0.696 }, -- attack_04
        [455] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
    },
    renegade_executor = {
        [39] = { guard_start = 1.351, guard_end = 1.521 }, -- attack_01
        [41] = { guard_start = 1.121, guard_end = 1.291 }, -- attack_02
        [42] = { guard_start = 0.493, guard_end = 0.663 }, -- attack_03
        [43] = { guard_start = 0.573, guard_end = 0.743 }, -- attack_04
        [61] = { guard_start = 1.065, guard_end = 1.235 }, -- attack_move_02
        [62] = { guard_start = 1.361, guard_end = 1.531 }, -- attack_move_01
    },
    renegade_flamer = {
        [140] = { guard_start = 0.275, guard_end = 0.445 }, -- attack_push_kick_01
    },
    renegade_grenadier = {
        [61] = { guard_start = 0.574, guard_end = 0.744 }, -- attack_kick_01
        [62] = { guard_start = 0.324, guard_end = 0.494 }, -- attack_kick_02
    },
    renegade_gunner = {
        [153] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_push_kick_01
        [154] = { guard_start = 0.399, guard_end = 0.569 }, -- attack_pommel_01
    },
    renegade_melee = {
        [179] = { guard_start = 0.593, guard_end = 0.763 }, -- attack_06
        [180] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [181] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [182] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [213] = { guard_start = 0.613, guard_end = 0.783 }, -- attack_run_01
        [214] = { guard_start = 1.447, guard_end = 1.617 }, -- attack_run_02
        [215] = { guard_start = 1.38, guard_end = 1.55 }, -- attack_run_03
        [216] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
        [217] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_02
        [218] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_03
        [219] = { guard_start = 0.942, guard_end = 1.112 }, -- attack_move_04
    },
    renegade_plasma_gunner = {
        [46] = { guard_start = 0.593, guard_end = 0.763 }, -- attack_06
        [47] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [48] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [49] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [95] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
        [96] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_02
        [97] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_03
        [98] = { guard_start = 0.942, guard_end = 1.112 }, -- attack_move_04
    },
    renegade_radio_operator = {
        [153] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_push_kick_01
        [154] = { guard_start = 0.399, guard_end = 0.569 }, -- attack_pommel_01
    },
    renegade_rifleman = {
        -- Scab Shooter's bayonet attacks. Unlike every other breed, this one
        -- uses non-standard event names ("bayonet_..." instead of
        -- "attack_..."), per the game's own breed_actions data. All 9 bayonet
        -- attacks below, state indices included.
        [426] = { guard_start = 0.369, guard_end = 0.539 }, -- bayonet_attack_stab
        [429] = { guard_start = 0.347, guard_end = 0.517 }, -- bayonet_charge_hit
        [430] = { guard_start = 0.57,  guard_end = 0.74 },  -- bayonet_attack_sweep
        [433] = { guard_start = 0.602, guard_end = 0.772 }, -- bayonet_charge_hit_02
        [434] = { guard_start = 1.102, guard_end = 1.272 }, -- bayonet_attack_stab_02
        [437] = { guard_start = 0.547, guard_end = 0.717 }, -- bayonet_charge_hit_03
        [438] = { guard_start = 1.269, guard_end = 1.439 }, -- bayonet_charge_hit_04
        [439] = { guard_start = 1.102, guard_end = 1.272 }, -- bayonet_charge_hit_05
        [440] = { guard_start = 1.28,  guard_end = 1.45 },  -- bayonet_attack_sweep_02
    },
    renegade_shocktrooper = {
        [47] = { guard_start = 0.695, guard_end = 0.865 }, -- attack_05
        [48] = { guard_start = 0.645, guard_end = 0.815 }, -- attack_04
        [95] = { guard_start = 0.818, guard_end = 0.988 }, -- attack_move_01
        [96] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_02
        [97] = { guard_start = 0.991, guard_end = 1.161 }, -- attack_move_03
        [98] = { guard_start = 0.942, guard_end = 1.112 }, -- attack_move_04
    },
    renegade_sniper = {
        [50] = { guard_start = 0.399, guard_end = 0.569 }, -- attack_pommel_01
        [51] = { guard_start = 0.547, guard_end = 0.717 }, -- attack_kick_01
    },
    renegade_twin_captain_two = {
        [144] = { guard_start = 0.547, guard_end = 0.717 }, -- attack_kick_01
        [146] = { guard_start = 0.552, guard_end = 2.45 }, -- attack_swing_combo_02
        [147] = { guard_start = 0.552, guard_end = 2.3 }, -- attack_swing_combo_03
        [148] = { guard_start = 0.509, guard_end = 2.149 }, -- attack_swing_combo_04
        [151] = { guard_start = 0.493, guard_end = 0.663 }, -- attack_knee_01
        [156] = { guard_start = 0.783, guard_end = 1.187 }, -- attack_heavy_swing_fast
        [157] = { guard_start = 1.304, guard_end = 1.478 }, -- attack_heavy_swing_fast_02
        [158] = { guard_start = 1.417, guard_end = 1.62 }, -- attack_heavy_swing_moving
    },
    renegade_vanguard = {
        [40] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_01
        [44] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_02
        [46] = { guard_start = 0.779, guard_end = 0.949 }, -- attack_06
        [49] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [79] = { guard_start = 0.613, guard_end = 0.783 }, -- attack_run_01
        [82] = { guard_start = 0.981, guard_end = 1.151 }, -- attack_move_01
        [83] = { guard_start = 1.184, guard_end = 1.354 }, -- attack_move_02
        [180] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_01
        [184] = { guard_start = 1.474, guard_end = 1.644 }, -- attack_02
        [186] = { guard_start = 0.779, guard_end = 0.949 }, -- attack_06
        [189] = { guard_start = 0.58, guard_end = 0.75 }, -- attack_07
        [220] = { guard_start = 0.613, guard_end = 0.783 }, -- attack_run_01
        [223] = { guard_start = 0.981, guard_end = 1.151 }, -- attack_move_01
        [224] = { guard_start = 1.184, guard_end = 1.354 }, -- attack_move_02
    },
}

local BREED_UNBLOCKABLE = {
    chaos_beast_of_nurgle = true,
    cultist_mutant = true,
    chaos_poxwalker_bomber = true,
}

-- Per-breed auto-guard/parry whitelist: excludes specific enemy types, or a
-- whole tier (Regular/Elite/Specialist/Boss/Other), from auto-guard/parry
-- reactions entirely -- see the "Auto Guard Whitelist" tab in gambits_data.lua.
-- Nested in one table rather than several top-level locals: this file is at
-- Lua's 200-local VM ceiling (see guard_state's own comment).
--
-- breed_to_id/categories come from enumerating scripts/settings/breed/breeds
-- via Breed.is_minion, cross-checked against each breed's
-- tags.elite/tags.special/is_boss. Two deliberate departures from those raw
-- tags:
--   - cultist_vanguard/renegade_vanguard (Dreg/Scab Vanguard) carry no
--     elite/special/boss tag at all, but are grouped under Elite here.
--   - cultist_ritualist (+ its chaos_mutator_ritualist recolor, Dreg
--     Ritualist) carries no tag either, so it's filed under Regular alongside
--     every other untagged unit.
-- Several breed_names intentionally share one setting_id where they're
-- cosmetic recolors of the same enemy (chaos_hound/_mutator, etc.) rather than
-- a distinct threat worth toggling separately.
local guard_whitelist = {
    breed_to_id = {
        -- Regular
        chaos_armored_infected = "auto_guard_whitelist_armoured_groaner",
        cultist_melee = "auto_guard_whitelist_dreg_bruiser",
        cultist_ritualist = "auto_guard_whitelist_dreg_ritualist",
        chaos_mutator_ritualist = "auto_guard_whitelist_dreg_ritualist",
        cultist_assault = "auto_guard_whitelist_dreg_stalker",
        chaos_newly_infected = "auto_guard_whitelist_groaner",
        chaos_lesser_mutated_poxwalker = "auto_guard_whitelist_mutated_poxwalker",
        chaos_poxwalker = "auto_guard_whitelist_poxwalker",
        renegade_melee = "auto_guard_whitelist_scab_bruiser",
        renegade_rifleman = "auto_guard_whitelist_scab_shooter",
        renegade_assault = "auto_guard_whitelist_scab_stalker",
        chaos_mutated_poxwalker = "auto_guard_whitelist_tentacled_poxwalker",
        -- Elite
        chaos_ogryn_bulwark = "auto_guard_whitelist_bulwark",
        chaos_ogryn_executor = "auto_guard_whitelist_crusher",
        cultist_gunner = "auto_guard_whitelist_dreg_gunner",
        cultist_berzerker = "auto_guard_whitelist_dreg_rager",
        cultist_shocktrooper = "auto_guard_whitelist_dreg_shotgunner",
        cultist_vanguard = "auto_guard_whitelist_dreg_vanguard",
        chaos_ogryn_gunner = "auto_guard_whitelist_reaper",
        renegade_gunner = "auto_guard_whitelist_scab_gunner",
        renegade_executor = "auto_guard_whitelist_scab_mauler",
        renegade_plasma_gunner = "auto_guard_whitelist_scab_plasma_gunner",
        renegade_radio_operator = "auto_guard_whitelist_scab_radio_operator",
        renegade_berzerker = "auto_guard_whitelist_scab_rager",
        renegade_shocktrooper = "auto_guard_whitelist_scab_shotgunner",
        renegade_vanguard = "auto_guard_whitelist_scab_vanguard",
        -- Specialist
        chaos_armored_hound = "auto_guard_whitelist_armoured_poxhound",
        cultist_grenadier = "auto_guard_whitelist_dreg_tox_bomber",
        cultist_flamer = "auto_guard_whitelist_dreg_tox_flamer",
        cultist_mutant = "auto_guard_whitelist_mutant",
        cultist_mutant_mutator = "auto_guard_whitelist_mutant",
        chaos_hound = "auto_guard_whitelist_pox_hound",
        chaos_hound_mutator = "auto_guard_whitelist_pox_hound",
        chaos_poxwalker_bomber = "auto_guard_whitelist_poxburster",
        renegade_grenadier = "auto_guard_whitelist_scab_bomber",
        renegade_flamer = "auto_guard_whitelist_scab_flamer",
        renegade_flamer_mutator = "auto_guard_whitelist_scab_flamer",
        renegade_sniper = "auto_guard_whitelist_scab_sniper",
        renegade_netgunner = "auto_guard_whitelist_scab_trapper",
        -- Boss
        cultist_captain = "auto_guard_whitelist_admonition_champion",
        chaos_beast_of_nurgle = "auto_guard_whitelist_beast_of_nurgle",
        chaos_spawn = "auto_guard_whitelist_chaos_spawn",
        chaos_daemonhost = "auto_guard_whitelist_daemonhost",
        chaos_mutator_daemonhost = "auto_guard_whitelist_daemonhost",
        chaos_ogryn_houndmaster = "auto_guard_whitelist_pack_master",
        chaos_plague_ogryn = "auto_guard_whitelist_plague_ogryn",
        renegade_twin_captain_two = "auto_guard_whitelist_rinda_karnak",
        renegade_twin_captain = "auto_guard_whitelist_rodin_karnak",
        renegade_captain = "auto_guard_whitelist_scab_captain",
    },
    -- Category membership (master toggle id + the individual ids it gates).
    -- id_category is derived from this below, used by is_allowed.
    categories = {
        { key = "regular", master_id = "auto_guard_whitelist_master_regular", ids = {
            "auto_guard_whitelist_armoured_groaner", "auto_guard_whitelist_dreg_bruiser",
            "auto_guard_whitelist_dreg_ritualist", "auto_guard_whitelist_dreg_stalker",
            "auto_guard_whitelist_groaner", "auto_guard_whitelist_mutated_poxwalker",
            "auto_guard_whitelist_poxwalker", "auto_guard_whitelist_scab_bruiser",
            "auto_guard_whitelist_scab_shooter", "auto_guard_whitelist_scab_stalker",
            "auto_guard_whitelist_tentacled_poxwalker",
        }},
        { key = "elite", master_id = "auto_guard_whitelist_master_elite", ids = {
            "auto_guard_whitelist_bulwark", "auto_guard_whitelist_crusher",
            "auto_guard_whitelist_dreg_gunner", "auto_guard_whitelist_dreg_rager",
            "auto_guard_whitelist_dreg_shotgunner", "auto_guard_whitelist_dreg_vanguard",
            "auto_guard_whitelist_reaper", "auto_guard_whitelist_scab_gunner",
            "auto_guard_whitelist_scab_mauler", "auto_guard_whitelist_scab_plasma_gunner",
            "auto_guard_whitelist_scab_radio_operator", "auto_guard_whitelist_scab_rager",
            "auto_guard_whitelist_scab_shotgunner", "auto_guard_whitelist_scab_vanguard",
        }},
        { key = "specialist", master_id = "auto_guard_whitelist_master_specialist", ids = {
            "auto_guard_whitelist_armoured_poxhound", "auto_guard_whitelist_dreg_tox_bomber",
            "auto_guard_whitelist_dreg_tox_flamer", "auto_guard_whitelist_mutant",
            "auto_guard_whitelist_pox_hound", "auto_guard_whitelist_poxburster",
            "auto_guard_whitelist_scab_bomber", "auto_guard_whitelist_scab_flamer",
            "auto_guard_whitelist_scab_sniper", "auto_guard_whitelist_scab_trapper",
        }},
        { key = "boss", master_id = "auto_guard_whitelist_master_boss", ids = {
            "auto_guard_whitelist_admonition_champion", "auto_guard_whitelist_beast_of_nurgle",
            "auto_guard_whitelist_chaos_spawn", "auto_guard_whitelist_daemonhost",
            "auto_guard_whitelist_pack_master", "auto_guard_whitelist_plague_ogryn",
            "auto_guard_whitelist_rinda_karnak", "auto_guard_whitelist_rodin_karnak",
            "auto_guard_whitelist_scab_captain",
        }},
        -- No named units yet -- every real is_minion breed already resolved
        -- to Regular/Elite/Specialist/Boss above. Kept present (master toggle
        -- only) so the tab layout matches the requested design and there's
        -- somewhere to add a unit later without a structural change.
        { key = "other", master_id = "auto_guard_whitelist_master_other", ids = {} },
    },
    id_category = {},
}
for _, cat in ipairs(guard_whitelist.categories) do
    for _, id in ipairs(cat.ids) do
        guard_whitelist.id_category[id] = cat.key
    end
end

-- breed_name not in breed_to_id at all (e.g. a boss variant never
-- catalogued) fails OPEN -- auto-guard already defaults to reacting to
-- everything, so an unmapped breed should keep being guarded, not silently
-- stop.
guard_whitelist.is_allowed = function(breed_name)
    local setting_id = breed_name and guard_whitelist.breed_to_id[breed_name]
    if not setting_id then
        return true
    end
    local wl = cached_settings.guard_whitelist
    if not wl then
        return true
    end
    local category = guard_whitelist.id_category[setting_id]
    if category and wl.master[category] == false then
        return false
    end
    return wl.unit[setting_id] ~= false
end

-- Precompute each calibrated breed's average window once at load time, used
-- when the breed has SOME data but not the specific attack currently observed.
for _, timings in pairs(BREED_ATTACK_TIMINGS) do
    local sum_start, sum_end, n = 0, 0, 0
    for state_idx, w in pairs(timings) do
        sum_start = sum_start + w.guard_start
        sum_end   = sum_end + w.guard_end
        n = n + 1
    end
    if n > 0 then
        timings.__average = { guard_start = sum_start / n, guard_end = sum_end / n }
    end
end

-- Guard windows derived at runtime from the game's OWN shipped attack data,
-- keyed by attack animation EVENT NAME rather than the animation state index
-- BREED_ATTACK_TIMINGS above uses. Two reasons this exists:
--
--   1. Coverage. BREED_ATTACK_TIMINGS only holds breeds that were hand
--      calibrated live, and its state indices can only be discovered by
--      watching an attack actually happen. The Crusher (chaos_ogryn_executor)
--      has 21 distinct attack events and had ZERO entries, so every swing fell
--      through to the generic GUARD_START_T/GUARD_END_T window (1.4-1.5s) --
--      which is correct for exactly one of its attacks (attack_01, damage at
--      1.471s) and wrong for all the others. Its slow overhead attack_down_01
--      lands at 1.067s, ~330ms BEFORE that window even opens, so the guard
--      went up well after the hit had already connected.
--
--   2. The exact numbers already ship with the game. Every breed's
--      attack_anim_damage_timings (scripts/settings/breed/breed_actions/...)
--      states precisely when each attack's damage lands, and that table is
--      readable at runtime via a plain require.
--
-- The two offsets below were derived by comparing the existing hand-calibrated
-- BREED_ATTACK_TIMINGS entries against those shipped damage timings; they
-- reproduce all 18 renegade_melee + renegade_vanguard entries to 3 decimals:
--     guard_start = damage_timing - 0.120
--     guard_end   = damage_timing + 0.050
--
-- Nested in one table rather than several top-level locals: this file's
-- top-level chunk is at Lua's 200-local VM ceiling (see guard_state's own
-- comment), so this claims a single slot instead of six.
local derived_attack_timings = {
    LEAD = 0.12,  -- how far before the damage frame the guard should already be up
    TAIL = 0.05,  -- how long to keep holding past it
    -- smash_obstacle breaks doors/barricades, never the player, and reuses the
    -- same attack_NN event names with placeholder timings (renegade_melee's
    -- smash_obstacle attack_04 is a flat 0.600 against the real melee_attack
    -- 0.765). Including it would corrupt the real windows; the existing hand
    -- calibration excludes it for the same reason.
    ignored_actions = { smash_obstacle = true },
    by_breed = {},        -- breed -> (event_name -> window) | false when unavailable
    unit_event_name = {}, -- unit -> event name of its current in-flight attack
}

-- Built lazily per breed, first time one of its units spawns or attacks, then
-- cached (including a `false` negative cache so a breed with no usable action
-- data isn't re-scanned every frame).
derived_attack_timings.get = function(breed_name)
    local cached = derived_attack_timings.by_breed[breed_name]
    if cached ~= nil then
        return cached
    end

    local ok, breed_actions = pcall(require, "scripts/settings/breed/breed_actions")
    local actions = ok and breed_actions and breed_actions[breed_name]
    if not actions then
        derived_attack_timings.by_breed[breed_name] = false
        return false
    end

    local out
    for action_name, data in pairs(actions) do
        if type(data) == "table" and data.attack_anim_damage_timings
            and not derived_attack_timings.ignored_actions[action_name] then
            for event_name, damage_t in pairs(data.attack_anim_damage_timings) do
                if type(damage_t) == "number" then
                    out = out or {}
                    local existing = out[event_name]
                    -- No breed actually declares the same event under two
                    -- non-obstacle actions today; if one ever does, prefer the
                    -- later damage frame so the guard can't be raised early and
                    -- already dropped again before the real hit connects.
                    if not existing or damage_t > existing.damage then
                        out[event_name] = {
                            damage      = damage_t,
                            guard_start = damage_t - derived_attack_timings.LEAD,
                            guard_end   = damage_t + derived_attack_timings.TAIL,
                        }
                    end
                end
            end
        end
    end

    derived_attack_timings.by_breed[breed_name] = out or false
    return out or false
end

-- Pre-allocated scratch tables for GC-efficient per-frame state / time polling.
local _anim_state_scratch = {}
local _anim_time_scratch  = {}

local function get_unit_forward(unit)
    local ok_r, rot = pcall(Unit.world_rotation, unit, 1)
    if not ok_r or not rot then return nil end
    local ok_f, fwd = pcall(Quaternion_forward, rot)
    if not ok_f then return nil end
    return fwd
end

-- Same mechanism already confirmed working for the Poxburster push feature
-- (see the attack_lunge handler's own comment for the full source citation
-- and live verification). BLACKBOARDS[unit].perception.target_unit is
-- local-only Lua state -- only ever written by whoever's actually running
-- that enemy's AI (the dedicated server), so it reads nil for every real
-- client in a real mission. target_unit_id is the field the server actually
-- replicates. Fails closed (nil/failed read -> false, not true) on purpose:
-- an unnecessary guard is a much smaller cost than never guarding at all.
local function unit_targets_me(enemy_unit, player_unit)
    local ok, target_unit = pcall(function()
        local unit_spawner = Managers.state.unit_spawner
        local game_object_id = unit_spawner:game_object_id(enemy_unit)
        if not game_object_id then return nil end
        local target_unit_id = GameSession.game_object_field(Managers.state.game_session:game_session(), game_object_id, "target_unit_id")
        if not target_unit_id or target_unit_id == NetworkConstants.invalid_game_object_id then return nil end
        return unit_spawner:unit(target_unit_id)
    end)
    return ok and target_unit == player_unit
end

local function check_power_attack_incoming(player_unit)
    local player_pos = POSITION_LOOKUP[player_unit]
    if not player_pos then return false, false end

    -- When the player is dodging, Dodge.is_dodging() returns true for melee attacks
    -- and the game's reach/cone shrinkage causes the incoming attack to miss.
    -- Raising the guard is unnecessary and suppresses the counter-swing pulse.
    if Dodge.is_dodging(player_unit, "melee") then
        return false, false
    end

    local range = cached_settings.auto_guard_range or 4
    local range_sq = range * range
    local heavy_only = cached_settings.auto_guard_heavy_only
    local now = Managers.time:time("main") or 0

    local facing_check_enabled = cached_settings.enable_guard_facing_check
    local facing_dot = cached_settings.guard_facing_dot or -1

    -- Shift the whole guard/parry detection window earlier for weapons whose
    -- own action takes measurably longer to actually start after the input
    -- is injected (see PARRY_TRIGGER_LEAD_OFFSET above) -- preserves window
    -- width, just moves it earlier in the enemy's attack timeline.
    local parry_lead_offset = get_parry_trigger_lead_offset(guard_state.weapon_cache.weapon_template)
    local effective_guard_start_t = GUARD_START_T - parry_lead_offset
    local effective_guard_end_t = GUARD_END_T - parry_lead_offset

    local push_enabled = cached_settings.enable_guard_push_swarm
    local push_count = 0
    local push_range_sq, player_fwd
    if push_enabled then
        push_range_sq = (cached_settings.guard_push_range or 3) ^ 2
        local unit_data_ext = ScriptUnit_has_extension(player_unit, "unit_data_system")
        local first_person_component = unit_data_ext and unit_data_ext:read_component("first_person")
        player_fwd = first_person_component and Quaternion_forward(first_person_component.rotation)
    end

    local extension_manager = Managers.state and Managers.state.extension
    if not extension_manager then return false, false end

    local entities = extension_manager:get_entities("MinionHuskLocomotionExtension")
    if not next(entities) then
        entities = extension_manager:get_entities("MinionLocomotionExtension")
        if not next(entities) then return false, false end
    end

    local should_guard = false

    for unit, _ in pairs(entities) do
        local health_ext = ScriptUnit_has_extension(unit, "health_system")
        if not (health_ext and health_ext:is_alive()) then goto continue_guard end

        local enemy_pos = POSITION_LOOKUP[unit]
        if not enemy_pos then goto continue_guard end

        local diff = enemy_pos - player_pos
        local dist_sq = Vector3_dot(diff, diff)
        if dist_sq > range_sq then goto continue_guard end

        -- A staggered enemy isn't actually about to land a hit -- it was
        -- just interrupted, often by our own successful parry. Without this
        -- check, its stale attack-window tracking (populated before the
        -- stagger happened) can sit valid for up to ATTACK_ANIM_WINDOW
        -- (3s) and spuriously re-trigger another guard/parry the moment it
        -- recovers, even though nothing new is actually incoming -- the
        -- spurious second parry immediately after a successful one.
        --
        -- NOTE: this checks blackboard.behavior.move_state == "stagger",
        -- NOT blackboard.stagger.type. Per bt_stagger_action.lua that field is
        -- only ever cleared in
        -- init_values, which runs once at spawn, not after each stagger
        -- recovers, so once ANY stagger ever happened it stayed "set"
        -- forever, permanently excluding that enemy from all future guard/
        -- parry consideration. move_state is different: set to "stagger" on
        -- BtStaggerAction.enter and explicitly reset to "idle" once the
        -- stagger animation actually finishes -- a genuine
        -- currently-true/false signal.
        local ok_stagger, is_staggered = pcall(function()
            local bb = BLACKBOARDS[unit]
            local behavior = bb and bb.behavior
            return behavior and behavior.move_state == "stagger"
        end)
        if ok_stagger and is_staggered then
            unit_attack_end_times[unit]   = nil
            unit_attack_is_heavy[unit]    = nil
            unit_attack_start_times[unit] = nil
            derived_attack_timings.unit_event_name[unit] = nil
            goto continue_guard
        end

        -- Expire stale event-based windows.
        local end_t = unit_attack_end_times[unit]
        if end_t and now >= end_t then
            unit_attack_end_times[unit]   = nil
            unit_attack_is_heavy[unit]    = nil
            unit_attack_start_times[unit] = nil
            derived_attack_timings.unit_event_name[unit] = nil
            end_t = nil
        end

        local breed = _unit_breed_name[unit]
        local in_window = false

        -- Read the current animation state index once; used by Tier 0 below and
        -- reused by the existing sig-based tier instead of reading it twice.
        local ok_s0, s_tbl0, s_n0 = pcall(Unit.animation_get_state, unit, _anim_state_scratch)
        local state_idx = (ok_s0 and s_n0 and s_n0 > 0) and s_tbl0[1] or nil

        local tier0_applies = false

        -- Tier -1 (highest priority): exact per-attack window derived from the
        -- breed's own shipped damage timings, matched by the event name of the
        -- attack actually in flight. Both more precise and far broader in
        -- coverage than the hand-calibrated state-index table below, so it gets
        -- first refusal; everything else stays as fallback for anything it
        -- can't resolve.
        if end_t and breed then
            local event_name = derived_attack_timings.unit_event_name[unit]
            local breed_timings = event_name and derived_attack_timings.get(breed)
            local timing = breed_timings and breed_timings[event_name]
            if timing then
                tier0_applies = true
                if not heavy_only or unit_attack_is_heavy[unit] then
                    local elapsed = now - (unit_attack_start_times[unit] or now)
                    if elapsed >= (timing.guard_start - parry_lead_offset) and elapsed <= (timing.guard_end - parry_lead_offset) then
                        in_window = true
                    end
                end
            end
        end

        if not tier0_applies and end_t and breed and BREED_ATTACK_TIMINGS[breed] then
            local timing = state_idx and BREED_ATTACK_TIMINGS[breed][state_idx]
            timing = timing or BREED_ATTACK_TIMINGS[breed].__average
            if timing then
                tier0_applies = true
                if not heavy_only or unit_attack_is_heavy[unit] then
                    local elapsed = now - (unit_attack_start_times[unit] or now)
                    if elapsed >= (timing.guard_start - parry_lead_offset) and elapsed <= (timing.guard_end - parry_lead_offset) then
                        in_window = true
                    end
                end
            end
        end

        local sigs
        if not tier0_applies then
        -- Primary polling: state machine node index.
        -- Fires guard when animation_get_time[1] is in [GUARD_START_T, GUARD_END_T].
        sigs = breed and _breed_attack_state_sigs[breed]
        if sigs then
            if state_idx and sigs[state_idx] then
                -- Arm end_t/is_heavy for stale-window cleanup and heavy_only filtering.
                if not end_t then
                    unit_attack_start_times[unit] = now
                    unit_attack_end_times[unit]   = now + ATTACK_ANIM_WINDOW
                    unit_attack_is_heavy[unit]    = true
                    end_t = unit_attack_end_times[unit]
                end
                if heavy_only and not unit_attack_is_heavy[unit] then
                    goto continue_guard
                end
                local ok_t, t_tbl, t_n = pcall(Unit.animation_get_time, unit, _anim_time_scratch)
                if ok_t and t_n and t_n > 0 then
                    local t = t_tbl[1]
                    if t >= effective_guard_start_t and t <= effective_guard_end_t then
                        in_window = true
                    end
                end
                -- time unreadable or outside guard window
            end
        end

        -- Fallback: wall-clock elapsed from the attack event timestamp.
        -- Only used for breeds with no state-sig table.  When sigs exist, the attack
        -- event fires partway into the charge state (measured ~218 ms in for groaners),
        -- so start_times lags state entry by that offset.  Layer A (animation_get_time)
        -- fires at state_entry+GUARD_START_T; Layer B would fire ~218 ms later, producing
        -- a spurious second guard window after the hit.  Skip it when Layer A is available.
        if not in_window and end_t and not sigs then
            if not heavy_only or unit_attack_is_heavy[unit] then
                local elapsed = now - (unit_attack_start_times[unit] or now)
                if elapsed >= effective_guard_start_t and elapsed < effective_guard_end_t then
                    in_window = true
                end
            end
        end
        end

        if in_window then
            if not should_guard and not BREED_UNBLOCKABLE[breed] then
                local guard_worthy = true
                if facing_check_enabled then
                    local enemy_fwd = get_unit_forward(unit)
                    if enemy_fwd then
                        local to_player = Vector3_normalize(player_pos - enemy_pos)
                        guard_worthy = Vector3_dot(enemy_fwd, to_player) >= facing_dot
                    end
                end
                if guard_worthy and cached_settings.enable_guard_targets_me_only then
                    guard_worthy = unit_targets_me(unit, player_unit)
                end
                if guard_worthy and not guard_whitelist.is_allowed(breed) then
                    guard_worthy = false
                end
                if guard_worthy then
                    should_guard = true
                end
            end

            if push_enabled and dist_sq <= push_range_sq then
                if not player_fwd then
                    push_count = push_count + 1
                else
                    local to_enemy = Vector3_normalize(enemy_pos - player_pos)
                    if Vector3_dot(player_fwd, to_enemy) >= MELEE_FOV_DOT then
                        push_count = push_count + 1
                    end
                end
            end
        end

        ::continue_guard::
    end

    local should_push = push_enabled and push_count >= (cached_settings.guard_push_swarm_threshold or 3)

    return should_guard, should_push
end

-- "Attack canceling": while genuinely mid-attack/riposte and thus unable to
-- chain directly into a fresh action_parry_special (confirmed missing for
-- the Duelling Sword specifically, see guard_state.riposte_action_names),
-- hold block first -- action_block CAN interrupt an attack -- then switch to
-- injecting parry. Confirmed from source (action_handler.lua's chain
-- validation, _validate_single_chain_action): block->parry has NO chain_time
-- entry at all, so once action_block is actually the running action it
-- validates on the very next tick -- minimum_hold_time is not consulted
-- there, it only gates the unrelated block-release/stop-input path. The
-- min_hold wait below is therefore just a defensive buffer for the single
-- frame or two before player_attack_chain_active flips false (which the
-- start_action hook does the instant action_block itself starts) -- in the
-- normal case that flip already makes this function fall through to the
-- direct-inject branch above before min_hold would ever matter. When not
-- mid-attack, a direct chain already exists (already idle, or already mid a
-- parry that can re-chain into another), so this just injects parry
-- directly as before. A field on guard_state rather than a top-level local
-- -- see its own comment for why.
guard_state.want_parry_input = function(action_name)
    local weapon_name = guard_state.weapon_cache.weapon_template and guard_state.weapon_cache.weapon_template.name
    local pattern = weapon_name and weapon_name:match("^(combatsword_p%d+)_")

    -- Devil's Claw (any mark) explicitly excluded from this whole technique
    -- by request -- it already has a direct, fast riposte->parry chain and
    -- never needed it. Checked here, not just left to riposte_action_names,
    -- because light/heavy attacks are detected separately by substring and
    -- aren't weapon-specific -- this is the one place that's authoritative
    -- for every case, not just the riposte one.
    if pattern == "combatsword_p1" then
        guard_state.parry_cancel.active = false
        return action_name == guard_state.weapon_cache.parry_input_key
    end

    if not guard_state.player_attack_chain_active then
        guard_state.parry_cancel.active = false
        return action_name == guard_state.weapon_cache.parry_input_key
    end

    if not guard_state.parry_cancel.active then
        guard_state.parry_cancel.active = true
        guard_state.parry_cancel.block_start_t = Managers.time:time("main") or 0
    end

    local now = Managers.time:time("main") or 0
    local min_hold = (pattern and guard_state.block_min_hold_time[pattern]) or 0.25
    if (now - guard_state.parry_cancel.block_start_t) < min_hold then
        return action_name == "action_two_hold"
    end
    return action_name == guard_state.weapon_cache.parry_input_key
end

local _get = function(func, self, action_name)
    if self.type ~= "Ingame" then
        return func(self, action_name)
    end

    if cached_settings.enable_guard_push_swarm and guard_state.pushing and guard_state.weapon_cache.is_melee_equipped then
        for _, name in ipairs(PUSH_INPUT_NAMES) do
            if action_name == name then
                return true
            end
        end
    end

    -- Poxburster auto-push: same block->push combo, independent trigger
    -- (scheduled by a specific Poxburster's lunge, not the swarm threshold).
    if cached_settings.enable_poxburster_push and poxburster_state.push_pulse_active and guard_state.weapon_cache.is_melee_equipped then
        for _, name in ipairs(PUSH_INPUT_NAMES) do
            if action_name == name then
                return true
            end
        end
    end

    -- Standalone auto-guard (always-on, independent of keybind).
    -- Injects action_two_hold (the raw InputService input that the action_input_parser
    -- maps to the "block" action input via the weapon template's action_inputs table).
    -- Only applies when a melee weapon is equipped; ranged weapons use action_two_hold
    -- for ADS and must not have it forced true.
    --
    -- For parry-priority weapons, also engages while genuinely mid-riposte
    -- even with no threat currently detected (guard_state.blocking false):
    -- live-measured, the cancel-into-block attempt otherwise sits idle
    -- until the NEXT attack happens to be detected, at which point the
    -- riposte's own chain_time has often long since elapsed and the whole
    -- point of canceling early is lost -- e.g. single-target testing showed
    -- 1-2s riposte-to-parry gaps instead of the ~0.35s this is meant to
    -- achieve. Deliberately NOT extended to light/heavy (see
    -- guard_state.player_mid_riposte's own comment) or to the plain-block
    -- (non-parry-priority) case below -- both would cancel real player
    -- actions into block with no threat present.
    if cached_settings.enable_auto_guard and not guard_state.skip_for_input and guard_state.weapon_cache.is_melee_equipped then
        local want_guard_priority = cached_settings.enable_parry_priority and guard_state.weapon_cache.has_parry
        if want_guard_priority and (guard_state.blocking or guard_state.player_mid_riposte) then
            if (action_name == guard_state.weapon_cache.parry_input_key or action_name == "action_two_hold")
               and guard_state.want_parry_input(action_name) then
                return true
            end
        elseif guard_state.blocking and action_name == "action_two_hold" then
            return true
        end
    end

    if not cached_settings.enable_triggerbot then
        return func(self, action_name)
    end

    if cached_settings.triggerbot_require_main_weapon and not guard_state.weapon_cache.is_main_equipped then
        return func(self, action_name)
    end

    local keybind = cached_settings.triggerbot_keybind
    local keybind_active = not next(keybind) or input_state.triggerbot_pressed

    -- Melee auto-fight: keybind held + melee weapon equipped
    if keybind_active and guard_state.weapon_cache.is_melee_equipped then
        local want_guard_priority = cached_settings.enable_parry_priority and guard_state.weapon_cache.has_parry
        -- See the standalone auto-guard branch above for why mid-riposte
        -- bypasses guard_state.blocking here for parry-priority weapons only.
        if cached_settings.enable_auto_guard and not guard_state.skip_for_input
           and (guard_state.blocking or (want_guard_priority and guard_state.player_mid_riposte)) then
            -- Power attack incoming: inject action_two_hold (the raw input the
            -- action_input_parser maps to the "block" weapon action) -- or the
            -- weapon's own parry input instead, when available and preferred.
            if want_guard_priority then
                if (action_name == guard_state.weapon_cache.parry_input_key or action_name == "action_two_hold")
                   and guard_state.want_parry_input(action_name) then
                    return true
                end
            elseif guard_state.blocking and action_name == "action_two_hold" then
                return true
            end
        else
            -- Power-weapon activation: pulse weapon_extra_action for one press duration,
            -- then hold action_one_hold false until the animation window elapses.
            if melee_state.activating then
                if action_name == melee_state.activate_input_key then
                    -- Re-pulse the activation key every MELEE_PRESS_CYCLE until the
                    -- update loop observes special_active == true and clears melee_state.activating.
                    local elapsed = (Managers.time:time("main") or 0) - melee_state.activate_start_t
                    local cycle_pos = elapsed % MELEE_PRESS_CYCLE
                    return cycle_pos < MELEE_PRESS_DURATION
                end
                if action_name == "action_one_hold" then
                    return false
                end
            end
            if action_name == "action_one_hold" then
                if not melee_state.enemy_in_range and melee_state.heavy_phase == 0 then
                    return false
                end
                local now = Managers.time:time("main")
                -- Once committed to a heavy charge, see it through even if the target
                -- briefly steps out of range (flinch/knockback during charge-up).
                if melee_state.heavy_phase == 1 then
                    return true
                elseif melee_state.heavy_phase == 2 then
                    return false
                elseif melee_state.target_needs_heavy then
                    -- Phase 0: start a new heavy charge.
                    melee_state.heavy_phase   = 1
                    melee_state.heavy_start_t = now
                    return true
                else
                    -- Light attack: pulse briefly.
                    local elapsed = now - melee_press_last_t
                    local inject
                    if elapsed >= MELEE_PRESS_CYCLE then
                        melee_press_last_t = now
                        inject = true
                    else
                        inject = elapsed < MELEE_PRESS_DURATION
                    end
                    return inject
                end
            end
        end
        return func(self, action_name)
    end

    -- Ranged triggerbot path: only intercept attack inputs
    if action_name ~= "action_one_hold" and action_name ~= "action_one_pressed" then
        return func(self, action_name)
    end

    if not keybind_active then
        return func(self, action_name)
    end

    local can_fire = cached_settings.triggerbot_use_raycast and is_reticle_on_enemy() or not cached_settings.triggerbot_use_raycast and aim_target_state.has_target

    -- Hold fire on a target already carrying enough toxin to finish it.
    --
    -- Only for the non-raycast path: Raycast Mode runs the equivalent check
    -- inside is_reticle_on_enemy against the unit the ray actually hit, which
    -- is strictly better than the last aim target used here (that can be stale
    -- while the reticle sits on something else). The has_target path had no
    -- such check at all, and the aim pass keeps a saturated enemy selected
    -- whenever nothing else is available -- so without this the triggerbot kept
    -- emptying the magazine into a target that was already dead on its feet.
    if can_fire and not cached_settings.triggerbot_use_raycast
        and is_toxin_saturated and aim_target_state.last_unit then
        local ok, saturated = pcall(is_toxin_saturated, aim_target_state.last_unit)
        if ok and saturated then
            can_fire = false
        end
    end

    if not can_fire then
        return func(self, action_name)
    end

    -- Surgical crit-wait: suppress fire if waiting for more stacks will crit
    if cached_settings.wait_for_crits then
        local player_unit = Managers.player:local_player(1)
        player_unit = player_unit and player_unit.player_unit
        if player_unit then
            local crit_action = predict_crit_wait(player_unit)
            if crit_action == "wait" then
                return false
            end
        end
    end

    local fire_mode = guard_state.weapon_cache.fire_mode

    if action_name == "action_one_hold" and fire_mode == "full_auto" then
        if not cached_settings.enable_tap_fire then
            return true
        end
        local fire_interval, current_time = get_fire_interval()
        local elapsed = current_time - last_auto_fire_pulse_t
        if elapsed >= fire_interval then
            last_auto_fire_pulse_t = current_time
            return true
        end
        return elapsed < AUTO_FIRE_PULSE_DURATION
    end

    -- "charge" weapons (e.g. plasma gun) turned out NOT to be hold-then-release
    -- weapons at all -- confirmed by direct testing: holding action_one_hold
    -- alone only fires once and then does nothing; the base (uncharged) shot
    -- actually needs repeated discrete presses, same as a semi-auto weapon.
    -- (A separate charged-shot mechanic exists too -- hold action_two_hold,
    -- then press action_one_pressed while still holding -- but that's not
    -- implemented here yet, this only fixes the base/uncharged fire.)
    if action_name == "action_one_pressed" and (fire_mode == "semi_auto" or fire_mode == "charge") then
        -- For semi-auto weapons, fire once per latency cycle to avoid sending too many fire events
        local fire_interval, current_time = get_fire_interval()
        if current_time - last_semi_auto_fire_time >= fire_interval then
            last_semi_auto_fire_time = current_time
            return true
        end
        return false
    end

    return func(self, action_name)
end

local timing_debug_state = {
    recent_events = {}, -- unit -> { event_name, state_idx, is_heavy, t, breed }
    player_last_health = nil,
    player_last_toughness = nil,
}

local function _on_attack_anim_event(unit, event_name, now)
    -- Reset per-attack; combo attacks each get a fresh window.
    -- Duplicate fires (host + listen-server same frame) use the same `now`, so safe.
    unit_attack_start_times[unit] = now
    unit_attack_end_times[unit] = now + ATTACK_ANIM_WINDOW
    unit_attack_is_heavy[unit]  = event_name:sub(1, 12) == "attack_move_" or event_name:sub(1, 11) == "attack_run_"
    -- Drives the derived per-attack guard window (see derived_attack_timings).
    derived_attack_timings.unit_event_name[unit] = event_name

    local breed = _unit_breed_name[unit]
    if not breed then
        -- TEMP: this is the exact failure the Scab Shooter/renegade_rifleman
        -- report is chasing -- our own cache (populated by
        -- MinionAnimationExtension.init) has no entry for this unit at the
        -- moment its attack event fires. Try a direct read of the unit's own
        -- breed data (bypassing our cache entirely) to find out whether the
        -- breed info genuinely isn't available yet, or whether our init hook
        -- specifically missed this unit.
        if cached_settings.enable_timing_debug_scan then
            local ok_direct, direct_breed = pcall(function()
                local ud_ext = ScriptUnit_has_extension(unit, "unit_data_system")
                local b = ud_ext and ud_ext:breed()
                return b and b.name
            end)
            mod:echo(string.format(
                "[timing_scan] EVENT breed=NIL (cache miss) event=%s direct_read=%s t=%.3f",
                event_name, ok_direct and tostring(direct_breed) or "ERROR", now
            ))
        end
        return
    end

    -- Snapshot the charge-state index; add to the sig table if unseen.
    local ok_s, s_tbl, s_n = pcall(Unit.animation_get_state, unit, _anim_state_scratch)
    local state_idx = (ok_s and s_n and s_n > 0) and s_tbl[1] or nil
    if state_idx then
        local sigs = _breed_attack_state_sigs[breed]
        if not sigs then sigs = {} ; _breed_attack_state_sigs[breed] = sigs end
        if not sigs[state_idx] then
            sigs[state_idx] = true
            mod:info("[gambits][guard] new state sig: breed=%s event=%s heavy=%s state[1]=%s",
                breed, event_name, tostring(unit_attack_is_heavy[unit]), tostring(state_idx))
        end
    end

    if cached_settings.enable_timing_debug_scan then
        timing_debug_state.recent_events[unit] = {
            event_name = event_name,
            state_idx  = state_idx,
            is_heavy   = unit_attack_is_heavy[unit],
            t          = now,
            breed      = breed,
        }
        mod:echo(string.format("[timing_scan] EVENT breed=%s event=%s state=%s heavy=%s t=%.3f",
            breed, event_name, tostring(state_idx), tostring(unit_attack_is_heavy[unit]), now))
    end

    if cached_settings.enable_poxburster_push and breed == "chaos_poxwalker_bomber" and event_name == "attack_lunge" then
        local player = Managers.player:local_player(1)
        local player_unit = player and player.player_unit
        if player_unit then
            -- Fail CLOSED: only push if the blackboard read succeeds AND
            -- positively confirms this Poxburster is targeting the local
            -- player. Previously defaulted to true (fail open) on the theory
            -- that a wasted push was safer than missing a real one -- but
            -- real-world reports showed it reacting to every flying
            -- Poxburster regardless of who it was actually after, which is
            -- worse: it yanks the camera away from whatever you're doing for
            -- a threat that was never actually yours.
            --
            -- NOTE: perception.target_unit (via BLACKBOARDS[unit]) is only
            -- ever written by whoever is actually running this minion's AI --
            -- confirmed from source (minion_perception_extension.lua) it's a
            -- plain Lua field set directly in memory, never itself networked.
            -- The server ALSO replicates a separate numeric field,
            -- target_unit_id, via GameSession.set_game_object_field -- that's
            -- the one a client actually receives. Reading the raw blackboard
            -- field instead meant this always read nil for every real client,
            -- always nil across repeated lunges, even 0.5s later, ruling out
            -- a replication-timing delay. This reads the
            -- replicated field the same way player_unit_fx_extension.lua does,
            -- which works identically for host and client since it's reading
            -- the one value the server actually sends out.
            local targets_me = false
            local ok_net, target_unit = pcall(function()
                local unit_spawner = Managers.state.unit_spawner
                local game_object_id = unit_spawner:game_object_id(unit)
                if not game_object_id then return nil end
                local target_unit_id = GameSession.game_object_field(Managers.state.game_session:game_session(), game_object_id, "target_unit_id")
                if not target_unit_id or target_unit_id == NetworkConstants.invalid_game_object_id then return nil end
                return unit_spawner:unit(target_unit_id)
            end)
            if ok_net and target_unit then
                targets_me = target_unit == player_unit
            end

            if targets_me then
                -- At zero latency (solo Meatgrinder) a delay of 0 lands the push with "inhumanly precise" timing --
                -- meaning the attack_lunge event itself already arrives exactly
                -- when the Poxburster is in range, with no animation-progression
                -- wait built in. As a real client, that same event is received
                -- one-way-latency late (the AI decision happens server-side --
                -- see darktide-game-reference), so any configured delay on top
                -- only makes the push later still. Unlike the projectile lead
                -- fix, this does NOT use the full RTT: the push action itself is
                -- client-predicted with zero round-trip cost (confirmed from
                -- source, action_push.lua -- is_predicted = true, no is_server
                -- gate), so there's no second one-way leg to compensate for,
                -- only the single one-way lateness of the notification itself.
                local base_delay = (cached_settings.poxburster_push_delay_ms or 0) * 0.001
                local one_way_latency = get_lag_compensation_time() * 0.5
                local delay = math_max(0, base_delay - one_way_latency)
                poxburster_state.pending[unit] = now + delay
            end
        end
    end
end

-- Attack event names to probe at unit spawn. index_by_animation_event returns the
-- same numeric index that rpc_minion_anim_event carries, so pre-populating the cache
-- here makes the client path work without waiting for the server to fire any event.
local KNOWN_ATTACK_EVENTS = {
    "attack_01", "attack_02", "attack_03", "attack_04", "attack_05",
    "attack_combo_standing_06",
    "attack_move_01", "attack_move_02", "attack_move_03", "attack_move_04",
    "attack_run_01",  "attack_run_02",  "attack_run_03",
    -- renegade_rifleman's bayonet charge uses a completely different naming
    -- convention from every other breed (confirmed real from
    -- scripts/settings/breed/breed_actions/renegade/renegade_rifleman_actions.lua)
    -- -- this is exactly why it was never tracked before: the "attack_" prefix
    -- filter silently rejected these before ever reaching our tracking code.
    "bayonet_charge_hit", "bayonet_charge_hit_02", "bayonet_charge_hit_03",
    "bayonet_charge_hit_04", "bayonet_charge_hit_05",
    -- Same breed's STATIONARY bayonet attack ("melee_attack" in the behavior
    -- tree, as opposed to "bayonet_charge_attack") uses yet another distinct
    -- set of names, also confirmed real from the same source file.
    "bayonet_attack_stab", "bayonet_attack_stab_02",
    "bayonet_attack_sweep", "bayonet_attack_sweep_02",
    -- renegade_twin_captain's real melee moveset, confirmed from
    -- scripts/settings/breed/breed_actions/renegade/renegade_twin_captain_actions.lua
    -- -- already matches the "attack_" prefix fine, just never pre-seeded.
    "attack_kick_01", "attack_kick_02",
    -- chaos_poxwalker_bomber's (Poxburster) lunge, confirmed real from
    -- scripts/settings/breed/breed_actions/chaos/chaos_poxwalker_bomber_actions.lua
    -- (lunge_anim_event = "attack_lunge") -- same "attack_" prefix, also just
    -- never pre-seeded. This is exactly why auto-push only ever worked while
    -- hosting: as host, MinionAnimationExtension.anim_event delivers the
    -- event NAME directly, no lookup needed; as a client joining someone
    -- else's game, the event arrives via rpc_minion_anim_event as a numeric
    -- index, which can only resolve back to "attack_lunge" through this same
    -- pre-seeded cache -- unseeded, that resolution silently returns nothing
    -- and the push logic never even sees the event fire.
    "attack_lunge",
}

-- Checks for any known attack-event naming convention. Most breeds use
-- "attack_"; renegade_rifleman's bayonet charge uses "bayonet_" instead
-- (confirmed real from source) -- kept as a single shared check so both hook
-- paths below stay consistent if another breed-specific prefix turns up later.
local function _is_attack_event_name(name)
    return name:sub(1, 7) == "attack_" or name:sub(1, 8) == "bayonet_"
end

-- Populate unit->breed map and attack-index cache on spawn (runs on both server and client).
mod:hook_safe("MinionAnimationExtension", "init", function(self, extension_init_context, unit, extension_init_data, ...)
    local breed = extension_init_data and extension_init_data.breed
    if not breed or not breed.name then return end
    _unit_breed_name[unit] = breed.name
    local cache = _breed_attack_idx_cache[breed.name]
    if not cache then
        cache = {}
        _breed_attack_idx_cache[breed.name] = cache
    end

    local function seed(ev)
        local ok_h, has = pcall(Unit.has_animation_event, unit, ev)
        if ok_h and has then
            local ok_i, idx = pcall(Unit.index_by_animation_event, unit, ev)
            if ok_i and idx and not cache[idx] then
                cache[idx] = ev
            end
        end
    end

    for _, ev in ipairs(KNOWN_ATTACK_EVENTS) do
        seed(ev)
    end

    -- Also seed every attack event this breed ACTUALLY declares, read from its
    -- own shipped action data rather than the hand-maintained list above. That
    -- list only ever covered 13 event names, which is why this cache silently
    -- lost most of some breeds' movesets: the Crusher alone has 21 attack
    -- events, and 13 of them (attack_06/07/08, attack_down_01, attack_reach_up,
    -- attack_pommel_01, attack_push_kick_01, attack_push_punch_01-06) appear
    -- nowhere in KNOWN_ATTACK_EVENTS.
    --
    -- This is exactly the failure mode already documented for attack_lunge
    -- above, and it is why the problem is MULTIPLAYER-ONLY: hosting (and the
    -- Meatgrinder) takes the MinionAnimationExtension.anim_event path, which
    -- hands over the event NAME directly and needs no cache at all, so every
    -- attack registers fine. As a client in someone else's mission the event
    -- instead arrives through rpc_minion_anim_event as a bare numeric index,
    -- and an index with no cache entry resolves to nothing and is dropped --
    -- so those 13 Crusher attacks were never even seen by the guard logic, let
    -- alone timed. Enumerating from the breed's own data closes the gap for
    -- every breed at once instead of one hand-added name at a time.
    local derived = derived_attack_timings.get(breed.name)
    if derived then
        for ev, _ in pairs(derived) do
            seed(ev)
        end
    end
end)

-- SERVER / HOST path: event name is available directly from the extension method.
mod:hook_safe("MinionAnimationExtension", "anim_event", function(self, event_name, ...)
    if not event_name or not _is_attack_event_name(event_name) then return end
    local unit = self._unit
    if not unit then return end
    _on_attack_anim_event(unit, event_name, (Managers.time and Managers.time:time("main")) or 0)
end)

-- Build a breed-level {event_index -> event_name} cache by intercepting Unit.animation_event.
-- On a listen server the server calls Unit.animation_event(unit, name) before sending the RPC,
-- so by the time rpc_minion_anim_event fires on the local client the cache is already populated.
local _orig_unit_anim_event = Unit.animation_event
Unit.animation_event = function(unit, event_name)
    local idx = _orig_unit_anim_event(unit, event_name)
    -- Uses the shared _is_attack_event_name check rather than a bare "attack_"
    -- prefix test, which would miss "bayonet_" (renegade_rifleman's naming
    -- convention). Harmless today only because bayonet indices get pre-seeded
    -- another way at unit spawn; checking properly here closes the gap for the
    -- next off-convention breed instead of relying on that pre-seed.
    if event_name and _is_attack_event_name(event_name) and unit then
        local breed_name = _unit_breed_name[unit]
        if breed_name then
            local cache = _breed_attack_idx_cache[breed_name]
            if not cache then
                cache = {}
                _breed_attack_idx_cache[breed_name] = cache
            end
            if not cache[idx] then
                cache[idx] = event_name
            end
        end
    end
    return idx
end

-- CLIENT path: event arrives as an index; resolve via the breed cache.
mod:hook_safe("AnimationSystem", "rpc_minion_anim_event", function(self, channel_id, unit_id, event_index)
    local unit_spawner = Managers.state and Managers.state.unit_spawner
    if not unit_spawner then return end
    local unit = unit_spawner:unit(unit_id)
    if not unit then return end

    local breed_name = _unit_breed_name[unit]
    local cache = breed_name and _breed_attack_idx_cache[breed_name]
    local event_name = cache and cache[event_index]

    if not event_name or not _is_attack_event_name(event_name) then return end
    _on_attack_anim_event(unit, event_name, (Managers.time and Managers.time:time("main")) or 0)
end)
mod:hook("InputService", "_get", _get)
mod:hook("InputService", "_get_simulate", _get)

-- Exports needed by gambits.lua's own fixed_update tick, which still owns
-- the per-frame orchestration (calling into these) even though the
-- implementations now live here.
M.guard_whitelist = guard_whitelist
M.guard_state = guard_state
M.poxburster_state = poxburster_state
M.melee_state = melee_state
M.timing_debug_state = timing_debug_state
M.check_power_attack_incoming = check_power_attack_incoming
M.should_skip_guard_for_user_input = should_skip_guard_for_user_input
M.check_enemy_in_melee_range = check_enemy_in_melee_range
M.weapon_has_power_special = weapon_has_power_special
M.weapon_has_parry = weapon_has_parry
M.get_parry_input_key = get_parry_input_key
M.is_void_shield_active = is_void_shield_active
M.get_heavy_timings = get_heavy_timings
M._is_weapon_special_active = _is_weapon_special_active
M.get_power_special_input_key = get_power_special_input_key
M._get_windup_power_stacks = _get_windup_power_stacks
M.PUSH_PULSE_DURATION = PUSH_PULSE_DURATION
M.PUSH_PULSE_COOLDOWN = PUSH_PULSE_COOLDOWN
M.HEAVY_COMMIT_SLACK = HEAVY_COMMIT_SLACK
M.HEAVY_SWING_BUFFER = HEAVY_SWING_BUFFER

return M
