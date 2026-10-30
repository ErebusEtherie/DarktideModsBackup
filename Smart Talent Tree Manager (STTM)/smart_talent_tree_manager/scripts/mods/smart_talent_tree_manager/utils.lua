--[[
    Utils — Shared utility functions for STTM
]]

--[[
    Utils — Shared utility functions for STTM

    PURPOSE:
    Shared utilities used by several modules.
    Avoids code duplication between modules.

    USAGE:
    local Utils = require("scripts/mods/smart_talent_tree_manager/utils")
    local cloned = Utils.clone_build(build)
]]

local Utils = {}

--[[
    clone_build(build)

    Deeply clones a build table.
    Returns a new table with the same fields.

    Parameters:
      build — build table { archetype, talent_ids, blitz, aura, timestamp }

    Returns:
      A clone of the build, or nil if build == nil
]]
function Utils.clone_build(build)
    if not build then return nil end
    return {
        archetype = build.archetype,
        talent_ids = table.clone(build.talent_ids or {}),
        blitz = build.blitz,
        aura = build.aura,
        timestamp = build.timestamp,
    }
end

return Utils