local mod = get_mod("darktide-lua-gambits")
local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

-- A visible box around Psyker-marked enemies (the base game's own mark is
-- a faint glow, easy to miss). See psyker_mark_tag.lua's own header for the
-- full design/verification history -- this is a plain mod:hook_safe onto
-- an existing vanilla HUD element's update, not a registered HUD element
-- of its own, so a simple io_dofile is all loading it needs.
mod:io_dofile('darktide-lua-gambits/scripts/mods/gir489/psyker_mark_tag')

-- Engine aliases, duplicated here since target_priority.lua's own copies
-- (moved out along with the functions that used to live here) don't cover
-- gambits.lua's own remaining code (refresh_settings, fixed_update).
local math_rad = math.rad
local math_cos = math.cos
local math_atan2 = math.atan2
local math_asin = math.asin
local ScriptUnit_has_extension = ScriptUnit.has_extension
local ScriptUnit_extension = ScriptUnit.extension
local Quaternion_forward = Quaternion.forward

-- Also duplicated -- refresh_settings still builds a breed-priority lookup
-- from this, even though target_priority.lua now owns the runtime read side.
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

local HALF_PI = math.pi / 2

-- unit -> breed name; breed name -> {event_index -> event_name}
-- (moved here from later in the file: was declared after its first use in
-- auto_aim_priority_targets, which meant that use silently hit an undefined
-- global instead of this local)
local _unit_breed_name        = {}

-- force_smooth_override: set true immediately on a teammate's death to force
-- smooth aim without delay (moved here for the same reason as the
-- declaration above -- was used in auto_aim_priority_targets over 2000 lines
-- before its declaration, meaning it always read as an undefined global).
local force_smooth_override = false
-- Exposed to target_priority.lua as a getter (not the raw value) since a
-- plain boolean isn't a shared reference in Lua -- injecting the value once
-- via set_deps would freeze it at load time. The closure reads the real
-- upvalue above on every call instead.
local function get_force_smooth_override() return force_smooth_override end

-- Auto-guard, parry-assist, and Poxburster push-reaction detection now live
-- in their own file -- see melee_defense.lua's own header for why. Deps
-- injected once via set_deps() further down, right after the last of them
-- (is_reticle_on_enemy) is actually defined.
local MeleeDefense = mod:io_dofile('darktide-lua-gambits/scripts/mods/gir489/melee_defense')

local input_state = {
    aim_button_pressed = false,
    triggerbot_pressed = false,
}
local aim_target_state = {
    has_target = false,
    last_unit = nil,
    last_zone = nil,
    last_zone_blocked_frames = 0,
    smooth_yaw = nil,
    smooth_pitch = nil,
    smooth_locked = false, -- true une fois le crosshair arrivé sur la cible
}

-- Smooth aim state


local BREED_PRIORITY_MAP = {
    -- Hound
    chaos_hound = "target_hounds", --Pox Hound
    chaos_hound_mutator = "target_hounds", --Pox Hound
    chaos_armored_hound = "target_hounds", -- Armored Hound
    -- Boss Enemies
    chaos_beast_of_nurgle = "target_bosses", --Beast of Nurgle
    chaos_plague_ogryn = "target_bosses", --Plague Ogryn
    chaos_spawn = "target_bosses", --Chaos Spawn
    cultist_captain = "target_bosses", --Admontion Champion
    renegade_captain = "target_bosses", --Scab Captain
    renegade_twin_captain = "target_bosses", --Rodin Karnak
    renegade_twin_captain_two = "target_bosses", --Rinda Karnak
    chaos_daemonhost = "target_bosses", --Daemonhost (with special check below)
    chaos_mutator_daemonhost = "target_bosses", --Daemonhost (with special check below)
    chaos_ogryn_houndmaster = "target_bosses", --Houndmaster
    -- Trappers
    renegade_netgunner = "target_netgunners", --Trapper
    -- Flamers
    cultist_flamer = "target_flamers", --Dreg Tox Flamer
    renegade_flamer = "target_flamers", --Scab Flamer
    renegade_flamer_mutator = "target_flamers", --Scab Flamer
    -- Sniper
    renegade_sniper = "target_snipers", --Sniper
    -- Poxbursters
    chaos_poxwalker_bomber = "target_poxwalkers", --Poxburster
    -- Bombers
    cultist_grenadier = "target_bombers", --Dreg Tox Bomber
    renegade_grenadier = "target_bombers", --Scab Bomber
    -- Gunners
    cultist_shocktrooper = "target_gunners", --Dreg Shotgunner
    cultist_gunner = "target_gunners", --Dreg Gunner
    renegade_gunner = "target_gunners", --Scab Gunner
    renegade_plasma_gunner = "target_gunners", --Scab Plasmer Gunner
    renegade_shocktrooper = "target_gunners", --Scab Shotgunner
    -- Ragers
    cultist_berzerker = "target_berzerkers", --Dreg Rager
    renegade_berzerker = "target_berzerkers", --Scab Rager
    -- Mauler
    renegade_executor = "target_mauler", --Scab Mauler
    -- Mutants
    cultist_mutant = "target_mutants", --Mutant
    cultist_mutant_mutator = "target_mutants", --Mutant
    -- Bulwark
    chaos_ogryn_bulwark = "target_bulwarks", --Bulwark
    renegade_vanguard = "target_vanguards", --Vanguard (shield-wielding, but NOT an elite -- separate slider so players can opt out of the ammo cost)
    cultist_vanguard = "target_dreg_vanguards", --Dreg Vanguard (name inferred from the cultist_/renegade_ pairing pattern -- not independently confirmed, worth double-checking in-game)
    --Crusher
    chaos_ogryn_executor = "target_crushers", --Crusher
    -- Reaper
    chaos_ogryn_gunner = "target_reapers", --Reaper

    -- Melee (regular)
    chaos_armored_infected = "target_melee_regular", -- Amoured Groaner
    chaos_lesser_mutated_poxwalker = "target_melee_regular", -- Mutated Poxwalker
    chaos_mutated_poxwalker = "target_melee_regular", --Tentacled Poxwalker
    chaos_mutator_ritualist = "target_melee_regular", -- Dreg Ritualist
    chaos_newly_infected = "target_melee_regular", -- Groaner
    chaos_poxwalker = "target_melee_regular", -- Poxwalker
    cultist_melee = "target_melee_regular", -- Dreg Bruiser
    cultist_ritualist = "target_melee_regular", -- Dreg Ritualist
    renegade_melee = "target_melee_regular", -- Scab Bruiser

    -- Ranged (regular)
    cultist_assault = "target_ranged_regular", -- Dreg Stalker
    renegade_assault = "target_ranged_regular", -- Scab Stalker
    renegade_radio_operator = "target_ranged_regular", -- Scab Radio Operator
    renegade_rifleman = "target_ranged_regular" -- Scab Shooter
}

local cached_settings = {}
local function refresh_settings()
    cached_settings.enable_triggerbot = mod:get("enable_triggerbot")
    cached_settings.triggerbot_keybind = mod:get("triggerbot_keybind")
    cached_settings.triggerbot_use_raycast = mod:get("triggerbot_use_raycast")
    cached_settings.triggerbot_weakspot_only = mod:get("triggerbot_weakspot_only")
    cached_settings.trigger_min_interval_ms = mod:get("trigger_min_interval_ms") or 1
    cached_settings.melee_attack_mode = mod:get("melee_attack_mode") or "auto"
    cached_settings.enable_tap_fire = mod:get("enable_tap_fire")
    cached_settings.triggerbot_respect_priority = mod:get("triggerbot_respect_priority")
    cached_settings.require_main_weapon = mod:get("require_main_weapon")
    cached_settings.triggerbot_require_main_weapon = mod:get("triggerbot_require_main_weapon")
    cached_settings.use_mouse2_fallback = mod:get("use_mouse2_fallback")
    cached_settings.enable_fov_check = mod:get("enable_fov_check")
    cached_settings.enable_hard_lock = mod:get("enable_hard_lock")
    cached_settings.fov_angle = mod:get("fov_angle")
    cached_settings.disable_when_teammates_are_dead = mod:get("disable_when_teammates_are_dead")
    cached_settings.priority_profile = mod:get("priority_profile")
    cached_settings.enable_spread_compensation = mod:get("enable_spread_compensation")
    cached_settings.wait_for_crits = mod:get("wait_for_crits")
    cached_settings.enable_auto_guard = mod:get("enable_auto_guard")
    cached_settings.auto_guard_range = mod:get("auto_guard_range")
    cached_settings.auto_guard_heavy_only = mod:get("auto_guard_heavy_only")
    cached_settings.enable_parry_priority = mod:get("enable_parry_priority")
    cached_settings.enable_no_interrupt_input = mod:get("enable_no_interrupt_input")
    cached_settings.no_interrupt_while_sprinting = mod:get("no_interrupt_while_sprinting")
    cached_settings.no_interrupt_while_moving = mod:get("no_interrupt_while_moving")
    cached_settings.no_interrupt_while_attacking = mod:get("no_interrupt_while_attacking")
    cached_settings.enable_guard_facing_check = mod:get("enable_guard_facing_check")
    cached_settings.enable_guard_targets_me_only = mod:get("enable_guard_targets_me_only")
    do
        local angle = mod:get("guard_facing_angle") or 100
        cached_settings.guard_facing_dot = math_cos(math_rad(angle * 0.5))
    end
    cached_settings.enable_guard_push_swarm = mod:get("enable_guard_push_swarm")
    cached_settings.guard_push_swarm_threshold = mod:get("guard_push_swarm_threshold") or 3
    cached_settings.guard_push_range = mod:get("guard_push_range") or 3
    cached_settings.enable_weakspot_debug_scan = mod:get("enable_weakspot_debug_scan")
    cached_settings.enable_timing_debug_scan = mod:get("enable_timing_debug_scan")
    cached_settings.enable_poxburster_push = mod:get("enable_poxburster_push")
    cached_settings.poxburster_push_delay_ms = mod:get("poxburster_push_delay_ms") or 0
    cached_settings.enable_latency_auto_adjust = mod:get("enable_latency_auto_adjust")
    cached_settings.latency_check_interval = mod:get("latency_check_interval") or 0.5
    cached_settings.enable_attack_type_debug_scan = mod:get("enable_attack_type_debug_scan")
    cached_settings.enable_smooth_aim = mod:get("enable_smooth_aim")
    cached_settings.smooth_aim_speed = mod:get("smooth_aim_speed")
    cached_settings.smooth_aim_ease = mod:get("smooth_aim_ease") or 8
    cached_settings.smooth_aim_when_teammate_are_dead = mod:get("smooth_aim_when_teammate_dead")
    cached_settings.crosshair_priority = mod:get("crosshair_priority")
    cached_settings.prioritize_closest_distance = mod:get("prioritize_closest_distance")
    cached_settings.enable_projectile_lead = mod:get("enable_projectile_lead")
    cached_settings.projectile_lead_compensation_percent = mod:get("projectile_lead_compensation_percent") or 0
    cached_settings.projectile_aim_zone = mod:get("projectile_aim_zone") or "head"
    cached_settings.prioritize_desperado_highlighted = mod:get("prioritize_desperado_highlighted")
    cached_settings.desperado_override_duration = mod:get("desperado_override_duration") or 20
    cached_settings.prioritize_psyker_marked = mod:get("prioritize_psyker_marked")
    cached_settings.psyker_stop_override_at_stacks = mod:get("psyker_stop_override_at_stacks") or 15
    cached_settings.psyker_mark_max_hp_percent = mod:get("psyker_mark_max_hp_percent") or 100
    cached_settings.prioritize_adamant_pounced = mod:get("prioritize_adamant_pounced")
    cached_settings.adamant_pounce_override_without_tag = mod:get("adamant_pounce_override_without_tag")
    cached_settings.prioritize_toxined_targets = mod:get("prioritize_toxined_targets")
    cached_settings.toxin_ignore_at_stacks = mod:get("toxin_ignore_at_stacks") or 15
    cached_settings.toxin_auto_lethal_stacks = mod:get("toxin_auto_lethal_stacks")
    cached_settings.toxin_auto_safety_margin = mod:get("toxin_auto_safety_margin") or 10

    -- Auto Guard Whitelist: built from MeleeDefense.guard_whitelist.categories
    -- (melee_defense.lua's own single source of truth for ids/categories)
    -- rather than repeating the id list a third time here.
    do
        local gw = MeleeDefense.guard_whitelist
        local master, unit = {}, {}
        for _, cat in ipairs(gw.categories) do
            master[cat.key] = mod:get(cat.master_id)
            for _, id in ipairs(cat.ids) do
                unit[id] = mod:get(id)
            end
        end
        cached_settings.guard_whitelist = { master = master, unit = unit }
    end

    -- Build a [class][breed_name] -> priority lookup table for get_breed_priority.
    local pt = cached_settings.priority_target or {}
    for class, prefix in pairs(PROFILE_PREFIXES) do
        local class_tbl = pt[class] or {}
        for breed_name, base_key in pairs(BREED_PRIORITY_MAP) do
            class_tbl[breed_name] = mod:get(prefix .. base_key) or 0
        end
        pt[class] = class_tbl
    end
    cached_settings.priority_target = pt
end
refresh_settings()

mod.on_setting_changed = function(setting_id)
    refresh_settings()
end


-- Projectile physics, latency compensation, spread/crit prediction, and
-- weapon fire-mode detection now live in their own file -- see
-- ballistics.lua's own header. Deps injected via set_deps() right here,
-- since both cached_settings and aim_target_state already exist by this
-- point in the file.
local Ballistics = mod:io_dofile('darktide-lua-gambits/scripts/mods/gir489/ballistics')
Ballistics.set_deps({
    cached_settings = cached_settings,
    aim_target_state = aim_target_state,
})

-- Enemy scanning/priority scoring, the reticle-on-enemy raycast check, and
-- the aim-priority orchestrator now live in their own file -- see
-- target_priority.lua's own header.
local TargetPriority = mod:io_dofile('darktide-lua-gambits/scripts/mods/gir489/target_priority')
TargetPriority.set_deps({
    cached_settings = cached_settings,
    aim_target_state = aim_target_state,
    input_state = input_state,
    _unit_breed_name = _unit_breed_name,
    Ballistics = Ballistics,
    get_force_smooth_override = get_force_smooth_override,
})


local function is_main_weapon_equipped()
    local player = Managers.player:local_player_safe(1)
    if not player or not player.player_unit then
        return false
    end

    local unit_data_ext = ScriptUnit_extension(player.player_unit, "unit_data_system")
    if not unit_data_ext then
        return false
    end

    local inventory_component = unit_data_ext:read_component("inventory")
    if not inventory_component then
        return false
    end

    -- slot_secondary is the main weapon (ranged), slot_primary is the melee weapon
    local wielded_slot = inventory_component.wielded_slot
    return wielded_slot == "slot_secondary"
end

local function is_melee_weapon_equipped()
    local player = Managers.player:local_player_safe(1)
    if not player or not player.player_unit then return false end
    local unit_data_ext = ScriptUnit_extension(player.player_unit, "unit_data_system")
    if not unit_data_ext then return false end
    local inventory_component = unit_data_ext:read_component("inventory")
    if not inventory_component then return false end
    return inventory_component.wielded_slot == "slot_primary"
end


-- Two independent keys can each activate aim/triggerbot; the combined state
-- is true if EITHER is held. Tracked separately per key so releasing one
-- doesn't incorrectly turn things off while the other is still held.
local _aim_key1_held = false
local _aim_key2_held = false
local _triggerbot_key1_held = false
local _triggerbot_key2_held = false

-- Safeguard against a confirmed real DMF bug: it can keep calling a
-- keybind's function_call callback even after the keybind's own setting
-- shows as unassigned in the options menu -- the handler still receives
-- is_pressed=true/false matching physical key presses on a key the settings
-- UI displays as empty. This cross-checks
-- the actual saved setting value before accepting a "pressed" callback.
-- Deliberately fails OPEN (treats as bound, doesn't block) in every
-- uncertain case -- a stuck-on keybind is a real but recoverable annoyance;
-- silently blocking a WORKING keybind due to an unexpected value shape
-- would be a worse, harder-to-notice failure. Only actively blocks when
-- we're fully confident the saved value is a genuinely empty key list.
local function keybind_setting_is_bound(setting_id)
    local ok, keys = pcall(function() return mod:get(setting_id) end)
    if not ok then return true end
    if type(keys) ~= "table" then return true end
    return #keys > 0
end

mod.toggle_aim = function(is_pressed)
    if is_pressed and not keybind_setting_is_bound("use_custom_aim_key") then
        is_pressed = false
    end
    _aim_key1_held = is_pressed
    input_state.aim_button_pressed = _aim_key1_held or _aim_key2_held
end

mod.toggle_aim_2 = function(is_pressed)
    if is_pressed and not keybind_setting_is_bound("use_custom_aim_key_2") then
        is_pressed = false
    end
    _aim_key2_held = is_pressed
    input_state.aim_button_pressed = _aim_key1_held or _aim_key2_held
end

mod.toggle_triggerbot = function(is_pressed)
    if is_pressed and not keybind_setting_is_bound("triggerbot_keybind") then
        is_pressed = false
    end
    _triggerbot_key1_held = is_pressed
    input_state.triggerbot_pressed = _triggerbot_key1_held or _triggerbot_key2_held
end

mod.toggle_triggerbot_2 = function(is_pressed)
    if is_pressed and not keybind_setting_is_bound("triggerbot_keybind_2") then
        is_pressed = false
    end
    _triggerbot_key2_held = is_pressed
    input_state.triggerbot_pressed = _triggerbot_key1_held or _triggerbot_key2_held
end


MeleeDefense.set_deps({
    cached_settings = cached_settings,
    is_reticle_on_enemy = TargetPriority.is_reticle_on_enemy,
    is_toxin_saturated = TargetPriority.is_toxin_saturated,
    get_lag_compensation_time = Ballistics.get_lag_compensation_time,
    unit_breed_name = _unit_breed_name,
    aim_target_state = aim_target_state,
    input_state = input_state,
    get_fire_interval = Ballistics.get_fire_interval,
    predict_crit_wait = Ballistics.predict_crit_wait,
})

-- TEMP: replicates get_all_enemies' psyker-mark logic exactly, exposing
-- every intermediate value, since the setting/outline system/mark detection
-- all individually check out but the feature still doesn't work in practice.
mod._debug_psyker_check = function()
    local extension_manager = Managers.state and Managers.state.extension
    if not extension_manager then return "no extension_manager" end

    local entities = extension_manager:get_entities("MinionHuskLocomotionExtension")
    local used_husk = true
    if not next(entities) then
        entities = extension_manager:get_entities("MinionLocomotionExtension")
        used_husk = false
        if not next(entities) then return "no entities at all" end
    end

    local psyker_mark_check_active = cached_settings.prioritize_psyker_marked

    local outline_system = nil
    local ok, sys = pcall(function()
        return extension_manager:has_system("outline_system") and extension_manager:system("outline_system")
    end)
    outline_system = ok and sys or nil

    local results = {}
    for unit, _ in pairs(entities) do
        local health_extension = ScriptUnit_has_extension(unit, "health_system")
        local is_alive = health_extension and health_extension:is_alive()
        local unit_data_ext = ScriptUnit_has_extension(unit, "unit_data_system")
        local breed = unit_data_ext and unit_data_ext:breed()
        local breed_name = breed and breed.name
        local marked = outline_system and TargetPriority.is_psyker_marked(outline_system, unit)
        if marked or (breed_name == "cultist_vanguard") then
            results[#results + 1] = string.format(
                "breed=%s alive=%s marked=%s base_priority=%s",
                tostring(breed_name), tostring(is_alive), tostring(marked),
                tostring(breed_name and TargetPriority.get_breed_priority(breed_name, unit))
            )
        end
    end

    return string.format(
        "used_husk=%s psyker_setting=%s outline_system=%s | %s",
        tostring(used_husk), tostring(psyker_mark_check_active), tostring(outline_system ~= nil),
        table.concat(results, " || ")
    )
end


mod:hook_safe("PlayerUnitFirstPersonExtension", "fixed_update", function(self, unit, dt, t, frame)
    -- Refresh once per tick, unconditionally: InputService._get/_get_simulate
    -- read MeleeDefense.guard_state.weapon_cache instead of recomputing per input-action
    -- poll (see its declaration above for the measured ~85x/tick redundancy
    -- this replaced). The underlying helpers already return safe defaults
    -- with no player/weapon, so this is correct even before the alive-check
    -- below.
    do
        local wc = MeleeDefense.guard_state.weapon_cache
        local wt, fm, ads = Ballistics.get_current_weapon_info()
        wc.weapon_template = wt
        wc.fire_mode = fm
        wc.is_ads = ads
        wc.is_melee_equipped = is_melee_weapon_equipped()
        wc.is_main_equipped = is_main_weapon_equipped()
        wc.has_parry = MeleeDefense.weapon_has_parry(wt)
        wc.parry_input_key = MeleeDefense.get_parry_input_key(wt)
    end

    local player = Managers.player:local_player(1)
    if not player or not player:unit_is_alive() then
        MeleeDefense.guard_state.blocking = false
        MeleeDefense.guard_state.pushing = false
        MeleeDefense.guard_state.push_pulse_last_t = -math.huge
        MeleeDefense.melee_state.enemy_in_range = false
        MeleeDefense.melee_state.target_unit = nil
        MeleeDefense.melee_state.target_needs_heavy  = false
        MeleeDefense.melee_state.target_needs_thrust = false
        MeleeDefense.melee_state.heavy_phase = 0
        MeleeDefense.melee_state.activating = false
        MeleeDefense.guard_state.player_attack_chain_active = false
        MeleeDefense.poxburster_state.reacting_unit = nil
        return
    end

    -- Auto guard: run scan when standalone guard is on, or when melee auto-fight is active
    local keybind = cached_settings.triggerbot_keybind
    local keybind_active = not next(keybind) or input_state.triggerbot_pressed

    if cached_settings.enable_timing_debug_scan then
        local function log_hit(now_t, source, amount)
            mod:echo(string.format("[timing_scan] HIT TAKEN (%s) t=%.3f amount=%.1f", source, now_t, amount))
            for hit_unit, info in pairs(MeleeDefense.timing_debug_state.recent_events) do
                local age = now_t - info.t
                if age >= 0 and age <= 3.0 then
                    mod:echo(string.format(
                        "[timing_scan]   candidate: breed=%s event=%s state=%s heavy=%s elapsed_since_event=%.3f",
                        info.breed, info.event_name, tostring(info.state_idx), tostring(info.is_heavy), age))
                end
            end
        end

        local now_t = Managers.time:time("main") or 0

        local health_ext = ScriptUnit_has_extension(unit, "health_system")
        local cur_health = health_ext and health_ext:is_alive() and health_ext:current_health()
        if cur_health then
            if MeleeDefense.timing_debug_state.player_last_health and cur_health < MeleeDefense.timing_debug_state.player_last_health then
                log_hit(now_t, "health", MeleeDefense.timing_debug_state.player_last_health - cur_health)
            end
            MeleeDefense.timing_debug_state.player_last_health = cur_health
        end

        local toughness_ext = ScriptUnit_has_extension(unit, "toughness_system")
        local ok_t, cur_toughness = pcall(function() return toughness_ext and toughness_ext:current_toughness_percent() end)
        if ok_t and cur_toughness then
            if MeleeDefense.timing_debug_state.player_last_toughness and cur_toughness < MeleeDefense.timing_debug_state.player_last_toughness then
                log_hit(now_t, "toughness", MeleeDefense.timing_debug_state.player_last_toughness - cur_toughness)
            end
            MeleeDefense.timing_debug_state.player_last_toughness = cur_toughness
        end
    end

    local melee_equipped = MeleeDefense.guard_state.weapon_cache.is_melee_equipped
    local melee_mode_active = cached_settings.enable_triggerbot and keybind_active and melee_equipped

    local should_push = false
    if cached_settings.enable_auto_guard or melee_mode_active then
        MeleeDefense.guard_state.blocking, should_push = MeleeDefense.check_power_attack_incoming(unit)
    else
        MeleeDefense.guard_state.blocking = false
    end

    -- Clean slate once we're no longer trying to guard at all, so a future
    -- cancel sequence starts its min-hold timer fresh rather than reusing a
    -- stale block_start_t from an unrelated earlier attempt.
    if not MeleeDefense.guard_state.blocking then
        MeleeDefense.guard_state.parry_cancel.active = false
    end

    MeleeDefense.guard_state.skip_for_input = MeleeDefense.should_skip_guard_for_user_input(unit)

    local now = Managers.time:time("main") or 0
    if should_push and (now - MeleeDefense.guard_state.push_pulse_last_t) >= MeleeDefense.PUSH_PULSE_COOLDOWN then
        MeleeDefense.guard_state.push_pulse_last_t = now
    end
    MeleeDefense.guard_state.pushing = (now - MeleeDefense.guard_state.push_pulse_last_t) < MeleeDefense.PUSH_PULSE_DURATION

    for pox_unit, fire_at in pairs(MeleeDefense.poxburster_state.pending) do
        local health_ext = ScriptUnit_has_extension(pox_unit, "health_system")
        local pox_alive = health_ext and health_ext:is_alive()
        if not pox_alive then
            MeleeDefense.poxburster_state.pending[pox_unit] = nil
        elseif now >= fire_at and not MeleeDefense.guard_state.weapon_cache.is_melee_equipped then
            -- Can't actually push without melee out (see the _get hook below),
            -- so don't bother with the camera turn either -- it was previously
            -- firing on its own with nothing to follow it up, which is just a
            -- pointless interruption while holding a ranged weapon, ability,
            -- grenade, or other item.
            MeleeDefense.poxburster_state.pending[pox_unit] = nil
        elseif now >= fire_at and not MeleeDefense.poxburster_state.reacting_unit then
            MeleeDefense.poxburster_state.pending[pox_unit] = nil
            -- Capture the player's exact current orientation, compute the
            -- target, and snap straight there -- restored exactly in the
            -- reacting_unit block below once the push resolves.
            local pox_pos = POSITION_LOOKUP[pox_unit]
            local player_pos = POSITION_LOOKUP[unit]
            if pox_pos and player_pos then
                local ud = ScriptUnit_extension(unit, "unit_data_system")
                local fp_comp = ud and ud:read_component("first_person")
                -- pcall's second return value must NOT be captured through an
                -- `and` chain -- `A and B and pcall(f)` truncates to pcall's
                -- first value only, silently dropping fwd.
                local ok, fwd = false, nil
                if fp_comp and fp_comp.rotation then
                    ok, fwd = pcall(Quaternion_forward, fp_comp.rotation)
                end
                if ok and fwd then
                    local orig_pitch = math_asin(math.clamp(fwd.z, -1, 1))
                    local orig_yaw   = math_atan2(fwd.y, fwd.x) - HALF_PI
                    local to_pox = pox_pos - player_pos
                    local target_yaw = math_atan2(to_pox.y, to_pox.x) - HALF_PI
                    local flat_dist = math.sqrt(to_pox.x * to_pox.x + to_pox.y * to_pox.y)
                    local target_pitch = math_atan2(to_pox.z, flat_dist)

                    MeleeDefense.poxburster_state.reacting_unit = pox_unit
                    MeleeDefense.poxburster_state.original_yaw, MeleeDefense.poxburster_state.original_pitch = orig_yaw, orig_pitch
                    MeleeDefense.poxburster_state.target_yaw, MeleeDefense.poxburster_state.target_pitch = target_yaw, target_pitch
                    pcall(function() player:set_orientation(target_yaw, target_pitch, 0) end)
                    MeleeDefense.poxburster_state.push_pulse_last_t = now
                end
            end
        end
    end

    if MeleeDefense.poxburster_state.reacting_unit then
        -- Hold the camera locked on target for the whole push-pulse window,
        -- every tick, so nothing (including our own aim-priority system,
        -- suppressed below while this is set) can nudge it off-target before
        -- the push reads. Once the pulse window elapses -- or the Poxburster
        -- dies mid-hold -- snap straight back to exactly where the player
        -- was looking before the reaction started.
        local pox_unit = MeleeDefense.poxburster_state.reacting_unit
        local health_ext = ScriptUnit_has_extension(pox_unit, "health_system")
        local pox_alive = health_ext and health_ext:is_alive()
        local pulse_elapsed = (now - MeleeDefense.poxburster_state.push_pulse_last_t) >= MeleeDefense.PUSH_PULSE_DURATION

        if pox_alive and not pulse_elapsed then
            pcall(function() player:set_orientation(MeleeDefense.poxburster_state.target_yaw, MeleeDefense.poxburster_state.target_pitch, 0) end)
        else
            pcall(function() player:set_orientation(MeleeDefense.poxburster_state.original_yaw, MeleeDefense.poxburster_state.original_pitch, 0) end)
            MeleeDefense.poxburster_state.reacting_unit = nil
        end
    end
    MeleeDefense.poxburster_state.push_pulse_active = (now - MeleeDefense.poxburster_state.push_pulse_last_t) < MeleeDefense.PUSH_PULSE_DURATION

    -- Guard always wins: if a block is being injected, abort any in-progress
    -- charge or activation so the state machine starts clean after the guard ends.
    if cached_settings.enable_auto_guard and MeleeDefense.guard_state.blocking and not MeleeDefense.guard_state.skip_for_input and (MeleeDefense.melee_state.heavy_phase > 0 or MeleeDefense.melee_state.activating) then
        MeleeDefense.melee_state.heavy_phase = 0
        MeleeDefense.melee_state.activating  = false
    end

    if melee_mode_active then
        local any_heavy_in_range
        MeleeDefense.melee_state.enemy_in_range, any_heavy_in_range = MeleeDefense.check_enemy_in_melee_range(unit)
        if MeleeDefense.melee_state.enemy_in_range then
            if cached_settings.melee_attack_mode == "light" then
                MeleeDefense.melee_state.target_needs_heavy = false
            elseif cached_settings.melee_attack_mode == "heavy" then
                MeleeDefense.melee_state.target_needs_heavy = true
            else
                MeleeDefense.melee_state.target_needs_heavy = any_heavy_in_range
            end
        elseif MeleeDefense.melee_state.heavy_phase == 0 then
            MeleeDefense.melee_state.target_needs_heavy  = false
            MeleeDefense.melee_state.target_needs_thrust = false
        end
        -- Run the phase state machine even when the enemy briefly leaves range
        -- (flinch/knockback during charge-up); only idle when both are false.
        if MeleeDefense.melee_state.enemy_in_range or MeleeDefense.melee_state.heavy_phase > 0 then
            -- Cache the charge time so _get doesn't read the weapon template every frame.
            local _udata = ScriptUnit_extension(unit, "unit_data_system")
            local _wac   = _udata and _udata:read_component("weapon_action")
            local _wt    = _wac and WeaponTemplate.current_weapon_template(_wac)
            MeleeDefense.melee_state.heavy_charge_time = MeleeDefense.get_heavy_timings(_wt)
            local now_melee = Managers.time:time("main") or 0
            -- Trigger power-weapon activation before each heavy swing, but only when
            -- the weapon is not already charged (handles misses where charge persists,
            -- and re-charges after a hit that consumed the powered state).
            -- Skip activation while the target's void shield is up: powered heavy deals
            -- no extra damage to the shield (lerp_1 either way), so charge after it breaks.
            local void_shield_up = MeleeDefense.melee_state.target_unit and MeleeDefense.is_void_shield_active(MeleeDefense.melee_state.target_unit)
            if MeleeDefense.melee_state.enemy_in_range and MeleeDefense.melee_state.target_needs_heavy and MeleeDefense.melee_state.heavy_phase == 0 and not MeleeDefense.melee_state.activating then
                if MeleeDefense.weapon_has_power_special(_wt) and not void_shield_up and MeleeDefense.melee_state.target_needs_thrust then
                    if MeleeDefense._is_weapon_special_active(unit) then
                        -- Already charged (e.g. previous swing missed); skip straight to heavy.
                        MeleeDefense.melee_state.heavy_phase   = 1
                        MeleeDefense.melee_state.heavy_start_t = now_melee
                    else
                        MeleeDefense.melee_state.activating         = true
                        MeleeDefense.melee_state.activate_start_t   = now_melee
                        MeleeDefense.melee_state.activate_input_key = MeleeDefense.get_power_special_input_key(_wt)
                    end
                end
            end
            -- State-based transition: as soon as the game reports the weapon is charged,
            -- begin the heavy swing.  This replaces the old fixed-time wait so the
            -- transition is always in sync with the actual hammer animation.
            if MeleeDefense.melee_state.activating and MeleeDefense._is_weapon_special_active(unit) then
                MeleeDefense.melee_state.activating    = false
                MeleeDefense.melee_state.heavy_phase   = 1
                MeleeDefense.melee_state.heavy_start_t = now_melee
            end
            -- Phase 1: release when the charge has been held long enough, and
            -- (if the Thrust perk is equipped) until all 3 windup_increases_power
            -- stacks have accumulated for maximum power.
            if MeleeDefense.melee_state.heavy_phase == 1 then
                if (now_melee - MeleeDefense.melee_state.heavy_start_t) >= MeleeDefense.melee_state.heavy_charge_time + MeleeDefense.HEAVY_COMMIT_SLACK then
                    local thrust_stacks = MeleeDefense._get_windup_power_stacks(unit)
                    -- Only hold for 3 thrust stacks against priority targets (elite/boss/special).
                    -- Horde cleave and other basic heavies release as soon as commit time elapses.
                    if thrust_stacks == nil or not MeleeDefense.melee_state.target_needs_thrust or thrust_stacks >= 3 then
                        MeleeDefense.melee_state.heavy_phase   = 2
                        MeleeDefense.melee_state.heavy_start_t = now_melee
                    end
                end
            -- Phase 2 expiry: the heavy action is complete when weapon_action.start_t
            -- has advanced beyond the release time (a new action has started).
            -- MeleeDefense.HEAVY_SWING_BUFFER is a safety fallback in case start_t is unavailable.
            elseif MeleeDefense.melee_state.heavy_phase == 2 then
                if (_wac and _wac.start_t > MeleeDefense.melee_state.heavy_start_t + 0.05)
                or (now_melee - MeleeDefense.melee_state.heavy_start_t >= MeleeDefense.HEAVY_SWING_BUFFER) then
                    MeleeDefense.melee_state.heavy_phase = 0
                end
            end
        else
            MeleeDefense.melee_state.heavy_phase = 0
            MeleeDefense.melee_state.activating = false
        end
    else
        MeleeDefense.melee_state.enemy_in_range = false
        MeleeDefense.melee_state.target_unit = nil
        MeleeDefense.melee_state.target_needs_heavy  = false
        MeleeDefense.melee_state.target_needs_thrust = false
        MeleeDefense.melee_state.heavy_phase = 0
        MeleeDefense.melee_state.activating = false
    end

    -- While the instant Poxburster reaction is holding the camera on target
    -- (see reacting_unit above), skip the aim-priority system entirely for
    -- this tick -- it runs later in this same function, so if left alone it
    -- would call set_orientation itself and silently overwrite the
    -- Poxburster's snap-turn before the push ever reads. Leaving
    -- aim_target_state untouched (rather than clearing it, like the "not
    -- aiming" branch below does) lets it resume exactly where it left off
    -- the instant the reaction ends, with no visible hitch.
    if not MeleeDefense.poxburster_state.reacting_unit then
        local use_mouse2 = cached_settings.use_mouse2_fallback
        local should_aim = (use_mouse2 and Mouse.button(Mouse.button_index("right")) > 0.5) or (not use_mouse2 and input_state.aim_button_pressed)

        if should_aim and (not cached_settings.require_main_weapon or MeleeDefense.guard_state.weapon_cache.is_main_equipped) then
            TargetPriority.auto_aim_priority_targets(unit, dt)
        else
            aim_target_state.last_unit = nil
            aim_target_state.last_zone = nil
            aim_target_state.last_zone_blocked_frames = 0
            aim_target_state.smooth_yaw   = nil
            aim_target_state.smooth_pitch = nil
            aim_target_state.smooth_locked        = false
            aim_target_state.has_target = false
        end
    end
end)
-- Détection immédiate de la mort d'un allié pour activer force_smooth sans délai
mod:hook_safe("PlayerUnitHealthExtension", "kill", function(self)
    if not cached_settings.smooth_aim_when_teammate_are_dead then return end
    -- Vérifier que c'est bien un allié (pas un ennemi)
    local local_player = Managers.player and Managers.player:local_player(1)
    if not local_player then return end
    local dying_unit = self._unit
    if dying_unit == local_player.player_unit then return end
    -- Vérifier que c'est un joueur humain
    local human_players = Managers.player:human_players()
    for _, player in pairs(human_players) do
        if player.player_unit == dying_unit and player ~= local_player then
            force_smooth_override = true
            return
        end
    end
end)