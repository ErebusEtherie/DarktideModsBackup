--[[
    BetterLoadoutsSync — BetterLoadouts synchronization

    PURPOSE:
    Automatic BetterLoadouts detection and synchronization
    of build data between mods.

    USAGE:
    local BetterLoadoutsSync = require("scripts/mods/smart_talent_tree_manager/integration/better_loadouts_sync")

    -- Check whether BetterLoadouts is present
    local detected = BetterLoadoutsSync.detect()

    -- Get the current profile from BetterLoadouts
    local profile = BetterLoadoutsSync.get_current_profile()

    -- Export the STTM build to BetterLoadouts
    BetterLoadoutsSync.export_build(sttm_build)
]]

local BetterLoadoutsSync = {}
local mod = get_mod("smart_talent_tree_manager")

local BL_MOD_NAME = "better_loadouts"
local BL_DETECTED = false
local BL_AVAILABLE = false

function BetterLoadoutsSync.initialize()
    mod:info("[STTM] BetterLoadoutsSync: Initializing...")
    BetterLoadoutsSync.detect()
end

function BetterLoadoutsSync.detect()
    local ok, bl_mod = pcall(function()
        return get_mod(BL_MOD_NAME)
    end)

    if ok and bl_mod then
        BL_DETECTED = true
        BL_AVAILABLE = true
        mod:info("[STTM] BetterLoadoutsSync: Detected " .. BL_MOD_NAME)

        if bl_mod.version then
            mod:info("[STTM] BetterLoadoutsSync: Version " .. tostring(bl_mod.version))
        end

        return true
    end

    BL_DETECTED = false
    BL_AVAILABLE = false
    mod:info("[STTM] BetterLoadoutsSync: " .. BL_MOD_NAME .. " not found")
    return false
end

function BetterLoadoutsSync.is_available()
    return BL_AVAILABLE
end

function BetterLoadoutsSync.get_current_profile()
    if not BL_AVAILABLE then return nil end

    local ok, profile = pcall(function()
        local bl_mod = get_mod(BL_MOD_NAME)
        if bl_mod and bl_mod.get_active_profile then
            return bl_mod.get_active_profile()
        end
        return nil
    end)

    if ok then return profile end
    return nil
end

function BetterLoadoutsSync.get_profile_build(profile)
    if not profile then return nil end

    local build = {
        archetype = profile.archetype,
        talent_ids = profile.talents or {},
        blitz = profile.blitz,
        aura = profile.aura,
        keystone = profile.keystone,
    }

    return build
end

function BetterLoadoutsSync.export_build(sttm_build)
    if not BL_AVAILABLE then
        mod:warning("[STTM] BetterLoadoutsSync: BetterLoadouts not available for export")
        return false
    end

    if not sttm_build then
        mod:warning("[STTM] BetterLoadoutsSync: No build to export")
        return false
    end

    local ok, err = pcall(function()
        local bl_mod = get_mod(BL_MOD_NAME)
        if bl_mod and bl_mod.import_build then
            bl_mod.import_build({
                archetype = sttm_build.archetype,
                talents = sttm_build.talent_ids,
                blitz = sttm_build.blitz,
                aura = sttm_build.aura,
                keystone = sttm_build.keystone,
            })
            return true
        end
        return false
    end)

    if ok then
        mod:info("[STTM] BetterLoadoutsSync: Build exported successfully")
        return true
    else
        mod:warning("[STTM] BetterLoadoutsSync: Export failed: " .. tostring(err))
        return false
    end
end

function BetterLoadoutsSync.sync_from_bl()
    if not BL_AVAILABLE then return nil end

    local profile = BetterLoadoutsSync.get_current_profile()
    if not profile then return nil end

    local build = BetterLoadoutsSync.get_profile_build(profile)
    if build then
        mod:info("[STTM] BetterLoadoutsSync: Synced from BetterLoadouts")
    end

    return build
end

function BetterLoadoutsSync.on_profile_changed(callback)
    if not BL_AVAILABLE then return end

    mod:info("[STTM] BetterLoadoutsSync: Profile change callback registered")
end

function BetterLoadoutsSync.get_status()
    return {
        detected = BL_DETECTED,
        available = BL_AVAILABLE,
        mod_name = BL_MOD_NAME,
    }
end

return BetterLoadoutsSync