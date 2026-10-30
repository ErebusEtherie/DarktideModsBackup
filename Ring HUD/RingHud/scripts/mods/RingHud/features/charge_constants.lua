-- File: RingHud/scripts/mods/RingHud/features/charge_constants.lua
-- Charge-bar layout shared by charge_feature.lua (renderer) and charge_widgets.lua (factory):
-- segment count, arc envelope, two-segment bounds and the segmented-pass style ids.
-- One source, so the factory and renderer can never disagree on a pass name or arc.
local mod = get_mod("RingHud"); if not mod then return {} end

local MAX_CHARGE_SEGMENTS = mod.MAX_CHARGE_SEGMENTS or 8
local ARC_MIN             = 0.01
local ARC_MAX             = 0.495
local SEGMENT_GAP         = 0.03
local HALF                = (ARC_MAX - ARC_MIN - SEGMENT_GAP) / 2

local CC                  = {
    MAX_CHARGE_SEGMENTS = MAX_CHARGE_SEGMENTS,

    ARC_MIN             = ARC_MIN,
    ARC_MAX             = ARC_MAX,
    SEGMENT_GAP         = SEGMENT_GAP,

    -- Standard (two-segment) bar: lower half, gap, upper half
    SEG1_BOTTOM         = ARC_MIN,
    SEG1_TOP            = ARC_MIN + HALF,
    SEG2_BOTTOM         = ARC_MIN + HALF + SEGMENT_GAP,
    SEG2_TOP            = ARC_MAX,

    seg_style_keys      = {},
    edge_style_keys     = {},
}

for i = 1, MAX_CHARGE_SEGMENTS do
    CC.seg_style_keys[i]  = "charge_seg_" .. i
    CC.edge_style_keys[i] = "charge_seg_edge_" .. i
end

return CC
