--[[
    ConflictDetector — Detecting mod conflicts

    PURPOSE:
    Detects potential conflicts with other mods.

    USAGE:
    local ConflictDetector = require("scripts/mods/smart_talent_tree_manager/integration/conflict_detector")

    -- Check all mods
    local conflicts = ConflictDetector.check_all()

    -- Check a specific mod
    local conflict = ConflictDetector.check_mod("talent_search")
]]

local ConflictDetector = {}
local mod = get_mod("smart_talent_tree_manager")

local KNOWN_CONFLICTS = {
    {
        mod_name = "talent_search",
        risk = "low",
        description = "TalentSearch modifies talent search",
    },
    {
        mod_name = "keystone_blitz_bars",
        risk = "low",
        description = "keystone_blitz_bars triggers recreate_hud",
    },
    {
        mod_name = "enhanced_descriptions",
        risk = "low",
        description = "EnhancedDescriptions modifies localization",
    },
    {
        mod_name = "numeric_ui",
        risk = "medium",
        description = "NumericUI may duplicate stats",
    },
    {
        mod_name = "auto_blitz",
        risk = "low",
        description = "AutoBlitz may conflict with BlitzSwapper",
    },
}

-- Mods known to touch the SAME surfaces as STTM but verified to cooperate:
-- they hook DISJOINT TalentBuilderView methods (refund/swap click handlers and
-- _can_remove_point_in_node) while STTM only OBSERVES the build (reads
-- _node_widget_tiers every frame and re-syncs) and never consumes right-clicks.
-- These are logged as "verified compatible", never as conflicts.
local VERIFIED_COMPATIBLE = {
    {
        mod_name = "TalentRefundBelow",
        description = "Disjoint hooks: TalentRefundBelow only hooks TalentBuilderView._on_node_widget_left_pressed/_right_pressed and _can_remove_point_in_node; STTM observes the shared _node_widget_tiers and re-syncs after every refund/swap. Both hook chains call through. Verified compatible.",
    },
}

local detected_conflicts = {}
local verified_compatible_detected = {}

function ConflictDetector.initialize()
    mod:info("[STTM] ConflictDetector: Initializing...")
    ConflictDetector.check_all()
    ConflictDetector.check_compatibility()
end

function ConflictDetector.check_compatibility()
    verified_compatible_detected = {}

    for _, compat_info in ipairs(VERIFIED_COMPATIBLE) do
        if ConflictDetector._check_mod(compat_info.mod_name) then
            table.insert(verified_compatible_detected, {
                mod_name = compat_info.mod_name,
                description = compat_info.description,
            })
            mod:info("[STTM] Compatibility: " .. compat_info.mod_name .. " present - " .. tostring(compat_info.description))
        end
    end

    return verified_compatible_detected
end

function ConflictDetector.get_verified_compatible()
    return verified_compatible_detected
end

function ConflictDetector.check_all()
    detected_conflicts = {}

    for _, conflict_info in ipairs(KNOWN_CONFLICTS) do
        local detected = ConflictDetector._check_mod(conflict_info.mod_name)
        if detected then
            table.insert(detected_conflicts, {
                mod_name = conflict_info.mod_name,
                risk = conflict_info.risk,
                description = conflict_info.description,
            })
        end
    end

    if #detected_conflicts > 0 then
        mod:info("[STTM] ConflictDetector: Detected " .. #detected_conflicts .. " potential conflicts")
    else
        mod:info("[STTM] ConflictDetector: No conflicts detected")
    end

    return detected_conflicts
end

function ConflictDetector.check_mod(mod_name)
    for _, conflict_info in ipairs(KNOWN_CONFLICTS) do
        if conflict_info.mod_name == mod_name then
            local detected = ConflictDetector._check_mod(mod_name)
            return {
                mod_name = mod_name,
                detected = detected,
                risk = conflict_info.risk,
                description = conflict_info.description,
            }
        end
    end

    return {
        mod_name = mod_name,
        detected = false,
        risk = "unknown",
        description = "Unknown mod",
    }
end

function ConflictDetector._check_mod(mod_name)
    local ok, result = pcall(function()
        return get_mod(mod_name)
    end)
    return ok and result ~= nil
end

function ConflictDetector.get_detected_conflicts()
    return detected_conflicts
end

function ConflictDetector.has_high_risk_conflicts()
    for _, conflict in ipairs(detected_conflicts) do
        if conflict.risk == "high" or conflict.risk == "critical" then
            return true
        end
    end
    return false
end

function ConflictDetector.get_status()
    return {
        total_detected = #detected_conflicts,
        has_high_risk = ConflictDetector.has_high_risk_conflicts(),
        conflicts = detected_conflicts,
    }
end

return ConflictDetector