-- File: RingHud/scripts/mods/RingHud/features/charge_feature.lua
-- Charge-bar renderer (update + layout). Loaded by RingHud_definitions_player.lua and
-- HudElementRingHud_player.lua on every player HUD build.
--  • State (hud_state.charge_* fields):         features/charge_state.lua
--  • Widget factory (pass definitions):         features/charge_widgets.lua
--  • Shared segment count, arcs and style ids:  features/charge_constants.lua
local mod = get_mod("RingHud")
if not mod then return {} end

local Notch         = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/notch_split")
local U             = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local CC            = mod:io_dofile("RingHud/scripts/mods/RingHud/features/charge_constants")
local ChargeWidgets = mod:io_dofile("RingHud/scripts/mods/RingHud/features/charge_widgets")

if not CC then return {} end

local ChargeFeature                = {}

local CHARGE_MAX_STACK_SOUND_EVENT = "wwise/events/player/play_device_auspex_scanner_minigame_progress_last"

local SETTINGS                     = mod._settings
local EPS                          = mod.NOTCH_EPSILON or 1e-4
local MAX_CHARGE_SEGMENTS          = CC.MAX_CHARGE_SEGMENTS

local COL_DEFAULT                  = mod.PALETTE_RGBA1.GENERIC_WHITE
local COL_DAMAGE                   = mod.PALETTE_RGBA1.default_damage_color_rgba

local CHARGE_SEGMENT_GAP           = CC.SEGMENT_GAP
local CHARGE_ARC_MIN               = CC.ARC_MIN
local CHARGE_ARC_MAX               = CC.ARC_MAX
local SEG1_TOP, SEG1_BOTTOM        = CC.SEG1_TOP, CC.SEG1_BOTTOM
local SEG2_TOP, SEG2_BOTTOM        = CC.SEG2_TOP, CC.SEG2_BOTTOM

local _seg_style_keys              = CC.seg_style_keys
local _edge_style_keys             = CC.edge_style_keys

local _cached_arcs                 = {}

local function _fast_hide_all(widget, style)
    -- Already fully hidden on an earlier frame: nothing to do (see U.latch_widget_hidden).
    if U.widget_latched_hidden(widget) then return end

    local changed = false
    -- Standard bars
    if style.charge_bar_1 and style.charge_bar_1.visible then
        style.charge_bar_1.visible = false; changed = true
    end
    if style.charge_bar_2 and style.charge_bar_2.visible then
        style.charge_bar_2.visible = false; changed = true
    end
    if style.charge_bar_1_edge and style.charge_bar_1_edge.visible then
        style.charge_bar_1_edge.visible = false; changed = true
    end
    if style.charge_bar_2_edge and style.charge_bar_2_edge.visible then
        style.charge_bar_2_edge.visible = false; changed = true
    end

    -- Segmented bars
    for i = 1, MAX_CHARGE_SEGMENTS do
        local s = style[_seg_style_keys[i]]
        local e = style[_edge_style_keys[i]]
        if s and s.visible then
            s.visible = false; changed = true
        end
        if e and e.visible then
            e.visible = false; changed = true
        end
    end

    if changed then widget.dirty = true end
    U.latch_widget_hidden(widget)
end

local function _hide_all_segmented_passes(style)
    local changed = false
    for i = 1, MAX_CHARGE_SEGMENTS do
        local s = style[_seg_style_keys[i]]
        local e = style[_edge_style_keys[i]]
        if s and s.visible then
            s.visible = false; changed = true
        end
        if e and e.visible then
            e.visible = false; changed = true
        end
    end
    return changed
end

local function _hide_standard_passes(style)
    local changed = false
    if style.charge_bar_1 and style.charge_bar_1.visible then
        style.charge_bar_1.visible = false; changed = true
    end
    if style.charge_bar_2 and style.charge_bar_2.visible then
        style.charge_bar_2.visible = false; changed = true
    end
    if style.charge_bar_1_edge and style.charge_bar_1_edge.visible then
        style.charge_bar_1_edge.visible = false; changed = true
    end
    if style.charge_bar_2_edge and style.charge_bar_2_edge.visible then
        style.charge_bar_2_edge.visible = false; changed = true
    end
    return changed
end

local function _write_segment(style, style_edge, seg_top, seg_bottom, f, visible_gate, outline_rgba, show_empty)
    local changed = false
    local mv_base = style and style.material_values or nil
    local mv_edge = style_edge and style_edge.material_values or nil

    if not (style and mv_base) then return false end

    -- Outline colour on both passes (when present)
    changed = U.mv_set_outline(mv_base, outline_rgba, changed)
    if mv_edge then
        changed = U.mv_set_outline(mv_edge, outline_rgba, changed)
    end

    f = math.clamp(f or 0, 0, 1)

    local show_base, show_edge = false, false

    if f <= EPS then
        if show_empty then
            if mv_base.amount ~= 0 then
                mv_base.amount = 0
                changed = true
            end
            changed = U.mv_set_arc(mv_base, seg_top, seg_bottom, changed)
            show_base = true

            if style_edge and mv_edge then
                changed = U.set_style_visible(style_edge, false, changed)
            end
        else
            changed = U.set_style_visible(style, false, changed)
            if style_edge then
                changed = U.set_style_visible(style_edge, false, changed)
            end

            if mv_base then
                if mv_base.amount ~= 0 then
                    mv_base.amount = 0; changed = true
                end
                changed = U.mv_set_arc(mv_base, seg_bottom, seg_bottom, changed)
            end
            if mv_edge then
                if mv_edge.amount ~= 0 then
                    mv_edge.amount = 0; changed = true
                end
                changed = U.mv_set_arc(mv_edge, seg_top, seg_top, changed)
            end

            return changed
        end
    elseif f >= 1 - EPS then
        changed = U.mv_set_arc(mv_base, seg_top, seg_bottom, changed)
        if mv_base.amount ~= 1 then
            mv_base.amount = 1
            changed = true
        end
        show_base = true

        if style_edge and mv_edge then
            changed = U.set_style_visible(style_edge, false, changed)
            if mv_edge.amount ~= 0 then
                mv_edge.amount = 0
                changed = true
            end
        end
    else
        local r = Notch.notch_split(seg_top, seg_bottom, f)

        changed = U.mv_set_arc(mv_base, r.base.top, r.base.bottom, changed)
        if mv_base.amount ~= 1 then
            mv_base.amount = 1
            changed = true
        end
        show_base = r.base.show

        if style_edge and mv_edge then
            changed = U.mv_set_arc(mv_edge, r.edge.top, r.edge.bottom, changed)
            if mv_edge.amount ~= 0 then
                mv_edge.amount = 0
                changed = true
            end
            show_edge = r.edge.show
        end
    end

    local want_base = visible_gate and show_base
    changed = U.set_style_visible(style, want_base, changed)

    if style_edge and mv_edge then
        local want_edge = visible_gate and show_edge
        changed = U.set_style_visible(style_edge, want_edge, changed)
    end

    return changed
end

-- Sub-update: segmented weapon charges
local function _update_segmented(widget, style, hud_state, outline_clr, is_hide_full_mode, visible_gate)
    local changed = _hide_standard_passes(style)

    local cur = hud_state.charge_current_charges or 0
    local max = hud_state.charge_max_charges or 0
    local num_seg = math.min(MAX_CHARGE_SEGMENTS, math.max(0, max))

    if num_seg > 0 then
        local arcs = U.get_segment_arcs(_cached_arcs, num_seg, CHARGE_ARC_MIN, CHARGE_ARC_MAX, CHARGE_SEGMENT_GAP)

        for i = 1, MAX_CHARGE_SEGMENTS do
            local seg_style = style[_seg_style_keys[i]]
            local edge_style = style[_edge_style_keys[i]]
            if seg_style and seg_style.material_values then
                local seg_top, seg_bottom = CHARGE_ARC_MIN, CHARGE_ARC_MIN
                if i <= num_seg and arcs and arcs[i] then
                    seg_top, seg_bottom = arcs[i][1], arcs[i][2]
                end

                local f = math.clamp(cur - (i - 1), 0, 1)
                local show_empty = false
                local seg_outline = outline_clr

                if is_hide_full_mode and cur == 0 and i == 1 then
                    show_empty = true
                    seg_outline = COL_DAMAGE
                end

                changed = _write_segment(
                    seg_style,
                    edge_style,
                    seg_top,
                    seg_bottom,
                    f,
                    visible_gate,
                    seg_outline,
                    show_empty
                ) or changed
            end
        end
    else
        changed = _hide_all_segmented_passes(style) or changed
    end

    if changed then widget.dirty = true end
end

-- Sub-update: Thrust
local function _update_thrust(widget, style, hud_state, outline_clr, visible_gate)
    local changed = _hide_standard_passes(style)

    local stacks = hud_state.charge_thrust_stacks or 0
    local prog = hud_state.charge_thrust_progress or 0
    local max_stacks = hud_state.charge_thrust_max_stacks or 3
    local num_seg = math.min(MAX_CHARGE_SEGMENTS, math.max(1, max_stacks))
    local arcs = U.get_segment_arcs(_cached_arcs, num_seg, CHARGE_ARC_MIN, CHARGE_ARC_MAX, CHARGE_SEGMENT_GAP)
    local total_fill = math.clamp(stacks + prog, 0, num_seg)

    for i = 1, MAX_CHARGE_SEGMENTS do
        local seg_style = style[_seg_style_keys[i]]
        local edge_style = style[_edge_style_keys[i]]
        if seg_style and seg_style.material_values then
            if i <= num_seg and arcs and arcs[i] then
                local seg_top, seg_bottom = arcs[i][1], arcs[i][2]
                local f = math.clamp(total_fill - (i - 1), 0, 1)

                changed = _write_segment(
                    seg_style,
                    edge_style,
                    seg_top,
                    seg_bottom,
                    f,
                    visible_gate,
                    outline_clr,
                    false
                ) or changed
            else
                changed = _write_segment(
                    seg_style,
                    edge_style,
                    CHARGE_ARC_MIN,
                    CHARGE_ARC_MIN,
                    0,
                    false,
                    outline_clr,
                    false
                ) or changed
            end
        end
    end

    if changed then widget.dirty = true end
end

-- Sub-update: Standard (2-segment)
local function _update_standard(widget, style, hud_state, outline_clr, hotkey_override, visible_gate)
    local changed = _hide_all_segmented_passes(style)

    local split_thresh = 0.5
    local fraction = hud_state.charge_fraction or 0
    local current_fill = (hotkey_override and fraction == 0) and 0 or fraction
    local f1 = math.clamp(current_fill / split_thresh, 0, 1)
    local f2 = math.clamp((current_fill - split_thresh) / (1 - split_thresh), 0, 1)

    changed = _write_segment(
        style.charge_bar_1,
        style.charge_bar_1_edge,
        SEG1_TOP, SEG1_BOTTOM,
        f1,
        visible_gate,
        outline_clr,
        false
    ) or changed

    changed = _write_segment(
        style.charge_bar_2,
        style.charge_bar_2_edge,
        SEG2_TOP, SEG2_BOTTOM,
        f2,
        visible_gate,
        outline_clr,
        false
    ) or changed

    if changed then widget.dirty = true end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Layout Application
-- ─────────────────────────────────────────────────────────────────────────────
function ChargeFeature.apply_layout(widget, ctx)
    if not widget or not widget.style then return end

    local changed = false
    local style = widget.style
    local apply_shake_offset = U.apply_shake_to_style_offset

    -- Legacy 2-segment bar (still used for non-segmented charge systems)
    if style.charge_bar_1 and apply_shake_offset(
            style.charge_bar_1, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.user_bias_px) then
        changed = true
    end
    if style.charge_bar_1_edge and apply_shake_offset(
            style.charge_bar_1_edge, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.user_bias_px) then
        changed = true
    end
    if style.charge_bar_2 and apply_shake_offset(
            style.charge_bar_2, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.user_bias_px) then
        changed = true
    end
    if style.charge_bar_2_edge and apply_shake_offset(
            style.charge_bar_2_edge, 0, 0, 3, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.user_bias_px) then
        changed = true
    end

    -- Segmented weapon-charge/thrust passes
    for i = 1, MAX_CHARGE_SEGMENTS do
        local st  = style[_seg_style_keys[i]]
        local ste = style[_edge_style_keys[i]]

        if st and apply_shake_offset(
                st, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.user_bias_px) then
            changed = true
        end
        if ste and apply_shake_offset(
                ste, 0, 0, 3, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.user_bias_px) then
            changed = true
        end
    end

    if changed then widget.dirty = true end
end

function ChargeFeature.update(widget, hud_state, hotkey_override)
    if not widget or not widget.style then return end

    local charge_fraction    = hud_state.charge_fraction or 0
    local peril_fraction     = hud_state.peril_fraction or 0
    local charge_system_type = hud_state.charge_system_type

    -- Max Stacks Sound Logic
    local hud                = mod.hud_instance
    if hud and SETTINGS.charge_other_enabled and SETTINGS.timer_sound_enabled ~= "default" then
        local current_stacks = hud_state.charge_thrust_stacks or 0
        local last = hud._last_charge_thrust_stacks or 0
        if current_stacks >= 5 and last < 5 then
            if hud._play_sound then
                hud:_play_sound(CHARGE_MAX_STACK_SOUND_EVENT)
            end
        end
        hud._last_charge_thrust_stacks = current_stacks
    elseif hud then
        hud._last_charge_thrust_stacks = 0
    end

    -- State determination
    local dual_is_shivs    = hud_state.charge_is_dual_shivs == true
    local thrust_has       = hud_state.charge_has_thrust == true

    local show_perilous    = SETTINGS.charge_perilous_enabled
        and peril_fraction > 0.001
        and charge_system_type ~= "kill_count"

    local show_kill        = SETTINGS.charge_kills_enabled
        and charge_system_type == "kill_count"

    local other_segmented  = charge_system_type == "other_segmented"
    local is_other         = (charge_system_type == "block_passive"
        or charge_system_type == "action_module"
        or charge_system_type == "powermaul_cooldown"
        or other_segmented)

    local show_other       = SETTINGS.charge_other_enabled
        and is_other
        and peril_fraction <= 0.001

    local active_wants_bar = (charge_fraction > 0)
        and (show_perilous or (show_kill and not dual_is_shivs) or show_other)

    -- Fallback latch for dual shivs.
    if not active_wants_bar and not dual_is_shivs and not other_segmented then
        local latched_max = hud_state.latched_dual_shiv_max or 0
        if latched_max > 0 then
            dual_is_shivs = true
            hud_state.charge_max_charges = latched_max
            hud_state.charge_current_charges = hud_state.latched_dual_shiv_current or 0
        end
    end

    local segmented_mode_enabled = ((SETTINGS.charge_kills_enabled and dual_is_shivs)
            or (SETTINGS.charge_other_enabled and other_segmented))
        and (hud_state.charge_max_charges or 0) > 0

    local thrust_mode_enabled    = SETTINGS.charge_other_enabled
        and (charge_system_type == "action_module" or other_segmented)
        and thrust_has
        and (hud_state.charge_thrust_max_stacks or 0) > 0

    local g_setting              = SETTINGS.grenade_bar_dropdown
    local is_hide_full_mode      = (g_setting == "grenade_hide_full_compact" or g_setting == "grenade_hide_full")

    -- Calculate Visibility
    local displayable            = false

    if active_wants_bar then
        displayable = true
    elseif thrust_mode_enabled then
        displayable = (hud_state.charge_thrust_stacks > 0)
            or (hud_state.charge_thrust_progress > 0)
            or (charge_fraction > 0)
    elseif segmented_mode_enabled then
        local cur = hud_state.charge_current_charges or 0
        local max = hud_state.charge_max_charges or 0

        if other_segmented then
            displayable = cur > 0
        elseif is_hide_full_mode then
            displayable = cur ~= max
        else
            displayable = cur > 0
        end
    elseif charge_system_type == "powermaul_cooldown" and show_other then
        displayable = true
        if is_hide_full_mode and charge_fraction >= 0.99 then
            displayable = false
        end
    else
        displayable = (charge_fraction > 0)
            and (show_perilous or show_kill or show_other)
    end

    local visible_gate = hotkey_override or displayable

    if not visible_gate then
        _fast_hide_all(widget, widget.style)
        return
    end

    U.unlatch_widget(widget)

    -- Determine Color
    local outline_clr = COL_DEFAULT
    if peril_fraction > 0.001 then
        outline_clr = mod.current_peril_color_rgba or COL_DEFAULT
    end

    -- Render: the power sword's active special windup deliberately overrides its six reserve-charge segments.
    if thrust_mode_enabled then
        _update_thrust(widget, widget.style, hud_state, outline_clr, visible_gate)
    elseif segmented_mode_enabled then
        _update_segmented(
            widget,
            widget.style,
            hud_state,
            outline_clr,
            dual_is_shivs and is_hide_full_mode,
            visible_gate
        )
    else
        _update_standard(widget, widget.style, hud_state, outline_clr, hotkey_override, visible_gate)
    end
end

ChargeFeature.add_widgets = ChargeWidgets and ChargeWidgets.add_widgets

return ChargeFeature
