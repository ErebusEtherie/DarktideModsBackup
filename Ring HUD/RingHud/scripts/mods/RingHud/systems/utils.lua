-- File: RingHud/scripts/mods/RingHud/systems/utils.lua
-- Core helpers: ring arcs/segments, numbers, timer opacity, ammo sums and text formatting.
-- The rest of mod.utils lives in three sibling files that write into the same table
-- (loaded once from RingHud.lua, so the frequent io_dofiles of this file stay a single file read):
--  • systems/utils_style.lua  — style colour/visibility, scale/offset/bias/shake, material values
--  • systems/utils_buffs.lua  — buff template names, stack counts, proc cooldown fractions
--  • systems/utils_player.lua — archetype glyph, sorted teammates, ADS/effective bias, HUD element lookup
local mod = get_mod("RingHud"); if not mod then return {} end

-- NOTE: do NOT early-return the cached table (`if mod.utils then return end`).
-- On a DMF hot-reload that returns a STALE utils and skips every function
-- definition below, so newer helpers (player_ring_radius, arc_envelope, etc.)
-- silently vanish and ring tuning "stops working". Instead
-- reuse the existing table and redefine functions in place, so existing local `U`
-- references in other modules see the refreshed helpers.
-- (The sibling utils_*.lua files follow the same rule.)
local C                         = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
local UIFontSettings            = require("scripts/managers/ui/ui_font_settings")

mod.utils                       = mod.utils or {}
local RingHudUtils              = mod.utils

-- e.g. string.format(RingHudUtils.percent_num_format, 73.2) -> "73%"
RingHudUtils.percent_num_format = "%01.f%%"

--------------------------------------------------------------------------------
-- Ring arc helpers
--------------------------------------------------------------------------------

-- Live arc envelope (bottom, top) for a bar from the Ring Arc sliders
-- (arc_<bar>_pos = start, arc_<bar>_len = span). Falls back to the feature's
-- hardcoded defaults. Read this at the top of a feature's update so the bar's
-- angular position/length tracks the sliders live (no rebuild needed).
-- Setting ids per bar, built once per bar name.
local _arc_pos_keys             = {}
local _arc_len_keys             = {}

function RingHudUtils.arc_envelope(bar, def_bottom, def_top)
    local st = mod._settings
    if st and bar then
        local pos_key = _arc_pos_keys[bar]
        if not pos_key then
            pos_key            = "arc_" .. bar .. "_pos"
            _arc_pos_keys[bar] = pos_key
            _arc_len_keys[bar] = "arc_" .. bar .. "_len"
        end
        local pos = tonumber(st[pos_key])
        local len = tonumber(st[_arc_len_keys[bar]])
        if pos and len and len > 0 then
            return pos, pos + len
        end
    end
    return def_bottom, def_top
end

--------------------------------------------------------------------------------
-- Number helpers (shared)
--------------------------------------------------------------------------------

-- Round to nearest integer (ties away from zero), tolerant of nil/non-number
function mod.round_int(x)
    x = tonumber(x)
    if not x then
        return 0
    end

    if x >= 0 then
        return math.floor(x + 0.5)
    else
        return math.ceil(x - 0.5)
    end
end

-- Convenience alias for modules using `local U = io_dofile(utils)`
RingHudUtils.round_int = mod.round_int

--------------------------------------------------------------------------------
-- Segments / arcs
--------------------------------------------------------------------------------

-- Returns {top, bottom} for the i-th segment out of n, respecting gaps.
function RingHudUtils.seg_arc_range(i, n)
    n            = (n and n > 0) and n or 1 -- guard against divide-by-zero
    local span   = (C.ARC_MAX - C.ARC_MIN)
    local seg    = span / n
    local gap    = C.SEGMENT_GAP
    local bottom = C.ARC_MIN + (i - 1) * seg + gap
    local top    = C.ARC_MIN + i * seg - gap
    return { top, bottom }
end

--------------------------------------------------------------------------------
-- Opacity for timers (0..255)
--------------------------------------------------------------------------------

function RingHudUtils.calculate_opacity(timer, max_duration)
    if not timer or timer <= 0 then return 0 end
    max_duration = math.max(max_duration or 0, 0.001)
    local t_clamped = math.clamp(timer, 0, max_duration)
    return math.floor(math.lerp(0, 255, 1 - (t_clamped / max_duration)))
end

--------------------------------------------------------------------------------
-- Ammo helpers
--------------------------------------------------------------------------------

-- Sums a scalar or array field (e.g. ammo reserves in 1.10+).
function RingHudUtils.sum_ammo_field(v, max_size)
    if type(v) == "number" then
        return v
    elseif type(v) == "table" then
        local total = 0
        local n = max_size or #v
        for i = 1, n do
            local elem = v[i]
            -- Nil protection: stop if the array has a hole, treating end of valid data.
            if elem == nil then break end
            total = total + (elem or 0)
        end
        return total
    end
    return 0
end

--------------------------------------------------------------------------------
-- Segment & text formatting helpers
--------------------------------------------------------------------------------

-- Computes {top, bottom} arcs for num_segments evenly spaced segments between arc_min and
-- arc_max with gap_size between them. Results are memoized per segment count in cache_table,
-- which is invalidated whenever the envelope (arc_min, arc_max, gap_size) changes.
-- This is the single implementation shared by every segmented bar (dodge, charge, ammo clip,
-- grenades, talents). Callers that use different gaps should pass separate cache tables.
function RingHudUtils.get_segment_arcs(cache_table, num_segments, arc_min, arc_max, gap_size)
    if not cache_table or not num_segments or num_segments <= 0 then return nil end

    gap_size = gap_size or 0

    if cache_table._arc_min ~= arc_min
        or cache_table._arc_max ~= arc_max
        or cache_table._gap_size ~= gap_size
    then
        cache_table._arc_min  = arc_min
        cache_table._arc_max  = arc_max
        cache_table._gap_size = gap_size

        for k in pairs(cache_table) do
            if type(k) == "number" then cache_table[k] = nil end
        end
    end

    local cached = cache_table[num_segments]
    if cached then return cached end

    local arcs         = {}
    local total_arc    = arc_max - arc_min
    local num_gaps     = math.max(0, num_segments - 1)
    local visual_space = math.max(0, total_arc - (num_gaps * gap_size))
    local seg_arc      = visual_space / num_segments
    local current_bot  = arc_min

    for i = 1, num_segments do
        local top = math.min(arc_max, current_bot + seg_arc)
        if i == num_segments then top = arc_max end
        arcs[i] = { top, current_bot }
        current_bot = top + gap_size
    end

    cache_table[num_segments] = arcs
    return arcs
end

function RingHudUtils.format_single_cd(cd)
    if cd <= 1 then
        return string.format("%.1fs", math.max(0, cd))
    else
        return string.format("%ds", math.ceil(cd))
    end
end

function RingHudUtils.get_buff_font_settings()
    return "machine_medium", true
end

function RingHudUtils.get_cd_font_settings()
    local font_type = mod._settings and mod._settings.player_hud_font

    if not font_type or font_type == "" then
        font_type = "proxima_nova_bold"
    end

    local drop_shadow = UIFontSettings.hud_body and UIFontSettings.hud_body.drop_shadow or nil
    return font_type, drop_shadow
end

-- Shared output colour, refilled on every call. Both callers (ability_feature, pocketable_feature)
-- pass it straight to U.set_style_text_color, which copies the values.
local _buff_timer_color = { 0, 0, 0, 0 }

function RingHudUtils.buff_timer_text_and_color(current, max_duration)
    local value = current or 0
    local max   = max_duration or 0

    if value <= 0 or max <= 0 then
        return "", nil
    end

    local clamped   = math.max(0, value)
    local intensity = RingHudUtils.calculate_opacity(clamped, max)

    local text
    if clamped <= 1 then
        text = string.format("%.1f", clamped)
    else
        text = string.format("%d", math.ceil(clamped))
    end

    local color = _buff_timer_color
    color[1], color[2], color[3], color[4] = intensity, intensity, 255 - intensity, 0
    return text, color
end

return RingHudUtils
