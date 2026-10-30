-- File: RingHud/scripts/mods/RingHud/features/stamina_feature.lua
local mod = get_mod("RingHud")
if not mod then return {} end

local UIWidget       = require("scripts/managers/ui/ui_widget")
local Notch          = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/notch_split")
local U              = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

local StaminaFeature = {}

local SETTINGS           = mod._settings
local STAMINA_ARC_BOTTOM = 0.51
local STAMINA_ARC_TOP    = 0.995

-- ─────────────────────────────────────────────────────────────────────────────
-- Layout Application
-- ─────────────────────────────────────────────────────────────────────────────
function StaminaFeature.apply_layout(widget, ctx)
    if not widget or not widget.style then return end

    local changed = false
    local style = widget.style
    local apply_shake_offset = U.apply_shake_to_style_offset

    if style.stamina_bar and apply_shake_offset(
            style.stamina_bar, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.n_user_bias_px, ctx.n_user_bias_px) then
        changed = true
    end
    if style.stamina_edge and apply_shake_offset(
            style.stamina_edge, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.n_user_bias_px, ctx.n_user_bias_px) then
        changed = true
    end

    if changed then widget.dirty = true end
end

-- Draw/update the stamina arc + edge using the shared notch helper.
function StaminaFeature.update(hud_element, widget, hud_state, hotkey_override)
    if not widget or not widget.style then return end

    local style      = widget.style
    local base_style = style.stamina_bar
    local edge_style = style.stamina_edge

    if not (base_style and base_style.material_values and edge_style and edge_style.material_values) then
        return
    end

    local fraction  = (hud_state and hud_state.stamina_fraction) or 0
    local changed   = false

    local threshold = SETTINGS.stamina_viz_threshold
    local visible   = false

    if hotkey_override then
        visible = true
    elseif (hud_state and hud_state.is_veteran_deadshot_adsing) then
        visible = true
    elseif threshold == 0 then
        visible = true
    elseif hud_element and hud_element._stamina_bar_latched_on then
        visible = (fraction < 1.0)
    elseif fraction < 1.0 and fraction <= threshold then
        visible = true
    end

    if not visible then
        if U.widget_latched_hidden(widget) then return end

        if base_style.visible then
            base_style.visible = false
            changed = true
        end
        if edge_style.visible then
            edge_style.visible = false
            changed = true
        end

        if changed then widget.dirty = true end
        U.latch_widget_hidden(widget)
        return
    end

    U.unlatch_widget(widget)

    local display_fraction                    = math.clamp(fraction, 0, 1)
    local base_mv                             = base_style.material_values
    local edge_mv                             = edge_style.material_values

    -- Split parent arc into base(1) + edge(0) with fixed internal gap
    local r                                   = Notch.notch_split(STAMINA_ARC_TOP, STAMINA_ARC_BOTTOM, display_fraction)

    -- Base slice (filled)
    if base_mv.amount ~= 1 then
        base_mv.amount = 1; changed = true
    end
    changed = U.mv_set_arc(base_mv, r.base.top, r.base.bottom, changed)
    changed = U.set_style_visible(base_style, r.base.show, changed)

    -- Edge slice (unfilled)
    if edge_mv.amount ~= 0 then
        edge_mv.amount = 0; changed = true
    end
    changed = U.mv_set_arc(edge_mv, r.edge.top, r.edge.bottom, changed)
    changed = U.set_style_visible(edge_style, r.edge.show, changed)

    if changed then widget.dirty = true end
end

-- =========================
-- Widget factory
-- =========================
function StaminaFeature.add_widgets(dst, styles, metrics, colors)
    local size = (metrics and metrics.size)
    local ARGB = (colors and colors.ARGB) or (mod.PALETTE_ARGB255 or {})
    setmetatable(ARGB, { __index = function() return { 255, 255, 255, 255 } end })

    dst.stamina_bar = UIWidget.create_definition({
        {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = "stamina_bar",
            style     = {
                uvs                  = { { 1, 0 }, { 0, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 1 },
                size                 = size,
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount = 1,
                    radius = 50,
                    glow_on_off = 0,
                    lightning_opacity = 0,
                    arc_top_bottom = { STAMINA_ARC_TOP, STAMINA_ARC_BOTTOM },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color = { 1, 1, 1, 1 },
                    -- SizeThicknessOutline = { 0.6, 0.03, 0.011 },
                    SizeThicknessOutline = { 0.45, 0.03, 0.02 },
                },
            },
        },
        {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = "stamina_edge",
            style     = {
                uvs                  = { { 1, 0 }, { 0, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 2 },
                size                 = size,
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount = 0,
                    radius = 50,
                    glow_on_off = 0,
                    lightning_opacity = 0,
                    arc_top_bottom = { STAMINA_ARC_TOP, STAMINA_ARC_BOTTOM },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color = { 1, 1, 1, 1 },
                    -- SizeThicknessOutline = { 0.6, 0.03, 0.011 },
                    SizeThicknessOutline = { 0.45, 0.03, 0.02 },
                },
            },
        },
    }, "stamina_bar")
end

return StaminaFeature
