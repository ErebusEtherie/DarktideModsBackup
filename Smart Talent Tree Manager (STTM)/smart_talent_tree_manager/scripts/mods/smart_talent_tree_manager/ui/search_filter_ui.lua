-- SearchFilterUI — search pattern with localized names
local SearchFilterUI = {}
local mod = get_mod("smart_talent_tree_manager")
local DebugFileLog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }

local STTM_ref = nil
local search_query = ""
local search_results = {}
local highlighted_nodes = {}

function SearchFilterUI.initialize(sttm)
    STTM_ref = sttm
end

function SearchFilterUI.set_query(query)
    search_query = query or ""
    SearchFilterUI._perform_search()
end

function SearchFilterUI.get_query()
    return search_query
end

function SearchFilterUI.get_results()
    return search_results
end

function SearchFilterUI.has_active_filters()
    return search_query ~= ""
end

function SearchFilterUI.clear_query()
    search_query = ""
    search_results = {}
    highlighted_nodes = {}
end

function SearchFilterUI.clear_highlights()
    highlighted_nodes = {}
    pcall(function()
        local overlay = STTM_ref and STTM_ref.talent_tree_overlay
        if overlay then
            if overlay.clear_search_highlights then
                pcall(overlay.clear_search_highlights)
            end
            if overlay.clear_highlights then
                pcall(overlay.clear_highlights)
            end
        end
    end)
end

-- Localize a string if it's a localization key
local function localize_if_key(value)
    if type(value) ~= "string" then return nil end
    local lm = Managers and Managers.localization
    if lm and lm._lookup then
        local ok, localized = pcall(function() return lm:_lookup(value) end)
        if ok and type(localized) == "string" and localized ~= "" then
            return localized
        end
    end
    local ok, localized = pcall(Localize, value)
    if ok and type(localized) == "string" and localized ~= "" then
        return localized
    end
    return value
end

-- Strip localization template placeholders ({key} / {key:%s}) and ED color
-- markup ({#color(...)}) from a string so raw templates and color tags never
-- leak into the UI. Keeps resolved numbers intact.
local function clean_desc_text(s)
    if type(s) ~= "string" or s == "" then return "" end
    s = s:gsub("{#[^}]*}", "")
    s = s:gsub("{%s*[%w_]+%s*:?[^}]*}", "")
    s = s:gsub("%f[%a][Ll][Oo][Cc]_[%w_]+", "")
    s = s:gsub("<[Uu]nlocalized[^>]*>", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    return s
end

-- Build a clean, localized description for a talent. Primary path: the game's
-- TalentLayoutParser.talent_description via SynergyDetector.localize_desc, which
-- resolves find_value / damage profiles / per-index & multi-line descriptions
-- exactly like the talent tree tooltip and strips leftover LOC_ keys. Falls back
-- to the bare layout parser and finally to a plain localization.
local function build_desc_text(talent, pts)
    if type(talent) ~= "table" then return "" end
    pts = pts or 1

    -- Primary: ED-aware localizer, game parser inside (values + no LOC leaks).
    local sd = STTM_ref and STTM_ref.synergy_detector
    if sd and sd.localize_desc then
        local ok, text = pcall(sd.localize_desc, talent, pts)
        if ok and type(text) == "string" and text ~= "" then
            local cleaned = clean_desc_text(text)
            if cleaned ~= "" then return cleaned end
        end
    end

    -- Fallback: bare game layout parser (formatted values).
    local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
    local text = ""
    pcall(function()
        local desc = TalentLayoutParser.talent_description(talent, pts, {255,255,255,255})
        if type(desc) == "string" then text = desc end
    end)
    text = clean_desc_text(text)
    if text ~= "" then return text end

    -- Final fallback: plain localization of the description key.
    local key = talent.description or talent.desc
    if type(key) == "string" and key ~= "" then
        text = clean_desc_text(localize_if_key(key))
    end
    return text
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SEARCH — search pattern
-- ═══════════════════════════════════════════════════════════════════════════

function SearchFilterUI._perform_search()
    if not STTM_ref then return end
    local view = STTM_ref.talent_tree_hooks and STTM_ref.talent_tree_hooks.get_view and STTM_ref.talent_tree_hooks.get_view()
    if not view then search_results = {}; return end

    local Archetypes = require("scripts/settings/archetype/archetypes")

    local layout = view.get_active_layout and view:get_active_layout()
    local arch_name = layout and layout.archetype_name
    local archetype = arch_name and Archetypes[arch_name]
    if not archetype or not archetype.talents then
        search_results = {}; highlighted_nodes = {}; return
    end

    local query = search_query or ""
    local query_lower = string.lower(query)
    search_results = {}
    highlighted_nodes = {}

    if query_lower == "" then
        -- Empty query: clear any leftover search highlights so the tree is
        -- not tinted by a previous search (e.g. after selecting a result).
        pcall(function()
            local overlay = STTM_ref and STTM_ref.talent_tree_overlay
            if overlay then
                if overlay.clear_search_highlights then
                    pcall(overlay.clear_search_highlights)
                end
            end
        end)
        return
    end

    local widgets_by_name = view._widgets_by_name
    if not widgets_by_name then return end

    for node_name, widget in pairs(widgets_by_name) do
        local node = view._node_by_name and view:_node_by_name(node_name)
        if node and node.talent then
            local talent_name = type(node.talent) == "string" and node.talent or node.talent.name
            if talent_name and talent_name ~= "not_selected" then
                local talent = archetype.talents[talent_name]
                if talent then
                    local tier = view._node_widget_tiers and view._node_widget_tiers[node.widget_name] or 0
                    local pts = math.max((tier or 0) * (node.cost or 1), 1)

                    -- Get LOCALIZED talent description (cleaned of {placeholder} templates)
                    local desc_text = build_desc_text(talent, pts)

                    -- Get LOCALIZED talent name
                    local display_name = localize_if_key(talent.display_name) or localize_if_key(talent.name) or talent_name

                    local match = false
                    local priority = 2  -- default: description match
                    if desc_text ~= "" then
                        match = string.find(string.lower(desc_text), query_lower, 1, true) ~= nil
                    end
                    if not match then
                        match = string.find(string.lower(display_name), query_lower, 1, true) ~= nil
                        if match then priority = 1 end  -- title match = highest priority
                    end

                    if match then
                        local match_pos = 999
                        local dp = string.find(string.lower(display_name), query_lower, 1, true)
                        if dp then match_pos = dp end
                        -- Get icon from layout node (the real talent icon path)
                        local icon_path = node.icon or ""
                        if icon_path == "" or not string.match(icon_path, "^content/") then
                            icon_path = talent.icon or talent.large_icon or talent.small_icon or talent.hud_icon or ""
                        end
                        table.insert(search_results, {
                            id = node_name,
                            name = display_name,
                            description = desc_text,
                            icon = icon_path,
                            talent = talent,
                            tier = tier,
                            widget_name = node.widget_name,
                            priority = priority,
                            _match_pos = match_pos,
                        })
                        highlighted_nodes[node_name] = true
                    end
                end
            end
        end
    end

    -- Sort: title matches first, then by match position (earlier = better)
    table.sort(search_results, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        local pa = a._match_pos or 999
        local pb = b._match_pos or 999
        return pa < pb
    end)

    -- Exact-match collapse: when the query fully equals a talent's localized
    -- display name, show ONLY that talent so a completed word drops straight
    -- to the single 100% match instead of keeping every intermediate result.
    if query_lower ~= "" then
        local exact = {}
        for _, r in ipairs(search_results) do
            local dn = string.lower(r.name or "")
            if dn == query_lower then exact[#exact + 1] = r end
        end
        if #exact > 0 then
            search_results = exact
            table.clear(highlighted_nodes)
            for _, r in ipairs(search_results) do
                if r.id then highlighted_nodes[r.id] = true end
            end
        end
    end

    -- Highlight matching nodes on tree
    pcall(function()
        local overlay = STTM_ref and STTM_ref.talent_tree_overlay
        if overlay then
            if query_lower ~= "" then
                local ids = {}
                for nid in pairs(highlighted_nodes) do table.insert(ids, nid) end
                overlay.search_query = query
                overlay.search_results = search_results
                if overlay.set_search_highlights then
                    pcall(overlay.set_search_highlights, ids)
                end
                if overlay.set_search_results then
                    pcall(overlay.set_search_results, search_results, query)
                end
            else
                overlay.search_query = ""
                overlay.search_results = {}
                if overlay.clear_search_highlights then
                    pcall(overlay.clear_search_highlights)
                end
            end
        end
    end)

    DebugFileLog.write("[STTM] Search: " .. #search_results .. " results for '" .. tostring(query) .. "'")
end

function SearchFilterUI.get_highlighted_nodes()
    return highlighted_nodes
end

return SearchFilterUI
