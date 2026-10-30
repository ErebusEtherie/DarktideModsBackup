-- File: RingHud/scripts/mods/RingHud/core/HudElementRingHud_team_nameplate.lua
-- Hijacks teammate nameplates to RingHud's floating template and handles refresh.
local mod = get_mod("RingHud")
if not mod then return {} end

mod.floating_manager             = mod.floating_manager or {}

local Name                       = mod.team_names or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_names")

mod.team_visibility              = mod.team_visibility or mod:io_dofile("RingHud/scripts/mods/RingHud/team/visibility")

local UIWidget                   = require("scripts/managers/ui/ui_widget")

local RINGHUD_WORLD_MARKER_LAYER = 310
local NAME_REFRESH_INTERVAL      = 1.0 -- seconds between teammate-name recompositions
local DEFAULT_EASING             = math.ease_out_quad or function(x) return x end

----------------------------------------------------------------
-- Mode helpers
----------------------------------------------------------------
local function _mode_is_floating()
    local m = mod._settings and mod._settings.team_hud_mode
    return m == "team_hud_floating"
        or m == "team_hud_floating_docked"
        or m == "team_hud_floating_vanilla"
        or m == "team_hud_floating_thin"
end

local function _floating_name_setting_enabled()
    local s = mod._settings and mod._settings.team_name_icon or ""

    return s == "name1_icon1_status1"
        or s == "name1_icon1_status0"
        or s == "name1_icon0_status1"
        or s == "name1_icon0_status0"
end

local function _ui_now()
    local MT = Managers.time
    return (MT and (MT:time("ui") or MT:time("gameplay"))) or os.clock()
end

----------------------------------------------------------------
-- HEWM marker-list helpers
-- Darktide stores each _markers_by_type bucket as an array.
----------------------------------------------------------------
-- Removes every marker in one bucket (newest first) so the engine can re-add it.
local function _remove_all_markers(marker_type, list)
    if type(list) ~= "table" then return end

    local event_manager = Managers.event

    for i = #list, 1, -1 do
        local m = list[i]
        if m and m.unit and event_manager then
            event_manager:trigger("remove_world_marker_by_unit", marker_type, m.unit)
        end
        list[i] = nil
    end
end

----------------------------------------------------------------
-- true_level compat bucket helper (harmless even if TL unused)
----------------------------------------------------------------
local function _ensure_vanilla_nameplate_buckets(hewm)
    if not hewm or not hewm._markers_by_type then return end
    local bt            = hewm._markers_by_type
    bt.nameplate_party  = bt.nameplate_party or {}
    bt.nameplate_combat = bt.nameplate_combat or {}
end

local function _my_player()
    local pm = Managers.player
    if not pm or not pm.local_player_safe then return nil end
    return pm:local_player_safe(1)
end

local function _player_for_unit(unit)
    local pm = Managers.player
    if not pm or not unit or not Unit.alive(unit) or not pm.players then return nil end
    local list = pm:players()
    if type(list) ~= "table" then return nil end
    for _, p in pairs(list) do
        if p and p.player_unit == unit then
            return p
        end
    end
    return nil
end

-- Hijack both mission teammate plate types so we always render our floating tiles.
local HIJACKABLE_TYPES = { nameplate_party = true, nameplate_combat = true }

-- Should we redirect this vanilla nameplate to our RingHud template?
local function _should_hijack_nameplate(marker_type, unit)
    if not HIJACKABLE_TYPES[marker_type] then return false end
    if not unit or not Unit.alive(unit) then return false end

    local lp = _my_player()
    if not lp or unit == lp.player_unit then return false end
    if _player_for_unit(unit) == nil then return false end -- only hijack teammates

    return _mode_is_floating()
end

-- Compose teammate name for marker data: slot-tinted markup from Name.default.
-- Never returns "" for a valid player, so consumers always get a string.
local function _compose_name_for_marker_data(player)
    if not player then
        return ""
    end

    local text = Name.default and Name.default(player) or ""

    if type(text) ~= "string" or text == "" then
        text = "?"
    end

    return text
end

----------------------------------------------------------------
-- Fade-settings sanitizer (prevents engine crash on nil easing / NaN fraction)
----------------------------------------------------------------
local function _sanitize_fade_settings_on_tpl(tpl)
    if not tpl or type(tpl) ~= "table" then return end
    local fs = tpl.fade_settings
    if not fs then
        tpl.fade_settings = {
            default_fade    = 1,
            fade_from       = 1,
            fade_to         = 1,
            distance_min    = 0,
            distance_max    = tpl.max_distance or 1000,
            easing_function = DEFAULT_EASING,
        }
        return
    end

    fs.default_fade = (fs.default_fade ~= nil) and fs.default_fade or 1
    fs.fade_from    = (fs.fade_from ~= nil) and fs.fade_from or 1
    fs.fade_to      = (fs.fade_to ~= nil) and fs.fade_to or 1
    fs.distance_min = (fs.distance_min ~= nil) and fs.distance_min or 0
    fs.distance_max = (fs.distance_max ~= nil) and fs.distance_max or (tpl.max_distance or 1000)
    if fs.distance_max == fs.distance_min then
        -- Prevent 0/0 in engine fade fraction.
        fs.distance_min = math.max(0, fs.distance_min - 0.001)
    end
    fs.easing_function = fs.easing_function or DEFAULT_EASING
end

local function _sanitize_all_ringhud_templates(hewm)
    if not hewm or not hewm._marker_templates then return end
    for key, tpl in pairs(hewm._marker_templates) do
        if type(key) == "string" and (key:match("^RingHud_") or key == "ringhud_teammate_tile") then
            _sanitize_fade_settings_on_tpl(tpl)
        end
    end
end

local function _ensure_ringhud_template(hewm)
    if not hewm or not hewm._marker_templates then return end
    local mt = hewm._marker_templates
    if not mt.ringhud_teammate_tile then
        local tpl = mod:io_dofile("RingHud/scripts/mods/RingHud/team/floating_marker_template")
        if tpl and tpl.name == "ringhud_teammate_tile" then
            _sanitize_fade_settings_on_tpl(tpl)
            mt[tpl.name] = tpl
        end
    end
    _sanitize_all_ringhud_templates(hewm)

    _ensure_vanilla_nameplate_buckets(hewm)
end

-- Remove existing combat/party plates so the engine re-adds them next frame (hitting our redirect).
local function _refresh_existing_nameplates()
    local hewm = rawget(mod, "_hewm_world_markers")
    if not hewm or not hewm._markers_by_type then return end

    _ensure_vanilla_nameplate_buckets(hewm)

    local by_type = hewm._markers_by_type
    _remove_all_markers("nameplate_party", by_type.nameplate_party)
    _remove_all_markers("nameplate_combat", by_type.nameplate_combat)
end

----------------------------------------------------------------
-- Resolution change watcher (once per frame via HEWM:update)
-- We rely on the engine's own flag instead of sampling pixels.
----------------------------------------------------------------
local function _watch_resolution_and_refresh()
    if not _mode_is_floating() then return end
    if RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.modified then
        _refresh_existing_nameplates()
    end
end

----------------------------------------------------------------
-- Per-frame pass over our floating tiles (one loop, no closures):
--  1) Recompose the teammate name about once per second (floating modes only).
--     header_text is only SEEDED when empty: other mods (e.g. True Level) write to it,
--     and RingHud's Apply system sets the rendered name_text_value itself.
--  2) If team_name_icon disables floating names, force the rendered name blank.
--  3) Keep the name pass visible; a blank string (not a hidden pass) is how names are hidden.
----------------------------------------------------------------
local function _update_ringhud_tiles(self_hewm)
    local by_type = self_hewm and self_hewm._markers_by_type
    local list    = by_type and by_type.ringhud_teammate_tile
    if type(list) ~= "table" then return end

    local refresh_names = _mode_is_floating()
    local names_enabled = _floating_name_setting_enabled()
    local now           = _ui_now()

    for i = 1, #list do
        local marker  = list[i]
        local widget  = marker and marker.widget
        local content = widget and widget.content

        if content then
            local data   = marker.data
            local player = data and rawget(data, "player")

            -- Always provide a string for external consumers.
            if content.header_text == nil then
                content.header_text = ""
            end

            -- 1) Name refresh
            if refresh_names and player and now >= (marker._rh_name_next_refresh_at or 0) then
                local text            = _compose_name_for_marker_data(player)

                data.rh_name_composed = text
                data.header_text      = text

                if content.header_text == "" then
                    content.header_text = text
                end

                marker._rh_name_next_refresh_at = now + NAME_REFRESH_INTERVAL
            end

            -- 2) Names disabled by setting
            if not names_enabled and content.name_text_value ~= "" then
                content.name_text_value = ""
                widget.dirty            = true
            end

            -- 3) Name pass stays visible
            local style      = widget.style
            local pass_style = style and (style.name_text or style.name_text_style)
            if pass_style and pass_style.visible == false then
                pass_style.visible = true
                widget.dirty       = true
            end
        end
    end
end

----------------------------------------------------------------
-- Per-frame safety before vanilla HEWM:update
--  • vanilla nameplate buckets exist (True Level compat)
--  • every template has an easing function (engine crashes on nil)
--  • RingHud markers whose template has gone (e.g. after a reload) are removed
----------------------------------------------------------------
local function _prepass_merge_safety(self_hewm)
    _ensure_vanilla_nameplate_buckets(self_hewm)

    local templates = self_hewm._marker_templates

    if templates then
        for _, tpl in pairs(templates) do
            local fs = tpl and tpl.fade_settings
            if fs and fs.easing_function == nil then
                fs.easing_function = DEFAULT_EASING
            end
        end
    end

    local by_type = self_hewm._markers_by_type

    if by_type then
        for marker_type, list in pairs(by_type) do
            if type(marker_type) == "string"
                and marker_type:sub(1, 8) == "ringhud_"
                and not (templates and templates[marker_type])
            then
                _remove_all_markers(marker_type, list)
            end
        end
    end
end

----------------------------------------------------------------
-- Fixed-layer RingHud marker drawing
----------------------------------------------------------------
local function _is_ringhud_marker_type(marker_type)
    return type(marker_type) == "string"
        and (
            marker_type:sub(1, 8) == "ringhud_"
            or marker_type:sub(1, 8) == "RingHud_"
        )
end

local function _draw_ringhud_marker_at_fixed_layer(self_hewm, marker, ui_renderer)
    local widget   = marker and marker.widget
    local content  = widget and widget.content
    local template = marker and marker.template

    if not (widget and content and template) then
        return
    end

    local distance       = content.distance
    local scale_settings = template.scale_settings

    if scale_settings then
        marker.scale = self_hewm:_get_scale(scale_settings, distance)

        self_hewm:_apply_scale(
            widget,
            marker.ignore_scale and 1 or marker.scale
        )
    end

    local alpha_multiplier = 1
    local fade_settings    = template.fade_settings

    if fade_settings and not marker.block_fade_settings then
        alpha_multiplier = self_hewm:_get_fade(fade_settings, distance)
    end

    local offset = widget.offset
    if not offset then
        return
    end

    local previous_z                = offset[3]
    local previous_alpha_multiplier = widget.alpha_multiplier

    offset[3]                       = RINGHUD_WORLD_MARKER_LAYER
    widget.alpha_multiplier         = (previous_alpha_multiplier or 1) * alpha_multiplier

    UIWidget.draw(widget, ui_renderer)

    widget.alpha_multiplier = previous_alpha_multiplier
    offset[3] = previous_z
end

----------------------------------------------------------------
-- Unified hooks (ONLY this file hooks event_add_world_marker_unit, update, and _draw_markers)
----------------------------------------------------------------
function mod.floating_manager.install()
    if CLASS and CLASS.HudElementWorldMarkers and not mod._floating_hijack_hooked then
        mod:hook(
            CLASS.HudElementWorldMarkers,
            "event_add_world_marker_unit",
            function(func, self_hewm, marker_type, unit, callback, data)
                local heavy_check_needed = marker_type == "nameplate_party"
                    or marker_type == "nameplate_combat"
                    or marker_type == "interaction"

                if heavy_check_needed then
                    local ui_t = (Managers and Managers.time and Managers.time:time("ui")) or 0
                    if not self_hewm._rh_last_ensure_t or ui_t - self_hewm._rh_last_ensure_t > 1 then
                        self_hewm._rh_last_ensure_t = ui_t
                        _ensure_ringhud_template(self_hewm)
                    end
                end

                -- Redirect mission teammate nameplates to our RingHud template
                if _should_hijack_nameplate(marker_type, unit) then
                    data = data or {}
                    if data.player == nil then
                        data.player = _player_for_unit(unit)
                    end

                    -- Seed a composed name (slot-tinted markup) always.
                    local seeded = _compose_name_for_marker_data(data.player)
                    if seeded ~= "" then
                        data.rh_name_composed = seeded
                        data.header_text      = seeded
                    else
                        data.header_text = data.header_text or ""
                    end

                    return func(
                        self_hewm,
                        "ringhud_teammate_tile",
                        unit,
                        callback,
                        data
                    )
                end

                return func(
                    self_hewm,
                    marker_type,
                    unit,
                    callback,
                    data
                )
            end
        )

        mod._floating_hijack_hooked = true
    end

    if CLASS and CLASS.HudElementWorldMarkers and not mod._hewm_draw_markers_hooked then
        mod:hook(
            CLASS.HudElementWorldMarkers,
            "_draw_markers",
            function(func, self_hewm, dt, t, input_service, ui_renderer, render_settings)
                local markers_by_type = self_hewm._markers_by_type

                if not markers_by_type or not self_hewm:_get_camera() then
                    return func(
                        self_hewm,
                        dt,
                        t,
                        input_service,
                        ui_renderer,
                        render_settings
                    )
                end

                local has_ringhud_markers = false

                for marker_type, markers in pairs(markers_by_type) do
                    if _is_ringhud_marker_type(marker_type) and type(markers) == "table" then
                        for i = 1, #markers do
                            local marker = markers[i]

                            if marker then
                                marker._ringhud_saved_draw = marker.draw
                                marker.draw = false
                                has_ringhud_markers = true
                            end
                        end
                    end
                end

                if not has_ringhud_markers then
                    return func(
                        self_hewm,
                        dt,
                        t,
                        input_service,
                        ui_renderer,
                        render_settings
                    )
                end

                local result = func(
                    self_hewm,
                    dt,
                    t,
                    input_service,
                    ui_renderer,
                    render_settings
                )

                for marker_type, markers in pairs(markers_by_type) do
                    if _is_ringhud_marker_type(marker_type) and type(markers) == "table" then
                        for i = 1, #markers do
                            local marker = markers[i]

                            if marker then
                                local draw = marker._ringhud_saved_draw

                                marker._ringhud_saved_draw = nil
                                marker.draw = draw

                                if draw then
                                    _draw_ringhud_marker_at_fixed_layer(
                                        self_hewm,
                                        marker,
                                        ui_renderer
                                    )
                                end
                            end
                        end
                    end
                end

                return result
            end
        )

        mod._hewm_draw_markers_hooked = true
    end

    if CLASS and CLASS.HudElementWorldMarkers and not mod._hewm_update_hooked then
        if CLASS.HudElementWorldMarkers.update then
            mod:hook(
                CLASS.HudElementWorldMarkers,
                "update",
                function(func, self_hewm, dt, t, ui_renderer, render_settings, input_service, ...)
                    local hud = self_hewm._parent
                    if not hud or not hud.player_unit or not hud:player_unit() then
                        return
                    end

                    _prepass_merge_safety(self_hewm)

                    local ret = func(
                        self_hewm,
                        dt,
                        t,
                        ui_renderer,
                        render_settings,
                        input_service,
                        ...
                    )

                    _watch_resolution_and_refresh()
                    _update_ringhud_tiles(self_hewm)

                    return ret
                end
            )

            mod._hewm_update_hooked = true
        end
    end
end

-- Called by RingHud.lua HEWM init hook
function mod.floating_manager.on_hewm_ready(hewm_instance)
    mod._hewm_world_markers = hewm_instance
    _sanitize_all_ringhud_templates(hewm_instance)
    _ensure_vanilla_nameplate_buckets(hewm_instance)

    if _mode_is_floating() then
        _refresh_existing_nameplates()
    end
end

function mod.floating_manager.set_enabled(is_enabled)
    mod._floating_enabled = is_enabled == true

    if mod._floating_enabled then
        _refresh_existing_nameplates()
    end
end

-- Forces every floating tile to recompose its name on the next frame.
function mod.floating_manager.bump_names()
    local hewm = rawget(mod, "_hewm_world_markers")
    local list = hewm
        and hewm._markers_by_type
        and hewm._markers_by_type.ringhud_teammate_tile

    if type(list) ~= "table" then return end

    for i = 1, #list do
        local marker = list[i]
        if marker then
            marker._rh_name_next_refresh_at = 0
        end
    end
end

function mod.floating_manager.apply_settings(setting_id)
    if ((string.sub(setting_id, 1, 5) == "team_" and string.match(setting_id, "_off_[xy]$"))
            or (string.sub(setting_id, 1, 5) == "team_" and string.match(setting_id, "_scale$"))) then
        if _mode_is_floating() then
            local hewm = rawget(mod, "_hewm_world_markers")
            local markers = hewm and hewm._markers_by_type
            if markers then
                _remove_all_markers("ringhud_teammate_tile", markers.ringhud_teammate_tile)
            end
            _refresh_existing_nameplates()
        end
        return
    end
    if setting_id == "team_hud_mode" then
        _refresh_existing_nameplates()
    elseif setting_id == "team_tiles_scale" then
        if type(mod.recompute_tile_scalars) == "function" then
            mod.recompute_tile_scalars()
        else
            local C2 = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")

            if C2 and type(C2.recompute_tile_scalars) == "function" then
                C2.recompute_tile_scalars()
            end
        end

        if _mode_is_floating() then
            _refresh_existing_nameplates()
        end
    elseif setting_id == "team_hp_bar"
        or setting_id == "team_munitions"
        or setting_id == "team_pockets"
    then
        if _mode_is_floating() then
            _refresh_existing_nameplates()
        end
    end
end

return mod.floating_manager
