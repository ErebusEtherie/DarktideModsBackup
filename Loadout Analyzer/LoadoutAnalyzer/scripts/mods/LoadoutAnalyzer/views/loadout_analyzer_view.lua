local mod = get_mod("LoadoutAnalyzer")

local TIME_LIMITS = mod.catalog.time_limits
local MAX_LABEL_LENGTH = 40
local MAX_SCENARIO_NAME_LENGTH = 32
-- The report opens the moment a drill ends, usually mid-attack, and clicks meant for the
-- enemy must not press its buttons. Esc and the open key still work.
local REPORT_CLICK_DELAY = 1.5
local SELECTED_COLOR = { 255, 150, 110, 20 }
local UNSELECTED_COLOR = { 255, 38, 52, 38 }

local OPTION_GROUPS = {
    { prefix = "scenario", setting = "drill_scenario", entries = mod.catalog.scenarios },
    { prefix = "boost", setting = "drill_boost", entries = mod.catalog.boosts },
    { prefix = "difficulty", setting = "drill_difficulty", entries = mod.catalog.difficulties },
}

local SETUP_WIDGETS = {
    "time_label", "time_down", "time_value", "time_up", "refill", "hostile", "label_title", "label_input",
    "start", "last_report", "history", "record", "export", "status", "build_state", "coherency",
    "scenario_heading", "boost_heading", "difficulty_heading", "scenarios_heading", "scenarios_save", "scenarios_load",
}
for _, group in ipairs(OPTION_GROUPS) do
    for i = 1, #group.entries do
        SETUP_WIDGETS[#SETUP_WIDGETS + 1] = group.prefix .. "_" .. i
    end
end
local REPORT_WIDGETS = { "report_header", "report_result", "back", "run_again" }
local REPORT_TAB_WIDGETS = {}
for _, tab in ipairs(mod.catalog.report_tabs) do
    REPORT_TAB_WIDGETS[#REPORT_TAB_WIDGETS + 1] = "report_tab_" .. tab.id
end
local SUMMARY_WIDGETS = { "summary_left", "summary_right", "summary_tile_1", "summary_tile_2", "summary_tile_3", "summary_tile_4" }
local DETAIL_WIDGETS = { "detail_left", "detail_right" }
local STATE_NAV_WIDGETS = { "state_status", "state_back", "state_prev", "state_next" }
local HISTORY_NAV_WIDGETS = { "history_status", "history_back", "history_prev", "history_next" }

local SCENARIO_SAVE_WIDGETS = {
    "saved_frame_top", "saved_frame_bottom", "saved_frame_left", "saved_frame_right", "saved_title", "saved_note", "saved_note_list",
    "saved_name_label", "saved_name_input", "saved_message", "saved_confirm", "saved_cancel",
}
local SCENARIO_LIST_NAV_WIDGETS = { "saved_list_status", "saved_list_back", "saved_list_prev", "saved_list_next" }

local WAVE_NAV_WIDGETS = { "wave_status", "wave_back", "wave_clear" }
local WAVE_TAB_WIDGETS = {}
for _, group in ipairs(mod.catalog.wave_groups) do
    WAVE_TAB_WIDGETS[#WAVE_TAB_WIDGETS + 1] = "wave_tab_" .. group.id
end
local WAVE_STEPS = { minus5 = -5, minus = -1, plus = 1, plus5 = 5 }

local COHERENCY_WIDGETS = { "coherency_status", "coherency_back", "coherency_off" }
for slot = 1, mod.coherency_num_partners() do
    COHERENCY_WIDGETS[#COHERENCY_WIDGETS + 1] = "coherency_tab_" .. slot
end
for row, group in ipairs(mod.catalog.coherency_groups) do
    COHERENCY_WIDGETS[#COHERENCY_WIDGETS + 1] = "coherency_class_" .. row
    for _, aura in ipairs(group.auras) do
        COHERENCY_WIDGETS[#COHERENCY_WIDGETS + 1] = "coherency_aura_" .. aura.id
    end
end

local LoadoutAnalyzerView = class("LoadoutAnalyzerView", "BaseView")

function LoadoutAnalyzerView:init(settings, context)
    mod.catalog_localize()
    local definitions = mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/views/loadout_analyzer_definitions")
    LoadoutAnalyzerView.super.init(self, definitions, settings, context)
    self.definitions_state_rows = definitions.state_rows
    self._wave_rows_per_column = definitions.wave_rows_per_column
    self._history_rows = definitions.history_rows
    self._scenario_rows = definitions.scenario_rows
end

function LoadoutAnalyzerView:on_enter()
    LoadoutAnalyzerView.super.on_enter(self)
    self._allow_close_hotkey = true
    mod.dlog("window opened")
    mod.guard("view on_enter", self._setup_on_enter, self)
end

function LoadoutAnalyzerView:_setup_on_enter()
    local field = self._widgets_by_name.label_input.content
    field.input_text = mod.drill_settings().label
    field.caret_position = Utf8.string_length(field.input_text) + 1
    field.max_length = MAX_LABEL_LENGTH
    field.placeholder_text = mod:localize("run_label_placeholder")
    field.virtual_keyboard_title = mod:localize("run_label")

    local name_field = self._widgets_by_name.saved_name_input.content
    name_field.max_length = MAX_SCENARIO_NAME_LENGTH
    name_field.placeholder_text = mod:localize("scenarios_name_placeholder")
    name_field.virtual_keyboard_title = mod:localize("scenarios_name")

    if mod.drill_report_requested() then
        self._clicks_allowed_t = Managers.time:time("main") + REPORT_CLICK_DELAY
        self:_show_screen("report")
    else
        self:_show_screen("setup")
    end
end

function LoadoutAnalyzerView:on_exit()
    mod.dlog("window closed")
    mod.guard("view on_exit", self._commit_label, self)
    LoadoutAnalyzerView.super.on_exit(self)
end

-- Lets the open/close key type into a text field instead of closing the window.
function LoadoutAnalyzerView:is_writing()
    local widgets = self._widgets_by_name
    return widgets.label_input.content.is_writing or widgets.saved_name_input.content.is_writing
end

function LoadoutAnalyzerView:_set_visible(names, visible)
    for _, name in ipairs(names) do
        local widget = self._widgets_by_name[name]
        widget.visible = visible
        local hotspot = widget.content.hotspot
        if hotspot then
            hotspot.disabled = not visible
            -- Stale on hidden widgets, and would fire the moment they are shown again.
            hotspot.on_pressed = false
        end
    end
end

function LoadoutAnalyzerView:_state_row_widgets(i)
    return { "state_label_" .. i, "state_minus_" .. i, "state_value_" .. i, "state_plus_" .. i }
end

function LoadoutAnalyzerView:_refresh_state()
    local widgets = self._widgets_by_name
    local per_page = self.definitions_state_rows
    local rows = self._state_rows or {}
    local num_pages = math.max(1, math.ceil(#rows / per_page))
    self._state_page = math.max(1, math.min(self._state_page, num_pages))
    for i = 1, per_page do
        local row = rows[(self._state_page - 1) * per_page + i]
        self:_set_visible(self:_state_row_widgets(i), row ~= nil)
        if row then
            widgets["state_label_" .. i].content.text = row.label
            widgets["state_value_" .. i].content.text = row.text and row.text(row.value)
                or tostring(row.value) .. (row.suffix or "") .. (row.suffix and "" or (" / " .. row.max))
        end
    end
    self:_set_visible({ "state_prev" }, self._state_page > 1)
    self:_set_visible({ "state_next" }, self._state_page < num_pages)
    if self._screen == "havoc" then
        widgets.state_status.content.text = mod:localize("state_havoc_status", self._state_page, num_pages)
    elseif not self._state_rows then
        widgets.state_status.content.text = mod:localize("state_no_player")
    elseif #rows == 0 then
        widgets.state_status.content.text = mod:localize("state_no_rows")
    else
        widgets.state_status.content.text = mod:localize("state_status", self._state_page, num_pages)
    end
end

function LoadoutAnalyzerView:_update_state()
    local rows = self._state_rows or {}
    for i = 1, self.definitions_state_rows do
        local row = rows[(self._state_page - 1) * self.definitions_state_rows + i]
        if row then
            local change = self:_pressed("state_minus_" .. i) and -row.step or self:_pressed("state_plus_" .. i) and row.step
            if change then
                row.value = math.max(row.min, math.min(row.max, row.value + change))
                if self._screen == "havoc" then
                    mod.havoc_set(row.key, row.value)
                else
                    mod.build_state_set(row.key, row.value)
                end
                self:_refresh_state()
            end
        end
    end
    if self:_pressed("state_back") then
        self:_show_screen("setup")
    elseif self:_pressed("state_prev") then
        self._state_page = self._state_page - 1
        self:_refresh_state()
    elseif self:_pressed("state_next") then
        self._state_page = self._state_page + 1
        self:_refresh_state()
    end
end

function LoadoutAnalyzerView:_wave_slot_widgets(slot)
    local names = { "wave_label_" .. slot, "wave_value_" .. slot, "wave_toggle_" .. slot }
    for step in pairs(WAVE_STEPS) do names[#names + 1] = "wave_" .. step .. "_" .. slot end
    return names
end

function LoadoutAnalyzerView:_hide_wave_rows()
    for slot = 1, self._wave_rows_per_column * 2 do
        self:_set_visible(self:_wave_slot_widgets(slot), false)
    end
end

-- The group's enemies split evenly over the two columns: { [slot] = enemy }.
function LoadoutAnalyzerView:_wave_slots()
    local slots = {}
    local group_enemies = self._wave_group.enemies
    local left = math.ceil(#group_enemies / 2)
    for i, enemy in ipairs(group_enemies) do
        slots[i <= left and i or self._wave_rows_per_column + i - left] = enemy
    end
    return slots
end

function LoadoutAnalyzerView:_refresh_wave()
    local widgets = self._widgets_by_name
    for _, group in ipairs(mod.catalog.wave_groups) do
        local widget = widgets["wave_tab_" .. group.id]
        local count = mod.wave_group_count(group)
        widget.content.text = count > 0 and string.format("%s (%d)", group.name, count) or group.name
        widget.style.bg.color = group == self._wave_group and SELECTED_COLOR or UNSELECTED_COLOR
    end
    self:_hide_wave_rows()
    for slot, enemy in pairs(self:_wave_slots()) do
        local count = mod.wave_count(enemy.breed)
        self:_set_visible({ "wave_label_" .. slot }, true)
        widgets["wave_label_" .. slot].content.text = mod.wave_row_label(enemy)
        if enemy.boss then
            local toggle = widgets["wave_toggle_" .. slot]
            self:_set_visible({ "wave_toggle_" .. slot }, true)
            toggle.content.text = mod:localize(count > 0 and "on" or "off")
            toggle.style.bg.color = count > 0 and SELECTED_COLOR or UNSELECTED_COLOR
        else
            self:_set_visible({ "wave_value_" .. slot }, true)
            for step in pairs(WAVE_STEPS) do self:_set_visible({ "wave_" .. step .. "_" .. slot }, true) end
            widgets["wave_value_" .. slot].content.text = tostring(count)
        end
    end
    local limits = mod.catalog.wave_limits
    widgets.wave_status.content.text = self._wave_message or mod:localize("wave_status",
        mod.wave_total(), limits.total, limits.per_enemy)
end

function LoadoutAnalyzerView:_update_wave()
    if self:_pressed("wave_back") then
        self:_show_screen("setup")
        return
    elseif self:_pressed("wave_clear") then
        mod.wave_clear()
        self._wave_message = nil
        self:_refresh_wave()
        return
    end
    for _, group in ipairs(mod.catalog.wave_groups) do
        if self:_pressed("wave_tab_" .. group.id) then
            self._wave_group = group
            self._wave_message = nil
            self:_refresh_wave()
            return
        end
    end
    for slot, enemy in pairs(self:_wave_slots()) do
        local change
        if enemy.boss then
            if self:_pressed("wave_toggle_" .. slot) then change = mod.wave_count(enemy.breed) > 0 and -1 or 1 end
        else
            for step, amount in pairs(WAVE_STEPS) do
                if self:_pressed("wave_" .. step .. "_" .. slot) then change = amount end
            end
        end
        if change then
            local before = mod.wave_count(enemy.breed)
            local after = mod.wave_change(enemy, change)
            local full = change > 0 and mod.wave_total() >= mod.catalog.wave_limits.total and after < before + change
            self._wave_message = full and mod:localize("wave_full", mod.catalog.wave_limits.total) or nil
            self:_refresh_wave()
            return
        end
    end
end

function LoadoutAnalyzerView:_refresh_coherency()
    local widgets = self._widgets_by_name
    for slot = 1, mod.coherency_num_partners() do
        widgets["coherency_tab_" .. slot].style.bg.color = slot == self._coherency_slot and SELECTED_COLOR or UNSELECTED_COLOR
    end
    local chosen = mod.coherency_partner(self._coherency_slot)
    widgets.coherency_off.style.bg.color = chosen and UNSELECTED_COLOR or SELECTED_COLOR
    for _, group in ipairs(mod.catalog.coherency_groups) do
        for _, aura in ipairs(group.auras) do
            widgets["coherency_aura_" .. aura.id].style.bg.color = aura == chosen and SELECTED_COLOR or UNSELECTED_COLOR
        end
    end
end

function LoadoutAnalyzerView:_update_coherency()
    if self:_pressed("coherency_back") then
        self:_show_screen("setup")
        return
    end
    for slot = 1, mod.coherency_num_partners() do
        if self:_pressed("coherency_tab_" .. slot) then
            self._coherency_slot = slot
            self:_refresh_coherency()
        end
    end
    if self:_pressed("coherency_off") then
        mod.coherency_set(self._coherency_slot, "off")
        self:_refresh_coherency()
    end
    for _, group in ipairs(mod.catalog.coherency_groups) do
        for _, aura in ipairs(group.auras) do
            if self:_pressed("coherency_aura_" .. aura.id) then
                mod.coherency_set(self._coherency_slot, aura.id)
                self:_refresh_coherency()
            end
        end
    end
end

function LoadoutAnalyzerView:_refresh_report()
    local widgets = self._widgets_by_name
    local report = self._history_report or mod.report_last_pages()
    local tab_id = self._report_tab
    -- A saved run is only there to read, and a recording can't be started over.
    self:_set_visible({ "run_again" }, not self._history_report and (not report or report.is_drill))
    self:_set_visible(SUMMARY_WIDGETS, report ~= nil and tab_id == "summary")
    self:_set_visible(DETAIL_WIDGETS, report ~= nil and tab_id ~= "summary")
    for _, tab in ipairs(mod.catalog.report_tabs) do
        local name = "report_tab_" .. tab.id
        self:_set_visible({ name }, report ~= nil and report[tab.id] ~= nil)
        widgets[name].style.bg.color = tab.id == tab_id and SELECTED_COLOR or UNSELECTED_COLOR
    end
    if not report then
        widgets.report_header.content.text = mod:localize("no_report")
        widgets.report_result.content.text = ""
        return
    end
    widgets.report_header.content.text = report.header
    widgets.report_result.content.text = report.result
    local page = report[tab_id]
    if tab_id == "summary" then
        widgets.summary_left.content.text = page.left
        widgets.summary_right.content.text = page.right
        for i, tile in ipairs(report.tiles) do
            local content = widgets["summary_tile_" .. i].content
            content.label_text, content.value_text, content.change_text = tile.label, tile.value, tile.change
        end
    else
        widgets.detail_left.content.text = page.left
        widgets.detail_right.content.text = page.right
    end
end

function LoadoutAnalyzerView:_update_report()
    if self:_pressed("back") then
        local from_history = self._history_report ~= nil
        self._history_report = nil
        self:_show_screen(from_history and "history" or "setup")
    elseif self:_pressed("run_again") then
        self:_start_drill()
    else
        for _, tab in ipairs(mod.catalog.report_tabs) do
            if self:_pressed("report_tab_" .. tab.id) then
                self._report_tab = tab.id
                self:_refresh_report()
            end
        end
    end
end

function LoadoutAnalyzerView:_history_row_names()
    local names = {}
    for i = 1, self._history_rows do names[i] = "history_row_" .. i end
    return names
end

function LoadoutAnalyzerView:_refresh_history(message)
    local widgets = self._widgets_by_name
    local per_page = self._history_rows
    local entries, total = mod.history_page(self._history_page, per_page)
    local num_pages = math.max(1, math.ceil(total / per_page))
    if self._history_page > num_pages then
        -- Files that dropped out of the list can leave this page empty.
        self._history_page = num_pages
        entries, total = mod.history_page(self._history_page, per_page)
    end
    self._history_entries = entries
    self:_set_visible(self:_history_row_names(), false)
    for i, entry in ipairs(entries) do
        self:_set_visible({ "history_row_" .. i }, true)
        widgets["history_row_" .. i].content.text = mod.report_row(entry)
    end
    self:_set_visible({ "history_prev" }, self._history_page > 1)
    self:_set_visible({ "history_next" }, self._history_page < num_pages)
    widgets.history_status.content.text = message
        or (total == 0 and mod:localize("history_empty") or mod:localize("history_status", self._history_page, num_pages, total))
end

function LoadoutAnalyzerView:_update_history()
    if self:_pressed("history_back") then
        self:_show_screen("setup")
        return
    elseif self:_pressed("history_prev") then
        self._history_page = self._history_page - 1
        self:_refresh_history()
        return
    elseif self:_pressed("history_next") then
        self._history_page = self._history_page + 1
        self:_refresh_history()
        return
    end
    for i, entry in ipairs(self._history_entries) do
        if self:_pressed("history_row_" .. i) then
            local run = mod.history_load(entry)
            if run then
                self._history_report = mod.report_pages(run)
                self:_show_screen("report")
            else
                self:_refresh_history(mod:localize("history_read_failed"))
            end
            return
        end
    end
end

function LoadoutAnalyzerView:_scenario_row_names()
    local names = {}
    for i = 1, self._scenario_rows do names[i] = "saved_list_row_" .. i end
    return names
end

function LoadoutAnalyzerView:_refresh_scenario_list()
    local widgets = self._widgets_by_name
    local per_page = self._scenario_rows
    local total = #self._scenario_entries
    local num_pages = math.max(1, math.ceil(total / per_page))
    self:_set_visible(self:_scenario_row_names(), false)
    for i = 1, per_page do
        local entry = self._scenario_entries[(self._scenario_page - 1) * per_page + i]
        if entry then
            self:_set_visible({ "saved_list_row_" .. i }, true)
            widgets["saved_list_row_" .. i].content.text = mod.scenarios_row(entry)
        end
    end
    self:_set_visible({ "saved_list_prev" }, self._scenario_page > 1)
    self:_set_visible({ "saved_list_next" }, self._scenario_page < num_pages)
    widgets.saved_list_status.content.text = total == 0 and mod:localize("scenarios_empty")
        or mod:localize("scenarios_status", self._scenario_page, num_pages, total)
end

function LoadoutAnalyzerView:_update_scenario_list()
    if self:_pressed("saved_list_back") then
        self:_show_screen("setup")
        return
    elseif self:_pressed("saved_list_prev") then
        self._scenario_page = self._scenario_page - 1
        self:_refresh_scenario_list()
        return
    elseif self:_pressed("saved_list_next") then
        self._scenario_page = self._scenario_page + 1
        self:_refresh_scenario_list()
        return
    end
    for i = 1, self._scenario_rows do
        local entry = self._scenario_entries[(self._scenario_page - 1) * self._scenario_rows + i]
        if entry and self:_pressed("saved_list_row_" .. i) then
            local result = mod.scenarios_apply(entry)
            -- The field is what gets committed next, so it has to hold the loaded label.
            local field = self._widgets_by_name.label_input.content
            field.input_text = entry.options.label
            field.selected_text = nil
            field.caret_position = Utf8.string_length(field.input_text) + 1
            self:_show_screen("setup")
            self:_set_status(result)
            return
        end
    end
end

function LoadoutAnalyzerView:_save_scenario()
    self:_commit_label()
    local widgets = self._widgets_by_name
    local name = mod.scenarios_clean_name(widgets.saved_name_input.content.input_text)
    local result = mod.scenarios_save(name, name ~= "" and name == self._scenario_replace_name)
    if result == "saved" then
        self:_show_screen("setup")
        self:_set_status(mod:localize("scenarios_saved", name))
    elseif result == "exists" then
        self._scenario_replace_name = name
        widgets.saved_message.content.text = mod:localize("scenarios_overwrite", name)
    else
        widgets.saved_message.content.text = mod:localize(result == "no_name" and "scenarios_no_name" or "scenarios_save_failed")
    end
end

function LoadoutAnalyzerView:_update_scenario_save()
    local enter_pressed = self._scenario_enter_pressed
    self._scenario_enter_pressed = false
    if self:_pressed("saved_cancel") then
        self:_show_screen("setup")
    elseif enter_pressed or self:_pressed("saved_confirm") then
        self:_save_scenario()
    end
end

function LoadoutAnalyzerView:_show_screen(screen)
    self._screen = screen
    -- Hidden, it would keep taking every key press.
    self._widgets_by_name.saved_name_input.content.is_writing = false
    self:_set_visible(REPORT_TAB_WIDGETS, false)
    self:_set_visible(SUMMARY_WIDGETS, false)
    self:_set_visible(DETAIL_WIDGETS, false)
    self:_set_visible(SETUP_WIDGETS, screen == "setup")
    self:_set_visible(REPORT_WIDGETS, screen == "report")
    self:_set_visible(STATE_NAV_WIDGETS, screen == "state" or screen == "havoc")
    self:_set_visible(WAVE_NAV_WIDGETS, screen == "wave")
    self:_set_visible(WAVE_TAB_WIDGETS, screen == "wave")
    self:_set_visible(COHERENCY_WIDGETS, screen == "coherency")
    self:_set_visible(HISTORY_NAV_WIDGETS, screen == "history")
    self:_set_visible(self:_history_row_names(), false)
    self:_set_visible(SCENARIO_SAVE_WIDGETS, screen == "scenario_save")
    self:_set_visible(SCENARIO_LIST_NAV_WIDGETS, screen == "scenario_list")
    self:_set_visible(self:_scenario_row_names(), false)
    self:_hide_wave_rows()
    for i = 1, self.definitions_state_rows do
        self:_set_visible(self:_state_row_widgets(i), false)
    end
    if screen == "state" or screen == "havoc" then
        self._state_rows = screen == "havoc" and mod.havoc_rows() or mod.build_state_rows()
        self._state_page = 1
        self:_refresh_state()
    elseif screen == "wave" then
        self._wave_group = self._wave_group or mod.catalog.wave_groups[1]
        self._wave_message = nil
        self:_refresh_wave()
    elseif screen == "coherency" then
        self._coherency_slot = self._coherency_slot or 1
        self._widgets_by_name.coherency_status.content.text = mod:localize("coherency_status")
        self:_refresh_coherency()
    elseif screen == "history" then
        self._history_page = self._history_page or 1
        self:_refresh_history()
    elseif screen == "scenario_save" then
        local field = self._widgets_by_name.saved_name_input.content
        field.input_text, field.selected_text, field.caret_position = "", nil, 1
        field.is_writing = true
        self._scenario_replace_name, self._scenario_enter_pressed = nil, false
        self._widgets_by_name.saved_message.content.text = ""
    elseif screen == "scenario_list" then
        self._scenario_entries = mod.scenarios_list()
        self._scenario_page = 1
        self:_refresh_scenario_list()
    elseif screen == "report" then
        self._report_tab = "summary"
        self:_refresh_report()
    else
        self:_set_status("")
        self:_refresh_setup()
    end
end

function LoadoutAnalyzerView:_set_status(text)
    self._widgets_by_name.status.content.text = text
end

function LoadoutAnalyzerView:_refresh_setup()
    local widgets = self._widgets_by_name
    local settings = mod.drill_settings()
    local selected = { scenario = settings.scenario, boost = settings.boost, difficulty = settings.difficulty }
    for _, group in ipairs(OPTION_GROUPS) do
        for i, entry in ipairs(group.entries) do
            local widget = widgets[group.prefix .. "_" .. i]
            local is_selected = entry.id == selected[group.prefix].id
            widget.style.bg.color = is_selected and SELECTED_COLOR or UNSELECTED_COLOR
            -- Shows the rank or the enemy count, which is what's different between these runs.
            if entry.opens_havoc_menu or entry.opens_wave_menu then
                widget.content.text = is_selected and selected[group.prefix].name or entry.name
            end
        end
    end
    local partners = #mod.coherency_chosen()
    widgets.coherency.content.text = partners > 0 and mod:localize("coherency_count", partners) or mod:localize("coherency")
    widgets.coherency.style.bg.color = partners > 0 and SELECTED_COLOR or UNSELECTED_COLOR
    widgets.time_value.content.text = string.format("%ds", settings.time_limit)
    widgets.refill.content.text = mod:localize(settings.refill and "refill_on" or "refill_off")
    widgets.refill.style.bg.color = settings.refill and SELECTED_COLOR or UNSELECTED_COLOR
    widgets.hostile.content.text = mod:localize(settings.hostile and "enemies_hostile_button" or "enemies_passive_button")
    widgets.hostile.style.bg.color = settings.hostile and SELECTED_COLOR or UNSELECTED_COLOR
    widgets.record.content.text = mod:localize(mod.rec_state.active and "stop_recording" or "start_recording")
end

function LoadoutAnalyzerView:_pressed(name)
    if self._clicks_allowed_t and Managers.time:time("main") < self._clicks_allowed_t then return false end
    local hotspot = self._widgets_by_name[name].content.hotspot
    return hotspot.on_pressed
end

function LoadoutAnalyzerView:_commit_label()
    local field = self._widgets_by_name.label_input.content
    -- On focus the field moves its text into selected_text for one frame (select-all).
    local text = field.input_text or ""
    if text == "" and field.selected_text then text = field.selected_text end
    mod:set("drill_label", text)
end

-- Enter, Esc, or clicking outside ends editing. Clicking the field toggles it natively.
-- Returns whether Enter ended it.
function LoadoutAnalyzerView:_update_text_field(field, input_service)
    if not field.is_writing then return false end
    local hovered = field.hotspot and field.hotspot.is_hover
    local confirmed = input_service:get("confirm_pressed")
    if confirmed or input_service:get("back") or (input_service:get("left_pressed") and not hovered) then
        field.input_text = (field.input_text ~= "" and field.input_text) or field.selected_text or ""
        field.selected_text, field._selection_start, field._selection_end = nil, nil, nil
        field.is_writing = false
        return confirmed
    end
    return false
end

function LoadoutAnalyzerView:_update_text_fields(input_service)
    local field = self._widgets_by_name.label_input.content
    self:_update_text_field(field, input_service)
    if self._was_writing and not field.is_writing then self:_commit_label() end
    self._was_writing = field.is_writing
    self._scenario_enter_pressed = self:_update_text_field(self._widgets_by_name.saved_name_input.content, input_service)
    -- BaseView:allow_close_hotkey() reads this; Esc must leave a field, not the window.
    self._allow_close_hotkey = not self:is_writing()
end

function LoadoutAnalyzerView:_start_drill()
    self:_commit_label()
    local err = mod.drill_start()
    mod.dlog("window start: %s", tostring(err or "ok"))
    if err then
        self:_show_screen("setup")
        self:_set_status(err)
    else
        Managers.ui:close_view(mod.VIEW_NAME)
    end
end

function LoadoutAnalyzerView:_update_setup()
    for _, group in ipairs(OPTION_GROUPS) do
        for i, entry in ipairs(group.entries) do
            if self:_pressed(group.prefix .. "_" .. i) then
                mod:set(group.setting, entry.id)
                self:_refresh_setup()
                if entry.opens_havoc_menu or entry.opens_wave_menu then
                    self:_show_screen(entry.opens_havoc_menu and "havoc" or "wave")
                    return
                end
            end
        end
    end

    local time_limit = mod.drill_settings().time_limit
    if self:_pressed("time_down") then
        mod:set("drill_time_limit", math.max(TIME_LIMITS.min, time_limit - TIME_LIMITS.step))
        self:_refresh_setup()
    elseif self:_pressed("time_up") then
        mod:set("drill_time_limit", math.min(TIME_LIMITS.max, time_limit + TIME_LIMITS.step))
        self:_refresh_setup()
    end

    if self:_pressed("refill") then
        mod:set("drill_refill", not mod.drill_settings().refill)
        self:_refresh_setup()
    elseif self:_pressed("hostile") then
        mod:set("drill_hostile", not mod.drill_settings().hostile)
        self:_refresh_setup()
    elseif self:_pressed("record") then
        if mod.rec_state.active then
            local run = mod.rec_stop("stop")
            self:_refresh_setup()
            if run then
                mod.report_publish(run)
                self:_show_screen("report")
                return
            end
        elseif mod.rec_start() then
            self:_set_status(mod:localize("recording_running"))
        end
        self:_refresh_setup()
    elseif self:_pressed("export") then
        mod.dump_all()
        self:_set_status(mod:localize("exporting_loadouts"))
    elseif self:_pressed("scenarios_save") then
        self:_show_screen("scenario_save")
    elseif self:_pressed("scenarios_load") then
        self:_show_screen("scenario_list")
    elseif self:_pressed("coherency") then
        self:_show_screen("coherency")
    elseif self:_pressed("build_state") then
        self:_show_screen("state")
    elseif self:_pressed("last_report") then
        self:_show_screen("report")
    elseif self:_pressed("history") then
        self._history_page = 1
        self:_show_screen("history")
    elseif self:_pressed("start") then
        self:_start_drill()
    end
end

function LoadoutAnalyzerView:_update_hover()
    for _, widget in ipairs(self._widgets) do
        local hover = widget.style.hover
        local hotspot = widget.content.hotspot
        if hover and hotspot then
            hover.color[1] = hotspot.is_held and 65 or hotspot.is_hover and 30 or 0
        end
    end
end

function LoadoutAnalyzerView:update(dt, t, input_service)
    local pass_input, pass_draw = LoadoutAnalyzerView.super.update(self, dt, t, input_service)

    if not mod.guard("view update", self._update_controls, self, input_service) then
        -- Close rather than repeat the error every frame with the input captured.
        Managers.ui:close_view(mod.VIEW_NAME)
    end

    return pass_input, pass_draw
end

function LoadoutAnalyzerView:_update_controls(input_service)
    self:_update_hover()
    self:_update_text_fields(input_service)

    if self:_pressed("close") then
        Managers.ui:close_view(mod.VIEW_NAME)
    elseif self._screen == "report" then
        self:_update_report()
    elseif self._screen == "state" or self._screen == "havoc" then
        self:_update_state()
    elseif self._screen == "wave" then
        self:_update_wave()
    elseif self._screen == "coherency" then
        self:_update_coherency()
    elseif self._screen == "history" then
        self:_update_history()
    elseif self._screen == "scenario_save" then
        self:_update_scenario_save()
    elseif self._screen == "scenario_list" then
        self:_update_scenario_list()
    else
        self:_update_setup()
    end
end

return LoadoutAnalyzerView
