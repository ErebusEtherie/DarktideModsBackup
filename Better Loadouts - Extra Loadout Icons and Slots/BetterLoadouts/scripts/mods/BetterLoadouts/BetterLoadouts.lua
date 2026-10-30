-- File: scripts/mods/BetterLoadouts/BetterLoadouts.lua
local mod = get_mod("BetterLoadouts"); if not mod then return end

mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/constants")

mod.preset_limit = mod:get("preset_limit") or 28
mod.preset_alignment = mod:get("preset_alignment") or "right"
local stats_panel_offset = mod:get("stats_panel_offset")
if type(stats_panel_offset) ~= "table"
    or type(stats_panel_offset[1]) ~= "number" or type(stats_panel_offset[2]) ~= "number"
    or stats_panel_offset[1] ~= stats_panel_offset[1] or stats_panel_offset[2] ~= stats_panel_offset[2]
    or math.abs(stats_panel_offset[1]) == math.huge or math.abs(stats_panel_offset[2]) == math.huge then
    stats_panel_offset = { 0, 0 }
end
mod.stats_panel_offset = stats_panel_offset


mod._has_dsmi = false
mod._has_loadoutnames = false

mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/preset_colors")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/preset_drag_reorder")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/preset_tooltip")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/preset_copy_paste")

mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/ui_manager_load_view")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/view_element_profile_presets_definitions")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/profile_presets_layout_changed")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/profile_presets_setup_buttons")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/profile_presets_present_grid")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/profile_presets_customize")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/profile_presets_left_pressed")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/profile_presets_mismatch_recovery")
mod:io_dofile("BetterLoadouts/scripts/mods/BetterLoadouts/hooks/view_element_player_stats_drag")

local ViewElementProfilePresetsSettings =
    require("scripts/ui/view_elements/view_element_profile_presets/view_element_profile_presets_settings")
local MainMenuViewSettings = require("scripts/ui/views/main_menu_view/main_menu_view_settings")

require("scripts/foundation/utilities/math")
require("scripts/foundation/utilities/table")

ViewElementProfilePresetsSettings.max_profile_presets = mod.preset_limit or 28

-- Helper sets BOTH the module table and the (optional) global symbol
local function _apply_limit_to_settings()
    local cap = mod.preset_limit or 28

    if ViewElementProfilePresetsSettings then
        ViewElementProfilePresetsSettings.max_profile_presets = cap
    end

    -- Also set the global if it exists (some builds/mods look there)
    local S = rawget(_G, "ViewElementProfilePresetsSettings")
    if S then
        S.max_profile_presets = cap
    end
end

local function _refresh_active_preset_element()
    local element = mod.active_preset_element
    if element and element._setup_preset_buttons then
        element:_setup_preset_buttons()
        mod.refresh_preset_tooltip_layout(element, element._costumization_open == true)
    end
end

function mod.on_setting_changed(setting_id)
    if setting_id == "preset_limit" then
        mod.preset_limit = mod:get("preset_limit") or 28
        _apply_limit_to_settings()
        _refresh_active_preset_element()
    elseif setting_id == "preset_alignment" then
        mod.preset_alignment = mod:get("preset_alignment") or "right"
        _refresh_active_preset_element()
    end
end

_apply_limit_to_settings()

function mod.on_all_mods_loaded()
    mod:info(mod.BL.VERSION)

    mod._has_dsmi = (get_mod and get_mod("DistinctSideMissionIcons")) ~= nil
    mod._has_loadoutnames = (get_mod and get_mod("LoadoutNames")) ~= nil

    _apply_limit_to_settings()

    -- Preload class so we can define a shim before DSMI tries to hook it
    if mod._has_dsmi then
        require("scripts/ui/views/mission_board_view/mission_board_view")

        local MBV = rawget(_G, "CLASS") and CLASS.MissionBoardView
        if MBV and MBV._populate_mission_widget == nil and MBV._create_mission_widget_from_mission then
            function MBV:_populate_mission_widget(mission, blueprint_name, slot, ...)
                return self:_create_mission_widget_from_mission(mission, blueprint_name, slot)
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Preset Reordering Logic
-- ---------------------------------------------------------------------------

mod.active_preset_element = nil

mod:hook_safe(CLASS.ViewElementProfilePresets, "init", function(self)
    mod.active_preset_element = self
end)

mod:hook_safe(CLASS.ViewElementProfilePresets, "destroy", function(self)
    mod.reset_preset_drag_reorder(self)

    if mod.active_preset_element == self then
        mod.active_preset_element = nil
    end
end)

local function _move_active_preset(forward)
    if not mod.active_preset_element or mod.active_preset_element:is_costumization_open() then
        return
    end

    local ProfileUtils = require("scripts/utilities/profile_utils")
    local presets = ProfileUtils.get_profile_presets()
    local active_id = ProfileUtils.get_active_profile_preset_id()

    if not presets or #presets < 2 or not active_id then
        return
    end

    local active_idx = nil
    for i = 1, #presets do
        if presets[i].id == active_id then
            active_idx = i
            break
        end
    end

    if not active_idx then
        return
    end

    local target_idx = active_idx + (forward and 1 or -1)

    if target_idx >= 1 and target_idx <= #presets then
        local temp = presets[active_idx]
        presets[active_idx] = presets[target_idx]
        presets[target_idx] = temp

        -- Queue a native save so the order persists across game sessions
        Managers.save:queue_save()

        mod.active_preset_element:_setup_preset_buttons()
    end
end

function mod.move_preset_backward()
    _move_active_preset(false)
end

function mod.move_preset_forward()
    _move_active_preset(true)
end
