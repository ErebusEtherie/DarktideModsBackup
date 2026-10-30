-- The thinking that went into this mod makes more sense if you are familiar with Edward Tufte ( https://www.geeksforgeeks.org/mastering-tuftes-data-visualization-principles/ )

local mod = get_mod("RingHud")
if not mod then return end
mod.version                            = "RingHud version 1.19.0"

local MISSION_BOARD_PACKAGE            = "packages/ui/views/mission_board_view/mission_board_view"

mod._mission_board_package_load_id     = mod._mission_board_package_load_id or nil
mod._ringhud_visibility_applied_to_hud = setmetatable({}, { __mode = "k" })

-------------------------------------------------------------------------------
-- Global Mod State (non-settings)
-------------------------------------------------------------------------------
mod.AMMO_CLIP_ARC_MIN                  = 0.51
mod.AMMO_CLIP_ARC_MAX                  = 0.975
mod.MAX_AMMO_CLIP_LOW_COUNT_DISPLAY    = 30
mod.MAX_DODGE_SEGMENTS                 = 8
mod.MAX_GRENADE_SEGMENTS_DISPLAY       = 14

mod.show_all_hud_hotkey_active         = false
mod._hotkey_manual_active              = false

mod.reassure_health                    = false
mod.reassure_ammo                      = false
mod.reassure_health_last_set_time      = 0
mod.reassure_ammo_last_set_time        = 0
mod.REASSURE_TIMEOUT                   = 2.0

mod._zealot_resist_death_cd_until_t    = 0

mod.ammo_forecast_shot_cost_by_weapon  = mod.ammo_forecast_shot_cost_by_weapon or Script.new_map(8)
mod.ammo_forecast_prev_weapon_key      = nil
mod.ammo_forecast_prev_clip            = nil

mod._cached_archetype                  = nil
mod._havoc_ammo_modifier               = nil

mod._compat_profile_pictures           = false

function mod.get_local_archetype()
    if mod._cached_archetype then
        return mod._cached_archetype
    end

    local player = Managers.player and Managers.player.local_player_safe and Managers.player:local_player_safe(1)
    if player and not player.__deleted and player.archetype_name then
        local name = player:archetype_name()
        if name then
            mod._cached_archetype = name
            return name
        end
    end
    return nil
end

function mod.ability_cooldown_state(ability_ext, ability_type)
    if not ability_ext
        or not ability_ext.ability_is_equipped
        or not ability_ext:ability_is_equipped(ability_type)
    then
        return 0, 0, false, 0
    end

    local progress = 0
    if ability_ext.get_ability_resource_regen_progress then
        progress = ability_ext:get_ability_resource_regen_progress(ability_type) or 0
    end

    local max_cooldown = 0
    if ability_ext.max_regen_time_for_ability_charge then
        max_cooldown = ability_ext:max_regen_time_for_ability_charge(ability_type) or 0
    end

    local paused = false
    if ability_ext.is_ability_resource_regen_paused then
        paused = ability_ext:is_ability_resource_regen_paused(ability_type) or false
    end

    progress = math.clamp(tonumber(progress) or 0, 0, 1)
    max_cooldown = math.max(tonumber(max_cooldown) or 0, 0)

    local remaining = 0
    if max_cooldown > 0 then
        remaining = math.max(0, (1 - progress) * max_cooldown)
    end

    return remaining, max_cooldown, paused, progress
end

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/settings_manager")
mod:io_dofile("RingHud/scripts/mods/RingHud/editor/advanced_editor")

mod.colors = mod.colors or mod:io_dofile("RingHud/scripts/mods/RingHud/systems/RingHud_colors")
local U    = mod.utils or mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils_style")
mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils_buffs")
mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils_player")

local ProximitySystem   = mod:io_dofile("RingHud/scripts/mods/RingHud/context/proximity_context")
local TeamStats         = mod:io_dofile("RingHud/scripts/mods/RingHud/context/team_stats_context")
local VanillaHudManager = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/vanilla_hud_manager")
local ReassuranceSystem = mod:io_dofile("RingHud/scripts/mods/RingHud/context/reassurance_context")
local ScannerContext    = mod:io_dofile("RingHud/scripts/mods/RingHud/context/scanner_context")

mod:io_dofile("RingHud/scripts/mods/RingHud/features/grenades_feature")

mod:io_dofile("RingHud/scripts/mods/RingHud/context/ammo_visibility")

mod:io_dofile("RingHud/scripts/mods/RingHud/context/pocketables_visibility")

local CrosshairFeature = mod:io_dofile("RingHud/scripts/mods/RingHud/features/crosshair_feature")
if CrosshairFeature and CrosshairFeature.init then CrosshairFeature.init() end

mod.floating_manager = mod:io_dofile("RingHud/scripts/mods/RingHud/core/HudElementRingHud_team_nameplate")

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/player_assistance_suppress")

local RSBridge = mod:io_dofile("RingHud/scripts/mods/RingHud/compat/recolor_stimms_bridge")

mod:io_dofile("RingHud/scripts/mods/RingHud/systems/sound_manager")

mod:io_dofile("RingHud/scripts/mods/RingHud/features/ability_sound_feature")
mod:io_dofile("RingHud/scripts/mods/RingHud/features/talent_state")
mod:io_dofile("RingHud/scripts/mods/RingHud/features/lucky_bullet_state")
mod:io_dofile("RingHud/scripts/mods/RingHud/features/charge_state")

do
    local C = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
    if C and type(C) == "table" and type(C.recompute_tile_scalars) == "function" then
        mod.recompute_tile_scalars = C.recompute_tile_scalars
    end
end

if ProximitySystem and ProximitySystem.init then ProximitySystem.init() end
if VanillaHudManager and VanillaHudManager.init then VanillaHudManager.init() end
if ReassuranceSystem and ReassuranceSystem.init then ReassuranceSystem.init() end
if ScannerContext and ScannerContext.init then ScannerContext.init() end

--========================
-- Central settings cache
--========================
mod._settings = mod._settings or {}

-- A small patch to prevent a common nil error in the game's base code.
mod:hook(CLASS.MechanismManager, "mechanism_data", function(func, self)
    if self._mechanism then
        return func(self)
    end
end)

if mod._ringhud_accumulated_time == nil then mod._ringhud_accumulated_time = 0 end

local function _team_mode()
    return mod._settings.team_hud_mode
end

function mod.is_floating_team_tiles_enabled()
    local mode = _team_mode()
    return mode == "team_hud_floating"
        or mode == "team_hud_floating_docked"
        or mode == "team_hud_floating_vanilla"
        or mode == "team_hud_floating_thin"
end

local function _apply_team_mode_runtime()
    local is_floating = mod.is_floating_team_tiles_enabled()
    if mod.floating_manager and mod.floating_manager.set_enabled then
        mod.floating_manager.set_enabled(is_floating)
    end
end

local function _team_icon_has_status_enabled()
    local s    = mod._settings
    local icon = s and s.team_name_icon

    if not icon then
        return false
    end

    return icon == "name0_icon1_status1"
        or icon == "name0_icon0_status1"
        or icon == "name1_icon1_status1"
        or icon == "name1_icon0_status1"
end

function mod._refresh_assistance_markers_visibility()
    local hewm = rawget(mod, "_hewm_world_markers")
    if not hewm or not hewm._markers_by_type then return end
    local list = hewm._markers_by_type.player_assistance
    if not list or #list == 0 then return end

    local is_status_enabled = _team_icon_has_status_enabled()

    if mod.is_floating_team_tiles_enabled() and is_status_enabled then
        for i = #list, 1, -1 do
            local m = list[i]
            if m and m.unit then
                -- vanilla template key for this marker type is "player_assistance"
                Managers.event:trigger("remove_world_marker_by_unit", "player_assistance", m.unit)
            end
            list[i] = nil
        end
    end
end

-------------------------------------------------------------------------------
-- Custom HUD Element Registration
-------------------------------------------------------------------------------
local UIHudSettings = require("scripts/settings/ui/ui_hud_settings")
local RINGHUD_DRAW_LAYER = 310

UIHudSettings.element_draw_layers.HudElementRingHud_player = RINGHUD_DRAW_LAYER
UIHudSettings.element_draw_layers.HudElementRingHud_team_docked = RINGHUD_DRAW_LAYER

local custom_hud_element_data = {
    use_hud_scale = true,
    class_name = "HudElementRingHud_player",
    filename = "RingHud/scripts/mods/RingHud/core/HudElementRingHud_player",
    visibility_groups = { "alive" }
}
mod:add_require_path(custom_hud_element_data.filename)

local custom_team_hud_element_data = {
    use_hud_scale = true,
    class_name = "HudElementRingHud_team_docked",
    filename = "RingHud/scripts/mods/RingHud/core/HudElementRingHud_team_docked",
    visibility_groups = { "alive", "communication_wheel", "dead" }
}
mod:add_require_path(custom_team_hud_element_data.filename)

local function _insert_or_replace_element(element_pool, data)
    if not element_pool or not data then return end
    local found_index
    for i = 1, #element_pool do
        local e = element_pool[i]
        if e and e.class_name == data.class_name then
            found_index = i
            break
        end
    end
    if found_index then
        element_pool[found_index] = data
    else
        element_pool[#element_pool + 1] = data
    end
end

local function add_or_replace_ring_hud_elements(element_pool)
    _insert_or_replace_element(element_pool, custom_hud_element_data)
    _insert_or_replace_element(element_pool, custom_team_hud_element_data)
end

local function add_or_replace_team_only(element_pool)
    _insert_or_replace_element(element_pool, custom_team_hud_element_data)
end

mod:hook_require("scripts/ui/hud/hud_elements_player_onboarding", add_or_replace_ring_hud_elements)
mod:hook_require("scripts/ui/hud/hud_elements_player", add_or_replace_ring_hud_elements)

mod:hook_require("scripts/ui/hud/hud_elements_training_grounds", add_or_replace_ring_hud_elements)
mod:hook_require("scripts/ui/hud/hud_elements_shooting_range", add_or_replace_ring_hud_elements)
mod:hook_require("scripts/ui/hud/hud_elements_tutorial", add_or_replace_ring_hud_elements)

mod:hook_require("scripts/ui/hud/hud_elements_spectator", add_or_replace_team_only)

-------------------------------------------------------------------------------
-- HudElementWorldMarkers orchestration (single init hook)
-------------------------------------------------------------------------------
mod._world_markers_init_callbacks = mod._world_markers_init_callbacks or {}

function mod:on_world_markers_init(cb)
    if type(cb) ~= "function" then return end
    local hewm = rawget(mod, "_hewm_world_markers")
    if hewm and hewm._marker_templates then
        cb(hewm)
    else
        table.insert(mod._world_markers_init_callbacks, cb)
    end
end

mod:hook_safe(CLASS.HudElementWorldMarkers, "init", function(self_hewm, parent, draw_layer, start_scale)
    mod._hewm_world_markers = self_hewm

    local teammate_tpl = mod:io_dofile("RingHud/scripts/mods/RingHud/team/floating_marker_template")
    if teammate_tpl and teammate_tpl.name and self_hewm._marker_templates then
        self_hewm._marker_templates[teammate_tpl.name] = teammate_tpl -- "ringhud_teammate_tile"
    end

    -- true_level compat: make sure vanilla buckets always exist
    do
        local by_type = self_hewm._markers_by_type
        if by_type then
            by_type.nameplate_party  = by_type.nameplate_party or {}
            by_type.nameplate_combat = by_type.nameplate_combat or {}
        end
    end

    for _, cb in ipairs(mod._world_markers_init_callbacks) do
        cb(self_hewm)
    end
    mod._world_markers_init_callbacks = {} -- Clear after running

    if mod.floating_manager and mod.floating_manager.on_hewm_ready then
        mod.floating_manager.on_hewm_ready(self_hewm)
    end
end)

-------------------------------------------------------------------------------
-- Lifecycle
-------------------------------------------------------------------------------
local function _refresh_compat_caches()
    if RSBridge and RSBridge.refresh then
        RSBridge.refresh()
    end
end

local function _reset_player_hud_ammo_clip_latch()
    local hud = mod.hud_instance
    if not hud then
        return
    end

    hud._ammo_clip_has_latched_data = false
    hud._ammo_clip_latched_low      = false
    hud._latched_current_clip_ammo  = 0
    hud._latched_max_clip_ammo      = 0
end

local function _reset_broker_blitz_tracking()
    mod._broker_blitz_is_tracking = false
    if mod.set_broker_blitz_tracking_enabled then
        mod.set_broker_blitz_tracking_enabled(false)
    end

    mod._broker_blitz_tracked_kills    = 0
    mod._broker_blitz_prev_grenade_cur = nil
    mod._broker_blitz_tracking_unit    = nil
    mod._broker_blitz_tracking_ability = nil
end

function mod.handle_show_all_hud_hotkey_state(...)
    local a, b = ...
    local pressed = (type(b) == "boolean") and b or (type(a) == "boolean" and a or false)
    mod._hotkey_manual_active = (pressed == true)
end

mod.update = function(dt)
    if not mod:is_enabled() then
        return
    end

    mod._ringhud_accumulated_time = mod._ringhud_accumulated_time + dt
    local t = mod._ringhud_accumulated_time

    do
        local ads_counts_as_hotkey     = (mod._settings and mod._settings.ads_visibility_dropdown == "ads_vis_hotkey")
        local ads_hotkey_active        = ads_counts_as_hotkey and U and U.is_ads_now and U.is_ads_now() or false
        mod.show_all_hud_hotkey_active = (mod._hotkey_manual_active == true) or ads_hotkey_active
    end

    if ProximitySystem and ProximitySystem.update then ProximitySystem.update() end

    if TeamStats and TeamStats.update then TeamStats.update(t) end

    if mod.reassure_health and t >= (mod.reassure_health_last_set_time or 0) + mod.REASSURE_TIMEOUT then
        mod.reassure_health = false
    end

    if mod.reassure_ammo and t >= (mod.reassure_ammo_last_set_time or 0) + mod.REASSURE_TIMEOUT then
        mod.reassure_ammo = false
    end
end

mod.on_game_state_changed = function(status, state_name)
    if (state_name == "StateGameplay" and (status == "enter" or status == "exit"))
        or (state_name == "StateLoading" and status == "enter")
    then
        _reset_broker_blitz_tracking()
        if mod.lucky_bullet_reset then mod.lucky_bullet_reset() end
        mod._havoc_ammo_modifier = nil
    elseif state_name == "GameplayStateRun" and (status == "enter" or status == "exit") then
        mod._havoc_ammo_modifier = nil
    end

    if not mod:is_enabled() then return end

    if state_name == "StateGameplay" and status == "enter" then
        mod._grenade_max_override           = nil

        mod._zealot_resist_death_cd_until_t = 0

        mod._cached_archetype               = nil

        table.clear(mod.ammo_forecast_shot_cost_by_weapon)
        mod.ammo_forecast_prev_weapon_key = nil
        mod.ammo_forecast_prev_clip = nil

        _reset_player_hud_ammo_clip_latch()

        mod._latched_dual_shiv_max     = 0
        mod._latched_dual_shiv_current = 0

        _refresh_compat_caches()
        _apply_team_mode_runtime()
        mod._refresh_assistance_markers_visibility()

        if ScannerContext and ScannerContext.on_game_state_changed then
            ScannerContext.on_game_state_changed(status, state_name)
        end

        if mod.objective_feed_streamliner and mod.objective_feed_streamliner.on_game_state_changed then
            mod.objective_feed_streamliner.on_game_state_changed(status, state_name)
        end

        if mod.ammo_vis_on_setting_changed then mod.ammo_vis_on_setting_changed() end
        if mod.pockets_vis_on_setting_changed then mod.pockets_vis_on_setting_changed() end
    end

    if state_name == "StateLoading" and status == "enter" then
        if mod._ringhud_accumulated_time then mod._ringhud_accumulated_time = 0 end
        _reset_player_hud_ammo_clip_latch()

        if ProximitySystem and ProximitySystem.on_game_state_changed then
            ProximitySystem.on_game_state_changed(status, state_name)
        end

        if TeamStats and TeamStats.on_game_state_changed then
            TeamStats.on_game_state_changed(status, state_name)
        end

        if VanillaHudManager and VanillaHudManager.on_game_state_changed then
            VanillaHudManager.on_game_state_changed(status, state_name)
        end

        _refresh_compat_caches()
    end
end

mod.on_all_mods_loaded = function()
    if mod.register_advanced_editor then mod.register_advanced_editor() end
    mod:info(mod.version)

    mod._compat_profile_pictures = (get_mod("ProfilePictures") ~= nil)
    mod._numeric_ui_installed = (get_mod("NumericUI") ~= nil)

    if ProximitySystem and ProximitySystem.on_all_mods_loaded then
        ProximitySystem.on_all_mods_loaded()
    end

    if VanillaHudManager and VanillaHudManager.on_all_mods_loaded then
        VanillaHudManager.on_all_mods_loaded()
    end

    _refresh_compat_caches()

    if mod.floating_manager and mod.floating_manager.install then
        mod.floating_manager.install()
    end

    if mod.recompute_tile_scalars then
        mod.recompute_tile_scalars()
    end

    if mod.ammo_vis_on_setting_changed then mod.ammo_vis_on_setting_changed() end
    if mod.pockets_vis_on_setting_changed then mod.pockets_vis_on_setting_changed() end

    _apply_team_mode_runtime()
    mod._refresh_assistance_markers_visibility()
end

mod.on_disabled = function(initial_call)
    mod.show_all_hud_hotkey_active = false
    mod._hotkey_manual_active      = false
    mod.reassure_health            = false
    mod.reassure_ammo              = false

    _reset_broker_blitz_tracking()
    if mod.lucky_bullet_reset then mod.lucky_bullet_reset() end

    mod._zealot_resist_death_cd_until_t = 0

    if VanillaHudManager and VanillaHudManager.on_mod_disabled then
        VanillaHudManager.on_mod_disabled()
    end

    if mod.floating_manager and mod.floating_manager.uninstall then
        mod.floating_manager.uninstall()
    end

    if Managers.package and mod._mission_board_package_load_id then
        Managers.package:release(mod._mission_board_package_load_id)
        mod._mission_board_package_load_id = nil
    end
end

mod.on_unload = function(exit_game)
    _reset_broker_blitz_tracking()
    if mod.lucky_bullet_reset then mod.lucky_bullet_reset() end
end

mod.on_enabled = function(initial_call)
    if Managers.package and not mod._mission_board_package_load_id then
        mod._mission_board_package_load_id = Managers.package:load(MISSION_BOARD_PACKAGE, "RingHud", nil, true)
    end

    mod._ringhud_visibility_applied_to_hud = setmetatable({}, { __mode = "k" })

    _apply_team_mode_runtime()

    if mod.ammo_vis_on_setting_changed then mod.ammo_vis_on_setting_changed() end
    if mod.pockets_vis_on_setting_changed then mod.pockets_vis_on_setting_changed() end
end

if rawget(_G, "Managers") and Managers.state and Managers.state.game_mode then
    if mod.register_advanced_editor then mod.register_advanced_editor() end
end
