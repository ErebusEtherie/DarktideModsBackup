-- Me Securum Facio action recovery.
-- Keeps short-lived local input intentions and releases them as soon as the game accepts the action.

return function(mod)

local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

local PULSE_INTERVAL = 0.05
local ACTION_WINDOW = 0.80
local SWAP_WINDOW = 1.20
local ABILITY_ACCEPT_GUARD = 0.35
local STAFF_ATTACK_INPUTS = {
    "action_one_pressed",
    "action_one_hold",
    "action_two_pressed",
    "action_two_hold",
}

local SWAP_INPUTS = {
    quick_wield = "quick",
    wield_1 = "slot_primary",
    wield_2 = "slot_secondary",
    wield_3 = "slot_pocketable",
    wield_4 = "slot_pocketable_small",
    wield_5 = "slot_device",
    grenade_ability_pressed = "slot_grenade_ability",
}

local INPUT_KIND = {
    combat_ability_pressed = "ability",
    combat_ability_hold = "ability",
    sprint = "ability",
    sprinting = "ability",
    action_two_pressed = "special",
    weapon_extra_pressed = "special",
    weapon_extra_hold = "special",
    weapon_reload_pressed = "special",
}

for action_name in pairs(SWAP_INPUTS) do
    INPUT_KIND[action_name] = "swap"
end

local settings = {
    ability_intent_enabled = mod:get("ability_intent_enabled"),
    protect_active_ability_key = mod:get("protect_active_ability_key"),
    protect_active_ability_sprint = mod:get("protect_active_ability_sprint"),
    suppress_ability_hold = mod:get("suppress_ability_hold"),
    weapon_action_intent_enabled = mod:get("weapon_action_intent_enabled"),
    special_block_priority = mod:get("special_block_priority"),
    special_aim_priority = mod:get("special_aim_priority"),
    equipment_queue_enabled = mod:get("equipment_queue_enabled"),
    queue_limit = mod:get("queue_limit"),
    ability_trace_enabled = mod:get("ability_trace_enabled"),
    weapon_action_trace_enabled = mod:get("weapon_action_trace_enabled"),
    equipment_trace_enabled = mod:get("equipment_trace_enabled"),
}

local state = {
    in_hub = false,
    current_slot = "",
    previous_slot = "",
    pending = {},
    seen_inputs = {},
    swap_queue = {},
    weapon_action_component = nil,
    combat_ability_action_component = nil,
    reload_active_fallback = false,
    weapon_template = nil,
    force_staff_wielded = false,
    staff_attack_sample_t = -math.huge,
    staff_attack_requested = false,
    last_input_t = 0,
    ability_press_t = -math.huge,
    ability_guard_until = -math.huge,
    ability_request_open = false,
    ability_request_accepted = false,
}

local function now(input_service)
    if input_service and type(input_service._last_time) == "number" then
        return input_service._last_time
    end

    local time_manager = Managers and Managers.time
    return time_manager and time_manager:time("main") or 0
end

local function pressed(value)
    return value == true or type(value) == "number" and value > 0
end

local function is_local_owner(owner)
    return owner and owner.viewport_name == "player1"
end

local function is_local_extension(extension)
    return extension and is_local_owner(extension._player)
end

local function is_local_action_handler(handler)
    local unit_data = handler and handler._unit_data_extension
    return unit_data and is_local_owner(unit_data._player)
end

local function is_reload_action(action_name)
    return type(action_name) == "string" and string.find(action_name, "reload", 1, true) ~= nil
end

local function synchronize_reload_state(component)
    if component then
        state.weapon_action_component = component
    end

    local current = state.weapon_action_component and state.weapon_action_component.current_action_name
    return is_reload_action(current)
end

local function reload_in_progress()
    return state.reload_active_fallback or synchronize_reload_state()
end

local function ability_action_in_progress()
    local component = state.combat_ability_action_component
    local current = component and component.current_action_name

    return type(current) == "string" and current ~= "" and current ~= "none"
end

local function ability_is_active()
    return ability_action_in_progress() or state.current_slot == "slot_combat_ability"
end

local function refresh_force_staff()
    local weapon_template_api = WeaponTemplate
    local current_weapon_template = weapon_template_api and weapon_template_api.current_weapon_template
    local component = state.weapon_action_component

    if state.current_slot ~= "slot_secondary" or not component or type(current_weapon_template) ~= "function" then
        state.weapon_template = nil
        state.force_staff_wielded = false
        return false
    end

    local ok, template = pcall(current_weapon_template, component)

    if not ok or not template then
        state.weapon_template = nil
        state.force_staff_wielded = false
        return false
    end

    if template ~= state.weapon_template then
        local is_force_staff = false
        local keywords = template.keywords

        if type(keywords) == "table" then
            for i = 1, #keywords do
                if keywords[i] == "force_staff" then
                    is_force_staff = true
                    break
                end
            end
        end

        if not is_force_staff then
            local name = template.name or template.__data and template.__data.name
            is_force_staff = type(name) == "string" and (string.find(name, "forcestaff", 1, true) ~= nil or string.find(name, "force_staff", 1, true) ~= nil)
        end

        state.weapon_template = template
        state.force_staff_wielded = is_force_staff
    end

    return state.force_staff_wielded
end

local function staff_sprint_should_pause(original, input_service, t)
    if not refresh_force_staff() then
        return false
    end

    local current = state.weapon_action_component and state.weapon_action_component.current_action_name

    if type(current) == "string" and current ~= "none" then
        return true
    end

    if state.staff_attack_sample_t == t then
        return state.staff_attack_requested
    end

    state.staff_attack_sample_t = t
    state.staff_attack_requested = false

    for i = 1, #STAFF_ATTACK_INPUTS do
        if pressed(mod:physical_input(input_service, STAFF_ATTACK_INPUTS[i]))
            or pressed(original(input_service, STAFF_ATTACK_INPUTS[i])) then
            state.staff_attack_requested = true
            break
        end
    end

    return state.staff_attack_requested
end

local function refresh_hub_state()
    local game_mode = Managers and Managers.state and Managers.state.game_mode
    local name

    if game_mode and type(game_mode.game_mode_name) == "function" then
        local ok, result = pcall(game_mode.game_mode_name, game_mode)
        name = ok and result or nil
    elseif game_mode then
        name = game_mode.game_mode_name
    end

    state.in_hub = name == "hub"
end

local function debug_message(channel, message)
    local enabled = channel == "ability" and settings.ability_trace_enabled
        or channel == "special" and settings.weapon_action_trace_enabled
        or channel == "swap" and settings.equipment_trace_enabled

    if enabled then
        mod:echo(string.format("Automation [%s] %s", channel, message))
    end
end

local function clear_request(name)
    state.pending[name] = nil

    if name == "combat_ability_pressed" then
        state.ability_request_open = false
    end
end

local function set_request(name, t, duration, channel)
    local request = state.pending[name]

    if request then
        request.expires_at = t + duration
        request.next_pulse_at = t
    else
        state.pending[name] = {
            expires_at = t + duration,
            next_pulse_at = t,
        }
    end

    if
        channel == "ability" and settings.ability_trace_enabled
        or channel == "special" and settings.weapon_action_trace_enabled
        or channel == "swap" and settings.equipment_trace_enabled
    then
        debug_message(channel, "input stored: " .. name)
    end
end

local function request_pulse(name, t)
    local request = state.pending[name]

    if not request then
        return false
    end

    if t > request.expires_at then
        state.pending[name] = nil
        return false
    end

    if request.last_pulse_t == t then return true end
    if t < request.next_pulse_at then return false end
    request.last_pulse_t = t
    request.next_pulse_at = t + PULSE_INTERVAL
    return true
end

local function reset_ability_cycle()
    state.pending.combat_ability_pressed = nil
    state.ability_press_t = -math.huge
    state.ability_guard_until = -math.huge
    state.ability_request_open = false
    state.ability_request_accepted = false
end

local function begin_ability_request(t)
    state.ability_press_t = t
    state.ability_request_open = true
    state.ability_request_accepted = false
    set_request("combat_ability_pressed", t, ACTION_WINDOW, "ability")
end

local function accept_ability_request(t, message)
    if not state.ability_request_open then
        return
    end

    state.pending.combat_ability_pressed = nil
    state.ability_request_open = false
    state.ability_request_accepted = true
    state.ability_guard_until = math.max(state.ability_guard_until, t + ABILITY_ACCEPT_GUARD)
    debug_message("ability", message)
end

local function ability_request_pulse(t)
    local output = request_pulse("combat_ability_pressed", t)

    if not state.pending.combat_ability_pressed then
        state.ability_request_open = false
    end

    return output
end

local function ability_input_locked(t)
    if state.ability_request_open then
        return true
    end

    if state.ability_request_accepted then
        if t < state.ability_guard_until then
            return true
        end

        if settings.protect_active_ability_key and ability_is_active() then
            return true
        end

        state.ability_request_accepted = false
    end

    return settings.protect_active_ability_key and ability_is_active()
end

local function clear_swap_queue()
    for i = #state.swap_queue, 1, -1 do
        state.swap_queue[i] = nil
    end
end

local function queue_swap(action_name, slot_name, t)
    local limit = math.max(1, math.min(5, tonumber(settings.queue_limit) or 3))

    state.swap_queue[#state.swap_queue + 1] = {
        action_name = action_name,
        slot_name = slot_name,
        expires_at = t + SWAP_WINDOW,
        next_pulse_at = t,
    }

    while #state.swap_queue > limit do
        table.remove(state.swap_queue, 1)
    end

    debug_message("swap", "input stored: " .. action_name)
end

local function swap_pulse(action_name, t)
    while state.swap_queue[1] and t > state.swap_queue[1].expires_at do
        table.remove(state.swap_queue, 1)
    end

    local request = state.swap_queue[1]
    if not request or request.action_name ~= action_name then return false end
    if request.last_pulse_t == t then return true end
    if t < request.next_pulse_at then
        return false
    end

    request.last_pulse_t = t
    request.next_pulse_at = t + PULSE_INTERVAL
    return true
end

local function clear_completed_swap(slot_name)
    for i = #state.swap_queue, 1, -1 do
        local request = state.swap_queue[i]
        if request.slot_name == slot_name or request.slot_name == "quick" then
            table.remove(state.swap_queue, i)
        end
    end
end

local function reset_state()
    for name in pairs(state.seen_inputs) do state.seen_inputs[name] = nil end
    for name in pairs(state.pending) do
        state.pending[name] = nil
    end
    clear_swap_queue()
    state.current_slot = ""
    state.previous_slot = ""
    state.weapon_action_component = nil
    state.combat_ability_action_component = nil
    state.reload_active_fallback = false
    state.weapon_template = nil
    state.force_staff_wielded = false
    state.staff_attack_sample_t = -math.huge
    state.staff_attack_requested = false
    state.last_input_t = 0
    reset_ability_cycle()
end

local function update_wielded_slot(extension)
    local inventory = extension and extension._inventory_component
    local slot_name = inventory and inventory.wielded_slot

    if slot_name and slot_name ~= state.current_slot then
        state.previous_slot = state.current_slot
        state.current_slot = slot_name
        state.weapon_template = nil
        state.force_staff_wielded = false
        clear_completed_swap(slot_name)
    end
end

local function physical_press(service, name, t)
    if not pressed(mod:physical_input(service, name)) then return false end
    if state.seen_inputs[name] == t then return false end
    state.seen_inputs[name] = t
    return true
end

local function handle_ability_input(action_name, output, t, original, input_service)
    if not settings.ability_intent_enabled then
        return output
    end

    if action_name == "combat_ability_pressed" then
        if physical_press(input_service, action_name, t) then
            -- The game may query the same pressed edge more than once in one tick. Preserve that
            -- edge, but never turn a later press into a second request before the first is accepted.
            if state.ability_request_open then
                return t == state.ability_press_t and output or false
            end

            if ability_input_locked(t) then
                return false
            end

            begin_ability_request(t)

            return output
        end

        return output or ability_request_pulse(t)
    elseif action_name == "combat_ability_hold" then
        if settings.suppress_ability_hold and pressed(output) then
            return false
        end
    elseif action_name == "sprint" or action_name == "sprinting" then
        if pressed(output) and (mod:is_quelling() or reload_in_progress() or staff_sprint_should_pause(original, input_service, t)) then
            return false
        end

        if settings.protect_active_ability_sprint and ability_is_active() and pressed(output) then
            return false
        end
    end

    return output
end

local function handle_special_input(action_name, output, t, input_service)
    if not settings.weapon_action_intent_enabled then
        return output
    end

    if action_name == "action_two_pressed" and pressed(output) then
        local cancel_for_melee = state.current_slot == "slot_primary" and settings.special_block_priority
        local cancel_for_ranged = state.current_slot == "slot_secondary" and settings.special_aim_priority

        if cancel_for_melee or cancel_for_ranged then
            clear_request("weapon_extra_pressed")
        end

        return output
    end

    if action_name == "weapon_extra_pressed" or action_name == "weapon_reload_pressed" then
        if physical_press(input_service, action_name, t) then
            set_request(action_name, t, ACTION_WINDOW, "special")
        end

        return output or request_pulse(action_name, t)
    elseif action_name == "weapon_extra_hold" then
        local request = state.pending.weapon_extra_pressed
        if request and t <= request.expires_at then
            return output or true
        elseif request then
            clear_request("weapon_extra_pressed")
        end
    end

    return output
end

local function handle_swap_input(action_name, output, t, input_service)
    if not settings.equipment_queue_enabled then
        return output
    end

    local slot_name = SWAP_INPUTS[action_name]
    if not slot_name then
        return output
    end

    -- Blitz can consume a knife/grenade immediately: retrying it can empty the inventory.
    -- Automation owns optional held repetition. Never store or replay this command here.
    if action_name == "grenade_ability_pressed" then
        for i = #state.swap_queue, 1, -1 do
            if state.swap_queue[i].action_name == action_name then table.remove(state.swap_queue, i) end
        end
        return output
    end

    if slot_name == state.current_slot then return output end
    if physical_press(input_service, action_name, t) then
        queue_swap(action_name, slot_name, t)
    end

    return output or swap_pulse(action_name, t)
end

local function input_hook(original, input_service, action_name)
    local output = original(input_service, action_name)

    if state.in_hub or input_service.type ~= "Ingame" then
        return output
    end

    local input_kind = INPUT_KIND[action_name]

    if not input_kind then
        return output
    end

    local t = now(input_service)
    state.last_input_t = t

    if input_kind == "ability" then
        return handle_ability_input(action_name, output, t, original, input_service)
    elseif input_kind == "special" then
        return handle_special_input(action_name, output, t, input_service)
    end

    return handle_swap_input(action_name, output, t, input_service)
end

local runtime = mod._msf_runtime or {}
mod._msf_runtime = runtime
runtime.ability_pending = function()
    local request=state.pending.combat_ability_pressed
    return state.ability_request_open and request~=nil and now()<=request.expires_at
end
runtime.manual_control_pending=function()
    local t=math.max(now(),state.last_input_t)
    if runtime.ability_pending() or t<state.ability_guard_until then return true end
    for _,request in ipairs(state.swap_queue) do if t<=request.expires_at then return true end end
    return false
end
runtime.cancel_recovery = function(action_name)
    if action_name == "combat_ability_pressed" then
        reset_ability_cycle()
    else
        clear_request(action_name)
    end
end

mod.on_setting_changed = function(setting_id)
    if settings[setting_id] ~= nil then
        settings[setting_id] = mod:get(setting_id)
    end

    if setting_id == "ability_intent_enabled" and not settings.ability_intent_enabled then
        reset_ability_cycle()
    elseif setting_id == "weapon_action_intent_enabled" and not settings.weapon_action_intent_enabled then
        clear_request("weapon_extra_pressed")
        clear_request("weapon_reload_pressed")
    elseif setting_id == "equipment_queue_enabled" and not settings.equipment_queue_enabled then
        clear_swap_queue()
    end
end

mod.on_game_state_changed = function()
    reset_state()
    refresh_hub_state()
end

mod.on_all_mods_loaded = function()
    refresh_hub_state()
end

mod.on_disabled = function()
    reset_state()
end

mod:hook_safe("GameplayStateRun", "on_enter", reset_state)
mod:hook_safe("GameplayStateRun", "on_exit", reset_state)

mod:hook_safe("PlayerUnitDataExtension", "init", function(extension)
    if is_local_extension(extension) then
        state.weapon_action_component = nil
        state.combat_ability_action_component = nil
        state.reload_active_fallback = false
        state.weapon_template = nil
        state.force_staff_wielded = false
        synchronize_reload_state(extension:read_component("weapon_action"))
        state.combat_ability_action_component = extension:read_component("combat_ability_action")
    end
end)

mod:hook_safe("PlayerUnitDataExtension", "destroy", function(extension)
    if is_local_extension(extension) then
        state.weapon_action_component = nil
        state.combat_ability_action_component = nil
        state.reload_active_fallback = false
        state.weapon_template = nil
        state.force_staff_wielded = false
    end
end)

mod:hook_safe("PlayerUnitAbilityExtension", "consume_ability_charge", function(extension, ability_type)
    if is_local_extension(extension) and ability_type == "combat_ability" then
        accept_ability_request(math.max(now(), state.last_input_t), "game consumed one ability charge")
    end
end)

local function weapon_update(extension)
    if is_local_extension(extension) then
        update_wielded_slot(extension)
        local unit = extension._unit or extension._player and extension._player.player_unit
        local data = unit and ScriptUnit.has_extension(unit, "unit_data_system")
        if data then
            if not state.weapon_action_component then
                state.weapon_action_component = data:read_component("weapon_action")
            end
            if not state.combat_ability_action_component then
                state.combat_ability_action_component = data:read_component("combat_ability_action")
            end
        end
    end
end

mod.context_refresh = weapon_update
mod:hook_safe("PlayerUnitWeaponExtension", "fixed_update", weapon_update)
mod:hook_safe("PlayerUnitWeaponExtension", "on_slot_wielded", weapon_update)
mod:hook_safe("PlayerUnitWeaponExtension", "server_correction_occurred", weapon_update)

mod:hook_safe(
    "ActionHandler",
    "start_action",
    function(handler, id, action_objects, action_name, action_params, action_settings, used_input)
        if not is_local_action_handler(handler) then
            return
        end

        if id == "combat_ability_action" then
            accept_ability_request(math.max(now(), state.last_input_t), "game started ability action")
            return
        end

        if type(used_input) ~= "string" then
            return
        end

        if used_input == "combat_ability_pressed" then
            accept_ability_request(math.max(now(), state.last_input_t), "game started ability action")
        elseif string.find(used_input, "weapon_extra", 1, true) then
            clear_request("weapon_extra_pressed")
            debug_message("special", "game accepted special action")
        elseif string.find(used_input, "weapon_reload", 1, true) then
            state.reload_active_fallback = true

            local handler_data = handler._registered_components and handler._registered_components[id]
            synchronize_reload_state(handler_data and handler_data.component)
            clear_request("weapon_reload_pressed")
            debug_message("special", "game accepted reload")
        end
    end
)

mod:hook_safe("ActionHandler", "_finish_action", function(handler, handler_data)
    if not is_local_action_handler(handler) or not handler_data or handler_data.id ~= "weapon_action" then
        return
    end

    state.reload_active_fallback = false
    state.reload_active_fallback = synchronize_reload_state(handler_data.component)
end)

mod:hook_safe("ActionHandler", "server_correction_occurred", function(handler, id)
    if not is_local_action_handler(handler) or id ~= "weapon_action" then
        return
    end

    local handler_data = handler._registered_components and handler._registered_components[id]
    state.reload_active_fallback = synchronize_reload_state(handler_data and handler_data.component)
end)

mod:hook("InputService", "_get", input_hook)

if CLASS and CLASS.InputService and rawget(CLASS.InputService, "_get_simulate") then
    mod:hook("InputService", "_get_simulate", input_hook)
end

end
