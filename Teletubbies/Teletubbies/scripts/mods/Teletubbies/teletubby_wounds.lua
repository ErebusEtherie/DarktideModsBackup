-- V16 forwards mapped original wounds after native isolation/relink.
-- Historical patch helpers are unreachable in the installed native path.
local M = {}

-- Native Darktide WoundMaterials still runs on the hidden gameplay enemy so
-- networking/gib logic remains untouched, but it is NEVER applied to the
-- Teletubby replacement. Stock projection decals were retired after producing
-- rectangular/band-like artifacts; visible wounds now use only the project-owned
-- irregular geometry patch. PrismaticGore spray/world blood remain independent.

-- V2 Prototype B / production presentation: a project-owned static wound mesh.
-- Prototype A proved that the stock blood projection UNIT can be package-loaded
-- and spawned successfully but still renders no visible mark when owned by the
-- Teletubby source bone, so the stock projection resource is retired here.
-- The custom unit is compiled/staged by scripts/Build-WoundPatch.ps1 and
-- requires the Custom Assets patcher after installation.
local PATCH_PROBE_UNIT = "content/mods/teletubbies/wound_patch"
local PATCH_PROBE_PACKAGE_REF = "TeletubbiesWoundPatchV2"
local runtime_mod = nil
local PATCH_PROBE_SIZES = {
    small = 0.85,
    medium = 1.00,
    large = 1.25,
}

-- Production V2 presentation uses the same project-owned geometry that passed
-- the manual visual gate, but at a more readable uniform scale. Keep the patch
-- count bounded per enemy so rapid multi-hit combat cannot accumulate unbounded
-- render units.
local PRODUCTION_PACKAGE_REF = PATCH_PROBE_PACKAGE_REF .. "Production"
local PRODUCTION_REFERENCE_REGION = 0.045
local PRODUCTION_MIN_SCALE = 1.15
local PRODUCTION_MAX_SCALE = 16.00
local PRODUCTION_TIER_LONG_DIMENSIONS = {
    [1] = 0.045, -- intended visual class: small torso wound
    [2] = 0.085, -- intended visual class: medium torso wound
    [3] = 0.140, -- intended visual class: large torso wound
}
-- Empirical local scales are grounded by the 2026-10-04 direct visual gates.
-- Unit.box proved unsuitable for measuring the rendered linked patch: it
-- reported 0.028 m both before and after changing local scale up to 16.0.
-- Therefore production uses the observed local-scale visual ladder directly.
local PRODUCTION_TORSO_LOCAL_SCALES = {
    [1] = 5.0,
    [2] = 10.0,
    [3] = 16.0,
}
local PRODUCTION_SURFACE_PROFILE = "curved_v2"
local PRODUCTION_DIRECTIONAL_MULTIPLIER = 1.15
local PRODUCTION_TIER_SEQUENCE = {
    small = 1,
    medium = 2,
    large = 3,
}
local PRODUCTION_MAX_PATCHES_PER_RECORD = 6
local PRODUCTION_MAX_PENDING = 32
-- Measured against all four authored Teletubby source meshes with Blender BVH
-- raycasts along the project's +Y front direction, then converted by the
-- native-link build scale. Each value places the patch root about 4 mm beyond
-- the actual torso surface instead of the old guessed offsets that buried it
-- 12.3–20.3 cm inside the body.
local PATCH_PROBE_SURFACE_OFFSETS = {
    tb_spine2 = 0.2942,
    tb_spine1 = 0.3162,
    tb_spine = 0.3265,
    tb_hips = 0.2623,
    ["ValveBiped.Bip01_Spine2"] = 0.2942,
    ["ValveBiped.Bip01_Spine1"] = 0.3162,
    ["ValveBiped.Bip01_Spine"] = 0.3265,
    ["ValveBiped.Bip01_Pelvis"] = 0.2623,
}
local PATCH_PROBE_DEFAULT_SURFACE_OFFSET = 0.3265

-- Diagnostic-only visibility array. This deliberately bypasses body linking and
-- the normal measured torso placement: six oversized copies are spawned in open
-- world space around the source bone. If none of these render, the remaining
-- fault is inside the custom UNIT/material/renderer path rather than attachment,
-- torso placement, scale or culling against the Teletubby body.
local PATCH_VISIBILITY_SCALE = 12.0
local PATCH_VISIBILITY_DISTANCE = 0.55
local PATCH_VISIBILITY_UP_DISTANCE = 0.70

-- Stock projection decals remain retired: the user-visible result was a broad
-- rectangular/band-like artefact on the rounded replacement. Production wound
-- presentation now uses only the project-owned irregular geometry patch.
-- Native hidden-unit wound gameplay and PrismaticGore spray/ground blood remain.
local LOCAL_OFFSET_MULTIPLIER = 1.0
local SURFACE_EPSILON = 0.006

local function region_extent(target_name)
    local name = tostring(target_name or "")
    -- Reuse the old per-region size policy only as a compact target dimension.
    -- It no longer creates a projection volume; production uses real geometry.
    if name:find("foot", 1, true) or name:find("toe", 1, true) or name:find("hand", 1, true) then
        return 0.024
    end
    if name:find("head", 1, true) or name:find("neck", 1, true) then return 0.030 end
    if name:find("forearm", 1, true) or name:find("leg", 1, true) then return 0.030 end
    if name:find("arm", 1, true) or name:find("upleg", 1, true) then return 0.035 end
    if name:find("spine", 1, true) or name:find("hips", 1, true) then return 0.045 end
    return 0.034
end

local function is_directional_shape(wound_shape)
    local shape = tostring(wound_shape or "")
    return shape:find("slash", 1, true) ~= nil
end

local function production_patch_scale(target_name, wound_shape, sequence)
    -- Presentation tiers are driven by our own successful production-spawn
    -- sequence, never Darktide wound_index.
    local ordinal = tonumber(sequence) or 1
    local tier = ((math.max(1, ordinal) - 1) % 3) + 1

    local target_ratio = region_extent(target_name) / PRODUCTION_REFERENCE_REGION
    local target_world_long = PRODUCTION_TIER_LONG_DIMENSIONS[tier] * target_ratio
    local scale = PRODUCTION_TORSO_LOCAL_SCALES[tier] * target_ratio

    if is_directional_shape(wound_shape) then
        target_world_long = target_world_long * PRODUCTION_DIRECTIONAL_MULTIPLIER
        scale = scale * PRODUCTION_DIRECTIONAL_MULTIPLIER
    end

    return math.max(PRODUCTION_MIN_SCALE, math.min(PRODUCTION_MAX_SCALE, scale)),
        tier, target_world_long
end

local function nearest_mapping(record, hit_actor_node_index, hit_world_position)
    local state = record.teletubby_wounds
    if not state then return nil end

    local exact = state.by_target[hit_actor_node_index]
    if exact then return exact end

    local best, best_dist
    for _, entry in ipairs(state.mappings) do
        local ok, position = pcall(Unit.world_position, record.unit, entry.target_node)
        if ok and position then
            local dist = Vector3.distance_squared(position, hit_world_position)
            if best_dist == nil or dist < best_dist then
                best, best_dist = entry, dist
            end
        end
    end
    return best
end

local function mapped_hit(record, entry, hit_world_position)
    local native_pose = Unit.world_pose(record.unit, entry.target_node)
    local local_hit = Matrix4x4.transform(Matrix4x4.inverse(native_pose), hit_world_position)
    local_hit = Vector3.multiply(local_hit, LOCAL_OFFSET_MULTIPLIER)

    local source_pose = Unit.world_pose(record.visual, entry.source_node)
    local mapped_world = Matrix4x4.transform(source_pose, local_hit)
    local source_center = Unit.world_position(record.visual, entry.source_node)
    local normal = mapped_world - source_center

    if Vector3.dot(normal, normal) < 0.000001 then
        normal = mapped_world - Unit.world_position(record.visual, 1)
    end
    if Vector3.dot(normal, normal) < 0.000001 then
        normal = Quaternion.forward(Unit.world_rotation(record.visual, entry.source_node))
    end

    normal = Vector3.normalize(normal)
    mapped_world = mapped_world + normal * SURFACE_EPSILON

    local source_rotation = Unit.world_rotation(record.visual, entry.source_node)
    local tangent = Quaternion.forward(source_rotation)
    tangent = tangent - normal * Vector3.dot(tangent, normal)

    if Vector3.dot(tangent, tangent) < 0.000001 then
        tangent = Quaternion.right(source_rotation)
        tangent = tangent - normal * Vector3.dot(tangent, normal)
    end
    if Vector3.dot(tangent, tangent) < 0.000001 then
        tangent = Vector3.cross(Vector3.up(), normal)
    end
    if Vector3.dot(tangent, tangent) < 0.000001 then
        tangent = Vector3.cross(Vector3.right(), normal)
    end

    tangent = Vector3.normalize(tangent)
    return mapped_world, normal, Quaternion.look(tangent, normal)
end

local function clear_patch_probe(record)
    local state = record.teletubby_wounds
    if not state then return 0 end

    -- Invalidate any outstanding async package callback first.
    state.prototype_generation = (state.prototype_generation or 0) + 1

    local destroyed = 0
    for _, unit in ipairs(state.prototype_units or {}) do
        if unit and Unit.alive(unit) then
            local ok = pcall(World.destroy_unit, record.world, unit)
            if ok then destroyed = destroyed + 1 end
        end
    end
    state.prototype_units = {}

    if state.prototype_ticket and state.prototype_api
        and type(state.prototype_api.release) == "function" then
        pcall(state.prototype_api.release, state.prototype_ticket)
    end
    state.prototype_ticket = nil
    state.prototype_api = nil
    state.prototype_pending = false
    return destroyed
end

local function clear_production_patches(record)
    local state = record.teletubby_wounds
    if not state then return 0 end

    local destroyed = 0
    for _, unit in ipairs(state.production_units or {}) do
        if unit and Unit.alive(unit) then
            local ok = pcall(World.destroy_unit, record.world, unit)
            if ok then destroyed = destroyed + 1 end
        end
    end
    state.production_units = {}
    return destroyed
end

local function torso_mapping(state)
    -- Native-link pose_nodes expose compiled Source-chain names (tb_*), while
    -- legacy records can still expose original Source names. Prefer chest/spine
    -- over the pelvis so the manual sentinel is easy to inspect.
    local priorities = {
        "tb_spine2",
        "tb_spine1",
        "tb_spine",
        "tb_hips",
        "ValveBiped.Bip01_Spine2",
        "ValveBiped.Bip01_Spine1",
        "ValveBiped.Bip01_Spine",
        "ValveBiped.Bip01_Pelvis",
    }
    for _, wanted in ipairs(priorities) do
        for _, entry in ipairs(state.mappings or {}) do
            if entry.source_name == wanted then return entry end
        end
    end
    return state.mappings and state.mappings[1] or nil
end

local function spawn_patch_probe(record, size_name)
    local state = record.teletubby_wounds
    if not state or not Unit.alive(record.visual) then
        return false, "NO_LIVE_VISUAL"
    end

    local entry = torso_mapping(state)
    if not entry then return false, "NO_SOURCE_BONE_MAPPING" end

    local size = PATCH_PROBE_SIZES[size_name] or PATCH_PROBE_SIZES.small
    local source_node = entry.source_node
    local root_rotation = Unit.world_rotation(record.visual, 1)
    local normal = Quaternion.forward(root_rotation)
    local tangent = Quaternion.right(root_rotation)
    local source_position = Unit.world_position(record.visual, source_node)
    local surface_offset = PATCH_PROBE_SURFACE_OFFSETS[entry.source_name]
        or PATCH_PROBE_DEFAULT_SURFACE_OFFSET
    local world_position = source_position + normal * surface_offset
    local world_rotation = Quaternion.look(tangent, normal)

    local patch = World.spawn_unit_ex(
        record.world, PATCH_PROBE_UNIT, nil, world_position, world_rotation)
    if not patch then return false, "WORLD_SPAWN_RETURNED_NIL" end

    local parent_pose = Unit.world_pose(record.visual, source_node)
    local local_position = Matrix4x4.transform(
        Matrix4x4.inverse(parent_pose), world_position)
    local local_rotation = Quaternion.multiply(
        Quaternion.inverse(Unit.world_rotation(record.visual, source_node)),
        world_rotation)

    World.link_unit(
        record.world, patch, 1, record.visual, source_node, World.LINK_MODE_NONE)
    Unit.set_local_position(patch, 1, local_position)
    Unit.set_local_rotation(patch, 1, local_rotation)
    -- Prototype B owns its actual 2–3 cm geometry. Scale variants are uniform,
    -- so the patch silhouette is never stretched into a rectangular band.
    Unit.set_local_scale(patch, 1, Vector3(size, size, size))

    state.prototype_units = {patch}
    state.prototype_source_name = entry.source_name
    state.prototype_size = size

    return true, string.format(
        "SPAWNED_CUSTOM_PATCH source=%s scale=%.2f offset=%.3f",
        tostring(entry.source_name), size, surface_offset)
end


local function spawn_production_tier_probe(record, tier_name)
    local state = record.teletubby_wounds
    if not state or not Unit.alive(record.visual) then
        return false, "NO_LIVE_VISUAL"
    end

    local entry = torso_mapping(state)
    if not entry then return false, "NO_SOURCE_BONE_MAPPING" end

    tier_name = PRODUCTION_TIER_SEQUENCE[tier_name] and tier_name or "large"
    local sequence = PRODUCTION_TIER_SEQUENCE[tier_name]
    local scale, tier, target_world_long = production_patch_scale(
        entry.target_name, "vertical_slash", sequence)

    local source_node = entry.source_node
    local root_rotation = Unit.world_rotation(record.visual, 1)
    local normal = Quaternion.forward(root_rotation)
    local tangent = Quaternion.right(root_rotation)
    local source_position = Unit.world_position(record.visual, source_node)
    local surface_offset = PATCH_PROBE_SURFACE_OFFSETS[entry.source_name]
        or PATCH_PROBE_DEFAULT_SURFACE_OFFSET
    local world_position = source_position + normal * surface_offset
    local world_rotation = Quaternion.look(tangent, normal)

    local patch = World.spawn_unit_ex(
        record.world, PATCH_PROBE_UNIT, nil, world_position, world_rotation)
    if not patch then return false, "WORLD_SPAWN_RETURNED_NIL" end

    local parent_pose = Unit.world_pose(record.visual, source_node)
    local local_position = Matrix4x4.transform(
        Matrix4x4.inverse(parent_pose), world_position)
    local local_rotation = Quaternion.multiply(
        Quaternion.inverse(Unit.world_rotation(record.visual, source_node)),
        world_rotation)

    World.link_unit(
        record.world, patch, 1, record.visual, source_node, World.LINK_MODE_NONE)
    Unit.set_local_position(patch, 1, local_position)
    Unit.set_local_rotation(patch, 1, local_rotation)
    Unit.set_local_scale(patch, 1, Vector3(scale, scale, scale))

    state.prototype_units = {patch}
    state.prototype_source_name = entry.source_name
    state.prototype_size = scale

    return true, string.format(
        "TIER_PROBE_SPAWNED tier=%s tier_id=%d source=%s local_scale=%.2f target_world_long=%.3f surface_profile=%s offset=%.3f",
        tier_name, tier, tostring(entry.source_name), scale,
        target_world_long, PRODUCTION_SURFACE_PROFILE, surface_offset)
end


local function spawn_patch_visibility_array(record)
    local state = record.teletubby_wounds
    if not state or not Unit.alive(record.visual) then
        return false, "NO_LIVE_VISUAL"
    end

    local entry = torso_mapping(state)
    if not entry then return false, "NO_SOURCE_BONE_MAPPING" end

    local source_position = Unit.world_position(record.visual, entry.source_node)
    local root_rotation = Unit.world_rotation(record.visual, 1)
    local forward = Vector3.normalize(Quaternion.forward(root_rotation))
    local right = Vector3.normalize(Quaternion.right(root_rotation))
    local up = Vector3.up()

    local d = PATCH_VISIBILITY_DISTANCE
    local u = PATCH_VISIBILITY_UP_DISTANCE
    local probes = {
        {name = "front", offset = forward * d, tangent = right, normal = forward},
        {name = "back", offset = forward * -d, tangent = right, normal = forward * -1},
        {name = "right", offset = right * d, tangent = forward, normal = right},
        {name = "left", offset = right * -d, tangent = forward, normal = right * -1},
        {name = "up", offset = up * u, tangent = right, normal = up},
        {name = "front_far", offset = forward * (d * 1.65), tangent = right, normal = forward},
    }

    local spawned = {}
    for _, spec in ipairs(probes) do
        local position = source_position + spec.offset
        local rotation = Quaternion.look(spec.tangent, spec.normal)
        local patch = World.spawn_unit_ex(
            record.world, PATCH_PROBE_UNIT, nil, position, rotation)

        if not patch then
            for _, prior in ipairs(spawned) do
                if prior and Unit.alive(prior) then
                    pcall(World.destroy_unit, record.world, prior)
                end
            end
            return false, "VISIBILITY_ARRAY_WORLD_SPAWN_RETURNED_NIL:" .. spec.name
        end

        Unit.set_local_scale(
            patch, 1,
            Vector3(PATCH_VISIBILITY_SCALE, PATCH_VISIBILITY_SCALE, PATCH_VISIBILITY_SCALE))
        spawned[#spawned + 1] = patch
    end

    state.prototype_units = spawned
    state.prototype_source_name = entry.source_name
    state.prototype_size = PATCH_VISIBILITY_SCALE

    return true, string.format(
        "VISIBILITY_ARRAY_SPAWNED count=%d source=%s scale=%.1f distance=%.2f up=%.2f unlinked=true",
        #spawned, tostring(entry.source_name), PATCH_VISIBILITY_SCALE,
        PATCH_VISIBILITY_DISTANCE, PATCH_VISIBILITY_UP_DISTANCE)
end

function M.prepare_record(record)
    if not record.visual or not record.pose_nodes then return false end

    local state = record.teletubby_wounds or {
        mappings = {},
        by_target = {},
        pending_source_data = nil,
        pending_index = nil,
        pending_overlay = nil,
        overlays_created = 0,
        overlay_failures = 0,
        unlinked_overlays = 0,
        prototype_units = {},
        production_units = {},
        production_sequence = 0,
        prototype_source_name = nil,
        prototype_size = nil,
        prototype_generation = 0,
        prototype_pending = false,
        prototype_ticket = nil,
        prototype_api = nil,
    }
    state.mappings = {}
    state.by_target = {}

    for _, joint in ipairs(record.pose_nodes) do
        local entry = {
            target_node = joint[1],
            source_node = joint[2],
            target_name = joint[5],
            source_name = joint[6],
        }
        state.mappings[#state.mappings + 1] = entry
        state.by_target[entry.target_node] = entry
    end

    record.teletubby_wounds = state
    return #state.mappings > 0
end

function M.initialize_record(record)
    return M.prepare_record(record)
end

function M.clear_record(record)
    clear_patch_probe(record)
    clear_production_patches(record)
    record.teletubby_wounds = nil
end

function M.prototype_clear(record)
    return clear_patch_probe(record)
end

function M.prototype_probe(record, size_name, notify)
    if not record or not record.visual or not Unit.alive(record.visual) then
        return false, "NO_LIVE_TELETUBBY"
    end
    if not record.teletubby_wounds and not M.prepare_record(record) then
        return false, "NO_WOUND_MAPPING"
    end

    clear_patch_probe(record)
    size_name = PATCH_PROBE_SIZES[size_name] and size_name or "small"

    local state = record.teletubby_wounds
    local generation = state.prototype_generation

    local function do_spawn()
        if state.prototype_generation ~= generation then
            return false, "CANCELLED"
        end
        if not record.visual or not Unit.alive(record.visual) then
            return false, "VISUAL_DESPAWNED"
        end
        local ok, spawned, detail = pcall(spawn_patch_probe, record, size_name)
        if not ok then
            return false, "SPAWN_ERROR: " .. tostring(spawned)
        end
        return spawned, detail
    end

    local custom_assets = type(get_mod) == "function" and get_mod("CustomAssets") or nil
    if not custom_assets or type(custom_assets.is_api_compatible) ~= "function"
        or custom_assets.is_api_compatible(1) ~= true
        or type(custom_assets.acquire_resource) ~= "function" then
        return false, "CUSTOM_ASSETS_API_1_REQUIRED"
    end
    if not runtime_mod then
        return false, "CUSTOM_ASSETS_OWNER_UNAVAILABLE"
    end

    state.prototype_pending = true

    local function callback(loaded_ticket, loaded_resource, load_error)
        if state.prototype_generation ~= generation then return end
        if state.prototype_ticket ~= loaded_ticket then return end
        state.prototype_pending = false

        if load_error then
            if notify then
                notify("Teletubby wound patch probe FAILED: CUSTOM_ASSET_LOAD_FAILED: "
                    .. tostring(load_error))
            end
            return
        end

        local spawned, detail = do_spawn()
        if notify then
            if spawned then
                notify("Teletubby wound patch probe: " .. tostring(detail))
            else
                notify("Teletubby wound patch probe FAILED: " .. tostring(detail))
            end
        end
    end

    local ticket, acquire_error = custom_assets.acquire_resource(
        runtime_mod,
        "unit",
        PATCH_PROBE_UNIT,
        callback,
        {
            prioritize = true,
            resident = true,
            reference_name = PATCH_PROBE_PACKAGE_REF,
        }
    )
    if not ticket then
        state.prototype_pending = false
        return false, "CUSTOM_PATCH_NOT_REGISTERED: " .. tostring(acquire_error)
    end

    state.prototype_ticket = ticket
    state.prototype_api = custom_assets
    return true, "CUSTOM_ASSET_LOADING"
end


function M.production_tier_probe(record, tier_name, notify)
    if not record or not record.visual or not Unit.alive(record.visual) then
        return false, "NO_LIVE_TELETUBBY"
    end
    if not record.teletubby_wounds and not M.prepare_record(record) then
        return false, "NO_WOUND_MAPPING"
    end

    clear_patch_probe(record)
    tier_name = PRODUCTION_TIER_SEQUENCE[tier_name] and tier_name or "large"

    local state = record.teletubby_wounds
    local generation = state.prototype_generation

    local function do_spawn()
        if state.prototype_generation ~= generation then
            return false, "CANCELLED"
        end
        if not record.visual or not Unit.alive(record.visual) then
            return false, "VISUAL_DESPAWNED"
        end
        local ok, spawned, detail = pcall(
            spawn_production_tier_probe, record, tier_name)
        if not ok then
            return false, "TIER_PROBE_SPAWN_ERROR: " .. tostring(spawned)
        end
        return spawned, detail
    end

    local custom_assets = type(get_mod) == "function" and get_mod("CustomAssets") or nil
    if not custom_assets or type(custom_assets.is_api_compatible) ~= "function"
        or custom_assets.is_api_compatible(1) ~= true
        or type(custom_assets.acquire_resource) ~= "function" then
        return false, "CUSTOM_ASSETS_API_1_REQUIRED"
    end
    if not runtime_mod then
        return false, "CUSTOM_ASSETS_OWNER_UNAVAILABLE"
    end

    state.prototype_pending = true

    local function callback(loaded_ticket, loaded_resource, load_error)
        if state.prototype_generation ~= generation then return end
        if state.prototype_ticket ~= loaded_ticket then return end
        state.prototype_pending = false

        if load_error then
            if notify then
                notify("Teletubby production tier probe FAILED: CUSTOM_ASSET_LOAD_FAILED: "
                    .. tostring(load_error))
            end
            return
        end

        local spawned, detail = do_spawn()
        if notify then
            if spawned then
                notify("Teletubby production tier probe: " .. tostring(detail))
            else
                notify("Teletubby production tier probe FAILED: " .. tostring(detail))
            end
        end
    end

    local ticket, acquire_error = custom_assets.acquire_resource(
        runtime_mod,
        "unit",
        PATCH_PROBE_UNIT,
        callback,
        {
            prioritize = true,
            resident = true,
            reference_name = PATCH_PROBE_PACKAGE_REF .. "TierProbe",
        }
    )
    if not ticket then
        state.prototype_pending = false
        return false, "CUSTOM_PATCH_NOT_REGISTERED: " .. tostring(acquire_error)
    end

    state.prototype_ticket = ticket
    state.prototype_api = custom_assets
    return true, "CUSTOM_ASSET_LOADING"
end


function M.prototype_visibility_probe(record, notify)
    if not record or not record.visual or not Unit.alive(record.visual) then
        return false, "NO_LIVE_TELETUBBY"
    end
    if not record.teletubby_wounds and not M.prepare_record(record) then
        return false, "NO_WOUND_MAPPING"
    end

    clear_patch_probe(record)

    local state = record.teletubby_wounds
    local generation = state.prototype_generation

    local function do_spawn()
        if state.prototype_generation ~= generation then
            return false, "CANCELLED"
        end
        if not record.visual or not Unit.alive(record.visual) then
            return false, "VISUAL_DESPAWNED"
        end
        local ok, spawned, detail = pcall(spawn_patch_visibility_array, record)
        if not ok then
            return false, "VISIBILITY_ARRAY_SPAWN_ERROR: " .. tostring(spawned)
        end
        return spawned, detail
    end

    local custom_assets = type(get_mod) == "function" and get_mod("CustomAssets") or nil
    if not custom_assets or type(custom_assets.is_api_compatible) ~= "function"
        or custom_assets.is_api_compatible(1) ~= true
        or type(custom_assets.acquire_resource) ~= "function" then
        return false, "CUSTOM_ASSETS_API_1_REQUIRED"
    end
    if not runtime_mod then
        return false, "CUSTOM_ASSETS_OWNER_UNAVAILABLE"
    end

    state.prototype_pending = true

    local function callback(loaded_ticket, loaded_resource, load_error)
        if state.prototype_generation ~= generation then return end
        if state.prototype_ticket ~= loaded_ticket then return end
        state.prototype_pending = false

        if load_error then
            if notify then
                notify("Teletubby wound visibility probe FAILED: CUSTOM_ASSET_LOAD_FAILED: "
                    .. tostring(load_error))
            end
            return
        end

        local spawned, detail = do_spawn()
        if notify then
            if spawned then
                notify("Teletubby wound visibility probe: " .. tostring(detail))
            else
                notify("Teletubby wound visibility probe FAILED: " .. tostring(detail))
            end
        end
    end

    local ticket, acquire_error = custom_assets.acquire_resource(
        runtime_mod,
        "unit",
        PATCH_PROBE_UNIT,
        callback,
        {
            prioritize = true,
            resident = true,
            reference_name = PATCH_PROBE_PACKAGE_REF .. "Visibility",
        }
    )
    if not ticket then
        state.prototype_pending = false
        return false, "CUSTOM_PATCH_NOT_REGISTERED: " .. tostring(acquire_error)
    end

    state.prototype_ticket = ticket
    state.prototype_api = custom_assets
    return true, "CUSTOM_ASSET_LOADING"
end

function M.install(context)
    local mod = context.mod
    runtime_mod = mod
    local records = context.records
    local alive = context.alive
    local report = context.report
    local copy_scaled_pose = context.copy_scaled_pose
    local restore_visual_after_native_wound = context.restore_visual_after_native_wound
    local on_native_calculated = context.on_native_calculated
    local on_native_applied = context.on_native_applied
    -- Presentation can be parked independently from native wound isolation.
    -- This keeps Darktide's authoritative wound/gib gameplay path intact while
    -- suppressing the project-owned geometry patch during the custom-gib phase.
    local presentation_enabled = context.presentation_enabled ~= false
    local installed = false

    if mod.command and not on_native_applied then
        local function first_live_patch_record()
            for _, record in pairs(records) do
                if record.visual and alive(record.visual) and not record.dead then
                    return record
                end
            end
            return nil
        end

        mod:command("teletubbies_wound_patch_probe",
            "Spawn V2 body-owned wound patch: small, medium or large",
            function(size_name)
                local record = first_live_patch_record()
                if not record then
                    mod:echo("No live Teletubby visual for wound patch probe")
                    return
                end
                local ok, detail = M.prototype_probe(
                    record, tostring(size_name or "small"),
                    function(message) mod:echo(message) end)
                if ok then
                    mod:echo("Teletubby wound patch probe: %s", tostring(detail))
                else
                    mod:echo("Teletubby wound patch probe FAILED: %s", tostring(detail))
                end
            end)


        mod:command("teletubbies_wound_tier_probe",
            "Spawn exact production wound size tier: small, medium or large",
            function(tier_name)
                local record = first_live_patch_record()
                if not record then
                    mod:echo("No live Teletubby visual for production tier probe")
                    return
                end
                local ok, detail = M.production_tier_probe(
                    record, tostring(tier_name or "large"),
                    function(message) mod:echo(message) end)
                if ok then
                    mod:echo("Teletubby production tier probe: %s", tostring(detail))
                else
                    mod:echo("Teletubby production tier probe FAILED: %s", tostring(detail))
                end
            end)


        mod:command("teletubbies_wound_patch_visibility_probe",
            "Spawn six oversized unlinked WoundPatch visibility sentinels",
            function()
                local record = first_live_patch_record()
                if not record then
                    mod:echo("No live Teletubby visual for wound visibility probe")
                    return
                end
                local ok, detail = M.prototype_visibility_probe(
                    record, function(message) mod:echo(message) end)
                if ok then
                    mod:echo("Teletubby wound visibility probe: %s", tostring(detail))
                else
                    mod:echo("Teletubby wound visibility probe FAILED: %s", tostring(detail))
                end
            end)

        mod:command("teletubbies_wound_patch_clear",
            "Clear every V2 project-owned wound patch",
            function()
                local destroyed = 0
                local touched = 0
                for _, record in pairs(records) do
                    if record.teletubby_wounds then
                        touched = touched + 1
                        destroyed = destroyed + (M.prototype_clear(record) or 0)
                        destroyed = destroyed + clear_production_patches(record)
                    end
                end
                mod:echo(
                    "Teletubby wound patch cleared: %d unit(s) across %d record(s)",
                    destroyed, touched)
            end)
    end

    local stats = {
        native_applies = 0,
        native_apply_failures = 0,
        overlays_staged = 0,
        overlays_created = 0,
        overlay_failures = 0,
        mapping_failures = 0,
        unlinked_overlays = 0,
    }

    local production_asset = {
        api = nil,
        ticket = nil,
        ready = false,
        loading = false,
        pending = {},
    }

    local function remember_production_patch(record, patch)
        local state = record.teletubby_wounds
        if not state then return false end
        state.production_units = state.production_units or {}
        state.production_units[#state.production_units + 1] = patch

        while #state.production_units > PRODUCTION_MAX_PATCHES_PER_RECORD do
            local oldest = table.remove(state.production_units, 1)
            if oldest and Unit.alive(oldest) then
                pcall(World.destroy_unit, record.world, oldest)
            end
        end
        return true
    end

    local function spawn_production_patch(record, overlay)
        if not overlay or not alive(record.visual) then return false end
        if not record.teletubby_wounds then return false end

        local ok, result = pcall(function()
            local mapped_world, _, rotation = mapped_hit(
                record, overlay.entry, overlay.hit_world_position)
            local source_node = overlay.entry.source_node
            local parent_pose = Unit.world_pose(record.visual, source_node)
            local local_position = Matrix4x4.transform(
                Matrix4x4.inverse(parent_pose), mapped_world)
            local local_rotation = Quaternion.multiply(
                Quaternion.inverse(Unit.world_rotation(record.visual, source_node)),
                rotation)
            local state = record.teletubby_wounds
            local next_sequence = (state.production_sequence or 0) + 1
            local scale, size_tier, target_world_long = production_patch_scale(
                overlay.entry.target_name, overlay.wound_shape, next_sequence)

            local patch = World.spawn_unit_ex(
                record.world, PATCH_PROBE_UNIT, nil, mapped_world, rotation)
            if not patch then error("WORLD_SPAWN_RETURNED_NIL") end

            World.link_unit(
                record.world, patch, 1, record.visual, source_node, World.LINK_MODE_NONE)
            Unit.set_local_position(patch, 1, local_position)
            Unit.set_local_rotation(patch, 1, local_rotation)
            Unit.set_local_scale(patch, 1, Vector3(scale, scale, scale))
            remember_production_patch(record, patch)
            state.production_sequence = next_sequence
            state.last_production_scale = scale
            state.last_production_tier = size_tier
            state.last_production_sequence = next_sequence
            state.last_target_world_long = target_world_long
            return patch
        end)

        if not ok then
            stats.overlay_failures = stats.overlay_failures + 1
            record.teletubby_wounds.overlay_failures =
                (record.teletubby_wounds.overlay_failures or 0) + 1
            report("wound_patch_geometry",
                "Could not create Teletubby V2 geometry wound: " .. tostring(result))
            return false
        end

        stats.overlays_created = stats.overlays_created + 1
        record.teletubby_wounds.overlays_created =
            (record.teletubby_wounds.overlays_created or 0) + 1
        return true
    end

    local function flush_production_pending()
        if not production_asset.ready then return end
        local pending = production_asset.pending
        production_asset.pending = {}

        for _, queued in ipairs(pending) do
            local record = queued.record
            if record and record.teletubby_wounds and alive(record.visual) then
                queued.overlay.hit_world_position =
                    queued.overlay.hit_world_position:unbox()
                spawn_production_patch(record, queued.overlay)
            end
        end
    end

    local function ensure_production_asset()
        if production_asset.ready then return true end
        if production_asset.loading then return true end

        local custom_assets = type(get_mod) == "function" and get_mod("CustomAssets") or nil
        if not custom_assets or type(custom_assets.is_api_compatible) ~= "function"
            or custom_assets.is_api_compatible(1) ~= true
            or type(custom_assets.acquire_resource) ~= "function" then
            return false, "CUSTOM_ASSETS_API_1_REQUIRED"
        end
        if not runtime_mod then
            return false, "CUSTOM_ASSETS_OWNER_UNAVAILABLE"
        end

        production_asset.loading = true
        production_asset.api = custom_assets

        local function callback(loaded_ticket, loaded_resource, load_error)
            if production_asset.ticket ~= loaded_ticket then return end
            production_asset.loading = false

            if load_error then
                production_asset.ticket = nil
                production_asset.ready = false
                production_asset.pending = {}
                report("wound_patch_asset",
                    "Could not load production WoundPatch: " .. tostring(load_error))
                return
            end

            production_asset.ready = true
            flush_production_pending()
        end

        local ticket, acquire_error = custom_assets.acquire_resource(
            runtime_mod,
            "unit",
            PATCH_PROBE_UNIT,
            callback,
            {
                prioritize = true,
                resident = true,
                reference_name = PRODUCTION_PACKAGE_REF,
            }
        )
        if not ticket then
            production_asset.loading = false
            production_asset.api = nil
            return false, "CUSTOM_PATCH_NOT_REGISTERED: " .. tostring(acquire_error)
        end

        production_asset.ticket = ticket
        return true
    end

    local function spawn_overlay(record, overlay)
        if not overlay or not alive(record.visual) then return false end
        if not presentation_enabled then
            -- Intentionally no visible body wound. Native WoundMaterials
            -- calculate/apply still runs under the existing isolation guard.
            return true
        end

        if production_asset.ready then
            return spawn_production_patch(record, overlay)
        end

        local queued_overlay = {
            entry = overlay.entry,
            hit_actor_node_index = overlay.hit_actor_node_index,
            hit_world_position = Vector3Box(overlay.hit_world_position),
            wound_shape = overlay.wound_shape,
            wound_index = overlay.wound_index,
        }
        production_asset.pending[#production_asset.pending + 1] = {
            record = record,
            overlay = queued_overlay,
        }
        while #production_asset.pending > PRODUCTION_MAX_PENDING do
            table.remove(production_asset.pending, 1)
        end

        local ok, err = ensure_production_asset()
        if not ok then
            production_asset.pending = {}
            stats.overlay_failures = stats.overlay_failures + 1
            record.teletubby_wounds.overlay_failures =
                (record.teletubby_wounds.overlay_failures or 0) + 1
            report("wound_patch_asset",
                "Could not acquire production WoundPatch: " .. tostring(err))
            return false
        end
        return true
    end

    if mod.command then
        mod:command("teletubbies_wound_status",
            "Show V2 production wound presentation status",
            function()
                local active = 0
                for _, record in pairs(records) do
                    local state = record.teletubby_wounds
                    if state then
                        for _, unit in ipairs(state.production_units or {}) do
                            if unit and Unit.alive(unit) then active = active + 1 end
                        end
                    end
                end
                local asset_state = production_asset.ready and "ready"
                    or (production_asset.loading and "loading" or "idle")
                local last_tier, last_scale, last_sequence
                local last_target_world_long
                for _, record in pairs(records) do
                    local state = record.teletubby_wounds
                    if state and state.last_production_tier then
                        last_tier = state.last_production_tier
                        last_scale = state.last_production_scale
                        last_sequence = state.last_production_sequence
                        last_target_world_long = state.last_target_world_long
                    end
                end
                mod:echo(
                    "Teletubby wounds: asset=%s pending=%d active=%d staged=%d created=%d failures=%d mapping_failures=%d last_sequence=%s last_tier=%s last_scale=%s target_world_long=%s surface_profile=%s",
                    asset_state,
                    #production_asset.pending,
                    active,
                    stats.overlays_staged,
                    stats.overlays_created,
                    stats.overlay_failures,
                    stats.mapping_failures,
                    tostring(last_sequence or "none"),
                    tostring(last_tier or "none"),
                    last_scale and string.format("%.2f", last_scale) or "none",
                    last_target_world_long and string.format("%.3f", last_target_world_long) or "none",
                    PRODUCTION_SURFACE_PROFILE)
            end)
    end

    mod:hook_require("scripts/extension_systems/wounds/utilities/wound_materials", function(WoundMaterials)
        if installed then return end
        installed = true

        mod:hook(WoundMaterials, "calculate", function(func, unit, wounds_config, wounds_data, wound_index,
                wound_settings, wound_shape, hit_actor_node_index, hit_actor_bind_pose,
                hit_world_position, start_time)
            local result = func(unit, wounds_config, wounds_data, wound_index, wound_settings, wound_shape,
                hit_actor_node_index, hit_actor_bind_pose, hit_world_position, start_time)

            if on_native_calculated then
                on_native_calculated(unit, hit_actor_node_index, hit_world_position, wounds_data, wound_index)
            end
            if on_native_applied then return result end
            local record = records[unit]
            if not record or not alive(record.visual) then return result end

            local state = record.teletubby_wounds
            if not state and not M.prepare_record(record) then
                stats.mapping_failures = stats.mapping_failures + 1
                return result
            end
            state = record.teletubby_wounds

            local entry = nearest_mapping(record, hit_actor_node_index, hit_world_position)
            if not entry then
                stats.mapping_failures = stats.mapping_failures + 1
                return result
            end

            state.pending_source_data = wounds_data
            state.pending_index = wound_index
            state.pending_overlay = {
                entry = entry,
                hit_actor_node_index = hit_actor_node_index,
                hit_world_position = Vector3Box(hit_world_position),
                wound_shape = wound_shape,
                wound_index = wound_index,
            }
            stats.overlays_staged = stats.overlays_staged + 1
            return result
        end)

        mod:hook(WoundMaterials, "apply", function(func, unit, wounds_data, optional_index, optional_slot_items, optional_inverse_root_node_bind_pose)
            local record = records[unit]
            if not record or not alive(record.visual) or not alive(record.unit) then
                return func(unit, wounds_data, optional_index, optional_slot_items, optional_inverse_root_node_bind_pose)
            end

            -- 0.2.23 restores scene-graph linking for stable animation/ragdoll
            -- inheritance. Temporarily detach only during the native wound write
            -- so Darktide cannot recursively push destructive wound parameters
            -- into the Teletubby material. This is event-driven, not per-frame.
            local visual = record.visual
            local world = record.world
            local unlink_ok, unlink_err = pcall(World.unlink_unit, world, visual, false)
            if not unlink_ok then
                stats.native_apply_failures = stats.native_apply_failures + 1
                report("wound_unlink", "Could not isolate Teletubby visual from native wound application: " .. tostring(unlink_err))
                return func(unit, wounds_data, optional_index, optional_slot_items, optional_inverse_root_node_bind_pose)
            end

            local ok, err = pcall(func, unit, wounds_data, optional_index, optional_slot_items, optional_inverse_root_node_bind_pose)

            local relink_ok, relink_err = pcall(function()
                if alive(visual) and alive(record.unit) then
                    local restored = false
                    if restore_visual_after_native_wound then
                        restored = restore_visual_after_native_wound(record) == true
                    end
                    if not restored then
                        if record.native_link then
                            -- Native-link records do not have the legacy
                            -- root-alignment profile. If the native bridge
                            -- restore callback itself fails, preserve the
                            -- LINK_MODE_NODE_NAME attachment and let the main
                            -- runtime fail closed to the original enemy. Never
                            -- enter legacy copy_scaled_pose(), which expects
                            -- record.profile and would create a secondary error.
                            World.link_unit(world, visual, 1, record.unit, 1, World.LINK_MODE_NODE_NAME)
                            pcall(Unit.set_permutation_for_materials, visual, "HAVE_WOUNDS", false, true)
                        else
                            World.link_unit(world, visual, 1, record.unit, 1, World.LINK_MODE_NONE)
                            Unit.set_local_pose(visual, 1, Matrix4x4.identity())
                            local scale = record.scale * (record.dead and (record.corpse_scale_bias or 1) or 1)
                            Unit.set_local_scale(visual, 1, Vector3(scale, scale, scale))
                            pcall(Unit.set_permutation_for_materials, visual, "HAVE_WOUNDS", false, true)
                            copy_scaled_pose(record)
                        end
                    end
                end
            end)
            if not relink_ok then
                stats.native_apply_failures = stats.native_apply_failures + 1
                report("wound_relink", "Could not relink Teletubby visual after native wound application: " .. tostring(relink_err))
            end
            if not ok then
                stats.native_apply_failures = stats.native_apply_failures + 1
                error(err)
            end
            stats.native_applies = stats.native_applies + 1
            if on_native_applied and relink_ok then
                on_native_applied(record, wounds_data, optional_index, func)
            end

            local state = record.teletubby_wounds
            local index = optional_index
            if state and state.pending_source_data == wounds_data
                and state.pending_index ~= nil
                and (index == nil or index == state.pending_index) then
                local overlay = state.pending_overlay
                state.pending_source_data = nil
                state.pending_index = nil
                state.pending_overlay = nil
                if overlay then
                    overlay.hit_world_position = overlay.hit_world_position:unbox()
                    spawn_overlay(record, overlay)
                end
            end
        end)
    end)

    return {
        stats = function()
            return stats.native_applies, stats.native_apply_failures, stats.overlays_staged,
                stats.overlays_created, stats.overlay_failures, stats.mapping_failures,
                stats.unlinked_overlays
        end,
        prepare_record = M.prepare_record,
        initialize_record = M.initialize_record,
        clear_record = M.clear_record,
        prototype_probe = on_native_applied and function() return false, "CUSTOM_BLOOD_RETIRED_BY_USER" end or M.prototype_probe,
        production_tier_probe = on_native_applied and function() return false, "CUSTOM_BLOOD_RETIRED_BY_USER" end or M.production_tier_probe,
        prototype_visibility_probe = on_native_applied and function() return false, "CUSTOM_BLOOD_RETIRED_BY_USER" end or M.prototype_visibility_probe,
        prototype_clear = M.prototype_clear,
    }
end

return M
