-- Conservative client-side ledge input guard.
-- It never moves the player, changes collision, or overrides server authority.
-- Any missing API, unknown state, or failed raycast results in allowing the input.

local mod = get_mod("MeSecurumFacio")

local DASH_ABILITIES = {
    zealot_targeted_dash = true,
    zealot_targeted_dash_improved = true,
    zealot_targeted_dash_improved_double = true,
    ogryn_charge = true,
    ogryn_charge_increased_distance = true,
    adamant_charge = true,
}

local SAFE_START_STATES = {
    walking = true,
    sprinting = true,
}

local DOWN = Vector3(0, 0, -1)
local UP = Vector3(0, 0, 1)
local COLLISION_FILTER = "filter_interactable_line_of_sight_marker_check"
local WARNING_COOLDOWN = 0.75

local settings = {
    edge_guard_enabled = mod:get("edge_guard_enabled"),
    edge_guard_jump = mod:get("edge_guard_jump"),
    edge_guard_dodge = mod:get("edge_guard_dodge"),
    edge_guard_dash = mod:get("edge_guard_dash"),
    edge_probe_distance = mod:get("edge_probe_distance"),
    dash_edge_probe_distance = mod:get("dash_edge_probe_distance"),
    unsafe_drop_depth = mod:get("unsafe_drop_depth"),
    edge_warning_message = mod:get("edge_warning_message"),
    edge_trace_enabled = mod:get("edge_trace_enabled"),
}

local last_warning_t = -math.huge

local function is_pressed(value)
    return value == true or type(value) == "number" and value > 0
end

local function local_player_unit()
    local player_manager = Managers and Managers.player

    if not player_manager then
        return nil
    end

    local player = player_manager.local_player_safe and player_manager:local_player_safe(1)
        or player_manager:local_player(1)
    local unit = player and player.player_unit

    return unit and Unit.alive(unit) and unit or nil
end

local function player_position(unit)
    local position_lookup = rawget(_G, "POSITION_LOOKUP")
    local position = position_lookup and position_lookup[unit]

    if position then
        return position
    end

    local ok, world_position = pcall(Unit.world_position, unit, 1)
    return ok and world_position or nil
end

local function character_state(unit)
    local ok, state_name = pcall(function()
        local extension = ScriptUnit.has_extension(unit, "unit_data_system")
        local component = extension and extension:read_component("character_state")
        return component and component.state_name
    end)

    return ok and state_name or nil
end

local function equipped_dash_ability(unit)
    local ok, ability_name = pcall(function()
        local extension = ScriptUnit.has_extension(unit, "ability_system")
        local abilities = extension and extension._equipped_abilities
        local combat_ability = abilities and abilities.combat_ability
        return combat_ability and combat_ability.name
    end)

    return ok and DASH_ABILITIES[ability_name] or false
end

local function physics_world()
    local ok, result = pcall(function()
        local world_manager = Managers and Managers.world
        local level_world = world_manager and world_manager:world("level_world")
        return level_world and World.physics_world(level_world)
    end)

    return ok and result or nil
end

local function movement_direction(func, input_service, unit)
    local forward_input = tonumber(func(input_service, "move_forward")) or 0
    local backward_input = tonumber(func(input_service, "move_backward")) or 0
    local right_input = tonumber(func(input_service, "move_right")) or 0
    local left_input = tonumber(func(input_service, "move_left")) or 0
    local ok, direction = pcall(function()
        local rotation = Unit.world_rotation(unit, 1)
        local forward = Vector3.flat(Quaternion.forward(rotation))
        local right = Vector3.flat(Quaternion.right(rotation))
        local combined = forward * (forward_input - backward_input) + right * (right_input - left_input)
        local length = Vector3.length(combined)

        if length < 0.1 then
            return nil
        end

        return Vector3.normalize(combined)
    end)

    return ok and direction or nil
end

local function ground_hit(world, position, drop_distance)
    local ok, hit = pcall(
        PhysicsWorld.raycast,
        world,
        position + UP * 0.75,
        DOWN,
        drop_distance + 0.75,
        "closest",
        "collision_filter",
        COLLISION_FILTER
    )

    if not ok then
        return nil
    end

    return hit and true or false
end

local function has_landing_support(world, origin, direction, probe_distance, drop_distance)
    -- Validate the raycast/filter at the current position first. If it cannot see the
    -- floor underneath the player, the guard deliberately allows the input.
    if ground_hit(world, origin, 1.5) ~= true then
        return nil
    end

    local candidate = origin + direction * probe_distance
    local lateral = Vector3.normalize(Vector3.cross(direction, UP))
    local resolved = false
    local hit = ground_hit(world, candidate, drop_distance)

    if hit == true then
        return true
    elseif hit ~= nil then
        resolved = true
    end

    hit = ground_hit(world, candidate - direction * 0.35, drop_distance)
    if hit == true then
        return true
    elseif hit ~= nil then
        resolved = true
    end

    hit = ground_hit(world, candidate + lateral * 0.30, drop_distance)
    if hit == true then
        return true
    elseif hit ~= nil then
        resolved = true
    end

    hit = ground_hit(world, candidate - lateral * 0.30, drop_distance)
    if hit == true then
        return true
    elseif hit ~= nil then
        resolved = true
    end

    if resolved then
        return false
    end

    return nil
end

local function guard_kind(action_name)
    if action_name == "jump" and settings.edge_guard_jump then
        return "jump"
    elseif action_name == "dodge" and settings.edge_guard_dodge then
        return "dodge"
    elseif action_name == "combat_ability_pressed" and settings.edge_guard_dash then
        return "dash"
    end
end

local function should_block(func, input_service, kind, unit)
    if not SAFE_START_STATES[character_state(unit)] then
        return false
    end

    local direction = movement_direction(func, input_service, unit)

    if not direction then
        return false
    end

    local world = physics_world()
    local origin = world and player_position(unit)

    if not origin then
        return false
    end

    local probe_distance = kind == "dash" and settings.dash_edge_probe_distance or settings.edge_probe_distance
    local support = has_landing_support(world, origin, direction, probe_distance, settings.unsafe_drop_depth)

    return support == false, kind
end

local function notify_blocked(kind, input_service)
    if not settings.edge_warning_message then
        return
    end

    local t = input_service._last_time or 0

    if t - last_warning_t < WARNING_COOLDOWN then
        return
    end

    last_warning_t = t
    mod:echo(mod:msf_localize("ledge_blocked_" .. kind))
end

local function input_hook(func, input_service, action_name)
    local out = func(input_service, action_name)

    if not is_pressed(out) or not settings.edge_guard_enabled or input_service.type ~= "Ingame" then
        return out
    end

    local kind = guard_kind(action_name)

    if not kind then
        return out
    end

    local unit = local_player_unit()

    if not unit or kind == "dash" and not equipped_dash_ability(unit) then
        return out
    end

    local ok, blocked = pcall(should_block, func, input_service, kind, unit)

    if not ok then
        if settings.edge_trace_enabled then
            mod:warning("Ledge guard failed open for '%s': %s", tostring(action_name), tostring(blocked))
        end

        return out
    end

    if blocked then
        local runtime = mod._msf_runtime
        if runtime and runtime.cancel_recovery then
            runtime.cancel_recovery(action_name)
        end

        notify_blocked(kind, input_service)
        return false
    end

    return out
end

mod.on_setting_changed = function(setting_id)
    if settings[setting_id] ~= nil then
        settings[setting_id] = mod:get(setting_id)
    end
end

mod:hook("InputService", "_get", input_hook)

if CLASS and CLASS.InputService and rawget(CLASS.InputService, "_get_simulate") then
    mod:hook("InputService", "_get_simulate", input_hook)
end
