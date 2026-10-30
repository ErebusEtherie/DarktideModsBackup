-- File: RingHud/scripts/mods/RingHud/team/floating_marker_template.lua
local mod = get_mod("RingHud"); if not mod then return end

-- [Performance] ALIVE-table liveness check (falls back to Unit.alive); see U.unit_alive in systems/utils_player.lua.
local _unit_alive = (mod.utils and mod.utils.unit_alive) or Unit.alive

local C                           = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
local WM                          = mod:io_dofile("RingHud/scripts/mods/RingHud/core/RingHud_definitions_team_nameplate")

-- View-model + appliers (move the art, not the container)
local RingHud_state_team          = mod:io_dofile("RingHud/scripts/mods/RingHud/core/RingHud_state_team")
local Apply                       = mod:io_dofile("RingHud/scripts/mods/RingHud/team/markers/apply")

local UIResolution                = require("scripts/managers/ui/ui_resolution")

-- ############################################
-- Template fields (World Marker configuration)
-- ############################################
local template                    = {}

template.name                     = "ringhud_teammate_tile"
template.unit_node                = "j_head"
template.position_offset          = { 0, 0, 0.45 }
template.check_line_of_sight      = false
template.screen_clamp             = true
template.max_distance             = 1000
template.remove_on_death_duration = 0.25

template.size                     = { C.MARKER_SIZE_BASE[1], C.MARKER_SIZE_BASE[2] }

template.scale_settings           = {
    distance_max    = 30,
    distance_min    = 5,
    scale_from      = 0.8,
    scale_to        = 1.0,
    easing_function = nil, -- linear
}

local function _mode()
    return (mod._settings and mod._settings.team_hud_mode) or "team_hud_docked"
end

-- =========================
-- Clamp margins:
--  * Left/Right  = 0.7 × TILE_WIDTH
--  * Top/Bottom  = 0.7 × TILE_WIDTH
-- In fragment space, then normalize by 1920/1080.
-- =========================
local function _fragments()
    return UIResolution.width_fragments(), UIResolution.height_fragments() -- 1920,1080
end

local function _compute_one_tile_margins()
    local s      = (mod._settings and mod._settings.team_tiles_scale) or 1
    local fw, fh = _fragments()
    local tile_w = C.MARKER_SIZE_BASE[1] * s -- fragments

    local lr     = (tile_w * 0.7) / fw       -- normalized (0..1)
    local ud     = (tile_w * 0.7) / fh       -- normalized (0..1)

    return { left = lr, right = lr, up = ud, down = ud }
end

-- Recompute margins if scale changes or resolution changed this frame.
template._last_margin_s = nil
local function _refresh_screen_margins_if_needed()
    local s = (mod._settings and mod._settings.team_tiles_scale) or 1
    if (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.modified) or s ~= template._last_margin_s then
        template.screen_margins = _compute_one_tile_margins()
        template._last_margin_s = s
    end
end

-- Initialize clamp margins
_refresh_screen_margins_if_needed()

-- No distance fading (keep alpha fixed)
template.fade_settings = {
    default_fade    = 1,
    fade_from       = 1,
    fade_to         = 1,
    distance_max    = template.max_distance,
    distance_min    = template.max_distance,
    easing_function = math.ease_out_quad,
}

-- Helper: scale all style offsets by factor (x,y only; leave z alone)
local function _apply_offset_compensation(widget_def, factor)
    local style = widget_def and widget_def.style
    if not style then return end

    for _, st in pairs(style) do
        local off = st and st.offset
        local material_values = st and st.material_values
        local keep_material_offset = material_values and material_values.SizeThicknessOutline

        if not keep_material_offset and off and type(off[1]) == "number" and type(off[2]) == "number" then
            off[1] = off[1] * factor
            off[2] = off[2] * factor
        end
    end
end

-- (Engine looks for this exact field name in the template)
template.create_widget_defintion = function(tpl, scenegraph_id)
    _refresh_screen_margins_if_needed()

    local def = WM.build_marker_definitions(1.0, scenegraph_id)

    local s = (mod._settings and mod._settings.team_tiles_scale) or 1
    if s ~= 1 then
        _apply_offset_compensation(def, 1 / s)
    end

    return def
end

-- ############################################
-- Template lifecycle hooks
-- ############################################

function template.on_enter(widget, marker, tpl)
    marker.draw = false
    widget.alpha_multiplier = 1
    widget.visible = true
    marker._state_accum = 0
end

function template.on_exit(widget, marker, tpl)
    -- nothing special
end

-- Robust peer id extraction for this template (no pcalls)
local function _peer_id_for_player(player)
    if not player or player.__deleted then return nil end

    if type(player.peer_id) == "function" then
        local val = player:peer_id()
        if val ~= nil then return tostring(val) end
    end

    local pid = rawget(player, "peer_id")
    if type(pid) == "string" or type(pid) == "number" then
        return tostring(pid)
    end

    if type(player.unique_id) == "function" then
        local uid = player:unique_id()
        if uid ~= nil then return tostring(uid) end
    end

    if type(player.name) == "function" then
        local nm = player:name()
        if nm ~= nil then return "name:" .. tostring(nm) end
    end

    return nil
end

local _build_opts_pool = {
    player = false,
    force_show = false,
    t = 0,
    peer_id = false
}

-- Pooled apply options (apply_all does not retain opts).
local _apply_opts_pool = {
    unit = nil,
    screen_margins = nil,
}

-- NOTE: The additive _hash_state skip was removed. It could collide (different states summing to the
-- same value) and it never covered tint, name text (only its length), pocket alpha, or live values
-- that apply_all reads straight from the unit (grenade count / icon, health integer), so tiles could
-- miss updates. apply_all now runs on every 30 Hz state tick, matching the docked panel; it is
-- allocation-free after the recent pooling work.

local STATE_THROTTLE_RATE = 1 / 30 -- ~33ms

function template.update_function(parent, ui_renderer, widget, marker, tpl, dt, t)
    local unit = marker.unit
    if not (unit and _unit_alive(unit)) then
        marker.remove = true
        return
    end

    if widget.content.distance then
        marker.draw = true
    end

    _refresh_screen_margins_if_needed()

    local did_apply = false

    -- Throttle the heavy Data & Apply step
    marker._state_accum = (marker._state_accum or 0) + dt
    if marker._state_accum >= STATE_THROTTLE_RATE then
        marker._state_accum = 0

        local player_opt
        if marker.data and marker.data.player then
            player_opt = marker.data.player
        else
            local player_manager = Managers.player
            if player_manager and player_manager.player_by_unit then
                player_opt = player_manager:player_by_unit(unit)
            end
        end

        local peer_id = _peer_id_for_player(player_opt)

        _build_opts_pool.player = player_opt
        _build_opts_pool.force_show =
            mod.show_all_hud_hotkey_active == true
            and _mode() ~= "team_hud_disabled"
        _build_opts_pool.t = t
        _build_opts_pool.peer_id = peer_id

        local vm = RingHud_state_team.build(unit, marker, _build_opts_pool)

        if not (vm and vm.ok) then
            marker.remove = true
            return
        end

        _apply_opts_pool.unit           = unit
        _apply_opts_pool.screen_margins = template.screen_margins

        Apply.apply_all(widget, marker, vm, _apply_opts_pool)

        did_apply = true
    end

    -- Freeze distance scaling while clamped (vanilla pattern).
    do
        local content = widget.content
        local is_clamped = content and content.is_clamped or false

        marker.ignore_scale = is_clamped

        if content then
            content.scale = is_clamped and 1 or (marker.scale or 1)
        end
    end

    if did_apply then
        widget.dirty = true
    end
end

return template
