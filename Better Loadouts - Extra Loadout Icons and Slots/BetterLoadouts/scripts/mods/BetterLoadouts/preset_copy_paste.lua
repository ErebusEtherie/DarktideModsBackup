-- File: scripts/mods/BetterLoadouts/preset_copy_paste.lua

local mod = get_mod("BetterLoadouts")
if not mod then
    return
end

local Items = require("scripts/utilities/items")
local ProfileUtils = require("scripts/utilities/profile_utils")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")

mod.preset_clipboard = mod.preset_clipboard or {
    wargear = nil,
    cosmetics = nil,
    talents = nil,
}

local function _inventory_view(element)
    return element and element._parent
end

local function _character_id(element)
    local view = _inventory_view(element)
    local player = view and view._preview_player

    return player and player.character_id and player:character_id() or nil
end

local function _profile(element)
    local view = _inventory_view(element)
    local player = view and view._preview_player

    return player and player.profile and player:profile() or nil
end

local function _current_customized_preset(element)
    local index = element and element._active_customize_preset_index
    if not index then
        return nil
    end

    local preset_id = element:_get_profile_preset_id_by_widget_index(index)

    return preset_id and ProfileUtils.get_profile_preset(preset_id) or nil
end

local function _copy_slots(profile_preset, slot_ids)
    local copied = {}
    local loadout = profile_preset.loadout

    for i = 1, #slot_ids do
        local slot_id = slot_ids[i]
        copied[slot_id] = loadout and loadout[slot_id] or nil
    end

    return copied
end

local function _slot_clipboard_valid(element, clip, slot_ids)
    local view = _inventory_view(element)
    local profile = _profile(element)
    if not (view and profile and view._get_item and view._valid_slot_for_archetype) then
        return false
    end

    for i = 1, #slot_ids do
        local slot_id = slot_ids[i]
        if view:_valid_slot_for_archetype(slot_id) then
            local item_id = clip.slots[slot_id]

            if item_id ~= nil then
                local item = view:_get_item(item_id)
                if not item or not Items.is_item_compatible_with_profile(item, profile) then
                    return false
                end
            end
        end
    end

    return true
end

local function _talent_clipboard_valid(element, clip)
    local profile = _profile(element)
    if not profile then
        return false
    end

    local active_version = TalentLayoutParser.talents_version(profile)
    if not clip.talents_version or not TalentLayoutParser.is_same_version(active_version, clip.talents_version) then
        return false
    end

    local archetype = profile.archetype
    if archetype and archetype.talent_layout_file_path
        and not TalentLayoutParser.is_talent_selection_valid(profile, "talent_layout_file_path", clip.talents)
    then
        return false
    end

    if archetype and archetype.specialization_talent_layout_file_path
        and not TalentLayoutParser.is_talent_selection_valid(profile, "specialization_talent_layout_file_path", clip.talents)
    then
        return false
    end

    return true
end

local function _can_apply(element, category)
    local clip = mod.preset_clipboard[category]
    local character_id = _character_id(element)
    if not clip or not character_id or clip.character_id ~= character_id then
        return false
    end

    if category == "wargear" then
        return _slot_clipboard_valid(element, clip, mod.BL.WARGEAR_SLOT_IDS)
    elseif category == "cosmetics" then
        return _slot_clipboard_valid(element, clip, mod.BL.COSMETIC_SLOT_IDS)
    elseif category == "talents" then
        return _talent_clipboard_valid(element, clip)
    end

    return false
end

local function _apply_slots(element, profile_preset, clip, slot_ids)
    local view = _inventory_view(element)
    local loadout = profile_preset.loadout

    if not loadout then
        loadout = {}
        profile_preset.loadout = loadout
    end

    for i = 1, #slot_ids do
        local slot_id = slot_ids[i]
        if view:_valid_slot_for_archetype(slot_id) then
            loadout[slot_id] = clip.slots[slot_id]
        end
    end
end

local function _refresh_active_preset(profile_preset)
    if profile_preset.id == ProfileUtils.get_active_profile_preset_id() then
        Managers.event:trigger("event_on_profile_preset_changed", profile_preset)
    end
end

function mod.preset_clipboard_row_state(element, category, profile_preset)
    local clip = mod.preset_clipboard[category]
    local character_id = _character_id(element)
    local clipboard_ready = clip ~= nil
        and character_id ~= nil
        and clip.character_id == character_id

    return clipboard_ready, profile_preset ~= nil and clipboard_ready and _can_apply(element, category) or false
end

function mod.sync_preset_clipboard_rows(element, profile_preset)
    local grid = element and element._profile_preset_tooltip_grid
    local widgets = grid and grid:widgets()
    if not widgets then
        return
    end

    profile_preset = profile_preset or _current_customized_preset(element)

    for i = 1, #widgets do
        local widget = widgets[i]
        local content = widget and widget.content
        local row = content and content.element

        if row and row.widget_type == "betterloadouts_copy_paste_row" then
            local clipboard_ready, apply_enabled = mod.preset_clipboard_row_state(element, row.category, profile_preset)
            local copy_hotspot = content.copy_hotspot
            local apply_hotspot = content.apply_hotspot

            row.copy_selected = clipboard_ready
            row.apply_enabled = apply_enabled

            if copy_hotspot then
                copy_hotspot.is_selected = clipboard_ready
            end

            if apply_hotspot then
                apply_hotspot.disabled = not apply_enabled
            end
        end
    end
end

function mod.preset_clipboard_action(element, category, action)
    local profile_preset = _current_customized_preset(element)
    local character_id = _character_id(element)
    if not profile_preset or not character_id then
        return false
    end

    if action == "copy" then
        local clip = {
            character_id = character_id,
            source_preset_id = profile_preset.id,
        }

        if category == "wargear" then
            clip.slots = _copy_slots(profile_preset, mod.BL.WARGEAR_SLOT_IDS)
        elseif category == "cosmetics" then
            clip.slots = _copy_slots(profile_preset, mod.BL.COSMETIC_SLOT_IDS)
        elseif category == "talents" then
            clip.talents = table.create_copy(nil, profile_preset.talents or {})
            clip.talents_version = profile_preset.talents_version
        else
            return false
        end

        mod.preset_clipboard[category] = clip
    elseif action == "apply" then
        if not _can_apply(element, category) then
            return false
        end

        local clip = mod.preset_clipboard[category]

        if category == "wargear" then
            _apply_slots(element, profile_preset, clip, mod.BL.WARGEAR_SLOT_IDS)
        elseif category == "cosmetics" then
            _apply_slots(element, profile_preset, clip, mod.BL.COSMETIC_SLOT_IDS)
        elseif category == "talents" then
            profile_preset.talents = table.create_copy(nil, clip.talents)
            profile_preset.talents_version = clip.talents_version
        else
            return false
        end

        Managers.save:queue_save()
        _refresh_active_preset(profile_preset)

        local view = _inventory_view(element)
        if view and view._update_missing_warning_marker then
            view:_update_missing_warning_marker()
        end
    else
        return false
    end

    mod.sync_preset_clipboard_rows(element, profile_preset)

    return true
end
