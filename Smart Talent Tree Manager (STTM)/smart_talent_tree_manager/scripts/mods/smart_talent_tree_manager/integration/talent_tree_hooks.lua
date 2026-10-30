local TalentTreeHooks = {}
local mod = get_mod("smart_talent_tree_manager")
local TalentOverlayWidget = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/ui/talent_overlay_widget")
if not TalentOverlayWidget then TalentOverlayWidget = { update = function() end, create_definition = function() return {} end } end
local DebugFileLog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }
local UIWidget = nil; pcall(function() UIWidget = require("scripts/managers/ui/ui_widget") end)
if not UIWidget then UIWidget = { create_definition = function() return {} end } end

local talent_tree_view, current_view_talents = nil, {}
local cached_archetype, drag_state = nil, nil
local _logged_v_block_action = nil
-- Drag is armed only by a press that STARTED inside the panel. A left-click
-- that begins on a tree node (base-game add / TalentRefundBelow exclusive-swap)
-- is never stolen, even if the mouse then moves over the panel while held.
local drag_arm = false

-- Live UI resolution scale (the renderer scales widget offsets by
-- RESOLUTION_LOOKUP.scale; the cursor is in raw device pixels). Mouse
-- hit-testing must convert pixels to panel-local units via this factor.
function TalentTreeHooks._ui_scale(s)
    local rs = s and s._ui_renderer and s._ui_renderer.scale
    if rs and rs > 0 then return rs end
    if RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.scale and RESOLUTION_LOOKUP.scale > 0 then return RESOLUTION_LOOKUP.scale end
    return 1
end
local _ui_scale = TalentTreeHooks._ui_scale

-- Convert a raw pixel cursor into panel-local units (scale = UI resolution
-- scale), so relative hit-test rects below are resolution independent.
function TalentTreeHooks._normalize_cursor(cx, cy, ox, oy, scale)
    scale = scale or 1
    return (cx - ox * scale) / scale, (cy - oy * scale) / scale
end

-- The game emits <unlocalized "KEY": string not found> for missing loc keys;
-- never surface that sentinel in the synergy tooltip.
local function _clean_tooltip_text(s)
    if type(s) ~= "string" then return "" end
    return (s:gsub("<[Uu]nlocalized[^>]*>", ""))
end

-- Resolve a talent's real rendered icon from the tree layout (the same source
-- the search list uses), used as a fallback for stat-hover icons. Mirrors the
-- tid->node resolution used for tree highlighting so every contributor can be
-- found regardless of whether it is part of a synergy.
local function _sttm_icon_from(o)
    if type(o) ~= "table" then return "" end
    for _, k in ipairs({ "icon", "large_icon", "small_icon", "hud_icon" }) do
        local v = o[k]
        if type(v) == "string" and v:match("^content/") then return v end
    end
    local t = o.talent
    if type(t) == "table" then
        for _, k in ipairs({ "icon", "large_icon", "small_icon", "hud_icon" }) do
            local v = t[k]
            if type(v) == "string" and v:match("^content/") then return v end
        end
    end
    return ""
end

local function _sttm_node_icon(view, tid)
    if not view or type(tid) ~= "string" then return "" end
    local stripped = tid:gsub("^%w+_", "")
    local function _matches(node)
        if type(node) ~= "table" then return false end
        local nt = node.talent
        if type(nt) == "table" then nt = nt.name or nt.id end
        if nt == tid or nt == stripped then return true end
        local nid = node.id
        return type(nid) == "string" and (nid == tid or nid == stripped) or false
    end
    local wbn = view._widgets_by_name
    if type(wbn) == "table" then
        for wname, wg in pairs(wbn) do
            if type(wg) == "table" and view._node_by_name then
                local ok, node = pcall(function() return view:_node_by_name(wname) end)
                if ok and _matches(node) then
                    local ic = _sttm_icon_from(node)
                    if ic ~= "" then return ic end
                end
            end
        end
    end
    if view._nodes and type(view._nodes) == "table" then
        for _, nod in pairs(view._nodes) do
            if _matches(nod) then
                local ic = _sttm_icon_from(nod)
                if ic ~= "" then return ic end
            end
        end
    end
    if type(wbn) == "table" then
        for _, wg in pairs(wbn) do
            if type(wg) == "table" then
                local c = wg.content
                if type(c) == "table" then
                    local cn = c.talent_id or c.talent_name or c.talent
                    if type(cn) == "table" then cn = cn.name or cn.id end
                    if cn == tid or cn == stripped then
                        local ic = _sttm_icon_from(wg)
                        if ic ~= "" then return ic end
                    end
                end
            end
        end
    end
    return ""
end

-- ── Panel-content throttle ──────────────────────────────────────────────
-- The overlay rebuild (get_panel_data -> get_current_stats over every talent
-- in the build, incl. BuffTemplates walks and Localize calls) used to run on
-- EVERY rendered frame, a visible per-frame cost that made dragging stutter
-- and the tree's wheel-scroll feel unresponsive. Rebuild only when the CONTENT
-- actually changed (selected talents, archetype, search query, picked search
-- result, compact/diff mode) or the hover target moved. Everything below is a
-- cheap signature over data already computed.
local _panel_sig_cache = nil
local _panel_hover_cache = nil
local _panel_wait_cache = nil

local function _panel_content_sig(view)
    local parts = { cached_archetype or "?" }
    local ids = {}
    for tid in pairs(current_view_talents) do ids[#ids + 1] = tid end
    table.sort(ids)
    parts[#parts + 1] = table.concat(ids, ",")
    local sttm = rawget(_G, "STTM")
    if sttm and sttm.search_filter_ui and sttm.search_filter_ui.get_query then
        parts[#parts + 1] = tostring(sttm.search_filter_ui.get_query())
    end
    local w = view and view._sttm_overlay_widget
    if w then
        parts[#parts + 1] = tostring(w._sttm_selected_result or 0)
        parts[#parts + 1] = tostring(w._sttm_selected_stat or "")
        parts[#parts + 1] = tostring(w._sttm_compact or false)
    end
    local overlay = sttm and sttm.talent_tree_overlay
    if overlay and overlay.is_diff_mode then
        parts[#parts + 1] = tostring(overlay.is_diff_mode() and "1" or "0")
    end
    return table.concat(parts, "|")
end

local function _panel_hover_key(w)
    return tostring(w._sttm_hovered or 0) .. "|"
        .. tostring(w._sttm_hovered_synergy or 0) .. "|"
        .. tostring(w._sttm_tooltip or "")
end

-- Rebuild the overlay panel only when needed. Returns true if (re)built.
local function _maybe_update_overlay(view)
    local w = view and view._sttm_overlay_widget
    if not w then return false end
    local sig = _panel_content_sig(view)
    local hkey = _panel_hover_key(w)
    local changed = (sig ~= (_panel_sig_cache or "")) or (hkey ~= (_panel_hover_cache or ""))
    _panel_hover_cache = hkey
    -- Grey-panel recovery: while waiting for build data the content signature
    -- is unchanged (same talent ids), so the waiting panel never rebuilt when
    -- the data finally arrived. Wake = the frame we transition out of the
    -- waiting state (or the first non-waiting frame ever); rebuild once then.
    -- `waiting` itself also forces a rebuild every frame, so the moment the
    -- data becomes ready the panel repaints (the transition cannot be
    -- observed otherwise: _sttm_waiting is only cleared inside update(),
    -- which is gated on rebuilt).
    local waiting = w._sttm_waiting == true
    local wake = (_panel_wait_cache == true and not waiting) or (_panel_sig_cache == nil and not waiting)
    _panel_wait_cache = waiting
    if not w._sttm_dragging and (changed or wake or waiting) then
        local ok, err = pcall(function() TalentOverlayWidget.update(w, rawget(_G, "STTM")) end)
        if not ok then
            if err ~= TalentTreeHooks._last_update_err then
                TalentTreeHooks._last_update_err = err
                pcall(function()
                    local df = DebugFileLog
                    if df and df.write then df.write("[UPDATE-ERR] " .. tostring(err)) end
                end)
            end
        end
        -- On error keep the panel alive: clear the stuck waiting flag so the
        -- next frame re-renders (instead of staying grey forever). The rebuilt
        -- signature is NOT committed so a change in state re-renders.
        if not ok then
            if w._sttm_waiting then w._sttm_waiting = nil end
        else
            _panel_sig_cache = sig
        end
        w.dirty = true
        return true
    end
    -- During a drag the panel is being moved as a whole: its content cannot
    -- change, so drop the stale hover/tooltip state instead of rebuilding.
    if w._sttm_dragging then
        w._sttm_hovered = nil
        w._sttm_hovered_synergy = nil
        w._sttm_tooltip = nil
        w._sttm_stat_icons = nil
        w._sttm_hover_icon_active = nil
    end
    w.dirty = true
    return false
end

-- Global input gate: while the search box is being typed in, the game's
-- talent-summary / preview hotkey (read from any InputService via _get) is
-- forced to false, so V can never open the preview panel. This works even if
-- the game reads the action from a different input service than the one passed
-- to the view's _handle_input (which is why inp:consume alone was not enough).
local _sttm_search_writing = false
local _sttm_blocked_action = nil
pcall(function()
    mod:hook("InputService", "_get", function(orig, self, action)
        if _sttm_search_writing and _sttm_blocked_action and action == _sttm_blocked_action then
            return false
        end
        return orig(self, action)
    end)
end)

function TalentTreeHooks.initialize(sttm)
    -- Try to load current build from profile BEFORE the talent tree opens
    TalentTreeHooks._load_from_profile()
    -- TalentRefundBelow refunds/swaps talents through its OWN TalentBuilderView
    -- click hooks; STTM only observes the build, so both chains coexist.
    pcall(function()
        if get_mod and get_mod("TalentRefundBelow") then
            DebugFileLog.write("[STTM] TalentRefundBelow present - disjoint hooks, verified compatible.")
        end
    end)
end

-- ── Helpers to read the player's live selected talents from the game view ──
-- Darktide stores the active build in several places depending on game version
-- and whether the tree has already been rendered. We try ALL of them so the
-- synergy panel is populated on the very first frame (no lazy hover required).
local function _view_collect_selected(view)
    local out = {}
    if not view then return out end

    -- The selected build is stored as a DICTIONARY on the view's preview player:
    --   view._preview_player._profile.talents  -> { adamant_forceful = 1, ... }
    --   view._context.player._profile.talents  -> same (fallback)
    -- KEYS are the talent IDs; VALUES are levels (numbers). Iterate KEYS.
    pcall(function()
        local function ingest_keys(tal)
            if type(tal) ~= "table" then return end
            for k in pairs(tal) do
                if type(k) == "string" and k ~= "" then out[k] = true end
            end
        end
        local pp = view._preview_player
        if type(pp) == "table" then
            if type(pp._profile) == "table" then ingest_keys(pp._profile.talents) end
            -- Also cover the case where talents sit directly on preview_player
            ingest_keys(pp.talents)
            ingest_keys(pp.base_talents)
        end
        local ctx = view._context
        if type(ctx) == "table" and type(ctx.player) == "table" then
            local cp = ctx.player
            local prof = cp._profile
            if type(prof) ~= "table" and type(cp.profile) == "function" then
                local okp, pv = pcall(cp.profile, cp)
                prof = okp and pv or nil
            end
            if type(prof) == "table" then
                ingest_keys(prof.talents)
                ingest_keys(prof.base_talents)
            end
        end
    end)

    -- Source 1: direct selection table (most reliable once the view exists).
    local sel = view._selected_talents
    if type(sel) == "table" then
        for k, v in pairs(sel) do
            if type(v) == "string" and v ~= "" then
                out[v] = true
            elseif v and type(k) == "string" and k ~= "" then
                out[k] = true
            end
        end
    end

    -- Source 2: get_selected_talents() method if present.
    if type(view.get_selected_talents) == "function" then
        pcall(function()
            local r = view:get_selected_talents()
            if type(r) == "table" then
                for k, v in pairs(r) do
                    if type(v) == "string" and v ~= "" then out[v] = true
                    elseif v and type(k) == "string" and k ~= "" then out[k] = true end
                end
            end
        end)
    end

    -- Source 3: walk node table; a node is "selected" if it carries a talent
    -- and is flagged selected (node.selected / node.taken / node.activated).
    -- BUGFIX: previously `(taken or sel)` was used, but `sel` is a TABLE which
    -- is always truthy in Lua, so EVERY node with a talent was added and the
    -- talent set never changed when switching builds. Only add genuinely taken
    -- nodes, or nodes whose talent id is explicitly listed in _selected_talents.
    local node_by_name = view._node_by_name
    if type(node_by_name) == "table" then
        for name, node in pairs(node_by_name) do
            if type(node) == "table" then
                local taken = node.selected or node.taken or node.activated or node.is_selected
                local tn = node.talent
                local tid = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                if tid and tid ~= "" then
                    local in_sel = (type(sel) == "table") and (sel[tid] ~= nil or sel[tid .. ""] ~= nil)
                    if taken or in_sel then out[tid] = true end
                end
            end
        end
    end

    -- Source 4: walk widgets (available even before draw); node widgets expose
    -- their talent id/name and selection state in content.
    local wbn = view._widgets_by_name
    if type(wbn) == "table" then
        for wname, widget in pairs(wbn) do
            if type(widget) == "table" and type(widget.content) == "table" then
                local c = widget.content
                local taken = c.tier and c.tier > 0 or c.selected or c.is_selected or c.taken
                local tn = c.talent_id or c.talent_name or c.talent
                if type(tn) == "string" and tn ~= "" and taken then
                    out[tn] = true
                elseif type(tn) == "table" and tn.name and taken then
                    out[tn.name] = true
                end
            end
        end
    end

    -- Source 5: node widget tiers (legacy path kept for compatibility).
    local tiers = view._node_widget_tiers
    if type(tiers) == "table" and type(node_by_name) == "table" then
        for name, tier in pairs(tiers) do
            if tier and tier > 0 then
                local node = pcall(function() return view:_node_by_name(name) end)
                -- node_by_name is a raw table, not a method here
                local n = node_by_name[name]
                if type(n) == "table" then
                    local tn = n.talent
                    if type(tn) == "string" and tn ~= "" then out[tn] = true
                    elseif type(tn) == "table" and tn.name then out[tn.name] = true end
                end
            end
        end
    end

    return out
end

local function _view_collect_archetype(view)
    local arch
    pcall(function()
        if view.get_active_layout then
            local l = view:get_active_layout()
            if l and l.archetype_name then arch = tostring(l.archetype_name) end
        end
    end)
    if not arch and view._archetype_name then arch = tostring(view._archetype_name) end
    if not arch and type(view._selected_archetype) == "string" then arch = view._selected_archetype end
    if not arch then
        pcall(function()
            local Save = rawget(_G, "Save")
            if Save and Save.get_data then
                local sd = Save:get_data("profile")
                if sd and sd.archetype_name then arch = tostring(sd.archetype_name) end
            end
        end)
    end
    return arch
end

-- One-time confirmation: report how many talents we resolved from the view.
local function _diag_view_structure(view)
    if TalentTreeHooks._structure_dumped then return end
    TalentTreeHooks._structure_dumped = true
    pcall(function()
        local sel = _view_collect_selected(view)
        local ids = {}
        for tid in pairs(sel) do ids[#ids + 1] = tid end
        table.sort(ids)
        if mod and mod.info then
            DebugFileLog.write("[STTM-SYNC] resolved " .. #ids .. " talents: " .. table.concat(ids, ", "))
        end
    end)
end

-- Read the selected talents from the talent-builder view's own preview player.
-- Selected talents are a DICTIONARY { talent_id = level } under
-- view._preview_player._profile.talents (and view._context.player._profile).
-- KEYS are the talent IDs. Returns { archetype, talents = { [tid]=true } }.
local function _read_player_profile(view)
    local res = { talents = {} }
    pcall(function()
        local function ingest_keys(tal)
            if type(tal) ~= "table" then return end
            for k in pairs(tal) do
                if type(k) == "string" and k ~= "" then res.talents[k] = true end
            end
        end

        local arch
        local pp = view and view._preview_player
        if type(pp) == "table" then
            if type(pp._profile) == "table" then
                ingest_keys(pp._profile.talents)
                arch = pp._profile.archetype_name or (pp._profile.archetype and pp._profile.archetype.name)
            end
            ingest_keys(pp.talents)
            ingest_keys(pp.base_talents)
        end
        local ctx = view and view._context
        if not next(res.talents) and type(ctx) == "table" and type(ctx.player) == "table" then
            local cp = ctx.player
            local profile = cp._profile
            if type(profile) ~= "table" and type(cp.profile) == "function" then
                local okp, pv = pcall(cp.profile, cp)
                profile = okp and pv or nil
            end
            if type(profile) == "table" then
                ingest_keys(profile.talents)
                ingest_keys(profile.base_talents)
                arch = arch or profile.archetype_name or (profile.archetype and profile.archetype.name)
            end
        end
        if type(arch) == "string" then res.archetype = arch end
    end)
    return res
end


-- Read the ACTIVE build from the player's SAVED profile (Managers.save) and,
-- if available, from the active profile preset. This is the authoritative
-- source that the game updates when a different build is applied from the
-- loadout/preset list — the talent-builder view's own selection tables stay
-- stale after such a switch, so we must NOT rely on them for detecting a new
-- build. Talents are a DICT { talent_id = level } (keys are the IDs) or a
-- list of IDs; we accept both. Returns { archetype, talents = {[tid]=true} }.
local function _read_saved_profile()
    local res = { archetype = nil, talents = {} }
    pcall(function()
        local function ingest(tal)
            if type(tal) ~= "table" then return false end
            local any = false
            for k, v in pairs(tal) do
                if type(k) == "string" and k ~= "" then res.talents[k] = true; any = true
                elseif type(v) == "string" and v ~= "" then res.talents[v] = true; any = true end
            end
            return any
        end

        local Save = rawget(_G, "Save")
        if (not Save or not Save.get_data) and rawget(_G, "Managers") and rawget(_G, "Managers").save then
            Save = rawget(_G, "Managers").save
        end
        if Save and Save.get_data then
            local sd = Save:get_data("profile")
            if not sd then sd = Save:get_data() end
            if type(sd) == "table" then
                if sd.archetype_name then res.archetype = tostring(sd.archetype_name) end
                local tal = sd.talents or sd.active_talents or sd.talent_tree or (sd.character and sd.character.talents)
                if not ingest(tal) then ingest(sd.profile_talents) end
            end
        end

        -- Active profile preset (applies instantly when switching builds).
        if not next(res.talents) then
            local ok, ProfileUtils = pcall(require, "scripts/utilities/profile_utils")
            if ok and ProfileUtils then
                local pid = ProfileUtils.get_active_profile_preset_id and ProfileUtils.get_active_profile_preset_id()
                local pp = pid and ProfileUtils.get_profile_preset and ProfileUtils.get_profile_preset(pid)
                if type(pp) == "table" then
                    if not res.archetype and pp.archetype_name then res.archetype = tostring(pp.archetype_name) end
                    ingest(pp.talents or pp.talent_tree or (pp.profile and pp.profile.talents))
                end
            end
        end
    end)
    return res
end

-- The saved profile / active preset stores NODE UUIDs (e.g. "node_011c39aa-..."),
-- but SynergyDetector needs TALENT NAMES ("adamant_forceful"). Resolve each
-- UUID to the talent name via the view's node table; non-UUID ids are kept as-is.
local function _resolve_profile_talents(prof_talents, view)
    local out = {}
    if type(prof_talents) ~= "table" then return out end

    -- Build uuid -> talent map lazily from the view (node table + layout nodes).
    local function make_map()
        local map = {}
        pcall(function()
            local function add_node(node)
                if type(node) ~= "table" then return end
                local id = node.id or node.node_id or node.name
                if type(id) == "string" and id ~= "" then
                    local tn = node.talent
                    local tid = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                    if type(tid) == "string" and tid ~= "" then map[id] = tid end
                end
            end
            if view and view._node_by_name and type(view._node_by_name) == "table" then
                for _, node in pairs(view._node_by_name) do add_node(node) end
            end
            if view and view.get_active_layout then
                local l = view:get_active_layout()
                if type(l) == "table" and type(l.nodes) == "table" then
                    for _, node in pairs(l.nodes) do add_node(node) end
                end
            end
            if view and view._nodes then
                for _, node in pairs(view._nodes) do add_node(node) end
            end
            -- Widgets are often keyed by node UUID and carry the talent name.
            if view and view._widgets_by_name and type(view._widgets_by_name) == "table" then
                for wname, widget in pairs(view._widgets_by_name) do
                    if type(widget) == "table" and type(widget.content) == "table" then
                        local c = widget.content
                        local cid = wname
                        if c and c.node_id then cid = c.node_id end
                        local tn = c and (c.talent_id or c.talent_name or c.talent)
                        local tid = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                        if type(cid) == "string" and cid ~= "" and type(tid) == "string" and tid ~= "" then
                            map[cid] = tid
                        end
                    end
                end
            end
            if not TalentTreeHooks._map_diag then
                TalentTreeHooks._map_diag = true
                local samples = {}
                local n = 0
                for k, v in pairs(map) do
                    n = n + 1
                    if n <= 8 then samples[#samples + 1] = tostring(k) .. "=" .. tostring(v) end
                end
                DebugFileLog.write("[STTM-SYNC] uuid->talent map size=" .. tostring(n) .. " samples: " .. table.concat(samples, ", "))
                -- Dump structure of the FIRST layout node and FIRST widget to
                -- find the exact fields linking node UUID -> talent name.
                pcall(function()
                    if view and view.get_active_layout then
                        local l = view:get_active_layout()
                        if type(l) == "table" and type(l.nodes) == "table" then
                            local keys = {}
                            for k, v in pairs(l.nodes[1] or {}) do keys[#keys + 1] = tostring(k) .. "(" .. type(v) .. ")" end
                            DebugFileLog.write("[STTM-SYNC] layout.nodes[1] keys: " .. table.concat(keys, ", "))
                        end
                    end
                    if view and view._widgets_by_name and type(view._widgets_by_name) == "table" then
                        local wnames = {}
                        local wc = 0
                        for wname in pairs(view._widgets_by_name) do
                            wc = wc + 1
                            if wc <= 8 then wnames[#wnames + 1] = tostring(wname) end
                        end
                        DebugFileLog.write("[STTM-SYNC] widget name samples: " .. table.concat(wnames, ", "))
                        local wkeys = {}
                        local wk = 0
                        for wname, widget in pairs(view._widgets_by_name) do
                            wk = wk + 1
                            if wk <= 3 and type(widget) == "table" then
                                local ck = {}
                                if type(widget.content) == "table" then
                                    for k, v in pairs(widget.content) do ck[#ck + 1] = tostring(k) .. "(" .. type(v) .. ")" end
                                end
                                wkeys[#wkeys + 1] = "[" .. tostring(wname) .. "] content={" .. table.concat(ck, ",") .. "}"
                            end
                        end
                        DebugFileLog.write("[STTM-SYNC] widget samples: " .. table.concat(wkeys, " | "))
                    end
                end)
            end
        end)
        return map
    end

    local map
    for id in pairs(prof_talents) do
        if type(id) == "string" and id ~= "" then
            if id:sub(1, 5) == "node_" then
                if not map then map = make_map() end
                local tid = map[id]
                if type(tid) == "string" and tid ~= "" then
                    out[tid] = true
                else
                    local ok, node = pcall(function() return view and view:_node_by_name(id) end)
                    if ok and type(node) == "table" then
                        local tn = node.talent
                        tid = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                        if type(tid) == "string" and tid ~= "" then out[tid] = true end
                    end
                end
            else
                out[id] = true
            end
        end
    end
    return out
end


-- Read selected talent IDs from the player's saved/profile data.
-- Treated as a FALLBACK source — the live view (see _sync) is authoritative
-- when available. The player profile (via Managers) is tried FIRST because it
-- is populated before any tree widget exists.
function TalentTreeHooks._load_from_profile(view)
    -- Primary pre-render source: the view's preview player profile (populated
    -- before any tree widget is hovered/rendered). This is what makes synergies
    -- appear instantly on tree entry.
    local prof = _read_player_profile(view)
    if next(prof.talents) then
        for tid in pairs(prof.talents) do current_view_talents[tid] = true end
        if prof.archetype and not cached_archetype then cached_archetype = prof.archetype end
        if mod and mod.warning and not TalentTreeHooks._prof_diag_done then
            TalentTreeHooks._prof_diag_done = true
            local ids = {}
            for tid in pairs(prof.talents) do ids[#ids + 1] = tid end
            table.sort(ids)
            DebugFileLog.write("[STTM-SYNC] profile talents(" .. #ids .. "): " .. table.concat(ids, ", "))
        end
    end

    pcall(function()
        -- Method 1: Profile.save_data
        local Save = rawget(_G, "Save") or (rawget(_G, "Managers") and rawget(_G, "Managers").save)
        if Save and Save.get_data then
            local function try_save(sd)
                if not sd then return false end
                if sd.archetype_name and not cached_archetype then
                    cached_archetype = tostring(sd.archetype_name)
                end
                local tal = sd.talent_tree or sd.talents or sd.active_talents or (sd.character and sd.character.talents)
                if type(tal) == "table" then
                    for _, v in pairs(tal) do
                        if type(v) == "string" and v ~= "" then
                            current_view_talents[v] = true
                        elseif type(v) == "table" then
                            local n = v.name or v.id or v.talent_name
                            if n and n ~= "" then current_view_talents[n] = true end
                        end
                    end
                    return next(current_view_talents) ~= nil
                end
                return false
            end
            try_save(Save:get_data("profile"))
            if not next(current_view_talents) then try_save(Save:get_data()) end
            if not next(current_view_talents) then try_save(Save:get_data("talent_tree")) end
        end
        -- Method 2: Try Spiel/Router save
        local spiel = rawget(_G, "Spiel")
        if not next(current_view_talents) and spiel and spiel.router then
            local ok, rdata = pcall(spiel.router.read, spiel, "save")
            if ok and rdata and rdata.talent_tree then
                for _, tn in ipairs(rdata.talent_tree) do
                    if type(tn) == "string" then current_view_talents[tn] = true end
                end
            end
        end
    end)
end

function TalentTreeHooks.hook_talent_builder_view(TBV)
    if not TBV then return end
    local mm = {}; pcall(function() for k, v in pairs(TBV) do if type(v) == "function" then mm[k] = true end end end)
    local hc = 0
    local function H(n, fn) if pcall(function() mod:hook(TBV, n, fn) end) then hc = hc + 1 end end

    H("init", function(f, s, ...) f(s, ...); talent_tree_view = s end)
    H("on_enter", function(f, s, ...)
        f(s, ...)
        talent_tree_view = s
        -- New build/profile: clear cached talents so _sync re-reads from the
        -- freshly populated preview player instead of reusing the old build.
        current_view_talents = {}
        TalentTreeHooks._sync_warn_done = nil
        TalentTreeHooks._sync_empty_done = nil
        TalentTreeHooks._structure_dumped = nil
        TalentTreeHooks._enter(s)
        -- After a mod reload (F10) the widget must reappear automatically when
        -- the tree is entered again.
        if s._sttm_overlay_widget then
            s._sttm_overlay_widget._hidden = nil
            s._sttm_overlay_widget.visible = true
        end
    end)
    H("on_exit", function(f, s, ...) _sttm_search_writing = false; return f(s, ...) end)
    H("destroy", function(f, s, ...) _sttm_search_writing = false; talent_tree_view = nil; return f(s, ...) end)
    H("update", function(f, s, dt, t, ...)
        if not cached_archetype then TalentTreeHooks._cache(s) end
        -- Refresh every frame, not only when empty, so switching builds inside
        -- the open tree view updates the synergies. _sync replaces
        -- current_view_talents with a fresh read; the "if next(t)" guard inside
        -- keeps the old data during transient empty reads.
        TalentTreeHooks._sync(s)
        if not s._sttm_overlay_widget then pcall(function() TalentTreeHooks._enter(s) end) end
        local sw = s._sttm_search_widget
        if sw and sw.content then
            -- Capture the talent-summary / preview input action name once from
            -- the view (the game toggles that window with this action).
            if not _sttm_blocked_action then
                local _a = s._summery_window_input_action
                if type(_a) == "string" and _a ~= "" then _sttm_blocked_action = _a end
            end
            -- While typing in search, tell the inventory view not to close on
            -- hotkeys (I / M / etc.). Without this the
            -- game still leaves the tree / opens menus when those keys are hit.
            local writing = sw.content.is_writing == true
            _sttm_search_writing = writing
            pcall(function()
                local Views = require("scripts/ui/views/views")
                local iv = Views and Views["inventory_background_view"]
                if iv then iv.close_on_hotkey_pressed = not writing end
            end)
            local tx = sw.content.input_text or ""
            local sttm = rawget(_G, "STTM")
            if sttm and sttm.search_filter_ui and tx ~= (sttm.search_filter_ui.get_query and sttm.search_filter_ui.get_query() or "") then
                local ow = s._sttm_overlay_widget; if ow then ow._sttm_selected_result = nil; ow._detail_mode = nil; ow._sttm_compact = nil; ow._sttm_highlighted_synergy = nil; ow._sttm_selected_stat = nil; ow._sttm_selected_stat_tids = nil end
                pcall(function() mod:set("compact_mode", false) end)
                pcall(function()
                    local sttm2 = rawget(_G, "STTM")
                    local overlay = sttm2 and sttm2.talent_tree_overlay
                    if overlay then
                        if overlay.clear_all_highlights then overlay.clear_all_highlights() end
                    end
                end)
                sttm.search_filter_ui.set_query(tx)
            end
        end
        return f(s, dt, t, ...)
    end)

    H("_draw_widgets", function(f, s, dt, t, inp, uir, rs)
        -- Sync talent IDs immediately so synergies appear on first frame
        if not next(current_view_talents) then TalentTreeHooks._sync(s) end
        local w = s._sttm_overlay_widget
        if w then w.visible = not w._hidden end
        do local sw0 = s._sttm_search_widget; if sw0 then sw0.visible = (mod:get("enable_search_filter") ~= false) and not (w and w._hidden) end end
        if w and not w._hidden then
            local sw = s._sttm_search_widget
            if sw and w.offset then sw.offset[1] = w.offset[1] + 12; sw.offset[2] = w.offset[2] + 3 end
            w._sttm_hovered = nil
            w._sttm_tooltip = nil
            w._sttm_hovered_synergy = nil
            w._sttm_stat_icons = nil
            w._sttm_hover_icon_active = nil
            w.style.hover_icon.color = { 0, 0, 0, 0 }
            w.style.hover_icon.size = { 0, 0 }
            w.style.hover_icon.material_values.icon = ""
            w._detail_mode = nil
            w.style.detail_icon.color = { 0, 0, 0, 0 }
            w.style.detail_icon.size = { 0, 0 }
            w.style.detail_icon.material_values.icon = ""
            if not w._sttm_compact and inp and inp.get then
                pcall(function()
                    local c = inp:get("cursor")
                    if c then
                        local cx = c[1] or c.x; local cy = c[2] or c.y
                        if cx and cy then
                            s._sttm_last_cursor = { cx, cy }
                            local wx = w.offset[1] or 0; local wy = w.offset[2] or 0
                            local bw = w.style.bg and w.style.bg.size and w.style.bg.size[1] or 640
                            local bh = w.style.bg and w.style.bg.size and w.style.bg.size[2] or 400
                            local sc = _ui_scale(s)
                            cx, cy = TalentTreeHooks._normalize_cursor(cx, cy, wx, wy, sc)
                            wx = 0; wy = 0
                            if cx >= 0 and cx <= bw and cy >= 0 and cy <= bh then

                local rows = w._sttm_result_rows
                                if rows and #rows > 0 then
                                    local rel = cy - wy
                                    local relx = cx - wx
                                    w._sttm_hovered = nil
                                    for _, rr in ipairs(rows) do
                                        if rel >= rr.y0 and rel < rr.y1
                                            and ((not rr.x0) or (relx >= rr.x0 and relx < rr.x1)) then
                                            w._sttm_hovered = rr.idx
                                            break
                                        end
                                    end
                                end
                                local ssy = w._sttm_synergy_start_y
                                local ssh = w._sttm_synergy_row_h or 26
                                local scount = w._sttm_synergy_count or 0
                                if ssy and scount > 0 and cy >= (wy + ssy) and cy <= (wy + ssy + ssh * scount) then
                                    local sidx = math.floor((cy - (wy + ssy)) / ssh) + 1
                                    if sidx < 1 then sidx = 1 end
                                    if sidx > scount then sidx = scount end
                                    local info = w._sttm_synergy_info and w._sttm_synergy_info[sidx]
                                    local sources = w._sttm_synergy_sources and w._sttm_synergy_sources[sidx]
                                     if info or (sources and #sources > 0) then
                                         local tip = ""
                                        if info and info.title then tip = _clean_tooltip_text(info.title) end
                                        if info and info.primary_stat and TalentOverlayWidget.uniform_colorize then
                                            -- Whole description gets ONE color (the synergy's stat
                                            -- color) instead of the ED per-word colors, so e.g.
                                            -- "damage" no longer shows red inside "Toughness
                                            -- damage reduction".
                                            if info.description and info.description ~= "" and info.description ~= info.title then
                                                tip = tip .. "\n" .. TalentOverlayWidget.uniform_colorize(_clean_tooltip_text(info.description), info.primary_stat)
                                            end
                                            if info.detail and info.detail ~= "" then
                                                tip = tip .. "\n" .. TalentOverlayWidget.uniform_colorize(_clean_tooltip_text(info.detail), info.primary_stat)
                                            end
                                        elseif info then
                                            if info.description and info.description ~= "" and info.description ~= info.title then
                                                tip = tip .. "\n" .. _clean_tooltip_text(info.description)
                                            end
                                            if info.detail and info.detail ~= "" then
                                                tip = tip .. "\n" .. _clean_tooltip_text(info.detail)
                                            end
                                        end
                                        local first_icon = ""
                    if sources and #sources > 0 then
                        tip = tip .. "\nSources:"
                        for _, s in ipairs(sources) do
                            local nm = type(s) == "table" and (s.name or "?") or tostring(s)
                            local xt = type(s) == "table" and s.fmt and s.fmt ~= "" and (": " .. tostring(s.fmt)) or ""
                            local cd = ""
                            if type(s) == "table" and TalentOverlayWidget.source_snippet then
                                cd = TalentOverlayWidget.source_snippet(s)
                            end
                            local line = nm .. xt .. cd
                            line = _clean_tooltip_text(line)
                            if type(s) == "table" and TalentOverlayWidget.colorize_text then
                                line = TalentOverlayWidget.colorize_text(line)
                            end
                            tip = tip .. "\n - " .. line
                            if first_icon == "" and type(s) == "table" and s.icon and s.icon ~= "" then
                                first_icon = s.icon
                            end
                        end
                    end
                                        w._sttm_hovered_synergy = sidx
                                        w._sttm_tooltip = tip:gsub("^\n", "")
                                        -- The icon row for the hovered synergy is drawn by
                                        -- TalentOverlayWidget._apply_lines using syn_icon_* passes,
                                        -- so we deliberately do NOT reuse the single hover_icon here.
                                        w.style.hover_icon.color = { 0, 0, 0, 0 }
                                        w.style.hover_icon.size = { 0, 0 }
                                        w.style.hover_icon.material_values.icon = ""
                                        w._sttm_hover_icon_active = nil
                                    end
                                end
                                if not w._sttm_tooltip and w._sttm_stat_start_y and w._sttm_stat_rows then
                                    local sty = w._sttm_stat_start_y
                                    local srh = w._sttm_stat_row_h or 14
                                    if sty and cy >= (wy + sty) then
                                        local srow = math.floor((cy - (wy + sty)) / srh) + 1
                                        local scols = w._sttm_stat_rows[srow]
                                        if scols then
                                            local rel_x = cx - wx
                                            local col_x = w._sttm_col_x
                                            local col_w = w._sttm_col_w or 200
                                            local hit_col = 0
                                            if col_x then
                                                for ci, cxi in ipairs(col_x) do
                                                    if rel_x >= cxi and rel_x < cxi + col_w then
                                                        hit_col = ci
                                                        break
                                                    end
                                                end
                                            end
                                            local sname = hit_col > 0 and scols[hit_col] or nil
                                            if sname then
                                                local srcs = w._sttm_stat_sources and w._sttm_stat_sources[sname]
                                                if srcs and #srcs > 0 then
                                                    local tip = (TalentOverlayWidget.STAT_LABELS and TalentOverlayWidget.STAT_LABELS[sname]) or sname:gsub("_", " ")
                                                    tip = tip .. "\nfrom " .. #srcs .. " talent(s):"
                                                    local tname_map = w._sttm_tid_to_name or {}
                                                    local icon_map = w._sttm_tid_icons or {}
                                                    local icons = {}
                                                    for _, src_tid in ipairs(srcs) do
                                                        local tname = tname_map[src_tid] or src_tid
                                                        tip = tip .. "\n - " .. tname
                                                        local ic = icon_map[src_tid]
                                                        if not ic or ic == "" then ic = _sttm_node_icon(s, src_tid) end
                                                        icons[#icons + 1] = ic or ""
                                                    end
-- Stat-hover icons (one per contributing talent) are drawn inline next to
-- each " - name" line by TalentOverlayWidget._apply_lines. Position list
-- stays 1:1 with the sources so icon i lands on name i; kill any stale
-- single hover icon so it never flickers beside them.
w._sttm_stat_icons = icons
                                                    w._sttm_hover_icon_active = nil
                                                    w.style.hover_icon.color = { 0, 0, 0, 0 }
                                                    w.style.hover_icon.size = { 0, 0 }
                                                    w.style.hover_icon.material_values.icon = ""
                                                    w._sttm_tooltip = tip
                                                end
                                            end
                                        end
                                    end
                                end
                                if not w._sttm_tooltip and w._sttm_pinned_rect and w._sttm_pinned_desc then
                                    local pr = w._sttm_pinned_rect
                                    if cy >= (wy + pr.y0) and cy <= (wy + pr.y1) then
                                        w._sttm_tooltip = (w._sttm_pinned_title or "") .. "\n" .. w._sttm_pinned_desc
                                    end
                                end
                            end
                        end
                    end
                end)
            end
            _maybe_update_overlay(s)
            w.dirty = true
        end
        -- Consume the X / result-pin blur budget (set in their handlers): for a
        -- few frames after the click the field may re-activate itself through
        -- its own hotspot processing, so force it back off regardless of cursor.
        do
            local sw0 = s._sttm_search_widget
            if sw0 and sw0.content and sw0.content.hotspot then
                local bf = sw0.content._sttm_blur_frames or 0
                if bf > 0 then
                    sw0.content._sttm_blur_frames = bf - 1
                    sw0.content.hotspot.is_focused = false
                    sw0.content.hotspot.is_writing = false
                    sw0.content.is_writing = false
                    sw0.content._blink_time = 0
                end
            end
        end
        f(s, dt, t, inp, uir, rs)
    end)

    H("_handle_input", function(f, s, inp, dt, t)
        local ok, consumed = pcall(function()
            local w = s._sttm_overlay_widget
            if not w or w._hidden or not inp or not inp.get then return false end
            local c = inp:get("cursor"); if not c then return false end
            local rx = c[1] or c.x; local ry = c[2] or c.y; if not rx or not ry then return false end
            local cx, cy = rx, ry
            local wx = w.offset[1] or 0; local wy = w.offset[2] or 0
            local bw = w.style.bg and w.style.bg.size and w.style.bg.size[1] or 640
            local bh = w.style.bg and w.style.bg.size and w.style.bg.size[2] or 400
            local sc = _ui_scale(s)
            local wx0 = wx; local wy0 = wy
            cx, cy = TalentTreeHooks._normalize_cursor(cx, cy, wx, wy, sc)
            wx = 0; wy = 0
            local in_bounds = cx >= 0 and cx <= bw and cy >= 0 and cy <= bh
            -- Right-clicks (base-game refund, TalentRefundBelow's dependent
            -- refund) are NEVER consumed here; hand them to the view untouched.
            local ok_rp, right_pressed = pcall(inp.get, inp, "right_pressed")
            if ok_rp and right_pressed then
                drag_state = nil
                drag_arm = false
                if w and w._sttm_dragging then w._sttm_dragging = nil end
                return f(s, inp, dt, t)
            end
            local ok_pressed, pressed = pcall(inp.get, inp, "left_pressed")
            if not in_bounds and pressed then
                drag_arm = false
                return false
            end
            if not in_bounds then return false end

            local sb = s._sttm_search_widget
            if sb then
                local sx = (sb.offset[1] or 0) - wx0; local sy = (sb.offset[2] or 0) - wy0
                if cx >= sx and cx <= sx + 360 and cy >= sy and cy <= sy + 40 then return false end
            end

            local ok_held, held = pcall(inp.get, inp, "left_hold")
            if not ok_held or not held then
                drag_state = nil
                drag_arm = false
                -- The release branch below never runs once drag_state is nil here
                -- (it dominated the old clear at the drag-end), which left
                -- _sttm_dragging stuck TRUE forever after the first drag. That
                -- made _maybe_update_overlay skip EVERY rebuild: synergy hover
                -- tooltips stopped appearing and the panel froze until the view
                -- was re-entered. Clear the flag in BOTH places.
                if w and w._sttm_dragging then w._sttm_dragging = nil end
            end

            if drag_state and drag_state.w == w then
                if held then
                    w._sttm_dragging = true
                    w.offset[1] = drag_state.ox + (rx - drag_state.sx_raw) / sc
                    w.offset[2] = drag_state.oy + (ry - drag_state.sy_raw) / sc
                    w.dirty = true
                    return true
                else
                    w._sttm_dragging = nil
                    pcall(function()
                        mod:set("overlay_x", math.floor(w.offset[1]))
                        mod:set("overlay_y", math.floor(w.offset[2]))
                    end)
                    drag_state = nil
                end
            end

            if pressed then
                drag_arm = true
                for _, n in ipairs({"minimize_btn","search_clear_btn","resize_down","resize_up","resize_reset"}) do
                    local st = w.style[n]
                    if st then
                        local bx = wx + (st.offset and st.offset[1] or 0); local by = wy + (st.offset and st.offset[2] or 0)
                        local sbw = st.size and st.size[1] or 28; local sbh = st.size and st.size[2] or 28
                        if cx >= bx and cx <= bx + sbw and cy >= by and cy <= by + sbh then
                            local hb = w.content[n] and w.content[n].hotspot
                            if hb and hb.pressed_callback then pcall(hb.pressed_callback) end
                            return true
                        end
                    end
                end

                -- Patch badge: toggle the expandable change list; the mark-seen
                -- row re-baselines so the notice disappears.
                do
                    local rel = cy - wy
                    local br = w._sttm_patch_badge_rect
                    if br and rel >= br.y0 and rel <= br.y1 then
                        w._sttm_show_patch_details = (not w._sttm_show_patch_details) or nil
                        w.dirty = true
                        return true
                    end
                    local sr = w._sttm_patch_seen_rect
                    if sr and rel >= sr.y0 and rel <= sr.y1 then
                        local sttm = rawget(_G, "STTM")
                        if sttm and sttm.patch_tracker and sttm.patch_tracker.force_snapshot then
                            pcall(sttm.patch_tracker.force_snapshot)
                        end
                        w._sttm_show_patch_details = nil
                        w.dirty = true
                        return true
                    end
                end

                local rows = w._sttm_result_rows
                if rows and #rows > 0 then
                    local sf = rawget(_G, "STTM") and rawget(_G, "STTM").search_filter_ui
                    if sf then
                        local rs = sf.get_results and sf.get_results() or {}
                        local rel = cy - wy
                        local relx = cx - wx
                        local idx = nil
                        for _, rr in ipairs(rows) do
                            if rel >= rr.y0 and rel < rr.y1
                                and ((not rr.x0) or (relx >= rr.x0 and relx < rr.x1)) then
                                idx = rr.idx
                                break
                            end
                        end
                        if idx and idx >= 1 and idx <= #rs then
                            local clicked = rs[idx]
                            if w._sttm_selected_result == idx then
                                w._sttm_selected_result = nil
                                w._sttm_selected_node_name = nil
                                pcall(function()
                                    local sttm = rawget(_G, "STTM")
                                    local overlay = sttm and sttm.talent_tree_overlay
                                    if overlay and overlay.clear_search_highlights then
                                        overlay.clear_search_highlights()
                                    end
                                end)
                            else
                                w._sttm_selected_result = idx
                                if clicked then
                                    w._sttm_cached_selected = clicked
                                    w._sttm_selected_node_name = clicked.id or nil
                                end
                            end
                            -- Exit search mode so the widget returns to the
                            -- calculator / synergies view automatically.
                            local sb = s._sttm_search_widget
                            if sb then
                                sb.content.input_text = ""
                                sb.content.caret_position = 1
                                if sb.content.hotspot then sb.content.hotspot.is_focused = false end
                                if sb.content.hotspot then sb.content.hotspot.is_writing = false end
                                -- The search field's own hotspot re-activates this
                                -- frame (it processes the same click); hold it off
                                -- for a few frames so the caret really stops.
                                sb.content._sttm_blur_frames = 3
                            end
                            if sf and sf.set_query then sf.set_query("") end
                            -- Re-apply the tree highlight AFTER the query clear
                            -- (set_query("") wipes highlights) so it persists until X.
                            pcall(function()
                                local sttm = rawget(_G, "STTM")
                                local overlay = sttm and sttm.talent_tree_overlay
                                if overlay and overlay.set_search_highlights and clicked and clicked.id then
                                    overlay.set_search_highlights({ clicked.id })
                                end
                            end)
                            return true
                        end
                    end
                end
                -- Click a synergy row: highlight in the tree every talent that
                -- contributes to it (toggle off on a second click). Hit-testing
                -- uses the per-row rects recorded at layout time (exact rows,
                -- immune to non-contiguous or variable-height rows).
                local sidx = nil
                local rel = cy - wy
                local rects = w._sttm_synergy_rects
                if rects and next(rects) then
                    for ridx, r in pairs(rects) do
                        if r.y and r.h and rel >= (r.y - 2) and rel <= (r.y + r.h + 2) then
                            sidx = ridx
                            break
                        end
                    end
                end
                if not sidx then
                    local ssy = w._sttm_synergy_start_y
                    local ssh = w._sttm_synergy_row_h or 26
                    local scount = w._sttm_synergy_count or 0
                    if ssy and scount > 0 and rel >= ssy and rel <= (ssy + ssh * scount) then
                        sidx = math.floor((rel - ssy) / ssh) + 1
                        if sidx < 1 then sidx = 1 end
                        if sidx > scount then sidx = scount end
                    end
                end
                if sidx then
                    if DebugFileLog and DebugFileLog.write then
                        DebugFileLog.write("[SYN-CLICK] HIT sidx=" .. tostring(sidx) .. " cy=" .. tostring(math.floor(cy)) .. " wy=" .. tostring(math.floor(wy)))
                    end
                    local sttm = rawget(_G, "STTM")
                    local overlay = sttm and sttm.talent_tree_overlay
                    if overlay and overlay.set_synergy_highlights and overlay.clear_synergy_highlights then
                        local srcs = w._sttm_synergy_sources and w._sttm_synergy_sources[sidx]
                        if w._sttm_highlighted_synergy == sidx then
                            w._sttm_highlighted_synergy = nil
                            w._sttm_highlighted_synergy_names = nil
                            pcall(function()
                                overlay.clear_synergy_highlights()
                            end)
                            if DebugFileLog and DebugFileLog.write then
                                DebugFileLog.write("[SYN-CLICK] cleared sidx=" .. tostring(sidx))
                            end
                        else
                            local tids = {}
                            if srcs then
                                for _, so in ipairs(srcs) do
                                    local key = (type(so) == "table" and so.tid) or (type(so) == "string" and so) or nil
                                    if key and not tids[key] then tids[key] = true end
                                end
                            end
                            local tid_list = {}
                            for k in pairs(tids) do tid_list[#tid_list + 1] = k end
                            local rc = 0
                            if #tid_list > 0 then
                                pcall(function() rc = overlay.set_synergy_highlights(tid_list) or 0 end)
                            end
                            if rc > 0 then
                                w._sttm_highlighted_synergy = sidx
                                w._sttm_highlighted_synergy_names = tid_list
                                -- A synergy selection replaces any stat selection.
                                w._sttm_selected_stat = nil
                                w._sttm_selected_stat_tids = nil
                                if DebugFileLog and DebugFileLog.write then
                                    DebugFileLog.write("[SYN-CLICK] OK sidx=" .. tostring(sidx) .. " tids=" .. tostring(#tid_list) .. " resolved=" .. tostring(rc))
                                end
                            elseif DebugFileLog and DebugFileLog.write then
                                DebugFileLog.write("[SYN-CLICK] no-matches sidx=" .. tostring(sidx) .. " tids=" .. tostring(#tid_list) .. " sources=" .. tostring(srcs and #srcs or 0) .. " resolved=" .. tostring(rc))
                            end
                        end
                    end
                    return false
                end
                -- Click a stat row in the calculator: highlight every talent that
                -- contributes to that stat in the tree (same behaviour/visuals as
                -- the synergy toggle) and mark the row itself in the panel. Same
                -- hit-testing as the stat hover path above.
                do
                    local rel = cy - wy
                    local sty = w._sttm_stat_start_y
                    local srh = w._sttm_stat_row_h or 14
                    local srows = w._sttm_stat_rows
                    local sname = nil
                    if sty and srows and cy >= (wy + sty) then
                        local srow = math.floor((cy - (wy + sty)) / srh) + 1
                        local scols = srows[srow]
                        if scols then
                            local relx = cx - wx
                            local col_x = w._sttm_col_x
                            local col_w = w._sttm_col_w or 200
                            local hit = 0
                            if col_x then
                                for ci, cxi in ipairs(col_x) do
                                    if relx >= cxi and relx < cxi + col_w then hit = ci; break end
                                end
                            end
                            if hit > 0 then sname = scols[hit] end
                        end
                    end
                    if sname then
                        local srcs = w._sttm_stat_sources and w._sttm_stat_sources[sname]
                        local sttm = rawget(_G, "STTM")
                        local overlay = sttm and sttm.talent_tree_overlay
                        if w._sttm_selected_stat == sname then
                            w._sttm_selected_stat = nil
                            w._sttm_selected_stat_tids = nil
                            if overlay and overlay.clear_synergy_highlights then
                                pcall(overlay.clear_synergy_highlights)
                            end
                            if DebugFileLog and DebugFileLog.write then
                                DebugFileLog.write("[STAT-CLICK] cleared stat=" .. tostring(sname))
                            end
                        else
                            w._sttm_selected_stat = sname
                            w._sttm_selected_stat_tids = srcs
                            -- A stat selection replaces any synergy selection.
                            w._sttm_highlighted_synergy = nil
                            w._sttm_highlighted_synergy_names = nil
                            local rc = 0
                            if overlay and overlay.set_synergy_highlights and srcs and #srcs > 0 then
                                pcall(function() rc = overlay.set_synergy_highlights(srcs) or 0 end)
                            end
                            if DebugFileLog and DebugFileLog.write then
                                DebugFileLog.write("[STAT-CLICK] OK stat=" .. tostring(sname) .. " tids=" .. tostring(srcs and #srcs or 0) .. " resolved=" .. tostring(rc))
                            end
                        end
                        return false
                    end
                end
            end

            if drag_arm and held then
                w._sttm_dragging = true
                drag_state = { w = w, sx = cx, sy = cy, ox = wx0, oy = wy0, sx_raw = rx, sy_raw = ry }
                return true
            end
            -- Drag not armed: the press did not begin inside the panel, so the
            -- click is left for the base game / TalentRefundBelow unmodified.
            return false
        end)
        if ok and consumed then return end
        -- While typing in the search box, consume the game's talent-summary /
        -- preview hotkey (the action name lives on the view as
        -- _summery_window_input_action) so V doesn't open the preview panel.
        -- Consuming a single action (instead of returning early / swallowing
        -- the whole view input) keeps the text field fully functional — the
        -- search box reads keystrokes through its own widget update.
        local _sb = s._sttm_search_widget
        if _sb and _sb.content and _sb.content.is_writing then
            local _act = s._summery_window_input_action
            if _act ~= _logged_v_block_action then
                _logged_v_block_action = _act
                DebugFileLog.write("[STTM] V-block: action=" .. tostring(_act) .. " hasConsume=" .. tostring(inp and inp.consume ~= nil) .. " hasNodeGate=" .. tostring(mm["_allowed_node_input"] ~= nil))
            end
            if type(_act) == "string" and _act ~= "" and inp and inp.consume then
                pcall(inp.consume, inp, _act)
            end
        end
        return f(s, inp, dt, t)
    end)

    -- While the search field is ACTIVE (cursor over it, typing), disable node
    -- input so the game can't react to node hotkeys /
    -- preview (V) while the box is being edited. Critically, this must NOT
    -- gate the tree whenever the cursor is elsewhere: node input backs tree
    -- wheel-scroll / hover / click, so scroll on the tree has to work even if
    -- the search field was left "active" (see _sttm_last_cursor below).
    if mm["_allowed_node_input"] then
        H("_allowed_node_input", function(f, s, ...)
            local sb = s._sttm_search_widget
            if sb and sb.content and sb.content.is_writing then
                local c = s._sttm_last_cursor
                local x0 = sb.offset and sb.offset[1]
                local y0 = sb.offset and sb.offset[2]
                if c and c[1] and c[2] and x0 and y0 then
                    local sc = _ui_scale(s)
                    local inside = c[1] >= x0 * sc - 4 and c[1] <= (x0 + 364) * sc and c[2] >= y0 * sc - 4 and c[2] <= (y0 + 44) * sc
                    if inside then
                        return false
                    end
                end
            end
            return f(s, ...)
        end)
    end

    if mm["on_archetype_name_changed"] then H("on_archetype_name_changed", function(f, s, an, ...) local r = {f(s, an, ...)}; if an then cached_archetype = tostring(an) end; return unpack(r) end) end
    if mm["_refresh_all_nodes"] then H("_refresh_all_nodes", function(f, s, ...) local r = {f(s, ...)}; TalentTreeHooks._sync(s); return unpack(r) end) end
    DebugFileLog.write("[STTM] " .. hc .. " hooks")
end

function TalentTreeHooks._enter(view)
    -- Deferred-bootstrap retry: if the class hooks were registered before the
    -- game was ready (another mod pre-loading the view), or an early launch
    -- step failed, re-run the idempotent init now that the tree actually opens.
    pcall(function()
        local sttm2 = rawget(_G, "STTM")
        if sttm2 and sttm2._ensure_initialized then
            local mt = getmetatable(view)
            sttm2._ensure_initialized(type(mt) == "table" and mt or nil)
        end
    end)
    -- Fresh entry must rebuild the overlay on its first draw frame: the
    -- throttle caches persist across tab switches, so a re-enter with an
    -- unchanged content signature would skip the rebuild and leave the new
    -- widget as a grey empty panel.
    _panel_sig_cache = nil
    _panel_hover_cache = nil
    _panel_wait_cache = nil
    if not next(current_view_talents) then TalentTreeHooks._load_from_profile() end
    TalentTreeHooks._cache(view)
    -- Force full node refresh BEFORE sync so tier data is available for all nodes
    if view._refresh_all_nodes then pcall(function() view:_refresh_all_nodes() end) end
    TalentTreeHooks._sync(view)
    local sw = 1920; pcall(function() if Application and Application.resolution then sw = Application.resolution() or 1920 end end)
    if sw < 1400 then return end
    local function _ensure_overlay_callbacks(w)
        if not w then return end
        local sttm = rawget(_G, "STTM")
        local function cb(k, fn)
            if w.content[k] and w.content[k].hotspot then w.content[k].hotspot.pressed_callback = fn end
        end
        cb("minimize_btn", function()
            w._sttm_compact = not w._sttm_compact
            pcall(function() mod:set("compact_mode", w._sttm_compact or false) end)
        end)
        cb("search_clear_btn", function()
            local sb = view._sttm_search_widget
            if sb then
                sb.content.input_text = ""
                sb.content.caret_position = 1
                if sb.content.hotspot then sb.content.hotspot.is_focused = false end
                if sb.content.hotspot then sb.content.hotspot.is_writing = false end
                sb.content._sttm_blur_frames = 3
            end
            local sttm = rawget(_G, "STTM")
            if sttm and sttm.search_filter_ui then
                sttm.search_filter_ui.set_query("")
                if sttm.search_filter_ui.clear_highlights then
                    sttm.search_filter_ui.clear_highlights()
                end
            end
            w._sttm_selected_result = nil
            w._sttm_selected_node_name = nil
            w._sttm_highlighted_synergy = nil
            w._sttm_selected_stat = nil
            w._sttm_selected_stat_tids = nil
            w._detail_mode = nil
            w.style.detail_icon.color = { 0, 0, 0, 0 }
            w.style.detail_icon.size = { 0, 0 }
            pcall(function()
                local sttm = rawget(_G, "STTM")
                local overlay = sttm and sttm.talent_tree_overlay
                if overlay then
                    if overlay.clear_all_highlights then
                        overlay.clear_all_highlights()
                    else
                        if overlay.clear_search_highlights then overlay.clear_search_highlights() end
                        if overlay.clear_synergy_highlights then overlay.clear_synergy_highlights() end
                    end
                end
            end)
            pcall(function() mod:set("compact_mode", false) end)
        end)
        local tr = sttm and sttm.tree_resizer
        if tr then
            cb("resize_down", function() tr.set_width_scale((tr.get_width_scale() or 0.7) - 0.05) end)
            cb("resize_up", function() tr.set_width_scale((tr.get_width_scale() or 0.7) + 0.05) end)
            cb("resize_reset", function() tr.restore() end)
        else
            cb("resize_down", function()
                local s2 = rawget(_G, "STTM")
                local tr2 = s2 and s2.tree_resizer
                if tr2 then tr2.set_width_scale((tr2.get_width_scale() or 0.7) - 0.05) end
            end)
            cb("resize_up", function()
                local s2 = rawget(_G, "STTM")
                local tr2 = s2 and s2.tree_resizer
                if tr2 then tr2.set_width_scale((tr2.get_width_scale() or 0.7) + 0.05) end
            end)
            cb("resize_reset", function()
                local s2 = rawget(_G, "STTM")
                local tr2 = s2 and s2.tree_resizer
                if tr2 then tr2.restore() end
            end)
        end
    end
    local function _widget_attached(name)
        return view._widgets_by_name and view._widgets_by_name[name] ~= nil
    end
    if not _widget_attached("sttm_overlay_widget") then
        view._sttm_overlay_widget = nil
    end
    if not view._sttm_overlay_widget then
        pcall(function()
            local def = UIWidget.create_definition(TalentOverlayWidget.create_definition(), "screen", nil, {640,800})
            local w = view:_create_widget("sttm_overlay_widget", def)
            local sx = mod:get("overlay_x") or 320
            local sy = mod:get("overlay_y") or 250
            w.offset = {sx, sy, 350}
            w._sttm_compact = mod:get("compact_mode") or false
            _ensure_overlay_callbacks(w)
            view._widgets[#view._widgets + 1] = w; view._sttm_overlay_widget = w
            -- Created fully hidden: the overlay never paints a grey placeholder,
            -- the first visible frame is always real content (or still hidden).
            pcall(function()
                local sttm = rawget(_G, "STTM")
                if TalentOverlayWidget and TalentOverlayWidget._show_waiting then
                    TalentOverlayWidget._show_waiting(w, sttm)
                end
            end)
        end)
    else
        pcall(_ensure_overlay_callbacks, view._sttm_overlay_widget)
    end
    if not _widget_attached("sttm_search_widget") then
        view._sttm_search_widget = nil
    end
    -- Search widget gated by enable_search_filter setting
    if mod:get("enable_search_filter") ~= false then
        if not view._sttm_search_widget then
            pcall(function()
                local Tpl = require("scripts/ui/pass_templates/text_input_pass_templates")
                if Tpl and Tpl.terminal_input_field then
                    local sw = view:_create_widget("sttm_search_widget", UIWidget.create_definition(Tpl.terminal_input_field, "screen", nil, {360,40}))
                    sw.offset = {332,253,355}; sw.content.input_text = ""; sw.content.placeholder_text = "Search talents..."
                    sw.content.active_placeholder_text = "Search talents..."; sw.content.max_length = 128
                    sw.content.caret_position = 1; sw.content.is_text_box = true
                    if sw.content.hotspot then sw.content.hotspot.use_is_focused = true end
                    view._widgets[#view._widgets + 1] = sw; view._sttm_search_widget = sw
                end
            end)
        end
    elseif view._sttm_search_widget then
        view._sttm_search_widget.visible = false
    end
end

function TalentTreeHooks._cache(view)
    pcall(function()
        if view.get_active_layout then
            local l = view:get_active_layout()
            if l and l.archetype_name then cached_archetype = tostring(l.archetype_name) end
            -- DIAG: dump layout fields to find where selected talents are stored
            if l and DebugFileLog and not TalentTreeHooks._layout_dumped then
                TalentTreeHooks._layout_dumped = true
                local lkeys = {}
                for k, v in pairs(l) do
                    local vt = type(v)
                    if vt == "table" then
                        local count = 0; for _ in pairs(v) do count = count + 1 end
                        vt = "table(" .. count .. ")"
                    end
                    lkeys[#lkeys + 1] = tostring(k) .. "=" .. vt
                end
                DebugFileLog.write("[SYN-LAYOUT] layout keys: " .. table.concat(lkeys, " | "))
                -- If layout has nodes/talents table, dump first few
                if l.talents and type(l.talents) == "table" then
                    local samples = {}
                    local n = 0
                    for k in pairs(l.talents) do
                        n = n + 1; samples[#samples + 1] = tostring(k)
                        if n >= 10 then break end
                    end
                    DebugFileLog.write("[SYN-LAYOUT] layout.talents(" .. tostring(n) .. "): " .. table.concat(samples, ",") .. (n>10 and "..." or ""))
                end
                if l.nodes and type(l.nodes) == "table" then
                    local samples = {}
                    local n = 0
                    for k, v in pairs(l.nodes) do
                        n = n + 1
                        local vt = type(v)
                        if vt == "table" then
                            local inner = {}
                            for ik in pairs(v) do inner[#inner + 1] = tostring(ik); if #inner >= 4 then break end end
                            vt = "{" .. table.concat(inner, ",") .. "}"
                        elseif vt == "string" then vt = '"' .. v .. '"'
                        elseif vt == "boolean" then vt = tostring(v)
                        end
                        samples[#samples + 1] = tostring(k) .. ":" .. vt
                        if n >= 8 then break end
                    end
                    DebugFileLog.write("[SYN-LAYOUT] layout.nodes(" .. tostring(n) .. "): " .. table.concat(samples, ", "))
                end
            end
        end
        -- DIAG: dump view fields to understand available talent data sources
        if DebugFileLog and not TalentTreeHooks._view_dumped then
            TalentTreeHooks._view_dumped = true
            local vkeys = {}
            for k, v in pairs(view) do
                local vt = type(v)
                if vt == "table" then
                    local count = 0; for _ in pairs(v) do count = count + 1 end
                    vt = "table(" .. count .. ")"
                elseif vt == "function" then vt = "function"
                elseif vt == "string" then vt = '"' .. tostring(v):sub(1, 40) .. '"'
                end
                if type(k) == "string" and not k:match("^_sttm") then
                    vkeys[#vkeys + 1] = tostring(k) .. "=" .. vt
                end
            end
            DebugFileLog.write("[SYN-VIEW] view keys: " .. table.concat(vkeys, " | "))
            -- Check for node-related tables
            if view._node_by_name then
                local t = type(view._node_by_name)
                if t == "table" then
                    local count = 0
                    for _ in pairs(view._node_by_name) do count = count + 1 end
                    DebugFileLog.write("[SYN-VIEW] _node_by_name is table with " .. tostring(count) .. " entries")
                else
                    DebugFileLog.write("[SYN-VIEW] _node_by_name is " .. t)
                end
            end
            if type(view._widgets_by_name) == "table" then
                local count = 0
                for _ in pairs(view._widgets_by_name) do count = count + 1 end
                DebugFileLog.write("[SYN-VIEW] _widgets_by_name count=" .. tostring(count))
            end
        end
    end)
end
function TalentTreeHooks._sync(view)
    if not view then return end
    -- One-time structural dump so we can confirm the real source of selected
    -- talents and the real talent IDs without guessing.
    _diag_view_structure(view)

    pcall(function()
        local arch = _view_collect_archetype(view)
        -- Refresh cached_archetype whenever the view reports one, so switching
        -- between archetypes (and builds) re-runs synergy analysis for the
        -- correct tree instead of keeping the initially cached archetype.
        if type(arch) == "string" and arch ~= "" then cached_archetype = arch end

        -- AUTHORITATIVE: the saved profile / active preset. When the player switches
        -- builds the game updates this immediately, while the view's selection
        -- tables (below) are NOT refreshed — they keep the first build. The
        -- profile is therefore the single source of truth: whenever its node
        -- UUIDs resolve to talent names we use them unconditionally.
        local prof = _read_saved_profile()
        if prof.archetype and prof.archetype ~= "" then cached_archetype = prof.archetype end
        local prof_has = next(prof.talents) ~= nil

        -- The profile stores NODE UUIDs; resolve them to talent names so the
        -- set is in the same domain as the view / SynergyDetector.
        local pt = _resolve_profile_talents(prof.talents, view)
        local pt_has = next(pt) ~= nil
        if prof_has and not pt_has and not TalentTreeHooks._resolve_diag then
            TalentTreeHooks._resolve_diag = true
            local raw = {}
            for tid in pairs(prof.talents) do raw[#raw + 1] = tid end
            table.sort(raw)
            local sample = {}
            for i = 1, math.min(10, #raw) do sample[i] = raw[i] end
            DebugFileLog.write("[STTM-SYNC] profile UUIDs did NOT resolve to talent names: " .. table.concat(sample, ", "))
            -- Probe the FIRST profile UUID against every lookup strategy so we
            -- can see exactly which mapping the view supports.
            pcall(function()
                local uid = raw[1]
                if uid then
                    local findings = {}
                    local ok1, node1 = pcall(function() return view and view:_node_by_name(uid) end)
                    if ok1 then
                        if type(node1) == "table" then
                            local tn = node1.talent
                            local tname = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                            findings[#findings + 1] = "_node_by_name(uuid) -> node.talent=" .. tostring(tname)
                        else
                            findings[#findings + 1] = "_node_by_name(uuid) -> " .. tostring(node1)
                        end
                    else
                        findings[#findings + 1] = "_node_by_name(uuid) error: " .. tostring(node1)
                    end
                    if view and view.get_active_layout then
                        local l = view:get_active_layout()
                        if type(l) == "table" and type(l.nodes) == "table" then
                            local layout_hit = false
                            for _, n in pairs(l.nodes) do
                                if type(n) == "table" and (n.id == uid or n.node_id == uid or n.name == uid) then
                                    layout_hit = true
                                    local tn = n.talent
                                    local tname = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                                    findings[#findings + 1] = "layout node id-match -> talent=" .. tostring(tname)
                                    break
                                end
                            end
                            if not layout_hit then findings[#findings + 1] = "layout: no node id/name == uuid" end
                        end
                    end
                    if view and view._widgets_by_name and type(view._widgets_by_name) == "table" then
                        local wid = view._widgets_by_name[uid]
                        if type(wid) == "table" then
                            local tn = wid.content and (wid.content.talent_id or wid.content.talent_name or wid.content.talent)
                            local tname = (type(tn) == "string" and tn) or (type(tn) == "table" and tn.name)
                            findings[#findings + 1] = "widget[uuid].content -> " .. tostring(tname)
                        else
                            findings[#findings + 1] = "widget[uuid] missing"
                        end
                    end
                    DebugFileLog.write("[STTM-SYNC] probe " .. tostring(uid) .. " -> " .. table.concat(findings, " | "))
                end
            end)
        end

        -- PRIMARY: the resolved profile wins whenever non-empty. The view is
        -- only consulted as a fallback when the profile is empty/unresolvable.
        local t = pt
        if not next(t) then
            -- View is correct on first entry but stale after a build switch;
            -- still useful when the profile is empty (e.g. tree opened before
            -- the save is fully loaded).
            t = _view_collect_selected(view)
            if not next(t) then
                -- FALLBACK 1: view's preview player profile
                local vp = _read_player_profile(view)
                for tid in pairs(vp.talents) do t[tid] = true end
                if vp.archetype and not cached_archetype then cached_archetype = vp.archetype end
            end
            if not next(t) then
                -- FALLBACK 2: profile save (works before the view is fully built)
                TalentTreeHooks._load_from_profile(view)
                for tid in pairs(current_view_talents) do t[tid] = true end
            end
        end

        if next(t) then
            -- Detect build switches: log once per change so we can confirm the
            -- talent set really updates when a different loadout is selected.
            local fp = {}
            for tid in pairs(t) do fp[#fp + 1] = tid end
            table.sort(fp)
            local key = table.concat(fp, ",")
            if key ~= TalentTreeHooks._last_synced_key then
                local prev = TalentTreeHooks._last_synced_key
                TalentTreeHooks._last_synced_key = key
                if mod and mod.info then
                    DebugFileLog.write("[STTM-SYNC] build changed -> " .. #fp .. " talents (src=" .. tostring(t == pt and "saved_profile" or "view") .. "): " .. tostring(key))
                end
                -- Fresh build selected: reset every downstream cache so the
                -- widget re-analyzes (synergies + calculator) the NEW build.
                if prev ~= nil then
                    pcall(function()
                        local S = rawget(_G, "STTM")
                        if S and S.on_build_switch then S.on_build_switch(cached_archetype, fp) end
                    end)
                end
            end
            current_view_talents = t
            if not TalentTreeHooks._sync_warn_done then
                TalentTreeHooks._sync_warn_done = true
                local ids = {}
                for tid in pairs(t) do ids[#ids + 1] = tid end
                table.sort(ids)
                if mod and mod.info then
                    DebugFileLog.write("[STTM-SYNC] synced " .. #ids .. " talents: " .. table.concat(ids, ", "))
                end
            end
        else
            if mod and mod.warning and not TalentTreeHooks._sync_empty_done then
                TalentTreeHooks._sync_empty_done = true
                DebugFileLog.write("[STTM-SYNC] _sync found 0 talents (view+profile both empty)")
            end
        end
    end)
end

function TalentTreeHooks.get_talent_ids() local ids = {}; for tid in pairs(current_view_talents) do table.insert(ids, tid) end; return ids end
function TalentTreeHooks.get_current_archetype() if type(cached_archetype) ~= "string" then return nil end; return cached_archetype end
function TalentTreeHooks.get_view() return talent_tree_view end
function TalentTreeHooks.is_talent_tree_open() return talent_tree_view ~= nil end

-- Called when the player applies a different build/preset. The view's
-- selection tables are stale after such a switch, so clear the cached set and
-- force a fresh authoritative read from the saved profile (see _sync).
function TalentTreeHooks.force_resync()
    current_view_talents = {}
    TalentTreeHooks._last_synced_key = nil
    TalentTreeHooks._resolve_diag = nil
    TalentTreeHooks._map_diag = nil
    TalentTreeHooks._sync_warn_done = nil
    TalentTreeHooks._sync_empty_done = nil
    -- A preset was applied from the list: forget the previous build entirely.
    pcall(function()
        local S = rawget(_G, "STTM")
        if S and S.on_build_switch then S.on_build_switch(nil, {}) end
    end)
    local v = talent_tree_view
    if v and TalentTreeHooks._sync then
        pcall(TalentTreeHooks._sync, v)
    end
end

function TalentTreeHooks.add_talent(node_id)
    if not talent_tree_view then return false end
    local ok, result = pcall(function()
        local node = talent_tree_view._node_by_name and talent_tree_view:_node_by_name(node_id)
        if node and talent_tree_view._apply_talent then
            return talent_tree_view:_apply_talent(node)
        end
        return false
    end)
    return ok and result or false
end

function TalentTreeHooks.remove_talent(node_id)
    if not talent_tree_view then return false end
    local ok, result = pcall(function()
        local node = talent_tree_view._node_by_name and talent_tree_view:_node_by_name(node_id)
        if node and talent_tree_view._remove_talent then
            return talent_tree_view:_remove_talent(node)
        end
        return false
    end)
    return ok and result or false
end

-- Force the overlay widget to redraw right now (called from mod.update so
-- synergies refresh on every frame, not only on mouse hover). The panel
-- rebuild is throttled: unchanged content is NOT recomputed every frame
-- (that per-frame get_current_stats pass over all talents stuttered drag and
-- wheel-scrolling), so this is now a cheap change check.
function TalentTreeHooks.refresh_overlay()
    local v = talent_tree_view
    if not v or not v._sttm_overlay_widget then return end
    if not STTM._refresh_diag then
        STTM._refresh_diag = true
        DebugFileLog.write("[STTM-UPD] refresh_overlay called")
    end
    _maybe_update_overlay(v)
end

return TalentTreeHooks
