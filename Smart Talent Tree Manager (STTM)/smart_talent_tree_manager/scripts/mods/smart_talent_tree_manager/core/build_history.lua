--[[
    BuildHistory — Undo/redo and build history for STTM

    PURPOSE:
    Stores previous versions of the build in memory.
    Allows undoing (undo) and redoing (redo) talent changes.

    USAGE:
    local BuildHistory = require("scripts/mods/smart_talent_tree_manager/core/build_history")

    -- Save the current build
    BuildHistory.push(current_build)

    -- Undo the last change
    local previous_build = BuildHistory.undo()

    -- Show the last 5 builds
    local recent = BuildHistory.get_recent(5)

    LIMITATIONS:
    - Stores at most 10 builds (MAX_HISTORY_SIZE)
    - Data is not persistent — it is lost when the game restarts
]]

local BuildHistory = {}
local mod = get_mod("smart_talent_tree_manager")

local function _clone(build)
    if not build then return nil end
    return {
        archetype = build.archetype,
        talent_ids = table.clone(build.talent_ids or {}),
        blitz = build.blitz,
        aura = build.aura,
        timestamp = build.timestamp,
    }
end

local MAX_HISTORY_SIZE = 10
local history = {}
local history_index = 0

function BuildHistory.initialize()
    mod:info("[STTM] BuildHistory: Initialized (max: " .. MAX_HISTORY_SIZE .. ")")
end

function BuildHistory.push(build)
    if not build then return false end

    if history_index < #history then
        while #history > history_index do
            table.remove(history)
        end
    end

    table.insert(history, {
        archetype = build.archetype,
        talent_ids = table.clone(build.talent_ids or {}),
        blitz = build.blitz,
        aura = build.aura,
        timestamp = os.time(),
    })

    if #history > MAX_HISTORY_SIZE then
        table.remove(history, 1)
    end

    history_index = #history
    return true
end

function BuildHistory.undo()
    if history_index <= 1 then
        mod:echo("[STTM] Nothing to undo")
        return nil
    end

    history_index = history_index - 1
    return _clone(history[history_index])
end

function BuildHistory.redo()
    if history_index >= #history then
        mod:echo("[STTM] Nothing to redo")
        return nil
    end

    history_index = history_index + 1
    return _clone(history[history_index])
end

function BuildHistory.get_current()
    if history_index > 0 and history_index <= #history then
        return _clone(history[history_index])
    end
    return nil
end

function BuildHistory.get_recent(count)
    count = count or 5
    local result = {}
    local start = math.max(1, #history - count + 1)
    for i = start, #history do
        table.insert(result, {
            index = i,
            build = _clone(history[i]),
            is_current = (i == history_index),
        })
    end
    return result
end

function BuildHistory.get_index()
    return history_index
end

function BuildHistory.get_size()
    return #history
end

function BuildHistory.clear()
    history = {}
    history_index = 0
    mod:info("[STTM] BuildHistory: Cleared")
end

return BuildHistory