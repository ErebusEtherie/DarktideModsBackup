local mod = get_mod("LoadoutAnalyzer")

local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")

-- Draws the drill timer from mod.drill_hud.
local definitions = {
    scenegraph_definition = {
        screen = UIWorkspaceSettings.screen,
        la_timer = {
            parent = "screen",
            size = { 700, 90 },
            vertical_alignment = "top",
            horizontal_alignment = "center",
            position = { 0, 90, 300 },
        },
    },
    widget_definitions = {
        timer = UIWidget.create_definition({
            {
                pass_type = "text",
                value = "",
                value_id = "text",
                style_id = "text",
                style = {
                    font_type = "machine_medium",
                    font_size = 32,
                    drop_shadow = true,
                    text_vertical_alignment = "center",
                    text_horizontal_alignment = "center",
                    text_color = { 255, 255, 255, 255 },
                },
            },
        }, "la_timer"),
    },
}

local HudElementLoadoutAnalyzer = class("HudElementLoadoutAnalyzer", "HudElementBase")

HudElementLoadoutAnalyzer.init = function (self, parent, draw_layer, start_scale)
    HudElementLoadoutAnalyzer.super.init(self, parent, draw_layer, start_scale, definitions)
end

local function show(widget, text)
    widget.visible = text ~= nil
    widget.content.text = text or ""
end

HudElementLoadoutAnalyzer.update = function (self, dt, t, ui_renderer, render_settings, input_service)
    HudElementLoadoutAnalyzer.super.update(self, dt, t, ui_renderer, render_settings, input_service)

    local hud = mod.drill_hud
    show(self._widgets_by_name.timer, hud and hud.timer_text)
end

return HudElementLoadoutAnalyzer
