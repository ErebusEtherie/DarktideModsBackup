-- File: RingHud/scripts/mods/RingHud/team/team_pocketables.lua
local mod = get_mod("RingHud")
if not mod then return {} end

local _unit_alive        = (mod.utils and mod.utils.unit_alive) or Unit.alive

local RingHudColors      = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/RingHud_colors")
local RSBridge           = mod:io_dofile("RingHud/scripts/mods/RingHud/compat/recolor_stimms_bridge")
local C                  = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")

-- Expose on mod.* for cross-file use (central pocketables helpers)
mod.team_pocketables     = mod.team_pocketables or {}
local P                  = mod.team_pocketables

-- =========================
-- Color & kind definitions
-- =========================

-- Default tints for known pocketables (ARGB 0..255)
local pocketable_colors  = {
    syringe_corruption_pocketable    = { color = mod.PALETTE_ARGB255.HEALTH_GREEN },
    syringe_power_boost_pocketable   = { color = mod.PALETTE_ARGB255.POWER_RED },
    syringe_speed_boost_pocketable   = { color = mod.PALETTE_ARGB255.SPEED_BLUE },
    syringe_ability_boost_pocketable = { color = mod.PALETTE_ARGB255.COOLDOWN_YELLOW },
    syringe_broker_pocketable        = { color = mod.PALETTE_ARGB255.PUNKY_PINK },

    medical_crate_pocketable         = { color = mod.PALETTE_ARGB255.HEALTH_GREEN },
    ammo_cache_pocketable            = { color = mod.PALETTE_ARGB255.SPEED_BLUE },
    tome_pocketable                  = { color = mod.PALETTE_ARGB255.TOME_BLUE },
    grimoire_pocketable              = { color = mod.PALETTE_ARGB255.GRIMOIRE_PURPLE },
}

-- Map known syringe template names -> semantic kind
-- Must stay in lockstep with pocketables_visibility.lua
local STIMM_KIND_BY_NAME = {
    syringe_corruption_pocketable    = "corruption",
    syringe_power_boost_pocketable   = "power",
    syringe_speed_boost_pocketable   = "speed",
    syringe_ability_boost_pocketable = "ability",
    syringe_broker_pocketable        = "broker",
}

-- Map known crate/tome/grimoire names -> semantic kind
-- Must stay in lockstep with pocketables_visibility.lua
local CRATE_KIND_BY_NAME = {
    medical_crate_pocketable = "medical",
    ammo_cache_pocketable    = "ammo",
    tome_pocketable          = "tome",
    grimoire_pocketable      = "grimoire",
}

-- Read-only fallbacks (never mutated; callers copy channels out).
local _EMPTY             = {}
local _WHITE             = { 255, 255, 255, 255 }

-- Build a lookup of all palette colors + any explicit { color = ... } entries.
local ALL_COLORS         = {} -- TODO Color
do
    local RC = RingHudColors or {}
    local PA = RC.PALETTE or mod.PALETTE_ARGB255

    -- A) entries like { color = ... }
    for k, v in pairs(RC) do
        if type(v) == "table" and v.color then
            ALL_COLORS[k] = v.color
        end
    end

    -- B) palette key -> ARGB
    if type(PA) == "table" then
        for k, rgba in pairs(PA) do
            if type(rgba) == "table" and rgba[1] then
                ALL_COLORS[k] = rgba
            end
        end
    end
end

-- =========================
-- Public: crates (extended)
-- =========================
-- Returns: icon, tint, kind, mapping_known
--  • kind ∈ {"medical","ammo","tome","grimoire","unknown"}
--  • mapping_known = false for seasonal/unknown variants (no known mapping)
-- vload (optional): the unit's visual_loadout extension, when the caller already has it.
function P.crate_icon_and_color(unit, vload)
    if not unit or not _unit_alive(unit) then
        return nil, nil, nil, false
    end

    vload = vload or ScriptUnit.has_extension(unit, "visual_loadout_system")
    if not vload or not vload.weapon_template_from_slot then
        return nil, nil, nil, false
    end

    local tmpl = vload:weapon_template_from_slot("slot_pocketable")
    if not tmpl or not tmpl.name then
        return nil, nil, nil, false
    end

    local name          = tmpl.name
    local icon          = tmpl.hud_icon_small
    local palette       = mod.PALETTE_ARGB255
    local settings      = mod._settings or _EMPTY

    -- Kind + mapping-known
    local kind          = CRATE_KIND_BY_NAME[name] or "unknown"
    local mapping_known = CRATE_KIND_BY_NAME[name] ~= nil

    -- Resolve color (allow user overrides for medical/ammo)
    local color
    if name == "medical_crate_pocketable" then
        local key = settings.medical_crate_color
        color = (key and ((palette and palette[key]) or ALL_COLORS[key]))
            or (pocketable_colors[name] and pocketable_colors[name].color)
    elseif name == "ammo_cache_pocketable" then
        local key = settings.ammo_cache_color
        color = (key and ((palette and palette[key]) or ALL_COLORS[key]))
            or (pocketable_colors[name] and pocketable_colors[name].color)
    else
        color = (pocketable_colors[name] and pocketable_colors[name].color)
            or ALL_COLORS[name]
    end

    -- Final fallback
    color = color or ALL_COLORS.GENERIC_WHITE or _WHITE

    return icon, color, kind, mapping_known
end

-- =========================
-- Public: stimms (extended)
-- =========================
-- Returns: icon, tint, kind, mapping_known
--  • kind ∈ {"power","speed","corruption","ability","unknown"}
--  • mapping_known = false for unknown/seasonal variants (no known mapping)
-- vload (optional): as for crate_icon_and_color.
function P.stimm_icon_and_color(unit, vload)
    if not unit or not _unit_alive(unit) then
        return nil, nil, nil, false
    end

    vload = vload or ScriptUnit.has_extension(unit, "visual_loadout_system")
    if not vload or not vload.weapon_template_from_slot then
        return nil, nil, nil, false
    end

    local tmpl = vload:weapon_template_from_slot("slot_pocketable_small")
    if not tmpl or not tmpl.name then
        return nil, nil, nil, false
    end

    local stimm_name    = tmpl.name
    local icon          = tmpl.hud_icon_small

    local kind          = STIMM_KIND_BY_NAME[stimm_name] or "unknown"
    local mapping_known = STIMM_KIND_BY_NAME[stimm_name] ~= nil

    local fallback      = (pocketable_colors[stimm_name] and pocketable_colors[stimm_name].color)
        or ALL_COLORS[stimm_name]
        or ALL_COLORS.GENERIC_WHITE
        or _WHITE

    local tint          = (RSBridge and RSBridge.stimm_argb255 and RSBridge.stimm_argb255(stimm_name, fallback))
        or fallback

    return icon, tint, kind, mapping_known
end

-- ===================================
-- Vanilla HUD pocketable tint helper
-- ===================================
-- This is called from vanilla_hud_manager via:
--   mod.team_pocketables.apply_vanilla_tints(panel_element)
--
-- It knows about vanilla team panel widget names ('pocketable',
-- 'pocketable_small') and applies RingHud/RecolorStimms colours,
-- preserving whatever alpha vanilla is using.
function P.apply_vanilla_tints(element_instance)
    if not mod:is_enabled() then
        return
    end

    if not (mod._settings) then
        return
    end

    local mode = mod._settings.team_hud_mode

    -- Only modes where the vanilla team panel is actually drawn (matches RingHud.lua)
    if mode ~= "team_hud_disabled"
        and mode ~= "team_hud_floating_vanilla"
        and mode ~= "team_hud_floating_thin"
        and mode ~= "team_hud_icons_vanilla"
    then
        return
    end

    local widgets_by_name = element_instance._widgets_by_name
    if not widgets_by_name then
        return
    end

    local player = element_instance._player
        or (element_instance._data and element_instance._data.player)
    local unit = player and player.player_unit

    if not unit or not _unit_alive(unit) then
        return
    end

    -- Crate (slot_pocketable)
    local crate_widget = widgets_by_name.pocketable
    if crate_widget and crate_widget.style and crate_widget.style.texture then
        local _, crate_color = P.crate_icon_and_color(unit)
        local style_color = crate_widget.style.texture.color

        if crate_color then
            if style_color then
                -- Preserve whatever alpha vanilla is using; just overwrite RGB
                local a = style_color[1]
                style_color[2] = crate_color[2] or style_color[2]
                style_color[3] = crate_color[3] or style_color[3]
                style_color[4] = crate_color[4] or style_color[4]
                style_color[1] = a
            else
                crate_widget.style.texture.color = {
                    255,
                    crate_color[2] or 255,
                    crate_color[3] or 255,
                    crate_color[4] or 255,
                }
            end

            crate_widget.dirty = true
        end
    end

    -- Stimm (slot_pocketable_small)
    local stimm_widget = widgets_by_name.pocketable_small
    if stimm_widget and stimm_widget.style and stimm_widget.style.texture then
        local _, stimm_color = P.stimm_icon_and_color(unit)
        local style_color = stimm_widget.style.texture.color

        if stimm_color then
            if style_color then
                -- Again, preserve alpha and just apply RGB from RingHud/RecolorStimms
                local a = style_color[1]
                style_color[2] = stimm_color[2] or style_color[2]
                style_color[3] = stimm_color[3] or style_color[3]
                style_color[4] = stimm_color[4] or style_color[4]
                style_color[1] = a
            else
                stimm_widget.style.texture.color = {
                    255,
                    stimm_color[2] or 255,
                    stimm_color[3] or 255,
                    stimm_color[4] or 255,
                }
            end

            stimm_widget.dirty = true
        end
    end
end

-- ===================================
-- Context opacity helpers (exported)
-- ===================================
-- These are *pure transforms* used by pocketables_visibility.lua:
-- they never apply their own context rules (no intensity, proximity,
-- wield latches, etc.), only “X metric → 0..255 alpha”.

-- Corruption stimm opacity:
-- • Active when hp_frac <= C.STIMM_CORRUPTION_HP_THRESHOLD
-- • Alpha scales up as health drops (linear to 0)
-- Returns integer alpha ∈ [0,255]
function P.opacity_for_corruption(hp_frac)
    local f = tonumber(hp_frac or 0)
    f = math.clamp(f, 0, 1)
    local THRESH = C and C.STIMM_CORRUPTION_HP_THRESHOLD or 0.75
    if f > THRESH then
        return 0
    end
    -- Scale: hp THRESH -> 0 alpha, hp 0.0 -> 255 alpha
    local a = math.floor(255 * ((THRESH - f) / THRESH) + 0.5)
    if a < 0 then a = 0 elseif a > 255 then a = 255 end
    return a
end

-- Ability stimm opacity:
-- • Only meaningful if max_secs is known (> 0)
-- • Alpha scales with remaining cooldown (rem / max)
-- Returns integer alpha ∈ [0,255]
function P.opacity_for_ability(rem_secs, max_secs)
    local rem = tonumber(rem_secs or 0) or 0
    local max = tonumber(max_secs or 0) or 0
    if max <= 0 or rem <= 0 then
        return 0
    end
    local a = math.floor(255 * math.clamp(rem / max, 0, 1) + 0.5)
    if a < 0 then a = 0 elseif a > 255 then a = 255 end
    return a
end

-- Medical crate opacity:
-- • `carrier_hp_frac` is the carrier’s own hp fraction (0..1) – currently unused
-- • `group_hp_frac` is the team average (hp+corruption) from context/team_stats_context.lua.
-- We base alpha solely on group_hp_frac, so the carrier’s crate tracks *group* need.
-- Returns integer alpha ∈ [0,255]
function P.opacity_for_medical_crate(carrier_hp_frac, group_hp_frac)
    local f = tonumber(group_hp_frac or carrier_hp_frac or 0)
    f = math.clamp(f, 0, 1)
    local a = math.floor(255 * (1 - f) + 0.5)
    if a < 0 then a = 0 elseif a > 255 then a = 255 end
    return a
end

-- Ammo cache opacity:
-- Inputs (both are expected to be *scalar* 0..1 values from team state):
-- • `carrier_reserve_frac` – this ally’s reserve fraction
--      (typically ally_state.counters.reserve_frac, already derived from 1.10
--       scalar-or-array reserves).
-- • `group_ammo_need` – team-wide ammo-need metric in [0,1], where 1 = huge need
--      (e.g. a pre-baked “team_ammo_need” rather than raw component fields).
--
-- Behaviour:
-- • If group_ammo_need is provided, it is used directly.
-- • Otherwise, need is derived from the carrier’s reserve fraction as (1 - frac).
-- • No direct reads of current_ammunition_reserve / max_ammunition_reserve
--   happen here; those are all centralised in the state builders.
--
-- Returns integer alpha ∈ [0,255]
function P.opacity_for_ammo_cache(carrier_reserve_frac, group_ammo_need)
    local need
    if group_ammo_need ~= nil then
        need = tonumber(group_ammo_need) or 0
    else
        local frac = tonumber(carrier_reserve_frac or 1) or 1
        need = 1.0 - math.clamp(frac, 0, 1)
    end

    need = math.clamp(need, 0, 1)
    local a = math.floor(255 * need + 0.5)
    if a < 0 then a = 0 elseif a > 255 then a = 255 end
    return a
end

function P.stimm_cooldown_state(unit)
    if not unit or not _unit_alive(unit) then return 0, 0 end

    local ability_ext = ScriptUnit.has_extension(unit, "ability_system")
    if not ability_ext then return 0, 0 end

    local ABILITY_NAME = "pocketable_ability"

    if ability_ext.ability_is_equipped and ability_ext:ability_is_equipped(ABILITY_NAME) then
        -- Optional: verify it is the broker group if you want to be extra safe,
        -- but usually checking the slot is enough if they are carrying the item.
        local rem, max_cooldown = mod.ability_cooldown_state(ability_ext, ABILITY_NAME)
        return rem, max_cooldown
    end

    return 0, 0
end

-- ===================================
-- Team tile state: pockets (crate + stimm)
-- ===================================
-- Per-peer pickup latches: a changed item keeps that pocket at full opacity for a short time.
local _prev_stimm_kind_by_pid         = {}
local _stimm_pickup_show_until_by_pid = {}
local _prev_crate_kind_by_pid         = {}
local _crate_pickup_show_until_by_pid = {}

-- Shared context pool (read synchronously by PV.team_flags_for_peer). Icon colours are stored in
-- tables owned by pockets_out, because RingHud_state_team now keeps one pockets table per teammate
-- and may hand a teammate's state to a second consumer after another teammate has been built.
local _flags_ctx_pool                 = {}

-- Fills pockets_out (the pooled RingHud_state_team result.pockets table) for one teammate.
-- Called from RingHud_state_team.build. pocketables_visibility.lua is looked up at call time
-- because it io_dofiles this file (a load-time require here would recurse).
function P.update_pockets(pockets_out, unit, pid, t, force_show, hp_frac, ability_secs, ability_max, reserve_frac)
    if not pockets_out then
        return
    end

    t                                         = t or 0

    -- One visual_loadout lookup shared by both pockets (nil-safe: the helpers re-check the unit).
    local vload                               = unit and _unit_alive(unit)
        and ScriptUnit.has_extension(unit, "visual_loadout_system") or nil
    local c_icon, c_tint, c_kind, c_map_known = P.crate_icon_and_color(unit, vload)
    local s_icon, s_tint, s_kind, s_map_known = P.stimm_icon_and_color(unit, vload)

    local stimm_show_until
    local crate_show_until

    if pid then
        if s_kind ~= nil and s_kind ~= _prev_stimm_kind_by_pid[pid] then
            _stimm_pickup_show_until_by_pid[pid] = t + (C.STIMM_PICKUP_LATCH_SEC or 10)
        end
        _prev_stimm_kind_by_pid[pid] = s_kind
        stimm_show_until             = _stimm_pickup_show_until_by_pid[pid]

        if c_kind ~= nil and c_kind ~= _prev_crate_kind_by_pid[pid] then
            _crate_pickup_show_until_by_pid[pid] = t + (C.CRATE_PICKUP_LATCH_SEC or 10)
        end
        _prev_crate_kind_by_pid[pid] = c_kind
        crate_show_until             = _crate_pickup_show_until_by_pid[pid]
    end

    local stimm_cd_rem, stimm_cd_max = 0, 0
    if s_kind == "broker" then
        stimm_cd_rem, stimm_cd_max = P.stimm_cooldown_state(unit)
    end

    -- Team-wide averages are polled every 10 s by context/team_stats_context.lua.
    local ctx                = _flags_ctx_pool
    ctx.t                    = t
    ctx.hp_frac              = hp_frac
    ctx.ability_cd_remaining = ability_secs
    ctx.ability_cd_max       = ability_max
    ctx.stimm_cd_remaining   = stimm_cd_rem
    ctx.stimm_cd_max         = stimm_cd_max
    ctx.reserve_frac         = reserve_frac
    ctx.group_hp_avg         = math.clamp(mod.team_average_health_fraction or 1, 0, 1)
    ctx.group_ammo_need      = 1 - math.clamp(mod.team_average_ammo_fraction or 1, 0, 1)
    ctx.stimm_icon           = s_icon
    ctx.crate_icon           = c_icon
    ctx.stimm_kind           = s_kind
    ctx.stimm_mapping_known  = s_map_known
    ctx.crate_kind           = c_kind
    ctx.crate_mapping_known  = c_map_known
    ctx.stimm_show_until     = stimm_show_until
    ctx.crate_show_until     = crate_show_until
    ctx.force_show           = force_show

    local PV                 = mod.pocketables_visibility
    local flags              = PV and PV.team_flags_for_peer and PV.team_flags_for_peer(pid or "unknown", ctx)
    local stimm_flags        = flags and flags.stimm
    local crate_flags        = flags and flags.crate

    local stimm_enabled      = stimm_flags and stimm_flags.enabled or false
    local crate_enabled      = crate_flags and crate_flags.enabled or false

    local stimm_color_argb
    if s_icon and s_tint and stimm_enabled then
        stimm_color_argb = pockets_out._stimm_color_buf
        if not stimm_color_argb then
            stimm_color_argb             = { 0, 0, 0, 0 }
            pockets_out._stimm_color_buf = stimm_color_argb
        end
        stimm_color_argb[1] = math.clamp(stimm_flags.alpha or 0, 0, 255)
        stimm_color_argb[2] = s_tint[2] or 0
        stimm_color_argb[3] = s_tint[3] or 0
        stimm_color_argb[4] = s_tint[4] or 0
    end

    local crate_color_argb
    if c_icon and c_tint and crate_enabled then
        crate_color_argb = pockets_out._crate_color_buf
        if not crate_color_argb then
            crate_color_argb             = { 0, 0, 0, 0 }
            pockets_out._crate_color_buf = crate_color_argb
        end
        crate_color_argb[1] = math.clamp(crate_flags.alpha or 0, 0, 255)
        crate_color_argb[2] = c_tint[2] or 0
        crate_color_argb[3] = c_tint[3] or 0
        crate_color_argb[4] = c_tint[4] or 0
    end

    pockets_out.crate_enabled      = crate_enabled
    pockets_out.crate_full_opacity = crate_flags and crate_flags.full or false
    pockets_out.crate_icon         = c_icon
    pockets_out.crate_color_argb   = crate_color_argb

    pockets_out.stimm_enabled      = stimm_enabled
    pockets_out.stimm_full_opacity = stimm_flags and stimm_flags.full or false
    pockets_out.stimm_icon         = s_icon
    pockets_out.stimm_color_argb   = stimm_color_argb
end

return P
