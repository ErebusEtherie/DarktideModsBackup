-- File: scripts/mods/BetterLoadouts/hooks/profile_presets_mismatch_recovery.lua

local mod = get_mod("BetterLoadouts")
if not mod then
    return
end

local Items = require("scripts/utilities/items")
local ProfileUtils = require("scripts/utilities/profile_utils")

local recovery_preset_id = nil
local recovery_character_id = nil
local recovering = false

local function _character_id_from_element(element)
    local parent = element and element._parent
    local player = parent and parent._preview_player

    return player and player.character_id and player:character_id() or nil
end

local function _character_id_from_view(view)
    local player = view and view._preview_player

    return player and player.character_id and player:character_id() or nil
end

local function _preset_is_recoverable(view, preset)
    local player = view and view._preview_player
    local profile = player and player.profile and player:profile() or nil
    local preview_loadout = view and view._preview_profile_equipped_items
    local preset_loadout = preset and preset.loadout

    if not (profile and preview_loadout and preset_loadout and view._get_item and view._valid_slot_for_archetype) then
        return false
    end

    local mismatch_count = 0

    for slot_name, item in pairs(preview_loadout) do
        if view:_valid_slot_for_archetype(slot_name) then
            local preview_item = view:_get_item(item)
            local preview_gear_id = preview_item and preview_item.gear_id
            local preset_item_id = preset_loadout[slot_name]

            if preview_gear_id ~= preset_item_id then
                mismatch_count = mismatch_count + 1

                if preset_item_id ~= nil then
                    local preset_item = view:_get_item(preset_item_id)
                    if not preset_item or not Items.is_item_compatible_with_profile(preset_item, profile) then
                        return false
                    end
                end
            end
        end
    end

    return mismatch_count > 0
end

mod:hook_safe(CLASS.ViewElementProfilePresets, "on_profile_preset_index_change", function(self, index, ignore_activation, on_preset_deleted)
    if recovering or ignore_activation or on_preset_deleted or not index then
        return
    end

    local preset_id = self:_get_profile_preset_id_by_widget_index(index)
    if preset_id and preset_id == ProfileUtils.get_active_profile_preset_id() then
        recovery_preset_id = preset_id
        recovery_character_id = _character_id_from_element(self)
    end
end)

mod:hook(CLASS.InventoryBackgroundView, "_setup_profile_presets", function(func, self)
    local active_preset_id = ProfileUtils.get_active_profile_preset_id()
    local character_id = _character_id_from_view(self)
    local should_check = active_preset_id ~= nil
        and active_preset_id == recovery_preset_id
        and character_id ~= nil
        and character_id == recovery_character_id

    if recovery_character_id ~= nil and character_id ~= recovery_character_id then
        recovery_preset_id = nil
        recovery_character_id = nil
        should_check = false
    elseif recovery_preset_id ~= nil and active_preset_id ~= recovery_preset_id then
        recovery_preset_id = nil
        recovery_character_id = nil
        should_check = false
    end

    func(self)

    if not should_check then
        return
    end

    recovery_preset_id = nil
    recovery_character_id = nil

    if ProfileUtils.get_active_profile_preset_id() ~= nil then
        return
    end

    local preset = ProfileUtils.get_profile_preset(active_preset_id)
    if not preset or not _preset_is_recoverable(self, preset) then
        return
    end

    local element = self._profile_presets_element
    local widgets = element and element._profile_buttons_widgets
    if not widgets then
        return
    end

    for i = 1, #widgets do
        local content = widgets[i].content
        if content and content.profile_preset_id == active_preset_id then
            recovering = true
            element:on_profile_preset_index_change(i, nil, nil, true)
            recovering = false
            mod:info("Recovered preset %s after a transient inventory synchronization mismatch.", tostring(active_preset_id))
            return
        end
    end
end)
