-- File: RingHud/scripts/mods/RingHud/features/talent_constants.lua
-- Talent-bar layout shared by talent_state.lua, talent_widgets.lua and talent_feature.lua:
-- segment counts, the arc envelope and the widget style ids. One source, so the three files can't drift.

local TC = {
    PSYKER_TALENT_SEGMENTS  = 3,
    ADAMANT_TALENT_SEGMENTS = 2,  -- segment 1 = ranged, segment 2 = melee
    ADAMANT_MAX_STACKS      = 20, -- Terminus Warrant stacks per segment
    CRYPTIC_MAX_SEGMENTS    = 7,

    TALENT_ARC_MIN          = 0.49,
    TALENT_ARC_MAX          = 0.98,

    psyker_style_keys       = {},
    adamant_style_keys_base = {},
    adamant_style_keys_edge = {},
    cryptic_style_keys_base = {},
    cryptic_style_keys_edge = {},
}

for i = 1, TC.PSYKER_TALENT_SEGMENTS do
    TC.psyker_style_keys[i] = "talent_seg_" .. i
end

for i = 1, TC.ADAMANT_TALENT_SEGMENTS do
    TC.adamant_style_keys_base[i] = "talent_adamant_seg_" .. i
    TC.adamant_style_keys_edge[i] = "talent_adamant_seg_" .. i .. "_edge"
end

for i = 1, TC.CRYPTIC_MAX_SEGMENTS do
    TC.cryptic_style_keys_base[i] = "talent_cryptic_seg_" .. i
    TC.cryptic_style_keys_edge[i] = "talent_cryptic_seg_" .. i .. "_edge"
end

return TC
