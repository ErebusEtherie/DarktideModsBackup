local mod = get_mod("no_more_camera_shake")
local BaseCamera = require("scripts/managers/camera/cameras/base_camera")
local FirstPersonAnimationCamera = require("scripts/managers/camera/cameras/first_person_animation_camera")
local CameraShakeEvent = require("scripts/managers/camera/camera_shake_event")

mod:hook(FirstPersonAnimationCamera, "update", function(_, self, dt, position, rotation, data)
    BaseCamera.update(self, dt, position, rotation, data)
end)

mod:hook(CameraShakeEvent, "update", function(_, self)
    self._is_done = true
end)

mod:hook("CameraManager", "_update_camera_properties", function(func, self, camera, shadow_cull_camera, camera_nodes, camera_data, viewport_name)
    if camera_data.vertical_fov and self._current_trees[viewport_name] == "first_person" then
        camera_data.vertical_fov = self._node_trees[viewport_name].first_person.root_node:default_fov()
    end

    return func(self, camera, shadow_cull_camera, camera_nodes, camera_data, viewport_name)
end)

local Recoil = require("scripts/utilities/recoil")
local state
local two_pi = 2 * math.pi
local supported_weapons = {
    arc_rifle_p1_m1 = true,
    autogun_p1_m1 = "sight",
    autogun_p1_m2 = "sight",
    autogun_p1_m3 = "sight",
    autogun_p2_m1 = true,
    autogun_p2_m2 = true,
    autogun_p2_m3 = true,
    autogun_p3_m1 = "sight",
    autogun_p3_m2 = "sight",
    autogun_p3_m3 = true,
    dual_autopistols_p1_m1 = true,
    dual_stubpistols_p1_m1 = true,
    autopistol_p1_m1 = true,
    boltpistol_p1_m1 = "sight",
    boltpistol_p1_m2 = "sight",
    galvanic_rifle_p1_m1 = "sight",
    lasgun_p1_m1 = "sight",
    lasgun_p1_m2 = "sight",
    lasgun_p1_m3 = "sight",
    lasgun_p2_m1 = "sight",
    lasgun_p2_m2 = "sight",
    lasgun_p2_m3 = "sight",
    lasgun_p3_m1 = "sight",
    lasgun_p3_m2 = "sight",
    lasgun_p3_m3 = "sight",
    laspistol_p1_m1 = "sight",
    laspistol_p1_m3 = "sight",
    needlepistol_p1_m1 = "sight",
    needlepistol_p1_m2 = "sight",
    ogryn_heavystubber_p1_m1 = true,
    ogryn_heavystubber_p1_m2 = true,
    ogryn_heavystubber_p1_m3 = true,
    ogryn_heavystubber_p2_m1 = true,
    ogryn_heavystubber_p2_m2 = true,
    ogryn_heavystubber_p2_m3 = true,
    bolter_p1_m1 = "sight",
    bolter_p1_m2 = "sight",
    ogryn_rippergun_p1_m1 = true,
    ogryn_rippergun_p1_m2 = true,
    ogryn_rippergun_p1_m3 = true,
    ogryn_thumper_p1_m1 = true,
    ogryn_thumper_p1_m3 = true,
    phosphor_pistol_p1_m1 = "sight",
    plasmagun_p1_m1 = true,
    plasmagun_p1_m2 = true,
    shotgun_p1_m1 = "sight",
    shotgun_p1_m2 = "sight",
    shotgun_p1_m3 = "sight",
    shotgun_p2_m1 = true,
    shotgun_p2_m3 = true,
    shotgun_p3_m1 = true,
    shotgun_p4_m1 = true,
    shotgun_p4_m2 = true,
    shotpistol_shield_p1_m1 = true,
    stubrevolver_p1_m1 = "sight",
    stubrevolver_p1_m2 = true,
}

local function signed_angle(angle)
    return (angle + math.pi) % two_pi - math.pi
end

local function compensated_direction(orientation, yaw, pitch, roll)
    local recoil = orientation._recoil_component

    if recoil.pitch_offset == 0 and recoil.yaw_offset == 0 then
        return yaw, pitch
    end

    local template = orientation._weapon_extension:recoil_template()
    local movement = orientation._movement_state_component
    local locomotion = orientation._locomotion_component
    local inair = orientation._inair_state_component
    local camera_pitch, camera_yaw = Recoil.first_person_offset(template, recoil, movement, locomotion, inair)
    local rotation = Recoil.apply_weapon_recoil_rotation(template, recoil, movement, locomotion, inair, Quaternion.from_yaw_pitch_roll(0, 0, roll))
    local offset = Quaternion.forward(rotation)
    local length = math.max(math.sqrt(offset.y * offset.y + offset.z * offset.z), 0.000001)
    local camera_target = math.asin(math.clamp(math.sin(pitch) / length, -1, 1)) - math.atan2(offset.z, offset.y)
    local compensated_pitch = math.clamp(camera_target - camera_pitch, orientation._min_pitch, orientation._max_pitch)
    local retained_camera_pitch = compensated_pitch + camera_pitch
    local forward_y = offset.y * math.cos(retained_camera_pitch) - offset.z * math.sin(retained_camera_pitch)
    local compensated_yaw = yaw - math.atan2(-offset.x, forward_y) - camera_yaw

    return compensated_yaw, compensated_pitch
end

local function normal_orientation(game)
    local player = Managers.player and Managers.player:local_player(1)
    local unit = player and player.player_unit
    local orientation = game._default_player_orientation

    if player ~= game._player or not unit or not ALIVE[unit]
        or game._player_unit ~= unit or not orientation
        or game:_player_orientation_class() ~= orientation then
        return
    end

    return orientation
end

mod:hook(Recoil, "recoil_movement_state_settings", function(func, template, movement, locomotion, inair)
    local settings = func(template, movement, locomotion, inair)
    local current = state

    if not settings or settings.camera_recoil_percentage == 1 or not current
        or movement ~= current.orientation._movement_state_component
        or locomotion ~= current.orientation._locomotion_component
        or not current.orientation._alternate_fire_component.is_active
        or normal_orientation(current.game) ~= current.orientation
        or not current.game:_input_active() then
        return settings
    end

    local weapon = current.orientation._weapon_extension
    local weapon_template = weapon:weapon_template()

    if not weapon_template or supported_weapons[weapon_template.name] ~= "sight" then
        return settings
    end

    local first_person = ScriptUnit.has_extension(current.unit, "first_person_system")
    local action = weapon:running_action_settings()

    if not first_person or not first_person:is_in_first_person_mode()
        or not first_person:wants_first_person_camera() or not first_person:is_camera_follow_target()
        or action and (action.block_first_person_rotation or action.kind == "inspect") then
        return settings
    end

    if current.recoil_settings_source ~= settings then
        current.recoil_settings_source = settings
        current.recoil_settings = setmetatable({camera_recoil_percentage = 1}, {__index = settings})
    end

    return current.recoil_settings
end)

local function clear(restore)
    local previous = state
    state = nil

    if not restore or not previous or previous.player.player_unit ~= previous.unit
        or normal_orientation(previous.game) ~= previous.orientation then
        return
    end

    local orientation = previous.player:get_orientation()
    local bounds = previous.orientation
    local pitch = math.clamp(signed_angle(orientation.pitch) - previous.applied_pitch, bounds._min_pitch, bounds._max_pitch)

    previous.player:set_orientation(orientation.yaw - previous.applied_yaw, pitch, orientation.roll)
end

mod:hook("HumanGameplay", "fixed_update", function(func, self, dt, t, frame)
    local player = Managers.player and Managers.player:local_player(1)

    if not player or self._player ~= player then
        return func(self, dt, t, frame)
    end

    local unit = player.player_unit
    local orientation = normal_orientation(self)

    if state and (state.game ~= self or state.unit ~= unit or state.orientation ~= orientation) then
        clear(false)
    end

    local weapon = orientation and orientation._weapon_extension
    local template = weapon and weapon:weapon_template()
    local name = template and template.name
    local mode = supported_weapons[name]
    local first_person = mode and ScriptUnit.has_extension(unit, "first_person_system")
    local action = mode and weapon:running_action_settings()
    local active = orientation and mode and self:_input_active()
        and first_person and first_person:is_in_first_person_mode()
        and first_person:wants_first_person_camera() and first_person:is_camera_follow_target()
        and not (action and (action.block_first_person_rotation or action.kind == "inspect"))

    if not active then
        clear(true)
        return func(self, dt, t, frame)
    end

    if dt <= 0 or state and frame <= state.frame then
        return func(self, dt, t, frame)
    end

    if not state then
        state = {
            game = self,
            player = player,
            unit = unit,
            orientation = orientation,
            applied_pitch = 0,
            applied_yaw = 0,
        }
    end

    local current = player:get_orientation()
    local base_pitch = math.clamp(signed_angle(current.pitch) - state.applied_pitch, orientation._min_pitch, orientation._max_pitch)
    local base_yaw = current.yaw - state.applied_yaw
    local yaw, pitch = compensated_direction(orientation, base_yaw, base_pitch, current.roll)

    player:set_orientation(yaw, pitch, current.roll)
    state.applied_pitch = pitch - base_pitch
    state.applied_yaw = signed_angle(yaw - base_yaw)
    state.frame = frame

    return func(self, dt, t, frame)
end)

mod:hook("CameraHandler", "_camera_root_orientation", function(func, self, player_orientation)
    local yaw, pitch, roll = func(self, player_orientation)
    local previous = state

    if not previous or self._player ~= previous.player
        or self._camera_follow_unit ~= previous.unit or self:is_observing()
        or player_orientation ~= previous.orientation
        or normal_orientation(previous.game) ~= player_orientation
        or not previous.game:_input_active() then
        return yaw, pitch, roll
    end

    local weapon = player_orientation._weapon_extension
    local template = weapon:weapon_template()
    local mode = template and supported_weapons[template.name]

    if not mode then
        return yaw, pitch, roll
    end

    local first_person = ScriptUnit.has_extension(previous.unit, "first_person_system")
    local action = weapon:running_action_settings()

    if not first_person or not first_person:is_in_first_person_mode()
        or not first_person:wants_first_person_camera() or not first_person:is_camera_follow_target()
        or action and (action.block_first_person_rotation or action.kind == "inspect") then
        return yaw, pitch, roll
    end

    local current = previous.player:get_orientation()
    local base_pitch = math.clamp(signed_angle(current.pitch) - previous.applied_pitch, player_orientation._min_pitch, player_orientation._max_pitch)

    return current.yaw - previous.applied_yaw, base_pitch, roll
end)

mod:hook("PlayerUnitWeaponRecoilExtension", "_snap_camera", function(func, self, ...)
    local previous = state
    local tracked = previous and self._is_local_unit and self._player == previous.player
        and self._weapon_extension == previous.orientation._weapon_extension
        and normal_orientation(previous.game) == previous.orientation
    local before = tracked and previous.player:get_orientation()
    local before_pitch = before and before.pitch
    local before_yaw = before and before.yaw
    local result = func(self, ...)

    if tracked and state == previous then
        local current = previous.player:get_orientation()
        local bounds = previous.orientation
        local pitch = math.clamp(signed_angle(current.pitch), bounds._min_pitch, bounds._max_pitch)

        previous.player:set_orientation(current.yaw, pitch, current.roll)
        previous.applied_pitch = previous.applied_pitch + signed_angle(pitch - before_pitch)
        previous.applied_yaw = previous.applied_yaw + signed_angle(current.yaw - before_yaw)
    end

    return result
end)

mod.on_unload = function()
    clear(true)
end

mod.on_game_state_changed = function(status)
    if status == "exit" then
        clear(false)
    end
end

mod:hook_safe("PlayerUnitFirstPersonExtension", "_update_rotation", function(self, unit)
    local current = state

    if not current or current.unit ~= unit or not self._is_local_unit
        or self._player ~= current.player or normal_orientation(current.game) ~= current.orientation
        or not current.game:_input_active() or not current.orientation._alternate_fire_component.is_active
        or not self:is_in_first_person_mode() or not self:wants_first_person_camera()
        or not self:is_camera_follow_target() then
        return
    end

    local orientation = current.orientation
    local weapon = orientation._weapon_extension
    local template = weapon:weapon_template()
    local action = weapon:running_action_settings()

    if not template or not supported_weapons[template.name]
        or template.name == "plasmagun_p1_m1" or template.name == "plasmagun_p1_m2"
        or action and (action.block_first_person_rotation or action.kind == "inspect") then
        return
    end

    local player_rotation = current.player:get_orientation()
    local base_pitch = math.clamp(signed_angle(player_rotation.pitch) - current.applied_pitch, orientation._min_pitch, orientation._max_pitch)
    local base_yaw = player_rotation.yaw - current.applied_yaw
    local yaw, pitch = compensated_direction(orientation, base_yaw, base_pitch, player_rotation.roll)
    local camera_pitch, camera_yaw = Recoil.first_person_offset(weapon:recoil_template(), orientation._recoil_component,
        orientation._movement_state_component, orientation._locomotion_component, orientation._inair_state_component)

    Unit.set_local_rotation(self._first_person_unit, 1, Quaternion.from_yaw_pitch_roll(yaw + camera_yaw, pitch + camera_pitch, player_rotation.roll))
end)
