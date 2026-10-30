local mod = get_mod("scores")

local UIWorkspaceSettings = mod:original_require("scripts/settings/ui/ui_workspace_settings")
local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIFontSettings = mod:original_require("scripts/managers/ui/ui_font_settings")
local ScoreboardViewSettings = mod:io_dofile("scores/scripts/mods/scores/views/scoreboard/scoreboard_view_settings")
local FrameStyle = mod:io_dofile("scores/scripts/mods/scores/frame_style")
local base_z = 100

local scenegraph_definition = FrameStyle.scoreboard_scenegraph(UIWorkspaceSettings.screen, ScoreboardViewSettings, base_z)
scenegraph_definition.native_scoreboard_prompt = {
    vertical_alignment = "bottom",
    parent = "scoreboard",
    horizontal_alignment = "center",
    size = {520, 36},
    position = {0, 32, base_z + 250},
}

local prompt_text_style = table.clone(UIFontSettings.body)
prompt_text_style.horizontal_alignment = "center"
prompt_text_style.vertical_alignment = "center"
prompt_text_style.text_horizontal_alignment = "center"
prompt_text_style.text_vertical_alignment = "center"
prompt_text_style.text_color = {255, 205, 211, 201}
prompt_text_style.offset = {0, 0, base_z + 250}
prompt_text_style.size = {520, 36}
prompt_text_style.use_color_codes = true

local widget_definitions = {
    scoreboard = FrameStyle.scoreboard_widget_definition(UIWidget, ScoreboardViewSettings, "scoreboard", 0, base_z),
    native_scoreboard_prompt = UIWidget.create_definition({
        {
            pass_type = "text",
            value = "{#color(255,170,32)}[TAB]{#reset()} "..mod:localize("show_native_mission_stats"),
            style = prompt_text_style,
        },
    }, "native_scoreboard_prompt"),
}

local legend_inputs = {
    {
        input_action = "hotkey_menu_special_1",
        on_pressed_callback = "cb_on_save_pressed",
        display_name = "loc_scoreboard_save",
        alignment = "left_alignment"
    },
}

local ScoreboardViewDefinitions = {
    legend_inputs = legend_inputs,
    widget_definitions = widget_definitions,
    scenegraph_definition = scenegraph_definition
}

return settings("ScoreboardViewDefinitions", ScoreboardViewDefinitions)



