-- File: RingHud/scripts/mods/RingHud/features/talent_widgets.lua
-- Talent-bar widget factory (pass definitions). Exposed as TalentFeature.add_widgets, which
-- RingHud_definitions_player.lua calls on every player HUD build.
local mod = get_mod("RingHud"); if not mod then return {} end

local UIWidget                = require("scripts/managers/ui/ui_widget")
local TC                      = mod:io_dofile("RingHud/scripts/mods/RingHud/features/talent_constants")

local TalentWidgets           = {}

local PSYKER_TALENT_SEGMENTS  = TC.PSYKER_TALENT_SEGMENTS
local ADAMANT_TALENT_SEGMENTS = TC.ADAMANT_TALENT_SEGMENTS
local CRYPTIC_MAX_SEGMENTS    = TC.CRYPTIC_MAX_SEGMENTS
local TALENT_ARC_MIN          = TC.TALENT_ARC_MIN
local TALENT_ARC_MAX          = TC.TALENT_ARC_MAX

-- Builds the talent_bar widget definition into widget_defs.
function TalentWidgets.add_widgets(widget_defs, _, layout, palettes)
    if not widget_defs then return end

    local size                     = (layout and layout.size) or { 240, 240 }
    local inner                    = (layout and layout.inner_size_factor) or 0.8
    local parent_id                = (layout and layout.scenegraph_id) or "talent_bar"
    local ARGB                     = (palettes and palettes.ARGB) or (mod.PALETTE_ARGB255 or {})
    local RGBA1                    = (palettes and palettes.RGBA1) or (mod.PALETTE_RGBA1 or {})

    local inner_size               = { size[1] * inner, size[2] * inner }

    -- Outlines:
    --  • Default cooldown (Zealot + Broker countdown): same outline
    --  • Psyker segments: purple
    --  • Adamant Terminus Warrant: active (ranged) / inactive (melee)
    --  • Cryptic segments: cyan
    local zealot_outline           = table.clone(RGBA1.dodge_color_negative_rgba or { 1, 0, 0, 1 })
    local psyker_outline           = table.clone(RGBA1.GRIMOIRE_PURPLE or { 0.6, 0.2, 0.8, 1 })
    local adamant_inactive         = table.clone(RGBA1.NEEDLE_SPECIAL_INACTIVE or { 0.75, 0.75, 0.75, 1 })
    local adamant_active           = table.clone(RGBA1.NEEDLE_SPECIAL_ACTIVE or { 0.2, 1.0, 0.8, 1 })
    -- local cryptic_outline          = table.clone(RGBA1.GENERIC_CYAN or { 0.24, 0.86, 0.86, 1 })
    local cryptic_outline          = table.clone(RGBA1.NEEDLE_SPECIAL_ACTIVE or { 0.2, 1.0, 0.8, 1 })

    local passes                   = {
        -- Cooldown base
        {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = "talent_bar",
            style     = {
                uvs                  = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 1 },
                size                 = inner_size,
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount               = 1,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MAX, TALENT_ARC_MIN },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = zealot_outline,
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        },
        -- Cooldown notch edge
        {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = "talent_bar_edge",
            style     = {
                uvs                  = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 2 },
                size                 = inner_size,
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MAX, TALENT_ARC_MIN },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = table.clone(zealot_outline),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        },
    }

    -- Psyker segmented passes (3)
    for i = 1, PSYKER_TALENT_SEGMENTS do
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = TC.psyker_style_keys[i],
            style     = {
                uvs                  = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 1 },
                size                 = inner_size,
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MIN, TALENT_ARC_MIN },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = table.clone(psyker_outline),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        }
    end

    -- Adamant segmented passes (2 segments, each with a notch/edge split)
    -- NOTE: Seg 1 is RANGED (active), Seg 2 is MELEE (inactive)
    for i = 1, ADAMANT_TALENT_SEGMENTS do
        local outline = (i == 1) and adamant_active or adamant_inactive

        -- Base (filled)
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = TC.adamant_style_keys_base[i],
            style     = {
                uvs                       = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment      = "center",
                vertical_alignment        = "center",
                offset                    = { 0, 0, 1 },
                size                      = inner_size,
                color                     = ARGB.GENERIC_WHITE,
                visible                   = false,
                pivot                     = { 0, 0 },
                angle                     = 0,
                __ringhud_outline_default = table.clone(outline),
                material_values           = {
                    amount               = 1,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MIN, TALENT_ARC_MIN },
                    fill_outline_opacity = { 0.7, 0.5 },
                    outline_color        = table.clone(outline),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        }

        -- Edge (outline-only leading sliver)
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = TC.adamant_style_keys_edge[i],
            style     = {
                uvs                       = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment      = "center",
                vertical_alignment        = "center",
                offset                    = { 0, 0, 2 },
                size                      = inner_size,
                color                     = ARGB.GENERIC_WHITE,
                visible                   = false,
                pivot                     = { 0, 0 },
                angle                     = 0,
                __ringhud_outline_default = table.clone(outline),
                material_values           = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MIN, TALENT_ARC_MIN },
                    fill_outline_opacity = { 0.7, 0.5 },
                    outline_color        = table.clone(outline),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        }
    end

    -- Cryptic segmented passes
    for i = 1, CRYPTIC_MAX_SEGMENTS do
        -- Base (filled)
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = TC.cryptic_style_keys_base[i],
            style     = {
                uvs                       = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment      = "center",
                vertical_alignment        = "center",
                offset                    = { 0, 0, 1 },
                size                      = inner_size,
                color                     = ARGB.GENERIC_WHITE,
                visible                   = false,
                pivot                     = { 0, 0 },
                angle                     = 0,
                __ringhud_outline_default = table.clone(cryptic_outline),
                material_values           = {
                    amount               = 1,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MIN, TALENT_ARC_MIN },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = table.clone(cryptic_outline),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.036 },
                },
            },
        }

        -- Edge (outline-only leading sliver)
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = TC.cryptic_style_keys_edge[i],
            style     = {
                uvs                       = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment      = "center",
                vertical_alignment        = "center",
                offset                    = { 0, 0, 2 },
                size                      = inner_size,
                color                     = ARGB.GENERIC_WHITE,
                visible                   = false,
                pivot                     = { 0, 0 },
                angle                     = 0,
                __ringhud_outline_default = table.clone(cryptic_outline),
                material_values           = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { TALENT_ARC_MIN, TALENT_ARC_MIN },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = table.clone(cryptic_outline),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        }
    end

    widget_defs.talent_bar = UIWidget.create_definition(passes, parent_id)
end

return TalentWidgets
