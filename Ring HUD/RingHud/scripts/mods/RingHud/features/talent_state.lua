-- File: RingHud/scripts/mods/RingHud/features/talent_state.lua
-- Talent-bar state: fills hud_state.talent_data (called from RingHud_state_player.lua) and owns the
-- Broker toughness-broken HUD hook that starts its countdown. Loaded once, by RingHud.lua.
-- Rendering lives in features/talent_feature.lua.
local mod = get_mod("RingHud"); if not mod then return {} end

local TC                                          = mod:io_dofile(
    "RingHud/scripts/mods/RingHud/features/talent_constants")

local PSYKER_TALENT_SEGMENTS                      = TC.PSYKER_TALENT_SEGMENTS
local ADAMANT_TALENT_SEGMENTS                     = TC.ADAMANT_TALENT_SEGMENTS
local ADAMANT_MAX_STACKS                          = TC.ADAMANT_MAX_STACKS

local PSYKER_EMPOWERED_GRENADE_VISUAL_BUFFS       = {
    psyker_empowered_grenades_passive_visual_buff = true,
    psyker_empowered_grenades_passive_visual_buff_increased = true,
}

-- Zealot: Until Death / Holy Revenant proc cooldown (hardcoded; started by sound_manager.lua's Wwise detector)
local ZEALOT_RESIST_DEATH_CD_S                    = 128.0 -- 8s invulnerability + 120s cd

-- Broker: countdown bar after toughness breaks (started by the HUD buff 'show' hook below)
local BROKER_TOUGHNESS_BROKEN_WINDOW_S            = 16.0 -- 6s buff + 10s cd

-- Adamant: Terminus Warrant stack-carrying buffs (melee + ranged tracked independently)
local ADAMANT_TERMINUS_WARRANT_MELEE_STACK_BUFFS  = {
    adamant_terminus_warrant_melee = true,
}
local ADAMANT_TERMINUS_WARRANT_RANGED_STACK_BUFFS = {
    adamant_terminus_warrant_ranged = true,
}

-- Used for timers that are NOT driven by a HUD element's (dt, t).
-- Prefer Managers.time clocks; fall back to os.clock if unavailable.
local function _now()
    local MT = Managers and Managers.time
    if MT and MT.time then
        return MT:time("gameplay") or MT:time("ui") or os.clock()
    end
    return os.clock()
end

-- Broker proc detection via HUD buff visibility.
-- Guarded so a second load of this file (e.g. a mod reload) never registers the hook twice.
if not mod._talent_broker_hook_registered then
    mod._talent_broker_hook_registered = true

    mod._broker_buff_was_active        = false
    mod._broker_buff_has_sampled       = false
    mod._broker_toughness_cd_now_t     = nil

    -- _add_buff only fires on registration (often at spawn), so we must monitor the 'show' state.
    local function _hook_hud_update(HudClass)
        if not HudClass then return end

        -- Only hook one implementation (some game versions may load both files).
        if mod._broker_hud_buffs_hooked then
            return
        end
        mod._broker_hud_buffs_hooked = true

        mod:hook_safe(HudClass, "update", function(self, dt, t)
            if not self._active_buffs_data then return end

            -- Cache the HUD timebase; this is the clock we use for the Broker timer to avoid
            -- clock-domain mismatch during mission transitions/loading.
            if type(t) == "number" then
                mod._broker_toughness_cd_now_t = t
            end

            local is_visible = false
            for _, data in ipairs(self._active_buffs_data) do
                if data.buff_name == "broker_passive_stun_immunity_on_toughness_broken" then
                    if data.show then
                        is_visible = true
                    end
                    break
                end
            end

            -- IMPORTANT:
            -- On the first ever sample after load/mission transition, we "sync" to the current
            -- visibility state without treating it as a rising edge. This prevents the common
            -- false-trigger where the first frame arrives with show=true and our latch was
            -- still false from a previous session/state.
            if not mod._broker_buff_has_sampled then
                mod._broker_buff_was_active  = is_visible
                mod._broker_buff_has_sampled = true
                return
            end

            if is_visible and not mod._broker_buff_was_active then
                local now = (type(t) == "number") and t or _now()
                mod._broker_toughness_cd_until_t = now + BROKER_TOUGHNESS_BROKEN_WINDOW_S
            end

            mod._broker_buff_was_active = is_visible
        end)
    end

    -- Hook both potential locations for the player buffs element to be safe
    mod:hook_require("scripts/ui/hud/elements/player_buffs/hud_element_player_buffs_polling", _hook_hud_update)
    mod:hook_require("scripts/ui/hud/elements/player_buffs/hud_element_player_buffs", _hook_hud_update)
end

local function _resolve_buff_ext(player_unit, hud_state)
    local extensions = hud_state and hud_state.player_extensions
    return (extensions and extensions.buff) or ScriptUnit.has_extension(player_unit, "buff_system")
end

-- Cached stack readers (see mod.make_buff_stack_reader in systems/utils_buffs.lua).
local _read_psyker_empowered  = mod.make_buff_stack_reader(PSYKER_EMPOWERED_GRENADE_VISUAL_BUFFS, 0.1)
local _read_adamant_tw_melee  = mod.make_buff_stack_reader(ADAMANT_TERMINUS_WARRANT_MELEE_STACK_BUFFS, 0.1)
local _read_adamant_tw_ranged = mod.make_buff_stack_reader(ADAMANT_TERMINUS_WARRANT_RANGED_STACK_BUFFS, 0.1)

-- Central updater for hud_state.talent_data. Called from RingHud_state_player.lua.
function mod.talent_update_state(player, player_unit, hud_state)
    local td = hud_state and hud_state.talent_data
    if not td then
        return
    end

    -- Always clear (prevents stale state if settings/archetype change mid-session)
    td.cooldown_fraction        = 0
    td.is_active                = false
    td.is_available             = false
    td.stacks                   = 0
    td.mode                     = nil
    td.segment_max              = nil

    -- Adamant Terminus Warrant extra fields (always clear)
    td.adamant_tw_melee_stacks  = 0
    td.adamant_tw_ranged_stacks = 0

    local setting               = mod._settings and mod._settings.timer_buff_dropdown

    if not (player and player_unit) then
        return
    end

    -- Use the cached archetype helper (optimization)
    local archetype = mod.get_local_archetype()
    if not archetype or setting ~= "all" then
        return
    end

    ----------------------------------------------------------------
    -- Zealot: cooldown-style bar (hardcoded timing; start is driven by hooks)
    ----------------------------------------------------------------
    if archetype == "zealot" then
        td.is_available = true
        td.mode         = "zealot_resist_death"
        td.stacks       = 0
        td.segment_max  = 0

        local now       = _now()
        local until_t   = tonumber(mod._zealot_resist_death_cd_until_t) or 0
        local rem       = until_t - now

        -- Safety: if we ever end up with an impossible remaining time (clock mismatch),
        -- clear the timer rather than letting it “pin” forever.
        if rem > (ZEALOT_RESIST_DEATH_CD_S + 1.0) then
            mod._zealot_resist_death_cd_until_t = 0
            td.cooldown_fraction = 0
            td.is_active = false
            return
        end

        if rem > 0 then
            td.cooldown_fraction = math.clamp(rem / ZEALOT_RESIST_DEATH_CD_S, 0, 1)
            td.is_active         = true
        else
            if until_t ~= 0 then
                mod._zealot_resist_death_cd_until_t = 0
            end
            td.cooldown_fraction = 0
            td.is_active         = false
        end

        return
    end

    ----------------------------------------------------------------
    -- Psyker: Empowered Grenades segmented stacks
    ----------------------------------------------------------------
    if archetype == "psyker" then
        local buff_ext = _resolve_buff_ext(player_unit, hud_state)
        if not buff_ext then
            return
        end

        local stacks, has_buff = _read_psyker_empowered(buff_ext, hud_state.gameplay_t)
        stacks                 = math.clamp(tonumber(stacks) or 0, 0, PSYKER_TALENT_SEGMENTS)

        td.mode                = (has_buff == true) and "psyker_empowered_grenades" or nil
        td.stacks              = stacks
        td.cooldown_fraction   = 0
        td.is_available        = (has_buff == true)
        td.is_active           = (has_buff == true and stacks > 0)
        td.segment_max         = PSYKER_TALENT_SEGMENTS
        return
    end

    ----------------------------------------------------------------
    -- Broker: toughness-broken countdown (timer set by HUD hook)
    ----------------------------------------------------------------
    if archetype == "broker" then
        td.is_available = true
        td.mode         = "broker_toughness_broken_cd"
        td.stacks       = 0
        td.segment_max  = 0

        -- Use the cached HUD clock if available to avoid timebase switching during loads.
        local now       = tonumber(mod._broker_toughness_cd_now_t) or _now()
        local until_t   = tonumber(mod._broker_toughness_cd_until_t) or 0
        local rem       = until_t - now

        -- Safety: if we ever end up with an impossible remaining time (clock mismatch),
        -- clear the timer rather than letting it “pin” forever.
        if rem > (BROKER_TOUGHNESS_BROKEN_WINDOW_S + 1.0) then
            mod._broker_toughness_cd_until_t = 0
            td.cooldown_fraction = 0
            td.is_active = false
            return
        end

        if rem > 0 then
            td.cooldown_fraction = math.clamp(rem / BROKER_TOUGHNESS_BROKEN_WINDOW_S, 0, 1)
            td.is_active         = true
        else
            if until_t ~= 0 then
                mod._broker_toughness_cd_until_t = 0
            end
            td.cooldown_fraction = 0
            td.is_active         = false
        end

        return
    end

    ----------------------------------------------------------------
    -- Adamant: Terminus Warrant (melee + ranged independent stacks)
    ----------------------------------------------------------------
    if archetype == "adamant" then
        local buff_ext = _resolve_buff_ext(player_unit, hud_state)
        if not buff_ext then
            return
        end

        local t                         = hud_state.gameplay_t
        local melee_stacks, melee_has   = _read_adamant_tw_melee(buff_ext, t)
        local ranged_stacks, ranged_has = _read_adamant_tw_ranged(buff_ext, t)

        melee_stacks                    = math.clamp(tonumber(melee_stacks) or 0, 0, ADAMANT_MAX_STACKS)
        ranged_stacks                   = math.clamp(tonumber(ranged_stacks) or 0, 0, ADAMANT_MAX_STACKS)

        td.adamant_tw_melee_stacks      = melee_stacks
        td.adamant_tw_ranged_stacks     = ranged_stacks

        local any_has                   = (melee_has == true) or (ranged_has == true) or (melee_stacks > 0) or
            (ranged_stacks > 0)
        if not any_has then
            -- Leave td.mode nil so the renderer doesn't show TW segments (and force-show stays quiet).
            return
        end

        td.mode         = "adamant_terminus_warrant"
        td.segment_max  = ADAMANT_TALENT_SEGMENTS
        td.is_available = true
        td.is_active    = (melee_stacks > 0) or (ranged_stacks > 0)

        -- Keep td.stacks meaningful for any generic “active?” checks elsewhere
        td.stacks       = math.max(melee_stacks, ranged_stacks)

        return
    end

    ----------------------------------------------------------------
    -- Cryptic: dynamic segmented ability charges and cooldown
    ----------------------------------------------------------------
    if archetype == "cryptic" then
        local extensions  = hud_state.player_extensions
        local ability_ext = (extensions and extensions.ability)
            or ScriptUnit.has_extension(player_unit, "ability_system")

        if not ability_ext or not ability_ext.ability_is_equipped or not ability_ext:ability_is_equipped("combat_ability") then
            return
        end

        local max_charges = ability_ext:max_ability_charges("combat_ability") or 0
        if max_charges <= 0 then
            return
        end

        local rem_charges               = ability_ext:remaining_ability_charges("combat_ability") or 0
        local rem_cd, max_cd, is_paused = mod.ability_cooldown_state(ability_ext, "combat_ability")

        local cooldown_fraction         = 0
        if not is_paused and rem_charges < max_charges and max_cd > 0 then
            cooldown_fraction = math.clamp(1 - (rem_cd / max_cd), 0, 1)
        end

        td.mode              = "cryptic_ability_charges"
        td.segment_max       = max_charges
        td.stacks            = math.floor(rem_charges + 0.0001)
        td.cooldown_fraction = cooldown_fraction
        td.is_available      = true
        td.is_active         = (td.stacks > 0 or cooldown_fraction > 0)

        return
    end
end

return {}
