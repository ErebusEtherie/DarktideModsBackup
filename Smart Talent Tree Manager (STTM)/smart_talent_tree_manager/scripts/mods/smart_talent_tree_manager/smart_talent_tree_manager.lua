local mod = get_mod("smart_talent_tree_manager")
local STTM_VERSION = "1.5"

local ok_BT, BuffTemplates = pcall(require, "scripts/settings/buff/buff_templates")
if not ok_BT then BuffTemplates = nil end

local function load_module(name, path)
    local ok, result = pcall(function() return mod:io_dofile(path) end)
    if not ok or not result then
        mod:warning("[STTM] load_module FAILED: " .. tostring(name) .. " path=" .. tostring(path) .. " err=" .. tostring(result))
        return {}
    end
    return result
end

local Utils = load_module("utils", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils")
local TalentParser = load_module("talent_parser", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/talent_parser")
local BlitzSwapper = load_module("blitz_swapper", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/blitz_swapper")
local StatModel = load_module("stat_model", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/stat_model")
local StatCalculator = load_module("stat_calculator", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/stat_calculator")
local TalentRegistry = load_module("talent_registry", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/talent_registry")
local TalentSimulator = load_module("talent_simulator", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/talent_simulator")
local BuildHistory = load_module("build_history", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/build_history")
local SynergyDetector = load_module("synergy_detector", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/synergy_detector")
mod:info("[STTM] SynergyDetector loaded; analyze=" .. tostring(SynergyDetector and SynergyDetector.analyze ~= nil))
if SynergyDetector and SynergyDetector.set_buff_templates then
    SynergyDetector.set_buff_templates(BuffTemplates)
end
local PatchTracker = load_module("patch_tracker", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/patch_tracker")
local MemoryProfiler = load_module("memory_profiler", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/memory_profiler")
local BuildComparison = load_module("build_comparison", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/core/build_comparison")
local TalentTreeHooks = load_module("talent_tree_hooks", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/integration/talent_tree_hooks")
local Keybinds = load_module("keybinds", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/integration/keybinds")
local BetterLoadoutsSync = load_module("better_loadouts_sync", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/integration/better_loadouts_sync")
local ConflictDetector = load_module("conflict_detector", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/integration/conflict_detector")
local TreeResizer = load_module("tree_resizer", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/integration/tree_resizer")
local TalentTreeOverlay = load_module("talent_tree_overlay", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/ui/talent_tree_overlay")
local SearchFilterUI = load_module("search_filter_ui", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/ui/search_filter_ui")

local mod_settings = {}
function mod_settings.get(key) return mod:get(key) end

local DebugFileLog = load_module("debug_file_log", "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log")
local _dlog_reset_done = false
local _dlog_tal_dumped = false
local _dlog_last_arch = nil

local STTM = {
    version = STTM_VERSION, mod = mod, settings = mod_settings, is_ready = false,
    talent_tree_hooks = TalentTreeHooks, talent_parser = TalentParser,
    blitz_swapper = BlitzSwapper, stat_calculator = StatCalculator, stat_model = StatModel,
    talent_simulator = TalentSimulator, build_history = BuildHistory,
    synergy_detector = SynergyDetector, patch_tracker = PatchTracker,
    talent_tree_overlay = TalentTreeOverlay, search_filter_ui = SearchFilterUI,
    tree_resizer = TreeResizer,
    _diag_enabled = true,
    _dlog = DebugFileLog,
}

-- Localize WITHOUT formatting: Managers.localization:_lookup(key) returns the
-- raw template and never logs "Missing context value" (unlike Localize, which
-- logs it for EVERY {placeholder} when context is missing/partial, spamming the
-- console). Falls back to a plain Localize wrapped in pcall.
function STTM._safe_localize(s)
    if type(s) ~= "string" or s == "" then return nil end
    local lm = Managers and Managers.localization
    if lm and lm._lookup then
        local ok, r = pcall(function() return lm:_lookup(s) end)
        if ok and type(r) == "string" and r ~= "" then return r end
    end
    local ok, r = pcall(Localize, s)
    if ok and type(r) == "string" and r ~= "" then return r end
    return nil
end

function STTM.is_search_active()
    return TalentTreeHooks.is_search_active and TalentTreeHooks.is_search_active()
end

function STTM.get_search_results()
    if TalentTreeHooks.get_search_results then return TalentTreeHooks.get_search_results() end
    return {}
end

function STTM.set_search_results(results)
    if TalentTreeHooks.set_search_results then TalentTreeHooks.set_search_results(results) end
end

function STTM.compare_current_builds()
    return BuildComparison.get_current_vs_previous()
end

function STTM.get_comparison_display()
    local result = BuildComparison.get_current_vs_previous()
    if not result then return nil end
    return BuildComparison.format_for_display(result)
end

function STTM.compute_blitz_swap(current_nodes, target_blitz)
    return BlitzSwapper.compute_minimal_respec(current_nodes, target_blitz)
end

function STTM.get_talent_tree(archetype)
    local tp = TalentParser
    if tp and tp.get_talent_tree then
        local ok, result = pcall(tp.get_talent_tree, tp, archetype)
        return ok and result or nil
    end
    return nil
end

function STTM.get_previous_build()
    local bh = BuildHistory
    if bh and bh.get_current then
        local ok, result = pcall(bh.get_current, bh)
        if ok and result then return result end
    end
    return nil
end

function STTM.calculate_stats(selected_nodes, archetype)
    if not selected_nodes or #selected_nodes == 0 then return nil end
    local sc = StatCalculator
    if sc and sc.calculate then
        local ok, result = pcall(sc.calculate, selected_nodes, archetype)
        if ok and result and (next(result.flat_stats or {}) or next(result.percentage_stats or {}) or next(result.armor_type_bonuses or {})) then
            return result
        end
    end
    -- Fallback: current build stats if it matches
    local current = STTM.get_current_build()
    if current and current.archetype == archetype then
        local cur_ids = current.talent_ids
        local same = #cur_ids == #selected_nodes
        if same then
            for i = 1, #cur_ids do
                if cur_ids[i] ~= selected_nodes[i] then same = false; break end
            end
        end
        if same then return STTM.get_current_stats() end
    end
    return nil
end

function STTM.get_current_build()
    if not STTM._gcb_diag then
        STTM._gcb_diag = true
        local tids = TalentTreeHooks.get_talent_ids and TalentTreeHooks.get_talent_ids()
        DebugFileLog.write("[STTM-GCB] called; talent_ids=" .. tostring(tids and #tids or 0) .. " arch=" .. tostring(TalentTreeHooks.get_current_archetype and TalentTreeHooks.get_current_archetype()))
    end
    local talent_ids = TalentTreeHooks.get_talent_ids and TalentTreeHooks.get_talent_ids()
    if not talent_ids or #talent_ids == 0 then
        local v = TalentTreeHooks.get_view and TalentTreeHooks.get_view()
        if v and TalentTreeHooks._sync then pcall(TalentTreeHooks._sync, v) end
        talent_ids = TalentTreeHooks.get_talent_ids and TalentTreeHooks.get_talent_ids()
    end
    if not talent_ids or #talent_ids == 0 then
        if mod and mod.warning and not STTM._gcb_warn_done then
            STTM._gcb_warn_done = true
            DebugFileLog.write("[STTM-GCB] get_current_build: 0 talents (view=" .. tostring(TalentTreeHooks.get_view and TalentTreeHooks.get_view() ~= nil) .. ")")
        end
    end
    if not talent_ids or #talent_ids == 0 then return nil end
    local arch = TalentTreeHooks.get_current_archetype and TalentTreeHooks.get_current_archetype()
    local display_names = {
        veteran = "Veteran", zealot = "Zealot", psyker = "Psyker", ogryn = "Ogryn",
        adamant = "Arbites", broker = "Hive Scum", cryptic = "Skitarii",
    }
    return { archetype = display_names[arch] or arch or "unknown", talent_ids = talent_ids }
end

-- === STAT / SYNERGY HELPERS ===
--
--

-- Stat classification, labels, DR/multiplier math, categorization and formatting
-- live in core/stat_model.lua (loaded as StatModel).

-- Returns three tables:
--   always_on  = stat_buffs that are permanently active (base, one stack)
--   conditional = conditional_stat_buffs (only active when a condition is met)
--   potential  = the MAXIMUM hypothetical contribution of this talent's buffs:
--                always-on and conditional stat_buffs each multiplied by
--                max_stacks, plus lerped_stat_buffs capped at their max value.
--
-- always_on/conditional feed the passive calculator (base, unstacked). The
-- potential table feeds the synergy engine, which reports the highest value a
-- build can theoretically reach (full stacks + all conditions/abilities active).
local function _resolve_buff_stats(talent)
    local always_on, conditional, potential = {}, {}, {}
    if not BuffTemplates then return always_on, conditional, potential end
    local buff_refs = {}
    if talent.passive and type(talent.passive) == "table" and talent.passive.buff_template_name then
        buff_refs[#buff_refs+1] = talent.passive.buff_template_name
    end
    if talent.coherency and type(talent.coherency) == "table" and talent.coherency.buff_template_name then
        buff_refs[#buff_refs+1] = talent.coherency.buff_template_name
    end
    local function _add_potential(k, v)
        if type(v) == "number" then potential[k] = (potential[k] or 0) + v end
    end
    local seen = {}
    local function _extract(tmpl, buff_name)
        if not tmpl or type(tmpl) ~= "table" then return end
        local max_stacks = tmpl.max_stacks
        local ov = TalentRegistry and TalentRegistry.stack_override(buff_name)
        if type(ov) == "number" then max_stacks = ov end
        if type(max_stacks) ~= "number" or max_stacks < 1 then max_stacks = 1 end

        local src = tmpl.stat_buffs
        if not src or not next(src) then
            local overrides = tmpl.talent_overrides
            if overrides and overrides[1] and overrides[1].stat_buffs then
                src = overrides[1].stat_buffs
            end
        end
        if src and type(src) == "table" then
            for k, v in pairs(src) do
                if type(v) == "number" then
                    always_on[k] = v
                    _add_potential(k, v * max_stacks)
                end
            end
        end

        local cond = tmpl.conditional_stat_buffs
        if cond and type(cond) == "table" then
            for k, v in pairs(cond) do
                if type(v) == "number" then
                    conditional[k] = v
                    _add_potential(k, v * max_stacks)
                end
            end
        end

        -- lerped_stat_buffs interpolate toward a cap; the cap is the max value.
        local lerp = tmpl.lerped_stat_buffs
        if lerp and type(lerp) == "table" then
            for k, spec in pairs(lerp) do
                local maxv
                if type(spec) == "table" then
                    maxv = spec.max or spec.to or spec[2]
                elseif type(spec) == "number" then
                    maxv = spec
                end
                if type(maxv) == "number" then
                    conditional[k] = conditional[k] or maxv
                    _add_potential(k, maxv)
                end
            end
        end
    end
    local queue = {}
    for _, bn in ipairs(buff_refs) do queue[#queue + 1] = bn end
    while #queue > 0 do
        local buff_name = table.remove(queue, 1)
        if not seen[buff_name] then
            seen[buff_name] = true
             local tmpl = BuffTemplates[buff_name]
             if tmpl then
                 _extract(tmpl, buff_name)
                local child_name = tmpl.child_buff_template
                if child_name then queue[#queue + 1] = child_name end
                local children = tmpl.child_buff_templates
                if type(children) == "table" then
                    for _, cn in ipairs(children) do queue[#queue + 1] = cn end
                end
            end
        end
    end
    return always_on, conditional, potential
end

local _stats_cache = nil
local _stats_cache_key = nil
local _last_build_snapshot = nil

local function _build_stats_key(arch, talent_ids)
    local ids = {}
    for i = 1, #talent_ids do ids[i] = tostring(talent_ids[i]) end
    table.sort(ids)
    return tostring(arch) .. "|" .. table.concat(ids, ",")
end

function STTM.invalidate_stats_cache()
    _stats_cache = nil
    _stats_cache_key = nil
end

-- Called whenever a different build/preset is applied. The whole widget must
-- forget the previous build and re-analyze the freshly selected one: drop the
-- stats cache, drop the comparison cache, push the outgoing build into history
-- and clear any diff/highlight state so nothing from the old build lingers.
function STTM.on_build_switch(arch, talent_ids)
    DebugFileLog.write("[STTM] on_build_switch: arch=" .. tostring(arch) .. " talents=" .. tostring(talent_ids and #talent_ids or 0))
    STTM.invalidate_stats_cache()
    if _last_build_snapshot and BuildHistory and BuildHistory.push then
        pcall(BuildHistory.push, _last_build_snapshot)
    end
    -- Prevent a duplicate push: the next _record_build_change would otherwise
    -- push the same old snapshot again once the stats cache rebuilds.
    _last_build_snapshot = nil
    if BuildComparison and BuildComparison.invalidate_cache then
        pcall(BuildComparison.invalidate_cache)
    end
    if BuildHistory and BuildHistory.get_index and mod and mod.info then
        DebugFileLog.write("[STTM] on_build_switch: history index=" .. tostring(BuildHistory.get_index()))
    end
    -- Clear diff / highlight state tied to the previous build so the tree
    -- never shows green/red marks computed for the old talent set.
    pcall(function()
        if TalentTreeOverlay then
            if TalentTreeOverlay.set_diff_mode then TalentTreeOverlay.set_diff_mode(false) end
            if TalentTreeOverlay.clear_highlights then TalentTreeOverlay.clear_highlights() end
            if TalentTreeOverlay.clear_all_highlights then TalentTreeOverlay.clear_all_highlights()
            elseif TalentTreeOverlay.clear_search_highlights then TalentTreeOverlay.clear_search_highlights() end
        end
    end)
    -- Reset the search box (text + focus + query) so a stale search cannot
    -- re-highlight nodes on the freshly selected build.
    pcall(function()
        local hooks = TalentTreeHooks
        local view = hooks and hooks.get_view and hooks.get_view()
        local sb = view and view._sttm_search_widget
        if sb and sb.content then
            sb.content.input_text = ""
            sb.content.caret_position = 1
            if sb.content.hotspot then
                sb.content.hotspot.is_focused = false
                sb.content.hotspot.is_writing = false
            end
        end
        local sf = SearchFilterUI
        if sf and sf.clear_query then sf.clear_query() end
        if sf and sf.clear_highlights then sf.clear_highlights() end
    end)
end

-- Called on every detected build change: the outgoing build is pushed into
-- BuildHistory so it becomes the "previous" build for comparison / undo.
-- The raw archetype key is stored so talent names resolve via the parser.
local function _record_build_change(arch, talent_ids)
    if _last_build_snapshot and BuildHistory and BuildHistory.push then
        pcall(BuildHistory.push, _last_build_snapshot)
    end
    local ids_copy = {}
    for i = 1, #talent_ids do ids_copy[i] = talent_ids[i] end
    _last_build_snapshot = { archetype = arch, talent_ids = ids_copy }
    if BuildComparison and BuildComparison.invalidate_cache then
        pcall(BuildComparison.invalidate_cache)
    end
end

function STTM.get_current_stats()
    local talent_ids = TalentTreeHooks.get_talent_ids and TalentTreeHooks.get_talent_ids()
    if not talent_ids or #talent_ids == 0 then return nil end
    local arch = TalentTreeHooks.get_current_archetype and TalentTreeHooks.get_current_archetype()
    if not arch then return nil end

    local cache_key = _build_stats_key(arch, talent_ids)
    if _stats_cache and _stats_cache_key == cache_key then
        return _stats_cache
    end
    local build_changed = (_stats_cache_key ~= cache_key)

    local ok_A, Archetypes = pcall(require, "scripts/settings/archetype/archetypes")
    if not ok_A or not Archetypes then return nil end
    local archetype = Archetypes[arch]
    if not archetype or not archetype.talents then return nil end

    local flat, pct, armor = {}, {}, {}
    local stat_sources = {}
    local tid_to_name = {}
    local tid_to_icon = {}
    local talents_list = {}
    local cond_flat, cond_pct, cond_armor = {}, {}, {}
    local cond_sources = {}
    local pot_flat, pot_pct, pot_armor = {}, {}, {}
    local pot_sources = {}

    -- A single talent can emit the same normalized target through several raw
    -- keys (e.g. cleave + max_hit_mass). Only record the talent as a source once
    -- per target so the panel never lists the same talent twice for one row.
    local function _add_source(tbl, target, tid)
        local list = tbl[target]
        if not list then list = {}; tbl[target] = list end
        for i = 1, #list do
            if list[i] == tid then return end
        end
        list[#list + 1] = tid
    end

    -- Cap a single talent's contribution to one normalized target at its MAX
    -- value (not a sum). One talent often emits several raw keys that all mean
    -- the same bonus (e.g. cleave boost -> attack + impact hit-mass, both +25%),
    -- and those must not stack into +50%. Different talents still sum normally.
    local target_tid_val = {}

    local function _apply_stat(stat_name, val, tid)
        local c = StatModel.classify(stat_name, val)
        if not c then return end
        local target = c.target
        _add_source(stat_sources, target, tid)
        local bucket = (c.bucket == "flat" and flat) or (c.bucket == "armor" and armor) or pct
        local key = target .. "\0" .. tid
        local cur = target_tid_val[key] or 0
        if c.value > cur then
            bucket[target] = (bucket[target] or 0) + (c.value - cur)
            target_tid_val[key] = c.value
        end
    end

    local cond_tid_val = {}
    local function _apply_conditional(stat_name, val, tid)
        local c = StatModel.classify(stat_name, val)
        if not c then return end
        local target = c.target
        _add_source(cond_sources, target, tid)
        local bucket = (c.bucket == "flat" and cond_flat) or (c.bucket == "armor" and cond_armor) or cond_pct
        local key = target .. "\0" .. tid
        local cur = cond_tid_val[key] or 0
        if c.value > cur then
            bucket[target] = (bucket[target] or 0) + (c.value - cur)
            cond_tid_val[key] = c.value
        end
    end

    -- Accumulates the maximum-hypothetical view used by the synergy engine.
    local pot_tid_val = {}
    local function _apply_potential(stat_name, val, tid)
        local c = StatModel.classify(stat_name, val)
        if not c then return end
        local target = c.target
        _add_source(pot_sources, target, tid)
        local bucket = (c.bucket == "flat" and pot_flat) or (c.bucket == "armor" and pot_armor) or pot_pct
        local key = target .. "\0" .. tid
        local cur = pot_tid_val[key] or 0
        if c.value > cur then
            bucket[target] = (bucket[target] or 0) + (c.value - cur)
            pot_tid_val[key] = c.value
        end
    end

    for _, tid in ipairs(talent_ids) do
        local talent = archetype.talents[tid]
        if talent then
            local loc = STTM._safe_localize(talent.display_name or talent.name or tid)
            tid_to_name[tid] = loc or (talent.display_name or talent.name or tid)
            local ticon = talent.icon or talent.large_icon or talent.small_icon or talent.hud_icon
            if type(ticon) == "string" and ticon ~= "" then tid_to_icon[tid] = ticon end

            -- Lightweight talent record for the synergy engine. Synergies are
            -- derived from TALENT DATA (conditions / abilities / mechanics), so
            -- we capture the (localized) description, type and conditional flag.
            do
                local ldesc = STTM._safe_localize(talent.description or talent.desc or "")
                local desc_str = (ldesc and ldesc ~= "") and ldesc or (talent.description or talent.desc or "")
                local dl = string.lower(desc_str)
                local is_cond = string.find(dl, "when ") or string.find(dl, "after ")
                    or string.find(dl, "on kill") or string.find(dl, "on hit")
                    or string.find(dl, "while ") or string.find(dl, "during ")
                    or string.find(dl, "upon ") or string.find(dl, "for each ")
                    or string.find(dl, "below ") or string.find(dl, "at full")
                    or string.find(dl, "spend toughness") or false
                local reg = TalentRegistry and TalentRegistry.get(tid)
                local rtype = (reg and reg.type) or talent.talent_type
                local rcond = (reg and reg.conditional) or is_cond
                local hnote = TalentRegistry and TalentRegistry.hidden_note(tid)
                talents_list[#talents_list + 1] = {
                    id = tid,
                    name = tid_to_name[tid],
                    description = desc_str,
                    talent_type = rtype,
                    is_conditional = not not rcond,
                    keywords = talent.keywords,
                    hidden_note = hnote,
                }
            end
            if STTM._diag_enabled then
                local passive_keys, passive_nums = {}, 0
                if talent.passive and type(talent.passive) == "table" then
                    for k, v in pairs(talent.passive) do
                        passive_keys[#passive_keys+1] = tostring(k) .. "(" .. type(v) .. ")"
                        if type(v) == "number" then passive_nums = passive_nums + 1 end
                    end
                end
                local bt_name = talent.passive and talent.passive.buff_template_name or "none"
                mod:info("[STTM] CALC_DIAG tid=" .. tostring(tid)
                    .. " passive=" .. tostring(talent.passive ~= nil) .. "(" .. passive_nums .. " nums): " .. table.concat(passive_keys, ", ")
                    .. " | buff_template=" .. tostring(bt_name))
                local bt_stats = _resolve_buff_stats(talent)
                local bt_count = 0
                local bt_samples = {}
                for sk, sv in pairs(bt_stats) do
                    bt_count = bt_count + 1
                    if bt_count <= 12 then bt_samples[#bt_samples+1] = sk .. "=" .. tostring(sv) end
                end
                mod:info("[STTM] CALC_DIAG buff_resolved=" .. tostring(bt_count) .. " stats: " .. table.concat(bt_samples, ", ")
                    .. " | BuffTemplates_loaded=" .. tostring(BuffTemplates ~= nil))
            end
            -- Source 1: stat_buffs (always-on passive stats)
            if talent.stat_buffs and type(talent.stat_buffs) == "table" then
                for stat_name, val in pairs(talent.stat_buffs) do
                    _apply_stat(stat_name, val, tid)
                    _apply_potential(stat_name, val, tid)
                end
            end
            -- Source 2: passive (only if it contains number values = stat table)
            if talent.passive and type(talent.passive) == "table" then
                for stat_name, val in pairs(talent.passive) do
                    if type(val) == "number" then
                        _apply_stat(stat_name, val, tid)
                        _apply_potential(stat_name, val, tid)
                    end
                end
            end
            -- Source 3: stat_bonuses
            if talent.stat_bonuses and type(talent.stat_bonuses) == "table" then
                for stat_name, val in pairs(talent.stat_bonuses) do
                    if type(val) == "number" then
                        _apply_stat(stat_name, val, tid)
                        _apply_potential(stat_name, val, tid)
                    end
                end
            end
            -- Source 4: buffs array
            if talent.buffs and type(talent.buffs) == "table" then
                for _, b in ipairs(talent.buffs) do
                    if type(b) == "table" then
                        local bstat = b.stat or b.type or b.stat_name
                        local bval = b.value or b.modifier or b.amount
                        if bstat and type(bval) == "number" then
                            _apply_stat(bstat, bval, tid)
                            _apply_potential(bstat, bval, tid)
                        end
                    end
                end
            end
            -- Source 5: resolve buff_template_name -> BuffTemplates[name]
            -- always-on buffs -> base totals; conditional -> tracked separately;
            -- potential -> max hypothetical (full stacks + conditions) for synergy
            local bt_stats, bt_conditional, bt_potential = _resolve_buff_stats(talent)
            for stat_name, val in pairs(bt_stats) do
                _apply_stat(stat_name, val, tid)
            end
            for stat_name, val in pairs(bt_conditional) do
                _apply_conditional(stat_name, val, tid)
            end
            for stat_name, val in pairs(bt_potential) do
                _apply_potential(stat_name, val, tid)
            end
        end
    end

    local result = { flat_stats = {}, percentage_stats = {}, armor_type_bonuses = {}, summary = {}, stat_sources = stat_sources, tid_to_name = tid_to_name, tid_to_icon = tid_to_icon, talents = talents_list }
    for k, v in pairs(flat) do result.flat_stats[k] = { value = v, count = #(stat_sources[k] or {}) } end
    for k, v in pairs(pct) do result.percentage_stats[k] = { value = v, count = #(stat_sources[k] or {}) } end
    for k, v in pairs(armor) do result.armor_type_bonuses[k] = { value = v, count = #(stat_sources[k] or {}) } end

    local conditional = { flat_stats = {}, percentage_stats = {}, armor_type_bonuses = {}, stat_sources = cond_sources }
    for k, v in pairs(cond_flat) do conditional.flat_stats[k] = { value = v, count = #(cond_sources[k] or {}), conditional = true } end
    for k, v in pairs(cond_pct) do conditional.percentage_stats[k] = { value = v, count = #(cond_sources[k] or {}), conditional = true } end
    for k, v in pairs(cond_armor) do conditional.armor_type_bonuses[k] = { value = v, count = #(cond_sources[k] or {}), conditional = true } end
    result.conditional = conditional

    -- Maximum-hypothetical view (full stacks + conditions/abilities) for synergy.
    local potential = { flat_stats = {}, percentage_stats = {}, armor_type_bonuses = {}, stat_sources = pot_sources, tid_to_name = tid_to_name, tid_to_icon = tid_to_icon }
    for k, v in pairs(pot_flat) do potential.flat_stats[k] = { value = v, count = #(pot_sources[k] or {}) } end
    for k, v in pairs(pot_pct) do potential.percentage_stats[k] = { value = v, count = #(pot_sources[k] or {}) } end
    for k, v in pairs(pot_armor) do potential.armor_type_bonuses[k] = { value = v, count = #(pot_sources[k] or {}) } end
    result.potential = potential

    if build_changed then
        _record_build_change(arch, talent_ids)
    end
    _stats_cache = result
    _stats_cache_key = cache_key
    return result
end

function STTM.get_current_synergies()
    local dlog = rawget(_G, "STTM") and rawget(_G, "STTM")._dlog
    if not _dlog_reset_done then
        _dlog_reset_done = true
        _dlog_tal_dumped = false
        if DebugFileLog and DebugFileLog.reset then pcall(DebugFileLog.reset) end
        if DebugFileLog and DebugFileLog.write then pcall(function() DebugFileLog.write("=== STTM session start ===") end) end
    end
    local talent_ids = TalentTreeHooks.get_talent_ids and TalentTreeHooks.get_talent_ids()
    if not STTM._syn_diag then
        STTM._syn_diag = true
        DebugFileLog.write("[STTM-SYN] get_current_synergies called; talent_ids=" .. tostring(talent_ids and #talent_ids or 0))
    end
    -- Lazy fill: if the tree view exists but talents were not synced yet
    -- (e.g. the very first frame before _draw_widgets ran), try to sync now
    -- so synergies appear immediately on tree entry, not after hovering.
    if (not talent_ids or #talent_ids == 0) then
        local v = TalentTreeHooks.get_view and TalentTreeHooks.get_view()
        if v and TalentTreeHooks._sync then pcall(TalentTreeHooks._sync, v) end
        talent_ids = TalentTreeHooks.get_talent_ids and TalentTreeHooks.get_talent_ids()
    end
    if not talent_ids or #talent_ids == 0 then
        if dlog then dlog.write("[SYN] NO talent_ids (tree not open / empty)") end
        return {}
    end
    local arch = TalentTreeHooks.get_current_archetype and TalentTreeHooks.get_current_archetype()
    if not arch then
        if dlog then dlog.write("[SYN] no archetype") end
        return {}
    end
    if arch ~= _dlog_last_arch then
        _dlog_last_arch = arch
        _dlog_tal_dumped = false
    end

    -- INDEPENDENT path: SynergyDetector resolves buff_templates itself (no
    -- dependency on StatCalculator). Lazily (re)inject BuffTemplates because the
    -- top-level require at load time may have failed before the engine loaded
    -- buff_templates.
    if not SynergyDetector or not SynergyDetector.analyze then
        if dlog then dlog.write("[SYN] SynergyDetector missing") end
        return {}
    end
    if SynergyDetector.set_buff_templates then
        local bt = BuffTemplates
        if not bt then
            local ok, r = pcall(require, "scripts/settings/buff/buff_templates")
            if ok and type(r) == "table" then bt = r; BuffTemplates = r end
        end
        if not bt then
            local g = rawget(_G, "BuffTemplates")
            if type(g) == "table" then bt = g; BuffTemplates = g end
        end
        if bt then SynergyDetector.set_buff_templates(bt) end
        if dlog then dlog.write("[SYN] BuffTemplates loaded=" .. tostring(bt ~= nil)) end
    end

    local ok_s, syn = pcall(SynergyDetector.analyze, talent_ids, arch, {})
    -- Only log the analyze result once per talent set to avoid per-frame
    -- notification spam (analyze runs every frame while the tree is open).
    local syn_key = tostring(arch) .. "\0" .. tostring(talent_ids and #talent_ids or 0)
    if STTM._syn_analyze_logged ~= syn_key then
        STTM._syn_analyze_logged = syn_key
        DebugFileLog.write("[STTM-SYN] analyze ok=" .. tostring(ok_s) .. " syn=" .. tostring(syn and #syn or "nil"))
    end
    if not ok_s or not syn then
        if dlog then dlog.write("[SYN] SynergyDetector.analyze FAILED: " .. tostring(syn)) end
        return {}
    end

    if dlog then
        local syn_key2 = tostring(arch) .. "\0" .. tostring(#talent_ids) .. "\0" .. tostring(#(syn or {}))
        if STTM._syn_dlog_key ~= syn_key2 then
            STTM._syn_dlog_key = syn_key2
            dlog.write("[SYN] arch=" .. tostring(arch) .. " talents=" .. tostring(#talent_ids) .. " -> synergies=" .. tostring(#syn))
        end
        if not _dlog_tal_dumped then
            _dlog_tal_dumped = true
            for i, s in ipairs(syn) do
                dlog.write("[SYN]   " .. tostring(i) .. ") " .. tostring(s.title or s.description or "?") .. " | srcs=" .. tostring(#(s.source_names or {})))
                if s.source_names then
                    for _, src in ipairs(s.source_names) do
                        dlog.write("[SYN]      src=" .. tostring(src.name) .. " icon=" .. tostring(src.icon or "NIL") .. " fmt=" .. tostring(src.fmt or ""))
                    end
                end
            end
        end
    end
    if mod and not STTM._syn_list_dumped then
        STTM._syn_list_dumped = true
        local names = {}
        for i, s in ipairs(syn) do names[#names + 1] = tostring(s.title or s.description or "?") end
        DebugFileLog.write("[STTM-SYN] " .. #syn .. " synergies: " .. table.concat(names, " | "))
    end
    return syn
end

-- STTM bootstrap. DMF keeps ONE hook_require callback per (path, mod), so this
-- file path is registered exactly once. Another mod (ShareTalents) can pre-load
-- talent_builder_view during the mod-load phase; DMF then fires this callback
-- retroactively for the already-required instance, which is fine. Re-running
-- the routine is safe (guard below) and hooks are replaced, never duplicated,
-- so a deferred retry from TalentTreeHooks._enter() may call it again freely.
local _sttm_booted = false
local _sttm_tbv = nil
local function _sttm_ensure_initialized(TBV)
    if _sttm_booted then return true end
    if type(TBV) == "table" then _sttm_tbv = TBV end
    TBV = TBV or _sttm_tbv
    if type(TBV) ~= "table" then return false end
    local ok, err = pcall(function()
        TalentTreeHooks.initialize(STTM)
        TalentTreeHooks.hook_talent_builder_view(TBV)
        TalentTreeOverlay.initialize(STTM)
        SearchFilterUI.initialize(STTM)
        TreeResizer.initialize(STTM)
        TreeResizer.attach_talent_builder(TBV)

        local function safe_init(module, method, ...)
            if module and module[method] then
                local lok, lerr = pcall(module[method], module, ...)
                if not lok then
                    mod:warning("[STTM] init error in " .. tostring(method) .. ": " .. tostring(lerr))
                end
            end
        end

        safe_init(TalentParser, "initialize")
        safe_init(BlitzSwapper, "initialize")
        safe_init(StatCalculator, "initialize")
        safe_init(TalentSimulator, "initialize", STTM)
        safe_init(BuildHistory, "initialize")
        safe_init(SynergyDetector, "initialize")
        safe_init(PatchTracker, "initialize")
        safe_init(BuildComparison, "initialize", STTM)
        if Keybinds and Keybinds.initialize then
            local k_ok, k_err = pcall(Keybinds.initialize, STTM)
            if not k_ok then
                mod:warning("[STTM] init error in Keybinds.initialize: " .. tostring(k_err))
            end
        end
        safe_init(BetterLoadoutsSync, "initialize")
        safe_init(ConflictDetector, "initialize")
        safe_init(MemoryProfiler, "initialize")
    end)
    if ok then
        _sttm_booted = true
    else
        mod:warning("[STTM] bootstrap deferred (will retry on tree open): " .. tostring(err))
    end
    return ok
end
STTM._ensure_initialized = _sttm_ensure_initialized

mod:hook_require("scripts/ui/views/talent_builder_view/talent_builder_view", _sttm_ensure_initialized)

-- Block inventory hotkeys when typing in search
local function _is_search_focused()
    local view = TalentTreeHooks.get_view and TalentTreeHooks.get_view()
    local sw = view and view._sttm_search_widget
    return sw and sw.content and sw.content.is_writing
end
local function _restrict_cb(func, ...)
    if not _is_search_focused() then
        func(...)
    end
end
mod:hook("InventoryBackgroundView", "cb_on_clear_all_talents_pressed", _restrict_cb)
mod:hook("TalentBuilderView", "cb_on_talent_summary_pressed", _restrict_cb)
mod:hook("ViewElementMenuPanel", "_select_next_tab", _restrict_cb)

-- Force a fresh authoritative read when the user applies a different build from
-- the loadout/preset list. The talent-builder view's selection tables are not
-- refreshed on such a switch, so we must re-sync from the saved profile.
mod:hook("ViewElementProfilePresets", "on_profile_preset_index_change", function(func, self, ...)
    local r = { func(self, ...) }
    if TalentTreeHooks and TalentTreeHooks.force_resync then
        pcall(TalentTreeHooks.force_resync)
    end
    return unpack(r)
end)

-- Search-style highlight: tint widget styles before draw
local UIWidget_mod = require("scripts/managers/ui/ui_widget")
local STTM_HIGHLIGHT = {255, 200, 150, 0}
local function _is_color_array(v)
    if type(v) ~= "table" or #v ~= 4 then return false end
    for i = 1, 4 do
        if type(v[i]) ~= "number" then return false end
    end
    -- Color arrays in UI styles typically have all channels in 0..255
    return v[1] >= 0 and v[1] <= 255 and v[2] >= 0 and v[2] <= 255 and v[3] >= 0 and v[3] <= 255 and v[4] >= 0 and v[4] <= 255
end
local function _tint_color_recursive(style, cache, seen, depth)
    if type(style) ~= "table" then return end
    seen = seen or {}
    depth = (depth or 0) + 1
    if depth > 10 or seen[style] then return end
    seen[style] = true
    for k, v in pairs(style) do
        if _is_color_array(v) then
            table.insert(cache, { t = v, c = { v[1], v[2], v[3], v[4] } })
            v[1] = STTM_HIGHLIGHT[1]
            v[2] = STTM_HIGHLIGHT[2]
            v[3] = STTM_HIGHLIGHT[3]
        elseif type(v) == "table" then
            _tint_color_recursive(v, cache, seen, depth)
        end
    end
end
if UIWidget_mod then
    mod:hook(UIWidget_mod, "draw", function(func, widget, ui_renderer, ...)
        local cache = nil
        if widget._sttm_highlight and widget.style then
            cache = {}
            _tint_color_recursive(widget.style, cache)
        end
        local result = func(widget, ui_renderer, ...)
        if cache then
            for _, entry in ipairs(cache) do
                entry.t[1] = entry.c[1]
                entry.t[2] = entry.c[2]
                entry.t[3] = entry.c[3]
                entry.t[4] = entry.c[4]
            end
        end
        return result
    end)
end

mod.update = function(dt)
    if not STTM._upd_diag then
        STTM._upd_diag = true
        DebugFileLog.write("[STTM-UPD] mod.update called")
    end
    if TalentParser.retry then
        TalentParser.retry(dt)
    end
    if PatchTracker.update then
        PatchTracker.update(dt)
    end
    if TreeResizer.update then
        TreeResizer.update(dt)
    end
    -- Pull selected talents from the tree view as soon as it is open, so
    -- synergies show on first frame without hovering. Throttled to ~6Hz.
    local ok, ids = pcall(STTM.get_talent_ids)
    if not (ok and ids and #ids > 0) then
        local v = TalentTreeHooks.get_view and TalentTreeHooks.get_view()
        if v and TalentTreeHooks._sync then
            pcall(TalentTreeHooks._sync, v)
        end
    end
    -- Force the overlay widget to redraw every frame so synergies appear
    -- immediately on tree entry, not only when the mouse hovers the view.
    local v = TalentTreeHooks.get_view and TalentTreeHooks.get_view()
    if v and TalentTreeHooks.refresh_overlay then
        pcall(TalentTreeHooks.refresh_overlay)
    end
end

rawset(_G, "STTM", STTM)
return STTM
