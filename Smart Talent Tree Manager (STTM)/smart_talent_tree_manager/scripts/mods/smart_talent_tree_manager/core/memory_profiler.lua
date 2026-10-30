--[[
    MemoryProfiler — Memory profiling for STTM

    PURPOSE:
    Monitors the mod's memory usage.

    USAGE:
    local MemoryProfiler = require("scripts/mods/smart_talent_tree_manager/core/memory_profiler")

    -- Start profiling
    MemoryProfiler.start()

    -- Stop and get the report
    local report = MemoryProfiler.stop()

    -- Get current statistics
    local stats = MemoryProfiler.get_stats()
]]

local MemoryProfiler = {}
local mod = get_mod("smart_talent_tree_manager")

local profiler_state = {
    active = false,
    start_time = nil,
    snapshots = {},
    current_snapshot = nil,
}

function MemoryProfiler.initialize()
    mod:info("[STTM] MemoryProfiler: Initialized")
end

function MemoryProfiler.start()
    profiler_state.active = true
    profiler_state.start_time = os.clock()

    profiler_state.snapshots = {}
    MemoryProfiler._take_snapshot("start")

    mod:info("[STTM] MemoryProfiler: Started")
end

function MemoryProfiler.stop()
    profiler_state.active = false
    MemoryProfiler._take_snapshot("stop")

    local report = MemoryProfiler._generate_report()
    mod:info("[STTM] MemoryProfiler: Stopped")

    return report
end

function MemoryProfiler._take_snapshot(label)
    if not profiler_state.active then return end

    local snapshot = {
        label = label,
        timestamp = os.clock(),
        gc_count = collectgarbage("count"),
        memory_used = collectgarbage("count") * 1024,
    }

    table.insert(profiler_state.snapshots, snapshot)
    profiler_state.current_snapshot = snapshot
end

function MemoryProfiler._generate_report()
    if #profiler_state.snapshots < 2 then
        return { error = "Not enough snapshots" }
    end

    local first = profiler_state.snapshots[1]
    local last = profiler_state.snapshots[#profiler_state.snapshots]

    local report = {
        duration = last.timestamp - first.timestamp,
        start_memory = first.gc_count,
        end_memory = last.gc_count,
        memory_delta = last.gc_count - first.gc_count,
        snapshot_count = #profiler_state.snapshots,
        peak_memory = 0,
    }

    for _, snap in ipairs(profiler_state.snapshots) do
        if snap.gc_count > report.peak_memory then
            report.peak_memory = snap.gc_count
        end
    end

    return report
end

function MemoryProfiler.get_stats()
    local stats = {
        active = profiler_state.active,
        gc_count = collectgarbage("count"),
        memory_used = collectgarbage("count") * 1024,
    }

    if profiler_state.current_snapshot then
        stats.last_snapshot_time = profiler_state.current_snapshot.timestamp
        stats.last_snapshot_label = profiler_state.current_snapshot.label
    end

    return stats
end

function MemoryProfiler.force_gc()
    collectgarbage("collect")
    mod:info("[STTM] MemoryProfiler: Forced GC")
end

function MemoryProfiler.get_memory_report()
    local stats = MemoryProfiler.get_stats()
    return string.format(
        "[STTM] Memory: %.2f KB GC | Active: %s",
        stats.gc_count,
        tostring(stats.active)
    )
end

return MemoryProfiler