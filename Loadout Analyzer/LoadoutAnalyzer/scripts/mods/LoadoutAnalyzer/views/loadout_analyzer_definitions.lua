local mod = get_mod("LoadoutAnalyzer")

local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = mod:original_require("scripts/settings/ui/ui_workspace_settings")
local TextInputPassTemplates = mod:original_require("scripts/ui/pass_templates/text_input_pass_templates")

local WIDTH, HEIGHT = 1120, 720
local MARGIN = 24
local TITLE_HEIGHT = 56
local COLUMN_TOP = 80
local COLUMN_WIDTH = 344
local COLUMN_GAP = 16
local ROW_HEIGHT = 42
local ROW_GAP = 6
local OPTIONS_TOP = 410
local FOOTER_TOP = HEIGHT - 72
local BUTTON_HEIGHT = 48

local COLORS = {
    panel = { 245, 12, 18, 14 },
    frame = Color.terminal_frame(255, true),
    header = Color.terminal_text_header(255, true),
    body = Color.terminal_text_body(255, true),
    button = { 255, 38, 52, 38 },
    primary = { 255, 40, 110, 50 },
    danger = { 255, 140, 40, 40 },
}

local scenegraph_definition = {
    screen = UIWorkspaceSettings.screen,
    panel = {
        parent = "screen",
        horizontal_alignment = "center",
        vertical_alignment = "center",
        size = { WIDTH, HEIGHT },
        position = { 0, 0, 50 },
    },
    label_input = {
        parent = "panel",
        horizontal_alignment = "left",
        vertical_alignment = "top",
        size = { 500, BUTTON_HEIGHT },
        position = { MARGIN + 120, OPTIONS_TOP + 124, 5 },
    },
}

local function rect(color, size, offset)
    return UIWidget.create_definition({
        { pass_type = "rect", style_id = "rect", style = { color = color, size = size, offset = offset } },
    }, "panel")
end

local function label(text, font_size, color, size, offset, horizontal, vertical)
    return UIWidget.create_definition({
        {
            pass_type = "text",
            value_id = "text",
            style_id = "text",
            style = {
                font_type = "proxima_nova_bold",
                font_size = font_size,
                text_color = color,
                text_horizontal_alignment = horizontal or "left",
                text_vertical_alignment = vertical or "center",
                size = size,
                offset = offset,
            },
        },
    }, "panel", { text = text })
end

local function button(text, size, x, y, color)
    return UIWidget.create_definition({
        { pass_type = "rect", style_id = "bg", style = { color = color or COLORS.button, size = size, offset = { x, y, 1 } } },
        { pass_type = "rect", style_id = "hover", style = { color = { 0, 255, 255, 255 }, size = size, offset = { x, y, 2 } } },
        {
            pass_type = "text",
            value_id = "text",
            style_id = "text",
            style = {
                font_type = "proxima_nova_bold",
                font_size = 19,
                text_color = { 255, 255, 255, 255 },
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = size,
                offset = { x, y, 3 },
            },
        },
        { pass_type = "hotspot", content_id = "hotspot", style_id = "hotspot", style = { size = size, offset = { x, y, 4 } } },
    }, "panel", { text = text, hotspot = {} })
end

local widgets = {
    background = rect(COLORS.panel, { WIDTH, HEIGHT }, { 0, 0, 0 }),
    frame_top = rect(COLORS.frame, { WIDTH, 2 }, { 0, 0, 1 }),
    frame_bottom = rect(COLORS.frame, { WIDTH, 2 }, { 0, HEIGHT - 2, 1 }),
    frame_left = rect(COLORS.frame, { 2, HEIGHT }, { 0, 0, 1 }),
    frame_right = rect(COLORS.frame, { 2, HEIGHT }, { WIDTH - 2, 0, 1 }),
    title_line = rect(COLORS.frame, { WIDTH, 2 }, { 0, TITLE_HEIGHT, 1 }),
    title = label(mod:localize("mod_name"), 28, COLORS.header, { 700, TITLE_HEIGHT }, { MARGIN, 0, 2 }),
    close = button(mod:localize("close"), { 120, 36 }, WIDTH - 120 - MARGIN, 10, COLORS.danger),
    status = label("", 18, COLORS.body, { WIDTH - MARGIN * 2, 30 }, { MARGIN, FOOTER_TOP - 36, 2 }),
}

-- One selectable row per catalog entry, named <prefix>_<index>.
local function option_column(column, heading, entries, prefix)
    local x = MARGIN + (column - 1) * (COLUMN_WIDTH + COLUMN_GAP)
    widgets[prefix .. "_heading"] = label(heading, 20, COLORS.header, { COLUMN_WIDTH, 30 }, { x, COLUMN_TOP - 12, 2 })
    for i, entry in ipairs(entries) do
        local y = COLUMN_TOP + 22 + (i - 1) * (ROW_HEIGHT + ROW_GAP)
        widgets[prefix .. "_" .. i] = button(entry.name, { COLUMN_WIDTH, ROW_HEIGHT }, x, y)
    end
end

option_column(1, mod:localize("heading_wave"), mod.catalog.scenarios, "scenario")
option_column(2, mod:localize("heading_boost"), mod.catalog.boosts, "boost")
option_column(3, mod:localize("heading_difficulty"), mod.catalog.difficulties, "difficulty")

-- Below the Wave column's rows.
local SCENARIOS_TOP = COLUMN_TOP + 22 + #mod.catalog.scenarios * (ROW_HEIGHT + ROW_GAP)
local SCENARIOS_BUTTON_WIDTH = (COLUMN_WIDTH - ROW_GAP) / 2
widgets.scenarios_heading = label(mod:localize("heading_scenarios"), 20, COLORS.header, { COLUMN_WIDTH, 30 }, { MARGIN, SCENARIOS_TOP + 2, 2 })
widgets.scenarios_save = button(mod:localize("scenarios_save"), { SCENARIOS_BUTTON_WIDTH, ROW_HEIGHT }, MARGIN, SCENARIOS_TOP + 34)
widgets.scenarios_load = button(mod:localize("scenarios_load"), { SCENARIOS_BUTTON_WIDTH, ROW_HEIGHT }, MARGIN + SCENARIOS_BUTTON_WIDTH + ROW_GAP, SCENARIOS_TOP + 34)

widgets.coherency = button(mod:localize("coherency"), { COLUMN_WIDTH, ROW_HEIGHT }, MARGIN + COLUMN_WIDTH + COLUMN_GAP, COLUMN_TOP + 22 + #mod.catalog.boosts * (ROW_HEIGHT + ROW_GAP))

widgets.time_label = label(mod:localize("time_limit"), 20, COLORS.header, { 120, BUTTON_HEIGHT }, { MARGIN, OPTIONS_TOP, 2 })
widgets.time_down = button("-15s", { 80, BUTTON_HEIGHT }, MARGIN + 120, OPTIONS_TOP)
widgets.time_value = label("", 24, { 255, 255, 255, 255 }, { 110, BUTTON_HEIGHT }, { MARGIN + 200, OPTIONS_TOP, 2 }, "center")
widgets.time_up = button("+15s", { 80, BUTTON_HEIGHT }, MARGIN + 310, OPTIONS_TOP)
widgets.refill = button("", { 344, BUTTON_HEIGHT }, MARGIN + 120, OPTIONS_TOP + 62)
widgets.hostile = button("", { 344, BUTTON_HEIGHT }, MARGIN + 480, OPTIONS_TOP + 62)
widgets.build_state = button(mod:localize("build_state"), { 344, BUTTON_HEIGHT }, MARGIN + 480, OPTIONS_TOP)
widgets.label_title = label(mod:localize("run_label"), 20, COLORS.header, { 120, BUTTON_HEIGHT }, { MARGIN, OPTIONS_TOP + 124, 2 })
widgets.label_input = UIWidget.create_definition(TextInputPassTemplates.terminal_input_field, "label_input")

local FOOTER_BUTTON_WIDTH = 250
widgets.start = button(mod:localize("start_drill"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP, COLORS.primary)
widgets.last_report = button(mod:localize("last_report"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 270, FOOTER_TOP)
widgets.record = button("", { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 540, FOOTER_TOP)
widgets.export = button(mod:localize("export_loadouts"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 810, FOOTER_TOP)
widgets.history = button(mod:localize("load_history"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 810, OPTIONS_TOP + 124)

-- Report screen: a header, a row of tabs, then two columns. Summary has tiles above its columns.
local REPORT_TAB_TOP, REPORT_TAB_HEIGHT, REPORT_TAB_GAP = 122, 40, 8
local REPORT_BODY_TOP = REPORT_TAB_TOP + REPORT_TAB_HEIGHT + 10
local REPORT_BODY_HEIGHT = FOOTER_TOP - REPORT_BODY_TOP - 8
local REPORT_COLUMN_GAP = 24
local REPORT_COLUMN_WIDTH = (WIDTH - MARGIN * 2 - REPORT_COLUMN_GAP) / 2
local REPORT_TEXT_COLOR = { 255, 235, 235, 235 }
local TILE_HEIGHT, TILE_GAP = 104, 16
local TILE_WIDTH = (WIDTH - MARGIN * 2 - TILE_GAP * 3) / 4

local function tile(x)
    local function text(id, font_size, color, y, height)
        return {
            pass_type = "text",
            value_id = id,
            style_id = id,
            style = {
                font_type = "proxima_nova_bold",
                font_size = font_size,
                text_color = color,
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = { TILE_WIDTH, height },
                offset = { x, REPORT_BODY_TOP + y, 3 },
            },
        }
    end
    return UIWidget.create_definition({
        { pass_type = "rect", style_id = "bg", style = { color = COLORS.button, size = { TILE_WIDTH, TILE_HEIGHT }, offset = { x, REPORT_BODY_TOP, 1 } } },
        text("label_text", 18, COLORS.body, 6, 24),
        text("value_text", 36, { 255, 255, 255, 255 }, 30, 44),
        text("change_text", 18, COLORS.body, 74, 24),
    }, "panel", { label_text = "", value_text = "", change_text = "" })
end

widgets.report_header = label("", 22, COLORS.header, { WIDTH - MARGIN * 2, 28 }, { MARGIN, TITLE_HEIGHT + 6, 2 })
widgets.report_result = label("", 20, COLORS.body, { WIDTH - MARGIN * 2, 28 }, { MARGIN, TITLE_HEIGHT + 34, 2 })
local report_tabs = mod.catalog.report_tabs
local REPORT_TAB_WIDTH = (WIDTH - MARGIN * 2 - REPORT_TAB_GAP * (#report_tabs - 1)) / #report_tabs
for i, tab in ipairs(report_tabs) do
    widgets["report_tab_" .. tab.id] = button(tab.name, { REPORT_TAB_WIDTH, REPORT_TAB_HEIGHT }, MARGIN + (i - 1) * (REPORT_TAB_WIDTH + REPORT_TAB_GAP), REPORT_TAB_TOP)
end
for i = 1, 4 do
    widgets["summary_tile_" .. i] = tile(MARGIN + (i - 1) * (TILE_WIDTH + TILE_GAP))
end
local SUMMARY_TOP = REPORT_BODY_TOP + TILE_HEIGHT + 12
local SUMMARY_HEIGHT = FOOTER_TOP - SUMMARY_TOP - 8
local RIGHT_COLUMN_X = MARGIN + REPORT_COLUMN_WIDTH + REPORT_COLUMN_GAP
widgets.summary_left = label("", 22, REPORT_TEXT_COLOR, { REPORT_COLUMN_WIDTH, SUMMARY_HEIGHT }, { MARGIN, SUMMARY_TOP, 2 }, "left", "top")
widgets.summary_right = label("", 22, REPORT_TEXT_COLOR, { REPORT_COLUMN_WIDTH, SUMMARY_HEIGHT }, { RIGHT_COLUMN_X, SUMMARY_TOP, 2 }, "left", "top")
widgets.detail_left = label("", 22, REPORT_TEXT_COLOR, { REPORT_COLUMN_WIDTH, REPORT_BODY_HEIGHT }, { MARGIN, REPORT_BODY_TOP, 2 }, "left", "top")
widgets.detail_right = label("", 22, REPORT_TEXT_COLOR, { REPORT_COLUMN_WIDTH, REPORT_BODY_HEIGHT }, { RIGHT_COLUMN_X, REPORT_BODY_TOP, 2 }, "left", "top")
widgets.back = button(mod:localize("back"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP)
widgets.run_again = button(mod:localize("run_again"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, WIDTH - FOOTER_BUTTON_WIDTH - MARGIN, FOOTER_TOP, COLORS.primary)

-- Build State screen: a page of rows, each with its own stepper.
local STATE_ROWS, STATE_TOP, STATE_ROW_HEIGHT = 9, 70, 58
for i = 1, STATE_ROWS do
    local y = STATE_TOP + (i - 1) * STATE_ROW_HEIGHT
    widgets["state_label_" .. i] = label("", 20, COLORS.body, { 640, BUTTON_HEIGHT }, { MARGIN, y, 2 })
    widgets["state_minus_" .. i] = button("-", { 70, BUTTON_HEIGHT }, MARGIN + 660, y)
    widgets["state_value_" .. i] = label("", 24, { 255, 255, 255, 255 }, { 130, BUTTON_HEIGHT }, { MARGIN + 740, y, 2 }, "center")
    widgets["state_plus_" .. i] = button("+", { 70, BUTTON_HEIGHT }, MARGIN + 880, y)
end
widgets.state_status = label("", 18, COLORS.body, { WIDTH - MARGIN * 2, 30 }, { MARGIN, FOOTER_TOP - 36, 2 })
widgets.state_back = button(mod:localize("back"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP)
widgets.state_prev = button(mod:localize("previous_page"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 540, FOOTER_TOP)
widgets.state_next = button(mod:localize("next_page"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 810, FOOTER_TOP)

-- History screen: a page of saved runs, each row opening its report.
local HISTORY_ROWS, HISTORY_TOP, HISTORY_ROW_HEIGHT = 9, 70, 58
for i = 1, HISTORY_ROWS do
    widgets["history_row_" .. i] = button("", { WIDTH - MARGIN * 2, BUTTON_HEIGHT }, MARGIN, HISTORY_TOP + (i - 1) * HISTORY_ROW_HEIGHT)
end
widgets.history_status = label("", 18, COLORS.body, { WIDTH - MARGIN * 2, 30 }, { MARGIN, FOOTER_TOP - 36, 2 })
widgets.history_back = button(mod:localize("back"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP)
widgets.history_prev = button(mod:localize("previous_page"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 540, FOOTER_TOP)
widgets.history_next = button(mod:localize("next_page"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 810, FOOTER_TOP)

-- Save Scenario window, drawn alone in the panel.
local SAVE_WIDTH, SAVE_HEIGHT = 1000, 320
local SAVE_X, SAVE_Y = (WIDTH - SAVE_WIDTH) / 2, 170
local SAVE_INNER = SAVE_WIDTH - MARGIN * 2
widgets.saved_frame_top = rect(COLORS.frame, { SAVE_WIDTH, 2 }, { SAVE_X, SAVE_Y, 1 })
widgets.saved_frame_bottom = rect(COLORS.frame, { SAVE_WIDTH, 2 }, { SAVE_X, SAVE_Y + SAVE_HEIGHT - 2, 1 })
widgets.saved_frame_left = rect(COLORS.frame, { 2, SAVE_HEIGHT }, { SAVE_X, SAVE_Y, 1 })
widgets.saved_frame_right = rect(COLORS.frame, { 2, SAVE_HEIGHT }, { SAVE_X + SAVE_WIDTH - 2, SAVE_Y, 1 })
widgets.saved_title = label(mod:localize("scenarios_save_title"), 24, COLORS.header, { SAVE_INNER, 30 }, { SAVE_X + MARGIN, SAVE_Y + 14, 2 })
widgets.saved_note = label(mod:localize("scenarios_note"), 18, COLORS.body, { SAVE_INNER, 26 }, { SAVE_X + MARGIN, SAVE_Y + 56, 2 })
widgets.saved_note_list = label(mod:localize("scenarios_note_list"), 18, COLORS.body, { SAVE_INNER, 26 }, { SAVE_X + MARGIN, SAVE_Y + 82, 2 })
widgets.saved_name_label = label(mod:localize("scenarios_name"), 20, COLORS.header, { 120, BUTTON_HEIGHT }, { SAVE_X + MARGIN, SAVE_Y + 128, 2 })
scenegraph_definition.saved_name_input = {
    parent = "panel",
    horizontal_alignment = "left",
    vertical_alignment = "top",
    size = { SAVE_INNER - 120, BUTTON_HEIGHT },
    position = { SAVE_X + MARGIN + 120, SAVE_Y + 128, 5 },
}
widgets.saved_name_input = UIWidget.create_definition(TextInputPassTemplates.terminal_input_field, "saved_name_input")
widgets.saved_message = label("", 18, COLORS.body, { SAVE_INNER, 30 }, { SAVE_X + MARGIN, SAVE_Y + 188, 2 })
widgets.saved_confirm = button(mod:localize("scenarios_save"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, SAVE_X + MARGIN, SAVE_Y + SAVE_HEIGHT - MARGIN - BUTTON_HEIGHT, COLORS.primary)
widgets.saved_cancel = button(mod:localize("cancel"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, SAVE_X + MARGIN + 270, SAVE_Y + SAVE_HEIGHT - MARGIN - BUTTON_HEIGHT)

-- Load Scenario screen: laid out like History.
for i = 1, HISTORY_ROWS do
    widgets["saved_list_row_" .. i] = button("", { WIDTH - MARGIN * 2, BUTTON_HEIGHT }, MARGIN, HISTORY_TOP + (i - 1) * HISTORY_ROW_HEIGHT)
end
widgets.saved_list_status = label("", 18, COLORS.body, { WIDTH - MARGIN * 2, 30 }, { MARGIN, FOOTER_TOP - 36, 2 })
widgets.saved_list_back = button(mod:localize("back"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP)
widgets.saved_list_prev = button(mod:localize("previous_page"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 540, FOOTER_TOP)
widgets.saved_list_next = button(mod:localize("next_page"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 810, FOOTER_TOP)

-- Custom Wave screen: a tab per enemy group over two columns of steppers.
local WAVE_TAB_TOP, WAVE_TAB_HEIGHT, WAVE_TAB_GAP = 70, 40, 8
local WAVE_ROW_TOP = WAVE_TAB_TOP + WAVE_TAB_HEIGHT + 16
local WAVE_ROWS_PER_COLUMN, WAVE_ROW_HEIGHT = 6, 60
local WAVE_COLUMN_GAP = 24
local WAVE_COLUMN_WIDTH = (WIDTH - MARGIN * 2 - WAVE_COLUMN_GAP) / 2
local WAVE_LABEL_WIDTH, WAVE_STEP_WIDTH, WAVE_VALUE_WIDTH, WAVE_STEP_GAP = 270, 44, 54, 4
local wave_groups = mod.catalog.wave_groups
local WAVE_TAB_WIDTH = (WIDTH - MARGIN * 2 - WAVE_TAB_GAP * (#wave_groups - 1)) / #wave_groups
for i, group in ipairs(wave_groups) do
    widgets["wave_tab_" .. group.id] = button(group.name, { WAVE_TAB_WIDTH, WAVE_TAB_HEIGHT }, MARGIN + (i - 1) * (WAVE_TAB_WIDTH + WAVE_TAB_GAP), WAVE_TAB_TOP)
end
for slot = 1, WAVE_ROWS_PER_COLUMN * 2 do
    local column = slot > WAVE_ROWS_PER_COLUMN and 1 or 0
    local x = MARGIN + column * (WAVE_COLUMN_WIDTH + WAVE_COLUMN_GAP)
    local y = WAVE_ROW_TOP + ((slot - 1) % WAVE_ROWS_PER_COLUMN) * WAVE_ROW_HEIGHT
    local controls_x = x + WAVE_LABEL_WIDTH
    local step = WAVE_STEP_WIDTH + WAVE_STEP_GAP
    widgets["wave_label_" .. slot] = label("", 18, COLORS.body, { WAVE_LABEL_WIDTH - 6, BUTTON_HEIGHT }, { x, y, 2 })
    widgets["wave_minus5_" .. slot] = button("-5", { WAVE_STEP_WIDTH, BUTTON_HEIGHT }, controls_x, y)
    widgets["wave_minus_" .. slot] = button("-", { WAVE_STEP_WIDTH, BUTTON_HEIGHT }, controls_x + step, y)
    widgets["wave_value_" .. slot] = label("", 22, { 255, 255, 255, 255 }, { WAVE_VALUE_WIDTH, BUTTON_HEIGHT }, { controls_x + step * 2, y, 2 }, "center")
    widgets["wave_plus_" .. slot] = button("+", { WAVE_STEP_WIDTH, BUTTON_HEIGHT }, controls_x + step * 2 + WAVE_VALUE_WIDTH, y)
    widgets["wave_plus5_" .. slot] = button("+5", { WAVE_STEP_WIDTH, BUTTON_HEIGHT }, controls_x + step * 3 + WAVE_VALUE_WIDTH, y)
    widgets["wave_toggle_" .. slot] = button("", { step * 3 + WAVE_VALUE_WIDTH + WAVE_STEP_WIDTH - WAVE_STEP_GAP, BUTTON_HEIGHT }, controls_x, y)
end
widgets.wave_status = label("", 18, COLORS.body, { WIDTH - MARGIN * 2, 30 }, { MARGIN, FOOTER_TOP - 36, 2 })
widgets.wave_back = button(mod:localize("back"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP)
widgets.wave_clear = button(mod:localize("wave_clear"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN + 270, FOOTER_TOP)

-- Coherency screen: a tab per partner over a row of auras per class.
local COHERENCY_TAB_TOP, COHERENCY_TAB_HEIGHT, COHERENCY_GAP = 70, 40, 8
local COHERENCY_ROW_TOP, COHERENCY_ROW_HEIGHT = COHERENCY_TAB_TOP + COHERENCY_TAB_HEIGHT + 16, 58
local COHERENCY_LABEL_WIDTH = 150
local COHERENCY_BUTTON_WIDTH = (WIDTH - MARGIN * 2 - COHERENCY_LABEL_WIDTH - COHERENCY_GAP * 2) / 3
local num_partners = mod.coherency_num_partners()
local COHERENCY_TAB_WIDTH = (WIDTH - MARGIN * 2 - COHERENCY_GAP * (num_partners - 1)) / num_partners
for slot = 1, num_partners do
    widgets["coherency_tab_" .. slot] = button(mod:localize("partner", slot), { COHERENCY_TAB_WIDTH, COHERENCY_TAB_HEIGHT }, MARGIN + (slot - 1) * (COHERENCY_TAB_WIDTH + COHERENCY_GAP), COHERENCY_TAB_TOP)
end
local function coherency_x(column)
    return MARGIN + COHERENCY_LABEL_WIDTH + (column - 1) * (COHERENCY_BUTTON_WIDTH + COHERENCY_GAP)
end
widgets.coherency_off = button(mod:localize("off"), { COHERENCY_BUTTON_WIDTH, BUTTON_HEIGHT }, coherency_x(1), COHERENCY_ROW_TOP)
for row, group in ipairs(mod.catalog.coherency_groups) do
    local y = COHERENCY_ROW_TOP + row * COHERENCY_ROW_HEIGHT
    widgets["coherency_class_" .. row] = label(group.name, 20, COLORS.header, { COHERENCY_LABEL_WIDTH, BUTTON_HEIGHT }, { MARGIN, y, 2 })
    for column, aura in ipairs(group.auras) do
        widgets["coherency_aura_" .. aura.id] = button(aura.name, { COHERENCY_BUTTON_WIDTH, BUTTON_HEIGHT }, coherency_x(column), y)
    end
end
widgets.coherency_status = label("", 18, COLORS.body, { WIDTH - MARGIN * 2, 30 }, { MARGIN, FOOTER_TOP - 36, 2 })
widgets.coherency_back = button(mod:localize("back"), { FOOTER_BUTTON_WIDTH, BUTTON_HEIGHT }, MARGIN, FOOTER_TOP)

return {
    scenegraph_definition = scenegraph_definition,
    widget_definitions = widgets,
    state_rows = STATE_ROWS,
    history_rows = HISTORY_ROWS,
    scenario_rows = HISTORY_ROWS,
    wave_rows_per_column = WAVE_ROWS_PER_COLUMN,
}
