local M = {}
local body_mesh_policy
function M.set_body_mesh_policy(policy) body_mesh_policy=policy end
function M.supports_body(record)
    if not record or not record.visual or type(Unit.num_meshes) ~= "function" then return false end
    return Unit.num_meshes(record.visual)==17 or (body_mesh_policy and body_mesh_policy.supports(record)) or false
end

local FAMILY_SCALE = {
    poxwalker = 0.9464170095709689,
    guard = 0.9439434003725847,
}

-- Exact MeshObject indices verified from all eight fresh partitioned bodies.
-- Upper-zone removal includes the distal lower piece; it is already hidden
-- for sequential lower-then-upper severs. No skin bone scale is changed.
local HEAD_MESHES = { 15, 16, 17 }
local WAIST_MESHES = { 1, 4, 7, 8, 9, 10, 12, 13, 15, 16, 17 }

local BODY_MESHES = {
    lower_left_arm = { 1 }, upper_left_arm = { 1, 9 },
    lower_right_arm = { 4 }, upper_right_arm = { 4, 12 },
    -- 10/13 are UpperBody abdomen regions, not the actual closed leg mesh.
    lower_left_leg = { 2, 3 }, upper_left_leg = { 2, 3, 11 },
    lower_right_leg = { 5, 6 }, upper_right_leg = { 5, 6, 14 },
}

local CHAR_IDS = {
    po = "Po",
    dipsy = "Dipsy",
    laalaa = "LaaLaa",
    tinkywinky = "TinkyWinky",
}

local ROUTES = {
    lower_left_arm = {
        suffix = "left_lower_arm", folder = "GibLeftLowerArm",
        zone = "lower_left_arm", spawn_node = "j_leftforearm",
        anchor = "tb_leftarm", hide = "tb_leftforearm",
        proximal_cut = "left_elbow",
    },
    upper_left_arm = {
        suffix = "left_upper_arm", folder = "GibLeftUpperArm",
        zone = "upper_left_arm", spawn_node = "j_leftarm",
        anchor = "tb_leftshoulder", hide = "tb_leftarm",
        proximal_cut = "left_shoulder", distal_cut = "left_elbow",
        lower_zone = "lower_left_arm", upper_segment = true,
    },
    left_arm = {
        suffix = "left_arm", folder = "GibLeftArm",
        zone = "upper_left_arm", spawn_node = "j_leftarm",
        anchor = "tb_leftshoulder", hide = "tb_leftarm",
        proximal_cut = "left_shoulder",
        lower_zone = "lower_left_arm", full_limb = true,
    },
    lower_right_arm = {
        suffix = "right_lower_arm", folder = "GibRightLowerArm",
        zone = "lower_right_arm", spawn_node = "j_rightforearm",
        anchor = "tb_rightarm", hide = "tb_rightforearm",
        proximal_cut = "right_elbow",
    },
    upper_right_arm = {
        suffix = "right_upper_arm", folder = "GibRightUpperArm",
        zone = "upper_right_arm", spawn_node = "j_rightarm",
        anchor = "tb_rightshoulder", hide = "tb_rightarm",
        proximal_cut = "right_shoulder", distal_cut = "right_elbow",
        lower_zone = "lower_right_arm", upper_segment = true,
    },
    right_arm = {
        suffix = "right_arm", folder = "GibRightArm",
        zone = "upper_right_arm", spawn_node = "j_rightarm",
        anchor = "tb_rightshoulder", hide = "tb_rightarm",
        proximal_cut = "right_shoulder",
        lower_zone = "lower_right_arm", full_limb = true,
    },
    lower_left_leg = {
        suffix = "left_lower_leg", folder = "GibLeftLowerLeg",
        zone = "lower_left_leg", spawn_node = "j_leftleg",
        anchor = "tb_leftupleg", hide = "tb_leftleg",
        proximal_cut = "left_knee",
    },
    upper_left_leg = {
        suffix = "left_upper_leg", folder = "GibLeftUpperLeg",
        zone = "upper_left_leg", spawn_node = "j_leftupleg",
        anchor = "tb_hips", hide = "tb_leftupleg",
        proximal_cut = "left_hip", distal_cut = "left_knee",
        authored_hip_seal = true,
        lower_zone = "lower_left_leg", upper_segment = true,
    },
    left_leg = {
        suffix = "left_leg", folder = "GibLeftLeg",
        zone = "upper_left_leg", spawn_node = "j_leftupleg",
        anchor = "tb_hips", hide = "tb_leftupleg",
        proximal_cut = "left_hip",
        authored_hip_seal = true,
        lower_zone = "lower_left_leg", full_limb = true,
    },
    lower_right_leg = {
        suffix = "right_lower_leg", folder = "GibRightLowerLeg",
        zone = "lower_right_leg", spawn_node = "j_rightleg",
        anchor = "tb_rightupleg", hide = "tb_rightleg",
        proximal_cut = "right_knee",
    },
    upper_right_leg = {
        suffix = "right_upper_leg", folder = "GibRightUpperLeg",
        zone = "upper_right_leg", spawn_node = "j_rightupleg",
        anchor = "tb_hips", hide = "tb_rightupleg",
        proximal_cut = "right_hip", distal_cut = "right_knee",
        authored_hip_seal = true,
        lower_zone = "lower_right_leg", upper_segment = true,
    },
    right_leg = {
        suffix = "right_leg", folder = "GibRightLeg",
        zone = "upper_right_leg", spawn_node = "j_rightupleg",
        anchor = "tb_hips", hide = "tb_rightupleg",
        proximal_cut = "right_hip",
        authored_hip_seal = true,
        lower_zone = "lower_right_leg", full_limb = true,
    },
}

local ZONES = {
    lower_left_arm = { lower = "lower_left_arm" },
    upper_left_arm = {
        lower_zone = "lower_left_arm",
        upper = "upper_left_arm", full = "left_arm",
    },
    lower_right_arm = { lower = "lower_right_arm" },
    upper_right_arm = {
        lower_zone = "lower_right_arm",
        upper = "upper_right_arm", full = "right_arm",
    },
    lower_left_leg = { lower = "lower_left_leg" },
    upper_left_leg = {
        lower_zone = "lower_left_leg",
        upper = "upper_left_leg", full = "left_leg",
    },
    lower_right_leg = { lower = "lower_right_leg" },
    upper_right_leg = {
        lower_zone = "lower_right_leg",
        upper = "upper_right_leg", full = "right_leg",
    },
}

local CAPS = {
    left_elbow = {
        suffix = "left_lower_arm_body_cap", folder = "GibLeftLowerArmBodyCap",
        anchor = "tb_leftarm",
    },
    right_elbow = {
        suffix = "right_lower_arm_body_cap", folder = "GibRightLowerArmBodyCap",
        anchor = "tb_rightarm",
    },
    left_shoulder = {
        suffix = "left_arm_body_cap", folder = "GibLeftArmBodyCap",
        anchor = "tb_leftshoulder",
    },
    right_shoulder = {
        suffix = "right_arm_body_cap", folder = "GibRightArmBodyCap",
        anchor = "tb_rightshoulder",
    },
    left_knee = {
        suffix = "left_lower_leg_body_cap", folder = "GibLeftLowerLegBodyCap",
        anchor = "tb_leftupleg",
    },
    right_knee = {
        suffix = "right_lower_leg_body_cap", folder = "GibRightLowerLegBodyCap",
        anchor = "tb_rightupleg",
    },
    left_hip = {
        suffix = "left_leg_body_cap", folder = "GibLeftLegBodyCap",
        anchor = "tb_hips",
    },
    right_hip = {
        suffix = "right_leg_body_cap", folder = "GibRightLegBodyCap",
        anchor = "tb_hips",
    },
}

local SUPPORTED_ZONES = {
    "lower_left_arm", "upper_left_arm",
    "lower_right_arm", "upper_right_arm",
    "lower_left_leg", "upper_left_leg",
    "lower_right_leg", "upper_right_leg",
}

-- These native body routes have no authored Source torso-split asset. Keep
-- the existing Source corpse, but own their exact native renderers explicitly.
local NATIVE_BODY_FALLBACK_ZONES = { "torso", "center_mass" }

local EXTRA_POSE_NODES = {
    "tb_extra_valvebiped_bip01_l_finger0",
    "tb_extra_valvebiped_bip01_l_finger1",
    "tb_extra_valvebiped_bip01_l_finger2",
    "tb_extra_valvebiped_bip01_r_finger0",
    "tb_extra_valvebiped_bip01_r_finger1",
    "tb_extra_valvebiped_bip01_r_finger2",
}

local MAX_PENDING = 128
local CLEANUP_INTERVAL = 0.10

local states = {}
local state_order = {}
local pending = {}
local active_detached = {}
local active_caps = {}
-- Exact native renderer ownership. Never recurse from a native carrier into
-- custom children or gameplay equipment. Flesh companions are explicit units.
local suppressed_native = {}
local cleanup_clock = 0
local api = nil
local owner = nil

local counters = {
    body_attempts = 0,
    body_committed = 0,
    body_duplicate = 0,
    body_cap_spawned = 0,
    body_authored_hip_seals = 0,
    body_cap_retired = 0,
    body_cap_cleaned = 0,
    subtree_scales = 0,
    stump_hidden = 0,
    stump_hide_failures = 0,
    carrier_hidden = 0,
    carrier_hide_failures = 0,
    detached_callbacks = 0,
    callback_no_pending = 0,
    callback_mismatch = 0,
    authoritative_carriers = 0,
    detached_captured = 0,
    detached_queued = 0,
    detached_spawned = 0,
    detached_spawn_failures = 0,
    detached_cleaned = 0,
    pose_writes = 0,
    native_refreshes = 0,
    native_refresh_failures = 0,
    cap_pose_refreshes = 0,
    cap_pose_failures = 0,
    body_mesh_hides = 0,
    body_mesh_refreshes = 0,
    body_mesh_failures = 0,
    body_fallback_stump_events = 0,
    body_fallback_carrier_events = 0,
    body_fallback_failures = 0,
}

local function alive(unit)
    return unit ~= nil and Unit.alive(unit)
end

local function warn(key, detail)
    if owner and owner.warning then
        owner:warning("Teletubbies D4 limb %s: %s", tostring(key), tostring(detail))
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

local function register_state(key, variant, kind, route_or_cut, suffix, folder)
    local id = CHAR_IDS[variant] .. folder
    local row = {
        key = key,
        variant = variant,
        kind = kind,
        route_or_cut = route_or_cut,
        spec = {
            id = id,
            logical_id = "Teletubbies:" .. id,
            resource = "content/mods/teletubbies_gibs/" .. variant .. "/" .. suffix,
        },
        ticket = nil,
        ready = false,
        retry_at = 0,
    }
    states[key] = row
    state_order[#state_order + 1] = row
end

for variant in pairs(CHAR_IDS) do
    for route, spec in pairs(ROUTES) do
        register_state(
            "route:" .. route .. ":" .. variant,
            variant, "route", route, spec.suffix, spec.folder)
    end
    for cut, spec in pairs(CAPS) do
        register_state(
            "cap:" .. cut .. ":" .. variant,
            variant, "cap", cut, spec.suffix, spec.folder)
    end
end

local function required_visual_node(record, name)
    if not alive(record.visual) then return nil end
    if type(Unit.has_node) ~= "function" or not Unit.has_node(record.visual, name) then
        return nil
    end
    return Unit.node(record.visual, name)
end

local function unlink_and_destroy(world, unit)
    if not alive(unit) then return false end
    pcall(World.unlink_unit, world, unit, false)
    pcall(World.destroy_unit, world, unit)
    return true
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

local function capture_pose_snapshot(record)
    local pose = {}
    local seen = {}

    for _, joint in ipairs(record.pose_nodes or {}) do
        local source_name = joint[6]
        local source_node = joint[2]
        if source_name and source_node and not seen[source_name] then
            seen[source_name] = true
            pose[#pose + 1] = {
                name = source_name,
                rotation = numeric_quaternion(
                    Unit.local_rotation(record.visual, source_node)),
            }
        end
    end

    for _, name in ipairs(EXTRA_POSE_NODES) do
        if not seen[name] then
            local node = required_visual_node(record, name)
            if node ~= nil then
                seen[name] = true
                pose[#pose + 1] = {
                    name = name,
                    rotation = numeric_quaternion(
                        Unit.local_rotation(record.visual, node)),
                }
            end
        end
    end

    return pose
end

local function apply_pose_snapshot(unit, pose, anchor_name)
    local writes = 0
    if not Unit.has_node(unit, anchor_name) then
        error("D4 mini-rig is missing root anchor " .. tostring(anchor_name))
    end
    -- Real cooked anchors have a -90-degree X bind basis. The UNIT root
    -- supplies the body's anchor world pose, so neutralize this internal
    -- root rather than retaining its bind basis or replaying a parent delta.
    Unit.set_local_rotation(unit, Unit.node(unit, anchor_name), identity_quaternion())
    for _, row in ipairs(pose or {}) do
        if row.name ~= anchor_name
            and type(Unit.has_node) == "function" and Unit.has_node(unit, row.name) then
            local node = Unit.node(unit, row.name)
            Unit.set_local_rotation(
                unit, node, rebuild_quaternion(row.rotation))
            writes = writes + 1
        end
    end
    counters.pose_writes = counters.pose_writes + writes
    return writes
end

local function capture_anchor(record, name)
    local node = required_visual_node(record, name)
    if node == nil then return nil end
    return {
        position = numeric_vector3(Unit.world_position(record.visual, node)),
        rotation = numeric_quaternion(Unit.world_rotation(record.visual, node)),
    }
end

function M.capture_body_attempt(record)
    if not record or record.native_link ~= true or not alive(record.visual) then
        return nil
    end

    local anchors = {}
    local needed = {}
    for _, spec in pairs(ROUTES) do needed[spec.anchor] = true end
    for _, spec in pairs(CAPS) do needed[spec.anchor] = true end

    for name in pairs(needed) do
        local anchor = capture_anchor(record, name)
        if anchor == nil then
            warn("capture_attempt", "visible Teletubby is missing anchor " .. name)
            return nil
        end
        anchors[name] = anchor
    end

    counters.body_attempts = counters.body_attempts + 1
    return {
        pose = capture_pose_snapshot(record),
        anchors = anchors,
    }
end

function M.capture_pre_gib_state(minion_gibbing)
    local result = {}
    local gibs = minion_gibbing and minion_gibbing._gibs or nil
    for _, zone in ipairs(SUPPORTED_ZONES) do
        result[zone] = gibs ~= nil and gibs[zone] ~= nil or false
    end
    for _, zone in ipairs(NATIVE_BODY_FALLBACK_ZONES) do
        result[zone] = gibs ~= nil and gibs[zone] ~= nil or false
    end
    result.tentacle = gibs ~= nil and gibs.tentacle ~= nil or false
    return result
end

function M.resolve_newly_gibbed_zone(record, requested_zone, before, after_gibs)
    local requested = requested_zone and tostring(requested_zone) or nil
    local function newly(zone)
        return ZONES[zone] ~= nil
            and before[zone] ~= true
            and after_gibs ~= nil
            and after_gibs[zone] ~= nil
            and not (record.d4_body_severs and record.d4_body_severs[zone])
    end

    if requested and newly(requested) then return requested end

    local found = nil
    for _, zone in ipairs(SUPPORTED_ZONES) do
        if newly(zone) then
            if found ~= nil then
                -- A recursive fallback/extra-gib call owns the ambiguous
                -- multi-zone case. Its inner hook commits each actual sever.
                return nil
            end
            found = zone
        end
    end
    return found
end

local function classify_route(zone, before)
    local zone_spec = ZONES[zone]
    if not zone_spec then return nil end
    if zone_spec.lower then return zone_spec.lower end
    if before[zone_spec.lower_zone] then return zone_spec.upper end
    return zone_spec.full
end

local function hide_body_meshes(record, zone)
    if not M.supports_body(record)
        or type(Unit.set_mesh_visibility) ~= "function" then
        counters.body_mesh_failures = counters.body_mesh_failures + 1
        return false, "D4 requires the verified 17-renderer partitioned Native body"
    end
    if body_mesh_policy and Unit.num_meshes(record.visual)==19 then
        local ok, err = body_mesh_policy.partition(record)
        if not ok then return false, err end
    end
    record.d4_hidden_meshes = record.d4_hidden_meshes or {}
    local changed = {}
    for _, mesh in ipairs(zone == "head" and HEAD_MESHES
        or zone == "waist" and WAIST_MESHES or BODY_MESHES[zone] or {}) do
        if not record.d4_hidden_meshes[mesh] then
            local ok, err = pcall(Unit.set_mesh_visibility, record.visual, mesh, false)
            if not ok then
                for _, previous in ipairs(changed) do
                    pcall(Unit.set_mesh_visibility, record.visual, previous, true)
                end
                counters.body_mesh_failures = counters.body_mesh_failures + 1
                return false, tostring(err)
            end
            changed[#changed + 1] = mesh
        end
    end
    for _, mesh in ipairs(changed) do record.d4_hidden_meshes[mesh] = true end
    counters.body_mesh_hides = counters.body_mesh_hides + #changed
    return true, nil, changed
end

function M.refresh_body_meshes(record)
    if not record or not alive(record.visual) then return end
    for mesh in pairs(record.d4_hidden_meshes or {}) do
        local ok, err = pcall(Unit.set_mesh_visibility, record.visual, mesh, false)
        if ok then
            counters.body_mesh_refreshes = counters.body_mesh_refreshes + 1
        else
            counters.body_mesh_failures = counters.body_mesh_failures + 1
            warn("body_mesh_refresh", err)
        end
    end
end

local function hide_native_units(record, units, zone, role, authority, body_fallback)
    record.hidden_native_gibs = record.hidden_native_gibs or {}
    local hidden = 0
    local failures = 0

    for _, unit in ipairs(units or {}) do
        if alive(unit) then
            do
                local ok, err = pcall(
                    Unit.set_unit_objects_visibility, unit,
                    body_fallback == true and record.native_outline_fallback == true, false)
                if ok then
                    local first_hide = not suppressed_native[unit]
                    suppressed_native[unit] = {
                        record = record, role = role, authority = authority,
                        body_fallback = body_fallback == true,
                    }
                    record.hidden_native_gibs[unit] = true
                    hidden = hidden + 1
                    if first_hide and role == "stump" then
                        counters.stump_hidden = counters.stump_hidden + 1
                    elseif first_hide and role == "carrier" then
                        counters.carrier_hidden = counters.carrier_hidden + 1
                    end
                else
                    failures = failures + 1
                    if role == "stump" then
                        counters.stump_hide_failures =
                            counters.stump_hide_failures + 1
                    elseif role == "carrier" then
                        counters.carrier_hide_failures =
                            counters.carrier_hide_failures + 1
                    end
                    warn(
                        "hide_" .. tostring(role),
                        "zone=" .. tostring(zone)
                            .. " err=" .. tostring(err)
                    )
                end
            end
        end
    end

    return hidden, failures
end

local function restore_native_units(record, units)
    for _, unit in ipairs(units or {}) do
        if alive(unit) then
            pcall(Unit.set_unit_objects_visibility, unit, true, false)
            if record.hidden_native_gibs then
                record.hidden_native_gibs[unit] = nil
            end
        end
        suppressed_native[unit] = nil
    end
end

-- Exact head-body presentation, independent of detached carrier residency.
-- These are the verified face/ear/fur renderers; torso geometry stays intact.
function M.commit_head_sever(record, native_stumps)
    if not record or record.native_link ~= true or not alive(record.visual) then
        return false, "head record/visual unavailable"
    end
    if record.d4_head_sever then return true end
    local ok, err, changed = hide_body_meshes(record, "head")
    if not ok then return false, err end
    local newly_hidden = {}
    for _, unit in ipairs(native_stumps or {}) do
        if not suppressed_native[unit] then newly_hidden[#newly_hidden + 1] = unit end
    end
    local _, failures = hide_native_units(record, native_stumps, "head", "stump")
    if failures > 0 then
        restore_native_units(record, newly_hidden)
        for _, mesh in ipairs(changed) do
            pcall(Unit.set_mesh_visibility, record.visual, mesh, true)
            record.d4_hidden_meshes[mesh] = nil
        end
        return false, "native head stump hide failed"
    end
    record.d4_head_sever = true
    return true
end

function M.hide_exact_carrier(record, carrier, zone, flesh, body_fallback)
    if not alive(carrier) then return false end
    local hidden, failures =
        hide_native_units(record, { carrier }, zone, "carrier", carrier, body_fallback)
    if alive(flesh) then
        local _, flesh_failures =
            hide_native_units(record, { flesh }, zone, "flesh", carrier, body_fallback)
        failures = failures + flesh_failures
    end
    if failures > 0 then
        restore_native_units(record, { carrier, flesh })
    end
    return hidden == 1 and failures == 0
end

function M.native_body_fallback_zone(zone)
    return zone == "torso" or zone == "center_mass"
end

local function body_fallback_ready(record)
    return record and record.native_link == true and alive(record.visual)
        and CHAR_IDS[record.asset and record.asset.name] ~= nil
        and FAMILY_SCALE[record.family] ~= nil
        and type(Unit.num_meshes) == "function"
        and M.supports_body(record)
end

-- Called only after successful native gib(). Lists are the exact body-side
-- units for newly created known zones, including remove/no-carrier routes.
-- No Source mesh masks, pose, bone lengths or native gib tables are changed.
function M.suppress_native_body_stumps(record, before, after_gibs)
    if not body_fallback_ready(record) then return false, "Source corpse unavailable" end
    local failures = 0
    for _, zone in ipairs(NATIVE_BODY_FALLBACK_ZONES) do
        local units = after_gibs and after_gibs[zone]
        if before and before[zone] ~= true and type(units) == "table" then
            local _, failed = hide_native_units(record, units, zone, "stump", nil, true)
            failures = failures + failed
            counters.body_fallback_stump_events = counters.body_fallback_stump_events + 1
        end
    end
    if failures > 0 then
        counters.body_fallback_failures = counters.body_fallback_failures + failures
        return false, "native body stump suppression failed"
    end
    return true
end

-- The queue hook supplies the exact appended carrier and flesh companion.
-- center_mass can reuse an arm resource; zone authority, not its filename,
-- selects this fallback. Unknown/mismatched limb routes retain their policy.
function M.suppress_native_body_carrier(record, zone, carrier, flesh)
    if not M.native_body_fallback_zone(zone) then return false, "not a native body zone" end
    if not body_fallback_ready(record) then return false, "Source corpse unavailable" end
    if not M.hide_exact_carrier(record, carrier, zone, flesh, true) then
        counters.body_fallback_failures = counters.body_fallback_failures + 1
        return false, "native body carrier suppression failed"
    end
    counters.body_fallback_carrier_events = counters.body_fallback_carrier_events + 1
    return true
end

function M.refresh_native_gibs()
    for unit, row in pairs(suppressed_native) do
        if not alive(unit) then
            suppressed_native[unit] = nil
            if row.record.hidden_native_gibs then
                row.record.hidden_native_gibs[unit] = nil
            end
        elseif row.body_fallback and (row.record.native_link ~= true or not alive(row.record.visual)) then
            restore_native_units(row.record, { unit })
        else
            local show = row.body_fallback == true and row.record.native_outline_fallback == true
            local ok = pcall(Unit.set_unit_objects_visibility, unit, show, false)
            if ok then
                counters.native_refreshes = counters.native_refreshes + 1
            else
                counters.native_refresh_failures = counters.native_refresh_failures + 1
            end
        end
    end
end

local function release_suppression(authority)
    for unit, row in pairs(suppressed_native) do
        if row.authority == authority then
            restore_native_units(row.record, { unit })
        end
    end
end

local function retire_cap(record, cut)
    if not record or not record.d4_caps or not cut then return false end
    local cap = record.d4_caps[cut]
    if cap == nil then return false end

    local row = active_caps[cap]
    if row then
        unlink_and_destroy(row.world, cap)
        active_caps[cap] = nil
    end
    record.d4_caps[cut] = nil
    counters.body_cap_retired = counters.body_cap_retired + 1
    return true
end

local function spawn_body_cap(event)
    if not event or not event.record or not alive(event.record.visual) then
        return false, "corpse-side Teletubby visual is no longer alive"
    end

    local state = states[event.required_states[1]]
    if not state or not state.ready then
        return false, "corpse-cap asset is not resident"
    end

    local cap_spec = CAPS[event.cut]
    local body_anchor = cap_spec and required_visual_node(
        event.record, cap_spec.anchor) or nil
    if body_anchor == nil then
        return false, "corpse visual lost cap anchor " .. tostring(cap_spec and cap_spec.anchor)
    end

    local cap
    local ok, err = pcall(function()
        cap = World.spawn_unit_ex(
            event.world,
            state.spec.resource,
            nil,
            Unit.world_pose(event.record.visual, body_anchor)
        )
        if not alive(cap) then
            error("World.spawn_unit_ex returned no live D4 corpse cap")
        end

        World.link_unit(
            event.world, cap, 1,
            event.record.visual, body_anchor,
            World.LINK_MODE_NONE
        )
        Unit.set_local_position(cap, 1, Vector3.zero())
        Unit.set_local_rotation(cap, 1, identity_quaternion())
        Unit.set_local_scale(
            cap, 1,
            Vector3(event.scale, event.scale, event.scale)
        )
        apply_pose_snapshot(cap, event.pose, cap_spec.anchor)
        Unit.set_unit_visibility(cap, true, false)

        event.record.d4_caps = event.record.d4_caps or {}
        retire_cap(event.record, event.cut)
        event.record.d4_caps[event.cut] = cap
        active_caps[cap] = {
            record = event.record,
            cut = event.cut,
            parent_visual = event.record.visual,
            world = event.world,
            anchor_name = cap_spec.anchor,
        }
    end)

    if not ok then
        unlink_and_destroy(event.world, cap)
        warn("spawn_cap_" .. tostring(event.cut), err)
        return false, tostring(err)
    end

    -- The human stump remains visible until the replacement cap is proven
    -- live. Only now attempt to hide the exact stump units created by this
    -- zone sever. If any renderer hide fails, restore all native stumps and
    -- retire the custom cap so presentation fails closed to vanilla.
    local _hidden, hide_failures =
        hide_native_units(
            event.record, event.native_stumps, event.zone, "stump")
    if hide_failures > 0 then
        restore_native_units(event.record, event.native_stumps)
        unlink_and_destroy(event.world, cap)
        active_caps[cap] = nil
        if event.record.d4_caps then
            event.record.d4_caps[event.cut] = nil
        end
        return false, "native stump renderer hide failed"
    end

    counters.body_cap_spawned = counters.body_cap_spawned + 1
    return true, cap
end

local function spawn_detached(event)
    if not event or not alive(event.carrier) then
        return false, "authoritative detached carrier is no longer alive"
    end

    local state = states[event.required_states[1]]
    if not state or not state.ready then
        return false, "D4 detached route asset is not resident"
    end

    local carrier_pose = Unit.world_pose(event.carrier, 1)
    local carrier_rotation = Unit.world_rotation(event.carrier, 1)
    local anchor_position = rebuild_vector3(event.anchor.position)
    local anchor_rotation = rebuild_quaternion(event.anchor.rotation)
    local local_position = Matrix4x4.transform(
        Matrix4x4.inverse(carrier_pose), anchor_position)
    local local_rotation = Quaternion.multiply(
        Quaternion.inverse(carrier_rotation), anchor_rotation)

    local detached
    local ok, err = pcall(function()
        detached = World.spawn_unit_ex(
            event.world,
            state.spec.resource,
            nil,
            Unit.world_pose(event.carrier, 1)
        )
        if not alive(detached) then
            error("World.spawn_unit_ex returned no live D4 detached visual")
        end

        World.link_unit(
            event.world, detached, 1,
            event.carrier, 1,
            World.LINK_MODE_NONE
        )
        Unit.set_local_position(detached, 1, local_position)
        Unit.set_local_rotation(detached, 1, local_rotation)
        Unit.set_local_scale(
            detached, 1,
            Vector3(event.scale, event.scale, event.scale)
        )
        apply_pose_snapshot(detached, event.pose, ROUTES[event.route].anchor)
        Unit.set_unit_visibility(detached, true, false)

        if not M.hide_exact_carrier(
            event.record, event.carrier, event.zone, event.native_flesh) then
            error("native detached carrier renderer hide failed")
        end

        active_detached[detached] = {
            carrier = event.carrier,
            record = event.record,
            world = event.world,
            zone = event.zone,
            route = event.route,
        }
    end)

    if not ok then
        unlink_and_destroy(event.world, detached)
        counters.detached_spawn_failures =
            counters.detached_spawn_failures + 1
        warn("spawn_detached_" .. tostring(event.route), err)
        return false, tostring(err)
    end

    counters.detached_spawned = counters.detached_spawned + 1
    return true, detached
end

local function spawn_event(event)
    if event.kind == "body_cap" then
        return spawn_body_cap(event)
    elseif event.kind == "detached_limb" then
        return spawn_detached(event)
    end
    return false, "unsupported D4 event kind " .. tostring(event.kind)
end

local function queue_or_spawn(event)
    if event_ready(event) then
        return spawn_event(event)
    end

    pending[#pending + 1] = event
    while #pending > MAX_PENDING do table.remove(pending, 1) end
    if event.kind == "detached_limb" then
        counters.detached_queued = counters.detached_queued + 1
    end
    return true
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

function M.commit_body_sever(record, zone, before, snapshot, native_stumps)
    if not record or record.native_link ~= true or not snapshot then
        return nil, "record/snapshot is not D4-capable"
    end

    record.d4_body_severs = record.d4_body_severs or {}
    if record.d4_body_severs[zone] then
        counters.body_duplicate = counters.body_duplicate + 1
        return record.d4_body_severs[zone], "already_committed"
    end

    local route = classify_route(zone, before)
    local route_spec = route and ROUTES[route] or nil
    if not route_spec then
        return nil, "unsupported D4 sever zone " .. tostring(zone)
    end

    local variant = record.asset and record.asset.name
    local scale = FAMILY_SCALE[record.family]
    if not CHAR_IDS[variant] or not scale then
        return nil, "unsupported variant/family"
    end

    local anchor = snapshot.anchors[route_spec.anchor]
    if not anchor then
        return nil, "missing sever-time anchor " .. tostring(route_spec.anchor)
    end

    local ok, hide_err, changed_meshes = hide_body_meshes(record, zone)
    if not ok then return nil, hide_err end

    -- The Source leg is already closed; the abdomen remains on the corpse.
    -- Suppress native stumps without adding the obsolete large hip disk.
    if route_spec.authored_hip_seal then
        local new_stumps = {}
        for _, unit in ipairs(native_stumps or {}) do
            if not suppressed_native[unit] then new_stumps[#new_stumps + 1] = unit end
        end
        local _, failures = hide_native_units(record, native_stumps, zone, "stump")
        if failures > 0 then
            restore_native_units(record, new_stumps)
            for _, mesh in ipairs(changed_meshes) do
                pcall(Unit.set_mesh_visibility, record.visual, mesh, true)
                record.d4_hidden_meshes[mesh] = nil
            end
            return nil, "native hip stump suppression failed; body visibility restored"
        end
    end

    -- An upper segment is detached only after its distal lower segment was
    -- already gone. The old elbow/knee body cap moves with that detached upper
    -- piece, so retire the body-side instance immediately.
    if route_spec.upper_segment and route_spec.distal_cut then
        retire_cap(record, route_spec.distal_cut)
    end

    local sever = {
        kind = "body_sever",
        route = route,
        zone = zone,
        variant = variant,
        family = record.family,
        world = record.world,
        record = record,
        scale = scale,
        anchor = anchor,
        pose = snapshot.pose,
        native_stumps = native_stumps or {},
        spawn_node = route_spec.spawn_node,
        lower_zone = route_spec.lower_zone,
        full_limb = route_spec.full_limb == true,
        upper_segment = route_spec.upper_segment == true,
        authored_hip_seal = route_spec.authored_hip_seal == true,
        proximal_cut = route_spec.proximal_cut,
        distal_cut = route_spec.distal_cut,
    }

    record.d4_body_severs[zone] = sever
    record.d4_pending_severs = record.d4_pending_severs or {}
    record.d4_pending_severs[zone] = sever
    counters.body_committed = counters.body_committed + 1

    if sever.authored_hip_seal then
        counters.body_authored_hip_seals = counters.body_authored_hip_seals + 1
        return sever
    end

    local cap_event = {
        kind = "body_cap",
        route = route,
        zone = zone,
        cut = route_spec.proximal_cut,
        variant = variant,
        world = record.world,
        record = record,
        scale = scale,
        pose = snapshot.pose,
        native_stumps = native_stumps or {},
        required_states = {
            "cap:" .. route_spec.proximal_cut .. ":" .. variant,
        },
    }
    queue_or_spawn(cap_event)

    return sever
end

local function list_contains(values, wanted)
    if type(values) ~= "table" then return false end
    for _, value in ipairs(values) do
        if value == wanted then return true end
    end
    return false
end

function M.capture_authoritative_detached_event(
    record,
    hit_zone_name,
    carrier,
    gib_settings,
    hit_zone_gib_template,
    native_flesh
)
    counters.detached_callbacks = counters.detached_callbacks + 1

    if not record or record.native_link ~= true or not alive(carrier) then
        return nil, "record/carrier unavailable"
    end

    local zone = hit_zone_name and tostring(hit_zone_name) or nil
    local sever = zone and record.d4_pending_severs
        and record.d4_pending_severs[zone] or nil
    if not sever then
        counters.callback_no_pending = counters.callback_no_pending + 1
        return nil, "no pending D4 body sever for callback zone"
    end

    local route_spec = ROUTES[sever.route]
    local actual_spawn_node = gib_settings and gib_settings.gib_spawn_node or nil
    if actual_spawn_node ~= (sever.callback_spawn_node or route_spec.spawn_node) then
        counters.callback_mismatch = counters.callback_mismatch + 1
        return nil,
            "spawn-node mismatch pending=" .. tostring(route_spec.spawn_node)
            .. " actual=" .. tostring(actual_spawn_node)
    end

    local destroys_lower = route_spec.lower_zone
        and list_contains(
            hit_zone_gib_template
                and hit_zone_gib_template.extra_hit_zone_actors_to_destroy,
            route_spec.lower_zone
        )
        or false

    if route_spec.full_limb and not destroys_lower and not sever.authoritative_alias then
        counters.callback_mismatch = counters.callback_mismatch + 1
        return nil,
            "full-limb callback lacks expected lower-zone actor-destroy signal "
            .. tostring(route_spec.lower_zone)
    end
    if route_spec.upper_segment and destroys_lower and not sever.authoritative_alias then
        counters.callback_mismatch = counters.callback_mismatch + 1
        return nil,
            "upper-segment callback unexpectedly has full-limb lower-zone signal "
            .. tostring(route_spec.lower_zone)
    end

    local variant = sever.variant
    if not states["route:" .. sever.route .. ":" .. variant] then
        counters.callback_mismatch = counters.callback_mismatch + 1
        return nil, "missing D4 route state"
    end

    counters.authoritative_carriers = counters.authoritative_carriers + 1
    counters.detached_captured = counters.detached_captured + 1

    return {
        kind = "detached_limb",
        route = sever.route,
        zone = zone,
        variant = variant,
        family = sever.family,
        world = sever.world,
        record = record,
        carrier = carrier,
        native_flesh = native_flesh,
        anchor = sever.anchor,
        pose = sever.pose,
        scale = sever.scale,
        required_states = {
            "route:" .. sever.route .. ":" .. variant,
        },
    }
end

function M.commit_detached_event(record, event)
    if not record or not event then return false end
    if record.d4_pending_severs then
        record.d4_pending_severs[event.zone] = nil
    end
    return queue_or_spawn(event)
end

-- V9 composes waist halves using the accepted Source-pose and renderer owner.
M.apply_pose_snapshot = apply_pose_snapshot
M.capture_pose_snapshot = capture_pose_snapshot
function M.commit_waist_mask(record)
    return hide_body_meshes(record, "waist")
end
function M.rollback_waist_mask(record, changed)
    for _,mesh in ipairs(changed or {})do
        if alive(record.visual) then pcall(Unit.set_mesh_visibility,record.visual,mesh,true) end
        if record.d4_hidden_meshes then record.d4_hidden_meshes[mesh]=nil end
    end
end
function M.retire_upper_caps(record)
    for _, cut in ipairs({ "left_elbow", "right_elbow", "left_shoulder", "right_shoulder" }) do
        retire_cap(record, cut)
    end
end

function M.commit_alias_sever(record, callback_zone, visual_zone, before, snapshot, stumps, spawn_node)
    local allowed = callback_zone == "tentacle" and visual_zone == "upper_left_arm"
        and spawn_node == "j_leftshoulder"
        or callback_zone == "center_mass" and (
            visual_zone == "upper_left_arm" and (spawn_node == "j_leftarm" or spawn_node == "j_leftshoulder")
            or visual_zone == "upper_right_arm" and spawn_node == "j_rightarm")
    if not allowed then return nil, "unverified native alias" end
    local sever, err = M.commit_body_sever(record, visual_zone, before, snapshot, stumps)
    if not sever then return nil, err end
    sever.authoritative_alias = callback_zone
    sever.callback_spawn_node = spawn_node
    record.d4_pending_severs[visual_zone] = nil
    record.d4_pending_severs[callback_zone] = sever
    return sever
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
                if type(api.release) == "function" then
                    pcall(api.release, state.ticket)
                end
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
                function(loaded_ticket, _loaded_asset, load_error)
                    if loaded_ticket ~= state_ref.ticket then return end
                    if load_error then
                        state_ref.ready = false
                        warn("load_" .. state_ref.key, load_error)
                        return
                    end
                    state_ref.ready =
                        type(api.can_get_resource) == "function"
                        and api.can_get_resource(
                            "unit", spec_ref.resource) == true
                    if state_ref.ready then
                        flush_pending()
                    else
                        warn(
                            "missing_" .. state_ref.key,
                            spec_ref.resource
                                .. " is not visible after package load"
                        )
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
            counters.detached_cleaned = counters.detached_cleaned + 1
            cleaned = cleaned + 1
        end
    end
    release_suppression(carrier)
    return cleaned
end

function M.cleanup_record(record)
    if not record then return 0 end

    for i = #pending, 1, -1 do
        local event = pending[i]
        if event and event.record == record then
            table.remove(pending, i)
        end
    end

    local cleaned = 0
    for detached, row in pairs(active_detached) do
        if row.record == record then
            unlink_and_destroy(row.world, detached)
            release_suppression(row.carrier)
            active_detached[detached] = nil
            counters.detached_cleaned = counters.detached_cleaned + 1
            cleaned = cleaned + 1
        end
    end
    for cap, row in pairs(active_caps) do
        if row.record == record then
            unlink_and_destroy(row.world, cap)
            active_caps[cap] = nil
            counters.body_cap_cleaned = counters.body_cap_cleaned + 1
            cleaned = cleaned + 1
        end
    end

    record.d4_caps = nil
    record.d4_pending_severs = nil
    record.d4_body_severs = nil
    record.d4_head_sever = nil
    record.d4_hidden_meshes = nil
    for unit, row in pairs(suppressed_native) do
        if row.record == record and (row.role == "stump" or row.body_fallback) then
            restore_native_units(record, { unit })
        end
    end
    return cleaned
end

local function cap_pose_bindings(record, cap, anchor)
    local bindings = {}
    local seen = {}
    local function add(name, source_node)
        if not name or not source_node or seen[name] or name == anchor then return end
        seen[name] = true
        if Unit.has_node(cap, name) then
            bindings[#bindings + 1] = {source = source_node, target = Unit.node(cap, name)}
        end
    end
    for _, joint in ipairs(record.pose_nodes or {}) do add(joint[6], joint[2]) end
    for _, name in ipairs(EXTRA_POSE_NODES) do
        if not seen[name] then add(name, required_visual_node(record, name)) end
    end
    return bindings
end

function M.refresh_record_caps(record)
    M.refresh_body_meshes(record)
    if not record or not alive(record.visual) or not record.d4_caps then return end
    local vectors, quaternions, matrices = Script.temp_count()
    local ok, err = pcall(function()
        for _, cap in pairs(record.d4_caps) do
            local row = active_caps[cap]
            if row and alive(cap) then
                if not row.pose_bindings then
                    row.pose_bindings = cap_pose_bindings(record, cap, row.anchor_name)
                end
                -- Store plain elements only. A cap only needs nodes present in
                -- its mini-rig; unchanged local rotations need no engine write.
                for _, binding in ipairs(row.pose_bindings) do
                    local q = Unit.local_rotation(record.visual, binding.source)
                    local x, y, z, w = Quaternion.to_elements(q)
                    if x ~= binding.x or y ~= binding.y or z ~= binding.z or w ~= binding.w then
                        Unit.set_local_rotation(cap, binding.target, q)
                        binding.x, binding.y, binding.z, binding.w = x, y, z, w
                        counters.pose_writes = counters.pose_writes + 1
                    end
                end
                counters.cap_pose_refreshes = counters.cap_pose_refreshes + 1
            end
        end
    end)
    Script.set_temp_count(vectors, quaternions, matrices)
    if not ok then
        counters.cap_pose_failures = counters.cap_pose_failures + 1
        warn("cap_pose_refresh", err)
    end
    return ok
end

function M.update(dt)
    -- Native suppression runs once after animation in WorldManager.update.
    cleanup_clock = cleanup_clock + (tonumber(dt) or 0)
    if cleanup_clock < CLEANUP_INTERVAL then return end
    cleanup_clock = 0

    for detached, row in pairs(active_detached) do
        if not alive(detached) then
            active_detached[detached] = nil
        elseif not alive(row.carrier) then
            unlink_and_destroy(row.world, detached)
            active_detached[detached] = nil
            counters.detached_cleaned = counters.detached_cleaned + 1
        end
    end

    for cap, row in pairs(active_caps) do
        if not alive(cap) then
            active_caps[cap] = nil
            if row.record and row.record.d4_caps then
                row.record.d4_caps[row.cut] = nil
            end
        elseif not alive(row.parent_visual) then
            unlink_and_destroy(row.world, cap)
            active_caps[cap] = nil
            counters.body_cap_cleaned = counters.body_cap_cleaned + 1
            if row.record and row.record.d4_caps then
                row.record.d4_caps[row.cut] = nil
            end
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
    for unit, row in pairs(suppressed_native) do
        restore_native_units(row.record, { unit })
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
    local route_ready = 0
    local cap_ready = 0
    for _, state in ipairs(state_order) do
        if state.ready then
            ready = ready + 1
            if state.kind == "route" then
                route_ready = route_ready + 1
            else
                cap_ready = cap_ready + 1
            end
        end
    end

    local active_detached_count = 0
    for _ in pairs(active_detached) do
        active_detached_count = active_detached_count + 1
    end
    local active_cap_count = 0
    for _ in pairs(active_caps) do active_cap_count = active_cap_count + 1 end

    local snapshot = {}
    for key, value in pairs(counters) do snapshot[key] = value end
    snapshot.ready = ready
    snapshot.total = #state_order
    snapshot.route_ready = route_ready
    snapshot.route_total = 48
    snapshot.cap_ready = cap_ready
    snapshot.cap_total = 32
    snapshot.pending = #pending
    snapshot.active_detached = active_detached_count
    snapshot.active_caps = active_cap_count
    return snapshot
end

function M.supported_zone(zone)
    return zone ~= nil and ZONES[tostring(zone)] ~= nil
end

return M
