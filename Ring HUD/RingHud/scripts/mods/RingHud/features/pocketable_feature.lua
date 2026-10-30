-- File: RingHud/scripts/mods/RingHud/features/pocketable_feature.lua
local mod = get_mod("RingHud")
if not mod then return {} end

local RingHudColors                   = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/RingHud_colors")
local RSBridge                        = mod:io_dofile("RingHud/scripts/mods/RingHud/compat/recolor_stimms_bridge")
local U                               = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local PV                              = mod:io_dofile("RingHud/scripts/mods/RingHud/context/pocketables_visibility")

local PocketableFeature               = {}

local BROKER_STIMM_CD_END_SOUND_EVENT = "wwise/events/player/play_syringe_healed_by_ally"

-- Default tints for known pocketables (ARGB 0..255)
local pocketable_colors               = {
    syringe_corruption_pocketable    = { color = mod.PALETTE_ARGB255.HEALTH_GREEN },
    syringe_power_boost_pocketable   = { color = mod.PALETTE_ARGB255.POWER_RED },
    syringe_speed_boost_pocketable   = { color = mod.PALETTE_ARGB255.SPEED_BLUE },
    syringe_ability_boost_pocketable = { color = mod.PALETTE_ARGB255.COOLDOWN_YELLOW },
    syringe_broker_pocketable        = { color = mod.PALETTE_ARGB255.PUNKY_PINK },
}

local ALL_COLORS                      = {}
do
    local C  = RingHudColors or {}
    local PA = C.PALETTE or mod.PALETTE_ARGB255

    -- A) entries with .color
    for k, v in pairs(C) do
        if type(v) == "table" and v.color then
            ALL_COLORS[k] = v.color
        end
    end

    -- Also include our local item -> color map so names resolve directly.
    for k, v in pairs(pocketable_colors) do
        if type(v) == "table" and v.color then
            ALL_COLORS[k] = v.color
        end
    end

    -- B) palette keys
    if type(PA) == "table" then
        for name, rgba in pairs(PA) do
            if type(rgba) == "table" and rgba[1] then
                ALL_COLORS[name] = rgba
            end
        end
    end
end

----------------------------------------------------------------
-- STATE (Broker stimm): buff, cooldown and Chemical Dependency
----------------------------------------------------------------
-- Chemical Dependency is polled at 2 Hz; the cache persists between frames.
local _broker_chem_next_t       = 0
local _broker_chem_cache        = { stacks = 0, end_time = 0 }

local _find_broker_syringe_buff = mod.make_buff_finder({ syringe_broker_buff = true }, 0.1)

-- Populates broker_data in place. Called from RingHud_state_player.lua for the local Broker only.
-- The caller resets broker_data every frame, so only non-default values are written here.
function mod.broker_stimm_update_state(buff_ext, ability_ext, t, broker_data)
    if not broker_data then
        return
    end

    broker_data.is_broker = true
    t = t or 0

    if buff_ext then
        local found, count = _find_broker_syringe_buff(buff_ext, t)

        if count > 0 then
            local buff_instance = found[1]
            local duration      = buff_instance:duration()
            local progress      = buff_instance:duration_progress() or 0

            if duration and duration > 0 then
                local remaining = duration * progress

                if remaining > 0 then
                    broker_data.buff_duration  = duration
                    broker_data.buff_remaining = remaining
                end
            end
        end

        if t >= _broker_chem_next_t or t < _broker_chem_next_t - 5 then
            _broker_chem_next_t = t + 0.5

            local stacking      = buff_ext._stacking_buffs
            local chem_buff     = stacking and stacking.broker_keystone_chemical_dependency_stack

            if chem_buff then
                _broker_chem_cache.stacks   = chem_buff:stack_count() or 0

                local duration              = chem_buff:duration()
                local start_time            = chem_buff:start_time()

                _broker_chem_cache.end_time = (duration and start_time) and (start_time + duration) or 0
            else
                _broker_chem_cache.stacks   = 0
                _broker_chem_cache.end_time = 0
            end
        end

        broker_data.chem_stacks = _broker_chem_cache.stacks

        if _broker_chem_cache.end_time > 0 then
            broker_data.chem_decay_remaining = math.max(0, _broker_chem_cache.end_time - t)
        end
    end

    if ability_ext and ability_ext:ability_is_equipped("pocketable_ability") then
        local equipped           = ability_ext:equipped_abilities()
        local pocketable_ability = equipped and equipped.pocketable_ability

        if pocketable_ability and pocketable_ability.ability_group == "broker_syringe" then
            local remaining, max_cooldown = mod.ability_cooldown_state(ability_ext, "pocketable_ability")

            if remaining > 0 then
                broker_data.cooldown_remaining = remaining
                broker_data.cooldown_max       = max_cooldown
            end
        end
    end
end

----------------------------------------------------------------
-- Helpers
----------------------------------------------------------------

local function _broker_buff_timers_enabled()
    return mod.ringhud_timer_buff_enabled_for_ability
        and mod.ringhud_timer_buff_enabled_for_ability()
        or false
end

local function _broker_cooldown_timers_enabled()
    return mod.ringhud_timer_cd_enabled
        and mod.ringhud_timer_cd_enabled()
        or false
end

local function _broker_decay_alert_enabled()
    return mod.ringhud_timer_buff_enabled_for_broker_decay_alert
        and mod.ringhud_timer_buff_enabled_for_broker_decay_alert()
        or false
end

-- Prefer RecolorStimms colour; fallback to RingHud palette.
-- rs_id is hud_state.stimm_item_name: the slot_pocketable_small template name, which is the RS stimm id.
local function _stimm_base_color_argb255(rs_id)
    local entry    = rs_id and pocketable_colors[rs_id]
    local fallback = (entry and entry.color)
        or (rs_id and ALL_COLORS[rs_id])
        or ALL_COLORS.GENERIC_WHITE

    if RSBridge and RSBridge.stimm_argb255 then
        return RSBridge.stimm_argb255(rs_id, fallback) or fallback
    end

    return fallback
end

-- Keep cooldown text white without consulting the mutable palette shared by
-- unrelated widgets. Stimm buff duration colours still use the shared gradient.
local COOLDOWN_WHITE = { 255, 255, 255, 255 }

-- Pooled output colours (U.set_style_color copies the values, so these can be reused every frame).
local _stimm_color_out = { 255, 255, 255, 255 }
local _crate_color_out = { 255, 255, 255, 255 }

-- Writes base_color with the given alpha (clamped 0..255) into `out` and returns it.
local function _apply_alpha(out, base_color, alpha)
    local a = alpha or (base_color and base_color[1]) or 255
    if a < 0 then
        a = 0
    elseif a > 255 then
        a = 255
    end

    out[1] = a
    out[2] = base_color and base_color[2] or 255
    out[3] = base_color and base_color[3] or 255
    out[4] = base_color and base_color[4] or 255
    return out
end

local function _set_timer_text(widget, text, color_argb, font_type, drop_shadow, font_scale)
    local content = widget.content
    local style   = widget.style.stimm_timer_text
    local changed = false

    if style then
        -- Cache base font size once so we can scale reliably per mode.
        style._ringhud_base_font_size = style._ringhud_base_font_size or style.font_size

        -- Typography
        if font_type and style.font_type ~= font_type then
            style.font_type = font_type
            changed = true
        end

        if drop_shadow ~= nil and style.drop_shadow ~= drop_shadow then
            style.drop_shadow = drop_shadow
            changed = true
        end

        if font_scale and style._ringhud_base_font_size then
            local target_size = style._ringhud_base_font_size * font_scale
            if style.font_size ~= target_size then
                style.font_size = target_size
                changed = true
            end
        end
    end

    if content.stimm_timer_text ~= text then
        content.stimm_timer_text = text
        changed = true
    end

    if style and U.set_style_visible(style, text ~= "" and true or false) then
        changed = true
    end

    if style and color_argb and U.set_style_text_color(style, color_argb) then
        changed = true
    end

    return changed
end

-- Helper to hide the timer text
local function _hide_timer_text(widget)
    local content = widget.content
    local style   = widget.style.stimm_timer_text
    local changed = false

    if content.stimm_timer_text ~= "" then
        content.stimm_timer_text = ""
        changed = true
    end

    if style and U.set_style_visible(style, false) then
        changed = true
    end

    return changed
end

local function _allow_subsecond_update(widget, t)
    local last = widget._ringhud_last_subsec_update_t or 0
    if (t - last) >= 0.1 then
        widget._ringhud_last_subsec_update_t = t
        return true
    end
    return false
end

----------------------------------------------------------------
-- Layout Application
----------------------------------------------------------------
function PocketableFeature.apply_layout(widgets, ctx)
    if not widgets then return end
    local apply_shake_offset = U.apply_shake_to_style_offset

    local stw = widgets.stimm_indicator_widget
    if stw and stw.style then
        local changed = false
        if stw.style.stimm_icon then
            if apply_shake_offset(stw.style.stimm_icon, 0, 0, 0, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px) then
                changed = true
            end
        end
        if stw.style.stimm_timer_text then
            if apply_shake_offset(stw.style.stimm_timer_text, ctx.stimm_timer_base_x, ctx.stimm_timer_base_y, 1, ctx.apply_shake, ctx.dx, ctx.dy, ctx.text_bias_comb, ctx.n_text_bias_comb) then
                changed = true
            end
        end
        if changed then stw.dirty = true end
    end

    local cw = widgets.crate_indicator_widget
    if cw and cw.style and cw.style.crate_icon then
        if apply_shake_offset(cw.style.crate_icon, 0, 0, 0, ctx.apply_shake, ctx.dx, ctx.dy, ctx.user_bias_px, ctx.n_user_bias_px) then
            cw.dirty = true
        end
    end
end

----------------------------------------------------------------
-- Main update
----------------------------------------------------------------

function PocketableFeature.update(widgets, hud_state, hotkey_override)
    if not (widgets and widgets.stimm_indicator_widget and widgets.crate_indicator_widget) then
        return
    end

    -- Broker Stimm CD Sound Logic
    local hud = mod.hud_instance
    if hud then
        local broker = hud_state.broker_stimm_data
        if broker and broker.is_broker then
            local cd_remaining = broker.cooldown_remaining
            if cd_remaining == nil then
                hud._broker_stimm_cd_was_running = false
            else
                local cd = tonumber(cd_remaining) or 0
                if cd > 0 then
                    hud._broker_stimm_cd_was_running = true
                elseif hud._broker_stimm_cd_was_running then
                    hud._broker_stimm_cd_was_running = false
                    if hud._play_sound then
                        hud:_play_sound(BROKER_STIMM_CD_END_SOUND_EVENT)
                    end
                end
            end
        else
            hud._broker_stimm_cd_was_running = false
        end
    end

    local stimm_widget     = widgets.stimm_indicator_widget
    local crate_widget     = widgets.crate_indicator_widget

    local stimm_style      = stimm_widget.style.stimm_icon
    local stimm_content    = stimm_widget.content
    local crate_style      = crate_widget.style.crate_icon
    local crate_content    = crate_widget.content

    local stimm_exists     = (hud_state.stimm_item_name ~= nil) and (hud_state.stimm_icon_path ~= nil)
    local crate_exists     = (hud_state.crate_item_name ~= nil) and (hud_state.crate_icon_path ~= nil)

    -- Ask central policy for player pocketable flags (single call per frame)
    local flags            = PV and PV.player_flags and PV.player_flags(hud_state, hotkey_override) or nil
    local stimm_flags      = flags and flags.stimm or nil
    local crate_flags      = flags and flags.crate or nil

    local stimm_is_visible = (stimm_flags and stimm_flags.enabled and stimm_exists) or false
    local crate_is_visible = (crate_flags and crate_flags.enabled and crate_exists) or false

    local stimm_alpha      = stimm_flags and stimm_flags.alpha or nil
    local crate_alpha      = crate_flags and crate_flags.alpha or nil

    local changed          = false

    ----------------------------------------------------------------
    -- STIMM RENDER (Timer Logic Override)
    ----------------------------------------------------------------
    -- Default to icon logic
    local show_icon        = true
    local timer_mode       = "none" -- "buff", "cooldown", "none"
    local timer_value      = 0
    local timer_max        = 0

    -- Broker Stimm Timer Logic
    local broker_data      = hud_state.broker_stimm_data
    if broker_data and broker_data.is_broker then
        local buff_enabled     = _broker_buff_timers_enabled()
        local cooldown_enabled = _broker_cooldown_timers_enabled()

        if buff_enabled and broker_data.buff_remaining > 0 then
            timer_mode  = "buff"
            timer_value = broker_data.buff_remaining
            timer_max   = broker_data.buff_duration
            show_icon   = false
        elseif cooldown_enabled and broker_data.cooldown_remaining > 0 then
            timer_mode  = "cooldown"
            timer_value = broker_data.cooldown_remaining
            timer_max   = broker_data.cooldown_max
            show_icon   = false
        end
    end

    if not show_icon then
        -- We are showing a timer, hide the icon first
        if stimm_style then
            changed = U.set_style_visible(stimm_style, false, changed) or changed
        end

        local text_str     = ""
        local text_color   = COOLDOWN_WHITE
        local wants_subsec = false
        local font_type    = nil
        local drop_shadow  = nil
        local font_scale   = 1.0 -- cooldown "normal" size by default

        if timer_mode == "buff" then
            -- Use the shared ability buff helper.
            text_str, text_color   = U.buff_timer_text_and_color(timer_value, timer_max)
            font_type, drop_shadow = U.get_buff_font_settings()
            wants_subsec           = true

            -- Buff timers: ~50% larger than normal cooldown size.
            font_scale             = 1.5
        elseif timer_mode == "cooldown" then
            -- Use the shared ability cooldown formatter + font settings.
            text_str               = U.format_single_cd(timer_value)
            text_color             = COOLDOWN_WHITE
            font_type, drop_shadow = U.get_cd_font_settings()
            wants_subsec           = (timer_value or 0) <= 1
            font_scale             = 1.0
        end

        local can_update = true
        local content    = stimm_widget.content
        local t          = hud_state.gameplay_t or 0

        if wants_subsec then
            -- Share the same subsecond cadence as the ability timer; always allow first draw.
            can_update = _allow_subsecond_update(stimm_widget, t)
                or content.stimm_timer_text == ""
        end

        if text_str ~= "" and (not wants_subsec or can_update) then
            if _set_timer_text(stimm_widget, text_str, text_color, font_type, drop_shadow, font_scale) then
                changed = true
            end
        elseif text_str == "" then
            -- Defensive: no valid text → hide timer text.
            if _hide_timer_text(stimm_widget) then
                changed = true
            end
        end
    else
        -- Standard Icon Render
        if _hide_timer_text(stimm_widget) then
            changed = true
        end

        if stimm_style then
            changed = U.set_style_visible(stimm_style, stimm_is_visible, changed) or changed
        end

        if stimm_is_visible then
            if stimm_content.stimm_icon ~= hud_state.stimm_icon_path then
                stimm_content.stimm_icon = hud_state.stimm_icon_path
                changed = true
            end

            -- Base colour (RecolorStimms + palette), with alpha from PV.
            local base_color   = _stimm_base_color_argb255(hud_state.stimm_item_name)
            local final_color  = _apply_alpha(_stimm_color_out, base_color, stimm_alpha)

            -- [Broker Decay Alert Logic]
            local alert_active = false
            local settings     = mod._settings
            local bd           = hud_state.broker_stimm_data

            -- Conditions: Broker, Enabled Settings, Stacks > 0, Decay <= 10s
            if bd and bd.is_broker and settings.pocketable_visibility_dropdown ~= "pocketable_disabled" and _broker_decay_alert_enabled() then
                if (bd.chem_stacks or 0) > 0 then
                    local decay = bd.chem_decay_remaining or 0
                    if decay > 0 and decay <= 10 then
                        alert_active = true

                        -- Size: Lerp from 1.0x to 3.0x as time approaches 0
                        local base_size_px = 15 * (mod.scalable_unit or 1)
                        local scale = 1.0 + (2.0 * (1.0 - (decay / 10.0))) -- 1.0 at 10s, 3.0 at 0s
                        local new_size = math.floor(base_size_px * scale + 0.5)

                        if stimm_style.size[1] ~= new_size then
                            stimm_style.size[1] = new_size
                            stimm_style.size[2] = new_size
                            changed = true
                        end

                        -- Pulse Opacity: 50% to 100% alpha sine wave (20hz)
                        local t = hud_state.gameplay_t or 0
                        local pulse = 0.50 + 0.50 * math.sin(t * 20)
                        final_color[1] = math.floor(255 * pulse)
                    end
                end
            end

            -- Reset size if alert ended
            if not alert_active then
                local default_size_px = math.floor(15 * mod.scalable_unit + 0.5)
                if stimm_style.size[1] ~= default_size_px then
                    stimm_style.size[1] = default_size_px
                    stimm_style.size[2] = default_size_px
                    changed = true
                end
            end

            if U.set_style_color(stimm_style, final_color) then
                changed = true
            end
        else
            if stimm_content.stimm_icon ~= nil then
                stimm_content.stimm_icon = nil
                changed = true
            end
        end
    end

    ----------------------------------------------------------------
    -- CRATE RENDER (pure presentation)
    ----------------------------------------------------------------
    if crate_style then
        changed = U.set_style_visible(crate_style, crate_is_visible, changed) or changed
    end

    if crate_is_visible then
        if crate_content.crate_icon ~= hud_state.crate_icon_path then
            crate_content.crate_icon = hud_state.crate_icon_path
            changed = true
        end

        local crate_name = hud_state.crate_item_name
        local base_color

        if crate_name == "medical_crate_pocketable" then
            local key = mod._settings and mod._settings.medical_crate_color
            base_color = (key and mod.PALETTE_ARGB255[key]) or mod.PALETTE_ARGB255.HEALTH_GREEN
        elseif crate_name == "ammo_cache_pocketable" then
            local key = mod._settings and mod._settings.ammo_cache_color
            base_color = (key and mod.PALETTE_ARGB255[key]) or mod.PALETTE_ARGB255.AMMO_TEXT_COLOR_MEDIUM_L
        elseif crate_name == "tome_pocketable" then
            base_color = mod.PALETTE_ARGB255.TOME_BLUE
        elseif crate_name == "grimoire_pocketable" then
            base_color = mod.PALETTE_ARGB255.GRIMOIRE_PURPLE
        else
            base_color = mod.PALETTE_ARGB255.GENERIC_WHITE
        end

        local final_color = _apply_alpha(_crate_color_out, base_color, crate_alpha)
        if U.set_style_color(crate_style, final_color) then
            changed = true
        end
    else
        if crate_content.crate_icon ~= nil then
            crate_content.crate_icon = nil
            changed = true
        end
    end

    if changed then
        stimm_widget.dirty = true
        crate_widget.dirty = true
    end
end

return PocketableFeature
