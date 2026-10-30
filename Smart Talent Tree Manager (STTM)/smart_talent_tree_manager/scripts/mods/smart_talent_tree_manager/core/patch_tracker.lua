--[[
    PatchTracker — Talent patch change tracker for STTM

    PURPOSE:
    Tracks talent tree changes between Darktide patches. On load it records a
    snapshot of every archetype's talent tree; on the next launch (after a game
    update) it compares the live trees against that snapshot and reports what
    was added, removed or changed, so the player knows when a saved build needs
    revisiting.

    USAGE (wired from the mod, not called per frame):
        PatchTracker.initialize()       -- load the previous snapshot
        PatchTracker.update(dt)         -- once per session, after the parser
                                           has finished, builds baseline / diff
        PatchTracker.get_archetype_summary(archetype)  -- cached, per-frame safe
        PatchTracker.force_snapshot()   -- mark current trees as the new baseline

    STORAGE:
        The snapshot lives in the mod save data under `sttm_patch_snapshot`.
        Snapshots are kept per archetype and only for trees that parsed to a
        non-empty node set, so a temporarily unparsed class never produces a
        false "everything was added" diff.
]]

local PatchTracker = {}
local mod = get_mod("smart_talent_tree_manager")

local SNAPSHOT_KEY = "sttm_patch_snapshot"

local ARCHETYPES = { "veteran", "zealot", "psyker", "ogryn", "adamant", "broker", "cryptic" }

local previous_snapshot = nil         -- last persisted snapshot (baseline)
local last_changes = nil              -- full diff result (all archetypes)
local summary_by_arch = {}            -- [archetype] = cached per-class summary
local changes_detected = false
local notification_shown = false
local verified_this_session = false   -- one-shot guard for the initial check

-- ── Snapshot building ────────────────────────────────────────────────────────

-- Copy only the STABLE fields the diff actually compares. Display names are
-- kept for the report, but never compared (they are localized, so a client
-- language switch would otherwise look like a talent change).
local function node_snapshot(node)
    local stats = {}
    if type(node.stats) == "table" then
        for k, v in pairs(node.stats) do
            if type(v) == "table" then
                stats[k] = { value = v.value, is_percentage = v.is_percentage }
            end
        end
    end
    return {
        name = node.name,
        tier = node.tier,
        cost = node.costs,
        stats = stats,
        prerequisites = node.prerequisites,
    }
end

function PatchTracker.create_snapshot(archetype)
    local sttm = rawget(_G, "STTM")
    local tp = sttm and sttm.talent_parser
    if not tp or not tp.get_talent_tree then return nil end
    local tree = tp.get_talent_tree(archetype)
    if not tree or type(tree.nodes) ~= "table" then return nil end

    local snapshot = { archetype = archetype, timestamp = os.time(), nodes = {} }
    local count = 0
    for node_id, node in pairs(tree.nodes) do
        snapshot.nodes[node_id] = node_snapshot(node)
        count = count + 1
    end
    if count == 0 then return nil end
    return snapshot
end

function PatchTracker.create_full_snapshot()
    local full = { timestamp = os.time(), archetypes = {} }
    for _, archetype in ipairs(ARCHETYPES) do
        local snap = PatchTracker.create_snapshot(archetype)
        if snap then full.archetypes[archetype] = snap end
    end
    return full
end

-- Healthy = every archetype has at least one parsed node. Until that holds we
-- neither save a baseline nor diff, which avoids half-parsed false positives.
local function all_archetypes_healthy(snapshot)
    if not snapshot then return false end
    for _, archetype in ipairs(ARCHETYPES) do
        local snap = snapshot.archetypes[archetype]
        if not (snap and next(snap.nodes)) then return false end
    end
    return true
end

-- ── Persistence ──────────────────────────────────────────────────────────────

function PatchTracker.initialize()
    mod:info("[STTM] PatchTracker: Initializing...")
    PatchTracker._load_snapshot()
end

function PatchTracker._load_snapshot()
    local save_data = mod:get(SNAPSHOT_KEY)
    if save_data and save_data.snapshot and save_data.snapshot.archetypes then
        previous_snapshot = save_data.snapshot
        mod:info("[STTM] PatchTracker: Loaded previous snapshot from " .. os.date("%Y-%m-%d %H:%M", previous_snapshot.timestamp or 0))
    else
        previous_snapshot = nil
        mod:info("[STTM] PatchTracker: No previous snapshot found")
    end
end

function PatchTracker.save_snapshot()
    local current = PatchTracker.create_full_snapshot()
    if not current or not next(current.archetypes) then return false end

    -- Merge over the stored baseline: keep snapshots for archetypes that could
    -- not be read this session instead of dropping them.
    local save_data = mod:get(SNAPSHOT_KEY) or {}
    local stored = save_data.snapshot or { archetypes = {} }
    stored.archetypes = stored.archetypes or {}
    for archetype, snap in pairs(current.archetypes) do
        stored.archetypes[archetype] = snap
    end
    stored.timestamp = current.timestamp
    save_data.snapshot = stored
    mod:set(SNAPSHOT_KEY, save_data)

    previous_snapshot = stored
    mod:info("[STTM] PatchTracker: Snapshot saved")
    return true
end

-- ── Diffing ──────────────────────────────────────────────────────────────────

function PatchTracker.check_for_changes(current)
    if not previous_snapshot or not previous_snapshot.archetypes then
        return { has_changes = false, reason = "no_previous_snapshot" }
    end

    current = current or PatchTracker.create_full_snapshot()
    if not current or not next(current.archetypes) then
        return { has_changes = false, reason = "failed_to_create_snapshot" }
    end

    local changes = PatchTracker._compare_snapshots(previous_snapshot, current)
    changes_detected = changes.has_changes
    last_changes = changes
    PatchTracker._build_summaries(changes)

    if changes.has_changes then
        mod:info("[STTM] PatchTracker: Changes detected (" .. tostring(#changes.added) .. " added, " .. tostring(#changes.removed) .. " removed, " .. tostring(#changes.changed) .. " changed)")
    else
        mod:info("[STTM] PatchTracker: No changes detected")
    end
    return changes
end

function PatchTracker._compare_snapshots(old, new)
    local result = { has_changes = false, added = {}, removed = {}, changed = {} }

    local old_arch = old.archetypes or {}
    local new_arch = new.archetypes or {}

    -- Only diff archetypes present on BOTH sides: a class that failed to parse
    -- this session is skipped rather than reported as removed.
    for archetype, old_data in pairs(old_arch) do
        local new_data = new_arch[archetype]
        if new_data then
            local arch_changes = PatchTracker._compare_archetype(archetype, old_data, new_data)
            if arch_changes.has_changes then
                result.has_changes = true
                for _, item in ipairs(arch_changes.added) do
                    result.added[#result.added + 1] = item
                end
                for _, item in ipairs(arch_changes.removed) do
                    result.removed[#result.removed + 1] = item
                end
                for _, item in ipairs(arch_changes.changed) do
                    result.changed[#result.changed + 1] = item
                end
            end
        end
    end

    return result
end

function PatchTracker._compare_archetype(archetype, old, new)
    local result = { has_changes = false, added = {}, removed = {}, changed = {} }

    for node_id, old_node in pairs(old.nodes or {}) do
        local new_node = new.nodes[node_id]
        if not new_node then
            result.has_changes = true
            result.removed[#result.removed + 1] = {
                archetype = archetype,
                node_id = node_id,
                name = old_node.name,
            }
        elseif PatchTracker._node_changed(old_node, new_node) then
            result.has_changes = true
            result.changed[#result.changed + 1] = {
                archetype = archetype,
                node_id = node_id,
                name = new_node.name,
                changes = PatchTracker._get_node_changes(old_node, new_node),
            }
        end
    end

    for node_id, new_node in pairs(new.nodes or {}) do
        if not old.nodes[node_id] then
            result.has_changes = true
            result.added[#result.added + 1] = {
                archetype = archetype,
                node_id = node_id,
                name = new_node.name,
            }
        end
    end

    return result
end

-- Compare only stable, non-localized fields: tier, cost and stat values.
function PatchTracker._node_changed(old, new)
    if old.tier ~= new.tier then return true end
    if old.cost ~= new.cost then return true end

    if type(old.stats) ~= type(new.stats) then return true end
    if type(old.stats) == "table" then
        for k, v in pairs(old.stats) do
            if type(v) == "table" and v.value ~= nil then
                local nv = new.stats[k]
                if not nv or nv.value ~= v.value then
                    return true
                end
            end
        end
    end

    return false
end

function PatchTracker._get_node_changes(old, new)
    local changes = {}
    if old.tier ~= new.tier then
        changes[#changes + 1] = "tier: " .. tostring(old.tier) .. " -> " .. tostring(new.tier)
    end
    if old.cost ~= new.cost then
        changes[#changes + 1] = "cost: " .. tostring(old.cost) .. " -> " .. tostring(new.cost)
    end
    return changes
end

-- Precompute a cached, per-archetype summary so the overlay can read it every
-- frame without allocating.
function PatchTracker._build_summaries(changes)
    summary_by_arch = {}
    local function bucket(archetype)
        local s = summary_by_arch[archetype]
        if not s then
            s = {
                has_changes = false,
                added = {}, removed = {}, changed = {},
                counts = { added = 0, removed = 0, changed = 0 },
            }
            summary_by_arch[archetype] = s
        end
        return s
    end

    for _, item in ipairs(changes.added or {}) do
        local s = bucket(item.archetype); s.added[#s.added + 1] = item; s.has_changes = true
    end
    for _, item in ipairs(changes.removed or {}) do
        local s = bucket(item.archetype); s.removed[#s.removed + 1] = item; s.has_changes = true
    end
    for _, item in ipairs(changes.changed or {}) do
        local s = bucket(item.archetype); s.changed[#s.changed + 1] = item; s.has_changes = true
    end

    for _, s in pairs(summary_by_arch) do
        s.counts.added = #s.added
        s.counts.removed = #s.removed
        s.counts.changed = #s.changed
    end
end

-- ── Public queries (per-frame safe) ──────────────────────────────────────────

function PatchTracker.get_archetype_summary(archetype)
    if not archetype then return nil end
    return summary_by_arch[archetype]
end

function PatchTracker.has_changes_for(archetype)
    local s = archetype and summary_by_arch[archetype]
    return (s and s.has_changes) or false
end

function PatchTracker.has_changes()
    return changes_detected
end

function PatchTracker.get_previous_snapshot_time()
    return previous_snapshot and previous_snapshot.timestamp or nil
end

-- ── Session check ────────────────────────────────────────────────────────────

-- Called from mod.update. Cheap until the parser reports ready: then, exactly
-- once per session, it either stores a first-run baseline (silent) or diffs
-- against the stored one.
function PatchTracker.update(_dt)
    if verified_this_session then return end

    local sttm = rawget(_G, "STTM")
    local tp = sttm and sttm.talent_parser
    if not (tp and tp.is_data_loaded and tp.is_data_loaded()) then return end

    local current = PatchTracker.create_full_snapshot()
    if not all_archetypes_healthy(current) then
        -- Flagged ready but trees still filling in; retry on a later frame.
        return
    end

    verified_this_session = true

    if previous_snapshot and next(previous_snapshot.archetypes or {}) then
        PatchTracker.check_for_changes(current)
    else
        -- First run: record the baseline with no notification.
        PatchTracker.save_snapshot()
        changes_detected = false
        last_changes = nil
        summary_by_arch = {}
    end
end

function PatchTracker.force_snapshot()
    PatchTracker.save_snapshot()
    changes_detected = false
    last_changes = nil
    summary_by_arch = {}
    notification_shown = true
    mod:info("[STTM] PatchTracker: Snapshot reset")
end

-- ── Diagnostics (unused by the panel, kept for manual debugging) ──────────────

function PatchTracker.auto_check()
    if changes_detected and not notification_shown then
        PatchTracker._show_notification()
        notification_shown = true
    end
end

function PatchTracker._show_notification()
    if not changes_detected or not last_changes then return end
    mod:echo(string.format(
        "[STTM] Patch changes: +%d -%d ~%d talents",
        #(last_changes.added or {}), #(last_changes.removed or {}), #(last_changes.changed or {})
    ))
end

function PatchTracker.print_report()
    local changes = PatchTracker.check_for_changes()

    if not changes.has_changes then
        if changes.reason == "no_previous_snapshot" then
            mod:echo("[STTM] PatchTracker: No previous snapshot - this is first run")
        else
            mod:echo("[STTM] PatchTracker: No changes detected since last snapshot")
        end
        return
    end

    mod:echo("[STTM] === Patch Changes Detected ===")

    if #changes.added > 0 then
        mod:echo("  Added (" .. #changes.added .. "):")
        for _, node in ipairs(changes.added) do
            mod:echo("    + [" .. node.archetype .. "] " .. (node.name or node.node_id))
        end
    end
    if #changes.removed > 0 then
        mod:echo("  Removed (" .. #changes.removed .. "):")
        for _, node in ipairs(changes.removed) do
            mod:echo("    - [" .. node.archetype .. "] " .. (node.name or node.node_id))
        end
    end
    if #changes.changed > 0 then
        mod:echo("  Changed (" .. #changes.changed .. "):")
        for _, node in ipairs(changes.changed) do
            local detail = (node.changes and #node.changes > 0) and table.concat(node.changes, ", ") or ""
            mod:echo("    ~ [" .. node.archetype .. "] " .. (node.name or node.node_id) .. (detail ~= "" and (": " .. detail) or ""))
        end
    end
end

return PatchTracker
