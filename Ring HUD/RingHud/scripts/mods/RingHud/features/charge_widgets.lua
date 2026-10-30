-- File: RingHud/scripts/mods/RingHud/features/charge_widgets.lua
-- Charge-bar widget factory (pass definitions). Exposed as ChargeFeature.add_widgets, which
-- RingHud_definitions_player.lua calls on every player HUD build.
local mod = get_mod("RingHud"); if not mod then return {} end

local UIWidget      = require("scripts/managers/ui/ui_widget")
local CC            = mod:io_dofile("RingHud/scripts/mods/RingHud/features/charge_constants")

local ChargeWidgets = {}

if not CC then
    return ChargeWidgets
end

function ChargeWidgets.add_widgets(dst, styles, metrics, colors)
    if not dst then return end

    local size = (metrics and metrics.size) or { 240, 240 }
    local ARGB = (colors and colors.ARGB) or (mod.PALETTE_ARGB255 or {})
    setmetatable(ARGB, { __index = function() return { 255, 255, 255, 255 } end })

    local passes = {}

    local function _add_pass(style_id, z, arc_top, arc_bottom)
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = style_id,
            style     = {
                uvs                  = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, z },
                size                 = size,
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { arc_top, arc_bottom },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = { 1, 1, 1, 1 },
                    SizeThicknessOutline = { 0.45, 0.03, 0.02 },
                },
            },
        }
    end

    -- Standard two-segment bar (lower, then upper), each with a notch edge drawn above it
    _add_pass("charge_bar_1", 1, CC.SEG1_TOP, CC.SEG1_BOTTOM)
    _add_pass("charge_bar_1_edge", 2, CC.SEG1_TOP, CC.SEG1_BOTTOM)
    _add_pass("charge_bar_2", 2, CC.SEG2_TOP, CC.SEG2_BOTTOM)
    _add_pass("charge_bar_2_edge", 3, CC.SEG2_TOP, CC.SEG2_BOTTOM)

    -- Segmented passes (used by dual shivs, other_segmented weapons AND thrust)
    for i = 1, CC.MAX_CHARGE_SEGMENTS do
        _add_pass(CC.seg_style_keys[i], 2, CC.ARC_MAX, CC.ARC_MIN)
        _add_pass(CC.edge_style_keys[i], 3, CC.ARC_MAX, CC.ARC_MIN)
    end

    dst.charge_bar = UIWidget.create_definition(passes, "charge_bar")
end

return ChargeWidgets
