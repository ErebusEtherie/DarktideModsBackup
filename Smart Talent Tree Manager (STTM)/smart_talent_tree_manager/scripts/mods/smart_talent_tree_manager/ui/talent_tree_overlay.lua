local TalentTreeOverlay = {}
local mod = get_mod("smart_talent_tree_manager")
local DebugFileLog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }

local STTM_ref = nil
local is_open = false
local overlay_widget = nil
local search_query = ""
local search_results = {}
local show_stat_panel = true
local diff_mode = false
local diff_result = nil

-- Highlight state for comparison mode
local highlight_data = {
    added_ids = {},
    removed_ids = {},
    is_active = false,
}

function TalentTreeOverlay.initialize(sttm)
    STTM_ref = sttm
    DebugFileLog.write("[STTM] TalentTreeOverlay: Initializing...")
end

function TalentTreeOverlay.toggle()
    is_open = not is_open
    -- Toggle widget visibility (single source of truth: widget._hidden)
    if STTM_ref and STTM_ref.talent_tree_hooks then
        local view = STTM_ref.talent_tree_hooks.get_view()
        if view and view._sttm_overlay_widget then
            view._sttm_overlay_widget._hidden = (not is_open) or nil
        end
    end
    if is_open then
        TalentTreeOverlay._on_open()
        if STTM_ref and STTM_ref.tree_resizer then
            pcall(STTM_ref.tree_resizer.set_width_scale, STTM_ref.tree_resizer, 0.7)
        end
        DebugFileLog.write("[STTM] Overlay OPENED")
    else
        TalentTreeOverlay._on_close()
        if STTM_ref and STTM_ref.tree_resizer then
            pcall(STTM_ref.tree_resizer.restore, STTM_ref.tree_resizer)
        end
        DebugFileLog.write("[STTM] Overlay CLOSED")
    end
end

function TalentTreeOverlay._on_open()
    DebugFileLog.write("[STTM] Overlay opened")
    TalentTreeOverlay._refresh_stats()
end

function TalentTreeOverlay._on_close()
    DebugFileLog.write("[STTM] Overlay closed")
    search_query = ""
    search_results = {}
    TalentTreeOverlay.clear_all_highlights()
    TalentTreeOverlay.clear_highlights()
end

function TalentTreeOverlay.on_talent_tree_closed()
    is_open = false
end

function TalentTreeOverlay.on_talent_tree_opened(view)
    is_open = true
    -- Show the widget again when (re)entering the tree, e.g. after a mod
    -- reload (F10) which resets module state.
    if view and view._sttm_overlay_widget then
        view._sttm_overlay_widget._hidden = nil
        view._sttm_overlay_widget.visible = true
    end
    TalentTreeOverlay._refresh_stats()
end

function TalentTreeOverlay._refresh_stats()
    if not STTM_ref then return end

    local archetype = nil
    local ok, result = pcall(function()
        return STTM_ref.talent_tree_hooks.get_current_archetype()
    end)
    if ok then archetype = result end
    if not archetype then return end

    local build = nil
    ok, result = pcall(STTM_ref.get_current_build, STTM_ref)
    if ok then build = result end
    if not build then return end

    local stats = nil
    local ok2, result2 = pcall(STTM_ref.calculate_stats, STTM_ref, build.talent_ids, archetype)
    if ok2 and result2 then
        stats = result2
        DebugFileLog.write("[STTM] Stats refreshed for " .. tostring(archetype))
    end
end

function TalentTreeOverlay.search_talents(query)
    if not STTM_ref then return {} end

    search_query = query or ""

    if search_query == "" then
        search_results = {}
        return {}
    end

    local archetype = nil
    local ok, result = pcall(function()
        return STTM_ref.talent_tree_hooks.get_current_archetype()
    end)
    archetype = ok and result or "veteran"

    local ok2, results = pcall(function()
        return STTM_ref.talent_parser.search_nodes(archetype, search_query, { tier = {}, type = {}, stats = {} })
    end)
    if ok2 then
        search_results = results or {}
    else
        search_results = {}
    end

    return search_results
end

function TalentTreeOverlay.get_search_results()
    return search_results
end

function TalentTreeOverlay.get_search_query()
    return search_query
end

function TalentTreeOverlay.set_search_results(results, query)
    search_results = results or {}
    search_query = query or ""
end

function TalentTreeOverlay.toggle_stat_panel()
    show_stat_panel = not show_stat_panel
    return show_stat_panel
end

function TalentTreeOverlay.is_stat_panel_visible()
    return show_stat_panel
end

function TalentTreeOverlay.set_diff_mode(enabled)
    diff_mode = enabled
    if enabled then
        TalentTreeOverlay._compute_diff()
    else
        diff_result = nil
    end
end

function TalentTreeOverlay._compute_diff()
    if not STTM_ref then return end

    local build = nil
    local ok, result = pcall(STTM_ref.get_current_build, STTM_ref)
    if ok then build = result end
    if not build then return end

    local baseline = nil
    ok, result = pcall(function()
        if STTM_ref.build_history then
            return STTM_ref.build_history.get_current()
        end
        return nil
    end)
    baseline = ok and result or nil
    if not baseline then
        ok, result = pcall(STTM_ref.get_previous_build, STTM_ref)
        baseline = ok and result or nil
    end
    if not baseline then
        diff_result = { added = {}, removed = {}, unchanged = {} }
        return
    end

    local archetype = build.archetype
    local tree = nil
    ok, result = pcall(STTM_ref.get_talent_tree, STTM_ref, archetype)
    if ok then tree = result end
    if not tree then return end

    diff_result = {
        added = {},
        removed = {},
        unchanged = {},
    }

    local current_set = {}
    for _, node_id in ipairs(build.talent_ids) do
        current_set[node_id] = true
    end

    local baseline_set = {}
    for _, node_id in ipairs(baseline.talent_ids) do
        baseline_set[node_id] = true
    end

    for node_id, node in pairs(tree.nodes) do
        local in_current = current_set[node_id]
        local in_baseline = baseline_set[node_id]

        if in_current and in_baseline then
            table.insert(diff_result.unchanged, node)
        elseif in_current and not in_baseline then
            table.insert(diff_result.added, node)
        elseif not in_current and in_baseline then
            table.insert(diff_result.removed, node)
        end
    end
end

function TalentTreeOverlay.get_diff_result()
    return diff_result
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HIGHLIGHT SYSTEM (diff + search parallel)
-- ═══════════════════════════════════════════════════════════════════════════

local search_highlight_ids = {}
local synergy_highlight_ids = {}
local original_node_colors = {}

local function _store_original_color(node_id, color)
    if original_node_colors[node_id] == nil and color ~= nil then
        original_node_colors[node_id] = { color[1], color[2], color[3], color[4] }
    end
end

local function _restore_colors(view)
    if not view then return end
    pcall(function()
        if view._talent_grid and view._talent_grid._talents then
            for node_id, talent in pairs(view._talent_grid._talents) do
                if original_node_colors[node_id] and talent.widget and talent.widget.style then
                    talent.widget.style.color = original_node_colors[node_id]
                end
            end
        end
        if view._nodes then
            for _, node in pairs(view._nodes) do
                if original_node_colors[node.id] and node.widget and node.widget.style then
                    node.widget.style.color = original_node_colors[node.id]
                end
            end
        end
        -- Unified tree restore
        if view._widgets_by_name then
            for node_name, widget in pairs(view._widgets_by_name) do
                if original_node_colors[node_name] and widget.style then
                    widget.style.color = original_node_colors[node_name]
                end
            end
        end
        original_node_colors = {}
    end)
end

function TalentTreeOverlay.set_highlight_data(added_ids, removed_ids)
    highlight_data.added_ids = {}
    for _, id in ipairs(added_ids or {}) do highlight_data.added_ids[id] = true end
    highlight_data.removed_ids = {}
    for _, id in ipairs(removed_ids or {}) do highlight_data.removed_ids[id] = true end
    highlight_data.is_active = true
end

function TalentTreeOverlay.clear_highlights()
    local view = TalentTreeOverlay._get_view()
    _restore_colors(view)
    highlight_data.added_ids = {}
    highlight_data.removed_ids = {}
    highlight_data.is_active = false
end

local function _resolve_talent_node(view, key)
    if not view or type(key) ~= "string" then return nil end
    local wbn = view._widgets_by_name
    if not wbn or type(wbn) ~= "table" then return nil end
    -- 1) The key may already BE a widget name (search path passes those).
    if wbn[key] then return key, wbn[key] end
    local stripped = key:gsub("^%w+_", "")
    -- 2) Scan the real tree widgets: match node.talent / node.id / content.
    for wname, wg in pairs(wbn) do
        if type(wg) == "table" then
            local c = wg.content
            if type(c) == "table" then
                local cn = c.talent_id or c.talent_name or c.talent
                if type(cn) == "table" then cn = cn.name or cn.id end
                if cn == key or cn == stripped then return wname, wg end
            end
            local nod = nil
            if view._node_by_name then
                local rok, rv = pcall(function() return view:_node_by_name(wname) end)
                if rok and type(rv) == "table" then nod = rv end
            end
            if nod then
                local nt = nod.talent
                if type(nt) == "table" then nt = nt.name or nt.id end
                if nt == key or nt == stripped then return wname, wg end
                local nid = nod.id
                if type(nid) == "string" and (nid == key or nid == stripped) then return wname, wg end
            end
        end
    end
    -- 3) Last chance: scan the view's node list for a talent match.
    if view._nodes and type(view._nodes) == "table" then
        for _, nod in pairs(view._nodes) do
            if type(nod) == "table" then
                local nt = nod.talent
                if type(nt) == "table" then nt = nt.name or nt.id end
                if nt == key or nt == stripped then
                    local wn = nod.widget_name or (nod.widget and nod.widget.name) or nod.id
                    if type(wn) == "string" then
                        if wbn[wn] then return wn, wbn[wn] end
                        if nod.widget then return wn, nod.widget end
                    end
                end
            end
        end
    end
    return nil
end

-- Two independent highlight sets coexist: search pins (search_highlight_ids)
-- and the synergy-selection highlight (synergy_highlight_ids). Clearing one
-- never affects the other; update_highlights flags any widget in either set.
local function _resolve_into(target_set, node_ids, log_tag)
    local view = TalentTreeOverlay._get_view()
    _restore_colors(view)
    for k in pairs(target_set) do target_set[k] = nil end
    local ids = node_ids or {}
    local resolved = 0
    local unresolved = {}
    local seen = {}
    for _, id in ipairs(ids) do
        local wname, wg = _resolve_talent_node(view, id)
        if wname and not seen[wname] then
            seen[wname] = true
            resolved = resolved + 1
            target_set[wname] = true
            if wg then wg._sttm_highlight = true end
        elseif not wname and #unresolved < 8 then
            unresolved[#unresolved + 1] = tostring(id)
        end
    end
    TalentTreeOverlay._apply_highlights_to_view()
    DebugFileLog.write("[STTM] " .. log_tag .. " resolved=" .. tostring(resolved) .. "/" .. tostring(#ids)
        .. (#unresolved > 0 and " unresolved=" .. table.concat(unresolved, ",") or ""))
    return resolved
end

function TalentTreeOverlay.set_search_highlights(node_ids)
    return _resolve_into(search_highlight_ids, node_ids, "set_search_highlights")
end

function TalentTreeOverlay.set_synergy_highlights(node_ids)
    return _resolve_into(synergy_highlight_ids, node_ids, "set_synergy_highlights")
end

function TalentTreeOverlay.clear_search_highlights()
    search_highlight_ids = {}
    TalentTreeOverlay._apply_highlights_to_view()
end

function TalentTreeOverlay.clear_synergy_highlights()
    synergy_highlight_ids = {}
    TalentTreeOverlay._apply_highlights_to_view()
end

function TalentTreeOverlay.clear_all_highlights()
    search_highlight_ids = {}
    synergy_highlight_ids = {}
    local view = TalentTreeOverlay._get_view()
    _restore_colors(view)
    -- Reset the per-widget highlight flag too, otherwise the UIWidget.draw
    -- hook keeps tinting the widgets even though both sets are empty.
    if view and view._widgets_by_name then
        for _, widget in pairs(view._widgets_by_name) do
            widget._sttm_highlight = false
        end
    end
end

function TalentTreeOverlay.get_highlight_data()
    if not highlight_data.is_active and not next(search_highlight_ids) then return nil end
    return {
        added_ids = highlight_data.added_ids,
        removed_ids = highlight_data.removed_ids,
        search_ids = search_highlight_ids,
    }
end

local SEARCH_COLOR = { 50, 150, 255, 80 }
local DIFF_ADDED_COLOR = { 0, 255, 0, 80 }
local DIFF_REMOVED_COLOR = { 255, 0, 0, 80 }

function TalentTreeOverlay._get_node_color(node_id)
    if highlight_data.is_active then
        if highlight_data.added_ids[node_id] then return DIFF_ADDED_COLOR end
        if highlight_data.removed_ids[node_id] then return DIFF_REMOVED_COLOR end
    end
    if search_highlight_ids[node_id] then return SEARCH_COLOR end
    if synergy_highlight_ids[node_id] then return SEARCH_COLOR end
    return nil
end

function TalentTreeOverlay._get_view()
    local view = nil
    if STTM_ref and STTM_ref.talent_tree_hooks then
        pcall(function() view = STTM_ref.talent_tree_hooks.get_view() end)
    end
    return view
end

function TalentTreeOverlay._apply_highlights_to_view()
    local view = TalentTreeOverlay._get_view()
    if not view then return end
    TalentTreeOverlay.update_highlights(view)
end

function TalentTreeOverlay.update_highlights(view)
    if not view then return end
    local ok, err = pcall(function()
        local has_any = highlight_data.is_active or next(search_highlight_ids) or next(synergy_highlight_ids)
        if not has_any then
            _restore_colors(view)
            if view._widgets_by_name then
                for _, widget in pairs(view._widgets_by_name) do
                    widget._sttm_highlight = false
                end
            end
            return
        end

        -- Use _highlight flag pattern (standard search highlight)
        if view._widgets_by_name then
            for node_name, widget in pairs(view._widgets_by_name) do
                widget._sttm_highlight = (search_highlight_ids[node_name] == true)
                    or (synergy_highlight_ids[node_name] == true)
            end
        end
    end)
    if not ok and mod:get("debug_enabled") then
        mod:warning("[STTM] Failed to update highlights: " .. tostring(err))
    end
end

function TalentTreeOverlay.is_diff_mode()
    return diff_mode
end

function TalentTreeOverlay.get_is_open()
    return is_open
end

return TalentTreeOverlay