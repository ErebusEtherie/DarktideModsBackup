-- File: RingHud/scripts/mods/RingHud/core/RingHud_state_team.lua
local mod = get_mod("RingHud"); if not mod then return {} end

mod.team_marker_state    = mod.team_marker_state or {}
local RingHud_state_team = mod.team_marker_state

local C                  = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
local T                  = mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_toughness")
local P                  = mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_pocketables")
local Status             = mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_icon")
local Name               = mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_names")
local NameCache          = mod.name_cache or mod:io_dofile("RingHud/scripts/mods/RingHud/team/name_cache")
local U                  = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

mod:io_dofile("RingHud/scripts/mods/RingHud/team/visibility")
local V             = mod.team_visibility

local THV           = mod.toughness_hp_visibility or
    mod:io_dofile("RingHud/scripts/mods/RingHud/context/toughness_hp_visibility")

local UIHudSettings = require("scripts/settings/ui/ui_hud_settings")
local UISettings    = require("scripts/settings/ui/ui_settings")
local Ammo          = require("scripts/utilities/ammo")

local Assist        = rawget(mod, "_assist_module")
if Assist == nil then
    local mod_or_err = mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_assist")
    Assist = (mod_or_err and mod_or_err) or false
    mod._assist_module = Assist
end
if Assist == false then Assist = nil end

local SETTINGS                  = mod._settings

local math_clamp                = math.clamp
local math_floor                = math.floor
local math_ceil                 = math.ceil

local _prev_reserve_frac_by_pid = {}

local _result_pool              = {}
local _hp_pool                  = {}
local _counters_pool            = {}
local _status_pool              = {}
local _pockets_pool             = {}
local _assist_pool              = {}

local _peer_ctx_pool            = {}

-- Read-only constants hoisted out of build().
local _VIS_HIDDEN               = { show_bar = false, show_text = false }
local _AUSPEX_STATUS_COLOR      = { 255, 216, 237, 190 } -- ui_hud_green_super_light used by DT for luggable status icon

-- Floating "primary only" names memoised by their full markup (a handful of distinct strings per session).
local _primary_name_by_full     = {}

local function _get_pooled_result()
    local result = _result_pool
    local hp = _hp_pool
    local counters = _counters_pool
    local status = _status_pool
    local pockets = _pockets_pool
    local assist = _assist_pool

    -- Clear previous values / Link tables
    result.hp = hp
    result.counters = counters
    result.status = status
    result.pockets = pockets
    result.assist = assist

    return result, hp, counters, status, pockets, assist
end

-- ---------- Small locals ----------

local function _now()
    local MT = Managers and Managers.time
    if MT and MT.time then
        return MT:time("ui") or MT:time("gameplay") or os.clock()
    end
    return os.clock()
end

local function _player_for_unit(unit)
    local pm = Managers.player
    return pm and pm:player_by_unit(unit) or nil
end

local function _safe_profile(player)
    if not player or player.__deleted then return nil end
    if type(player.profile) == "function" then
        return player:profile()
    end
    return rawget(player, "profile")
end

local function _health_ext(unit)
    return unit and ScriptUnit.has_extension(unit, "health_system")
end

local function _uds(unit)
    return unit and ScriptUnit.has_extension(unit, "unit_data_system")
end

local function _is_human_from_player(player)
    if not player or player.__deleted then return false end
    if player.is_human_controlled then
        return player:is_human_controlled()
    end
    if player.is_bot_player then
        return not player:is_bot_player()
    end
    if player.is_bot then
        return not player:is_bot()
    end
    return true
end

-------------------------------------------------------------------------------
-- Ammo helpers (handle scalar or array-style reserves safely)
-------------------------------------------------------------------------------

local function _secondary_total_ammo_frac_for_unit(unit)
    local uds = _uds(unit)
    if not uds then return nil end

    local comp = uds:read_component("slot_secondary")
    if not comp then return nil end

    local cur_res = U.sum_ammo_field(comp.current_ammunition_reserve)
    local max_res = U.sum_ammo_field(comp.max_ammunition_reserve)

    local cur_clip = 0
    local max_clip = 0
    if comp.current_ammunition_clip and comp.max_ammunition_clip then
        cur_clip = Ammo.current_ammo_in_clips(comp) or 0
        max_clip = Ammo.max_ammo_in_clips(comp) or 0
    end

    local total_cur = comp.free_ammunition_transfer == true
        and cur_res
        or cur_res + cur_clip
    local total_max = max_res + max_clip

    if total_max and total_max > 0 then
        return math_clamp(total_cur / total_max, 0, 1)
    end

    return nil
end

-- ---------- Per-unit state shared between consumers ----------
local STATE_SHARE_WINDOW = 0.025

-- Keyed by the Player object (stable across respawns; weak so departed players are collected),
-- or by the unit when no Player is available.
local _unit_states       = setmetatable({}, { __mode = "k" })

local function _state_for(key)
    local rec = _unit_states[key]
    if not rec then
        rec = {
            at       = -math.huge,
            hp       = {},
            counters = {},
            status   = {},
            pockets  = {},
            assist   = {},
        }
        _unit_states[key] = rec
    end
    return rec
end

local function _compute_unit_state(rec, unit, player, pid, t, force_show, status_enabled)
    local hp, counters, status = rec.hp, rec.counters, rec.status

    -- Health / corruption / toughness
    local he                   = _health_ext(unit)
    local wounds               = 1
    local hp_frac              = 0
    local cor_frac             = 0
    if he then
        wounds   = math_clamp(
            (he.num_wounds and he:num_wounds()) or (he.max_wounds and he:max_wounds()) or 1,
            1, C.MAX_WOUNDS_CAP
        )
        hp_frac  = math_clamp((he.current_health_percent and he:current_health_percent()) or 0, 0, 1)
        cor_frac = math_clamp((he.permanent_damage_taken_percent and he:permanent_damage_taken_percent()) or 0, 0, 1)
    end
    local tough_state  = T.state(unit)

    ----------------------------------------------------------------
    -- Counters (ammo reserve %, ability cooldown seconds).
    ----------------------------------------------------------------
    local reserve_frac = _secondary_total_ammo_frac_for_unit(unit)

    if pid then
        local prev = _prev_reserve_frac_by_pid[pid]
        if reserve_frac ~= nil and prev ~= nil and math.abs(reserve_frac - prev) > 0.001 then
            if mod.ammo_vis_team_recent_change_bump then
                mod.ammo_vis_team_recent_change_bump(pid)
            end
        end
        _prev_reserve_frac_by_pid[pid] = reserve_frac
    end

    local ability_secs = 0
    local ability_max  = 0
    do
        local ability_ext = unit and ScriptUnit.has_extension(unit, "ability_system")
        if ability_ext and ability_ext:ability_is_equipped("combat_ability") then
            local rem, max_cd = mod.ability_cooldown_state(ability_ext, "combat_ability")
            ability_secs      = (rem > 0) and math_ceil(rem) or 0
            ability_max       = max_cd or 0
        end
    end

    ----------------------------------------------------------------
    -- Ability CD / toughness counter visibility
    ----------------------------------------------------------------
    local show_cd = false
    if V and V.counters then
        show_cd = V.counters(force_show)
    else
        local mode = SETTINGS.team_munitions or "team_munitions_ammo_context_cd_enabled"
        if mode == "team_munitions_ammo_context_cd_enabled"
            or mode == "team_munitions_ammo_always_cd_always"
        then
            show_cd = true
        end
    end

    ----------------------------------------------------------------
    -- Status (logic vs icon)
    ----------------------------------------------------------------
    local raw_status_kind = Status.for_unit(unit) or nil

    local status_kind     = raw_status_kind
    if not status_enabled then
        status_kind = nil
    end

    local status_icon_color = status_kind and UIHudSettings.player_status_colors and
        UIHudSettings.player_status_colors[status_kind] or nil

    if status_kind == "auspex" then
        status_icon_color = _AUSPEX_STATUS_COLOR
    end

    ----------------------------------------------------------------
    -- Assist / ledge / respawn view: logic lives in team/team_assist.lua
    ----------------------------------------------------------------
    local assist = rec.assist
    if Assist and Assist.update_view then
        Assist.update_view(assist, unit, player, raw_status_kind)
    else
        assist.show           = false
        assist.respawn_digits = nil
    end

    local peer_ctx               = _peer_ctx_pool
    peer_ctx.hp_fraction         = hp_frac
    peer_ctx.corruption_fraction = cor_frac
    peer_ctx.max_wounds_segments = wounds
    peer_ctx.tough_overshield    = (tough_state == "overshield")
    peer_ctx.tough_broken        = (tough_state == "broken")
    local prox_healing           = mod.prox_healing or 0
    peer_ctx.prox_healing        = prox_healing
    peer_ctx.near_health_station = (prox_healing >= 2)
    peer_ctx.near_med_crate      = (prox_healing >= 1)

    local vis                    = (THV and mod.thv_team_for_peer and mod.thv_team_for_peer(pid or "unknown", peer_ctx)) or
        _VIS_HIDDEN
    local hp_bars_enabled        = vis.show_bar == true
    local hp_text_visible        = vis.show_text == true

    local tough_int              = 0
    do
        local t_ext = unit and ScriptUnit.has_extension(unit, "toughness_system")
        if t_ext and t_ext.remaining_toughness then
            tough_int = math_floor((t_ext:remaining_toughness() or 0) + 0.5)
        elseif t_ext and t_ext.current_toughness_percent and t_ext.max_toughness_visual then
            tough_int = math_floor(
                (t_ext:current_toughness_percent() or 0) * (t_ext:max_toughness_visual() or 0) + 0.5
            )
        end
    end

    rec.raw_status_kind      = raw_status_kind

    hp.wounds                = wounds
    hp.hp_frac               = hp_frac
    hp.cor_frac              = cor_frac
    hp.tough_state           = tough_state
    hp.bars_enabled          = hp_bars_enabled
    hp.text_visible          = hp_text_visible

    counters.reserve_frac    = reserve_frac
    counters.ability_secs    = ability_secs
    counters.show_cd         = show_cd
    counters.show_tough_text = hp_text_visible
    counters.tough_int       = tough_int

    status.kind              = status_kind
    status.show_icon         = status_kind ~= nil
    status.icon_color_argb   = status_icon_color

    if P and P.update_pockets then
        P.update_pockets(rec.pockets, unit, pid, t, force_show, hp_frac, ability_secs, ability_max, reserve_frac)
    end
end

-- ---------- Public: build(unit, marker, opts) ----------
-- The returned table is shared and its sub-tables belong to this teammate's cached state:
-- read it immediately (all callers apply it to their widget straight away).

function RingHud_state_team.build(unit, marker, opts)
    local t               = (opts and opts.t) or _now()
    local force_show      = (opts and opts.force_show == true) or false

    local player          = (opts and opts.player) or _player_for_unit(unit)

    local is_human_player = _is_human_from_player(player)
    local is_human_unit   = (unit and U.unit_alive(unit)) and
        (Status.is_human_player_unit and Status.is_human_player_unit(unit) or false) or false
    local is_human        = is_human_unit or is_human_player

    if not is_human then
        local result = _get_pooled_result()
        result.ok = false
        return result
    end

    local icon_only   = false
    local profile     = _safe_profile(player)
    local glyph       = mod.get_archetype_glyph(profile)
    local tint        = mod.team_slot_tint_argb(player, marker)

    -- Peer id (for cloned name + vis/pocket latches)
    local pid         = (opts and opts.peer_id)
        or (marker and (marker.peer_id or marker.peer))
        or nil

    local tni_setting = SETTINGS.team_name_icon or "name1_icon1_status1"

    if tni_setting ~= RingHud_state_team._cached_tni_setting then
        RingHud_state_team._cached_tni_setting = tni_setting
        RingHud_state_team._tni_status_enabled = string.find(tni_setting, "status1") ~= nil
        RingHud_state_team._tni_arch_is_small  = string.find(tni_setting, "icon0") ~= nil
        RingHud_state_team._tni_name0          = string.find(tni_setting, "name0") ~= nil
        RingHud_state_team._tni_name1          = string.find(tni_setting, "name1") ~= nil
    end

    local status_enabled = RingHud_state_team._tni_status_enabled
    local arch_is_small  = RingHud_state_team._tni_arch_is_small

    local is_floating    = marker ~= nil -- Presence of marker implies floating tile logic

    -- Check for "name0" (No Name). If present AND we are floating, we force the name to blank.
    -- (Docked HUD always shows names even if "name0" is selected, as that setting applies to floating tiles.)
    local is_name_hidden = is_floating and RingHud_state_team._tni_name0

    -- Floating HUDs with "name1" setting: Only show Primary Name (slot colored).
    -- Docked HUDs: Always show Full Name (Primary + Account + TL/WRU).
    local name_mode      = "full"

    if is_floating and RingHud_state_team._tni_name1 then
        name_mode = "primary_only"
    end

    ----------------------------------------------------------------
    -- Name markup:
    ----------------------------------------------------------------
    local name_full

    if is_name_hidden then
        name_full = ""
    else
        local context = is_floating and "floating" or "docked"

        if NameCache and NameCache.compose_team_name then
            name_full = NameCache:compose_team_name(player, tint, nil, context)
        else
            name_full = Name.compose(player, profile, tint, nil, nil, context)
        end
    end

    local name = name_full

    if not is_name_hidden and name_mode == "primary_only" and type(name_full) == "string" then
        local cached = _primary_name_by_full[name_full]
        if not cached then
            cached = name_full
            local white_tag_start = string.find(name_full, "{#color%(255,255,255%)}")
            if white_tag_start then
                cached = string.sub(name_full, 1, white_tag_start - 1) .. "{#reset()}"
            end
            _primary_name_by_full[name_full] = cached
        end
        name = cached
    end

    ----------------------------------------------------------------
    -- Unit-derived state: reuse it if another consumer built this teammate a moment ago.
    ----------------------------------------------------------------
    local rec = _state_for(player or unit)
    local now = _now()
    local age = now - rec.at

    if not (rec.unit == unit
            and rec.pid == pid
            and rec.force_show == force_show
            and rec.status_enabled == status_enabled
            and age >= 0 and age < STATE_SHARE_WINDOW)
    then
        _compute_unit_state(rec, unit, player, pid, t, force_show, status_enabled)
        rec.unit, rec.pid, rec.force_show, rec.status_enabled, rec.at =
            unit, pid, force_show, status_enabled, now
    end

    local result                 = _result_pool

    result.hp                    = rec.hp
    result.counters              = rec.counters
    result.status                = rec.status
    result.pockets               = rec.pockets
    result.assist                = rec.assist

    result.ok                    = is_human and ((unit ~= nil) or (rec.raw_status_kind == "dead"))
    result.t                     = t
    result.force_show            = force_show

    result.player                = player
    result.profile               = profile

    result.peer_id               = pid

    result.icon_only             = icon_only

    result.name_markup           = name
    result.arch_glyph            = glyph
    result.tint_argb255          = tint

    result.show_arch_icon_widget = not arch_is_small

    return result
end

return RingHud_state_team
