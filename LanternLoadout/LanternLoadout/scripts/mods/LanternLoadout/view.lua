local mod = get_mod("LanternLoadout")
require("scripts/ui/views/base_view")
local D = mod:io_dofile("LanternLoadout/scripts/mods/LanternLoadout/view_definitions")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIRenderer = require("scripts/managers/ui/ui_renderer")
local WebBrowser = require("scripts/utilities/web_browser/web_browser")
local has_sounds, UISoundEvents = pcall(require, "scripts/settings/ui/ui_sound_events")
local C = mod.adapter.Core
local View = class("LanternLoadoutView", "BaseView")
local SLOT_NAMES = {slot_primary = "Melee", slot_secondary = "Ranged", slot_attachment_1 = "Curio 1", slot_attachment_2 = "Curio 2", slot_attachment_3 = "Curio 3"}
-- Equipment tab pieces, in selector order.
local EQUIP_SLOTS = {"slot_primary", "slot_secondary", "slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}
local function is_curio(slot) return slot:find("attachment", 1, true) ~= nil end
local A_CURIO_SLOTS = {"slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}
local function gamepad_active() return Managers.ui and Managers.ui.using_cursor_navigation and not Managers.ui:using_cursor_navigation() end
local ROMAN = {"I", "II", "III", "IV", "V"}
local RARITY = {"Profane", "Redeemed", "Anointed", "Exalted", "Transcendant"}
local TAB_WIDGETS = {
    overview = {"ov_head", "ov_summary", "mode_header", "mode_track", "mode_talents", "mode_equipment", "mode_talents_only", "new_loadout",
        "apply_bg", "apply_header", "apply_text", "match_overview", "match_caption", "match_cost"},
    equipment = {"piece_track", "weapon_melee", "weapon_ranged", "curio_1", "curio_2", "curio_3", "previous_weapon", "candidate_bg", "candidate", "next_weapon",
        "keep_weapon", "match_equipment", "cmp_label_head", "cmp_label_stats", "cmp_label_props", "cmp_summary"},
    -- tierpick_* are shown by _equipment when a tier is being picked.
    talents = {"tree_bg", "tree_drag", "legend_selected", "legend_selected_text", "legend_removed", "legend_removed_text", "legend_idle",
        "legend_idle_text", "legend_flow", "tree_status", "tree_hover", "tree_text"},
    crafting = {"quote_bg", "quote_head", "cost_total", "ops_head", "body", "match_crafting", "craft_note_bg", "craft_note_chip", "craft_note"},
    notes = {"notes", "copy_report"},
    history = {"history_empty", "clear_history", "check_updates"},
    browse = {"br_prev_class", "br_class_bg", "br_class", "br_next_class", "br_sort_track", "br_refresh", "br_favs", "br_search_bg", "br_search", "br_clear",
        "br_col_build", "br_col_author", "br_col_likes", "br_col_weapons", "br_col_patch", "br_empty", "br_note",
        "br_melee_prev", "br_melee", "br_melee_next", "br_ranged_prev", "br_ranged", "br_ranged_next", "br_col_own", "br_clear_filters", "br_ready"},
    loadouts = {"lo_intro", "lo_check", "lo_update_all", "lo_empty"},
    mybuilds = {"mb_save", "mb_import", "mb_intro", "mb_empty", "mb_mates"},
    mastery = {"mq_intro", "mq_all", "mq_none", "mq_refresh", "mq_resume", "mq_forget", "mq_empty", "mq_card", "mq_preview", "mq_start", "mq_summary",
        "mq_col_family", "mq_col_type", "mq_col_level", "mq_col_detail"},
}
for i = 1, D.mastery_rows do table.insert(TAB_WIDGETS.mastery, "mq_row_" .. i) end
for i = 1, D.browse_rows do table.insert(TAB_WIDGETS.browse, "br_row_" .. i); table.insert(TAB_WIDGETS.browse, "br_fav_" .. i) end
for _, s in ipairs(D.browse_sorts) do table.insert(TAB_WIDGETS.browse, s[1]) end
for _, f in ipairs(D.filter_row) do table.insert(TAB_WIDGETS.browse, "br_" .. f[1]) end
for i = 1, D.loadout_rows do table.insert(TAB_WIDGETS.loadouts, "lo_row_" .. i) end
for i = 1, D.mybuild_rows do for _, part in ipairs({"mb_row_", "mb_code_", "mb_del_"}) do table.insert(TAB_WIDGETS.mybuilds, part .. i) end end
for i = 1, D.history_rows do table.insert(TAB_WIDGETS.history, "history_" .. i) end
for i = 1, D.overview_rows do table.insert(TAB_WIDGETS.overview, "check_" .. i) end
for i = 1, D.stat_rows do table.insert(TAB_WIDGETS.equipment, "cmp_label_stat_" .. i) end
for i = 1, D.prop_rows do table.insert(TAB_WIDGETS.equipment, "cmp_label_prop_" .. i); table.insert(TAB_WIDGETS.equipment, "tier_" .. i) end
for _, col in ipairs(D.columns) do
    for _, part in ipairs({"cmp_head_", "cmp_name_", "cmp_info_"}) do table.insert(TAB_WIDGETS.equipment, part .. col) end
    for i = 1, D.stat_rows do table.insert(TAB_WIDGETS.equipment, "cmp_" .. col .. "_stat_" .. i) end
    if col ~= "requested" then for i = 1, D.prop_rows do table.insert(TAB_WIDGETS.equipment, "cmp_" .. col .. "_prop_" .. i) end end
end
for i = 1, D.operation_rows do table.insert(TAB_WIDGETS.crafting, "operation_" .. i) end
for i = 1, D.crafting_tiles do for _, part in ipairs({"wallet_tile_", "wallet_name_", "wallet_value_"}) do table.insert(TAB_WIDGETS.crafting, part .. i) end end
-- Favourites is Browse showing your saved builds.
TAB_WIDGETS.favourites = TAB_WIDGETS.browse
local DROPDOWN = {"br_dd_catch", "br_dd_bg"}
for i = 1, D.dd_rows do DROPDOWN[#DROPDOWN + 1] = "br_dd_" .. i end
-- Every tab widget once, so switching tabs can hide them all first.
local ALL_TAB_WIDGETS = {}
do
    local seen = {}
    for _, names in pairs(TAB_WIDGETS) do
        for _, name in ipairs(names) do if not seen[name] then seen[name] = true; ALL_TAB_WIDGETS[#ALL_TAB_WIDGETS + 1] = name end end
    end
end
-- The build card (name, chips, step tracker) sits above the build views only.
local CARD_WIDGETS = {"build_bg", "build_name", "outdated", "build_updated", "build_meta", "step_1", "step_2", "step_3", "step_4", "favorite", "source"}
local MASTERY_CARD = {"mastery_bg", "mastery_chip", "mastery_title", "mastery_text", "max_mastery"}
local function is_browse(tab) return tab == "browse" or tab == "favourites" end
local MODAL = {}
for _, name in ipairs(D.modal) do MODAL[name] = true end
-- Currencies crafting spends; the balance line shows these by their game names.
local CRAFTING_CURRENCIES = {"credits", "plasteel", "diamantine"}
local CURRENCY_FALLBACK = {credits = "Ordo Dockets", plasteel = "Plasteel", diamantine = "Diamantine"}
local PAGE_SIZE = {talents = 14, notes = 22}
local STATUS_LABELS = {ok = "READY", info = "INFO", warn = "ACTION NEEDED", error = "ERROR", busy = "WORKING"}

View.init = function(self, settings, context)
    View.super.init(self, D, settings, context)
    self._pass_draw, self._pass_input = false, false
    self._tab, self._weapon, self._page = "overview", 1, 1
    self._tree_widgets = {}
end
local function plain_error(err) return C.clean(C.error_text((C.error_message(err):gsub("^[^\n]-%.lua:%d+:%s*", "")))) end
-- The footer fits two lines; longer messages are cut there and shown in full on Notes.
local STATUS_MAX = 200
local function number(n)
    local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""):gsub("^%-,", "-"))
end
local function money(costs, names)
    local keys, out = {}, {}
    for k, n in pairs(costs or {}) do if n ~= 0 then keys[#keys + 1] = k end end
    table.sort(keys)
    for _, k in ipairs(keys) do out[#out + 1] = number(costs[k]) .. " " .. (names and names[k] or k) end
    return #out > 0 and table.concat(out, "  |  ") or "nothing"
end
local function loadout_label(plan) return mod.loadout_label and mod.loadout_label(plan) or ("loadout " .. tostring(plan.slot)) end
-- "Loadout 3" fits the button; anything longer falls back to plain "Apply".
local function apply_label(plan)
    local label = loadout_label(plan)
    return label:match("^Loadout %d+$") and ("Apply to " .. label) or "Apply"
end
local function tier_text(tier) return tier and (ROMAN[tier] or tostring(tier)) or "?" end
-- Cuts text to n bytes without splitting a UTF-8 character.
local function short(t, n)
    t = tostring(t or "")
    return #t > n and (t:sub(1, n - 3):gsub("[\128-\191]+$", ""):gsub("[\192-\255]$", "") .. "...") or t
end
local function count(list) return list and #list or 0 end
local function short_id(id) return id and ("..." .. tostring(id):sub(-6)) or "" end
local property_score -- defined with the equipment table below

View.on_enter = function(self)
    View.super.on_enter(self)
    local widgets = self._widgets_by_name
    local url = widgets.url.content
    local function bind(name, action)
        local hotspot = widgets[name].content.hotspot
        hotspot.pressed_callback = function()
            local ok, err = pcall(action)
            if not ok then mod.message(plain_error(err), "error") end
        end
        if has_sounds and type(UISoundEvents) == "table" then
            hotspot.on_hover_sound, hotspot.on_pressed_sound = UISoundEvents.default_mouse_hover, UISoundEvents.default_click
        end
    end
    local function import_field()
        url.is_writing = false
        url.input_text = (url.input_text or ""):gsub("[\r\n]", "")
        if url.input_text:find("LLB1.", 1, true) then
            if mod.import_share_code(url.input_text) then self._tab = "overview" end
            url.input_text, url.caret_position = "", 1
            return
        end
        local page = C.saved_page_path(url.input_text)
        if page then
            if mod.import_file(page) then self._tab = "overview" end
            url.input_text, url.caret_position = "", 1
            return
        end
        -- On Browse, text that isn't a link searches the build list.
        if is_browse(self._tab) and not C.url(url.input_text) then
            self._tab, self._page = "browse", 1
            mod.browse_load({query = url.input_text, page = 1, favs = false})
            url.input_text, url.caret_position = "", 1
            return
        end
        -- The loaded link is shown under the field; clear it once a download starts.
        if mod.import_url(url.input_text) then url.input_text, url.caret_position = "", 1 end
    end
    self._import_field = import_field
    bind("close", function() Managers.ui:close_view(self.view_name) end)
    bind("paste", function()
        local text = (Clipboard.get() or ""):gsub("[\r\n]+", " ")
        local link = C.url(text) or C.saved_page_path(text)
        url.input_text = link or text:sub(1, 4096)
        url.caret_position = #url.input_text + 1
        -- A valid link or saved page imports straight away; anything else stays for editing.
        if link then import_field() else mod.message("The clipboard doesn't contain a Gameslantern build link or a saved page's path.", "warn") end
    end)
    bind("import", import_field)
    bind("source", function() local link = mod.state.build and C.url(mod.state.build.source); if link then WebBrowser.open(link) end end)
    bind("review", function() mod.review() end)
    bind("spend", mod.confirm_spending); bind("apply", mod.apply); bind("restore", mod.restore)
    bind("mode_talents", function() mod.set_talent_mode(true, false) end)
    bind("mode_equipment", function() mod.set_talent_mode(false, false) end)
    bind("mode_talents_only", function() mod.set_talent_mode(true, true) end)
    bind("favorite", function()
        local b = mod.state.build
        if b then mod.toggle_favorite({url = b.source, name = b.name, author = b.author, class_key = b.class, patch = b.patch, live = not b.outdated}) end
    end)
    for _, tab in ipairs(D.tabs) do
        local value = tab
        bind(tab .. "_tab", function() self:_select_tab(value) end)
    end
    for i, tab in ipairs(D.equipment_tabs) do local index = i; bind(tab[1], function() self._weapon = index end) end
    bind("keep_weapon", function()
        local slot = EQUIP_SLOTS[self._weapon]
        if mod.state.choices[slot] == false then mod.choose(slot, nil) else mod.choose(slot, false) end
    end)
    for _, name in ipairs({"match_overview", "match_equipment", "match_crafting"}) do bind(name, function() mod.match_build() end) end
    bind("new_loadout", function() mod.new_loadout() end)
    bind("clear_history", function() if mod.clear_history then mod.clear_history() end end)
    bind("check_updates", function() if mod.check_updates then mod.check_updates() end end)
    bind("copy_report", function() if mod.copy_report then mod.copy_report() end end)
    for i = 1, D.history_rows do
        local index = i
        bind("history_" .. i, function()
            local entry = (mod.history and mod.history() or {})[(self._page - 1) * D.history_rows + index]
            if entry and entry.url then self._tab = "overview"; mod.import_url(entry.url) end
        end)
    end
    bind("max_mastery", function() if mod.max_mastery then mod.max_mastery() end end)
    bind("mq_all", function() mod.mastery_select_all(true) end)
    bind("mq_none", function() mod.mastery_select_all(false) end)
    bind("mq_refresh", function() mod.mastery_refresh() end)
    bind("br_prev_class", function() self._page = 1; mod.browse_class(-1) end)
    bind("br_next_class", function() self._page = 1; mod.browse_class(1) end)
    bind("br_refresh", function()
        if mod.state.br.blocked then mod.open_builds_page(mod.state.br.class) else mod.browse_load({page = self._page}) end
    end)
    bind("br_favs", function() self:_select_tab(self._tab == "favourites" and "browse" or "favourites") end)
    bind("br_clear", function() self._tab, self._page = "browse", 1; mod.browse_load({query = "", page = 1, favs = false}) end)
    -- Filters: each button opens a drop-down of the options the shown class can
    -- use ("Any" first); for weapons, < > also step through them.
    local function weapon_filter(kind, step)
        local br = mod.state.br or {}
        local list = C.filter_options_for(kind, br.class)
        local index = 0
        for i, w in ipairs(list) do if w.id == br[kind] then index = i end end
        index = (index + step) % (#list + 1)
        self._page, self._dd = 1, nil
        mod.browse_load({[kind] = index > 0 and list[index].id or false, page = 1})
    end
    local function redraw() mod.state.revision = mod.state.revision + 1 end
    for _, f in ipairs(C.browse_filters) do
        local k = f.key
        if widgets["br_" .. k .. "_prev"] then
            bind("br_" .. k .. "_prev", function() weapon_filter(k, -1) end)
            bind("br_" .. k .. "_next", function() weapon_filter(k, 1) end)
        end
        bind("br_" .. k, function() self._dd = self._dd ~= k and k or nil; redraw() end)
    end
    bind("modal_ok", function() mod.confirm_choice(true) end)
    bind("modal_cancel", function() mod.confirm_choice(false) end)
    bind("br_ready", function() local br = mod.state.br; br.ready = not br.ready; mod.state.revision = mod.state.revision + 1 end)
    bind("br_clear_filters", function()
        local none = {page = 1}
        for _, f in ipairs(C.browse_filters) do none[f.key] = false end
        self._page, self._dd = 1, nil
        mod.browse_load(none)
    end)
    for i = 1, D.dd_rows do
        local index = i
        bind("br_dd_" .. i, function()
            -- The shown list, even if the outside-click closed it first this frame.
            local kind = self._dd_shown
            if not kind then return end
            if kind == "mates" then
                local item = (self._mate_items or {})[index]
                if item and item.more then self._mate_page, self._dd = (self._mate_page or 1) % item.pages + 1, "mates"
                elseif item then self._dd = nil; mod.save_teammate_build(item.index) end
                mod.state.revision = mod.state.revision + 1
                return
            end
            local w = index > 1 and C.filter_options_for(kind, (mod.state.br or {}).class)[index - 1]
            self._page, self._dd = 1, nil
            mod.browse_load({[kind] = w and w.id or false, page = 1})
        end)
    end
    -- Without a click sound: it only closes the list.
    widgets.br_dd_catch.content.hotspot.pressed_callback = function() self._dd = nil; redraw() end
    for i = 1, D.browse_rows do
        local index = i
        bind("br_fav_" .. i, function()
            local e = (self._br_entries or {})[index]
            if e then mod.toggle_favorite({url = e.url, name = e.name, author = e.author, class_key = e.class_key or (mod.state.br or {}).class,
                likes = e.likes, weapons = e.weapons, live = e.live, patch = e.patch, updated = e.updated, skills = e.skills, roles = e.roles}) end
        end)
    end
    for _, s in ipairs(D.browse_sorts) do
        local sort = s[2]
        bind(s[1], function() self._tab, self._page = "browse", 1; mod.browse_load({sort = sort, page = 1, favs = false}) end)
    end
    for i = 1, D.browse_rows do
        local index = i
        bind("br_row_" .. i, function()
            local e = (self._br_entries or {})[index]
            if e then mod.preview_url(e.url, e) end
        end)
    end
    bind("lo_check", function() if mod.check_updates then mod.check_updates() end end)
    bind("lo_update_all", function() self._tab = "overview"; mod.update_all() end)
    -- My Builds. A name typed in the link field names the saved build.
    bind("mb_save", function()
        local name = (url.input_text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if C.url(name) or name:find("LLB1.", 1, true) then name = "" end
        url.input_text, url.caret_position = "", 1
        mod.save_my_build(name ~= "" and name or nil)
    end)
    bind("mb_import", function() if mod.import_share_code() then self._tab = "overview" end end)
    -- Toggles by what was on screen, so the outside-click closing it first doesn't reopen it.
    bind("mb_mates", function() self._dd = self._dd_shown ~= "mates" and "mates" or nil; mod.state.revision = mod.state.revision + 1 end)
    for i = 1, D.mybuild_rows do
        local row = i
        local function index() return (self._page - 1) * D.mybuild_rows + row end
        bind("mb_row_" .. i, function() self._tab = "overview"; mod.load_my_build(index()) end)
        bind("mb_code_" .. i, function() mod.copy_share_code(index()) end)
        -- Delete asks once more: the first click arms it for a few seconds.
        bind("mb_del_" .. i, function()
            local armed = self._mb_armed
            if armed and armed.index == index() and Application.time_since_launch() < armed.until_t then
                self._mb_armed = nil; mod.delete_my_build(index())
            else
                self._mb_armed = {index = index(), until_t = Application.time_since_launch() + 4}
                mod.state.revision = mod.state.revision + 1
            end
        end)
    end
    bind("pv_back", function() mod.preview_close() end)
    bind("pv_show_tree", function() self._pv_mode = "tree"; mod.state.revision = mod.state.revision + 1 end)
    bind("pv_show_desc", function() self._pv_mode = "desc"; mod.state.revision = mod.state.revision + 1 end)
    bind("pv_desc_prev", function() self._pv_desc_page = math.max(1, (self._pv_desc_page or 1) - 1); mod.state.revision = mod.state.revision + 1 end)
    bind("pv_desc_next", function() self._pv_desc_page = (self._pv_desc_page or 1) + 1; mod.state.revision = mod.state.revision + 1 end)
    bind("pv_open", function() local p = mod.state.preview; if p and p.url then WebBrowser.open(p.url) end end)
    bind("pv_confirm", function() self._tab = "overview"; mod.preview_confirm() end)
    for i = 1, D.loadout_rows do
        local index = i
        bind("lo_row_" .. i, function() self._tab = "overview"; mod.loadout_open(index) end)
    end
    bind("mq_resume", function() mod.mastery_resume() end)
    bind("mq_forget", function() mod.mastery_forget() end)
    bind("mq_preview", function() if mod.state.mq.phase then mod.mastery_stop() else mod.mastery_preview() end end)
    bind("mq_start", function() if mod.state.mq.phase then mod.mastery_stop() else mod.mastery_start() end end)
    for i = 1, D.mastery_rows do
        local index = i
        bind("mq_row_" .. i, function()
            local row = mod.mastery_rows()[(self._page - 1) * D.mastery_rows + index]
            if row then mod.mastery_toggle(row.pattern) end
        end)
    end
    local function cycle(delta)
        if mod.state.busy then return end
        local plan = mod.state.plan or mod.state.last_plan; if not plan then return end
        local slot = EQUIP_SLOTS[self._weapon]; local candidates = plan.candidates[slot] or {}
        if #candidates == 0 then return end
        local selected = mod.state.choices[slot] or plan.selections[slot]; local index = 0
        for i, entry in ipairs(candidates) do if entry.id == selected then index = i end end
        mod.choose(slot, candidates[(index - 1 + delta) % #candidates + 1].id)
    end
    bind("previous_weapon", function() cycle(-1) end); bind("next_weapon", function() cycle(1) end)
    bind("page_previous", function() self._page = math.max(1, self._page - 1) end)
    bind("page_next", function() self._page = math.min(self._max_page or 1, self._page + 1) end)
    -- A "Build wants" perk/blessing opens the tier picker on that row.
    for i = 1, 4 do
        local index = i
        bind("tier_" .. i, function()
            if self._weapon <= 2 then self._tier_pick = self._tier_pick ~= index and index or nil; mod.state.revision = mod.state.revision + 1 end
        end)
    end
    for t = 1, #D.tier_pick do
        local tier = t - 1
        bind("tierpick_" .. t, function()
            local row = self._tier_pick
            self._tier_pick = nil
            if row and self._weapon <= 2 then mod.set_tier(self._weapon, row <= 2 and "perks" or "blessings", row <= 2 and row or row - 2, tier) end
            mod.state.revision = mod.state.revision + 1
        end)
    end
    -- Similar builds: Browse filtered by this build's keystone and weapon types.
    bind("pv_similar", function()
        local b = mod.state.preview and mod.state.preview.build
        if not b then return end
        local filters = C.similar_filters(b)
        filters.class, filters.page, filters.favs, filters.query = b.class, 1, false, ""
        mod.preview_close()
        self._tab, self._page = "browse", 1
        mod.browse_load(filters)
    end)
    for i = 1, D.operation_rows do local index = i; bind("operation_" .. i, function() mod.toggle_operation((self._page - 1) * D.operation_rows + index) end) end
    -- A freshly copied build link imports as soon as the window opens; the
    -- status line reports it, so the field stays free for another link.
    if mod.on_view_opened then mod.on_view_opened() end
    url.input_text = ""
    widgets.br_tip.visible, widgets.tree_tip.visible = false, false
    for _, name in ipairs(D.modal) do widgets[name].visible = false end
    for _, name in ipairs(DROPDOWN) do widgets[name].visible = false end
    if mod.state.open_tab then self._tab, mod.state.open_tab = mod.state.open_tab, nil
    elseif mod.state.build then self._tab = "overview" end
end
-- Rail, shoulder buttons: leave the preview, then switch.
View._select_tab = function(self, tab)
    if mod.state.preview and mod.preview_close then mod.preview_close() end
    self._tab, self._page, self._dd = tab, 1, nil
end
-- Window size (Mod Options): the window is drawn smaller; its "screen" grows by the
-- same factor, so the panel stays centred and the dimming covers the screen.
local function window_factor() return math.max(0.7, math.min(1, (tonumber(mod:get("window_size")) or 100) / 100)) end
View._on_view_requirements_complete = function(self)
    View.super._on_view_requirements_complete(self)
    local f = window_factor()
    if f < 0.999 then
        self._render_scale = self._render_scale * f
        self:_set_scenegraph_size("screen", 1920 / f, 1080 / f)
        self:trigger_resolution_update()
    end
end
View.set_render_scale = function(self, scale) View.super.set_render_scale(self, scale * window_factor()) end
View.on_exit = function(self)
    mod.typing = false
    if View.super.on_exit then View.super.on_exit(self) end
end

-- Talent graph ----------------------------------------------------------------
local NODE_SIZE = {start = 24, ability = 26, aura = 24, keystone = 24, tactical = 24, stat = 12}
local TALENT_UI = "content/ui/materials/frames/talents/"
-- The game's talent icon material: frame and colour map per node type, as in
-- TalentBuilderViewSettings.settings_by_node_type. Stat and start nodes keep squares.
local ICON_STYLE = {tactical = {"square_frame", "talent_blitz"}, tactical_modifier = {"square_frame", "talent_blitz"},
    ability = {"hex_frame", "talent_ability"}, ability_modifier = {"hex_frame", "talent_ability"},
    aura = {"circular_frame", "talent_aura"}, aura_modifier = {"circular_frame", "talent_aura"},
    keystone = {"circular_frame", "talent_keystone"}, keystone_modifier = {"circular_frame", "talent_keystone"},
    default = {"circular_frame", "talent_default"}}
View._build_tree = function(self, plan, node_name)
    node_name = node_name or "tree"
    self._tree_widgets = {}
    if not plan or not plan.layout then return end
    local nodes = plan.layout.nodes
    local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
    local index = {}
    for _, n in ipairs(nodes) do
        index[n.widget_name] = n
        x0, y0, x1, y1 = math.min(x0, n.x), math.min(y0, n.y), math.max(x1, n.x), math.max(y1, n.y)
    end
    -- Trees are about twice as tall as wide, so they are drawn sideways (start on
    -- the left) to fill the wide area. Each axis may stretch up to 1.6x the other.
    local area = D.tree_area[node_name]
    local area_w, area_h = area.w, area.h
    local sx, sy = area_w / math.max(1, y1 - y0), area_h / math.max(1, x1 - x0)
    local s = math.min(sx, sy)
    sx, sy = math.min(sx, s * 1.6), math.min(sy, s * 1.6)
    local ox, oy = area.x + (area_w - (y1 - y0) * sx) / 2, area.y + (area_h - (x1 - x0) * sy) / 2
    -- Mouse-wheel zoom: factor z around focus (fx, fy), in unzoomed area coordinates.
    local zoom = self._zoom and self._zoom[node_name]
    local z = zoom and zoom.z or 1
    local cx, cy = area.x + area_w / 2, area.y + area_h / 2
    local fx, fy = zoom and zoom.fx or cx, zoom and zoom.fy or cy
    local function point(n) return cx + (ox + (n.y - y0) * sx - fx) * z, cy + (oy + (n.x - x0) * sy - fy) * z end
    -- Zoomed in, only what lies in the tree area is drawn (nothing spills over the panel).
    local function inside(x, y) return x >= area.x - 6 and x <= area.x + area_w + 6 and y >= area.y - 6 and y <= area.y + area_h + 6 end
    local imported, current = plan.nodes or {}, plan.original and plan.original.nodes or {}
    local function color(n)
        if imported[n.widget_name] then return D.colors.gold end
        if current[n.widget_name] and (n.cost or 0) > 0 then return D.colors.current end
        if n.type == "start" then return D.colors.muted end
        return D.colors.card_hover
    end
    -- Straight links from parent to child (rotated around the parent's centre, as
    -- the game's talent screen does): faint 1 px, the build's path 2 px gold.
    local function link(passes, x1, y1, x2, y2, lit)
        local t, dx, dy = lit and 2 or 1, x2 - x1, y2 - y1
        passes[#passes + 1] = {pass_type = "rotated_rect", style = {offset = {x1, y1 - t / 2, 1}, size = {math.sqrt(dx * dx + dy * dy), t},
            pivot = {0, t / 2}, angle = -math.atan2(dy, dx), color = lit and {255, 226, 188, 110} or {255, 46, 58, 52}}}
    end
    for i, n in ipairs(nodes) do
        local x, y = point(n)
        if inside(x, y) then
        local passes = {}
        for _, parent in ipairs(n.parents or {}) do
            local p = index[parent]
            if p then
                local px, py = point(p)
                local lit = imported[n.widget_name] and (imported[parent] or p.type == "start")
                if inside(px, py) then link(passes, px, py, x, y, lit) end
            end
        end
        local icon = n.icon and ICON_STYLE[n.type]
        local size = (NODE_SIZE[n.type] or (icon and 20 or 12)) * math.min(z, 1.8)
        local fill = color(n)
        local picked = imported[n.widget_name]
        local removed = not picked and current[n.widget_name] and (n.cost or 0) > 0
        -- The game's "selected" frame: gold = picked, teal = will be removed, white on hover, else hidden.
        local function frame(material, grow)
            passes[#passes + 1] = {pass_type = "texture", value = TALENT_UI .. material, style_id = "node",
                style = {offset = {x - size / 2 - grow, y - size / 2 - grow, 5}, size = {size + 2 * grow, size + 2 * grow}, color = {0, 0, 0, 0}},
                change_function = function(content, style)
                    local hover = content.hotspot and content.hotspot.is_hover
                    D.paint(style.color, hover and D.colors.text or picked and D.colors.gold or removed and D.colors.current or D.colors.none)
                end}
        end
        if icon then
            passes[#passes + 1] = {pass_type = "texture", value = TALENT_UI .. "talent_icon_container",
                style = {offset = {x - size / 2, y - size / 2, 4}, size = {size, size}, material_values = {icon = n.icon,
                    frame = "content/ui/textures/frames/talents/" .. icon[1], icon_mask = "content/ui/textures/frames/talents/" .. icon[1] .. "_mask",
                    gradient_map = "content/ui/textures/color_ramps/" .. icon[2],
                    -- Picked talents bright, the rest dimmed and greyed like the game's unselected nodes.
                    saturation = picked and 1 or 0.35, intensity = picked and 0 or -0.65}}}
            frame(icon[1] .. "_selected", 3)
        elseif n.type == "stat" then
            passes[#passes + 1] = {pass_type = "texture", value = TALENT_UI .. "circular_small_bg", style = {offset = {x - size / 2, y - size / 2, 4}, size = {size, size}}}
            frame("circular_small_frame_selected", 2)
        elseif n.type == "start" and n.icon then
            passes[#passes + 1] = {pass_type = "texture", value = n.icon, style = {offset = {x - size / 2, y - size / 2, 4}, size = {size, size}}}
        else
            passes[#passes + 1] = {pass_type = "rect", style_id = "node", style = {offset = {x - size / 2, y - size / 2, 3}, size = {size, size},
                color = {fill[1], fill[2], fill[3], fill[4]}}, change_function = function(content, style)
                    D.paint(style.color, content.hotspot and content.hotspot.is_hover and D.colors.text or fill)
                end}
        end
        passes[#passes + 1] = {pass_type = "hotspot", content_id = "hotspot", style = {offset = {x - size / 2 - 4, y - size / 2 - 4, 4}, size = {size + 8, size + 8}}}
        local widget = UIWidget.init("tree_node_" .. i, UIWidget.create_definition(passes, node_name))
        widget.content.node, widget.content.point = n, {x, y}
        self._tree_widgets[#self._tree_widgets + 1] = widget
        end
    end
end
-- One wheel notch: zoom 1x to 4x, keeping anchor (the hovered talent's spot, or the
-- middle) where it is on screen. Returns true when the zoom changed.
View._zoom_tree = function(self, node_name, step, anchor)
    self._zoom = self._zoom or {}
    local area = D.tree_area[node_name]
    local cx, cy = area.x + area.w / 2, area.y + area.h / 2
    local zm = self._zoom[node_name] or {z = 1, fx = cx, fy = cy}
    local z = math.max(1, math.min(4, zm.z * (step > 0 and 1.25 or 0.8)))
    if math.abs(z - zm.z) < 1e-6 then return false end
    local ax, ay = anchor and anchor[1] or cx, anchor and anchor[2] or cy
    local bx, by = zm.fx + (ax - cx) / zm.z, zm.fy + (ay - cy) / zm.z
    zm.fx, zm.fy, zm.z = bx - (ax - cx) / z, by - (ay - cy) / z, z
    if z < 1.01 then zm.z, zm.fx, zm.fy = 1, cx, cy end
    self._zoom[node_name] = zm
    return true
end

-- Card next to the talent under the pointer (w = its node widget, or nil).
View._tree_tip = function(self, w, tree_name, titles, picked, current, class)
    local tip = self._widgets_by_name.tree_tip
    if self._tip_for == w then return end
    self._tip_for, tip.visible = w, w ~= nil
    if not w then return end
    local n, p = w.content.node, w.content.point
    local name = n.widget_name
    tip.content.title = short(tostring(titles and titles[name] or n.talent), 34)
    tip.content.text = (picked[name] and (current[name] and "Picked (you have it already)" or "Picked by this build")
        or (current[name] and (n.cost or 0) > 0 and "Selected now, will be removed") or "Not picked") .. ((n.cost or 0) > 0 and ("  |  cost " .. n.cost) or "")
    tip.content.tone = picked[name] and "gold" or "text"
    local desc = class and mod.adapter.talent_description and mod.adapter.talent_description(class, n.talent) or ""
    tip.content.desc = short(desc, 300)
    -- shortcut: the height is estimated (~44 characters per line), not measured.
    tip.content.height = 56 + (desc ~= "" and (math.ceil(#tip.content.desc / 44) * 17 + 8) or 0)
    -- Right of the node, or left of it near the window's edge; never below the content area.
    local origin = D.scenegraph_definition[tree_name].position
    local x, y = origin[1] + p[1] + 18, origin[2] + p[2] - 28
    if x + D.tree_tip_w > D.content.x + D.content.w then x = origin[1] + p[1] - 18 - D.tree_tip_w end
    tip.offset[1], tip.offset[2] = x, math.max(D.content.library_y, math.min(y, D.content.bottom - tip.content.height))
end

-- Content builders ------------------------------------------------------------
local function set(widget, text, tone)
    widget.content.text = text or ""
    widget.content.tone = tone
end
local function context_line()
    local ok, c = pcall(mod.adapter.context)
    if not ok then return plain_error(c), "warn" end
    local class = c.profile and c.profile.archetype and c.profile.archetype.name
    return string.upper((C.class_names[class] or tostring(class)) .. "  |  " .. tostring(c.slot_label or "Loadout") .. " selected"), "muted"
end
local function owned_text(entry) return entry and (entry.display.name .. " (" .. short_id(entry.id) .. ")") or nil end
View._overview = function(self, state, plan, build, progress)
    local rows = {}
    local match_caption, match_cost = "", ""
    local function row(title, badge, tone, detail) rows[#rows + 1] = {title = title, badge = badge, tone = tone, detail = detail} end
    if not build then
        row("Build", "WAITING", "dim", "Copy a build link and reopen this window, or paste it above.")
    else
        local ctx_ok, c = pcall(mod.adapter.context)
        local mine = ctx_ok and c.profile.archetype.name
        if not ctx_ok then row("Character", "?", "dim", "Open from the Mourningstar with Inventory closed to check.")
        elseif mine == build.class then row("Character", "OK", "ok", (build.class_name or build.class) .. " build matches your character.")
        else row("Character", "WRONG", "error", "This is a " .. tostring(build.class_name) .. " build; you are playing " .. tostring(C.class_names[mine] or mine) .. ".") end
        local notice = state.update_notice
        if notice then
            row("Update", "CHANGED", "warn", "Since you applied it to " .. tostring(notice.applied) .. ": " .. table.concat(notice.changes, ", ") .. ". Apply to update.")
        end
        if state.update_queue and state.update_current then
            row("Update all", "RUNNING", "info", state.update_current .. ": press Apply to update it; the next loadout follows.")
        end
        local hint = state.loadout_hint and ctx_ok and state.loadout_hint ~= c.slot_label and state.loadout_hint
        if hint then row("Loadout", "SELECT", "warn", "This build is on " .. hint .. ", but " .. tostring(c.slot_label) .. " is selected. Select " .. hint .. " in Inventory to update it there.")
        elseif plan then row("Loadout", "TARGET", "info", loadout_label(plan) .. " will be overwritten. To keep it, press New loadout.")
        elseif ctx_ok then row("Loadout", "TARGET", "info", tostring(c.slot_label) .. " is selected in Inventory.") end
        if not plan then row("Talents", "PENDING", "dim", #build.talents .. " talents on the page; checked during review.")
        elseif not plan.apply_talents then row("Talents", "KEEP", "info", "Keeping your current talents (weapons only).")
        elseif plan.talent_valid then row("Talents", "OK", "ok", plan.points .. " / " .. plan.budget .. " points, every prerequisite met.")
        else row("Talents", "BLOCKED", "error", #plan.talent_errors .. " problem(s) with your current tree. See Talents, or use Weapons only.") end
        for i, slot in ipairs(mod.adapter.slots) do
            local target = plan and plan.targets and plan.targets[slot] or (not plan and build.weapons[i])
            local entry = plan and plan.items[slot]
            if not target then row(SLOT_NAMES[slot], "NONE", "dim", "Not part of this build; current weapon kept.")
            elseif not plan then row(SLOT_NAMES[slot], "PENDING", "dim", target.name)
            elseif state.talents_only then row(SLOT_NAMES[slot], "KEEP", "info", "Keeping your current weapon (Talents only).")
            elseif state.choices[slot] == false then row(SLOT_NAMES[slot], "KEEP", "info", "Keeping your current weapon (your choice).")
            elseif not entry and plan.purchases and plan.purchases[slot] then
                local p = plan.purchases[slot]
                local currency = p.currency or "credits"
                row(SLOT_NAMES[slot], "BUY", "gold", (p.where and (p.name .. ": buy at " .. p.where) or "Not owned: buy at Brunt's") .. " for " .. number(p.price) ..
                    " " .. tostring(plan.currency_names and plan.currency_names[currency] or currency) .. (p.where and " (closer stat bars)." or " (grey), then Match again to upgrade it."))
            elseif not entry then row(SLOT_NAMES[slot], "MISSING", "error", target.name .. " is not in your inventory; current weapon kept. Match can buy it at Brunt's.")
            else
                local perks, blessings = property_score("perks", target, entry.display), property_score("blessings", target, entry.display)
                local detail = owned_text(entry) .. "  |  perks " .. perks .. ", blessings " .. blessings
                local change = plan.marks and plan.marks[slot]
                if change then row(SLOT_NAMES[slot], "NEW MARK", "gold", detail .. "  (mark changes to " .. tostring(change.to) .. ")")
                elseif entry.match_kind == "other" then row(SLOT_NAMES[slot], "CHOSEN", "warn", owned_text(entry) .. " - picked by you; not the build's weapon.")
                elseif entry.match_kind == "family" then row(SLOT_NAMES[slot], "SIMILAR", "warn", detail .. "  (same family, other mark)")
                else row(SLOT_NAMES[slot], "OWNED", "ok", detail) end
            end
        end
        local preview = plan and not plan.match_build and state.match_preview and state.match_preview.plan == plan and state.match_preview
        if preview and preview.summary then
            local s, parts = preview.summary, {}
            local function add(n, one, many) if n > 0 then parts[#parts + 1] = n .. " " .. (n == 1 and one or many) end end
            add(s.buys, "buy", "buys"); add(s.marks, "mark", "marks")
            add(s.refines, "refine", "refines"); add(s.blessings, "blessing", "blessings")
            if s.unlocks > 0 then parts[#parts + 1] = s.unlocks .. " unlock" .. (s.unlocks == 1 and "" or "s") .. " (" .. s.points .. " pts)" end
            local missing = s.blocked + s.skipped
            local text = #parts == 0 and "Nothing to craft: your weapons already have the build's perks and blessings."
                or (table.concat(parts, ", ") .. ((next(s.costs) and (": ~" .. money(s.costs, s.currency_names or plan.currency_names):gsub("  |  ", ", "))) or " (free)"))
            if missing > 0 then text = text .. ". " .. missing .. " not possible yet" end
            row("Match", #parts == 0 and "DONE" or "PREVIEW", #parts == 0 and "ok" or (missing > 0 and "warn" or "info"), text)
            match_caption = "Preview only: nothing is spent"
            match_cost = next(s.costs) and ("~" .. money(s.costs, s.currency_names or plan.currency_names):gsub("  |  ", ", ")) or ""
        elseif preview and preview.loading then row("Match", "...", "dim", "Working out what Match perks & blessings would do and cost (no spending)...")
        elseif not mod:get("crafting_enabled") and not (plan and plan.crafting) then row("Crafting", "OFF", "dim", "Not planned. Press Match perks & blessings to plan the build's exact perks and blessings.")
        elseif not plan then row("Crafting", "PENDING", "dim", "Costs are calculated during review.")
        elseif (progress.operations or 0) > 0 then row("Crafting", progress.spend_ok and "APPROVED" or "COSTS", progress.spend_ok and "ok" or "warn", money(mod.total_cost(plan), plan.currency_names))
        else row("Crafting", "NONE", "ok", "No crafting selected.") end
        if #(build.stimm or {}) > 0 then
            if not plan then row("Stimm Lab", "PENDING", "dim", #build.stimm .. " Stimm Lab picks; checked during review.")
            elseif not plan.apply_talents then row("Stimm Lab", "KEEP", "info", "Keeping your current Stimm Lab (weapons only).")
            elseif plan.specialization then row("Stimm Lab", "OK", "ok", tostring(plan.stimm_points) .. " / " .. tostring(plan.stimm_budget) .. " points, every prerequisite met.")
            else row("Stimm Lab", "BLOCKED", "warn", #(plan.stimm_errors or {}) .. " problem(s); your current Stimm Lab is kept.") end
        end
        local curios = build.curios or {}
        if #curios > 0 and not mod:get("import_curios") and mod:get("import_curios") ~= nil then
            row("Curios", "KEEP", "info", "Curio import is off in Mod Options; your curios stay.")
        elseif #curios > 0 and plan then
            local found, missing = 0, {}
            for i, slot in ipairs(A_CURIO_SLOTS) do
                if curios[i] then
                    if plan.items[slot] and plan.items[slot].match_kind ~= "swap" then found = found + 1
                    elseif state.choices[slot] ~= false then missing[#missing + 1] = tostring(curios[i].blessings[1] and curios[i].blessings[1].text) end
                end
            end
            local detail = found .. " of " .. #curios .. " matched from your inventory" .. (#missing > 0 and ("; not owned: " .. table.concat(missing, ", ")) or "")
            row("Curios", found == #curios and "OWNED" or (found > 0 and "PARTIAL" or "MISSING"), found == #curios and "ok" or "warn", detail)
        elseif #curios > 0 then row("Curios", "PENDING", "dim", #curios .. " curios on the page; matched during review.") end
        local need = plan and next(plan.mastery_needs or {}) and mod.mastery_status and mod.mastery_status().need
        if need then
            row("Mastery", "LOCKED", "warn", tostring(need.name) .. ": " .. table.concat(need.reasons, ", ") .. ". Max mastery unlocks it.")
        end
        if plan and plan.language and plan.language ~= "en" then
            row("Language", plan.language:upper(), "info", "Talents, Stimm Lab and blessings match by ID. Weapon and perk names are English: pick weapons with < > if needed.")
        end
        if build.outdated then row("Patch", "OLD", "warn", "Made for " .. tostring(build.patch) .. "; re-checked against your current tree.")
        elseif build.patch then row("Patch", "CURRENT", "ok", build.patch) end
        if plan and plan.match_build then
            match_caption = (progress.operations or 0) > 0 and ((progress.operations or 0) .. " step(s) planned: approve on Crafting") or "Planned: nothing to craft"
            match_cost = (progress.operations or 0) > 0 and money(mod.total_cost(plan), plan.currency_names):gsub("  |  ", ", ") or ""
        elseif match_caption == "" then match_caption = "Plans the exact perks and blessings; spends nothing" end
    end
    local ready, look = 0, 0
    for i = 1, D.overview_rows do
        local w, r = self._widgets_by_name["check_" .. i], rows[i]
        w.visible = r ~= nil and self._tab == "overview"
        if r then w.content.title, w.content.badge, w.content.tone, w.content.detail = r.title, r.badge, r.tone, r.detail end
    end
    for _, r in ipairs(rows) do
        if r.tone == "ok" then ready = ready + 1 elseif r.tone == "warn" or r.tone == "error" then look = look + 1 end
    end
    local widgets = self._widgets_by_name
    set(widgets.ov_summary, build and (ready .. " of " .. #rows .. " ready" .. (look > 0 and ("  |  " .. look .. " need a look") or "")) or "",
        look > 0 and "warn" or "muted")
    set(widgets.match_caption, match_caption)
    set(widgets.match_cost, match_cost, "gold")
    widgets.mode_talents.content.active = state.apply_talents and not state.talents_only
    widgets.mode_equipment.content.active = not state.apply_talents
    widgets.mode_talents_only.content.active = state.talents_only == true
    local lines = {}
    if plan then
        lines[#lines + 1] = "- Save a snapshot of " .. loadout_label(plan) .. " first"
        for _, slot in ipairs(mod.adapter.slots) do
            local entry = plan.items[slot]
            local purchase = not entry and plan.purchases and plan.purchases[slot]
            if purchase then lines[#lines + 1] = "- Buy " .. purchase.name .. " at " .. (purchase.where or "Brunt's") .. " and equip it" end
            local change = plan.marks and plan.marks[slot]
            if change then lines[#lines + 1] = "- Change mark of " .. entry.display.name .. " to " .. tostring(change.to) .. " (free)" end
            if not purchase then lines[#lines + 1] = entry and ("- Equip " .. entry.display.name) or ("- Keep " .. SLOT_NAMES[slot]:lower() .. ": " .. (plan.current[slot] and plan.current[slot].name or "current")) end
        end
        if not plan.apply_talents then lines[#lines + 1] = "- Keep your current talents"
        elseif plan.talent_valid then
            lines[#lines + 1] = "- Set " .. C.count(plan.nodes) .. " talents (" .. plan.points .. " points)"
            if plan.specialization then lines[#lines + 1] = "- Set the Stimm Lab (" .. C.count(plan.specialization.node_tiers) .. " picks)" end
        else lines[#lines + 1] = "- Blocked: talents don't fit. Choose Weapons only to apply the rest." end
        local curio_count = 0
        for i, slot in ipairs(A_CURIO_SLOTS) do
            local entry = plan.items[slot]
            if entry and entry.match_kind == "swap" then lines[#lines + 1] = "- Move the curio from " .. tostring(entry.from) .. " to Curio " .. i
            elseif entry then curio_count = curio_count + 1 end
        end
        if curio_count > 0 then lines[#lines + 1] = "- Equip " .. curio_count .. " matching curio(s)" end
        if (progress.operations or 0) > 0 then lines[#lines + 1] = "- Craft " .. progress.operations .. " step(s): " .. money(mod.total_cost(plan), plan.currency_names) end
        if curio_count == 0 then lines[#lines + 1] = "- Keep your curios" end
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Nothing changes until you confirm."
    elseif build then
        lines[#lines + 1] = "Review compares this build with your inventory and talent tree. Nothing changes in your game."
    else
        lines[#lines + 1] = "1. Copy a build link from darktide.gameslantern.com"
        lines[#lines + 1] = "2. Open this window (it imports by itself), or paste the link above"
        lines[#lines + 1] = "3. Check the review, then press Apply"
    end
    set(widgets.apply_text, table.concat(lines, "\n"))
    set(widgets.apply_header, plan and ("WHAT APPLY WILL DO  |  " .. string.upper(loadout_label(plan))) or (build and "NEXT STEP" or "HOW IT WORKS"))
end
-- "2/2" style count of requested perks/blessings the owned weapon already has.
property_score = function(field, target, item, curio)
    local wanted = target and target[field] or {}
    if #wanted == 0 then return "-" end
    local good = 0
    -- Curio blessings are descriptions with ranges, so they compare like perks.
    for _, r in ipairs(C.compare_properties(curio and "perks" or field, wanted, item and item[field] or {})) do if r.status == "match" then good = good + 1 end end
    return good .. "/" .. #wanted
end
local function stat_value(item, name)
    for _, s in ipairs(item and item.stats or {}) do if C.key(s.name) == C.key(name) then return s.value end end
end
local function closeness(diff) return math.abs(diff) <= 3 and "ok" or math.abs(diff) <= 10 and "warn" or "error" end
local function selection_title(keep, entry, change, purchase)
    if keep then return "KEEPING CURRENT", "dim" end
    if entry and entry.match_kind == "shop" then return "WILL BUY AT " .. string.upper(tostring(entry.display.shop)), "gold" end
    if not entry and purchase then return "WILL BUY AT " .. string.upper(purchase.where or "BRUNT'S"), "gold" end
    if not entry then return "NO OWNED MATCH", "error" end
    if change then return "WILL EQUIP  |  MARK -> " .. string.upper(tostring(change.to)), "gold" end
    if entry.match_kind == "family" then return "WILL EQUIP  |  SAME FAMILY", "warn" end
    if entry.match_kind == "curio" then return "WILL EQUIP", "gold" end
    if entry.match_kind == "swap" then return "WILL EQUIP  |  FROM " .. string.upper(tostring(entry.from)), "warn" end
    if entry.match_kind == "other" then return "WILL EQUIP  |  YOUR CHOICE", "warn" end
    return "WILL EQUIP  |  EXACT MARK", "gold"
end
View._equipment = function(self, state, plan, build)
    local widgets = self._widgets_by_name
    local shown = self._tab == "equipment"
    local slot = EQUIP_SLOTS[self._weapon]
    local curio = is_curio(slot)
    for i, tab in ipairs(D.equipment_tabs) do widgets[tab[1]].content.active = self._weapon == i end
    local target
    if curio then
        target = plan and plan.curio_targets and plan.curio_targets[slot] or (build and build.curios and build.curios[self._weapon - 2])
    elseif plan and plan.targets then target = plan.targets[slot] else target = build and build.weapons[self._weapon] end
    local current = plan and plan.current and plan.current[slot]
    local candidates = plan and plan.candidates[slot] or {}
    local keep = state.choices[slot] == false
    local entry = plan and plan.items[slot]
    if plan and state.choices[slot] and not keep then
        for _, candidate in ipairs(candidates) do if candidate.id == state.choices[slot] then entry = candidate end end
    end
    -- Weapons listed by name only are described when you look at them.
    if entry and entry.lazy and entry.item and mod.adapter.describe then
        local ok, d = pcall(mod.adapter.describe, entry.item)
        if ok then d.match_kind = entry.match_kind; entry.display, entry.lazy = d, nil end
    end
    local index = 0
    for i, candidate in ipairs(candidates) do if entry and candidate.id == entry.id then index = i end end
    widgets.keep_weapon.content.active = keep
    if not plan then set(widgets.candidate, build and "Review to find matching owned weapons" or "", "muted")
    elseif keep then set(widgets.candidate, "Keeping your current weapon", "info")
    elseif curio and not target then set(widgets.candidate, "The build has no curio here", "muted")
    elseif #candidates == 0 then set(widgets.candidate, curio and "No owned curio with this blessing" or "No owned weapon of this family", "error")
    elseif candidates[1].match_kind == "other" and not entry then set(widgets.candidate, "No name match: pick one of " .. #candidates .. " with < >", "warn")
    elseif entry and entry.match_kind == "shop" then
        set(widgets.candidate, "Shop " .. index .. " of " .. #candidates .. ": " .. number(entry.display.price) .. " " ..
            tostring(plan.currency_names and plan.currency_names[entry.display.currency] or entry.display.currency), "gold")
    else set(widgets.candidate, (candidates[#candidates].match_kind == "shop" and "Option " or "Owned option ") .. index .. " of " .. #candidates ..
        (candidates[#candidates].match_kind == "shop" and " (incl. shops)" or ""), "text") end
    local selected = keep and current or (entry and entry.display)
    local change = not keep and entry and plan and plan.marks and plan.marks[slot]
    if change and change.gear_id ~= entry.id then change = nil end
    local purchase = plan and plan.purchases and plan.purchases[slot]
    local title, title_tone = selection_title(keep, entry, change, purchase)
    local columns = {
        current = {title = "EQUIPPED NOW", tone = "current", item = current, compare = true},
        selected = {title = plan and title or "WILL EQUIP", tone = plan and title_tone or "dim", item = selected, compare = true},
        requested = {title = "BUILD WANTS", tone = "muted", item = target},
    }
    -- Rows follow the build's stat order so every column lines up.
    local names = {}
    for _, s in ipairs((target and target.stats) or (selected and selected.stats) or (current and current.stats) or {}) do names[#names + 1] = s.name end
    for i = 1, D.stat_rows do
        local label = widgets["cmp_label_stat_" .. i]
        label.visible = shown and names[i] ~= nil
        set(label, names[i] or "")
    end
    local prop_rows = curio and {{"blessings", 1, "Blessing"}, {"perks", 1, "Perk 1"}, {"perks", 2, "Perk 2"}, {"perks", 3, "Perk 3"}}
        or {{"perks", 1, "Perk 1"}, {"perks", 2, "Perk 2"}, {"blessings", 1, "Blessing 1"}, {"blessings", 2, "Blessing 2"}}
    for i, r in ipairs(prop_rows) do set(widgets["cmp_label_prop_" .. i], r[3]) end
    set(widgets.cmp_label_head, plan and "" or "Review to compare")
    widgets.cmp_label_stats.visible = shown and not curio
    local crafting = plan and plan.crafting or mod:get("crafting_enabled")
    for _, col in ipairs(D.columns) do
        local c = columns[col]
        local item = c.item
        widgets["cmp_head_" .. col].content.text, widgets["cmp_head_" .. col].content.tone = c.title, c.tone
        local empty = col == "requested" and "Import a build first." or (plan and (col == "selected" and (purchase and ("Bought at Brunt's on apply: " .. purchase.name .. " (grey)")
            or "Not in your inventory; your current weapon stays.") or "Unknown") or "Review to load your inventory.")
        local item_name = item and tostring(item.name or (item.blessings and item.blessings[1] and item.blessings[1].text) or (curio and "Curio" or "Weapon"))
        set(widgets["cmp_name_" .. col], item and (item_name .. ((col == "selected" and change) and ("  ->  " .. tostring(change.to)) or "")) or empty, item and "text" or "muted")
        local meta = {}
        if col == "selected" and change then meta[#meta + 1] = "Mark changes to " .. tostring(change.to) .. " (free)" end
        if item and item.expertise then meta[#meta + 1] = "Power " .. tostring(item.expertise) end
        if item and item.rarity and item.rarity ~= "" then meta[#meta + 1] = RARITY[item.rarity] or tostring(item.rarity) end
        if item and item.gear_id then meta[#meta + 1] = "ID " .. short_id(item.gear_id) end
        set(widgets["cmp_info_" .. col], table.concat(meta, "  |  "))
        for i = 1, D.stat_rows do
            local w = widgets["cmp_" .. col .. "_stat_" .. i]
            local value = names[i] and stat_value(item, names[i])
            local wanted = c.compare and names[i] and stat_value(target, names[i])
            w.visible = shown and names[i] ~= nil
            w.content.fill, w.content.value = (value or 0) / 100, value and (value .. "%") or "-"
            w.content.target = wanted and wanted / 100 or nil
            if value and wanted then
                local diff = value - wanted
                w.content.delta, w.content.tone = diff == 0 and "=" or (diff > 0 and ("+" .. diff) or tostring(diff)), closeness(diff)
            else
                w.content.delta, w.content.tone = "", col == "requested" and "info" or nil
            end
        end
        local compared = {}
        if c.compare and target then
            compared.perks = C.compare_properties("perks", target.perks, item and item.perks or {})
            -- Curio blessings are descriptions with ranges, so they compare like perks.
            compared.blessings = C.compare_properties(curio and "perks" or "blessings", target.blessings, item and item.blessings or {})
        end
        for i, r in ipairs(prop_rows) do
            local field, n = r[1], r[2]
            local request = target and target[field][n]
            local w = widgets[col == "requested" and ("tier_" .. i) or ("cmp_" .. col .. "_prop_" .. i)]
            local content = w.content
            content.text_tone = nil
            if col == "requested" then
                content.text = request and request.text or "-"
                content.badge = (request and not curio) and ("TIER " .. tier_text(request.tier)) or ""
                content.tone = request and request.tier and "info" or "dim"
                content.hotspot.disabled = state.busy or not crafting or not request or curio
            else
                local res = compared[field] and compared[field][n]
                local owned = res and res.owned or (item and item[field] and item[field][n])
                content.text = owned and (owned.text .. "  " .. tier_text(owned.tier)) or (item and "(empty)" or "")
                content.text_tone = owned and "text" or "dim"
                if not res or not request then content.badge, content.tone = "", nil
                elseif res.status == "match" then content.badge, content.tone = "MATCH", "ok"
                elseif res.status == "tier" then content.badge, content.tone = "TIER " .. tier_text(res.owned.tier) .. " > " .. tier_text(request.tier), "warn"
                else content.badge, content.tone = "DIFFERENT", "error" end
                content.hotspot.disabled = true
            end
        end
    end
    -- Tier picker over the chosen "Build wants" row (current tier highlighted).
    local pick = shown and not curio and self._tier_pick
    if not pick then self._tier_pick = nil end
    local request_row = pick and prop_rows[pick]
    local current_tier = request_row and target and target[request_row[1]] and target[request_row[1]][request_row[2]]
    for t = 1, #D.tier_pick do
        local w = widgets["tierpick_" .. t]
        w.visible = pick and true or false
        if pick then
            w.offset[2] = D.prop_y(pick) - D.prop_y(1)
            w.content.active = ((current_tier and current_tier.tier) or 0) == t - 1
            w.content.hotspot.disabled = state.busy
        end
    end
    -- One-line verdict for the weapon that will actually be equipped.
    local verdict, verdict_tone = "", "muted"
    if plan and target and selected then
        local close, total = 0, 0
        for _, name in ipairs(names) do
            local value, wanted = stat_value(selected, name), stat_value(target, name)
            if value and wanted then total = total + 1; if math.abs(value - wanted) <= 3 then close = close + 1 end end
        end
        local perks, blessings = property_score("perks", target, selected, curio), property_score("blessings", target, selected, curio)
        local steps = 0
        for _, op in ipairs(plan.operations or {}) do if entry and op.gear_id == entry.id and op.enabled then steps = steps + 1 end end
        local perfect = perks:match("^(%d+)/(%d+)$") and select(1, perks:match("^(%d+)/")) == select(1, perks:match("/(%d+)$"))
            and select(1, blessings:match("^(%d+)/")) == select(1, blessings:match("/(%d+)$"))
        verdict = (keep and (curio and "Current curio" or "Current weapon") or "Will equip") .. " vs build:   stats " .. close .. "/" .. total .. " within 3%   |   perks " .. perks .. "   |   blessings " .. blessings
        if curio then
            verdict = (keep and "Current curio" or "Will equip") .. " vs build:   blessing " .. (blessings == "1/1" and "MATCH" or "DIFFERENT") .. "   |   perks " .. perks
        end
        if change then verdict = verdict .. "   |   mark " .. tostring(change.from or "?") .. " -> " .. tostring(change.to) end
        if keep then verdict_tone = "muted"
        elseif curio then verdict_tone = blessings == "1/1" and "ok" or "warn"
        elseif steps > 0 then verdict, verdict_tone = verdict .. "   |   " .. steps .. " crafting step(s) planned", "gold"
        elseif change then verdict_tone = "gold"
        elseif perfect then verdict, verdict_tone = verdict .. "   |   perks and blessings match", "ok"
        else verdict, verdict_tone = verdict .. "   |   Match perks & blessings to plan the rest", "warn" end
    elseif plan and target and not selected then
        verdict, verdict_tone = curio and "You own no curio with this blessing; your current curio stays." or
            ("You don't own a " .. tostring(target.name) .. " of this family; your current weapon stays equipped."), "error"
    end
    set(widgets.cmp_summary, verdict, verdict_tone)
end
View._talents = function(self, state, plan, build)
    local widgets = self._widgets_by_name
    local lines, hover = {}, nil
    if plan and plan.layout then
        local status = widgets.tree_status.content
        if not plan.apply_talents then status.badge, status.tone = "WEAPONS ONLY: TALENTS KEPT", "info"
        elseif plan.talent_valid then status.badge, status.tone = "VALID  |  " .. plan.points .. " / " .. plan.budget .. " POINTS", "ok"
        else status.badge, status.tone = "BLOCKED  |  " .. #plan.talent_errors .. " PROBLEM(S)", "error" end
        for _, err in ipairs(plan.talent_errors or {}) do lines[#lines + 1] = "- " .. err end
        if #lines > 0 then
            table.insert(lines, 1, "Talents that don't fit your current tree:")
            lines[#lines + 1] = ""
            lines[#lines + 1] = build and build.outdated and "This build is from an older patch. Ask the author to update it, or use Weapons only." or
                "Nothing is guessed: switch to Weapons only on the Overview tab to keep your talents."
        else
            lines[#lines + 1] = "Every selected talent was found in your current tree and the path is valid."
        end
        if build and #build.stimm > 0 then
            lines[#lines + 1] = ""
            if plan.specialization then lines[#lines + 1] = "Stimm Lab: " .. #build.stimm .. " picks fit your tree and are applied with the talents."
            else
                lines[#lines + 1] = "Stimm Lab: not applied; yours is kept."
                for _, err in ipairs(plan.stimm_errors or {}) do lines[#lines + 1] = "- " .. err end
            end
        end
        for _, w in ipairs(self._tree_widgets) do
            if w.content.hotspot and w.content.hotspot.is_hover then hover = w.content.node; break end
        end
    else
        widgets.tree_status.content.badge, widgets.tree_status.content.tone = build and "NOT REVIEWED YET" or "NO BUILD", "dim"
        lines[#lines + 1] = build and "Press Review to check this build against your talent tree." or "Import a build to see its talents."
    end
    if hover then
        local name = hover.widget_name
        local will, now = plan.nodes[name], plan.original.nodes[name]
        local state_text = will and (now and "Already selected, stays selected" or "Will be selected") or (now and (hover.cost or 0) > 0 and "Selected now, will be removed") or "Not selected"
        set(widgets.tree_hover, (plan.talent_titles and plan.talent_titles[name] or hover.talent) .. "\n" .. state_text ..
            ((hover.cost or 0) > 0 and ("  |  cost " .. hover.cost) or ""), will and "gold" or "text")
    else
        set(widgets.tree_hover, plan and "Hover a node to see its name." or "", "muted")
    end
    return lines
end
View._crafting = function(self, state, plan, progress)
    local widgets = self._widgets_by_name
    local live = state.plan
    local operations = live and live.operations or {}
    if self._tab == "crafting" then
        self._max_page = math.max(1, math.ceil(#operations / D.operation_rows)); self._page = math.min(self._page, self._max_page)
    end
    -- Balance tiles, then the quote for the selected operations.
    local names = live and live.currency_names or CURRENCY_FALLBACK
    for i, currency in ipairs(CRAFTING_CURRENCIES) do
        set(widgets["wallet_name_" .. i], string.upper(tostring(names[currency] or CURRENCY_FALLBACK[currency])))
        if not live then set(widgets["wallet_value_" .. i], "-", "muted")
        elseif not live.wallet_available then set(widgets["wallet_value_" .. i], "unavailable", "warn")
        else set(widgets["wallet_value_" .. i], number(live.wallet and live.wallet[currency] or 0), "text") end
    end
    local selected = 0
    for _, op in ipairs(operations) do if op.enabled then selected = selected + 1 end end
    set(widgets.quote_head, "QUOTE TOTAL  |  " .. selected .. " OPERATION" .. (selected == 1 and "" or "S"))
    local total = live and money(mod.total_cost(live), live.currency_names) or "nothing"
    set(widgets.cost_total, total == "nothing" and "Nothing to spend" or total, total == "nothing" and "muted" or "gold")
    set(widgets.ops_head, #operations > 0 and ("OPERATIONS  |  " .. selected .. " OF " .. #operations .. " SELECTED  |  CLICK A ROW TO INCLUDE OR EXCLUDE IT") or "OPERATIONS")
    local body
    if not mod:get("crafting_enabled") and not (live and live.crafting) then
        body = "Nothing planned yet.\n\nPress Match perks & blessings to plan exactly the refines and blessings this build wants (perks at tier IV, blessings at the tier the page shows). " ..
            "You'll see every cost and approve it before anything is spent. To always plan crafting, including empowering and consecration, turn on 'Enable crafting planning' in Mod Options."
    elseif not live then body = "Review the build to calculate current crafting costs."
    elseif #operations == 0 then body = "No crafting operations for this build. Pick perk/blessing tiers on the Equipment tab (Build wants card) to plan them." end
    widgets.body.visible = self._tab == "crafting" and body ~= nil
    set(widgets.body, body or "")
    -- The most expensive selected step is flagged (summed over currencies).
    local priciest, top = nil, 0
    if #operations > 1 then
        for _, op in ipairs(operations) do
            local sum = 0
            for _, n in pairs(op.costs or {}) do sum = sum + n end
            if op.enabled and sum > top then priciest, top = op, sum end
        end
    end
    for i = 1, D.operation_rows do
        local op = operations[(self._page - 1) * D.operation_rows + i]; local w = widgets["operation_" .. i]
        w.visible = self._tab == "crafting" and op ~= nil
        if op then
            -- "Weapon: refine perk #1 -> ..." shows the weapon in its own column.
            local label = tostring(op.label)
            local target, title = label:match("^(.-):%s+(.+)$")
            if not target or #target > 60 then target, title = "", label end
            w.content.text, w.content.target = short(title:sub(1, 1):upper() .. title:sub(2), 110), short(target, 52)
            w.content.detail = op.unavailable and "Not enough resources" or (op.optional and not op.enabled and "Optional: click to include")
                or (op.points and "Paid with weapon mastery points") or (op == priciest and "Most expensive step: untick it to save the most")
                or (op.enabled and "Included in the quote" or "Not included")
            w.content.checked = op.enabled
            w.content.cost, w.content.tone = op.points and (op.points .. " mastery points") or money(op.costs, live.currency_names), op.unavailable and "error" or "gold"
            w.content.hotspot.disabled = state.busy
        end
    end
    -- Approval state of the quote.
    local note = self._tab == "crafting" and #operations > 0
    for _, name in ipairs({"craft_note_bg", "craft_note_chip", "craft_note"}) do widgets[name].visible = note end
    progress = progress or {}
    local chip = widgets.craft_note_chip.content
    if progress.spend_ok then
        chip.badge, chip.tone = "APPROVED", "ok"
        set(widgets.craft_note, "Spending is approved for this quote. Apply crafts the selected operations.")
    elseif progress.needs_spend then
        chip.badge, chip.tone = "NOT APPROVED", "warn"
        set(widgets.craft_note, "Nothing is spent until you press Approve spend, then Apply. Changing the selection asks again.")
    else
        chip.badge, chip.tone = "FREE", "info"
        set(widgets.craft_note, "The selected operations cost nothing; Apply runs them.")
    end
end
View._history = function(self, state)
    local widgets = self._widgets_by_name
    local list = mod.history and mod.history() or {}
    self._max_page = math.max(1, math.ceil(#list / D.history_rows)); self._page = math.min(self._page, self._max_page)
    for i = 1, D.history_rows do
        local w, entry = widgets["history_" .. i], list[(self._page - 1) * D.history_rows + i]
        w.visible = self._tab == "history" and entry ~= nil
        if entry then
            w.content.text = tostring(entry.name) .. "   |   " .. tostring(entry.class or "") .. (entry.author and ("   |   by " .. entry.author) or "")
            local changes = entry.update and table.concat(entry.update.changes or {}, ", ") or ""
            if #changes > 60 then changes = changes:sub(1, 57) .. "..." end
            w.content.detail = entry.update and ("UPDATED: " .. changes .. ". Click to import")
                or entry.applied and ("Applied to " .. entry.applied .. "  " .. tostring(entry.applied_at or ""))
                or ("Imported " .. tostring(entry.imported or ""))
            w.content.hotspot.disabled = state.busy
        end
    end
    widgets.history_empty.visible = self._tab == "history" and #list == 0
    set(widgets.history_empty, "Builds you import appear here. Click one to import it again.")
    widgets.clear_history.content.hotspot.disabled = state.busy or #list == 0
    local applied = false
    for _, e in ipairs(list) do if e.applied_digest then applied = true end end
    widgets.check_updates.content.hotspot.disabled = state.busy or state.update_check ~= nil or not applied
    set(widgets.check_updates, state.update_check and ("Checking " .. (state.update_check.total - #state.update_check.queue) .. " / " .. state.update_check.total .. "...")
        or "Check applied builds for updates")
end
View._mastery = function(self, state)
    local widgets = self._widgets_by_name
    local q = state.mq or {}
    if not q.families and not q.loading and not q.error and mod.mastery_refresh then mod.mastery_refresh() end
    local rows = mod.mastery_rows and mod.mastery_rows() or {}
    self._max_page = math.max(1, math.ceil(#rows / D.mastery_rows)); self._page = math.min(self._page, self._max_page)
    for i = 1, D.mastery_rows do
        local w, row = widgets["mq_row_" .. i], rows[(self._page - 1) * D.mastery_rows + i]
        w.visible = self._tab == "mastery" and row ~= nil
        if row then
            w.content.text, w.content.kind, w.content.level = row.name, row.kind, row.level
            w.content.detail, w.content.tone, w.content.selected = row.detail, row.tone, row.selected
            w.content.hotspot.disabled = not row.selectable
        end
    end
    local amm_ok = mod.mastery_tool and mod.mastery_tool() ~= nil
    widgets.mq_empty.visible = self._tab == "mastery" and #rows == 0
    set(widgets.mq_empty, not amm_ok and "Auto Max Mastery isn't loaded. Enable it in Mod Options (it ships with Lantern Loadout)."
        or q.loading and "Reading your weapon mastery..." or q.error and ("Could not read weapon mastery: " .. q.error)
        or "No weapon families found for this character.", q.error and "error" or "muted")
    local saved = mod.mastery_saved and mod.mastery_saved()
    local on_tab = self._tab == "mastery"
    widgets.mq_resume.visible, widgets.mq_forget.visible = on_tab and saved ~= nil, on_tab and saved ~= nil
    widgets.mq_all.visible, widgets.mq_none.visible = on_tab and saved == nil, on_tab and saved == nil
    if saved then
        set(widgets.mq_intro, "Unfinished " .. tostring(saved.name or "mastery") .. " run with " .. saved.held .. " bought weapon(s)" ..
            (saved.same_character and ". Resume it, or forget it to max other families (the weapons stay)." or ", started on another character. Forget it to continue here (the weapons stay)."), "warn")
        widgets.mq_resume.content.hotspot.disabled = q.phase ~= nil or not saved.same_character
        widgets.mq_forget.content.hotspot.disabled = q.phase ~= nil
    else
        set(widgets.mq_intro, "Tick the weapon families to max. Brunt's doesn't need to be open. Auto Max Mastery buys grey copies, upgrades them once and sacrifices them. Nothing is spent until you confirm.", "muted")
    end
    local phase = q.phase
    local ready = mod.mastery_ready and mod.mastery_ready()
    for _, name in ipairs({"mq_all", "mq_none", "mq_refresh"}) do widgets[name].content.hotspot.disabled = phase ~= nil or q.loading == true end
    widgets.mq_preview.content.text = phase == "estimate" and "Stop preview" or "Preview costs"
    widgets.mq_preview.content.hotspot.disabled = not amm_ok or phase == "run" or (not phase and next(q.selected or {}) == nil)
    widgets.mq_preview.content.variant = not phase and next(q.selected or {}) ~= nil and not ready and "primary" or nil
    widgets.mq_start.content.text = phase == "run" and "Stop" or "Max mastery"
    widgets.mq_start.content.hotspot.disabled = not amm_ok or phase == "estimate" or (not phase and not ready)
    widgets.mq_start.content.variant = phase == "run" and "secondary" or "primary"
    local text, summary_tone = "", "muted"
    if mod.mastery_summary then text, summary_tone = mod.mastery_summary() end
    set(widgets.mq_summary, text, summary_tone)
end
local PAGE_LABELS = {relevant = "relevant", likes = "liked", views = "viewed", updated_at = "updated"}
local SKILL_LABELS = {{"keystone", "Keystone"}, {"ability", "Ability"}, {"tactical", "Blitz"}, {"aura", "Aura"}}
-- Owned weapons of a listed build: count and missing names (nil until your
-- weapons are read). Cached per build and weapon list.
View._owned = function(self, e, owned)
    if not owned then return nil end
    if self._own_for ~= owned then self._own_for, self._own_cache = owned, {} end
    local key = tostring(e.url) .. "|" .. table.concat(e.weapons or {}, "|")
    local hit = self._own_cache[key]
    if not hit then
        local have, missing = C.owned_weapons(e.weapons, owned)
        hit = {have, missing}
        self._own_cache[key] = hit
    end
    return hit[1], hit[2]
end
-- Details of a build, shown next to the row the pointer is on.
local function browse_preview(e)
    local parts = {}
    for _, s in ipairs(SKILL_LABELS) do if e.skills and e.skills[s[1]] and e.skills[s[1]] ~= "" then parts[#parts + 1] = s[2] .. ": " .. short(e.skills[s[1]], 48) end end
    if e.roles and #e.roles > 0 then parts[#parts + 1] = "Roles: " .. short(table.concat(e.roles, ", "), 48) end
    if e.patch and e.patch ~= "" then parts[#parts + 1] = "Patch: " .. short(e.patch, 48) end
    return #parts > 0 and table.concat(parts, "\n") or "No details on the list page. Click for the full preview."
end
View._browse = function(self, state)
    local widgets, br = self._widgets_by_name, state.br or {}
    local favs = self._tab == "favourites"
    -- The tab decides: Favourites lists saved builds, Browse lists Gameslantern.
    if (br.favs or false) ~= favs and mod.browse_load then mod.browse_load({favs = favs, page = 1}) end
    local entries
    if favs then
        -- Favourites are local: no download, paged here.
        local all = mod.favorite_entries and mod.favorite_entries(br.class) or {}
        self._max_page = math.max(1, math.ceil(#all / D.browse_rows)); self._page = math.min(self._page, self._max_page)
        entries = {}
        for i = (self._page - 1) * D.browse_rows + 1, math.min(#all, self._page * D.browse_rows) do entries[#entries + 1] = all[i] end
    else
        if not br.entries and not br.loading and not br.error and not br.job and mod.browse_load then mod.browse_load() end
        -- The shared pager pages Gameslantern's list; a page change loads that page.
        if br.entries and not br.job and self._page ~= (br.page or 1) and mod.browse_load then mod.browse_load({page = self._page}) end
        self._max_page = br.total_pages or 1
        entries = br.entries or {}
    end
    local owned = mod.browse_owned and mod.browse_owned()
    -- Ready only: builds whose weapons you own (needs your weapons read; this page only).
    if br.ready and owned then
        local ready = {}
        for _, e in ipairs(entries) do
            local have, missing = self:_owned(e, owned)
            if have and #missing == 0 then ready[#ready + 1] = e end
        end
        entries = ready
    end
    self._br_entries = entries
    local on_tab = is_browse(self._tab)
    for i = 1, D.browse_rows do
        local w, e, fav = widgets["br_row_" .. i], entries[i], widgets["br_fav_" .. i]
        w.visible, fav.visible = on_tab and e ~= nil, on_tab and e ~= nil
        if e then
            w.content.text, w.content.author = short(e.name, 50), short(e.author, 20)
            local have, missing = self:_owned(e, owned)
            local n = have and (have + #missing) or 0
            w.content.own = not have and "" or (#missing == 0 and (n > 0 and "READY" or "") or ("NEED " .. #missing))
            w.content.own_tone = have and #missing == 0 and "ok" or "warn"
            w.content.likes = number(e.likes)
            local weapons = {}
            for _, name in ipairs(e.weapons) do if name ~= "" then weapons[#weapons + 1] = name end end
            w.content.weapons = short(table.concat(weapons, "  +  "), 80)
            w.content.detail, w.content.tone = e.live and (e.updated ~= "" and e.updated or "current") or "OLD PATCH", e.live and "muted" or "warn"
            w.content.hotspot.disabled = state.busy or br.loading == true
            fav.content.active = mod.is_favorite and mod.is_favorite(e.id) or false
        end
    end
    local class_name = C.class_names[br.class or ""] or "Your class"
    set(widgets.br_class, class_name)
    for _, s in ipairs(D.browse_sorts) do
        widgets[s[1]].content.active = not favs and br.sort == s[2]
        widgets[s[1]].content.hotspot.disabled = br.loading == true
    end
    widgets.br_favs.content.active = favs
    if br.query and br.query ~= "" and not favs then set(widgets.br_search, 'Search: "' .. short(br.query, 18) .. '"', "text")
    else set(widgets.br_search, favs and "Search: Browse only" or "Type a search above", "muted") end
    for _, name in ipairs({"br_prev_class", "br_next_class", "br_refresh", "br_favs"}) do widgets[name].content.hotspot.disabled = br.loading == true end
    -- Filters apply to Gameslantern's list, not to favourites. A set filter shows
    -- its option (weapons keep their label); "Any" shows the filter's name.
    local any_filter = false
    for _, f in ipairs(C.browse_filters) do
        local o = C.filter_option(f.key, br[f.key])
        local button = widgets["br_" .. f.key].content
        local name = o and (o.short or o.name):gsub('"', "")
        local weapon = f.key == "melee" or f.key == "ranged"
        local fit = math.floor((D.filter_w[f.key] - 34) / 7.5)
        button.text = (weapon or not o) and short(f.label .. ": " .. (name or "Any"), fit) or short(name, fit)
        button.active = o ~= nil or self._dd == f.key
        any_filter = any_filter or o ~= nil
        for _, part in ipairs({"_prev", "", "_next"}) do
            local widget = widgets["br_" .. f.key .. part]
            if widget then
                widget.visible = on_tab and not favs
                widget.content.hotspot.disabled = br.loading == true
            end
        end
    end
    widgets.br_clear_filters.visible = on_tab and not favs
    -- The Ready only switch takes the note's place; the note stays for Favourites and errors.
    widgets.br_ready.visible = on_tab and not br.error
    widgets.br_ready.content.active = br.ready == true
    widgets.br_ready.content.hotspot.disabled = not owned
    widgets.br_ready.content.text = br.ready and #entries == 0 and #(favs and {} or (br.entries or {})) > 0 and "Ready only (none here)" or "Ready only"
    widgets.br_note.visible = on_tab and not widgets.br_ready.visible
    widgets.br_clear_filters.content.hotspot.disabled = br.loading == true or not any_filter
    self:_dropdown(br, on_tab and not favs and not br.loading)
    widgets.br_clear.content.hotspot.disabled = br.loading == true or not br.query or br.query == ""
    widgets.br_refresh.content.text = br.blocked and not favs and "Open website" or "Refresh"
    widgets.br_empty.visible = on_tab and #entries == 0
    set(widgets.br_empty, favs and "No favourites for this class yet. Press Fav on a build to keep it here."
        or br.loading and "Loading builds from Gameslantern..." or br.blocked and br.error or br.error and ("Could not load builds: " .. br.error)
        or (br.query and br.query ~= "" and ('No builds found for "' .. br.query .. '".'))
        or (self:_any_filter(br) and "No builds with these filters. Press Clear filters below.") or "No builds found.", br.error and not favs and (br.blocked and "warn" or "error") or "muted")
    local note = favs and "Your favourite " .. class_name .. " builds. Click one for its preview."
        or br.loading and #entries > 0 and "Loading..." or br.error and #entries > 0 and ("Could not load that page: " .. br.error)
        or "Click a build to preview it."
    set(widgets.br_note, note, br.error and not favs and #entries > 0 and "warn" or "muted")
end
-- The open weapon drop-down: entries, the current one highlighted, sized to the list.
View._any_filter = function(self, br)
    for _, f in ipairs(C.browse_filters) do if br[f.key] then return true end end
    return false
end
View._dropdown = function(self, br, allowed)
    local widgets = self._widgets_by_name
    local kind = allowed and self._dd or nil
    if not kind then self._dd = nil end
    self._dd_shown = kind
    local list = kind and C.filter_options_for(kind, br.class) or {}
    local n = kind and math.min(D.dd_rows, #list + 1) or 0
    -- Opens upward from its button, kept inside the window.
    local anchor = kind and D.filter_anchor[kind] or D.filter_anchor.melee
    local dx = math.min(anchor[1], D.content.x + D.content.w - D.dd_w) - D.filter_anchor.melee[1]
    local shift = (D.dd_rows - n) * D.dd_row_h + (anchor[2] - D.filter_anchor.melee[2])
    widgets.br_dd_catch.visible, widgets.br_dd_bg.visible = kind ~= nil, kind ~= nil
    widgets.br_dd_bg.content.height = n * D.dd_row_h + 8
    widgets.br_dd_bg.offset[1], widgets.br_dd_bg.offset[2] = dx, shift
    for i = 1, D.dd_rows do
        local row = widgets["br_dd_" .. i]
        local w = i > 1 and list[i - 1]
        row.visible = kind ~= nil and i <= n
        if row.visible then
            row.offset[1], row.offset[2] = dx, shift
            row.content.text = w and w.name:gsub('"', "") or "Any"
            local current = (w and w.id or nil) == br[kind]
            row.content.variant, row.content.active = current and "toggle" or nil, current
        end
    end
    -- The list covers the build rows: they don't react while it is open.
    for i = 1, D.browse_rows do
        if kind then widgets["br_row_" .. i].content.hotspot.disabled, widgets["br_fav_" .. i].content.hotspot.disabled = true, true end
    end
end
-- The player list, opening downward from the My Builds button. More players than
-- rows: the last row turns the page.
View._mates_dropdown = function(self, mates)
    local widgets = self._widgets_by_name
    self._dd = mates and "mates" or (self._dd ~= "mates" and self._dd or nil)
    self._dd_shown = mates and "mates" or nil
    local items = {}
    if mates then
        local per = #mates > D.dd_rows and D.dd_rows - 1 or D.dd_rows
        local pages = math.ceil(#mates / per)
        self._mate_page = math.min(self._mate_page or 1, pages)
        for i = (self._mate_page - 1) * per + 1, math.min(#mates, self._mate_page * per) do
            local m = mates[i]
            items[#items + 1] = {index = i, text = short(m.name, 22) .. (m.class and ("  (" .. tostring(C.class_names[m.class] or m.class) .. ")") or "")}
        end
        if pages > 1 then items[#items + 1] = {more = true, pages = pages, text = "More players (page " .. self._mate_page .. " of " .. pages .. ")"} end
    end
    self._mate_items = items
    local n = #items
    local dx = math.min(D.content.x + 524, D.content.x + D.content.w - D.dd_w) - D.filter_anchor.melee[1]
    local dy = D.content.library_y + 44 - D.dd_top
    widgets.br_dd_catch.visible, widgets.br_dd_bg.visible = n > 0, n > 0
    widgets.br_dd_bg.content.height = n * D.dd_row_h + 8
    widgets.br_dd_bg.offset[1], widgets.br_dd_bg.offset[2] = dx, dy
    for i = 1, D.dd_rows do
        local row, item = widgets["br_dd_" .. i], items[i]
        row.visible = item ~= nil
        if item then
            row.offset[1], row.offset[2] = dx, dy
            row.content.text, row.content.variant, row.content.active = item.text, item.more and "toggle" or nil, false
        end
    end
end
-- What the reviewed build still needs: weapons and curios you don't own, mastery,
-- and what Match would craft (with its cost when the Match preview has it).
View._shopping = function(self, state, plan)
    if not plan then return {} end
    local out = {}
    local names = plan.currency_names or {}
    for _, slot in ipairs(mod.adapter.slots) do
        local target = plan.targets and plan.targets[slot]
        if target and not plan.items[slot] then
            local p = plan.purchases and plan.purchases[slot]
            out[#out + 1] = "- " .. tostring(target.name) .. ": " .. (p and ("buy at " .. tostring(p.where or "Brunt's") .. " for " .. number(p.price) .. " " ..
                tostring(names[p.currency or "credits"] or p.currency or "credits")) or "not owned (Match perks & blessings can buy it at Brunt's)")
        end
    end
    for slot, target in pairs(plan.curio_targets or {}) do
        if not plan.items[slot] and state.choices[slot] ~= false then
            out[#out + 1] = "- Curio with " .. tostring(target.blessings and target.blessings[1] and target.blessings[1].text) .. ": not owned (check Melk's and Brunt's)"
        end
    end
    for _, need in pairs(plan.mastery_needs or {}) do
        out[#out + 1] = "- " .. tostring(need.name) .. ": weapon mastery for " .. table.concat(need.reasons or {}, ", ") .. " (Max mastery on Overview)"
    end
    local preview = state.match_preview and state.match_preview.plan == plan and state.match_preview.summary
    if preview and (preview.refines + preview.blessings + preview.unlocks) > 0 then
        out[#out + 1] = "- Perks & blessings: " .. preview.refines .. " refine(s), " .. preview.blessings .. " blessing(s), " .. preview.unlocks ..
            " unlock(s)" .. (next(preview.costs) and (": about " .. money(preview.costs, preview.currency_names or names):gsub("  |  ", ", ")) or "")
    end
    if #out == 0 then out[1] = "- Nothing to buy: you own everything this build needs." end
    return out
end
View._mybuilds = function(self, state)
    local widgets = self._widgets_by_name
    local list = mod.my_builds and mod.my_builds() or {}
    self._max_page = math.max(1, math.ceil(#list / D.mybuild_rows)); self._page = math.min(self._page, self._max_page)
    local armed = self._mb_armed and Application.time_since_launch() < self._mb_armed.until_t and self._mb_armed.index
    for i = 1, D.mybuild_rows do
        local index = (self._page - 1) * D.mybuild_rows + i
        local b = list[index]
        for _, part in ipairs({"mb_row_", "mb_code_", "mb_del_"}) do widgets[part .. i].visible = b ~= nil end
        if b then
            local w = widgets["mb_row_" .. i]
            w.content.text = short(tostring(b.name), 60)
            w.content.detail = tostring(b.class_name or b.class) .. "  |  " .. #(b.talents or {}) .. " talents, " .. #(b.weapons or {}) .. " weapons  |  " ..
                (b.from_player and ("from " .. short(b.from_player, 20)) or b.shared and "from a code" or "saved") .. " " .. tostring(b.saved_at or "")
            w.content.hotspot.disabled = state.busy
            widgets["mb_del_" .. i].content.text = armed == index and "Sure?" or "Delete"
            widgets["mb_del_" .. i].content.variant = armed == index and "stop" or nil
        end
    end
    -- Players in your session or the Mourningstar: a drop-down list to copy a build from.
    local mates = mod.teammates and mod.teammates() or {}
    self._mates_seen = #mates
    local open = self._dd == "mates" and #mates > 0 and not state.busy
    widgets.mb_mates.content.text = #mates > 0 and ("Copy a player's build (" .. #mates .. ")") or "No other players here"
    widgets.mb_mates.content.hotspot.disabled = #mates == 0 or state.busy
    widgets.mb_mates.content.active = open
    self:_mates_dropdown(open and mates or nil)
    if open then for i = 1, D.mybuild_rows do for _, part in ipairs({"mb_row_", "mb_code_", "mb_del_"}) do widgets[part .. i].content.hotspot.disabled = true end end end
    widgets.mb_empty.visible = #list == 0
    set(widgets.mb_empty, "No saved builds yet. Select a loadout in Inventory, then press Save current loadout (type a name in the link field first to name it).")
    set(widgets.mb_intro, "Click a build to load it (review, then Apply as usual). Copy code shares it; paste a code into the link field or press Import code.")
    widgets.mb_save.content.hotspot.disabled = state.busy
end
View._loadouts = function(self, state)
    local widgets = self._widgets_by_name
    local rows, err = mod.loadout_rows and mod.loadout_rows()
    rows = rows or {}
    local on_tab = self._tab == "loadouts"
    local selected
    for i = 1, D.loadout_rows do
        local w, row = widgets["lo_row_" .. i], rows[i]
        w.visible = on_tab and row ~= nil
        if row then
            if row.selected then selected = row end
            w.content.text, w.content.selected = (row.selected and "> " or "") .. row.label, row.selected
            if row.build then
                w.content.build = tostring(row.build.name) .. (row.build.author and row.build.author ~= "" and ("  by " .. row.build.author) or "")
                    .. (row.stats and ("\n" .. row.stats) or "")
                if #row.changes > 0 then
                    local changes = table.concat(row.changes, ", ")
                    if #changes > 55 then changes = changes:sub(1, 52) .. "..." end
                    w.content.detail, w.content.tone = "UPDATED: " .. changes .. (row.selected and ". Click to update" or ""), "warn"
                else
                    w.content.detail, w.content.tone = "Up to date  |  applied " .. tostring(row.build.applied_at or ""), "ok"
                end
            else
                w.content.build, w.content.detail, w.content.tone = "No build from Lantern Loadout", "Set up by hand", "dim"
            end
            w.content.hotspot.disabled = state.busy or not row.build
        end
    end
    widgets.lo_empty.visible = on_tab and #rows == 0
    set(widgets.lo_empty, err or "No loadouts found for this character.", err and "warn" or "muted")
    set(widgets.lo_intro, selected and ("Selected in Inventory: " .. selected.label .. ". Click a loadout to import its build again; Apply updates the selected loadout. To update another one, select it in Inventory first.")
        or "Your loadouts and the builds on them. Apply always updates the loadout selected in Inventory.")
    widgets.lo_check.content.hotspot.disabled = state.busy or state.update_check ~= nil
    local changed = 0
    for _, row in ipairs(rows) do if row.build and #(row.changes or {}) > 0 then changed = changed + 1 end end
    widgets.lo_update_all.content.hotspot.disabled = state.busy or changed == 0 or state.update_queue ~= nil
    widgets.lo_update_all.content.variant = changed > 0 and "primary" or nil
    set(widgets.lo_update_all, changed > 0 and ("Update all (" .. changed .. ")") or "Update all")
    set(widgets.lo_check, state.update_check and ("Checking " .. (state.update_check.total - #state.update_check.queue) .. " / " .. state.update_check.total .. "...")
        or "Check builds for updates")
end
-- Browse preview ---------------------------------------------------------------
local PREVIEW_WIDGETS = {"pv_similar", "pv_title", "pv_meta", "pv_track", "pv_bg", "pv_loadout_bg", "pv_loadout", "pv_hover", "pv_back", "pv_open", "pv_confirm",
    "pv_show_tree", "pv_show_desc", "pv_desc", "pv_desc_prev", "pv_desc_page", "pv_desc_next", "pv_tree_drag"}
local function preview_loadout(b)
    local lines = {}
    local function list(items, field)
        local out = {}
        for _, x in ipairs(items or {}) do out[#out + 1] = C.clean(x[field] or x.text or "") end
        return table.concat(out, ",  ")
    end
    for i, w in ipairs(b.weapons or {}) do
        lines[#lines + 1] = (i == 1 and "MELEE" or "RANGED") .. "   " .. tostring(w.name) .. (w.rarity and ("  (" .. w.rarity .. ")") or "")
        if #(w.blessings or {}) > 0 then lines[#lines + 1] = "   Blessings: " .. list(w.blessings, "text") end
        if #(w.perks or {}) > 0 then lines[#lines + 1] = "   Perks: " .. list(w.perks, "text") end
        local stats = {}
        for _, s in ipairs(w.stats or {}) do stats[#stats + 1] = tostring(s.name) .. " " .. tostring(s.value) end
        if #stats > 0 then lines[#lines + 1] = "   Stats: " .. table.concat(stats, ", ") end
        lines[#lines + 1] = ""
    end
    if #(b.curios or {}) > 0 then
        lines[#lines + 1] = "CURIOS"
        for i, c in ipairs(b.curios) do
            local parts = {}
            for _, x in ipairs(c.blessings or {}) do parts[#parts + 1] = C.clean(x.text or "") end
            for _, x in ipairs(c.perks or {}) do parts[#parts + 1] = C.clean(x.text or "") end
            lines[#lines + 1] = "   " .. i .. ": " .. table.concat(parts, ",  ")
        end
        lines[#lines + 1] = ""
    end
    if #(b.stimm or {}) > 0 then lines[#lines + 1] = "STIMM LAB   " .. #b.stimm .. " picks (imported with the talents)" end
    return table.concat(lines, "\n")
end
-- Pre-wrapped so a page of the description never overflows its box.
local DESC_WIDTH, DESC_LINES = 104, 25
local function wrap_lines(text)
    local out = {}
    for para in ((text or "") .. "\n"):gmatch("([^\n]*)\n") do
        if para == "" then out[#out + 1] = ""
        else
            local line = ""
            for word in para:gmatch("%S+") do
                if line == "" then line = word
                elseif #line + 1 + #word > DESC_WIDTH then out[#out + 1] = line; line = word
                else line = line .. " " .. word end
                while #line > DESC_WIDTH do out[#out + 1] = line:sub(1, DESC_WIDTH); line = line:sub(DESC_WIDTH + 1) end
            end
            out[#out + 1] = line
        end
    end
    return out
end
View._preview = function(self, state)
    local widgets, p = self._widgets_by_name, state.preview
    local open = p ~= nil
    for _, name in ipairs(PREVIEW_WIDGETS) do widgets[name].visible = open end
    if not open then return end
    local b, e = p.build, p.entry or {}
    if p.loading then
        set(widgets.pv_title, tostring(e.name or "Loading build..."), "gold")
        set(widgets.pv_meta, "Downloading the build page from Gameslantern...", "muted")
        set(widgets.pv_loadout, "")
    elseif p.error then
        set(widgets.pv_title, tostring(e.name or "Build"), "gold")
        set(widgets.pv_meta, "Could not load this build: " .. tostring(p.error), "error")
        set(widgets.pv_loadout, "")
    else
        set(widgets.pv_title, b.name, "gold")
        local meta = {tostring(b.class_name or b.class)}
        if b.author then meta[#meta + 1] = "by " .. b.author end
        if b.patch then meta[#meta + 1] = "Patch: " .. b.patch .. (b.outdated and " (old patch)" or "") end
        if e.likes then meta[#meta + 1] = e.likes .. " likes" end
        meta[#meta + 1] = #b.talents .. " talents"
        set(widgets.pv_meta, table.concat(meta, "   |   "), b.outdated and "warn" or "muted")
        set(widgets.pv_loadout, preview_loadout(b), "text")
    end
    -- Talents or the author's description on the left.
    if self._pv_for ~= p then self._pv_for, self._pv_mode, self._pv_desc_page = p, "tree", 1; if self._zoom then self._zoom.pv_tree = nil end end
    local desc = b and b.description
    local showing_desc = self._pv_mode == "desc" and desc ~= nil
    widgets.pv_show_tree.content.active, widgets.pv_show_desc.content.active = not showing_desc, showing_desc
    widgets.pv_show_desc.content.hotspot.disabled = desc == nil
    widgets.pv_show_desc.content.text = (b and not desc) and "No description" or "Description"
    widgets.pv_desc.visible = showing_desc
    local pages = 1
    if showing_desc then
        if self._pv_wrapped_for ~= desc then self._pv_wrapped_for, self._pv_wrapped = desc, wrap_lines(desc) end
        local lines = self._pv_wrapped
        pages = math.max(1, math.ceil(#lines / DESC_LINES))
        self._pv_desc_page = math.max(1, math.min(self._pv_desc_page or 1, pages))
        local from = (self._pv_desc_page - 1) * DESC_LINES
        local shown = {}
        for i = from + 1, math.min(#lines, from + DESC_LINES) do shown[#shown + 1] = lines[i] end
        set(widgets.pv_desc, table.concat(shown, "\n"), "text")
    end
    for _, name in ipairs({"pv_desc_prev", "pv_desc_page", "pv_desc_next"}) do widgets[name].visible = showing_desc and pages > 1 end
    widgets.pv_desc_prev.content.hotspot.disabled = (self._pv_desc_page or 1) <= 1
    widgets.pv_desc_next.content.hotspot.disabled = (self._pv_desc_page or 1) >= pages
    set(widgets.pv_desc_page, "Page " .. (self._pv_desc_page or 1) .. " of " .. pages)
    self._pv_tree_hidden = showing_desc
    -- Rebuilt when the tree arrives: the preview opens before the download finishes.
    if self._pv_built ~= p or self._pv_built_tree ~= p.tree then
        self._pv_built, self._pv_built_tree = p, p.tree
        local saved = self._tree_widgets
        self._tree_widgets = {}
        if p.tree then self:_build_tree(p.tree, "pv_tree") end
        self._pv_tree, self._tree_widgets = self._tree_widgets, saved
        self._pv_hovered = nil
    end
    if showing_desc then set(widgets.pv_hover, "The author's description, as written on Gameslantern.", "muted")
    elseif not self._pv_hovered then
        -- Compared with your loadout when it's your class; otherwise the hint.
        if self._pv_cmp_for ~= p.tree then
            self._pv_cmp_for, self._pv_cmp = p.tree, nil
            if b and p.tree and p.tree.mine then
                local ok_w, current = pcall(mod.adapter.current_weapons)
                self._pv_cmp = C.compare_text(p.tree.nodes, p.tree.original.nodes, p.tree.layout, b.weapons, ok_w and current or {})
            end
        end
        set(widgets.pv_hover, p.tree_error and ("Talent tree unavailable: " .. p.tree_error) or self._pv_cmp or (b and "Point at a talent to see its name. Gold = picked by this build.") or "",
            self._pv_cmp and "text" or "muted")
    end
    widgets.pv_confirm.content.hotspot.disabled = not b or state.busy
    widgets.pv_open.content.hotspot.disabled = false
end
View._notes = function(self, state, plan, build)
    local lines = {}
    local shopping = self:_shopping(state, plan)
    if #shopping > 0 then
        lines[#lines + 1] = "SHOPPING LIST"
        for _, line in ipairs(shopping) do lines[#lines + 1] = line end
        lines[#lines + 1] = ""
    end
    for _, text in ipairs((plan and plan.warnings) or (build and build.warnings) or {}) do lines[#lines + 1] = "- " .. text end
    if #state.log > 0 then lines[#lines + 1] = ""; lines[#lines + 1] = "Completed steps:" end
    for _, text in ipairs(state.log) do lines[#lines + 1] = "  + " .. text end
    if state.snapshot then lines[#lines + 1] = ""; lines[#lines + 1] = "Snapshot: " .. state.snapshot end
    if #tostring(state.status or "") > STATUS_MAX then lines[#lines + 1] = ""; lines[#lines + 1] = "Full status message:"; lines[#lines + 1] = state.status end
    if #lines == 0 then lines[1] = build and "No notes." or "Notes about the imported build appear here." end
    return lines
end
local function page(lines, page_number, size)
    local out = {}
    for i = (page_number - 1) * size + 1, math.min(#lines, page_number * size) do out[#out + 1] = lines[i] end
    return table.concat(out, "\n")
end

View._refresh = function(self, state, plan, build, progress)
    local widgets = self._widgets_by_name
    -- Header, build card, tabs
    -- Chips first, then the details line after them.
    widgets.outdated.content.badge = build and build.outdated and "OLD PATCH" or ""
    widgets.build_updated.content.badge = build and state.update_notice and "AUTHOR UPDATED" or ""
    local chips = (widgets.outdated.content.badge ~= "" and 104 or 0)
    if widgets.build_updated.offset then widgets.build_updated.offset[1] = chips end
    chips = chips + (widgets.build_updated.content.badge ~= "" and 148 or 0)
    if widgets.build_meta.offset then widgets.build_meta.offset[1] = chips end
    if build then
        set(widgets.build_name, short(build.name, 32), "text")
        local meta = {}
        if build.author then meta[#meta + 1] = "by " .. build.author end
        meta[#meta + 1] = tostring(build.class_name or build.class)
        if build.patch and not build.outdated then meta[#meta + 1] = build.patch end
        meta[#meta + 1] = #build.weapons .. " weapons, " .. #build.talents .. " talents"
        set(widgets.build_meta, short(table.concat(meta, "  |  "), math.floor((450 - chips) / 7.5)))
        set(widgets.hint, "Loaded from " .. tostring(build.source))
    else
        set(widgets.build_name, state.fetch and "Downloading build..." or "No build loaded", "muted")
        set(widgets.build_meta, "Copy a build link, then open this window.")
        local key = mod:get("open_key")
        if gamepad_active() then
            set(widgets.hint, "Controller: LB/RB tabs  |  LT/RT pieces  |  A next step  |  X paste link  |  Y match perks & blessings  |  B close")
        else set(widgets.hint, "Tip: links work from anywhere (browser bar, Discord, with or without https). " ..
            (type(key) == "table" and key[1] and ("Hotkey: " .. tostring(key[1]):upper() .. ".") or "")) end
    end
    widgets.source.content.hotspot.disabled = not (build and C.url(build.source))
    -- Confirmation dialog.
    local confirm = state.confirm
    for _, name in ipairs(D.modal) do widgets[name].visible = confirm ~= nil end
    if confirm then
        set(widgets.modal_title, confirm.title)
        local lines = {}
        for line in (tostring(confirm.body) .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
        if #lines > 26 then local extra = #lines - 25; for _ = 1, extra do table.remove(lines) end; lines[#lines + 1] = "(" .. extra .. " more lines)" end
        set(widgets.modal_text, table.concat(lines, "\n"))
    end
    -- Navigation rail: counts and warnings next to the entries.
    local function badge(tab, text, tone_name) local c = widgets[tab .. "_tab"].content; c.badge, c.badge_tone = text or "", tone_name end
    local notes = plan and #plan.warnings or build and #build.warnings or 0
    badge("notes", notes > 0 and tostring(notes) or "")
    badge("talents", plan and plan.apply_talents and not plan.talent_valid and "!" or "", "warn")
    local ops = state.plan and count(state.plan.operations) or 0
    badge("crafting", ops > 0 and tostring(ops) or "")
    local favourites, history = mod.favorites and count(mod.favorites()) or 0, mod.history and count(mod.history()) or 0
    badge("favourites", favourites > 0 and tostring(favourites) or "")
    badge("history", history > 0 and tostring(history) or "")
    local mastery_key = mod:get("mastery_key")
    widgets.mastery_tab.content.hint = type(mastery_key) == "table" and mastery_key[1] and string.upper(tostring(mastery_key[1])):gsub("^NUMPAD ", "NUM ") or ""
    for _, tab in ipairs(D.tabs) do widgets[tab .. "_tab"].content.active = self._tab == tab end
    local previewing = state.preview ~= nil
    for _, name in ipairs(ALL_TAB_WIDGETS) do widgets[name].visible = false end
    if not previewing then for _, name in ipairs(TAB_WIDGETS[self._tab] or {}) do widgets[name].visible = true end end
    local card = not previewing and not D.library_tabs[self._tab]
    for _, name in ipairs(CARD_WIDGETS) do widgets[name].visible = card end
    self:_preview(state)
    -- Step tracker: done, current, blocked or still to do.
    local steps = {
        {build and "done" or "current", "Import"},
        {plan and "done" or (build and "current" or "todo"), "Review"},
        {plan and (progress.needs_spend and (progress.spend_ok and "done" or "current") or "done") or "todo",
            plan and not progress.needs_spend and "Approve (none)" or "Approve"},
        {progress.applied and "done" or (progress.blocked and "blocked" or (progress.can_apply and "current" or "todo")), "Apply"},
    }
    for i, step in ipairs(steps) do
        local w = widgets["step_" .. i]
        w.content.state, w.content.text = step[1], step[2]
    end
    local busy = state.busy
    widgets.review.content.hotspot.disabled = busy or not build
    widgets.review.content.text = plan and "Re-check" or "Review"
    widgets.review.content.variant = build and not plan and not busy and "primary" or nil
    widgets.spend.visible = plan ~= nil and progress.needs_spend == true
    -- Without Approve spend, Review moves next to Apply.
    if widgets.review.offset then widgets.review.offset[1] = widgets.spend.visible and 0 or 182 end
    widgets.spend.content.hotspot.disabled = busy or progress.spend_ok
    widgets.spend.content.text = progress.spend_ok and "Approved" or "Approve spend"
    widgets.spend.content.variant = progress.needs_spend and not progress.spend_ok and "primary" or nil
    widgets.apply.content.hotspot.disabled = busy or not progress.can_apply
    widgets.apply.content.text = plan and apply_label(plan) or "Apply"
    widgets.restore.content.hotspot.disabled = busy
    local full = mod.adapter.loadout_count and mod.adapter.max_loadouts and mod.adapter.loadout_count() >= mod.adapter.max_loadouts()
    widgets.new_loadout.content.hotspot.disabled = busy or full or false
    widgets.new_loadout.content.text = full and "All loadouts in use" or "New loadout (keep the selected one)"
    widgets.favorite.visible = card and build ~= nil
    local fav = build and mod.is_favorite and mod.is_favorite(build.id)
    widgets.favorite.content.text = fav and "Favourited" or "Favourite"
    widgets.favorite.content.active = fav or false
    widgets.favorite.content.variant = fav and "toggle" or nil
    widgets.url.content.placeholder_text = is_browse(self._tab) and "Type to search builds (e.g. plasma, havoc 40), then press Enter"
        or "Paste a darktide.gameslantern.com build link (Ctrl+V), then press Enter"
    for _, name in ipairs({"paste", "import", "mode_talents", "mode_equipment", "mode_talents_only", "previous_weapon", "next_weapon", "keep_weapon"}) do
        widgets[name].content.hotspot.disabled = busy
    end
    -- Highlight Match until crafting has been planned for this build.
    for _, name in ipairs({"match_overview", "match_equipment", "match_crafting"}) do
        widgets[name].content.hotspot.disabled = busy or not build
        widgets[name].content.variant = build and not busy and not (plan and plan.match_build) and "primary" or nil
        widgets[name].content.text = plan and plan.match_build and "Re-plan perks & blessings" or "Match perks & blessings"
    end
    -- Tab content
    -- Only the visible tab is built; hidden tabs are rebuilt when you switch to them.
    if previewing then
        widgets.page_previous.visible, widgets.page_next.visible, widgets.page_label.visible = false, false, false
        self._dd, self._dd_shown = nil, nil
        for _, name in ipairs(DROPDOWN) do widgets[name].visible = false end
        return
    end
    if self._tab == "overview" then self._overview(self, state, plan, build, progress) end
    if self._tab == "equipment" then self._equipment(self, state, plan, build) end
    if self._tab == "crafting" then self._crafting(self, state, plan, progress) end
    if self._tab == "history" then self:_history(state) end
    if self._tab == "mastery" then self:_mastery(state) end
    if is_browse(self._tab) then self:_browse(state)
    elseif self._tab ~= "mybuilds" then self._dd, self._dd_shown = nil, nil; for _, name in ipairs(DROPDOWN) do widgets[name].visible = false end end
    if self._tab == "loadouts" then self:_loadouts(state) end
    if self._tab == "mybuilds" then self:_mybuilds(state) end
    local paged
    if self._tab == "talents" then paged = self._talents(self, state, plan, build)
    elseif self._tab == "notes" then paged = self._notes(self, state, plan, build) end
    if paged then
        local size = PAGE_SIZE[self._tab]
        self._max_page = math.max(1, math.ceil(#paged / size)); self._page = math.min(self._page, self._max_page)
        set(self._tab == "talents" and widgets.tree_text or widgets.notes, page(paged, self._page, size), self._tab == "talents" and "muted" or "text")
    elseif self._tab ~= "crafting" and self._tab ~= "history" and self._tab ~= "mastery" and self._tab ~= "mybuilds" and not is_browse(self._tab) then self._max_page = 1 end
    local show_pager = (self._max_page or 1) > 1
    widgets.page_previous.visible, widgets.page_next.visible, widgets.page_label.visible = show_pager, show_pager, show_pager
    widgets.page_previous.content.hotspot.disabled = self._page <= 1
    widgets.page_next.content.hotspot.disabled = self._page >= (self._max_page or 1)
    set(widgets.page_label, "Page " .. self._page .. " of " .. (self._max_page or 1))
end

-- Auto Max Mastery state changes outside Lantern Loadout's revisions, so it is
-- polled a few times a second rather than rebuilt with the rest of the page.
View._update_mastery = function(self)
    local widgets = self._widgets_by_name
    if self._tab == "mastery" then self:_mastery(mod.state) end
    local status = mod.mastery_status and mod.mastery_status() or {}
    local family = status.family
    local show = (self._tab == "overview" and not mod.state.preview and (status.need ~= nil or (family and family.active))) and true or false
    for _, name in ipairs(MASTERY_CARD) do widgets[name].visible = show end
    local busy = family and family.busy or false
    -- A running mastery run holds the crafting lock: keep Apply and spending closed.
    if busy then
        widgets.apply.content.hotspot.disabled = true
        widgets.spend.content.hotspot.disabled = true
    end
    if not show then return end
    local button = widgets.max_mastery.content
    local name = status.need and status.need.name or "this weapon"
    button.variant, button.hotspot.disabled = nil, mod.state.busy
    if not status.available then
        button.text, button.hotspot.disabled = "Auto Max Mastery not loaded", true
        set(widgets.mastery_text, "Enable Auto Max Mastery in Mod Options to unlock " .. table.concat(status.need and status.need.reasons or {}, ", ") .. ".", "warn")
        return
    end
    local model = family and family.active and family.model
    if family and family.running then button.text = "Pause mastery run"
    elseif family and family.ready then button.text, button.variant = "Start mastery run (spends resources)", "primary"
    elseif family and family.active then button.text, button.hotspot.disabled = "Reading preview (no spending)...", true
    else button.text = "Max mastery: " .. tostring(name) end
    if model then
        local first = tostring(model.stage or "") .. ((model.estimate and model.estimate ~= "") and ("  |  " .. model.estimate) or "")
        local second = model.last_event or model.xp or ""
        set(widgets.mastery_text, first .. "\n" .. tostring(second), family.running and "gold" or "muted")
    else
        set(widgets.mastery_text, "Locked by weapon mastery: " .. table.concat(status.need and status.need.reasons or {}, ", ") ..
            ". Buys, upgrades and sacrifices grey copies at Brunt's within your Auto Max Mastery limits. Preview first; nothing is spent until you start.", "muted")
    end
end

-- Shoulder buttons (also Z / C, like native menus) switch tabs. The face and
-- trigger buttons share keys used while typing, so they only act on a controller.
View._next_step = function(self)
    local state, progress = mod.state, mod.progress and mod.progress() or {}
    if state.busy then return end
    if not state.build then return self._widgets_by_name.paste.content.hotspot.pressed_callback() end
    if not state.plan then return mod.review() end
    if progress.needs_spend and not progress.spend_ok then return mod.confirm_spending() end
    if progress.can_apply then return mod.apply() end
end
View._handle_shortcuts = function(self, input_service)
    local step = (input_service:get("navigate_primary_left_pressed") and -1) or (input_service:get("navigate_primary_right_pressed") and 1)
    if step then
        local index = 1
        for i, tab in ipairs(D.tabs) do if tab == self._tab then index = i end end
        self:_select_tab(D.tabs[(index - 1 + step) % #D.tabs + 1])
        return
    end
    if not gamepad_active() then return end
    local piece = (input_service:get("navigate_secondary_left_pressed") and -1) or (input_service:get("navigate_secondary_right_pressed") and 1)
    if piece and self._tab == "equipment" then self._weapon = (self._weapon - 1 + piece) % #D.equipment_tabs + 1
    elseif input_service:get("confirm_pressed") then self:_next_step()
    elseif input_service:get("hotkey_menu_special_1") then self._widgets_by_name.paste.content.hotspot.pressed_callback()
    elseif input_service:get("hotkey_menu_special_2") then mod.match_build() end
end
View.update = function(self, dt, t, input_service)
    View.super.update(self, dt, t, input_service)
    local state, widgets = mod.state, self._widgets_by_name
    local url = widgets.url.content
    if url.is_writing and (input_service:get("send_chat_message") or input_service:get("confirm_pressed")) then
        self._import_field()
    elseif input_service:get("back") then
        if state.confirm then mod.confirm_choice(false)
        elseif url.is_writing then url.is_writing = false
        elseif self._dd then self._dd = nil; state.revision = state.revision + 1
        elseif state.preview then mod.preview_close()
        else Managers.ui:close_view(self.view_name); return self._pass_input, self._pass_draw end
    end
    if not url.is_writing then self:_handle_shortcuts(input_service) end
    if state.preview and self._pv_tree and not self._pv_tree_hidden then
        local over
        for _, w in ipairs(self._pv_tree) do if w.content.hotspot and w.content.hotspot.is_hover then over = w; break end end
        if over ~= self._pv_hovered then
            self._pv_hovered = over
            local tree = state.preview.tree
            if over and tree then
                local n = over.content.node
                set(widgets.pv_hover, tostring(tree.talent_titles[n.widget_name] or n.talent) .. (tree.nodes[n.widget_name] and "   (picked by this build)" or ""),
                    tree.nodes[n.widget_name] and "gold" or "muted")
            else self:_preview(state) end
        end
    end
    local hovered_row
    if is_browse(self._tab) and not state.preview then
        for i = 1, D.browse_rows do
            local w = widgets["br_row_" .. i]
            if w.visible and w.content.hotspot.is_hover then hovered_row = i end
        end
    end
    if hovered_row ~= self._br_hovered then
        self._br_hovered = hovered_row
        local e, tip = hovered_row and (self._br_entries or {})[hovered_row], widgets.br_tip
        tip.visible = e ~= nil
        if e then
            tip.content.title, tip.content.text = short(e.name, 46), browse_preview(e)
            local have, missing = self:_owned(e, mod.browse_owned and mod.browse_owned())
            if have and #missing > 0 then tip.content.text = tip.content.text .. "\nNot owned: " .. short(table.concat(missing, ", "), 80)
            elseif have and have > 0 then tip.content.text = tip.content.text .. "\nYou own both weapons." end
            local _, breaks = tip.content.text:gsub("\n", "")
            local h = math.min(D.tip_h, 58 + (breaks + 1) * 19)
            tip.content.height = h
            -- Below the row, or above it near the bottom of the list.
            local y = D.browse_row_y(hovered_row) + 44
            if y + h > D.content.bottom then y = D.browse_row_y(hovered_row) - h - 4 end
            if tip.offset then tip.offset[2] = y - D.browse_row_y(1) end
        end
    end
    self.is_text_input_focused = url.is_writing or false
    mod.typing = self.is_text_input_focused
    if self._cached_build ~= state.build then self._cached_build = state.build; self._tree_widgets = {}; self._tree_plan = nil end
    local plan = state.plan or state.last_plan
    if plan and self._tree_plan ~= plan then
        self._tree_plan = plan
        if self._zoom then self._zoom.tree = nil end
        self:_build_tree(plan)
    end
    local build = state.build
    local progress = mod.progress and mod.progress() or {}
    -- Rebuild text only when something it depends on changes.
    local hovered
    if self._tab == "talents" then
        for _, w in ipairs(self._tree_widgets) do if w.content.hotspot and w.content.hotspot.is_hover then hovered = w; break end end
    end
    -- Mouse wheel zooms the talent tree on screen; click and drag moves it when zoomed in.
    local tree_on_screen = (state.preview and self._pv_tree and not self._pv_tree_hidden and state.preview.tree and "pv_tree")
        or (not state.preview and self._tab == "talents" and plan and "tree") or nil
    local function redraw_tree()
        if tree_on_screen == "pv_tree" then self._pv_built = nil; state.revision = state.revision + 1
        else self:_build_tree(plan); hovered = nil end
    end
    local scroll = input_service:get("scroll_axis")
    local wheel = scroll and scroll[2] or 0
    if tree_on_screen and wheel ~= 0 then
        local w = tree_on_screen == "pv_tree" and self._pv_hovered or hovered
        if self:_zoom_tree(tree_on_screen, wheel, w and w.content.point) then redraw_tree() end
    end
    if not tree_on_screen and wheel ~= 0 and not state.confirm then
        local step = wheel > 0 and -1 or 1
        if state.preview and self._pv_mode == "desc" then
            self._pv_desc_page = math.max(1, (self._pv_desc_page or 1) + step); state.revision = state.revision + 1
        elseif (self._max_page or 1) > 1 then
            self._page = math.max(1, math.min(self._max_page, self._page + step))
        end
    end
    local zm = tree_on_screen and self._zoom and self._zoom[tree_on_screen]
    local cursor = input_service:get("cursor")
    if zm and zm.z > 1 and cursor and input_service:get("left_hold") and (self._drag or widgets[tree_on_screen .. "_drag"].content.hotspot.is_hover) then
        if self._drag then
            local s = self._render_settings and self._render_settings.inverse_scale or 1
            local dx, dy = (cursor[1] - self._drag[1]) * s, (cursor[2] - self._drag[2]) * s
            if dx ~= 0 or dy ~= 0 then
                -- Keep the middle of the view over the tree.
                local area = D.tree_area[tree_on_screen]
                zm.fx = math.max(area.x, math.min(area.x + area.w, zm.fx - dx / zm.z))
                zm.fy = math.max(area.y, math.min(area.y + area.h, zm.fy - dy / zm.z))
                redraw_tree()
            end
        end
        self._drag = {cursor[1], cursor[2]}
    else self._drag = nil end
    -- Hover card for the talent tree on screen (the preview's or the Talents tab's).
    if state.preview and self._pv_tree and not self._pv_tree_hidden and state.preview.tree then
        local t = state.preview.tree
        self:_tree_tip(self._pv_hovered, "pv_tree", t.talent_titles, t.nodes or {}, t.original and t.original.nodes or {}, state.preview.build and state.preview.build.class)
    elseif self._tab == "talents" and plan then
        self:_tree_tip(hovered, "tree", plan.talent_titles, plan.nodes or {}, plan.original and plan.original.nodes or {}, state.build and state.build.class)
    else self:_tree_tip(nil) end
    local k = self._key or {}
    if k.revision ~= state.revision or k.tab ~= self._tab or k.page ~= self._page or k.weapon ~= self._weapon or k.hovered ~= hovered
        or k.plan ~= plan or k.build ~= build or k.busy ~= state.busy or k.fetch ~= state.fetch then
        k.revision, k.tab, k.page, k.weapon, k.hovered, k.plan, k.build, k.busy, k.fetch =
            state.revision, self._tab, self._page, self._weapon, hovered, plan, build, state.busy, state.fetch
        self._key = k
        self:_refresh(state, plan, build, progress)
        self._mastery_timer = 0 -- re-apply the mastery lock right after a rebuild
    end
    self._mastery_timer = (self._mastery_timer or 0) - dt
    if self._mastery_timer <= 0 or self._mastery_tab ~= self._tab then
        self._mastery_timer, self._mastery_tab = 0.25, self._tab
        self:_update_mastery()
    end
    if self._tab == "mybuilds" and mod.teammates then
        self._mates_timer = (self._mates_timer or 0) - dt
        if self._mates_timer <= 0 then
            self._mates_timer = 1
            if #mod.teammates() ~= (self._mates_seen or 0) then state.revision = state.revision + 1 end
        end
    end
    self._context_timer = (self._context_timer or 0) - dt
    if self._context_timer <= 0 then
        self._context_timer = 0.5
        set(widgets.context, context_line())
    end
    local dots = state.busy and math.floor(t * 3) % 4 or 0
    if self._status_src ~= state.status or self._status_dots ~= dots then
        self._status_src, self._status_dots = state.status, dots
        local text = tostring(state.status or "")
        if #text > STATUS_MAX then text = short(text, STATUS_MAX - 20) .. " (full text: Notes)" end
        widgets.status.content.text = text .. string.rep(".", dots)
    end
    local kind = state.kind or "info"
    if state.busy and kind ~= "error" then kind = "busy" end
    widgets.status.content.tone, widgets.status.content.label = kind, STATUS_LABELS[kind] or "INFO"
    return self._pass_input, self._pass_draw
end
-- BaseView draws every widget and the game still positions hidden ones; the
-- window has several hundred across its tabs, so only visible ones are drawn.
View._draw_widgets = function(self, dt, t, input_service, ui_renderer, render_settings)
    local widgets = self._widgets
    for i = 1, #widgets do
        local widget = widgets[i]
        if widget.visible ~= false and widget.name ~= "tree_tip" and not MODAL[widget.name] then UIWidget.draw(widget, ui_renderer) end
    end
end
View.draw = function(self, dt, t, input_service, layer)
    -- With the dialog open, everything but the dialog ignores the mouse (the game's own way).
    local modal = mod.state.confirm ~= nil
    local real_input = input_service
    if modal and input_service.null_service then input_service = input_service:null_service() end
    View.super.draw(self, dt, t, input_service, layer)
    if mod.state.preview and self._pv_tree and #self._pv_tree > 0 and not self._pv_tree_hidden then
        UIRenderer.begin_pass(self._ui_renderer, self._ui_scenegraph, input_service, dt, self._render_settings)
        for _, widget in ipairs(self._pv_tree) do UIWidget.draw(widget, self._ui_renderer) end
        if self._tip_for then UIWidget.draw(self._widgets_by_name.tree_tip, self._ui_renderer) end
        UIRenderer.end_pass(self._ui_renderer)
    elseif self._tab == "talents" and #self._tree_widgets > 0 then
        UIRenderer.begin_pass(self._ui_renderer, self._ui_scenegraph, input_service, dt, self._render_settings)
        for _, widget in ipairs(self._tree_widgets) do UIWidget.draw(widget, self._ui_renderer) end
        if self._tip_for then UIWidget.draw(self._widgets_by_name.tree_tip, self._ui_renderer) end
        UIRenderer.end_pass(self._ui_renderer)
    end
    if modal then
        UIRenderer.begin_pass(self._ui_renderer, self._ui_scenegraph, real_input, dt, self._render_settings)
        for _, name in ipairs(D.modal) do UIWidget.draw(self._widgets_by_name[name], self._ui_renderer) end
        UIRenderer.end_pass(self._ui_renderer)
    end
end
-- /ll_perf: measures the window's own work per frame inside the game, to find
-- what is slow on a given PC. Off unless switched on; nothing is changed.
local function perf_clock()
    local o = (Mods and Mods.lua and Mods.lua.os) or os
    return o and o.clock and o.clock() or 0
end
local perf = {stats = {}}
mod.view_perf = perf
local function record(key, ms)
    local s = perf.stats[key] or {n = 0, sum = 0, max = 0}
    perf.stats[key] = s
    s.n, s.sum, s.max = s.n + 1, s.sum + ms, math.max(s.max, ms)
end
function perf.report()
    local keys = {}
    for k in pairs(perf.stats) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return perf.stats[a].sum > perf.stats[b].sum end)
    local lines = {}
    for i, k in ipairs(keys) do
        local s = perf.stats[k]
        if i <= 8 then lines[#lines + 1] = string.format("%s: %.2f ms avg, %.1f ms max (x%d)", k, s.sum / s.n, s.max, s.n) end
    end
    perf.stats = {}
    return lines
end
local function timed(name, fn)
    return function(self, ...)
        if not perf.enabled then return fn(self, ...) end
        local t0 = perf_clock()
        local a, b = fn(self, ...)
        record(name == "_refresh" and ("refresh " .. tostring(self._tab)) or name, (perf_clock() - t0) * 1000)
        if name == "update" then
            perf.next_report = perf.next_report or perf_clock() + 3
            if perf_clock() >= perf.next_report then
                perf.next_report = perf_clock() + 3
                for _, line in ipairs(perf.report()) do mod:echo("[perf] " .. line) end
            end
        end
        return a, b
    end
end
for _, name in ipairs({"update", "draw", "_refresh", "_update_mastery", "_overview", "_equipment", "_crafting", "_talents",
    "_browse", "_loadouts", "_mastery", "_history", "_build_tree", "_draw_widgets"}) do
    if View[name] then View[name] = timed(name, View[name]) end
end
local real_context = mod.adapter.context
if real_context then
    mod.adapter.context = function(...)
        if not perf.enabled then return real_context(...) end
        local t0 = perf_clock()
        local results = {pcall(real_context, ...)}
        record("game: loadout/character lookup", (perf_clock() - t0) * 1000)
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2)
    end
end
return View
