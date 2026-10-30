-- File: RingHud/scripts/mods/RingHud/features/crosshair_feature.lua
local mod = get_mod("RingHud"); if not mod then return {} end

-- Public namespace (cross-file): attach to `mod.` per your rule.
mod.crosshair             = mod.crosshair or {}
local Crosshair           = mod.crosshair

-- Private state
Crosshair._installed      = Crosshair._installed or false
Crosshair._dx             = 0
Crosshair._dy             = 0
Crosshair._override_color = nil

-- Reusable override buffer (callers' tables are copied in, never kept).
local _override_buf       = { 255, 255, 255, 255 }

-- Crosshair parts tinted while an override is active (dot / projectile / standard crosses).
local TINT_STYLE_IDS      = {
    "charge_mask_left", "charge_mask_right",
    "left", "right", "top", "bottom",
    "dot", "center",
}
local TINT_STYLE_COUNT    = #TINT_STYLE_IDS

-- Public API ---------------------------------------------------------------

-- Returns latest crosshair deltas latched from the vanilla crosshair util.
function Crosshair.get_offset()
    return Crosshair._dx or 0, Crosshair._dy or 0
end

-- Set or clear the vanilla crosshair override color (expects ARGB255 table).
function Crosshair.set_override_color(color_argb255_or_nil)
    local c = color_argb255_or_nil
    if type(c) ~= "table" then
        Crosshair._override_color = nil
        return
    end

    local buf = _override_buf
    buf[1], buf[2], buf[3], buf[4] = c[1] or 255, c[2] or 255, c[3] or 255, c[4] or 255
    Crosshair._override_color = buf
end

function Crosshair.clear_override_color()
    Crosshair._override_color = nil
end

-- Optional convenience getter (for UI code that wants to branch quickly).
function Crosshair.has_override_color()
    return Crosshair._override_color ~= nil
end

-- Installation (hooks) -----------------------------------------------------

function Crosshair.init()
    if Crosshair._installed then
        return
    end
    Crosshair._installed = true

    local CrosshairUtil = require("scripts/ui/utilities/crosshair")

    -- 1) Latch vanilla crosshair deltas so HUD elements can “shake” with it.
    if CrosshairUtil and CrosshairUtil.position then
        mod:hook(CrosshairUtil, "position",
            function(func, dt, t, ui_hud, ui_renderer, current_x, current_y, pivot_position)
                local final_x, final_y = func(dt, t, ui_hud, ui_renderer, current_x, current_y, pivot_position)
                Crosshair._dx = final_x or 0
                Crosshair._dy = final_y or 0
                return final_x, final_y
            end)
    end

    -- 2) Vanilla crosshair recolor (safe, template-aware).
    mod:hook_safe(CLASS.HudElementCrosshair, "update", function(self)
        local color = Crosshair._override_color
        if not color then return end

        local widget = self._widget
        if not widget or not widget.style then return end

        local style = widget.style
        local r, g, b = color[2], color[3], color[4]

        -- Apply RGB tint to common crosshair parts while preserving their current Alpha.
        -- This ensures we support Dot (Force Swords), Projectiles, and standard crosses,
        -- without breaking vanilla fade/spread animations.
        for i = 1, TINT_STYLE_COUNT do
            local pass_style = style[TINT_STYLE_IDS[i]]
            local pc         = pass_style and pass_style.color
            if pc then
                pc[2], pc[3], pc[4] = r, g, b
            end
        end

        widget.dirty = true
    end)
end

return Crosshair
