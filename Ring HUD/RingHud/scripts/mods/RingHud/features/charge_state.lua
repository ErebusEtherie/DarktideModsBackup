-- File: RingHud/scripts/mods/RingHud/features/charge_state.lua
-- Charge-bar state: fills the hud_state.charge_* fields (called from RingHud_state_player.lua via
-- mod.charge_update_state). Loaded once, by RingHud.lua. Rendering lives in features/charge_feature.lua.
local mod = get_mod("RingHud"); if not mod then return {} end

local Action                     = require("scripts/utilities/action/action")
local FixedFrame                 = require("scripts/utilities/fixed_frame")

-- ─────────────────────────────────────────────────────────────────────────────
-- STATE (charge): weapon specials, windups and thrust
-- ─────────────────────────────────────────────────────────────────────────────
local POWERMAUL_COOLDOWN_WEAPONS = {
    ogryn_powermaul_p1_m1 = true,
    powermaul_2h_p1_m2 = true,
}

-- Default segment count for melee Windup stacks (RingHud_state_player.lua reads this when resetting).
local THRUST_MAX_STACKS          = 3
mod.THRUST_MAX_STACKS            = THRUST_MAX_STACKS

-- Some weapons have a built-in Windup buff in addition to any bespoke weapon-trait
-- Windup buff (for example, Thrust).  These intrinsic children use stack_offset = -1,
-- so their raw buff stack count is one higher than the effective displayed progress.
local INTRINSIC_WINDUP_BY_WEAPON = {
    thunderhammer_2h_p1_m1 = {
        child = "windup_increases_power_default_three_steps_child",
        parent = "windup_increases_power_default_three_steps_parent",
        max_stacks = 3,
        bespoke_prefix = "weapon_trait_bespoke_thunderhammer_2h_p1_",
    },
    thunderhammer_2h_p1_m2 = {
        child = "windup_increases_power_default_three_steps_child",
        parent = "windup_increases_power_default_three_steps_parent",
        max_stacks = 3,
        bespoke_prefix = "weapon_trait_bespoke_thunderhammer_2h_p1_",
    },
    ogryn_hammer_2h_p1_m1 = {
        child = "windup_increases_power_default_four_steps_child",
        parent = "windup_increases_power_default_four_steps_parent",
        max_stacks = 4,
        bespoke_prefix = "weapon_trait_bespoke_ogryn_hammer_2h_p1_",
    },
}

local RANGED_WINDUP_BUFFS        = {
    weapon_trait_bespoke_shotpistol_shield_p1_increases_power_while_aiming = true,
    weapon_trait_bespoke_ogryn_gauntlet_p1_windup_increases_power = true,
}

-- Single-weapon discovery cache. The chosen template is revalidated on every
-- read; the full priority scan recurs at most every 100ms to catch new blessings.
local _windup_selection          = {
    extension = nil,
    weapon = nil,
    special = nil,
    name = nil,
    max_stacks = nil,
    next_t = 0,
    last_t = nil,
}

-- Detects "windup increases power" stacks used by the charge bar (melee, primary slot).
-- Bespoke weapon-trait windup buffs take priority over intrinsic weapon-template
-- windup buffs when both are present. Child buffs take priority over their parent
-- because the child carries the changing stack count.
local function _update_thrust_state(buff_ext, weapon_template_name, charge_level, is_special_windup, t, hud_state)
    local stacking = buff_ext and buff_ext._stacking_buffs
    if not stacking then
        return
    end

    local allow_special_power_windup = is_special_windup == true
        and weapon_template_name == "powersword_p3_m1"
    local windup_name_fragment = allow_special_power_windup
        and "windup_increases_special_power"
        or "windup_increases_power"
    local intrinsic = not allow_special_power_windup
        and INTRINSIC_WINDUP_BY_WEAPON[weapon_template_name]
        or nil

    local cache = _windup_selection
    local now = type(t) == "number" and t or FixedFrame.get_latest_fixed_time()
    local selected_valid = cache.name and stacking[cache.name] ~= nil
    local needs_discovery = cache.extension ~= buff_ext or cache.weapon ~= weapon_template_name
        or cache.special ~= allow_special_power_windup or (cache.name and not selected_valid)
        or (cache.last_t and now < cache.last_t) or now >= cache.next_t

    local found_buff_name = selected_valid and cache.name or nil
    local found_priority = 0
    local default_max_stacks = weapon_template_name == "powersword_p3_m1"
        and 4
        or THRUST_MAX_STACKS
    local max_allowed_stacks = selected_valid and cache.max_stacks or default_max_stacks

    if needs_discovery then
        found_buff_name, max_allowed_stacks = nil, default_max_stacks
        for key in pairs(stacking) do
            if string.find(key, windup_name_fragment, 1, true) then
                local is_child = string.find(key, "child", 1, true) ~= nil
                local priority = 0
                local candidate_max_stacks = default_max_stacks

                if intrinsic and (key == intrinsic.child or key == intrinsic.parent) then
                    -- Exact intrinsic source for the currently wielded weapon.
                    priority = is_child and 4 or 3
                    candidate_max_stacks = intrinsic.max_stacks
                else
                    local is_bespoke = string.find(key, "weapon_trait_bespoke_", 1, true) ~= nil
                    local bespoke_matches_weapon = is_bespoke
                        and (not intrinsic
                            or string.find(key, intrinsic.bespoke_prefix, 1, true) == 1)

                    if bespoke_matches_weapon then
                        -- A matching bespoke weapon trait always wins over the weapon's
                        -- built-in Windup source.
                        priority = is_child and 6 or 5
                    elseif not intrinsic then
                        -- Preserve the previous generic fallback for other weapons.
                        priority = is_child and 2 or 1
                    end
                end

                if priority > found_priority then
                    found_priority = priority
                    found_buff_name = key
                    max_allowed_stacks = candidate_max_stacks
                end
            end
        end
        cache.extension = buff_ext
        cache.weapon = weapon_template_name
        cache.special = allow_special_power_windup
        cache.name = found_buff_name
        cache.max_stacks = max_allowed_stacks
        cache.last_t = now
        cache.next_t = now + 0.1
    end

    if not found_buff_name then return end

    hud_state.charge_has_thrust          = true
    hud_state.charge_thrust_max_stacks   = max_allowed_stacks
    hud_state.charge_thrust_charge_level = math.clamp(charge_level or 0, 0, 1)

    -- Read current stacks from the selected buff instance.  These Windup buffs use
    -- stack_offset = -1, so raw stack 1 represents zero effective Windup stacks.
    local max_sc                         = 0
    local buff                           = stacking[found_buff_name]
    local context                        = buff and buff._template_context
    if context and type(context.stack_count) == "number" then
        max_sc = context.stack_count
    else
        -- Unusual buff implementations may expose their raw count only in the
        -- generic buff list; retain the original fallback for those instances.
        local buff_list = buff_ext._buffs or buff_ext._buffs_by_index
        if buff_list then
            for _, b in pairs(buff_list) do
                if mod.buff_template_name(b) == found_buff_name then
                    local ctx = b._template_context
                    local sc = ctx and ctx.stack_count
                    if sc and sc > max_sc then max_sc = sc end
                end
            end
        end
    end

    hud_state.charge_thrust_stacks   = math.clamp(max_sc - 1, 0, max_allowed_stacks)
    hud_state.charge_thrust_progress = 0
end

-- Fallback finder for buff implementations that don't publish a stacking entry.
local _find_ranged_windup_buffs = mod.make_buff_finder(RANGED_WINDUP_BUFFS, 0.25)

-- Detects ranged "increases power while aiming / windup" trait stacks (secondary slot), 0..5.
local function _update_ranged_windup_state(buff_ext, t, hud_state)
    if not buff_ext then
        return
    end

    local found_buff = nil
    local stacking = buff_ext._stacking_buffs
    if stacking then
        for name in pairs(RANGED_WINDUP_BUFFS) do
            found_buff = stacking[name]
            if found_buff then break end
        end
    end
    if not found_buff then
        local found, count = _find_ranged_windup_buffs(buff_ext, t)
        found_buff = count > 0 and found[1] or nil
    end
    if not found_buff then return end

    hud_state.charge_has_thrust          = true
    hud_state.charge_thrust_max_stacks   = 5
    hud_state.charge_thrust_charge_level = 0

    local sc                             = 0
    -- Use visual_stack_count (steps) directly to handle 0..5 progression correctly.
    -- Standard stack_count usually stays at 1 for these traits.
    if found_buff.visual_stack_count and type(found_buff.visual_stack_count) == "function" then
        sc = found_buff:visual_stack_count()
    else
        sc = mod.buff_stack_count(found_buff)
    end

    hud_state.charge_thrust_stacks   = math.clamp(tonumber(sc) or 0, 0, 5)
    hud_state.charge_thrust_progress = 0
end

-- Populates hud_state charge fields. Called from RingHud_state_player.lua; the caller resets these
-- fields every frame, so the early returns leave the charge bar empty.
function mod.charge_update_state(unit_data, inv_comp, weapon_ext, buff_ext, archetype_name, t, hud_state)
    if not (unit_data and hud_state) then
        return
    end

    local wielded_slot = inv_comp and inv_comp.wielded_slot

    if not (weapon_ext and wielded_slot and wielded_slot ~= "none") then
        return
    end

    local current_wep_template            = weapon_ext:weapon_template()
    local template_name                   = current_wep_template and current_wep_template.name

    hud_state.charge_weapon_slot          = wielded_slot
    hud_state.charge_weapon_template_name = template_name

    -- Boom Bringer never drives the charge bar.
    if template_name == "missile_launcher" then
        return
    end

    local special_tweak = current_wep_template and current_wep_template.weapon_special_tweak_data

    if POWERMAUL_COOLDOWN_WEAPONS[template_name]
        and current_wep_template.weapon_special_class == "WeaponSpecialExplodeOnImpactCooldown"
        and special_tweak
    then
        local slot_comp = unit_data:read_component(wielded_slot)
        local charges = slot_comp and slot_comp.num_special_charges

        if charges ~= nil then
            hud_state.charge_system_type = "powermaul_cooldown"

            if charges > 0 then
                hud_state.charge_fraction = 1
            else
                local weapons = weapon_ext._weapons
                local weapon = weapons and weapons[wielded_slot]
                local special = weapon and weapon.weapon_special_implementation
                -- The game retains the recovery deadline when the weapon is unwielded.
                local recovery_t = special and special._next_charge_recovery_time
                local duration = (special_tweak.cooldown or 0) + (special_tweak.active_duration or 0)

                if type(recovery_t) == "number" and duration > 0 then
                    local remaining = recovery_t - FixedFrame.get_latest_fixed_time()
                    hud_state.charge_fraction = math.clamp(1 - remaining / duration, 0, 1)
                end
            end
        end
    end

    local action_module_charge          = unit_data:read_component("action_module_charge")
    local charge_level                  = action_module_charge and action_module_charge.charge_level or 0
    local is_power_sword_special_windup = false

    if template_name == "powersword_p3_m1" then
        local weapon_action_component = unit_data:read_component("weapon_action")

        if weapon_action_component then
            local _, current_action = Action.current_action(weapon_action_component, current_wep_template)

            is_power_sword_special_windup = current_action
                and current_action.kind == "windup"
                and current_action.activate_special_during_windup == true
                or false
        end
    end

    if special_tweak and special_tweak.max_charges then
        local wielded_wep_comp           = unit_data:read_component(wielded_slot)
        local max_charges                = special_tweak.max_charges or 0
        local current_charges            = wielded_wep_comp and wielded_wep_comp.num_special_charges or 0

        hud_state.charge_max_charges     = max_charges
        hud_state.charge_current_charges = current_charges

        if template_name == "powermaul_p3_m1" then
            local segment_count              = 8
            local charges_per_segment        = max_charges > 0 and max_charges / segment_count or 0

            hud_state.charge_system_type     = "other_segmented"
            hud_state.charge_max_charges     = segment_count
            hud_state.charge_current_charges = charges_per_segment > 0
                and current_charges / charges_per_segment
                or 0
        elseif template_name == "powersword_p3_m1" then
            hud_state.charge_system_type     = "other_segmented"
            hud_state.charge_max_charges     = 6
            hud_state.charge_current_charges = math.clamp(current_charges, 0, 6)
        elseif special_tweak.charge_remove_time and not special_tweak.passive_charge_add_interval then
            hud_state.charge_system_type = "kill_count"
        elseif special_tweak.passive_charge_add_interval then
            hud_state.charge_system_type = "block_passive"
        end

        if max_charges > 0
            and (hud_state.charge_system_type == "kill_count"
                or hud_state.charge_system_type == "block_passive"
                or hud_state.charge_system_type == "other_segmented")
        then
            hud_state.charge_fraction = current_charges / max_charges
        end

        if wielded_slot == "slot_primary"
            and template_name
            and string.sub(template_name, 1, 13) == "dual_shivs_p1"
        then
            hud_state.charge_is_dual_shivs = true

            mod._latched_dual_shiv_max     = hud_state.charge_max_charges
            mod._latched_dual_shiv_current = hud_state.charge_current_charges
        end
    end

    if not hud_state.charge_system_type and charge_level > 0 then
        hud_state.charge_system_type = "action_module"
        hud_state.charge_fraction    = charge_level
    end

    if wielded_slot == "slot_primary"
        and template_name
        and (not hud_state.charge_system_type or is_power_sword_special_windup)
    then
        _update_thrust_state(
            buff_ext,
            template_name,
            charge_level,
            is_power_sword_special_windup,
            t,
            hud_state
        )

        if hud_state.charge_has_thrust and not hud_state.charge_system_type then
            hud_state.charge_system_type = "action_module"
        end
    elseif wielded_slot == "slot_secondary"
        and not hud_state.charge_system_type
    then
        _update_ranged_windup_state(buff_ext, t, hud_state)

        if hud_state.charge_has_thrust and not hud_state.charge_system_type then
            hud_state.charge_system_type = "action_module"
        end
    end

    hud_state.charge_fraction = math.clamp(hud_state.charge_fraction or 0, 0, 1)
end

return {}
