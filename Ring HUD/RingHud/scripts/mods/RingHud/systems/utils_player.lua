-- File: RingHud/scripts/mods/RingHud/systems/utils_player.lua
-- Player/HUD helpers: archetype glyph, sorted teammates, ADS and offset bias, HUD element lookup.
-- Part of mod.utils (see systems/utils.lua): writes into the same shared table, so every module's
-- `local U = mod:io_dofile(".../utils")` reaches these helpers unchanged. Loaded once, by RingHud.lua.
local mod = get_mod("RingHud"); if not mod then return {} end

local UISettings   = require("scripts/settings/ui/ui_settings")
mod.utils          = mod.utils or {}
local RingHudUtils = mod.utils

--------------------------------------------------------------------------------
-- Player utilities
--------------------------------------------------------------------------------

local function _safe_profile_from_player(player)
    if not player then
        return nil
    end

    local prof
    local profile_member = player.profile
    if type(profile_member) == "function" then
        prof = player:profile()
    else
        prof = rawget(player, "profile")
    end

    return (type(prof) == "table") and prof or nil
end

-- Cross-file API: Resolve archetype glyph from a Player or profile table.
-- Returns: glyph_string (never nil; uses fallback when unknown).
function mod.get_archetype_glyph(player_or_profile, fallback_glyph)
    local fallback = (type(fallback_glyph) == "string" and fallback_glyph ~= "") and fallback_glyph or ""

    if not player_or_profile then
        return fallback
    end

    local profile = nil

    -- Accept either a raw profile table or a Player-ish object.
    if type(player_or_profile) == "table" and player_or_profile.archetype ~= nil then
        profile = player_or_profile
    else
        profile = _safe_profile_from_player(player_or_profile)
    end

    local archetype_name =
        profile
        and profile.archetype
        and profile.archetype.name

    if type(archetype_name) ~= "string" or archetype_name == "" then
        return fallback
    end

    local map = UISettings and UISettings.archetype_font_icon
    local glyph = map and map[archetype_name]

    if type(glyph) == "string" and glyph ~= "" then
        return glyph
    end

    return fallback
end

-- Convenience alias for modules using `local U = io_dofile(utils)`
RingHudUtils.get_archetype_glyph = mod.get_archetype_glyph

-- Unit liveness through the game's ALIVE lookup table, falling back to the engine call
-- Unit.alive only when the table has no entry for the unit.
function RingHudUtils.unit_alive(unit)
    if not unit then
        return false
    end

    local alive_lookup = rawget(_G, "ALIVE")
    local alive        = alive_lookup and alive_lookup[unit]

    if alive == nil then
        return Unit.alive(unit)
    end

    return alive and true or false
end

-- Read-only empty fallback (no `or {}` allocation per call).
local _EMPTY = {}

local _sorted_teammates_cache = {}
local _sorted_teammates_next_t = 0
local _sorted_teammates_count = -1

local function _session_id_compare(a, b)
    return (a:session_id() or "") < (b:session_id() or "")
end

function RingHudUtils.sorted_teammates()
    local pm = Managers.player
    if not pm then return _sorted_teammates_cache end

    local now = Managers.time and Managers.time:time("gameplay") or 0
    local humans = (pm.human_players and pm:human_players()) or _EMPTY
    local count = 0
    for _ in pairs(humans) do count = count + 1 end

    -- Fast path: keep cache if roster count is unchanged and throttle has not expired
    if count == _sorted_teammates_count and now < _sorted_teammates_next_t then
        -- Purge any __deleted players from cache
        for i = #_sorted_teammates_cache, 1, -1 do
            if _sorted_teammates_cache[i].__deleted then
                table.remove(_sorted_teammates_cache, i)
            end
        end
        return _sorted_teammates_cache
    end

    _sorted_teammates_next_t = now + 0.5
    _sorted_teammates_count = count

    local local_player = pm.local_player_safe and pm:local_player_safe(1) or nil

    -- Reuse cache table
    for i = 1, #_sorted_teammates_cache do
        _sorted_teammates_cache[i] = nil
    end

    for _, p in pairs(humans) do
        if p ~= local_player and not p.__deleted then
            _sorted_teammates_cache[#_sorted_teammates_cache + 1] = p
        end
    end

    table.sort(_sorted_teammates_cache, _session_id_compare)

    return _sorted_teammates_cache
end

--------------------------------------------------------------------------------
-- ADS helpers
--------------------------------------------------------------------------------

local _ads_cache = false
local _ads_cache_t = -1

function RingHudUtils.is_ads_now()
    local now = Managers.time and Managers.time:time("gameplay") or 0
    if now - _ads_cache_t < 0.017 then
        return _ads_cache
    end
    _ads_cache_t = now

    local pm = Managers.player
    local player = pm and pm.local_player_safe and pm:local_player_safe(1) or nil
    local unit = player and not player.__deleted and player.player_unit or nil
    if not unit then
        _ads_cache = false
        return false
    end

    local ud_ext = ScriptUnit.has_extension(unit, "unit_data_system")
    if not ud_ext then
        _ads_cache = false
        return false
    end

    local alt = ud_ext:read_component("alternate_fire")
    _ads_cache = (alt and alt.is_active) or false
    return _ads_cache
end

-- Returns the effective offset-bias (0..200), preferring Scanner override, then ADS override, then default.
function RingHudUtils.effective_bias(is_ads)
    local b

    if mod.scanner_active then
        b = tonumber(mod._settings and mod._settings.scanner_offset_bias_override)
        if b ~= nil then
            if b < 0 then b = 0 elseif b > 200 then b = 200 end
            return b
        end
    end

    if is_ads then
        b = tonumber(mod._settings and mod._settings.ads_offset_bias_override)
        if b ~= nil then
            if b < 0 then b = 0 elseif b > 200 then b = 200 end
            return b
        end
    end
    b = tonumber(mod._settings and mod._settings.ring_offset_bias) or 0
    if b < 0 then b = 0 elseif b > 200 then b = 200 end
    return b
end

--------------------------------------------------------------------------------
-- HUD helpers (UIHud / constant elements)
--------------------------------------------------------------------------------

-- Returns: hud_instance, constant_elements_instance (may be nil, nil)
function RingHudUtils.get_current_hud_instances()
    local ui_manager = Managers.ui
    if not ui_manager then
        return nil, nil
    end

    return ui_manager._hud, ui_manager:ui_constant_elements()
end

-- Given hud/const and a class name, resolve the element instance
function RingHudUtils.resolve_element_instance(hud, const, class_name)
    local inst

    if hud and hud.element then
        inst = hud:element(class_name)
    end

    if (not inst) and const and const.element then
        inst = const:element(class_name)
    end

    return inst
end

return RingHudUtils
