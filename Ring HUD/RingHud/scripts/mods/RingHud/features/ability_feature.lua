-- File: RingHud/scripts/mods/RingHud/features/ability_feature.lua
local mod = get_mod("RingHud"); if not mod then return end

local U                   = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local UIFontSettings      = require("scripts/managers/ui/ui_font_settings")
local Colors              = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/RingHud_colors")

local AbilityFeature      = {}

local CHARGE_GLYPH        = "•"

local _EMPTY              = {}
-- Cooldowns have a fixed white tint, independent of the shared mutable HUD palette.
-- Buff durations deliberately use their own green-to-red gradient with fading alpha.
local COOLDOWN_WHITE      = { 255, 255, 255, 255 }

----------------------------------------------------------------
-- STATE (ability timer): buff duration + combat ability cooldown
----------------------------------------------------------------
-- Buffs whose remaining duration replaces the ability cooldown timer.
local ALLOWED_BUFF_NAMES  = {
    psyker_overcharge_stance_infinite_casting               = true, -- Warp Unbound
    veteran_combat_ability_stance_master                    = true, -- Volley Fire/Executioner Stance
    veteran_combat_ability_stance_master_increased_duration = true, -- Longer Volley Fire/Executioner Stance
    veteran_invisibility                                    = true, -- Infiltrate
    zealot_invisibility                                     = true, -- Shroudfield
    zealot_invisibility_increased_duration                  = true, -- Longer Shroudfield
    zealot_resist_death_temp                                = true, -- Unkillable from ability activation
    ogryn_ranged_stance                                     = true, -- Point Blank Barrage
    broker_focus_stance                                     = true, -- Desperado
    broker_focus_stance_improved                            = true, -- Improved Desperado
    broker_punk_rage_stance                                 = true, -- Rampage
}

local _find_ability_buffs = mod.make_buff_finder(ALLOWED_BUFF_NAMES, 0.1)

-- Populates hud_state.timer_data. Called from RingHud_state_player.lua after ability_data is filled.
function mod.ability_timer_update_state(buff_ext, hud_state)
    local timer_data   = hud_state and hud_state.timer_data
    local ability_data = hud_state and hud_state.ability_data
    if not (timer_data and ability_data) then
        return
    end

    local longest_remaining = 0
    local longest_duration  = 0
    local found, count      = _find_ability_buffs(buff_ext, hud_state.gameplay_t)

    for i = 1, count do
        local buff_instance = found[i]

        if type(buff_instance.duration) == "function"
            and type(buff_instance.duration_progress) == "function"
        then
            local duration = buff_instance:duration()

            if duration and duration > 0 then
                local remaining = duration * (buff_instance:duration_progress() or 0)

                if remaining > longest_remaining then
                    longest_remaining = remaining
                    longest_duration  = duration
                end
            end
        end
    end

    timer_data.buff_timer_value            = longest_remaining
    timer_data.buff_max_duration           = longest_duration
    timer_data.max_combat_ability_cooldown = ability_data.max_cooldown or 0

    if longest_remaining > 0 then
        -- An active ability buff hides the cooldown timer.
        timer_data.ability_cooldown_remaining       = 0
        timer_data.is_ability_on_cooldown_for_timer = false
    else
        timer_data.ability_cooldown_remaining       = ability_data.remaining_cooldown or 0
        timer_data.is_ability_on_cooldown_for_timer = timer_data.ability_cooldown_remaining > 0
    end
end

----------------------------------------------------------------
-- Internal helpers
----------------------------------------------------------------

local function has_no_ability_charges_for_timer_fallback()
    local player = Managers.player:local_player_safe(1)
    if not player or not player.player_unit then
        return true
    end

    local ability_ext = ScriptUnit.has_extension(player.player_unit, "ability_system")

    if not ability_ext then
        return true
    end

    local remaining_charges = ability_ext:remaining_ability_charges("combat_ability")
    return remaining_charges == nil or remaining_charges == 0
end

local function _timer_buff_dropdown()
    return mod._settings and mod._settings.timer_buff_dropdown or "disabled"
end

local function _timer_cd_dropdown()
    return mod._settings and mod._settings.timer_cd_dropdown or "single"
end

mod.ringhud_timer_buff_enabled_for_ability = function()
    local setting = _timer_buff_dropdown()
    return setting == "ability" or setting == "all"
end

mod.ringhud_timer_buff_enabled_for_broker_decay_alert = function()
    return _timer_buff_dropdown() == "all"
end

mod.ringhud_timer_cd_enabled = function()
    return _timer_cd_dropdown() ~= "disabled"
end

mod.ringhud_timer_cd_mode = function()
    return _timer_cd_dropdown()
end

-- Subsecond throttling: only allow updates every 0.1s
local function _allow_subsecond_update(widget, t)
    local last = widget._ringhud_last_subsec_update_t or 0
    if (t - last) >= 0.1 then
        widget._ringhud_last_subsec_update_t = t
        return true
    end
    return false
end

-- Public wrapper so other features (e.g. stimm timers) can reuse the same cadence
function AbilityFeature.should_update_subsecond(widget, t)
    return _allow_subsecond_update(widget, t)
end

-- Sets text + style and **centrally toggles visibility** (visible when text ~= "")
local function _set_text(widget, style, text, font_size, color, font_type, drop_shadow)
    local changed = false

    -- Content
    if widget.content.ability_text ~= text then
        widget.content.ability_text = text
        changed = true
    end

    if style then
        -- Typography
        if font_type and style.font_type ~= font_type then
            style.font_type = font_type
            changed = true
        end

        if font_size and style.font_size ~= font_size then
            style.font_size = font_size
            changed = true
        end

        if drop_shadow ~= nil and style.drop_shadow ~= drop_shadow then
            style.drop_shadow = drop_shadow
            changed = true
        end

        -- Color via shared helper
        if color and U.set_style_text_color(style, color) then
            changed = true
        end

        -- Visibility via shared helper
        changed = U.set_style_visible(style, text ~= "", changed)
    end

    return changed
end

local function _prefix_pips(pips)
    if not pips or pips <= 0 then
        return ""
    end
    return string.rep(CHARGE_GLYPH, math.floor(pips))
end

local function _effective_text_size(default_size)
    local user_size = tonumber(mod._settings and mod._settings.player_hud_text_size)
    local forced = mod._runtime_overrides and mod._runtime_overrides.ring_scale
    local s = (forced ~= nil) and tonumber(forced) or (tonumber(mod._settings and mod._settings.ring_scale) or 1)

    if user_size then
        return user_size * s
    end

    return default_size
end

----------------------------------------------------------------
-- Layout Application
----------------------------------------------------------------
function AbilityFeature.apply_layout(widget, ctx)
    if not widget or not widget.style or not widget.style.ability_text then return end

    local u = mod.scalable_unit or 1
    local base_x = u * 52.8 -- Equivalent to Definitions.text_offset
    local base_y = u * 13.2 -- Equivalent to Definitions.offset_correction

    if U.apply_shake_to_style_offset(widget.style.ability_text, base_x, base_y, 2, ctx.apply_shake, ctx.dx, ctx.dy, ctx.text_bias_comb, ctx.text_bias_comb) then
        widget.dirty = true
    end
end

----------------------------------------------------------------
-- Main update
----------------------------------------------------------------
function AbilityFeature.update(widget, hud_state, _hotkey_override)
    if not widget or not widget.style then
        return
    end

    if not (widget.content and widget.style and widget.style.ability_text) then
        return
    end

    local style                = widget.style.ability_text
    local content              = widget.content
    local changed              = false

    local base_font_size       = _effective_text_size(18 * (mod.scalable_unit or 1))

    local buff_font_size       = base_font_size * 1.5
    local ability_cd_font_size = base_font_size

    local t                    = hud_state.gameplay_t or 0

    local ability_data         = hud_state.ability_data or _EMPTY
    local remaining_charges    = ability_data.remaining_charges
    local no_charges

    if ability_data.max_charges ~= nil then
        no_charges = (remaining_charges or 0) <= 0
    else
        no_charges = has_no_ability_charges_for_timer_fallback()
        remaining_charges = 0 -- best-effort default
    end

    local data = hud_state.timer_data or _EMPTY
    local mode = mod.ringhud_timer_cd_mode()

    ----------------------------------------------------------------
    -- 1) Buff timer always has priority (when enabled)
    ----------------------------------------------------------------
    local buff_enabled = mod.ringhud_timer_buff_enabled_for_ability()

    if buff_enabled == true
        and (data.buff_timer_value or 0) > 0
        and (data.buff_max_duration or 0) > 0
    then
        if content._rh_buff_mode ~= mode or _allow_subsecond_update(widget, t) or content.ability_text == "" then
            local text, text_color =
                U.buff_timer_text_and_color(data.buff_timer_value, data.buff_max_duration)

            -- The buff gradient and opacity are independent of the cooldown
            -- display mode. Use the same behaviour as the working stimm buff timer.
            local buff_font_type, buff_drop_shadow = U.get_buff_font_settings()
            changed = _set_text(widget, style, text, buff_font_size, text_color, buff_font_type, buff_drop_shadow)
                or changed

            -- Reapply the chosen colour immediately when the timer mode changes.
            content._rh_buff_mode = mode
            -- The text is now a buff timer: force the cooldown path to rewrite when it takes over.
            content._rh_cd_sig = nil
        end

        if changed then
            widget.dirty = true
        end

        return
    end

    ----------------------------------------------------------------
    -- 2) Cooldown modes
    ----------------------------------------------------------------
    content._rh_buff_mode = nil
    local cd_remaining    = math.max(0, data.ability_cooldown_remaining or 0)
    local on_cooldown     = data.is_ability_on_cooldown_for_timer == true and cd_remaining > 0
    local charges         = math.max(0, tonumber(remaining_charges) or 0)

    -- "disabled" and unknown modes keep show = false (hide).
    local show            = false
    local color           = nil
    if mode == "single" then
        -- Original behavior: only show when no charges remain.
        show = on_cooldown and no_charges
    elseif mode == "single_colored" then
        show = on_cooldown
        if not no_charges then
            color = mod.PALETTE_ARGB255.SPEED_BLUE
        end
    elseif mode == "pips_single" or mode == "count_single" then
        -- "<pips><ETA>" / "<count><glyph><ETA>" while the ability is cooling.
        show = on_cooldown
    end

    if show then
        local wants_subsec = cd_remaining <= 1

        local sig          = wants_subsec and -1 or
            (math.ceil(cd_remaining) * 1000 + charges * 2 + (no_charges and 1 or 0))
        local allow
        if content.ability_text == "" then
            allow = true
        elseif wants_subsec then
            allow = _allow_subsecond_update(widget, t)
        else
            allow = content._rh_cd_sig ~= sig or content._rh_cd_mode ~= mode
        end

        if allow then
            content._rh_cd_sig, content._rh_cd_mode = sig, mode

            local text                              = U.format_single_cd(cd_remaining)
            if mode == "pips_single" then
                text = _prefix_pips(remaining_charges) .. text
            elseif mode == "count_single" then
                text = tostring(charges) .. CHARGE_GLYPH .. text
            end

            local font_type, drop_shadow = U.get_cd_font_settings()
            changed = _set_text(widget, style, text, ability_cd_font_size,
                color or COOLDOWN_WHITE, font_type, drop_shadow) or changed
        end

        -- Colour must remain correct even when the text update is throttled or
        -- retains the same cooldown signature following a buff-to-CD transition.
        if U.set_style_text_color(style, color or COOLDOWN_WHITE) then
            changed = true
        end
    elseif content.ability_text ~= "" then
        changed = _set_text(widget, style, "", buff_font_size, nil, nil, nil) or changed
    else
        -- ensure hidden even if empty already
        changed = U.set_style_visible(style, false, changed)
    end

    if changed then
        widget.dirty = true
    end
end

return AbilityFeature
