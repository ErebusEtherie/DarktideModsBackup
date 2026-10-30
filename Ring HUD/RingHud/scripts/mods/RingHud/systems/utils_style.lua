-- File: RingHud/scripts/mods/RingHud/systems/utils_style.lua
-- Widget-style helpers: colour/visibility writes, scale/offset/bias/shake, material values.
-- Part of mod.utils (see systems/utils.lua): writes into the same shared table, so every module's
-- `local U = mod:io_dofile(".../utils")` reaches these helpers unchanged. Loaded once, by RingHud.lua.
local mod = get_mod("RingHud"); if not mod then return {} end

mod.utils          = mod.utils or {}
local RingHudUtils = mod.utils

--------------------------------------------------------------------------------
-- Color helpers (shared)
--------------------------------------------------------------------------------

-- Compare ARGB255 or RGBA1 4-tuples (tolerant of nil)
function RingHudUtils.colors_equal(a, b)
    if a == b then return true end
    if not a or not b then return false end
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
end

local _WHITE_ARGB255 = { 255, 255, 255, 255 }
local _WHITE_RGBA1   = { 1, 1, 1, 1 }

-- Writes an ARGB255 colour into style[key] (text_color / color), falling back to white per channel.
-- Returns: changed (bool)
local function _set_style_argb(style, key, argb255, changed)
    if not style then return changed or false end

    local nc = (type(argb255) == "table") and argb255
        or (mod.PALETTE_ARGB255 and mod.PALETTE_ARGB255.GENERIC_WHITE) or _WHITE_ARGB255
    local a, r, g, b = nc[1] or 255, nc[2] or 255, nc[3] or 255, nc[4] or 255

    local c = style[key]
    if not c then
        style[key] = { a, r, g, b }
        return true
    elseif c[1] ~= a or c[2] ~= r or c[3] ~= g or c[4] ~= b then
        c[1], c[2], c[3], c[4] = a, r, g, b
        return true
    end

    return changed == true
end

-- Style text color (ARGB255).
-- Supports optional accumulator arg: set_style_text_color(style, argb255, changed)
-- Returns: changed (bool)
function RingHudUtils.set_style_text_color(style, argb255, changed)
    return _set_style_argb(style, "text_color", argb255, changed)
end

-- Style color (ARGB255).
-- Supports optional accumulator arg: set_style_color(style, argb255, changed)
-- Returns: changed (bool)
function RingHudUtils.set_style_color(style, argb255, changed)
    return _set_style_argb(style, "color", argb255, changed)
end

-- Toggle style.visible and alpha.
-- Supports optional accumulator arg: set_style_visible(style, is_visible, changed)
-- Returns: changed (bool)
function RingHudUtils.set_style_visible(style, is_visible, changed)
    if not style then return changed or false end
    local did = false

    if style.visible ~= is_visible then
        style.visible = is_visible
        did = true
    end

    -- If a color is present, drive the alpha channel (ARGB255)
    if style.color then
        local want_a = is_visible and 255 or 0
        if style.color[1] ~= want_a then
            style.color[1] = want_a
            did = true
        end
    end

    return (changed == true) or did
end

--------------------------------------------------------------------------------
-- Player ring rotation (degrees from editor; radians in UI rotated_texture)
--------------------------------------------------------------------------------
-- Only the ring's curved material passes rotate, not its independent text.
-- The pivot must follow the rendered size, including an elliptical aspect.
-- Called on definition/rebuild, live retune and editor refresh only.
function mod.set_player_ring_rotation(widget, degrees)
    if not (widget and widget.style) then return end
    local angle = math.rad(tonumber(degrees) or 0)
    local changed = false
    for _, style in pairs(widget.style) do
        if style.material_values and style.material_values.arc_top_bottom and style.size then
            local pivot = style.pivot
            local half_x, half_y = style.size[1] * 0.5, style.size[2] * 0.5
            if not pivot then
                pivot = { half_x, half_y }
                style.pivot = pivot
                changed = true
            elseif pivot[1] ~= half_x or pivot[2] ~= half_y then
                pivot[1], pivot[2] = half_x, half_y
                changed = true
            end
            if style.angle ~= angle then
                style.angle = angle
                changed = true
            end
        end
    end
    if changed then widget.dirty = true end
end

--------------------------------------------------------------------------------
-- Player ring radius: exact original shader radius at each ring's saved default.
--------------------------------------------------------------------------------
-- Changes only the radial position of curved material passes. The quad dimensions,
-- arc envelope, thickness, ellipse and independent text widgets are unaffected.
-- The same helper is used at definition creation, for live retuning and in the
-- Advanced Settings preview to guarantee consistent results.
local PLAYER_RADIUS_STO = {
    toughness = 0.53,
    peril = 0.45,
    stamina = 0.45,
    charge = 0.45,
    dodge = 0.45,
    blitz = 0.405,
    talent = 0.405,
    ammo = 0.405,
}

function mod.set_player_ring_radius(widget, ring, radius)
    if not (widget and widget.style) then return end
    local defaults = mod.PLAYER_RING_RADIUS_DEFAULTS
    local default = defaults and defaults[ring]
    local original_sto = PLAYER_RADIUS_STO[ring]
    if not (default and original_sto and default > 0) then return end

    local desired = original_sto * ((tonumber(radius) or default) / default)
    local changed = false
    for _, style in pairs(widget.style) do
        local mv = style.material_values
        local sto = mv and mv.arc_top_bottom and mv.SizeThicknessOutline
        if sto and sto[1] ~= desired then
            sto[1] = desired
            changed = true
        end
    end
    if changed then widget.dirty = true end
end

--------------------------------------------------------------------------------
-- Whole-widget hide latch (player ring widgets)
--------------------------------------------------------------------------------
-- A widget whose passes are all hidden is still walked pass by pass when drawn. These helpers let a
-- feature mark such a widget as fully hidden: widget.visible = false makes the player HUD's
-- _draw_widgets skip it entirely, and the latch lets the feature skip its own hide loop on later frames.
-- Any code path that shows a pass must call unlatch_widget first.

-- Returns true if the widget is already latched hidden (the caller can skip its hide loop).
function RingHudUtils.widget_latched_hidden(widget)
    return widget._rh_hidden == true
end

-- Marks a widget whose passes are all hidden as fully hidden.
function RingHudUtils.latch_widget_hidden(widget)
    widget._rh_hidden = true
    widget.visible    = false
end

-- Reverses latch_widget_hidden. Cheap no-op when the widget is not latched.
function RingHudUtils.unlatch_widget(widget)
    if widget._rh_hidden then
        widget._rh_hidden = nil
        widget.visible    = true
    end
end

--------------------------------------------------------------------------------
-- Offset/scale utilities (generic)
--------------------------------------------------------------------------------

-- Scale size/pivot/font_size by s, and counter-scale offset by 1/s (optional)
function RingHudUtils.apply_scale_and_offset(style, s)
    if not style or not s or s == 1 then return end
    local inv = (s ~= 0) and (1 / s) or 1

    if style.size then
        style.size[1] = style.size[1] * s
        style.size[2] = style.size[2] * s
    end
    if style.pivot then
        style.pivot[1] = style.pivot[1] * s
        style.pivot[2] = style.pivot[2] * s
    end
    if type(style.font_size) == "number" then
        style.font_size = style.font_size * s
    end
    if style.offset then
        style.offset[1] = style.offset[1] * inv
        style.offset[2] = style.offset[2] * inv
        -- z remains unchanged
    end
end

--------------------------------------------------------------------------------
-- Offset-bias utilities (for the "ring_offset_bias" setting)
--------------------------------------------------------------------------------

local function _ensure_base(widget, style_key)
    if not (widget and widget.style and widget.style[style_key]) then return nil end
    local s = widget.style[style_key]
    s.offset = s.offset or { 0, 0, 0 }

    widget._ringhud_base_offsets = widget._ringhud_base_offsets or {}
    local base = widget._ringhud_base_offsets[style_key]

    if not base then
        base = { s.offset[1] or 0, s.offset[2] or 0, s.offset[3] or 0 }
        widget._ringhud_base_offsets[style_key] = base
    end

    return base, s
end

function RingHudUtils.apply_offset_bias(widget, style_key, dx, dy)
    local base, s = _ensure_base(widget, style_key)
    if not (base and s) then return end

    dx, dy = dx or 0, dy or 0
    s.offset[1] = base[1] + dx
    s.offset[2] = base[2] + dy
end

function RingHudUtils.apply_offset_bias_many(widget, style_keys, dx, dy)
    if not (widget and style_keys) then return end
    for i = 1, #style_keys do
        RingHudUtils.apply_offset_bias(widget, style_keys[i], dx, dy)
    end
end

-- Apply a positional bias only when `current_bias` changes.
function RingHudUtils.apply_bias_once(widget, current_bias, applier_fn)
    if not widget then return end
    current_bias = current_bias or 0

    if widget._ringhud_bias_version ~= current_bias then
        widget._ringhud_bias_version = current_bias
        if type(applier_fn) == "function" then
            applier_fn(current_bias)
        end
        widget.dirty = true
    end
end

--------------------------------------------------------------------------------
-- Style offset with optional shake (moved from core/HudElementRingHud_player.lua)
--------------------------------------------------------------------------------

-- Mutates `style.offset` using base + bias (+ optional shake), returns true if changed.
function RingHudUtils.apply_shake_to_style_offset(style, base_x, base_y, base_z,
                                                  apply_shake, dx, dy, px_bias_x, px_bias_y)
    if not style then return false end
    local changed = false

    base_x = base_x or 0
    base_y = base_y or 0
    base_z = base_z or 0

    style.offset = style.offset or { base_x, base_y, base_z }

    local px_x = (px_bias_x or 0)
    local px_y = (px_bias_y or 0)

    if apply_shake then
        px_x = px_x + (dx or 0)
        px_y = px_y + (dy or 0)
    end

    local tx, ty, tz = base_x + px_x, base_y + px_y, base_z

    if style.offset[1] ~= tx then
        style.offset[1] = tx; changed = true
    end
    if style.offset[2] ~= ty then
        style.offset[2] = ty; changed = true
    end
    if style.offset[3] ~= tz then
        style.offset[3] = tz; changed = true
    end

    return changed
end

--------------------------------------------------------------------------------
-- Material-values helpers (charge arcs etc.)
--------------------------------------------------------------------------------

-- mv.outline_color = RGBA1 (only write when changed). Returns true if changed.
function RingHudUtils.mv_set_outline(mv, rgba, changed)
    if not mv then return changed or false end
    local src = (type(rgba) == "table") and rgba or _WHITE_RGBA1
    local r, g, b, a = src[1] or 1, src[2] or 1, src[3] or 1, src[4] or 1
    local curr = mv.outline_color
    if not curr then
        mv.outline_color = { r, g, b, a }
        return true
    elseif curr[1] ~= r or curr[2] ~= g or curr[3] ~= b or curr[4] ~= a then
        curr[1], curr[2], curr[3], curr[4] = r, g, b, a
        return true
    end
    return changed or false
end

-- mv.arc_top_bottom = {top, bottom}. Returns true if changed.
function RingHudUtils.mv_set_arc(mv, top, bottom, changed)
    if not mv then return changed or false end
    local curr = mv.arc_top_bottom
    if not curr then
        mv.arc_top_bottom = { top, bottom }
        return true
    elseif curr[1] ~= top or curr[2] ~= bottom then
        curr[1], curr[2] = top, bottom
        return true
    end
    return changed or false
end

return RingHudUtils
