-- File: RingHud/scripts/mods/RingHud/features/ammo_reserve_feature.lua
local mod = get_mod("RingHud"); if not mod then return {} end

local RingHudUtils           = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local U                      = RingHudUtils
local AmmoReserveFeature     = {}

-- network_constants is resolved on first use in a mission, not at load time: loading it before the
-- network is set up (e.g. at game start) fails. See ammo_clip_feature.lua.
local MAX_AMMO_RESERVE_SIZE  = nil
local _reserve_size_resolved = false

local function _max_reserve_size()
    if not _reserve_size_resolved then
        local NetworkConstants = require("scripts/network_lookup/network_constants")
        local reserve_array    = NetworkConstants and NetworkConstants.ammunition_reserve_array
        MAX_AMMO_RESERVE_SIZE  = reserve_array and reserve_array.max_size or nil
        _reserve_size_resolved = true
    end
    return MAX_AMMO_RESERVE_SIZE
end

local _EMPTY                 = {} -- read-only fallback (no per-frame `or {}`)

local COLOR_DEFAULT_CRITICAL = { 255, 255, 0, 0 }
local COLOR_FORECAST_DIM     = { 180, 100, 100, 100 }

local WASTAGE_MODES          = {
    ammo_reserve_disabled        = "disabled",
    ammo_reserve_percent_auto    = "percent",
    ammo_reserve_percent_always  = "percent",
    ammo_reserve_actual_auto     = "actual",
    ammo_reserve_actual_always   = "actual",
    ammo_reserve_forecast_auto   = "forecast",
    ammo_reserve_forecast_always = "forecast",
    ammo_total_percent_auto      = "percent",
    ammo_total_percent_always    = "percent",
}

----------------------------------------------------------------
-- Internal helpers
----------------------------------------------------------------
local function _wastage_mode_from_dropdown(dropdown)
    if not dropdown then
        return "disabled"
    end

    local mode = WASTAGE_MODES[dropdown]

    if mode then
        return mode
    end

    return "disabled"
end

local function _wastage_color_for_mode(mode)
    local palette = mod.PALETTE_ARGB255
    local c = palette.AMMO_TEXT_COLOR_CRITICAL or COLOR_DEFAULT_CRITICAL

    if mode == "forecast" and mod.ammo_reserve_has_forecast_data == false then
        c = COLOR_FORECAST_DIM
    end

    return c
end

local function _format_wastage_suffix(value_str, color_argb255)
    if not value_str or value_str == "" then
        return nil
    end

    return string.format(" (-%s)", value_str)
end

----------------------------------------------------------------
-- STATE (reserve): read from the already-resolved secondary slot component
-- into hud_state.ammo_data
----------------------------------------------------------------
function AmmoReserveFeature.update_state(secondary_comp, ammo_data)
    if not ammo_data then return end

    local current_reserve          = 0
    local max_reserve              = 0
    local has_infinite_reserve     = false
    local free_ammunition_transfer = false

    if secondary_comp then
        local raw_current        = secondary_comp.current_ammunition_reserve
        local raw_max            = secondary_comp.max_ammunition_reserve

        local reserve_size       = _max_reserve_size()
        current_reserve          = U.sum_ammo_field(raw_current, reserve_size)
        max_reserve              = U.sum_ammo_field(raw_max, reserve_size)
        has_infinite_reserve     = max_reserve == 0
        free_ammunition_transfer = secondary_comp.free_ammunition_transfer == true
    end

    ammo_data.current_reserve          = current_reserve
    ammo_data.max_reserve              = max_reserve
    ammo_data.has_infinite_reserve     = has_infinite_reserve
    ammo_data.free_ammunition_transfer = free_ammunition_transfer
end

mod.ammo_reserve_update_state = AmmoReserveFeature.update_state

----------------------------------------------------------------
-- WASTAGE CALCULATION (for interaction popups)
--
-- Input:
--   cur_reserve:    current reserve bullets (secondary slot)
--   max_reserve:    max reserve bullets (secondary slot)
--   offer_bullets:  bullets offered by pickup/deployable (already includes diff_ammo_mod)
--   dropdown:       ammo_reserve_dropdown (passed in by caller)
--   offer_fraction: OPTIONAL fraction of reserve offered (already includes diff_ammo_mod),
--                  used for percent mode to avoid bullet rounding issues
--
-- Output:
--   full colored suffix INCLUDING leading space, e.g:
--     " {#color(r,g,b)}(-12%){#reset()}"
--     " {#color(r,g,b)}(-34){#reset()}"
--   or nil if no wastage / disabled / infinite / invalid
----------------------------------------------------------------
function AmmoReserveFeature.wastage_string_for_offer(
    cur_reserve,
    max_reserve,
    offer_bullets,
    dropdown,
    offer_fraction,
    cur_clip,
    max_clip,
    free_ammunition_transfer
)
    local mode = _wastage_mode_from_dropdown(dropdown)

    if mode == "disabled" then
        return nil
    end

    cur_reserve              = tonumber(cur_reserve) or 0
    max_reserve              = tonumber(max_reserve) or 0
    cur_clip                 = tonumber(cur_clip) or 0
    max_clip                 = tonumber(max_clip) or 0
    offer_bullets            = tonumber(offer_bullets) or 0
    free_ammunition_transfer = free_ammunition_transfer == true

    local max_total          = max_reserve + max_clip

    -- Infinite ammo
    if max_total <= 0 then
        return nil
    end

    -- The interaction HUD already filters blocked pickups. Do not suppress
    -- valid pickups at full conventional ammo (e.g. Blades of Faith refills).

    -- Nothing offered means nothing can be wasted.
    if offer_bullets <= 0 then
        return nil
    end

    -- Match Ammo.add_ammo_using_pickup_data: pickups add to reserve and can use
    -- missing magazine capacity as overflow room. This also handles Broker Focus,
    -- where the temporary free magazine must not be counted as owned ammunition.
    local missing_clip = math.max(max_clip - cur_clip, 0)
    local reserve_cap_after_pickup = max_reserve + missing_clip
    local reserve_after_pickup = math.min(cur_reserve + offer_bullets, reserve_cap_after_pickup)
    local waste_bullets = math.max((cur_reserve + offer_bullets) - reserve_after_pickup, 0)

    if waste_bullets <= 0 then
        return nil
    end

    local color = _wastage_color_for_mode(mode)

    if mode == "percent" then
        local waste_pct = U.round_int((waste_bullets / max_total) * 100)

        if waste_pct <= 0 then
            return nil
        end

        if waste_pct > 999 then
            waste_pct = 999
        end

        return _format_wastage_suffix(
            string.format("%d%%", waste_pct),
            color
        )
    end

    waste_bullets = math.floor(waste_bullets)

    if mode == "actual" then
        return _format_wastage_suffix(
            string.format("%d", math.max(0, waste_bullets)),
            color
        )
    elseif mode == "forecast" then
        local shot_cost = tonumber(mod.ammo_reserve_last_shot_cost) or 0

        if shot_cost <= 0 then
            shot_cost = 1
        end

        local waste_shots = math.ceil(waste_bullets / shot_cost)

        if waste_shots <= 0 then
            return nil
        end

        return _format_wastage_suffix(
            string.format("%d", waste_shots),
            color
        )
    end

    return nil
end

mod.ammo_reserve_wastage_string_for_offer = function(
    cur_reserve,
    max_reserve,
    offer_bullets,
    dropdown,
    offer_fraction,
    cur_clip,
    max_clip,
    free_ammunition_transfer
)
    return AmmoReserveFeature.wastage_string_for_offer(
        cur_reserve,
        max_reserve,
        offer_bullets,
        dropdown,
        offer_fraction,
        cur_clip,
        max_clip,
        free_ammunition_transfer
    )
end

----------------------------------------------------------------
-- Layout Application
----------------------------------------------------------------
function AmmoReserveFeature.apply_layout(widget, ctx)
    if not widget
        or not widget.style
        or not widget.style.reserve_text_style
    then
        return
    end

    local changed = false

    if U.apply_shake_to_style_offset(
            widget.style.reserve_text_style,
            0,
            0,
            2,
            ctx.apply_shake,
            ctx.dx,
            ctx.dy,
            ctx.n_text_bias_comb,
            ctx.n_text_bias_comb
        )
    then
        changed = true
    end

    if changed then
        widget.dirty = true
    end
end

----------------------------------------------------------------
-- RESERVE TEXT
----------------------------------------------------------------
function AmmoReserveFeature.update_text(
    hud_element,
    widget,
    hud_state,
    _hotkey_override_unused
)
    if not (widget and widget.style and widget.content and hud_state) then return end

    local content               = widget.content
    local text_style            = widget.style.reserve_text_style
    local changed               = false

    local ammo_reserve_dropdown = mod._settings and mod._settings.ammo_reserve_dropdown

    local data                  = hud_state.ammo_data or _EMPTY
    local max_reserve           = data.max_reserve or 0
    local cur_reserve           = data.current_reserve or 0
    local free_transfer         = data.free_ammunition_transfer == true
    local has_finite            = max_reserve > 0

    local mode_type             = WASTAGE_MODES[ammo_reserve_dropdown]
    local is_forecast_mode      = mode_type == "forecast"
    local is_total_percent_mode =
        ammo_reserve_dropdown == "ammo_total_percent_auto"
        or ammo_reserve_dropdown == "ammo_total_percent_always"

    local shot_cost             = hud_state.most_recent_shot_cost_this_mission or 0
    local has_forecast_data     = shot_cost > 0

    if not has_forecast_data then
        shot_cost = 1
    end

    mod.ammo_reserve_last_shot_cost    = shot_cost
    mod.ammo_reserve_has_forecast_data = has_forecast_data

    if hud_element then
        local previous_reserve = hud_element._ammo_prev_reserve

        if previous_reserve ~= nil and previous_reserve ~= cur_reserve then
            if mod.ammo_vis_player_recent_change_bump then
                mod.ammo_vis_player_recent_change_bump()
            end
        end

        hud_element._ammo_prev_reserve = cur_reserve
    end

    local reserve_fraction_max = max_reserve

    if free_transfer then
        reserve_fraction_max = max_reserve + (data.max_clip or 0)
    end

    local reserve_frac =
        has_finite and reserve_fraction_max > 0
        and math.clamp(cur_reserve / reserve_fraction_max, 0, 1)
        or nil

    local reserve_actual = cur_reserve

    -- In Total Percent mode, do not count a temporary free magazine as owned ammo.
    if is_total_percent_mode and has_finite then
        local cur_total = free_transfer
            and cur_reserve
            or cur_reserve + (data.current_clip or 0)
        local max_total = max_reserve + (data.max_clip or 0)

        if max_total > 0 then
            reserve_frac = math.clamp(cur_total / max_total, 0, 1)
        end
    end

    local show_text_final = false

    if mod.ammo_vis_player then
        show_text_final = mod.ammo_vis_player(hud_state)
    end

    if not show_text_final then
        if text_style then
            changed = U.set_style_visible(text_style, false, changed)
        end

        if content.reserve_text_value ~= "" then
            content.reserve_text_value = ""
            changed = true
        end

        if changed then
            widget.dirty = true
        end

        return
    end

    -- Numeric value the text is formatted from (1 = forecast shots, 2 = actual, 3 = percent).
    local text_kind, text_num

    if is_forecast_mode then
        text_kind, text_num = 1, math.ceil(reserve_actual / shot_cost)
    elseif mode_type == "actual" then
        text_kind, text_num = 2, reserve_actual
    else
        text_kind, text_num = 3, (reserve_frac or 0) * 100
    end

    if content._rh_rs_kind ~= text_kind or content._rh_rs_num ~= text_num or content.reserve_text_value == "" then
        content._rh_rs_kind, content._rh_rs_num = text_kind, text_num

        local text_val_final = (text_kind == 3)
            and string.format(RingHudUtils.percent_num_format, text_num)
            or string.format("%d", text_num)

        if content.reserve_text_value ~= text_val_final then
            content.reserve_text_value = text_val_final
            changed = true
        end
    end

    if text_style then
        changed = U.set_style_visible(text_style, true, changed)

        local color_frac = reserve_frac or 0
        local new_color

        if is_forecast_mode and not has_forecast_data then
            new_color = COLOR_FORECAST_DIM
        elseif color_frac >= 0.85 then
            new_color = mod.PALETTE_ARGB255.AMMO_TEXT_COLOR_HIGH
        elseif color_frac >= 0.65 then
            new_color = mod.PALETTE_ARGB255.AMMO_TEXT_COLOR_MEDIUM_H
        elseif color_frac >= 0.45 then
            new_color = mod.PALETTE_ARGB255.AMMO_TEXT_COLOR_MEDIUM_L
        elseif color_frac >= 0.25 then
            new_color = mod.PALETTE_ARGB255.AMMO_TEXT_COLOR_LOW
        else
            new_color = mod.PALETTE_ARGB255.AMMO_TEXT_COLOR_CRITICAL
        end

        if U.set_style_text_color(text_style, new_color) then
            changed = true
        end
    end

    if changed then
        widget.dirty = true
    end
end

return AmmoReserveFeature
