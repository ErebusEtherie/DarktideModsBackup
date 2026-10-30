-- File: RingHud/scripts/mods/RingHud/features/reload_feature.lua
-- Innermost ring shown while a ranged weapon reloads. A mirrored pass like stamina
-- and ammo, with the same default envelope (0.51..0.975, upper-left), so its sides
-- line up with theirs. The fill starts full and drains from both ends toward the
-- middle of the arc; a dim track keeps the whole envelope under it. Progress comes
-- from hud_state.reload_progress (core/RingHud_state_player.lua), nil when not
-- reloading. The show-all-HUD hotkey (and the editor preview) shows the full ring
-- when no reload is running.
local mod = get_mod("RingHud")
if not mod then return {} end

local UIWidget      = require("scripts/managers/ui/ui_widget")
local U             = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

mod.reload_feature = mod.reload_feature or {}

local SETTINGS      = mod._settings

-- Keep both reload passes aligned with the ammo ring when crosshair shake is active.
-- Applying the same user bias even when shake is disabled preserves the default
-- relative placement of the two rings. Reuse the shared draw-time layout context;
-- no extra HUD polling or per-frame tables are necessary.
function mod.reload_feature.apply_layout(widget, ctx)
    if not widget or not widget.style then return end

    local styles = widget.style
    local apply_offset = U.apply_shake_to_style_offset
    local bias = ctx.n_user_bias_px
    local changed = false

    if styles.reload_track and apply_offset(
        styles.reload_track, 0, 0, 0, ctx.apply_shake, ctx.dx, ctx.dy, bias, bias
    ) then
        changed = true
    end
    if styles.reload_bar and apply_offset(
        styles.reload_bar, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, bias, bias
    ) then
        changed = true
    end

    if changed then widget.dirty = true end
end

-- Two passes: a dim track over the whole envelope (its end caps stay put, so they line
-- up with neighbouring bars) and the draining fill on top. Both go through U.mv_set_arc,
-- which rotates the quad so the arc stays inside the material's proven window.
function mod.reload_feature.update(widget, hud_state, hotkey_override)
    local wstyle = widget and widget.style
    local style  = wstyle and wstyle.reload_bar
    if not style then return end
    local track = wstyle.reload_track

    local progress = hud_state and hud_state.reload_progress
    if SETTINGS.reload_ring_enabled ~= true then
        progress = nil
    elseif progress == nil and hotkey_override then
        progress = 0
    end

    local changed = false
    if progress then
        local lo, hi = U.arc_envelope("reload", 0.51, 0.975)
        local mid    = (lo + hi) * 0.5
        local half   = (hi - lo) * 0.5 * (1 - progress)
        changed      = U.mv_set_arc(style.material_values, mid + half, mid - half, changed)
        if track then
            -- the track keeps the whole envelope: its end caps never move, only the fill drains
            changed = U.mv_set_arc(track.material_values, hi, lo, changed)
        end
    end
    local visible = progress ~= nil and progress < 1
    changed = U.set_style_visible(style, visible, changed)
    if track then
        changed = U.set_style_visible(track, visible, changed)
    end

    if changed then widget.dirty = true end
end

local function arc_pass(style_id, size, ARGB, RGBA1, z)
    return {
        pass_type = "rotated_texture",
        value     = "content/ui/materials/effects/forcesword_bar",
        style_id  = style_id,
        style     = {
            uvs                  = { { 1, 0 }, { 0, 1 } }, -- mirrored like stamina / ammo: it shares their side
            horizontal_alignment = "center",
            vertical_alignment   = "center",
            offset               = { 0, 0, z or 1 },
            size                 = { size[1], size[2] },
            color                = ARGB.GENERIC_WHITE,
            visible              = false,
            pivot                = { 0, 0 },
            angle                = 0,
            material_values      = {
                amount               = 1,
                glow_on_off          = 0,
                lightning_opacity    = 0,
                arc_top_bottom       = { 0.5, -0.5 },
                fill_outline_opacity = { 1.3, 1.3 },
                outline_color        = table.clone(RGBA1.AMMO_BAR_COLOR_HIGH),
                SizeThicknessOutline = {
                    2 * (tonumber(SETTINGS.radius_reload) or 30) / (size[1] or 240),
                    tonumber(SETTINGS.ring_bar_thickness) or 0.018, 0.011
                },
            },
        },
    }
end

function mod.reload_feature.add_widgets(dst, styles, metrics, colors)
    local size                                       = (metrics and metrics.size) or { 240, 240 }
    local ARGB                                       = (colors and colors.ARGB) or (mod.PALETTE_ARGB255 or {})
    local RGBA1                                      = (colors and colors.RGBA1) or (mod.PALETTE_RGBA1 or {})

    -- track: the whole envelope, dim, under the draining fill (the ammo clip's unfilled track look)
    local track                                      = arc_pass("reload_track", size, ARGB, RGBA1, 0)
    track.style.material_values.fill_outline_opacity = { 0.7, 0.5 }
    track.style.material_values.outline_color        = { 0.3, 0.3, 0.3, 0.8 }

    dst.reload_bar                                   = UIWidget.create_definition({
        track,
        arc_pass("reload_bar", size, ARGB, RGBA1, 1),
    }, "reload_bar")
end

return mod.reload_feature
