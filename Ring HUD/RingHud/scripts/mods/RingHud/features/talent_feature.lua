-- File: RingHud/scripts/mods/RingHud/features/talent_feature.lua
-- Talent-bar renderer (update + layout). Loaded by RingHud_definitions_player.lua and
-- HudElementRingHud_player.lua on every player HUD build.
--  • State (hud_state.talent_data + Broker hook): features/talent_state.lua
--  • Widget factory (pass definitions):           features/talent_widgets.lua
--  • Shared segment counts, arcs and style ids:    features/talent_constants.lua
local mod = get_mod("RingHud"); if not mod then return {} end

local U                        = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local Notch                    = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/notch_split")
local TC                       = mod:io_dofile("RingHud/scripts/mods/RingHud/features/talent_constants")
local TalentWidgets            = mod:io_dofile("RingHud/scripts/mods/RingHud/features/talent_widgets")

local TalentFeature            = {}

local SETTINGS                 = mod._settings
local EPS                      = mod.NOTCH_EPSILON or 1e-4

local PSYKER_TALENT_SEGMENTS   = TC.PSYKER_TALENT_SEGMENTS
local ADAMANT_TALENT_SEGMENTS  = TC.ADAMANT_TALENT_SEGMENTS
local ADAMANT_MAX_STACKS       = TC.ADAMANT_MAX_STACKS
local CRYPTIC_MAX_SEGMENTS     = TC.CRYPTIC_MAX_SEGMENTS
local TALENT_ARC_MIN           = TC.TALENT_ARC_MIN
local TALENT_ARC_MAX           = TC.TALENT_ARC_MAX

local SEGMENT_GAP              = 0.03

local _psyker_style_keys       = TC.psyker_style_keys
local _adamant_style_keys_base = TC.adamant_style_keys_base
local _adamant_style_keys_edge = TC.adamant_style_keys_edge
local _cryptic_style_keys_base = TC.cryptic_style_keys_base
local _cryptic_style_keys_edge = TC.cryptic_style_keys_edge

-- Segment arcs come from the shared U.get_segment_arcs (count-keyed cache).
local _arc_cache               = {}

local PSYKER_ARCS              = U.get_segment_arcs(_arc_cache, PSYKER_TALENT_SEGMENTS, TALENT_ARC_MIN, TALENT_ARC_MAX,
    SEGMENT_GAP)
local ADAMANT_ARCS             = U.get_segment_arcs(_arc_cache, ADAMANT_TALENT_SEGMENTS, TALENT_ARC_MIN, TALENT_ARC_MAX,
    SEGMENT_GAP)

-- Cryptic's segment count can change mid-game, so it is looked up from the same cache each frame.
local function _get_cryptic_arcs(num_segments)
    return U.get_segment_arcs(_arc_cache, num_segments, TALENT_ARC_MIN, TALENT_ARC_MAX, SEGMENT_GAP)
end

-- Pre-calculate Opacity Tables
local OPACITY_DIM  = { 0.7, 0.5 }
local OPACITY_FULL = { 1.3, 1.3 }

local function _hide_psyker_segments(style)
    local changed = false
    for i = 1, PSYKER_TALENT_SEGMENTS do
        local seg = style[_psyker_style_keys[i]]
        if seg and seg.visible then
            seg.visible = false; changed = true
        end
    end
    return changed
end

local function _hide_adamant_segments(style)
    local changed = false
    for i = 1, ADAMANT_TALENT_SEGMENTS do
        local base = style[_adamant_style_keys_base[i]]
        local edge = style[_adamant_style_keys_edge[i]]
        if base and base.visible then
            base.visible = false; changed = true
        end
        if edge and edge.visible then
            edge.visible = false; changed = true
        end
    end
    return changed
end

local function _hide_cryptic_segments(style)
    local changed = false
    for i = 1, CRYPTIC_MAX_SEGMENTS do
        local base = style[_cryptic_style_keys_base[i]]
        local edge = style[_cryptic_style_keys_edge[i]]
        if base and base.visible then
            base.visible = false; changed = true
        end
        if edge and edge.visible then
            edge.visible = false; changed = true
        end
    end
    return changed
end

local function _hide_standard_passes(style)
    local changed = false
    if style.talent_bar and style.talent_bar.visible then
        style.talent_bar.visible = false; changed = true
    end
    if style.talent_bar_edge and style.talent_bar_edge.visible then
        style.talent_bar_edge.visible = false; changed = true
    end
    return changed
end

local function _fast_hide_all(widget, style)
    -- Already fully hidden on an earlier frame: nothing to do (see U.latch_widget_hidden).
    -- The talent bar is hidden most of the time, so this skips both the
    -- hide loops below and the per-pass draw checks.
    if U.widget_latched_hidden(widget) then return end

    local changed = _hide_standard_passes(style)
    changed = _hide_psyker_segments(style) or changed
    changed = _hide_adamant_segments(style) or changed
    changed = _hide_cryptic_segments(style) or changed

    if changed then widget.dirty = true end
    U.latch_widget_hidden(widget)
end

local function _write_simple_segment(seg_style, seg_top, seg_bottom, amount, visible, changed)
    if not seg_style or not seg_style.material_values then
        return changed
    end

    local mv = seg_style.material_values
    amount   = math.clamp(amount or 0, 0, 1)

    if mv.amount ~= amount then
        mv.amount = amount
        changed = true
    end

    changed = U.mv_set_arc(mv, seg_top, seg_bottom, changed)
    changed = U.set_style_visible(seg_style, visible == true, changed)

    return changed
end

local function _restore_outline_default(style, changed)
    if not (style and style.material_values) then
        return changed
    end
    local def = style.__ringhud_outline_default
    if def then
        changed = U.mv_set_outline(style.material_values, def, changed)
    end
    return changed
end

local function _set_outline_override(style, rgba, changed)
    if rgba and style and style.material_values then
        changed = U.mv_set_outline(style.material_values, rgba, changed)
    end
    return changed
end

local function _write_notched_segment(base_style, edge_style, seg_top, seg_bottom, fraction, show, partial_outline_rgba,
                                      changed)
    if not base_style or not edge_style then return changed end
    if not base_style.material_values or not edge_style.material_values then return changed end

    if show ~= true then
        changed = U.set_style_visible(base_style, false, changed)
        changed = U.set_style_visible(edge_style, false, changed)
        return changed
    end

    fraction = math.clamp(tonumber(fraction) or 0, 0, 1)

    if fraction <= EPS then
        changed = U.set_style_visible(base_style, false, changed)
        changed = U.set_style_visible(edge_style, false, changed)
        return changed
    end

    -- Full segment (no notch) -> restore default outline colour
    if fraction >= 1 - EPS then
        changed = _restore_outline_default(base_style, changed)
        changed = _restore_outline_default(edge_style, changed)

        local mv_base = base_style.material_values
        if mv_base.amount ~= 1 then
            mv_base.amount = 1; changed = true
        end
        changed = U.mv_set_arc(mv_base, seg_top, seg_bottom, changed)
        changed = U.set_style_visible(base_style, true, changed)

        local mv_edge = edge_style.material_values
        if mv_edge.amount ~= 0 then
            mv_edge.amount = 0; changed = true
        end
        changed = U.set_style_visible(edge_style, false, changed)

        return changed
    end

    -- Partial -> outline override colour on BOTH passes
    changed = _set_outline_override(base_style, partial_outline_rgba, changed)
    changed = _set_outline_override(edge_style, partial_outline_rgba, changed)

    -- Partial: split into filled base + outline-only leading edge sliver
    local r = Notch.notch_split(seg_top, seg_bottom, fraction)

    local mv_base = base_style.material_values
    if mv_base.amount ~= 1 then
        mv_base.amount = 1; changed = true
    end
    changed = U.mv_set_arc(mv_base, r.base.top, r.base.bottom, changed)
    changed = U.set_style_visible(base_style, r.base.show, changed)

    local mv_edge = edge_style.material_values
    if mv_edge.amount ~= 0 then
        mv_edge.amount = 0; changed = true
    end
    changed = U.mv_set_arc(mv_edge, r.edge.top, r.edge.bottom, changed)
    changed = U.set_style_visible(edge_style, r.edge.show, changed)

    return changed
end

-- ============================================================
-- Cryptic Update Logic
-- ============================================================
local function _update_cryptic(widget, style, data, force_show, partial_outline_rgba, is_hide_full_mode)
    local changed = _hide_standard_passes(style)
    changed = _hide_psyker_segments(style) or changed
    changed = _hide_adamant_segments(style) or changed

    local max_charges = math.clamp(tonumber(data and data.segment_max) or 1, 1, CRYPTIC_MAX_SEGMENTS)
    local current_charges = math.clamp(tonumber(data and data.stacks) or 0, 0, max_charges)
    local cooldown_fraction = math.clamp(tonumber(data and data.cooldown_fraction) or 0, 0, 1)

    local arcs = _get_cryptic_arcs(max_charges)

    for i = 1, CRYPTIC_MAX_SEGMENTS do
        local base = style[_cryptic_style_keys_base[i]]
        local edge = style[_cryptic_style_keys_edge[i]]

        if base and edge and base.material_values and edge.material_values then
            if i <= max_charges and arcs and arcs[i] then
                local top, bottom = arcs[i][1], arcs[i][2]
                local frac = 0

                if i <= current_charges then
                    frac = 1
                elseif i == current_charges + 1 then
                    frac = cooldown_fraction
                end

                local show_empty = false
                local outline = nil

                if is_hide_full_mode and current_charges == 0 and i == 1 then
                    show_empty = true
                    outline = partial_outline_rgba
                end

                if frac <= EPS then
                    if force_show or show_empty then
                        local c = false
                        if outline then
                            c = _set_outline_override(base, outline, false)
                        else
                            c = _restore_outline_default(base, false)
                        end
                        local mv_base = base.material_values
                        if mv_base.amount ~= 0 then
                            mv_base.amount = 0; c = true
                        end
                        c = U.mv_set_arc(mv_base, top, bottom, c)
                        c = U.set_style_visible(base, true, c)
                        c = U.set_style_visible(edge, false, c)
                        changed = c or changed
                    else
                        local c = U.set_style_visible(base, false, false)
                        c = U.set_style_visible(edge, false, c)
                        changed = c or changed
                    end
                else
                    changed = _write_notched_segment(base, edge, top, bottom, frac, true, partial_outline_rgba, changed) or
                        changed
                end
            else
                local c = U.set_style_visible(base, false, false)
                c = U.set_style_visible(edge, false, c)
                changed = c or changed
            end
        end
    end

    if changed then widget.dirty = true end
end

-- ============================================================
-- Adamant Update Logic
-- ============================================================
local function _update_adamant(widget, style, data, force_show, partial_outline_rgba)
    local changed        = _hide_standard_passes(style)
    changed              = _hide_psyker_segments(style) or changed
    changed              = _hide_cryptic_segments(style) or changed

    local melee_stacks   = math.clamp(tonumber(data and data.adamant_tw_melee_stacks) or 0, 0, ADAMANT_MAX_STACKS)
    local ranged_stacks  = math.clamp(tonumber(data and data.adamant_tw_ranged_stacks) or 0, 0, ADAMANT_MAX_STACKS)

    local ranged_frac    = math.clamp(ranged_stacks / ADAMANT_MAX_STACKS, 0, 1)
    local melee_frac     = math.clamp(melee_stacks / ADAMANT_MAX_STACKS, 0, 1)

    -- Dynamic Opacity
    local ranged_opacity = (ranged_stacks >= 20) and OPACITY_FULL or OPACITY_DIM
    local melee_opacity  = (melee_stacks >= 20) and OPACITY_FULL or OPACITY_DIM

    local function set_opacity(pass_base, pass_edge, opacity)
        local c = false
        if pass_base and pass_base.material_values then
            local mv = pass_base.material_values
            if not mv.fill_outline_opacity or mv.fill_outline_opacity[1] ~= opacity[1] or mv.fill_outline_opacity[2] ~= opacity[2] then
                mv.fill_outline_opacity = opacity
                c = true
            end
        end
        if pass_edge and pass_edge.material_values then
            local mv = pass_edge.material_values
            if not mv.fill_outline_opacity or mv.fill_outline_opacity[1] ~= opacity[1] or mv.fill_outline_opacity[2] ~= opacity[2] then
                mv.fill_outline_opacity = opacity
                c = true
            end
        end
        return c
    end

    changed = set_opacity(style.talent_adamant_seg_1, style.talent_adamant_seg_1_edge, ranged_opacity) or changed
    changed = set_opacity(style.talent_adamant_seg_2, style.talent_adamant_seg_2_edge, melee_opacity) or changed

    -- Rendering logic wrapper to handle "force_show" preview state (empty outlines)
    local function render_segment(base, edge, top, bottom, frac, outline_rgba)
        if frac <= EPS then
            if force_show then
                local c = _restore_outline_default(base, false)
                local mv_base = base.material_values
                if mv_base.amount ~= 0 then
                    mv_base.amount = 0; c = true
                end
                c = U.mv_set_arc(mv_base, top, bottom, c)
                c = U.set_style_visible(base, true, c)
                c = U.set_style_visible(edge, false, c)
                return c
            else
                local c = U.set_style_visible(base, false, false)
                c = U.set_style_visible(edge, false, c)
                return c
            end
        else
            return _write_notched_segment(base, edge, top, bottom, frac, true, outline_rgba, false)
        end
    end

    -- Segment 1 (ranged)
    changed = render_segment(style.talent_adamant_seg_1, style.talent_adamant_seg_1_edge,
        ADAMANT_ARCS[1][1], ADAMANT_ARCS[1][2], ranged_frac, partial_outline_rgba) or changed

    -- Segment 2 (melee)
    changed = render_segment(style.talent_adamant_seg_2, style.talent_adamant_seg_2_edge,
        ADAMANT_ARCS[2][1], ADAMANT_ARCS[2][2], melee_frac, partial_outline_rgba) or changed

    if changed then widget.dirty = true end
end

-- ============================================================
-- Psyker Update Logic
-- ============================================================
local function _update_psyker(widget, style, data, force_show)
    local changed = _hide_standard_passes(style)
    changed = _hide_adamant_segments(style) or changed
    changed = _hide_cryptic_segments(style) or changed

    local stacks = math.clamp(tonumber(data and data.stacks) or 0, 0, PSYKER_TALENT_SEGMENTS)

    -- Force-show preview with 3 empty segments when no stacks are currently active
    if force_show and stacks == 0 then
        for i = 1, PSYKER_TALENT_SEGMENTS do
            local seg = style[_psyker_style_keys[i]]
            local arc = PSYKER_ARCS[i]
            if seg and arc then
                changed = _write_simple_segment(seg, arc[1], arc[2], 0, true, changed) or changed
            end
        end
    else
        -- Normal render: show exactly N segments (full)
        for i = 1, PSYKER_TALENT_SEGMENTS do
            local seg = style[_psyker_style_keys[i]]
            local arc = PSYKER_ARCS[i]
            if seg and arc then
                local show = (i <= stacks)
                changed = _write_simple_segment(seg, arc[1], arc[2], 1, show, changed) or changed
            end
        end
    end

    if changed then widget.dirty = true end
end

-- ============================================================
-- Standard Update Logic
-- ============================================================
local function _update_standard(widget, style, data, force_show)
    local changed = _hide_psyker_segments(style)
    changed = _hide_adamant_segments(style) or changed
    changed = _hide_cryptic_segments(style) or changed

    local base = style.talent_bar
    local edge = style.talent_bar_edge

    if not (base and edge) then
        if changed then widget.dirty = true end
        return
    end

    local fraction = tonumber(data and data.cooldown_fraction) or 0
    local display_fraction = math.clamp(fraction, 0, 1)
    local active = data and data.is_active or false
    local has_fraction = display_fraction > 0

    -- Force-show preview when not actively cooling down:
    -- render the full arc as an empty outline (no fill, no notch)
    if force_show and (not active) and (not has_fraction) then
        local mv_base = base.material_values
        if mv_base.amount ~= 0 then
            mv_base.amount = 0; changed = true
        end
        changed = U.mv_set_arc(mv_base, TALENT_ARC_MAX, TALENT_ARC_MIN, changed)
        changed = U.set_style_visible(base, true, changed)
        changed = U.set_style_visible(edge, false, changed)

        if changed then widget.dirty = true end
        return
    end

    -- EMPTY → outline only (full span), no notch
    if display_fraction <= EPS then
        local mv_base = base.material_values
        if mv_base.amount ~= 0 then
            mv_base.amount = 0; changed = true
        end
        changed = U.mv_set_arc(mv_base, TALENT_ARC_MAX, TALENT_ARC_MIN, changed)
        changed = U.set_style_visible(base, true, changed)

        local mv_edge = edge.material_values
        if mv_edge.amount ~= 0 then
            mv_edge.amount = 0; changed = true
        end
        changed = U.set_style_visible(edge, false, changed)

        if changed then widget.dirty = true end
        return
    end

    -- FULL → filled base over full span, no notch
    if display_fraction >= 1 - EPS then
        local mv_base = base.material_values
        if mv_base.amount ~= 1 then
            mv_base.amount = 1; changed = true
        end
        changed = U.mv_set_arc(mv_base, TALENT_ARC_MAX, TALENT_ARC_MIN, changed)
        changed = U.set_style_visible(base, true, changed)

        local mv_edge = edge.material_values
        if mv_edge.amount ~= 0 then
            mv_edge.amount = 0; changed = true
        end
        changed = U.set_style_visible(edge, false, changed)

        if changed then widget.dirty = true end
        return
    end

    -- PARTIAL → split into filled base and unfilled edge sliver
    local r = Notch.notch_split(TALENT_ARC_MAX, TALENT_ARC_MIN, display_fraction)

    -- Base (Filled)
    local mv_base = base.material_values
    if mv_base.amount ~= 1 then
        mv_base.amount = 1; changed = true
    end
    changed = U.mv_set_arc(mv_base, r.base.top, r.base.bottom, changed)
    changed = U.set_style_visible(base, r.base.show, changed)

    -- Edge (Leading Notch)
    local mv_edge = edge.material_values
    if mv_edge.amount ~= 0 then
        mv_edge.amount = 0; changed = true
    end
    changed = U.mv_set_arc(mv_edge, r.edge.top, r.edge.bottom, changed)
    changed = U.set_style_visible(edge, r.edge.show, changed)

    if changed then widget.dirty = true end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Layout Application
-- ─────────────────────────────────────────────────────────────────────────────
function TalentFeature.apply_layout(widget, ctx)
    if not widget or not widget.style then return end

    local changed = false
    local style = widget.style
    local apply_shake_offset = U.apply_shake_to_style_offset

    if style.talent_bar and apply_shake_offset(
            style.talent_bar, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
        ) then
        changed = true
    end
    if style.talent_bar_edge and apply_shake_offset(
            style.talent_bar_edge, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
        ) then
        changed = true
    end

    for i = 1, PSYKER_TALENT_SEGMENTS do
        local st = style[_psyker_style_keys[i]]
        if st and apply_shake_offset(
                st, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
            ) then
            changed = true
        end
    end

    for i = 1, ADAMANT_TALENT_SEGMENTS do
        local st  = style[_adamant_style_keys_base[i]]
        local ste = style[_adamant_style_keys_edge[i]]

        if st and apply_shake_offset(
                st, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
            ) then
            changed = true
        end
        if ste and apply_shake_offset(
                ste, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
            ) then
            changed = true
        end
    end

    for i = 1, CRYPTIC_MAX_SEGMENTS do
        local st  = style[_cryptic_style_keys_base[i]]
        local ste = style[_cryptic_style_keys_edge[i]]

        if st and apply_shake_offset(
                st, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
            ) then
            changed = true
        end
        if ste and apply_shake_offset(
                ste, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px
            ) then
            changed = true
        end
    end

    if changed then widget.dirty = true end
end

function TalentFeature.update(widget, hud_state, hotkey_override)
    if not widget or not widget.style then return end

    local setting = SETTINGS.timer_buff_dropdown
    local enabled = (setting == "all")

    if not enabled then
        _fast_hide_all(widget, widget.style)
        return
    end

    local data                 = hud_state and hud_state.talent_data or nil
    local mode                 = (data and data.mode) or "cooldown"
    local force_show           = hotkey_override == true

    local RGBA1                = mod.PALETTE_RGBA1
    local partial_outline_rgba = RGBA1 and RGBA1.default_damage_color_rgba or nil

    local stacks               = data and data.stacks or 0
    local active               = data and data.is_active or false
    local available            = data and data.is_available or false
    local fraction             = tonumber(data and data.cooldown_fraction) or 0
    local melee_stacks         = math.clamp(tonumber(data and data.adamant_tw_melee_stacks) or 0, 0, ADAMANT_MAX_STACKS)
    local ranged_stacks        = math.clamp(tonumber(data and data.adamant_tw_ranged_stacks) or 0, 0, ADAMANT_MAX_STACKS)

    local visible              = false
    local is_hide_full_mode    = false

    if mode == "adamant_terminus_warrant" then
        visible = (melee_stacks > 0) or (ranged_stacks > 0) or force_show
    elseif mode == "psyker_empowered_grenades" then
        visible = (stacks > 0) or (force_show and available)
    elseif mode == "cryptic_ability_charges" then
        local g_setting = SETTINGS.grenade_bar_dropdown
        is_hide_full_mode = (g_setting == "grenade_hide_full_compact" or g_setting == "grenade_hide_full")

        if is_hide_full_mode then
            if stacks == (data.segment_max or 0) then
                visible = force_show
            else
                visible = true
            end
        else
            local has_fraction = fraction > 0
            visible = (stacks > 0) or has_fraction or force_show
        end
    else
        -- Standard Cooldown
        local has_fraction = fraction > 0
        visible = (active or has_fraction or (force_show and available))
    end

    if not visible then
        _fast_hide_all(widget, widget.style)
        return
    end

    U.unlatch_widget(widget)

    -- Render
    if mode == "adamant_terminus_warrant" then
        _update_adamant(widget, widget.style, data, force_show, partial_outline_rgba)
    elseif mode == "psyker_empowered_grenades" then
        _update_psyker(widget, widget.style, data, force_show)
    elseif mode == "cryptic_ability_charges" then
        _update_cryptic(widget, widget.style, data, force_show, partial_outline_rgba, is_hide_full_mode)
    else
        _update_standard(widget, widget.style, data, force_show)
    end
end

TalentFeature.add_widgets = TalentWidgets and TalentWidgets.add_widgets

return TalentFeature
