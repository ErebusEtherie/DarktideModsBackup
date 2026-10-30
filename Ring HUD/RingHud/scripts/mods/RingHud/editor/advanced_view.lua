-- Advanced Settings, with real RingHud player and team widget definitions,
-- rendered using simulated data. Live HUD state remains untouched.
require("scripts/ui/views/base_view")
local mod = get_mod("RingHud")
if not mod then return end
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")
local View = class("RingHudAdvancedView", "BaseView")

-- The first eight entries are rings (X, Y, radius, ellipse, rotation). The text and
-- pocketable entries after them have X/Y settings only; see row_count below.
local RINGS = {
    "toughness", "peril", "stamina", "charge", "dodge", "blitz", "talent", "ammo",
    "peril_text", "reserve_text", "clip_text", "health_text", "ability_text", "stimm", "crate",
}
-- Resolve the custom view's labels through RingHud localisation, just as DMF
-- does for the ordinary settings page. These are created once per view load.
local RING_LABELS = {
    mod:localize("advanced_ring_toughness"), mod:localize("advanced_ring_peril"),
    mod:localize("advanced_ring_stamina"), mod:localize("advanced_ring_charge"),
    mod:localize("advanced_ring_dodge"), mod:localize("advanced_ring_blitz"),
    mod:localize("advanced_ring_talent"), mod:localize("advanced_ring_ammo"),
    mod:localize("advanced_ring_peril_text"), mod:localize("advanced_ring_reserve_text"),
    mod:localize("advanced_ring_clip_text"), mod:localize("advanced_ring_health_text"),
    mod:localize("advanced_ring_ability_text"), mod:localize("advanced_ring_stimm"),
    mod:localize("advanced_ring_crate"),
}
local TEAM = { "team_health", "team_tough", "team_ammo", "team_ability", "team_name", "team_classicon", "team_statusicon",
    "team_grenade", "team_crate", "team_stimm" }
local TEAM_LABELS = {
    mod:localize("advanced_team_health"), mod:localize("advanced_team_tough"),
    mod:localize("advanced_team_ammo"), mod:localize("advanced_team_ability"),
    mod:localize("advanced_team_name"), mod:localize("advanced_team_classicon"),
    mod:localize("advanced_team_statusicon"), mod:localize("advanced_team_grenade"),
    mod:localize("advanced_team_crate"), mod:localize("advanced_team_stimm"),
}
local PANEL_W, PANEL_H = 1110, 690
-- Editor-only grid preferences; retained when the view is reopened, not saved as DMF settings.
-- Mode bits: 1 = square lines, 2 = circles, 3 = both.
local GRID_MODES = { 0, 0, 0 }
local GOLD, PALE = { 255, 255, 218, 112 }, { 255, 230, 230, 230 }
local SCENE = {
    screen = table.clone(UIWorkspaceSettings.screen),
    root = {
        parent = "screen",
        horizontal_alignment = "center",
        vertical_alignment = "center",
        size = { PANEL_W, PANEL_H },
        position = { 0, 0, 0 },
    }
}
local WIDGETS = {}

local function node(id, x, y, w, h, z)
    SCENE[id] = {
        parent = "root",
        horizontal_alignment = "center",
        vertical_alignment = "center",
        position = { x, y, z or 3 },
        size = { w, h }
    }
end
local function text_widget(id, x, y, w, h, initial, size, color)
    node(id, x, y, w, h)
    WIDGETS[id] = UIWidget.create_definition({
        {
            pass_type = "text",
            value_id = "text",
            style_id = "text",
            value = initial or "",
            style = {
                font_type = "proxima_nova_bold",
                font_size = size or 20,
                text_color = color or PALE,
                drop_shadow = true,
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center"
            }
        },
    }, id, { text = initial or "" }, { w, h })
end
local function button(id, x, y, w, h, initial, font)
    node(id, x, y, w, h)
    local text_style = { font_size = font and 24 or 17 }
    if font then text_style.font_type = font end
    WIDGETS[id] = UIWidget.create_definition(ButtonPassTemplates.terminal_button,
        id, { original_text = initial }, { w, h }, { text = text_style })
end

WIDGETS.background = UIWidget.create_definition({
    { pass_type = "rect", style = { color = { 246, 10, 12, 18 }, size = { PANEL_W, PANEL_H } } },
}, "root", nil, { PANEL_W, PANEL_H })
text_widget("heading", 0, -310, 700, 42, mod:localize("advanced_heading"), 28, GOLD)
button("btn_close", 520, -309, 62, 40, mod:localize("advanced_close"))
button("tab_rings", -240, -220, 210, 42, mod:localize("advanced_tab_rings"))
button("tab_nameplate", 0, -220, 210, 42, mod:localize("advanced_tab_nameplate"))
button("tab_docked", 240, -220, 210, 42, mod:localize("advanced_tab_docked"))
-- Icon-only, independent grid toggles: U+E108 circles and U+E107 squares.
-- The selected button frame indicates the active overlay.
button("grid_circles", -494, -220, 48, 42, "", "machine_medium")
button("grid_squares", -436, -220, 48, 42, "", "machine_medium")
text_widget("selected", 245, -135, 455, 43, "", 25, GOLD)
button("previous", 49, -135, 45, 37, "<")
button("next", 443, -135, 45, 37, ">")
text_widget("axis_label_1", 97, -82, 145, 34, mod:localize("advanced_axis_x"), 19)
text_widget("axis_label_2", 97, -25, 145, 34, mod:localize("advanced_axis_y"), 19)
text_widget("axis_label_3", 97, 32, 145, 34, mod:localize("advanced_axis_radius"), 19)
text_widget("axis_label_4", 97, 89, 145, 34, mod:localize("advanced_axis_ellipse"), 19)
text_widget("axis_label_5", 97, 146, 145, 34, mod:localize("advanced_axis_rotation"), 19)
for i = 1, 5 do
    local y = -82 + (i - 1) * 57
    button("minus_" .. i, 216, y, 48, 39, "-")
    text_widget("value_" .. i, 302, y, 124, 38, "", 23, PALE)
    button("plus_" .. i, 389, y, 48, 39, "+")
end
button("reset", 278, 211, 235, 45, mod:localize("advanced_reset_element"))
button("reset_all", -265, 250, 273, 43, mod:localize("advanced_reset_layout"))

-- Preview uses the genuine player/teammate widget definitions, not editor-drawn arcs
-- or unicode placeholders. The included fake content never reads live player state.
mod:io_dofile("RingHud/scripts/mods/RingHud/editor/real_preview").install(SCENE, WIDGETS)
-- Overlay guides share the real preview's anchors and geometry; no live HUD changes.
mod:io_dofile("RingHud/scripts/mods/RingHud/editor/preview_grid")
mod.advanced_grid.install(SCENE, WIDGETS)

local DEFINITIONS = { scenegraph_definition = SCENE, widget_definitions = WIDGETS }
local COLUMNS = { mod:localize("advanced_axis_x"), mod:localize("advanced_axis_y"), mod:localize("advanced_axis_radius"),
    mod:localize("advanced_axis_ellipse"), mod:localize("advanced_axis_rotation") }
local TEAM_COLUMNS = { mod:localize("advanced_axis_x"), mod:localize("advanced_axis_y"), mod:localize(
"advanced_axis_scale") }
local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end
-- Editable rows for a selection: team entries have X/Y/scale; rings (which have a
-- default radius) have all five rows; text and pocketable entries have X/Y only.
-- Keeping every reset and +/- path within this count ensures no radius, ellipse or
-- rotation setting is ever written for the X/Y-only entries.
local function row_count(page, ring_index)
    if page ~= 1 then return 3 end
    local radius_defaults = mod.PLAYER_RING_RADIUS_DEFAULTS
    return (radius_defaults and radius_defaults[RINGS[ring_index]] ~= nil) and 5 or 2
end
local function default_for(page, ring_index, row)
    if page ~= 1 then return row == 3 and 1 or 0 end
    if row == 3 then return mod.PLAYER_RING_RADIUS_DEFAULTS[RINGS[ring_index]] end
    return row == 4 and 1 or 0
end

function View:init(settings, context)
    View.super.init(self, DEFINITIONS, settings, context)
    self._page, self._ring, self._team = 1, 1, 1
    self._package_ids = {}
    self._preview_assets_ready = false
end

function View:_setting_ids()
    if self._page == 1 then
        local key = RINGS[self._ring]
        return "offset_" .. key .. "_x", "offset_" .. key .. "_y", "radius_" .. key, "ellipse_" .. key,
            "rotation_" .. key
    end
    local key = TEAM[self._team]
    local suffix = self._page == 3 and "_docked" or ""
    return key .. suffix .. "_off_x", key .. suffix .. "_off_y", key .. suffix .. "_scale"
end

function View:_refresh()
    local widgets = self._widgets_by_name
    local settings = mod._settings or {}
    local is_ring = self._page == 1
    local index = is_ring and self._ring or self._team
    widgets.selected.content.text = (is_ring and RING_LABELS or TEAM_LABELS)[index]
    local ids = { self:_setting_ids() }
    local rows = row_count(self._page, self._ring)
    for i = 1, 5 do
        local shown = i <= rows
        widgets["axis_label_" .. i].visible = shown
        widgets["minus_" .. i].visible = shown
        widgets["value_" .. i].visible = shown
        widgets["plus_" .. i].visible = shown
        if shown then
            local labels = is_ring and COLUMNS or TEAM_COLUMNS
            widgets["axis_label_" .. i].content.text = labels[i]
            local default = default_for(self._page, self._ring, i)
            local value = tonumber(settings[ids[i]]) or default
            local format = (is_ring and (i == 3 or i == 4)) or (not is_ring and i == 3)
            format = format and "%.2f" or "%.0f"
            widgets["value_" .. i].content.text = string.format(format, value)
        end
    end
    mod.advanced_preview.refresh(widgets, self._ui_scenegraph, self._page, index, self._preview_assets_ready)
    local grid_mode = GRID_MODES[self._page]
    widgets.grid_squares.content.hotspot.is_selected = grid_mode % 2 == 1
    widgets.grid_circles.content.hotspot.is_selected = grid_mode >= 2
    mod.advanced_grid.refresh(widgets, self._page, GRID_MODES)
    self._update_scenegraph = true
end

function View:_change_value(index, direction)
    if index > row_count(self._page, self._ring) then return end
    local ids = { self:_setting_ids() }
    local id = ids[index]
    local settings = mod._settings or {}
    local v = tonumber(settings[id]) or default_for(self._page, self._ring, index)
    local step, lo, hi = 1, -200, 200
    if self._page == 1 then
        if index == 3 then
            local limits = mod.PLAYER_RING_RADIUS_LIMITS[RINGS[self._ring]]
            lo, hi = limits[1], limits[2] -- Radius in original base pixels
        elseif index == 4 then
            step, lo, hi = 0.05, 0.4, 2
        elseif index == 5 then
            step, lo, hi = 5, -180, 180
        else
            lo, hi = -120, 120
        end
    elseif index == 3 then
        step, lo, hi = 0.05, 0.2, 3
    end
    local round_scale = 100
    v = clamp(math.floor((v + direction * step) * round_scale + 0.5) / round_scale, lo, hi)
    mod:set(id, v, true)
    self:_refresh()
end

function View:_toggle_grid(bit)
    local mode = GRID_MODES[self._page]
    -- Each symbol toggles independently (off / squares / circles / both).
    GRID_MODES[self._page] = mode % (bit * 2) >= bit and mode - bit or mode + bit
    self:_refresh()
end

function View:_set_page(index)
    self._page = index
    self:_refresh()
end

function View:_step_selection(direction)
    if self._page == 1 then
        self._ring = (self._ring - 1 + direction) % #RINGS + 1
    else
        self._team = (self._team - 1 + direction) % #TEAM + 1
    end
    self:_refresh()
end

function View:on_enter()
    View.super.on_enter(self)
    local package_manager = Managers.package
    if package_manager then
        self._package_ids[1] = package_manager:load("packages/ui/hud/weapon_counter/weapon_counter", "RingHud", nil, true)
        self._package_ids[2] = package_manager:load("packages/ui/hud/team_player_panel/team_player_panel", "RingHud", nil,
            true)
    end
    local widgets = self._widgets_by_name
    local function bind(id, fn)
        local hotspot = widgets[id].content.hotspot
        hotspot.pressed_callback = fn
        hotspot.double_click_callback = fn
    end
    bind("btn_close", function() Managers.ui:close_view(self.view_name) end)
    bind("tab_rings", function() self:_set_page(1) end)
    bind("tab_nameplate", function() self:_set_page(2) end)
    bind("tab_docked", function() self:_set_page(3) end)
    bind("grid_circles", function() self:_toggle_grid(2) end)
    bind("grid_squares", function() self:_toggle_grid(1) end)
    bind("previous", function() self:_step_selection(-1) end)
    bind("next", function() self:_step_selection(1) end)
    for i = 1, 5 do
        local row = i
        bind("minus_" .. i, function() self:_change_value(row, -1) end)
        bind("plus_" .. i, function() self:_change_value(row, 1) end)
    end
    bind("reset", function()
        local ids = { self:_setting_ids() }
        local count = row_count(self._page, self._ring)
        for i = 1, count do
            local default = default_for(self._page, self._ring, i)
            mod:set(ids[i], default, true)
        end
        self:_refresh()
    end)
    bind("reset_all", function()
        -- Restore only the advanced geometry. Original user offsets, tile sizes,
        -- team modes and other pre-existing RingHud settings are not touched.
        local settings = mod._settings or {}
        for i = 1, #RINGS do
            local key = RINGS[i]
            local ids = { "offset_" .. key .. "_x", "offset_" .. key .. "_y", "radius_" .. key, "ellipse_" .. key,
                "rotation_" .. key }
            for j = 1, row_count(1, i) do
                local default = default_for(1, i, j)
                if settings[ids[j]] ~= default then mod:set(ids[j], default, true) end
            end
        end
        for i = 1, #TEAM do
            local key = TEAM[i]
            for _, suffix in pairs({ "", "_docked" }) do
                local ids = { key .. suffix .. "_off_x", key .. suffix .. "_off_y", key .. suffix .. "_scale" }
                for j = 1, 3 do
                    local default = j == 3 and 1 or 0
                    if settings[ids[j]] ~= default then mod:set(ids[j], default, true) end
                end
            end
        end
        self:_refresh()
    end)
    self:_refresh()
end

function View:update(dt, t, input_service)
    if not self._preview_assets_ready then
        local manager = Managers.package
        if manager and not manager:is_loading("packages/ui/hud/weapon_counter/weapon_counter")
            and not manager:is_loading("packages/ui/hud/team_player_panel/team_player_panel") then
            self._preview_assets_ready = true
            self:_refresh()
        end
    end
    return View.super.update(self, dt, t, input_service)
end

function View:_handle_input(input_service, dt, t)
    if input_service and not input_service:is_null_service() and input_service:get("back") then
        Managers.ui:close_view(self.view_name)
    end
end

function View:on_exit()
    local manager = Managers.package
    if manager then
        for i = 1, #self._package_ids do
            manager:release(self._package_ids[i])
        end
    end
    self._package_ids = {}
    View.super.on_exit(self)
end

return View
