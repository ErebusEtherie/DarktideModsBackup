-- File: RingHud/scripts/mods/RingHud/features/grenades_feature.lua
local mod = get_mod("RingHud"); if not mod then return {} end

-- Guard against double-loading (prevents rehook warnings if io_dofile is called twice)
if mod.grenades_feature then
    return mod.grenades_feature
end

mod.grenades_feature                  = {}
local GrenadesFeature                 = mod.grenades_feature

local Notch                           = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/notch_split")
local U                               = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

-- Broker Blinder/Blackout: client-observable close kills estimate the next charge.
-- The server-side proc-buff's template_data.tracked_kills is not replicated in
-- ordinary multiplayer missions. Never hook/mirror that server-only state.
-- Needle-pistol toxin deaths credited by on_minion_death may not produce an
-- observable local hit report, so the fill is explicitly an estimate.
local TalentSettings                  = require("scripts/settings/talent/talent_settings")
local DamageSettings                  = require("scripts/settings/damage/damage_settings")
local AttackSettings                  = require("scripts/settings/damage/attack_settings")
local broker_flash_settings           = TalentSettings.broker and TalentSettings.broker.blitz
    and TalentSettings.broker.blitz.flash_grenade
local BROKER_BLITZ_KILLS_REQUIRED     = broker_flash_settings and broker_flash_settings.num_kills or 0
local BROKER_CLOSE_RANGE_SQUARED      = DamageSettings.ranged_close_squared
local ATTACK_RESULT_DIED              = AttackSettings.attack_results.died

local REPLENISHMENT_BUFFS             = {
    veteran_grenade_replenishment      = true,
    adamant_grenade_replenishment      = true,
    adamant_whistle_replenishment      = true,
    ogryn_friend_grenade_replenishment = true,
    psyker_knife_replenishment         = true,
}

local FixedFrame                      = require("scripts/utilities/fixed_frame")

-- Cached finder for the replenishment buffs (see mod.make_buff_finder in systems/utils_buffs.lua).
local _find_replenishment_buffs       = mod.make_buff_finder(REPLENISHMENT_BUFFS, 0.1)

mod._broker_blitz_tracked_kills       = 0
mod._broker_blitz_prev_grenade_cur    = nil
mod._broker_blitz_tracking_unit       = nil
mod._broker_blitz_tracking_ability    = nil
mod._broker_blitz_is_tracking         = false
mod._broker_blitz_listener_registered = false

-- Only subscribe while Blinder is equipped and at least one charge is missing.
-- A mission-transition/mod-disable caller can explicitly turn this off.
function mod.set_broker_blitz_tracking_enabled(enabled)
    if enabled == mod._broker_blitz_listener_registered then return end

    local event_manager = Managers.event
    if not event_manager then return end

    if enabled then
        event_manager:register(mod, "event_on_player_hit", "broker_blitz_on_player_hit")
    else
        event_manager:unregister(mod, "event_on_player_hit")
    end
    mod._broker_blitz_listener_registered = enabled
end

function mod:broker_blitz_on_player_hit(attacking_unit, attack_result, _, _, hit_world_position)
    if not mod._broker_blitz_is_tracking
        or not mod:is_enabled()
        or attack_result ~= ATTACK_RESULT_DIED
        or attacking_unit ~= mod._broker_blitz_tracking_unit
        or not hit_world_position
    then
        return
    end

    -- Same close-kill distance criterion as CheckProcFunctions.on_close_kill.
    local attacking_position = POSITION_LOOKUP[attacking_unit]
        or (ALIVE[attacking_unit] and Unit.world_position(attacking_unit, 1))

    if attacking_position
        and Vector3.distance_squared(hit_world_position, attacking_position) <= BROKER_CLOSE_RANGE_SQUARED
    then
        mod._broker_blitz_tracked_kills = mod._broker_blitz_tracked_kills + 1
    end
end

local SETTINGS              = mod._settings
local GRENADE_OUTLINE_COLOR = mod.PALETTE_RGBA1.dodge_color_full_rgba
local COL_DAMAGE            = mod.PALETTE_RGBA1.default_damage_color_rgba

local GRENADE_ARC_MIN       = -0.255
local GRENADE_ARC_MAX       = 0.235
local GRENADE_SEGMENT_GAP   = 0.025

local MAX                   = mod.MAX_GRENADE_SEGMENTS_DISPLAY or 14

local _style_keys_seg       = {}
local _style_keys_edge      = {}
for i = 1, MAX do
    _style_keys_seg[i] = "grenade_segment_" .. i
    _style_keys_edge[i] = "grenade_segment_edge_" .. i
end

-- Segment arcs come from the shared U.get_segment_arcs (memoized per segment count).
local _cached_arcs = {}

-- Read-only arc for hidden segments (was allocated on every update).
local _FALLBACK_ARC = { 0, 0 }

local function _fast_hide_all(widget, style)
    -- Already fully hidden on an earlier frame: nothing to do (see U.latch_widget_hidden).
    if U.widget_latched_hidden(widget) then return end

    local changed = false
    for i = 1, MAX do
        local seg = style[_style_keys_seg[i]]
        local edg = style[_style_keys_edge[i]]
        if seg then
            if seg.visible then
                seg.visible = false; changed = true
            end
            if seg.material_values and seg.material_values.amount ~= 0 then
                seg.material_values.amount = 0; changed = true
            end
        end
        if edg then
            if edg.visible then
                edg.visible = false; changed = true
            end
            if edg.material_values and edg.material_values.amount ~= 0 then
                edg.material_values.amount = 0; changed = true
            end
        end
    end
    if changed then widget.dirty = true end
    U.latch_widget_hidden(widget)
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Widget factory
-- ─────────────────────────────────────────────────────────────────────────────
function GrenadesFeature.add_widgets(widget_defs, _, layout, palettes)
    if not widget_defs then return end
    local UIWidget          = require("scripts/managers/ui/ui_widget")

    local size              = (layout and layout.size) or { 240, 240 }
    local inner_size_factor = (layout and layout.inner_size_factor) or 0.8
    local ARGB              = (palettes and palettes.ARGB) or (mod.PALETTE_ARGB255 or {})
    local RGBA1             = (palettes and palettes.RGBA1) or (mod.PALETTE_RGBA1 or {})

    local passes            = {}
    for i = 1, MAX do
        -- Base segment
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = _style_keys_seg[i],
            style     = {
                uvs                  = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 1 },
                size                 = { size[1] * inner_size_factor, size[2] * inner_size_factor },
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { 0, 0 },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = table.clone(RGBA1.default_damage_color_rgba),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        }
        -- Edge sliver (partial notch)
        passes[#passes + 1] = {
            pass_type = "rotated_texture",
            value     = "content/ui/materials/effects/forcesword_bar",
            style_id  = _style_keys_edge[i],
            style     = {
                uvs                  = { { 0, 0 }, { 1, 1 } },
                horizontal_alignment = "center",
                vertical_alignment   = "center",
                offset               = { 0, 0, 2 },
                size                 = { size[1] * inner_size_factor, size[2] * inner_size_factor },
                color                = ARGB.GENERIC_WHITE,
                visible              = false,
                pivot                = { 0, 0 },
                angle                = 0,
                material_values      = {
                    amount               = 0,
                    glow_on_off          = 0,
                    lightning_opacity    = 0,
                    arc_top_bottom       = { 0, 0 },
                    fill_outline_opacity = { 1.3, 1.3 },
                    outline_color        = table.clone(RGBA1.default_damage_color_rgba),
                    -- SizeThicknessOutline = { 0.405, 0.027, 0.018 },
                    SizeThicknessOutline = { 0.405, 0.027, 0.037 },
                },
            },
        }
    end

    widget_defs.grenade_bar = UIWidget.create_definition(passes, "grenade_bar")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Layout Application
-- ─────────────────────────────────────────────────────────────────────────────
function GrenadesFeature.apply_layout(widget, ctx)
    if not widget or not widget.style then return end

    local changed = false
    local style = widget.style
    local apply_shake_offset = U.apply_shake_to_style_offset

    for i = 1, MAX do
        local st  = style[_style_keys_seg[i]]
        local ste = style[_style_keys_edge[i]]
        if st and apply_shake_offset(st, 0, 0, 1, ctx.apply_shake, ctx.dx, ctx.dy, 0, ctx.user_bias_px) then
            changed = true
        end
        if ste and apply_shake_offset(ste, 0, 0, 2, ctx.apply_shake, ctx.dx, ctx.dy, 0, ctx.user_bias_px) then
            changed = true
        end
    end

    if changed then widget.dirty = true end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Renderer
-- ─────────────────────────────────────────────────────────────────────────────
function GrenadesFeature.update(hud_element, widget, hud_state, hotkey_override)
    if not widget or not widget.style then return end

    local grenade_bar_dropdown = SETTINGS.grenade_bar_dropdown
    local style                = widget.style
    local data                 = hud_state.grenade_data or {}

    local current              = data.current or data.current_charges or 0
    local live_max             = data.live_max or data.max or data.max_charges or 0

    local charge_based         = (live_max or 0) > 0
    if not charge_based or grenade_bar_dropdown == "grenade_disabled" then
        _fast_hide_all(widget, style)
        return
    end

    local overall_visible_normally = false
    local is_compact = false
    local is_hide_empty = false

    if grenade_bar_dropdown == "grenade_hide_empty_compact" or grenade_bar_dropdown == "grenade_hide_empty" then
        is_hide_empty = true
        is_compact = (grenade_bar_dropdown == "grenade_hide_empty_compact")
        if current > 0 then
            overall_visible_normally = true
        elseif current == 0 and data.is_regenerating and (data.regen_progress or 0) > 0.001 then
            overall_visible_normally = true
        end
    else
        is_compact = (grenade_bar_dropdown == "grenade_hide_full_compact")
        if current < live_max then
            overall_visible_normally = true
        elseif current >= live_max then
            if data.is_regenerating and (data.regen_progress or 0) > 0.001 and (data.regen_progress or 1) < 0.999 then
                overall_visible_normally = true
            end
        end
    end

    local should_render_bar = hotkey_override or overall_visible_normally

    if not should_render_bar then
        _fast_hide_all(widget, style)
        return
    end

    U.unlatch_widget(widget)

    local changed      = false
    local num_seg_calc = math.min(live_max, MAX)
    local arcs         = U.get_segment_arcs(_cached_arcs, num_seg_calc, GRENADE_ARC_MIN, GRENADE_ARC_MAX,
        GRENADE_SEGMENT_GAP)
    local fallback_arc = _FALLBACK_ARC

    for i = 1, MAX do
        local seg_style  = style[_style_keys_seg[i]]
        local edge_style = style[_style_keys_edge[i]]

        if seg_style and seg_style.material_values then
            local seg_mv = seg_style.material_values

            -- Defaults: hidden, empty, default color
            local vis_final = false
            local amt_final = 0
            local clr_final = COL_DAMAGE
            local arc_final = fallback_arc

            if i <= num_seg_calc then
                if hotkey_override then
                    vis_final = true
                    if i <= current then
                        amt_final = 1
                        clr_final = GRENADE_OUTLINE_COLOR
                    elseif i == current + 1 and data.is_regenerating then
                        amt_final = data.regen_progress or 0
                    end
                elseif overall_visible_normally then
                    -- Standard visibility logic
                    if i <= current then
                        -- Full segments
                        if not is_compact or not is_hide_empty then
                            vis_final = true
                            amt_final = 1
                            clr_final = GRENADE_OUTLINE_COLOR
                        elseif is_compact and i == current then
                            -- Compact logic: show current filled only?
                            -- Logic from original:
                            -- if compact then if i == current+1 then show regen
                            -- if i <= current then vis=true
                            vis_final = true
                            amt_final = 1
                            clr_final = GRENADE_OUTLINE_COLOR
                        end
                    elseif i == current + 1 then
                        -- Next segment (potentially regenerating)
                        if is_compact then
                            vis_final = true -- Compact shows the next empty/regen slot
                        else
                            vis_final = true -- Standard shows all empty slots
                        end

                        if data.is_regenerating and (data.regen_progress or 0) > 0.001 then
                            amt_final = data.regen_progress
                        end
                    else
                        -- Future empty segments
                        if not is_compact then
                            vis_final = true
                        end
                    end
                end

                if vis_final and arcs and arcs[i] then
                    arc_final = arcs[i]
                end
            end

            local arc_top, arc_bottom = arc_final[1], arc_final[2]
            local want_partial = vis_final and (amt_final > 0 and amt_final < 1)

            if want_partial and edge_style and edge_style.material_values then
                local res = Notch.notch_split(arc_top, arc_bottom, amt_final)

                -- base
                changed = U.mv_set_arc(seg_mv, res.base.top, res.base.bottom, changed)
                if seg_mv.amount ~= 1 then
                    seg_mv.amount = 1; changed = true
                end
                changed = U.mv_set_outline(seg_mv, clr_final, changed)

                -- edge
                local emv = edge_style.material_values
                changed = U.mv_set_arc(emv, res.edge.top, res.edge.bottom, changed)
                if emv.amount ~= 0 then
                    emv.amount = 0; changed = true
                end
                changed = U.mv_set_outline(emv, clr_final, changed)

                local base_vis = res.base.show
                local edge_vis = res.edge.show
                if seg_style.visible ~= base_vis then
                    seg_style.visible = base_vis; changed = true
                end
                if edge_style.visible ~= edge_vis then
                    edge_style.visible = edge_vis; changed = true
                end
            else
                if seg_style.visible ~= vis_final then
                    seg_style.visible = vis_final; changed = true
                end
                if vis_final then
                    if seg_mv.amount ~= amt_final then
                        seg_mv.amount = amt_final; changed = true
                    end
                    changed = U.mv_set_outline(seg_mv, clr_final, changed)
                    changed = U.mv_set_arc(seg_mv, arc_top, arc_bottom, changed)
                else
                    if seg_mv.amount ~= 0 then
                        seg_mv.amount = 0; changed = true
                    end
                    changed = U.mv_set_arc(seg_mv, 0, 0, changed)
                end

                if edge_style and edge_style.visible then
                    edge_style.visible = false; changed = true
                    if edge_style.material_values and edge_style.material_values.amount ~= 0 then
                        edge_style.material_values.amount = 0
                    end
                end
            end
        end
    end

    if changed then widget.dirty = true end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- State helper (used by RingHud_state_player.lua)
-- Populates/updates grenade_data in-place:
--   current, current_charges, max, max_charges, live_max,
--   is_regenerating, max_cooldown, regen_progress, replenish_buff_name
-- ─────────────────────────────────────────────────────────────────────────────
-- buff_ext and t are optional: the caller passes the player's buff extension and gameplay time
-- (falls back to a ScriptUnit lookup and the fixed-frame clock when absent).
function mod.grenades_update_state(unit_data_comp, ability_ext, player_unit, grenade_data, buff_ext, t)
    if not grenade_data then return end

    local ability_key  = "grenade_ability"
    local base_max     = 0
    local observed_cur = 0

    if ability_ext and ability_ext.ability_is_equipped and ability_ext:ability_is_equipped(ability_key) then
        local remaining              = ability_ext:remaining_ability_charges(ability_key) or 0
        local max_c                  = ability_ext:max_ability_charges(ability_key) or 0
        observed_cur                 = math.max(observed_cur, remaining)
        base_max                     = math.max(base_max, max_c)

        grenade_data.current         = remaining
        grenade_data.current_charges = remaining
        grenade_data.max             = max_c
        grenade_data.max_charges     = max_c
    end

    local grenade_comp = unit_data_comp and unit_data_comp:read_component("grenade_ability")
    if grenade_comp then
        local comp_cur = grenade_comp.num_charges or 0
        observed_cur   = math.max(observed_cur, comp_cur)

        if (grenade_data.current or 0) < comp_cur then
            grenade_data.current         = comp_cur
            grenade_data.current_charges = comp_cur
        end
        if (grenade_data.max or 0) == 0 then
            grenade_data.max         = base_max
            grenade_data.max_charges = base_max
        end
    end

    -- Latch max within mission
    local latched   = mod._grenade_max_override or 0
    local candidate = math.max(base_max, observed_cur)
    if candidate > latched then
        mod._grenade_max_override = candidate
        latched = candidate
    end
    grenade_data.live_max            = math.max(base_max, latched, observed_cur)

    -- Regen progress (cooldown or buff-driven)
    grenade_data.is_regenerating     = false
    grenade_data.replenish_buff_name = nil
    grenade_data.max_cooldown        = 0
    grenade_data.regen_progress      = 0

    local cur                        = grenade_data.current or 0
    local live_max_val               = grenade_data.live_max or 0
    local used_any                   = false

    -- The buff only awards credit for close kills while Blinder is missing a
    -- charge. A throw must NOT erase previous qualifying kills. Only an
    -- observed replenishment (charge increase) or full charges resets progress.
    local grenade_ability_name       = ability_ext and ability_ext.get_current_grenade_ability_name
        and ability_ext:get_current_grenade_ability_name()
    local is_broker_blinder          = BROKER_BLITZ_KILLS_REQUIRED > 0
        and (grenade_ability_name == "broker_flash_grenade"
            or grenade_ability_name == "broker_flash_grenade_improved")

    if mod._broker_blitz_tracking_unit ~= player_unit
        or mod._broker_blitz_tracking_ability ~= grenade_ability_name
    then
        mod._broker_blitz_tracked_kills = 0
        mod._broker_blitz_prev_grenade_cur = nil
        mod._broker_blitz_tracking_unit = player_unit
        mod._broker_blitz_tracking_ability = grenade_ability_name
    end

    if is_broker_blinder then
        local prev = mod._broker_blitz_prev_grenade_cur
        if (prev ~= nil and cur > prev) or (live_max_val > 0 and cur >= live_max_val) then
            mod._broker_blitz_tracked_kills = 0
        end
        mod._broker_blitz_prev_grenade_cur = cur
    else
        mod._broker_blitz_tracked_kills = 0
        mod._broker_blitz_prev_grenade_cur = nil
    end

    mod._broker_blitz_is_tracking = is_broker_blinder and player_unit ~= nil
        and live_max_val > 0 and cur < live_max_val
    mod.set_broker_blitz_tracking_enabled(mod._broker_blitz_is_tracking)

    -- Resource-based regeneration (Darktide 1.9x+).
    if ability_ext and ability_ext.ability_is_equipped and ability_ext:ability_is_equipped(ability_key) then
        local rem_cd, max_cd, paused, regen_progress =
            mod.ability_cooldown_state(ability_ext, ability_key)

        if max_cd > 0 and rem_cd > 0 and cur < live_max_val and not paused then
            grenade_data.is_regenerating = true
            grenade_data.max_cooldown    = max_cd
            grenade_data.regen_progress  = regen_progress
            used_any                     = true
        end
    end

    -- Time-based buff regeneration for other Blitz types still takes priority.
    if (not used_any) and player_unit and cur < live_max_val then
        buff_ext = buff_ext or ScriptUnit.has_extension(player_unit, "buff_system")
        local found, count = _find_replenishment_buffs(buff_ext, t or FixedFrame.get_latest_fixed_time())
        for i = 1, count do
            local buff = found[i]
            local name = mod.buff_template_name(buff)
            local dur = type(buff.duration) == "function" and buff:duration() or nil
            local prog = type(buff.duration_progress) == "function" and buff:duration_progress() or nil
            if prog and prog > 0 then
                local fill = (name == "veteran_grenade_replenishment"
                        or name == "adamant_grenade_replenishment")
                    and math.clamp(prog, 0, 1)
                    or math.clamp(1 - prog, 0, 1)

                grenade_data.is_regenerating = true
                grenade_data.replenish_buff_name = name
                if dur and dur > 0 then grenade_data.max_cooldown = dur end
                grenade_data.regen_progress = fill
                used_any = true
                break
            end
        end
    end

    -- Kill-based regeneration estimate: no extra widget or periodic enemy scan.
    -- Do not synthesize a charge when the estimate reaches the kill requirement;
    -- wait for the game's authoritative charge increase before resetting.
    if not used_any and mod._broker_blitz_is_tracking then
        local kills = mod._broker_blitz_tracked_kills
        if kills > 0 then
            grenade_data.is_regenerating = true
            grenade_data.replenish_buff_name = "broker_passive_blitz_charge_on_kill"
            grenade_data.regen_progress = math.clamp(kills / BROKER_BLITZ_KILLS_REQUIRED, 0, 1)
        end
    end
end

return GrenadesFeature
