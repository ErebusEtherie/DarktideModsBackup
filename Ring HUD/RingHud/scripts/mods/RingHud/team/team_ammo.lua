-- File: RingHud/scripts/mods/RingHud/team/team_ammo.lua
local mod = get_mod("RingHud"); if not mod then return {} end

local _unit_alive  = (mod.utils and mod.utils.unit_alive) or Unit.alive

-- Utils (for set_style_text_color, sum_ammo_field, etc.)
local U            = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local Status       = mod.team_status or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_icon")
local Ammo         = require("scripts/utilities/ammo")

-- Expose under mod.* for cross-file access
mod.team_ammo_text = mod.team_ammo_text or {}
local AM           = mod.team_ammo_text

-- Five-tier ammo text colour (ARGB255) shared by RingHud team tiles and the vanilla team panel.
-- Returns nil if the palette is unavailable.
local function _color_for_frac(f)
    local palette = mod.PALETTE_ARGB255
    if not palette then
        return nil
    end

    if f >= 0.85 then
        return palette.AMMO_TEXT_COLOR_HIGH
    elseif f >= 0.65 then
        return palette.AMMO_TEXT_COLOR_MEDIUM_H
    elseif f >= 0.45 then
        return palette.AMMO_TEXT_COLOR_MEDIUM_L
    elseif f >= 0.25 then
        return palette.AMMO_TEXT_COLOR_LOW
    end

    return palette.AMMO_TEXT_COLOR_CRITICAL
end

local function _hide_reserve(widget)
    local style   = widget and widget.style and widget.style.reserve_text_style
    local content = widget and widget.content
    if not (style and content) then return end

    local changed = false
    if style.visible then
        style.visible = false
        changed = true
    end
    if content.reserve_text_value ~= "" then
        content.reserve_text_value = ""
        changed = true
    end
    if changed then widget.dirty = true end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- API
-- ─────────────────────────────────────────────────────────────────────────────
-- reserve_frac: [0..1] or nil (nil means "not applicable" / infinite reserve)
-- peer_id: teammate identifier (string/number). Only forwarded to the central policy.
-- NOTE: All visibility is decided by mod.ammo_vis_team_for_peer(...), which
--       in turn consults team_munitions_* modes. The "recent reserve change" window that
--       policy uses is bumped once per teammate by RingHud_state_team.build.
function AM.update_ammo(widget, reserve_frac, peer_id)
    local style   = widget and widget.style and widget.style.reserve_text_style
    local content = widget and widget.content
    if not (style and content) then return end

    -- If the tile itself is disabled, don't show.
    if widget.visible == false or content._tile_disabled == true then
        _hide_reserve(widget)
        return
    end

    -- Ask the centralized visibility policy (context/ammo_visibility.lua).
    local show = false
    if mod.ammo_vis_team_for_peer then
        show = mod.ammo_vis_team_for_peer(peer_id, reserve_frac)
    end

    if not show then
        _hide_reserve(widget)
        return
    end

    ----------------------------------------------------------------
    -- Normalise reserve_frac defensively.
    -- If it isn't a sensible number, treat it as "cannot display" and hide.
    ----------------------------------------------------------------
    local f = reserve_frac
    if f ~= nil then
        f = tonumber(f)
    end

    if not f then
        -- Policy said "show", but we got nonsense data: fail closed.
        _hide_reserve(widget)
        return
    end

    f              = math.clamp(f, 0, 1)

    -- Text value (percent)
    -- Only format when the displayed percentage actually changes.
    local new_text = widget._rh_reserve_text
    if widget._rh_reserve_f ~= f or new_text == nil then
        new_text = string.format("%.0f%%", f * 100)
        widget._rh_reserve_f = f
        widget._rh_reserve_text = new_text
    end
    local new_color = _color_for_frac(f)

    -- If palette is missing/partial, just bail out gracefully.
    if not new_color then
        _hide_reserve(widget)
        return
    end

    local changed = false

    if content.reserve_text_value ~= new_text then
        content.reserve_text_value = new_text
        changed = true
    end

    if U.set_style_text_color(style, new_color) then
        changed = true
    end

    if not style.visible then
        style.visible = true
        changed = true
    end

    if changed then widget.dirty = true end
end

-- Vanilla team panel ("Minimal Default and Nameplates" mode): replaces the vanilla ammo icon
-- with a reserve % text, coloured with the same tiers as the RingHud team tiles.
-- Called from vanilla_hud_manager's HudElementTeamPlayerPanel.update hook.
-- The ringhud_ammo_text widget itself is injected by vanilla_hud_manager's definitions hook.
function AM.apply_vanilla_text(panel_element)
    local s = mod._settings

    if not (panel_element and s)
        or s.team_hud_mode ~= "team_hud_floating_thin"
        or s.team_munitions == "team_munitions_disabled"
    then
        return
    end

    local widgets = panel_element._widgets_by_name
    if not widgets then
        return
    end

    -- Hide the vanilla ammo icon; the text below replaces it.
    local ammo_status = widgets.ammo_status
    if ammo_status and ammo_status.visible ~= false then
        ammo_status.visible = false
        ammo_status.dirty   = true
    end

    local text_widget = widgets.ringhud_ammo_text
    local content     = text_widget and text_widget.content
    local style       = text_widget and text_widget.style and text_widget.style.text
    if not (content and style) then
        return
    end

    local text   = ""
    local color  = mod.PALETTE_ARGB255 and mod.PALETTE_ARGB255.GENERIC_WHITE
    local player = panel_element._player or (panel_element._data and panel_element._data.player)
    local unit   = player and not player.__deleted and player.player_unit

    if unit and _unit_alive(unit) then
        local status = Status and Status.for_unit and Status.for_unit(unit)

        if status ~= "dead" and status ~= "hogtied" then
            local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
            local comp      = unit_data and unit_data:read_component("slot_secondary")

            if comp then
                local cur = U.sum_ammo_field(comp.current_ammunition_reserve)
                local max = U.sum_ammo_field(comp.max_ammunition_reserve)

                if max > 0 then
                    -- During free-ammo transfer the magazine is banked in the reserve.
                    if comp.free_ammunition_transfer == true then
                        max = max + (Ammo.max_ammo_in_clips(comp) or 0)
                    end

                    local f = math.clamp(cur / max, 0, 1)

                    if text_widget._rh_reserve_f ~= f or not text_widget._rh_reserve_text then
                        text_widget._rh_reserve_f = f
                        text_widget._rh_reserve_text = string.format("%.0f%%", f * 100)
                    end
                    text  = text_widget._rh_reserve_text
                    color = _color_for_frac(f) or color
                end
            end
        end
    end

    local changed = false

    if content.text ~= text then
        content.text = text
        changed      = true
    end

    if color and U.set_style_text_color(style, color) then
        changed = true
    end

    local visible = text ~= ""
    if style.visible ~= visible then
        style.visible = visible
        changed       = true
    end

    if changed then
        text_widget.dirty = true
    end
end

return AM
