-- File: RingHud/scripts/mods/RingHud/features/ability_sound_feature.lua
local mod = get_mod("RingHud")
if not mod then return {} end

mod.ability_sound        = mod.ability_sound or {}
local F                  = mod.ability_sound
local SM                 = mod.sound_manager

--=====================================================================--
-- Config & helpers
--=====================================================================--
-- Events:
F.NEW_ABILITY_SOUND      = "wwise/events/player/play_ability_zealot_bolstering_prayer"
F.SHIELD_ABILITY_SOUND   = "wwise/events/weapon/melee_hits_blunt_shield"
F.ITEM_TIER3_SOUND       = "wwise/events/ui/play_ui_item_result_ovelay_tier_3"
F.ORIGINAL_ABILITY_SOUND = "wwise/events/ui/play_hud_ability_off_cooldown"

-- mode: "default" | "zealot" | "shield" | "item_tier3"
local function _current_mode()
    return (mod._settings and mod._settings.timer_sound_enabled) or "zealot"
end

-- Resolve which RingHud sound to request, if we are handling it ourselves.
function F.resolve_selected_sound()
    local mode = _current_mode()

    if mode == "default" then
        -- In default mode (without AAR) we hand control back to vanilla, so
        -- we do not request a custom sound here.
        return nil
    elseif mode == "shield" then
        return F.SHIELD_ABILITY_SOUND
    elseif mode == "item_tier3" then
        return F.ITEM_TIER3_SOUND
    else
        -- Treat anything else (including "zealot" and legacy values) as zealot.
        return F.NEW_ABILITY_SOUND
    end
end

--=====================================================================--
-- Hooks
--=====================================================================--

-- HudElementPlayerSlotItemAbility:init
-- (Used only to emit a “ready” cue on first widget init when AAR is NOT present.)
mod:hook(CLASS.HudElementPlayerSlotItemAbility, "init", function(func, self, parent, draw_layer, start_scale, data)
    -- If AAR is present, do not override vanilla at all (and don’t play here).
    if mod._aar_present then
        return func(self, parent, draw_layer, start_scale, data)
    end

    -- Vanilla body with swapped definition loading
    local definition_path = data.definition_path
    local definitions = dofile(definition_path)

    HudElementPlayerSlotItemAbility.super.init(self, parent, draw_layer, start_scale, definitions)

    self._data                     = data
    self._slot_id                  = data.slot_id

    local PlayerCharacterConstants = require("scripts/settings/player_character/player_character_constants")
    local slot_configuration       = PlayerCharacterConstants.slot_configuration
    local slot_config              = slot_configuration[self._slot_id]
    local wield_inputs             = slot_config and slot_config.wield_inputs
    self._wield_input              = wield_inputs and wield_inputs[1]

    self:_set_progress(1)
    self:set_charges_amount()
    self:set_icon(data.icon)

    local on_cooldown      = false
    local uses_charges     = false
    local has_charges_left = true

    self:_set_widget_state_colors(on_cooldown, uses_charges, has_charges_left)
    self:_update_input()
    self:_register_events()

    -- One-time “ready” cue on first init (mode-based, only when RingHud owns sounds).
    local mode = _current_mode()
    if mode ~= "default" then
        local event = F.resolve_selected_sound()
        if event then
            SM.play_sound(event, self)
        end
    end
end)

-- HudElementPlayerAbility:update
mod:hook(CLASS.HudElementPlayerAbility, "update",
    function(func, self, dt, t, ui_renderer, render_settings, input_service)
        local mode = _current_mode()

        -- If user selected "default" and Audible Ability Recharge is NOT present,
        -- let the current vanilla method (and its own ability_off_cooldown sound) run.
        if mode == "default" and not mod._aar_present then
            return func(self, dt, t, ui_renderer, render_settings, input_service)
        end

        -- Current vanilla update, with only the ready sound redirected.
        HudElementPlayerAbility.super.update(self, dt, t, ui_renderer, render_settings, input_service)

        local player                          = self._data.player
        local parent                          = self._parent
        local ability_extension               = parent and parent.get_player_extension
            and parent:get_player_extension(player, "ability_system")
        local ability_type                    = self._ability_type
        local cooldown_progress
        local remaining_ability_charges
        local has_charges_left                = true
        local has_more_than_one_charge        = false
        local in_process_of_going_on_cooldown = false
        local force_on_cooldown               = false

        if ability_extension and ability_extension:ability_is_equipped(ability_type) then
            local max_ability_resource            = ability_extension:max_ability_resource(ability_type)
            local ability_resource_regen_progress = ability_extension:get_ability_resource_regen_progress(ability_type)
            local is_paused                       = ability_extension:is_ability_resource_regen_paused(ability_type)
            local max_ability_charges             = ability_extension:max_ability_charges(ability_type)

            remaining_ability_charges             = ability_extension:remaining_ability_charges(ability_type)
            has_charges_left                      = remaining_ability_charges > 0
            has_more_than_one_charge              = max_ability_charges and max_ability_charges > 1

            if is_paused then
                cooldown_progress = 0
            elseif max_ability_resource and max_ability_resource > 0 then
                cooldown_progress = ability_resource_regen_progress
            else
                cooldown_progress = has_more_than_one_charge and 1 or 0
            end

            local pause_cooldown_settings = ability_extension:ability_pause_cooldown_settings(ability_type)

            if pause_cooldown_settings then
                local duration_tracking_buff = pause_cooldown_settings.duration_tracking_buff

                if duration_tracking_buff then
                    local buff_extension = parent:get_player_extension(player, "buff_system")

                    if type(duration_tracking_buff) == "table" then
                        for _, duration_tracking_buff_name in ipairs(duration_tracking_buff) do
                            if buff_extension:current_stacks(duration_tracking_buff_name) > 0 then
                                cooldown_progress = buff_extension:buff_duration_progress(duration_tracking_buff_name)
                                in_process_of_going_on_cooldown = cooldown_progress > 0
                                break
                            end
                        end
                    elseif buff_extension:current_stacks(duration_tracking_buff) > 0 then
                        cooldown_progress = buff_extension:buff_duration_progress(duration_tracking_buff)
                        in_process_of_going_on_cooldown = cooldown_progress > 0
                    end
                end

                local on_cooldown_tracking_buff = pause_cooldown_settings.on_cooldown_tracking_buff

                if on_cooldown_tracking_buff then
                    local buff_extension = parent:get_player_extension(player, "buff_system")

                    if type(on_cooldown_tracking_buff) == "table" then
                        for i = 1, #on_cooldown_tracking_buff do
                            if buff_extension:current_stacks(on_cooldown_tracking_buff[i]) > 0 then
                                force_on_cooldown = true
                                break
                            end
                        end
                    else
                        force_on_cooldown = buff_extension:current_stacks(on_cooldown_tracking_buff) > 0
                    end
                end
            end
        end

        if cooldown_progress ~= self._ability_progress then
            self:_set_progress(cooldown_progress)
        end

        local can_use_ability = ability_extension and ability_extension:can_use_ability(ability_type) or false
        local on_cooldown = not can_use_ability
            and (cooldown_progress ~= 1 and not in_process_of_going_on_cooldown or force_on_cooldown)

        if on_cooldown ~= self._on_cooldown
            or has_more_than_one_charge ~= self._has_more_than_one_charge
            or has_charges_left ~= self._has_charges_left
        then
            if not on_cooldown and self._on_cooldown and (not has_more_than_one_charge or has_charges_left) then
                if mod._aar_present then
                    local event = SM.pick_aar_sound_by_charges(remaining_ability_charges or 1)
                    SM.play_sound(event, self)
                else
                    local event = F.resolve_selected_sound()
                    if event then
                        SM.play_sound(event, self)
                    end
                end
            end

            self._on_cooldown              = on_cooldown
            self._has_more_than_one_charge = has_more_than_one_charge
            self._has_charges_left         = has_charges_left

            self:_set_widget_state_colors(on_cooldown, has_more_than_one_charge, has_charges_left)
        end

        if remaining_ability_charges and remaining_ability_charges ~= self._remaining_ability_charges then
            self._remaining_ability_charges = remaining_ability_charges
            self:set_charges_amount(has_more_than_one_charge and remaining_ability_charges)
        end
    end)

return F
