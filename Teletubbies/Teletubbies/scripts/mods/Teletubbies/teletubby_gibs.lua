local M = {}

local HEAD_SPECS = {
    po = {
        id = "PoGibHead",
        logical_id = "Teletubbies:PoGibHead",
        resource = "content/mods/teletubbies_gibs/po/head",
    },
    dipsy = {
        id = "DipsyGibHead",
        logical_id = "Teletubbies:DipsyGibHead",
        resource = "content/mods/teletubbies_gibs/dipsy/head",
    },
    laalaa = {
        id = "LaaLaaGibHead",
        logical_id = "Teletubbies:LaaLaaGibHead",
        resource = "content/mods/teletubbies_gibs/laalaa/head",
    },
    tinkywinky = {
        id = "TinkyWinkyGibHead",
        logical_id = "Teletubbies:TinkyWinkyGibHead",
        resource = "content/mods/teletubbies_gibs/tinkywinky/head",
    },
}

local RIGHT_LOWER_ARM_SPECS = {
    po = {
        detached = {
            id = "PoGibRightLowerArm",
            logical_id = "Teletubbies:PoGibRightLowerArm",
            resource = "content/mods/teletubbies_gibs/po/right_lower_arm",
        },
        corpse_cap = {
            id = "PoGibRightLowerArmBodyCap",
            logical_id = "Teletubbies:PoGibRightLowerArmBodyCap",
            resource = "content/mods/teletubbies_gibs/po/right_lower_arm_body_cap",
        },
    },
    dipsy = {
        detached = {
            id = "DipsyGibRightLowerArm",
            logical_id = "Teletubbies:DipsyGibRightLowerArm",
            resource = "content/mods/teletubbies_gibs/dipsy/right_lower_arm",
        },
        corpse_cap = {
            id = "DipsyGibRightLowerArmBodyCap",
            logical_id = "Teletubbies:DipsyGibRightLowerArmBodyCap",
            resource = "content/mods/teletubbies_gibs/dipsy/right_lower_arm_body_cap",
        },
    },
    laalaa = {
        detached = {
            id = "LaaLaaGibRightLowerArm",
            logical_id = "Teletubbies:LaaLaaGibRightLowerArm",
            resource = "content/mods/teletubbies_gibs/laalaa/right_lower_arm",
        },
        corpse_cap = {
            id = "LaaLaaGibRightLowerArmBodyCap",
            logical_id = "Teletubbies:LaaLaaGibRightLowerArmBodyCap",
            resource = "content/mods/teletubbies_gibs/laalaa/right_lower_arm_body_cap",
        },
    },
    tinkywinky = {
        detached = {
            id = "TinkyWinkyGibRightLowerArm",
            logical_id = "Teletubbies:TinkyWinkyGibRightLowerArm",
            resource = "content/mods/teletubbies_gibs/tinkywinky/right_lower_arm",
        },
        corpse_cap = {
            id = "TinkyWinkyGibRightLowerArmBodyCap",
            logical_id = "Teletubbies:TinkyWinkyGibRightLowerArmBodyCap",
            resource = "content/mods/teletubbies_gibs/tinkywinky/right_lower_arm_body_cap",
        },
    },
}

local FAMILY_SCALE = {
    poxwalker = 0.9464170095709689,
    guard = 0.9439434003725847,
}

-- B1 mini-rig is authored in Source R_UpperArm-local coordinates. The whole
-- UNIT root therefore takes the sever-time world pose of tb_rightarm; only the
-- child Source bones need persistent local-rotation snapshots.
local RIGHT_LOWER_ARM_POSE_NODES = {
    "tb_rightforearm",
    "tb_righthand",
    "tb_extra_valvebiped_bip01_r_finger0",
    "tb_extra_valvebiped_bip01_r_finger1",
    "tb_extra_valvebiped_bip01_r_finger2",
}
local RIGHT_LOWER_ARM_ROOT_NODE = "tb_rightarm"

local MAX_PENDING = 16
local CLEANUP_INTERVAL = 0.10

local states = {}
local state_order = {}

local function register_state(key, variant, kind, spec)
    local row = {
        key = key,
        variant = variant,
        kind = kind,
        spec = spec,
        ticket = nil,
        ready = false,
        retry_at = 0,
    }
    states[key] = row
    state_order[#state_order + 1] = row
end

for variant, spec in pairs(HEAD_SPECS) do
    register_state("head:" .. variant, variant, "head", spec)
end
-- D4C owns all limb/cap assets in d4_limb_gibs.lua. Keep this module's
-- already game-PASS detached-head lifecycle isolated and avoid duplicate
-- CustomAssets acquisitions for the former right-lower-arm vertical slice.

local api = nil
local owner = nil
local pending = {}
local active_detached = {}
local active_caps = {}
local cleanup_clock = 0

local counters = {
    captured = 0,
    queued = 0,
    authoritative_carriers = 0,
    spawned = 0,
    spawn_failures = 0,
    invalid_carrier = 0,
    cleaned = 0,
    head_captured = 0,
    head_spawned = 0,
    right_lower_arm_captured = 0,
    right_lower_arm_spawned = 0,
    right_lower_arm_caps_spawned = 0,
    right_lower_arm_pose_writes = 0,
    cap_cleaned = 0,
}

local function alive(unit)
    return unit ~= nil and Unit.alive(unit)
end

local function unlink_and_destroy(world, unit)
    if not alive(unit) then return false end
    pcall(World.unlink_unit, world, unit, false)
    pcall(World.destroy_unit, world, unit)
    return true
end

local function warn(key, detail)
    if owner and owner.warning then
        owner:warning("Teletubbies detached gib %s: %s", tostring(key), tostring(detail))
    end
end

local function numeric_vector3(value)
    return { value.x, value.y, value.z }
end

local function numeric_quaternion(value)
    local x, y, z, w = Quaternion.to_elements(value)
    return { x, y, z, w }
end

local function rebuild_vector3(value)
    return Vector3(value[1], value[2], value[3])
end

local function rebuild_quaternion(value)
    return Quaternion.from_elements(value[1], value[2], value[3], value[4])
end

local function identity_quaternion()
    return Quaternion.from_elements(0, 0, 0, 1)
end

local function state_ready(key)
    local state = states[key]
    return state ~= nil and state.ready == true
end

local function event_ready(event)
    for _, key in ipairs(event.required_states or {}) do
        if not state_ready(key) then return false end
    end
    return true
end

local function head_zone(hit_zone_name)
    if hit_zone_name == nil then return false end
    return tostring(hit_zone_name):find("head", 1, true) ~= nil
end

local function right_lower_arm_zone(hit_zone_name)
    if hit_zone_name == nil then return false end
    local zone = tostring(hit_zone_name)
    if zone == "lower_right_arm" or zone == "right_lower_arm" then
        return true
    end
    return zone:find("right_arm", 1, true) ~= nil
        and zone:find("lower", 1, true) ~= nil
end

local function source_head_node(record)
    for _, joint in ipairs(record.pose_nodes or {}) do
        if joint[5] == "j_head" then
            return joint[2]
        end
    end
    return nil
end

local function required_visual_node(record, name)
    if not alive(record.visual) then return nil end
    if type(Unit.has_node) ~= "function" or not Unit.has_node(record.visual, name) then
        return nil
    end
    return Unit.node(record.visual, name)
end

local function capture_pose_snapshot(record)
    local pose = {}
    for _, name in ipairs(RIGHT_LOWER_ARM_POSE_NODES) do
        local node = required_visual_node(record, name)
        if node == nil then
            return nil, "visible Teletubby is missing required mini-rig source node " .. name
        end
        pose[#pose + 1] = {
            name = name,
            rotation = numeric_quaternion(Unit.local_rotation(record.visual, node)),
        }
    end
    return pose
end

local function apply_pose_snapshot(unit, pose)
    local writes = 0
    for _, row in ipairs(pose or {}) do
        if type(Unit.has_node) ~= "function" or not Unit.has_node(unit, row.name) then
            error("compiled right-lower-arm asset is missing pose node " .. tostring(row.name))
        end
        local node = Unit.node(unit, row.name)
        Unit.set_local_rotation(unit, node, rebuild_quaternion(row.rotation))
        writes = writes + 1
    end
    counters.right_lower_arm_pose_writes =
        counters.right_lower_arm_pose_writes + writes
end

local function spawn_head_event(event)
    if not event or not alive(event.carrier) then
        counters.invalid_carrier = counters.invalid_carrier + 1
        return false, "authoritative detached gib carrier is no longer alive"
    end

    local state = states[event.required_states[1]]
    if not state or not state.ready then
        return false, "detached head asset is not resident"
    end

    local detached
    local ok, err = pcall(function()
        detached = World.spawn_unit_ex(
            event.world, state.spec.resource, nil, Unit.world_pose(event.carrier, 1))
        if not alive(detached) then
            error("World.spawn_unit_ex returned no live detached-head visual")
        end

        World.link_unit(
            event.world, detached, 1, event.carrier, 1, World.LINK_MODE_NONE)
        Unit.set_local_position(detached, 1, rebuild_vector3(event.local_position))
        Unit.set_local_rotation(detached, 1, rebuild_quaternion(event.local_rotation))
        Unit.set_local_scale(detached, 1, Vector3(event.scale, event.scale, event.scale))
        pcall(Unit.set_unit_visibility, detached, true, true)

        active_detached[detached] = {
            carrier = event.carrier,
            world = event.world,
            kind = "head",
        }
    end)

    if not ok then
        unlink_and_destroy(event.world, detached)
        counters.spawn_failures = counters.spawn_failures + 1
        warn("spawn_head", err)
        return false, tostring(err)
    end

    counters.spawned = counters.spawned + 1
    counters.head_spawned = counters.head_spawned + 1
    return true, detached
end

local function spawn_right_lower_arm_event(event)
    if not event or not alive(event.carrier) then
        counters.invalid_carrier = counters.invalid_carrier + 1
        return false, "authoritative detached gib carrier is no longer alive"
    end
    if not event.record or not alive(event.record.visual) then
        return false, "corpse-side Teletubby visual is no longer alive"
    end

    local detached_state = states[event.required_states[1]]
    local cap_state = states[event.required_states[2]]
    if not detached_state or not detached_state.ready
        or not cap_state or not cap_state.ready then
        return false, "right-lower-arm asset pair is not resident"
    end

    local detached
    local cap
    local ok, err = pcall(function()
        -- Detached render-only limb: exact native queued gib remains the only
        -- physics carrier. The UNIT root is authored in R_UpperArm-local space,
        -- so its root pose is the sever-time tb_rightarm pose expressed in the
        -- exact carrier's local frame.
        detached = World.spawn_unit_ex(
            event.world, detached_state.spec.resource, nil,
            Unit.world_pose(event.carrier, 1))
        if not alive(detached) then
            error("World.spawn_unit_ex returned no live detached right-lower-arm visual")
        end
        World.link_unit(
            event.world, detached, 1, event.carrier, 1, World.LINK_MODE_NONE)
        Unit.set_local_position(detached, 1, rebuild_vector3(event.local_position))
        Unit.set_local_rotation(detached, 1, rebuild_quaternion(event.local_rotation))
        Unit.set_local_scale(detached, 1, Vector3(event.scale, event.scale, event.scale))
        apply_pose_snapshot(detached, event.pose)
        pcall(Unit.set_unit_visibility, detached, true, true)

        -- Corpse-side cap: link to the still-visible Source R_UpperArm node.
        -- The cap owns a separate mini-rig, so shrinking tb_rightforearm on the
        -- body cannot collapse the cap. Child rotations are frozen at sever.
        local body_root = required_visual_node(event.record, RIGHT_LOWER_ARM_ROOT_NODE)
        if body_root == nil then
            error("corpse visual lost tb_rightarm before cap spawn")
        end
        cap = World.spawn_unit_ex(
            event.world, cap_state.spec.resource, nil,
            Unit.world_pose(event.record.visual, body_root))
        if not alive(cap) then
            error("World.spawn_unit_ex returned no live right-lower-arm corpse cap")
        end
        World.link_unit(
            event.world, cap, 1, event.record.visual, body_root, World.LINK_MODE_NONE)
        Unit.set_local_position(cap, 1, Vector3(0, 0, 0))
        Unit.set_local_rotation(cap, 1, identity_quaternion())
        Unit.set_local_scale(cap, 1, Vector3(event.scale, event.scale, event.scale))
        apply_pose_snapshot(cap, event.pose)
        pcall(Unit.set_unit_visibility, cap, true, true)

        active_detached[detached] = {
            carrier = event.carrier,
            world = event.world,
            kind = "right_lower_arm",
        }
        active_caps[cap] = {
            record = event.record,
            parent_visual = event.record.visual,
            world = event.world,
        }
    end)

    if not ok then
        unlink_and_destroy(event.world, detached)
        unlink_and_destroy(event.world, cap)
        counters.spawn_failures = counters.spawn_failures + 1
        warn("spawn_right_lower_arm", err)
        return false, tostring(err)
    end

    counters.spawned = counters.spawned + 1
    counters.right_lower_arm_spawned = counters.right_lower_arm_spawned + 1
    counters.right_lower_arm_caps_spawned = counters.right_lower_arm_caps_spawned + 1
    return true, detached, cap
end

local function spawn_event(event)
    if event.kind == "head" then
        return spawn_head_event(event)
    elseif event.kind == "right_lower_arm" then
        return spawn_right_lower_arm_event(event)
    end
    return false, "unsupported detached-gib event kind " .. tostring(event.kind)
end

local function flush_pending()
    if #pending == 0 then return end

    local keep = {}
    for _, event in ipairs(pending) do
        if event_ready(event) then
            spawn_event(event)
        else
            keep[#keep + 1] = event
        end
    end
    pending = keep
end

function M.ensure_assets(runtime_mod, now)
    owner = runtime_mod or owner
    if not owner then return false, "runtime mod unavailable" end

    api = api or (type(get_mod) == "function" and get_mod("CustomAssets") or nil)
    if not api or type(api.is_api_compatible) ~= "function"
        or api.is_api_compatible(1) ~= true
        or type(api.acquire) ~= "function" then
        return false, "Custom Assets API 1 unavailable"
    end

    local t = tonumber(now) or 0
    local all_ready = true

    for _, state in ipairs(state_order) do
        if state.ticket and type(api.status) == "function" then
            local status = api.status(state.ticket)
            if status ~= "loaded" and status ~= "pending" then
                if type(api.release) == "function" then pcall(api.release, state.ticket) end
                state.ticket = nil
                state.ready = false
            end
        end

        if not state.ticket and t >= (state.retry_at or 0) then
            state.retry_at = t + 5
            local state_ref = state
            local spec_ref = state.spec
            local ticket, err = api.acquire(
                owner,
                spec_ref.logical_id,
                function(loaded_ticket, loaded_asset, load_error)
                    if loaded_ticket ~= state_ref.ticket then return end
                    if load_error then
                        state_ref.ready = false
                        warn("load_" .. state_ref.key, load_error)
                        return
                    end
                    state_ref.ready = type(api.can_get_resource) == "function"
                        and api.can_get_resource("unit", spec_ref.resource) == true
                    if state_ref.ready then
                        flush_pending()
                    else
                        warn("missing_" .. state_ref.key,
                            spec_ref.resource .. " is not visible after package load")
                    end
                end,
                {
                    prioritize = true,
                    resident = true,
                    reference_name = spec_ref.logical_id,
                }
            )
            state.ticket = ticket
            if not ticket then
                state.ready = false
                warn("acquire_" .. state.key, err)
            end
        end

        all_ready = all_ready and state.ready
    end

    return all_ready
end

-- Called only after MinionGibbing.spawn_gib_from_queue has completed and
-- appended the real detached gib to _gibs[hit_zone_name]. That exact native
-- unit is authoritative for physics and lifecycle.
function M.capture_authoritative_head_event(record, hit_zone_name, carrier)
    if not record or record.custom_head_gib_claimed or not head_zone(hit_zone_name) then
        return nil
    end
    if not alive(record.visual) or not alive(carrier) then
        counters.invalid_carrier = counters.invalid_carrier + 1
        return nil
    end

    local node = source_head_node(record)
    if node == nil then
        warn("capture_head", "visible Teletubby has no mapped j_head Source node")
        return nil
    end

    local variant = record.asset and record.asset.name
    local scale = FAMILY_SCALE[record.family]
    if not HEAD_SPECS[variant] or not scale then
        warn("capture_head", "unsupported variant/family")
        return nil
    end

    local head_position = Unit.world_position(record.visual, node)
    local head_rotation = Unit.world_rotation(record.visual, node)
    local carrier_pose = Unit.world_pose(carrier, 1)
    local carrier_rotation = Unit.world_rotation(carrier, 1)

    local local_position = Matrix4x4.transform(
        Matrix4x4.inverse(carrier_pose), head_position)
    local local_rotation = Quaternion.multiply(
        Quaternion.inverse(carrier_rotation), head_rotation)

    counters.captured = counters.captured + 1
    counters.head_captured = counters.head_captured + 1
    counters.authoritative_carriers = counters.authoritative_carriers + 1

    return {
        kind = "head",
        variant = variant,
        family = record.family,
        world = record.world,
        carrier = carrier,
        local_position = numeric_vector3(local_position),
        local_rotation = numeric_quaternion(local_rotation),
        scale = scale,
        required_states = { "head:" .. variant },
    }
end

function M.capture_authoritative_right_lower_arm_event(record, hit_zone_name, carrier)
    if not record or record.custom_right_lower_arm_gib_claimed
        or not right_lower_arm_zone(hit_zone_name) then
        return nil
    end
    -- B1 assets are built against the native-link Source-chain visual contract.
    if record.native_link ~= true then
        return nil
    end
    if not alive(record.visual) or not alive(carrier) then
        counters.invalid_carrier = counters.invalid_carrier + 1
        return nil
    end

    local variant = record.asset and record.asset.name
    local scale = FAMILY_SCALE[record.family]
    if not RIGHT_LOWER_ARM_SPECS[variant] or not scale then
        warn("capture_right_lower_arm", "unsupported variant/family")
        return nil
    end

    local root_node = required_visual_node(record, RIGHT_LOWER_ARM_ROOT_NODE)
    if root_node == nil then
        warn("capture_right_lower_arm", "visible Teletubby is missing tb_rightarm")
        return nil
    end

    local pose, pose_err = capture_pose_snapshot(record)
    if not pose then
        warn("capture_right_lower_arm", pose_err)
        return nil
    end

    local root_position = Unit.world_position(record.visual, root_node)
    local root_rotation = Unit.world_rotation(record.visual, root_node)
    local carrier_pose = Unit.world_pose(carrier, 1)
    local carrier_rotation = Unit.world_rotation(carrier, 1)

    local local_position = Matrix4x4.transform(
        Matrix4x4.inverse(carrier_pose), root_position)
    local local_rotation = Quaternion.multiply(
        Quaternion.inverse(carrier_rotation), root_rotation)

    counters.captured = counters.captured + 1
    counters.right_lower_arm_captured = counters.right_lower_arm_captured + 1
    counters.authoritative_carriers = counters.authoritative_carriers + 1

    return {
        kind = "right_lower_arm",
        variant = variant,
        family = record.family,
        world = record.world,
        record = record,
        carrier = carrier,
        local_position = numeric_vector3(local_position),
        local_rotation = numeric_quaternion(local_rotation),
        pose = pose,
        scale = scale,
        required_states = {
            "right_lower_arm_detached:" .. variant,
            "right_lower_arm_cap:" .. variant,
        },
    }
end

local function commit_event(record, event, claim_field)
    if not record or not event or record[claim_field] then return false end
    record[claim_field] = true

    if event_ready(event) then
        return spawn_event(event)
    end

    pending[#pending + 1] = event
    while #pending > MAX_PENDING do table.remove(pending, 1) end
    counters.queued = counters.queued + 1
    return true
end

function M.commit_head_event(record, event)
    return commit_event(record, event, "custom_head_gib_claimed")
end

function M.commit_right_lower_arm_event(record, event)
    return commit_event(record, event, "custom_right_lower_arm_gib_claimed")
end

function M.cleanup_carrier(carrier)
    if carrier == nil then return 0 end

    for i = #pending, 1, -1 do
        local event = pending[i]
        if event and event.carrier == carrier then
            table.remove(pending, i)
        end
    end

    local cleaned = 0
    for detached, row in pairs(active_detached) do
        if row.carrier == carrier then
            unlink_and_destroy(row.world, detached)
            active_detached[detached] = nil
            counters.cleaned = counters.cleaned + 1
            cleaned = cleaned + 1
        end
    end

    return cleaned
end

function M.cleanup_record(record)
    if record == nil then return 0 end

    for i = #pending, 1, -1 do
        local event = pending[i]
        if event and event.record == record then
            table.remove(pending, i)
        end
    end

    local cleaned = 0
    for cap, row in pairs(active_caps) do
        if row.record == record then
            unlink_and_destroy(row.world, cap)
            active_caps[cap] = nil
            counters.cap_cleaned = counters.cap_cleaned + 1
            cleaned = cleaned + 1
        end
    end
    return cleaned
end

function M.update(dt)
    cleanup_clock = cleanup_clock + (tonumber(dt) or 0)
    if cleanup_clock < CLEANUP_INTERVAL then return end
    cleanup_clock = 0

    for detached, row in pairs(active_detached) do
        if not alive(detached) then
            active_detached[detached] = nil
        elseif not alive(row.carrier) then
            unlink_and_destroy(row.world, detached)
            active_detached[detached] = nil
            counters.cleaned = counters.cleaned + 1
        end
    end

    for cap, row in pairs(active_caps) do
        if not alive(cap) then
            active_caps[cap] = nil
        elseif not alive(row.parent_visual) then
            unlink_and_destroy(row.world, cap)
            active_caps[cap] = nil
            counters.cap_cleaned = counters.cap_cleaned + 1
        end
    end
end

function M.clear()
    pending = {}
    for detached, row in pairs(active_detached) do
        unlink_and_destroy(row.world, detached)
        active_detached[detached] = nil
    end
    for cap, row in pairs(active_caps) do
        unlink_and_destroy(row.world, cap)
        active_caps[cap] = nil
    end
end

function M.release()
    M.clear()
    for _, state in ipairs(state_order) do
        if api and state.ticket and type(api.release) == "function" then
            pcall(api.release, state.ticket)
        end
        state.ticket = nil
        state.ready = false
        state.retry_at = 0
    end
    api = nil
    owner = nil
end

function M.status()
    local ready = 0
    local head_ready = 0
    local limb_ready = 0
    for _, state in ipairs(state_order) do
        if state.ready then
            ready = ready + 1
            if state.kind == "head" then
                head_ready = head_ready + 1
            else
                limb_ready = limb_ready + 1
            end
        end
    end

    local active_count = 0
    for _ in pairs(active_detached) do active_count = active_count + 1 end
    local cap_count = 0
    for _ in pairs(active_caps) do cap_count = cap_count + 1 end

    return {
        ready = ready,
        total = #state_order,
        head_ready = head_ready,
        head_total = 4,
        right_lower_arm_ready = limb_ready,
        right_lower_arm_total = 0,
        pending = #pending,
        active = active_count,
        active_caps = cap_count,
        captured = counters.captured,
        queued = counters.queued,
        authoritative_carriers = counters.authoritative_carriers,
        spawned = counters.spawned,
        spawn_failures = counters.spawn_failures,
        invalid_carrier = counters.invalid_carrier,
        cleaned = counters.cleaned,
        head_captured = counters.head_captured,
        head_spawned = counters.head_spawned,
        right_lower_arm_captured = counters.right_lower_arm_captured,
        right_lower_arm_spawned = counters.right_lower_arm_spawned,
        right_lower_arm_caps_spawned = counters.right_lower_arm_caps_spawned,
        right_lower_arm_pose_writes = counters.right_lower_arm_pose_writes,
        cap_cleaned = counters.cap_cleaned,
    }
end

return M
