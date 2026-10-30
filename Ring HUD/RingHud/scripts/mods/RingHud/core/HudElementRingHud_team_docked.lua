-- File: RingHud/scripts/mods/RingHud/core/HudElementRingHud_team_docked.lua
local mod = get_mod("RingHud"); if not mod then return end

local UIWidget                      = require("scripts/managers/ui/ui_widget")

local W                             = mod:io_dofile("RingHud/scripts/mods/RingHud/core/RingHud_definitions_team_docked")

local U                             = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local C                             = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")

local RingHud_state_team            = mod:io_dofile("RingHud/scripts/mods/RingHud/core/RingHud_state_team")
local Apply                         = mod:io_dofile("RingHud/scripts/mods/RingHud/team/markers/apply")

local Name                          = mod.team_names or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_names")
local Status                        = mod.team_status or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_icon")

local Definitions                   = W.build_definitions()
local HudElementRingHud_team_docked = class("HudElementRingHud_team_docked", "HudElementBase")

local STATE_THROTTLE_RATE           = 1 / 30 -- ~33ms

local function _peer_id(player)
    if not player or player.__deleted then return nil end
    if type(player.peer_id) == "function" then
        return player:peer_id()
    end
    return rawget(player, "peer_id")
end

local _build_opts  = { player = nil, t = 0, force_show = false, peer_id = nil }
local _apply_opts  = { unit = nil }
local _fake_marker = { data = { rh_name_composed = nil } }

local function _opts_for(player, t, force_show)
    local o      = _build_opts
    o.player     = player
    o.t          = t
    o.force_show = force_show
    o.peer_id    = _peer_id(player)
    return o
end

local function _apply_RingHud_state_team_to_widgets(tile_w, name_w, RingHud_state_team_tbl, unit)
    if not (tile_w and RingHud_state_team_tbl) then return end

    _apply_opts.unit = unit
    Apply.apply_all(tile_w, nil, RingHud_state_team_tbl, _apply_opts)

    if name_w then
        Apply.apply_name(name_w, RingHud_state_team_tbl)
    end
end

function HudElementRingHud_team_docked:init(parent, draw_layer, start_scale)
    HudElementRingHud_team_docked.super.init(self, parent, draw_layer, start_scale, Definitions)
    self._scale = start_scale

    self._tile_widget_names = { "rh_team_tile_1", "rh_team_tile_2", "rh_team_tile_3" }
    self._name_widget_names = { "rh_team_name_1", "rh_team_name_2", "rh_team_name_3" }

    for name, w in pairs(self._widgets_by_name or {}) do
        if string.find(name, "^rh_team_") then
            w._ringhud_is_team_tile = true
        end
    end

    self._show_respawns_in_floating = false
    self._switching_any_visible     = false

    self._state_rebuild_dt_accum    = 0
end

function HudElementRingHud_team_docked:_draw_widgets(dt, t, input_service, ui_renderer, render_settings)
    local widgets = self._widgets
    if not widgets then return end

    local draw_widget = UIWidget.draw

    for i = 1, #widgets do
        local widget = widgets[i]

        if widget and widget.visible ~= false then
            draw_widget(widget, ui_renderer)
        end
    end
end

local function _hide_all_widgets(self_elem)
    local wbn = self_elem._widgets_by_name
    local twn = self_elem._tile_widget_names
    local nwn = self_elem._name_widget_names

    for i = 1, 3 do
        local tile_w = wbn[twn[i]]
        local name_w = wbn[nwn[i]]

        if tile_w then
            tile_w.visible = false
        end

        if name_w then
            name_w.visible = false
        end
    end
end

function HudElementRingHud_team_docked:update(dt, t, ui_renderer, render_settings, input_service)
    local accum = (self._state_rebuild_dt_accum or 0) + (dt or 0)

    local needs_rebuild = mod._teamhud_needs_rebuild
    local rebuild_due = needs_rebuild and (not self._rh_last_rebuild_t
        or type(t) ~= "number" or t < self._rh_last_rebuild_t
        or t - self._rh_last_rebuild_t >= 0.15)
    if accum < STATE_THROTTLE_RATE and not rebuild_due then
        self._state_rebuild_dt_accum = accum

        HudElementRingHud_team_docked.super.update(
            self,
            dt,
            t,
            ui_renderer,
            render_settings,
            input_service
        )

        return
    end

    self._state_rebuild_dt_accum = 0

    if rebuild_due then
        mod._teamhud_needs_rebuild = false
        self._rh_last_rebuild_t = t

        C = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
        W = mod:io_dofile("RingHud/scripts/mods/RingHud/core/RingHud_definitions_team_docked")

        Definitions = W.build_definitions()

        -- Release the old widget passes before replacing the scenegraph/widgets.
        -- HudElementBase.destroy only releases pass resources with a renderer.
        if self.destroy then self:destroy(ui_renderer) end
        HudElementRingHud_team_docked.super.init(
            self,
            self._parent,
            self._draw_layer,
            render_settings and render_settings.scale or self._scale,
            Definitions
        )
        self.destroyed = nil

        self._tile_widget_names = { "rh_team_tile_1", "rh_team_tile_2", "rh_team_tile_3" }
        self._name_widget_names = { "rh_team_name_1", "rh_team_name_2", "rh_team_name_3" }

        for name, w in pairs(self._widgets_by_name or {}) do
            if string.find(name, "^rh_team_") then
                w._ringhud_is_team_tile = true
            end
        end
    end

    local s               = mod._settings or {}
    local mode            = s.team_hud_mode or "team_hud_docked"
    local mode_is_docked  = mode == "team_hud_docked" or mode == "team_hud_floating_docked"

    local force_show_team = mod.show_all_hud_hotkey_active == true
        and mode ~= "team_hud_disabled"

    if mode == "team_hud_disabled" or mode == "team_hud_floating_vanilla" then
        _hide_all_widgets(self)

        self._show_respawns_in_floating = false
        self._switching_any_visible     = false

        HudElementRingHud_team_docked.super.update(
            self,
            dt,
            t,
            ui_renderer,
            render_settings,
            input_service
        )

        return
    end

    -- Floating modes: this element is only used for respawn digits.
    if not mode_is_docked then
        if mode ~= "team_hud_floating" then
            _hide_all_widgets(self)

            self._show_respawns_in_floating = false
            self._switching_any_visible     = false

            HudElementRingHud_team_docked.super.update(
                self,
                dt,
                t,
                ui_renderer,
                render_settings,
                input_service
            )

            return
        end

        local any_respawns = false
        local wbn          = self._widgets_by_name or {}
        local players      = U.sorted_teammates()

        for i = 1, 3 do
            local tile_w = wbn[self._tile_widget_names[i]]
            local name_w = wbn[self._name_widget_names[i]]

            if not tile_w or not name_w then
                goto continue
            end

            tile_w._ringhud_is_team_tile = true
            name_w._ringhud_is_team_tile = true

            local player = players[i]

            if not player or player.__deleted then
                tile_w.visible = false
                name_w.visible = false
                goto continue
            end

            local respawn_secs = Status.respawn_secs_remaining and Status.respawn_secs_remaining(player)
            if not respawn_secs or respawn_secs <= 0.01 then
                tile_w.visible = false
                name_w.visible = false
                goto continue
            end

            local unit                         = player.player_unit
            _fake_marker.data.rh_name_composed = Name.default(player)

            local ally_tbl                     = RingHud_state_team.build(
                unit,
                _fake_marker,
                _opts_for(player, t, force_show_team)
            )

            local show_this                    = ally_tbl
                and ally_tbl.status
                and ally_tbl.status.kind == "dead"
                and ally_tbl.assist
                and ally_tbl.assist.respawn_digits

            tile_w.visible                     = show_this and true or false
            name_w.visible                     = show_this and true or false

            if not show_this then
                goto continue
            end

            any_respawns = true

            _apply_RingHud_state_team_to_widgets(
                tile_w,
                name_w,
                ally_tbl,
                unit
            )

            ::continue::
        end

        self._show_respawns_in_floating = any_respawns
        self._switching_any_visible     = false

        HudElementRingHud_team_docked.super.update(
            self,
            dt,
            t,
            ui_renderer,
            render_settings,
            input_service
        )

        return
    end

    -- Docked / floating_docked: normal operation
    self._show_respawns_in_floating = false
    self._switching_any_visible     = false

    local wbn                       = self._widgets_by_name or {}
    local players                   = U.sorted_teammates()

    for i = 1, 3 do
        local tile_w = wbn[self._tile_widget_names[i]]
        local name_w = wbn[self._name_widget_names[i]]

        if not tile_w or not name_w then
            goto continue
        end

        tile_w._ringhud_is_team_tile = true
        name_w._ringhud_is_team_tile = true

        local player = players[i]

        if not player or player.__deleted then
            tile_w.visible = false
            name_w.visible = false
            goto continue
        end

        local unit = player.player_unit
        local ally_tbl = RingHud_state_team.build(
            unit,
            nil,
            _opts_for(player, t, force_show_team)
        )

        if not ally_tbl or not ally_tbl.ok then
            tile_w.visible = false
            name_w.visible = false
            goto continue
        end

        tile_w.visible = true
        name_w.visible = true

        _apply_RingHud_state_team_to_widgets(
            tile_w,
            name_w,
            ally_tbl,
            unit
        )

        ::continue::
    end

    HudElementRingHud_team_docked.super.update(
        self,
        dt,
        t,
        ui_renderer,
        render_settings,
        input_service
    )
end

function HudElementRingHud_team_docked:draw(dt, t, ui_renderer, render_settings, input_service)
    local s    = mod._settings or {}
    local mode = s.team_hud_mode or "team_hud_docked"

    if not (
            mode == "team_hud_docked"
            or mode == "team_hud_floating_docked"
        )
        and not self._show_respawns_in_floating
    then
        return
    end

    return HudElementRingHud_team_docked.super.draw(
        self,
        dt,
        t,
        ui_renderer,
        render_settings,
        input_service
    )
end

return HudElementRingHud_team_docked
