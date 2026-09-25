-- Me Securum Facio movement flow.
-- Resolves movement intentions at the input boundary without changing game files or account settings.

local mod = get_mod("MeSecurumFacio")

local SLIDE_WINDOW = 0.42
local REPEAT_DODGE_INTERVAL = 0.18
local STAMINA_RECOVERY_PAUSE = 0.35
local STAMINA_COST_MULTIPLIER = 0.30
local STAMINA_EXTENSION_NAME = "stamina_system"

local settings = {
    movement_flow_enabled = mod:get("movement_flow_enabled"),
    movement_trace_enabled = mod:get("movement_trace_enabled"),
    continuous_sprint_flow = mod:get("continuous_sprint_flow"),
    sprint_forward_auto = mod:get("sprint_forward_auto"),
    sprint_key_toggle = mod:get("sprint_key_toggle"),
    sprint_key_hold = mod:get("sprint_key_hold"),
    sprint_unless_held = mod:get("sprint_unless_held"),
    directional_jump_guard = mod:get("directional_jump_guard"),
    allow_sprint_dodge = mod:get("allow_sprint_dodge"),
    dodge_slide_assist = mod:get("dodge_slide_assist"),
    dodge_hold_slide = mod:get("dodge_hold_slide"),
    repeat_dodge_while_held = mod:get("repeat_dodge_while_held"),
    smart_crouch_toggle = mod:get("smart_crouch_toggle"),
    sprint_slide_assist = mod:get("sprint_slide_assist"),
    airborne_vault_assist = mod:get("airborne_vault_assist"),
    sprint_recovery_pause = mod:get("sprint_recovery_pause"),
}

local state = {
    character_state = "",
    previous_character_state = "",
    move_forward = 0,
    move_backward = 0,
    move_left = 0,
    move_right = 0,
    sprint_intent = false,
    sprint_was_pressed = false,
    sprint_sample_t = -math.huge,
    sprint_held = false,
    dodge_held = false,
    dodge_was_pressed = false,
    last_dodge_press_t = -math.huge,
    next_dodge_at = 0,
    slide_until = 0,
    crouch_latched = false,
    crouch_was_pressed = false,
    stamina_pause_until = 0,
    transition_id = 0,
    recovery_transition_id = -1,
    stamina_unit = nil,
    stamina_extension = nil,
}

local stamina_hooked_extensions = setmetatable({}, { __mode = "k" })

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

local function movement_active(input_service)
    return settings.movement_flow_enabled and input_service and input_service.type == "Ingame"
end

local function is_local_state_machine(machine)
    local unit_data = machine and machine._unit_data_extension
    local player = unit_data and unit_data._player
    return player and player.viewport_name == "player1"
end

local function moving_forward()
    return state.move_forward > 0 and state.move_backward <= 0
end

local function dodge_direction_active()
    return state.move_backward > 0 or state.move_left > 0 or state.move_right > 0
end

local function sprinting()
    return state.character_state == "sprinting" or state.character_state == "sprint_jumping"
end

local function airborne()
    return state.character_state == "jumping"
        or state.character_state == "falling"
        or state.character_state == "ledge_hanging"
end

local function debug_message(message)
    if settings.movement_trace_enabled then
        mod:echo("MSF [movement] " .. message)
    end
end

local function reset_state()
    state.character_state = ""
    state.previous_character_state = ""
    state.move_forward = 0
    state.move_backward = 0
    state.move_left = 0
    state.move_right = 0
    state.sprint_intent = false
    state.sprint_was_pressed = false
    state.sprint_sample_t = -math.huge
    state.sprint_held = false
    state.dodge_held = false
    state.dodge_was_pressed = false
    state.last_dodge_press_t = -math.huge
    state.next_dodge_at = 0
    state.slide_until = 0
    state.crouch_latched = false
    state.crouch_was_pressed = false
    state.stamina_pause_until = 0
    state.transition_id = 0
    state.recovery_transition_id = -1
    state.stamina_unit = nil
    state.stamina_extension = nil
end

local function remember_direction(action_name, output)
    local value = pressed(output) and (type(output) == "number" and output or 1) or 0

    if action_name == "move_forward" then
        state.move_forward = value
    elseif action_name == "move_backward" then
        state.move_backward = value
    elseif action_name == "move_left" then
        state.move_left = value
    elseif action_name == "move_right" then
        state.move_right = value
    end
end

local function resolve_sprint(action_name, output, t)
    if not settings.continuous_sprint_flow or action_name ~= "sprint" and action_name ~= "sprinting" then
        return output
    end

    local raw_pressed = output
    local rising_edge = raw_pressed and not state.sprint_was_pressed

    if settings.sprint_forward_auto then
        state.sprint_intent = moving_forward()
    elseif settings.sprint_key_toggle then
        if rising_edge then
            state.sprint_intent = not state.sprint_intent
        end
    elseif settings.sprint_key_hold then
        state.sprint_intent = raw_pressed
    elseif settings.sprint_unless_held then
        state.sprint_intent = moving_forward() and not raw_pressed
    else
        if rising_edge then
            state.sprint_intent = true
        elseif not moving_forward() then
            state.sprint_intent = false
        end
    end

    state.sprint_was_pressed = raw_pressed

    if
        settings.sprint_recovery_pause
        and state.previous_character_state == "sprinting"
        and state.character_state == "walking"
        and state.sprint_intent
        and state.recovery_transition_id ~= state.transition_id
    then
        state.stamina_pause_until = t + STAMINA_RECOVERY_PAUSE
        state.recovery_transition_id = state.transition_id
        debug_message("brief sprint recovery pause")
    end

    return state.sprint_intent and t >= state.stamina_pause_until
end

local function resolve_dodge(action_name, output, t)
    if action_name == "dodge_hold" then
        state.dodge_held = pressed(output)
        return output
    end

    if action_name ~= "dodge" then
        return output
    end

    local raw_pressed = pressed(output)
    local rising_edge = raw_pressed and not state.dodge_was_pressed
    local previous_dodge_press_t = state.last_dodge_press_t
    local resolved = raw_pressed

    if rising_edge then
        state.last_dodge_press_t = t
    end

    if settings.repeat_dodge_while_held and state.dodge_held and t >= state.next_dodge_at then
        resolved = true
        state.next_dodge_at = t + REPEAT_DODGE_INTERVAL
    end

    if settings.allow_sprint_dodge and sprinting() and dodge_direction_active() then
        resolved = resolved or state.dodge_held
    end

    if rising_edge and settings.sprint_slide_assist and sprinting() and moving_forward() then
        state.slide_until = t + SLIDE_WINDOW
    elseif rising_edge and settings.dodge_slide_assist and t - previous_dodge_press_t <= SLIDE_WINDOW then
        state.slide_until = t + SLIDE_WINDOW
    elseif settings.dodge_hold_slide and state.dodge_held and state.character_state == "dodging" then
        state.slide_until = math.max(state.slide_until, t + SLIDE_WINDOW)
    end

    state.dodge_was_pressed = raw_pressed
    return resolved
end

local function resolve_crouch(action_name, output, t)
    if action_name ~= "crouch" and action_name ~= "crouching" then
        return output
    end

    if t < state.slide_until then
        return true
    end

    if not settings.smart_crouch_toggle then
        return output
    end

    local raw_pressed = pressed(output)
    if action_name == "crouch" and raw_pressed and not state.crouch_was_pressed then
        state.crouch_latched = not state.crouch_latched
    end

    if action_name == "crouch" then
        state.crouch_was_pressed = raw_pressed
    end

    if sprinting() then
        state.crouch_latched = false
    end

    return state.crouch_latched
end

local function input_hook(original, input_service, action_name)
    local output = original(input_service, action_name)

    if not movement_active(input_service) then
        return output
    end

    if
        action_name == "move_forward"
        or action_name == "move_backward"
        or action_name == "move_left"
        or action_name == "move_right"
    then
        remember_direction(action_name, output)

        if action_name == "move_forward" then
            state.dodge_held = pressed(original(input_service, "msf_dodge_held"))
        end

        return output
    elseif action_name == "jump" then
        if
            settings.directional_jump_guard
            and dodge_direction_active()
            and pressed(original(input_service, "dodge"))
        then
            return false
        end

        return output
    elseif action_name == "jump_held" then
        return settings.airborne_vault_assist and airborne() or output
    elseif action_name == "sprint" or action_name == "sprinting" then
        local t = now(input_service)

        if state.sprint_sample_t ~= t then
            state.sprint_sample_t = t
            state.sprint_held = pressed(original(input_service, "msf_sprint_held"))
        end

        return resolve_sprint(action_name, state.sprint_held, t)
    elseif action_name == "dodge" or action_name == "dodge_hold" then
        return resolve_dodge(action_name, output, now(input_service))
    elseif action_name == "crouch" or action_name == "crouching" then
        return resolve_crouch(action_name, output, now(input_service))
    end

    return output
end

local function update_character_state(machine, state_name)
    if not is_local_state_machine(machine) or type(state_name) ~= "string" then
        return
    end

    if state.character_state ~= state_name then
        state.previous_character_state = state.character_state
        state.character_state = state_name
        state.transition_id = state.transition_id + 1
        debug_message("state: " .. state_name)
    end
end

mod.on_setting_changed = function(setting_id)
    if settings[setting_id] ~= nil then
        settings[setting_id] = mod:get(setting_id)
    end

    if setting_id == "movement_flow_enabled" and not settings.movement_flow_enabled then
        reset_state()
    end
end

mod.on_disabled = reset_state

mod:hook_safe("GameplayStateRun", "on_enter", reset_state)
mod:hook_safe("GameplayStateRun", "on_exit", reset_state)

mod:hook_safe("CharacterStateMachine", "_change_state", function(machine, unit, dt, t, next_state)
    update_character_state(machine, next_state)
end)

mod:hook_safe("CharacterStateMachine", "server_correction_occurred", function(machine)
    local ok, corrected_state = pcall(machine.current_state_name, machine)
    if ok then
        update_character_state(machine, corrected_state)
    end
end)

local function stamina_cost_hook(original, extension, amount, ...)
    if type(amount) == "number" and amount > 0 then
        amount = amount * STAMINA_COST_MULTIPLIER
    end

    return original(extension, amount, ...)
end

-- The game's live stamina object is discovered from the local player's registered extension.
-- Hooking that concrete instance avoids relying on a global class name that is not exported by
-- every Darktide build and guarantees that remote players are never affected.
local function ensure_local_stamina_hook(weapon_extension)
    local player = weapon_extension and weapon_extension._player

    if not player or player.viewport_name ~= "player1" then
        return
    end

    local unit = player.player_unit

    if not unit or not Unit.alive(unit) then
        return
    end

    if state.stamina_unit ~= unit then
        state.stamina_unit = unit
        state.stamina_extension = nil
    elseif state.stamina_extension and stamina_hooked_extensions[state.stamina_extension] then
        return
    end

    local extension = ScriptUnit.has_extension(unit, STAMINA_EXTENSION_NAME)

    if not extension or stamina_hooked_extensions[extension] then
        state.stamina_extension = extension
        return
    end

    if type(extension.consume_stamina) ~= "function" then
        return
    end

    mod:hook(extension, "consume_stamina", stamina_cost_hook)
    stamina_hooked_extensions[extension] = true
    state.stamina_extension = extension
    mod:info("Local stamina management connected to the runtime extension.")
end

mod:hook_safe("PlayerUnitWeaponExtension", "fixed_update", ensure_local_stamina_hook)

mod:hook_require("scripts/settings/input/default_ingame_input_settings", function(input_settings)
    local aliases = input_settings and input_settings.settings
    if aliases then
        if not aliases.msf_dodge_held then
            aliases.msf_dodge_held = {
                key_alias = "dodge",
                type = "held",
            }
        end

        if not aliases.msf_sprint_held then
            aliases.msf_sprint_held = {
                key_alias = "sprint",
                type = "held",
            }
        end
    end
end)

mod:hook("InputService", "_get", input_hook)

if CLASS and CLASS.InputService and rawget(CLASS.InputService, "_get_simulate") then
    mod:hook("InputService", "_get_simulate", input_hook)
end
