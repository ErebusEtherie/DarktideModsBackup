-- File: scripts/mods/SimpleBuffFilter/core/package_manager.lua
local mod = get_mod("SimpleBuffFilter")
if not mod then return end

--[[
SBF-owned dropdown icon package management.

Talent dropdown artwork can be rendered outside both the vanilla TalentBuilderView
and the in-game HUD, so SBF needs its own package references while the DMF options
view is alive. Unlike 1.6.0, these references are not retained for the game session:
they are acquired when dmf_options_view opens and released when that transient view
exits/deletes/destroys.
]]

local UiSettings = require("scripts/settings/ui/ui_settings")

local BASE_TALENT_PACKAGE = "packages/ui/views/talent_builder_view/talent_builder_view"
local PLAYER_BUFFS_PACKAGE = "packages/ui/hud/player_buffs/player_buffs"

mod.packages = mod.packages or {}
mod.sbf_loaded_talent_packages = mod.sbf_loaded_talent_packages or {}

local function _load_package(package_name)
    if type(package_name) ~= "string" or package_name == "" then
        return
    end

    if mod.sbf_loaded_talent_packages[package_name] then
        if mod:package_status(package_name) == "loaded" then
            return
        end

        -- A broader DMF teardown can release manual packages while the mod
        -- table survives. Do not let a stale bookkeeping flag suppress reload.
        mod.sbf_loaded_talent_packages[package_name] = nil
    end

    -- The live DMF options view can request these textures as soon as its
    -- widgets are initialized. Use DMF's synchronous loader so every package
    -- is resident before SBF installs the live icon draws.
    mod:load_package(package_name, nil, true)

    if mod:package_status(package_name) == "loaded" then
        mod.sbf_loaded_talent_packages[package_name] = true
    end
end

local function _sorted_archetype_names()
    local names = {}
    local archetype_font_icon = UiSettings and UiSettings.archetype_font_icon or {}

    for archetype_name in pairs(archetype_font_icon) do
        if type(archetype_name) == "string" and archetype_name ~= "" then
            names[#names + 1] = archetype_name
        end
    end

    table.sort(names)
    return names
end

function mod.packages.load_dropdown_icon_packages()
    _load_package(PLAYER_BUFFS_PACKAGE)
    _load_package(BASE_TALENT_PACKAGE)

    local archetype_names = _sorted_archetype_names()

    for i = 1, #archetype_names do
        local archetype_name = archetype_names[i]
        local archetype = require(("scripts/settings/archetype/archetypes/%s_archetype"):format(archetype_name))

        if archetype then
            _load_package(archetype.talents_package_path)
            _load_package(archetype.specialization_talent_package_path)
        end
    end
end

function mod.packages.unload_dropdown_icon_packages()
    local package_names = {}

    for package_name in pairs(mod.sbf_loaded_talent_packages) do
        package_names[#package_names + 1] = package_name
    end

    -- Package references are independent; deterministic reverse lexical order
    -- simply keeps teardown stable between runs.
    table.sort(package_names)

    for i = #package_names, 1, -1 do
        local package_name = package_names[i]

        -- package_status() is nil if DMF has already released the manual
        -- reference during a broader teardown/reload.
        if mod:package_status(package_name) then
            mod:unload_package(package_name)
        end

        mod.sbf_loaded_talent_packages[package_name] = nil
    end
end

return mod.packages
