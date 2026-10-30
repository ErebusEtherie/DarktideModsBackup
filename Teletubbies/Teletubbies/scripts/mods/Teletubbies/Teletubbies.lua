local mod = get_mod("Teletubbies")
local release_policy = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/release_policy")
release_policy.install(mod)
local rig_profiles = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/rig_profiles")
local arm_direction_profiles = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/arm_direction_profiles")
local weapon_proxy = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/weapon_proxy")
local palm_profiles = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/palm_profiles")
local teletubby_wounds = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/teletubby_wounds")
local teletubby_gibs = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/teletubby_gibs")
local d4_limb_gibs = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/d4_limb_gibs")
local d4_torso_gibs = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/d4_torso_gibs")
d4_torso_gibs.setup(d4_limb_gibs)
local intact_meshes = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/intact_meshes")
d4_limb_gibs.set_body_mesh_policy(intact_meshes)
local native_link = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/native_link_visual")
local breed_families = {
    chaos_poxwalker = "poxwalker", chaos_lesser_mutated_poxwalker = "poxwalker", chaos_mutated_poxwalker = "poxwalker",
    chaos_newly_infected = "guard", chaos_armored_infected = "guard",
    cultist_vanguard = "guard", renegade_vanguard = "guard",
    cultist_melee = "guard", cultist_assault = "guard",
    renegade_melee = "guard", renegade_assault = "guard", renegade_rifleman = "guard",
}
local assets = {
    { name = "po", id = "Po", resource = "content/mods/teletubbies/po_poxwalker" },
    { name = "dipsy", id = "Dipsy", resource = "content/mods/teletubbies/dipsy_poxwalker" },
    { name = "laalaa", id = "LaaLaa", resource = "content/mods/teletubbies/laalaa_poxwalker" },
    { name = "tinkywinky", id = "TinkyWinky", resource = "content/mods/teletubbies/tinkywinky_poxwalker" },
    { name = "po", id = "PoGuard", resource = "content/mods/teletubbies/po_guard" },
    { name = "dipsy", id = "DipsyGuard", resource = "content/mods/teletubbies/dipsy_guard" },
    { name = "laalaa", id = "LaaLaaGuard", resource = "content/mods/teletubbies/laalaa_guard" },
    { name = "tinkywinky", id = "TinkyWinkyGuard", resource = "content/mods/teletubbies/tinkywinky_guard" },
}
local records = {}
local fg_probe = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/fg_probe")
local native_material_binding = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/native_material_binding")
local scene_pose_timing = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/scene_pose_timing")
local surface_blood = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/surface_blood")
local blood_profiles = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/native_surface_geometry")
surface_blood.install(mod, function(unit)
    local record=records[unit]
    if fg_probe.block_surface(record)then return nil end
    return record
end, blood_profiles)
fg_probe.setup(mod)
native_material_binding.setup(mod)
local presentation_perf = mod:io_dofile("Teletubbies/scripts/mods/Teletubbies/presentation_perf")
if weapon_proxy.install_fx_bridge then weapon_proxy.install_fx_bridge(mod, function(unit) return records[unit] end) end
local api, package_manager
local native_asset_states = {}
for _, spec in ipairs(native_link.all_specs()) do
    native_asset_states[spec.id] = { spec = spec, ready = false, ticket = nil, retry_at = 0 }
end
local native_mode_checked = false
local native_mode_registered = false
local native_mode_loaded = false
local native_spawned = 0
local native_pose_bridge_failures = 0
local enabled = true
local clock, scan_at = 0, 0
local total_spawned, total_removed, failed_spawns = 0, 0, 0
local report_once = {}
-- Render capabilities of the compiled UNIT, not a whitelist of skills.
-- New skills using these layers are mirrored without naming the skill.
local bound_outline_layers = {
    minion_outline = true,
    minion_outline_combat_ability = true,
    minion_outline_psyker = true,
    minion_outline_reversed_depth = true,
    minion_outline_combat_ability_reversed_depth = true,
}
local native_gibs_hidden = 0
local custom_gib_scales = 0
local ground_alignments = 0
local corpse_ground_lifts = 0
local pending_native_hides = 0
local pending_native_restores = 0
local original_visibility

-- Declare the local helper before any legacy alignment/grounding function uses
-- it. In Lua, a later `local function alive` declaration is not visible to
-- earlier function bodies; those references otherwise resolve to a global
-- `alive`, which is not guaranteed by Darktide and is absent in the harness.
local function alive(unit)
    return unit ~= nil and Unit.alive(unit)
end

local function visual_scale()
    -- Separate key: old 80-percent settings were relative to the uncalibrated
    -- model and must not silently lower heads in the new default alignment.
    local percent = tonumber(mod:get("aligned_visual_scale")) or 100
    if percent ~= percent then percent = 100 end
    return math.max(40, math.min(130, percent)) / 100
end

local function native_node_local_position(record, node)
    local inverse_root = Matrix4x4.inverse(Unit.world_pose(record.unit, 1))
    return Matrix4x4.transform(inverse_root,
        Matrix4x4.transform(Unit.world_pose(record.unit, node), Vector3.zero()))
end

local function world_z_delta_to_parent_local(record, dz)
    local parent_rotation = Unit.world_rotation(record.unit, 1)
    return Quaternion.rotate(Quaternion.inverse(parent_rotation), Vector3(0, 0, dz))
end

local function source_target_pair(record, target_name)
    for _, joint in ipairs(record.pose_nodes or {}) do
        if joint[5] == target_name then
            return joint[1], joint[2], joint[3]
        end
    end
    return nil, nil, nil
end

local function unit_box_bottom(unit)
    local tm, half_size = Unit.box(unit)
    local scale = Matrix4x4.scale(tm)
    local half_height = math.abs(half_size.z * scale.z)
    return Matrix4x4.translation(tm).z - half_height
end

local function lowest_leg_node_z(record, side, visual)
    local lowest
    for _, suffix in ipairs({ "foot", "toebase" }) do
        local native_node, visual_node = source_target_pair(record, "j_" .. side .. suffix)
        local unit = visual and record.visual or record.unit
        local node = visual and visual_node or native_node
        if node and alive(unit) then
            local z = Unit.world_position(unit, node).z
            if lowest == nil or z < lowest then lowest = z end
        end
    end
    return lowest
end

local function lowest_feet_z(record, visual)
    local left = lowest_leg_node_z(record, "left", visual)
    local right = lowest_leg_node_z(record, "right", visual)
    if left == nil then return right end
    if right == nil then return left end
    return math.min(left, right)
end

local function calibrate_leg_grounding(record)
    if record.leg_grounding_calibrated then return end

    local native_low = lowest_feet_z(record, false)
    local visual_low = lowest_feet_z(record, true)
    if native_low == nil or visual_low == nil then return end

    local native_ok, native_bottom = pcall(unit_box_bottom, record.unit)
    local visual_ok, visual_bottom = pcall(unit_box_bottom, record.visual)
    if not native_ok then native_bottom = native_low end
    if not visual_ok then visual_bottom = visual_low - (0.08 * record.scale) end

    -- These are geometry-surface offsets only. They are used to move the LEG
    -- chains, never the Teletubby root. The root remains locked to the native
    -- weak-point/head anchor.
    record.native_foot_surface_offset = math.max(0, native_low - native_bottom)
    record.visual_foot_surface_offset = math.max(0, visual_low - visual_bottom)

    record.leg_grounding = {}
    for _, side in ipairs({ "left", "right" }) do
        local _, upper_node, upper_parent = source_target_pair(record, "j_" .. side .. "upleg")
        if upper_node and upper_parent then
            record.leg_grounding[side] = {
                node = upper_node,
                parent = upper_parent,
                base = Vector3Box(Unit.local_position(record.visual, upper_node)),
            }
        end
    end

    record.leg_grounding_calibrated = true
end

local function parent_local_world_z(record, parent_node, dz)
    local parent_rotation = Unit.world_rotation(record.visual, parent_node)
    return Quaternion.rotate(Quaternion.inverse(parent_rotation), Vector3(0, 0, dz))
end

local function apply_leg_grounding(record)
    calibrate_leg_grounding(record)
    if not record.leg_grounding_calibrated then return end

    -- Always start from the imported bind translation, so correction cannot
    -- accumulate from frame to frame.
    for _, side in ipairs({ "left", "right" }) do
        local leg = record.leg_grounding[side]
        if leg then Unit.set_local_position(record.visual, leg.node, leg.base:unbox()) end
    end

    for _, side in ipairs({ "left", "right" }) do
        local leg = record.leg_grounding[side]
        if leg then
            local native_low = lowest_leg_node_z(record, side, false)
            local visual_low = lowest_leg_node_z(record, side, true)
            if native_low and visual_low then
                local native_surface = native_low - record.native_foot_surface_offset
                local visual_surface = visual_low - record.visual_foot_surface_offset
                local dz = math.max(-0.10, math.min(0.18, native_surface - visual_surface))

                if math.abs(dz) > 0.0005 then
                    Unit.set_local_position(record.visual, leg.node,
                        leg.base:unbox() + parent_local_world_z(record, leg.parent, dz))
                    ground_alignments = ground_alignments + 1
                end
            end
        end
    end
end

local function weakpoint_height_error(record)
    local h, f = record.profile.head_offset, record.profile.face_offset
    local native_point = Matrix4x4.transform(
        Unit.world_pose(record.unit, record.head_node), Vector3(h[1], h[2], h[3]))
    local visual_point = Matrix4x4.transform(
        Unit.world_pose(record.visual, record.source_head_node), Vector3(f[1], f[2], f[3]))
    return math.abs(native_point.z - visual_point.z)
end

local function calculate_initial_root_alignment(record)
    -- HARD INVARIANT: the Teletubby root is solved from the native weak-point
    -- anchor only. Grounding is forbidden from changing root Z.
    Unit.set_local_position(record.visual, 1, Vector3.zero())

    local inverse_root = Matrix4x4.inverse(Unit.world_pose(record.unit, 1))
    local h, f = record.profile.head_offset, record.profile.face_offset
    local weak = Matrix4x4.transform(inverse_root, Matrix4x4.transform(
        Unit.world_pose(record.unit, record.head_node), Vector3(h[1], h[2], h[3])))
    local face = Matrix4x4.transform(inverse_root, Matrix4x4.transform(
        Unit.world_pose(record.visual, record.source_head_node), Vector3(f[1], f[2], f[3])))

    record.root_alignment_offset = Vector3Box(weak - face)
    Unit.set_local_position(record.visual, 1, record.root_alignment_offset:unbox())
    apply_leg_grounding(record)
end

local function corpse_ground_lift(record)
    -- Contact correction is deliberately throttled; ragdoll pelvis tracking
    -- still runs every frame, but the extra mapped-node ground check does not.
    if clock < (record.next_ground_check or 0) then return end
    record.next_ground_check = clock + 0.08

    local native_min, visual_min
    for _, joint in ipairs(record.pose_nodes or {}) do
        local native_z = Unit.world_position(record.unit, joint[1]).z
        local visual_z = Unit.world_position(record.visual, joint[2]).z
        if native_min == nil or native_z < native_min then native_min = native_z end
        if visual_min == nil or visual_z < visual_min then visual_min = visual_z end
    end

    if native_min == nil or visual_min == nil then return end
    local penetration = native_min - visual_min
    if penetration <= 0.008 then return end

    -- Only lift; never push a corpse downward. Reset-to-ragdoll-root happens
    -- before this correction every frame, so this cannot accumulate endlessly.
    local dz = math.min(0.12, penetration)
    Unit.set_local_position(record.visual, 1,
        Unit.local_position(record.visual, 1) + world_z_delta_to_parent_local(record, dz))
    corpse_ground_lifts = corpse_ground_lifts + 1
end

local function apply_preserved_pose(record)
    if not record.pose_nodes then return end

    for _, joint in ipairs(record.pose_nodes) do
        local q = joint[4]
        local correction = Quaternion.from_elements(q[1], q[2], q[3], q[4])
        local desired = Quaternion.multiply(Unit.world_rotation(record.unit, joint[1]), correction)
        local parent_rotation = Unit.world_rotation(record.visual, joint[3])
        Unit.set_local_rotation(record.visual, joint[2],
            Quaternion.multiply(Quaternion.inverse(parent_rotation), desired))
    end

    if not record.root_alignment_offset then
        calculate_initial_root_alignment(record)
    elseif record.dead and record.corpse_reference_hips and record.corpse_reference_offset
        and record.native_hips_node then
        -- A ragdoll's root unit may stop moving while j_hips continues under
        -- physics. Track that pelvis translation relative to the native root so
        -- the cosmetic corpse follows the actual ragdoll instead of floating.
        local current_hips = native_node_local_position(record, record.native_hips_node)
        local reference_hips = record.corpse_reference_hips:unbox()
        local reference_offset = record.corpse_reference_offset:unbox()
        Unit.set_local_position(record.visual, 1,
            reference_offset + (current_hips - reference_hips))
        corpse_ground_lift(record)
    else
        Unit.set_local_position(record.visual, 1, record.root_alignment_offset:unbox())
        apply_leg_grounding(record)
        local error = weakpoint_height_error(record)
        record.max_weakpoint_height_error = math.max(record.max_weakpoint_height_error or 0, error)
    end

    weapon_proxy.update(record)
end

local function copy_scaled_pose(record)
    -- Every stored transform is numeric. Restore engine scratch space even on
    -- failure so large hordes cannot accumulate temporary math values per frame.
    local vectors, quaternions, matrices = Script.temp_count()
    local ok, err = pcall(apply_preserved_pose, record)
    Script.set_temp_count(vectors, quaternions, matrices)
    if not ok then error(err) end
end

local function report(key, message)
    if report_once[key] then return end
    report_once[key] = true
    mod:warning("%s", message)
end

local fade_overrides = 0
local fade_override_failures = 0
local fade_restore_failures = 0
local native_gib_hide_failures = 0
local authoritative_spawn_observed = 0
local authoritative_spawn_no_record = 0
local authoritative_spawn_no_event = 0

local function fade_system()
    local manager = Managers and Managers.state and Managers.state.extension
    if not manager then return nil end
    local ok, system = pcall(manager.system, manager, "fade_system")
    return ok and system or nil
end

local function suppress_native_fade(record, force)
    if (record.fade_overridden and not force) or not alive(record.unit) then return end
    local system = fade_system()
    if not system or not system._fade_system or not system._unit_to_extension_map
        or not system._unit_to_extension_map[record.unit] then
        return
    end

    -- Keep Fade ownership on the native parent instead of registering the
    -- replacement as a second Fade unit. The replacement is linked below that
    -- parent, so a tiny parent fade range keeps both render trees explicitly
    -- opaque while preserving the engine's expected ownership model.
    local node_name = "j_spine"
    local unit_data = ScriptUnit.has_extension(record.unit, "unit_data_system")
    local breed = unit_data and unit_data:breed()
    local fade = breed and breed.fade
    if fade and fade.node_name then node_name = fade.node_name end

    local ok, err = pcall(function()
        Fade.unregister_unit(system._fade_system, record.unit)
        -- Exact 0/0/0 is the established no-proximity-fade contract. Tiny
        -- non-zero distances can still cull linked replacement submeshes when
        -- the camera approaches a corpse.
        Fade.register_unit(system._fade_system, record.unit, 0, 0, 0, node_name)
        Fade.set_min_fade(system._fade_system, record.unit, 0)
    end)
    if ok then
        record.fade_overridden = true
        fade_overrides = fade_overrides + 1
    else
        fade_override_failures = fade_override_failures + 1
        report("fade_override", "Could not override native minion fade range: " .. tostring(err))
    end
end

local function restore_native_fade(record)
    if not record.fade_overridden then return end
    record.fade_overridden = nil
    if not alive(record.unit) then return end

    local system = fade_system()
    if not system or not system._fade_system or not system._unit_to_extension_map
        or not system._unit_to_extension_map[record.unit] then
        return
    end

    local min_distance, max_distance, max_height_difference, node_name = 0.5, 0.7, 1, "j_spine"
    local unit_data = ScriptUnit.has_extension(record.unit, "unit_data_system")
    local breed = unit_data and unit_data:breed()
    local fade = breed and breed.fade
    if fade then
        min_distance = fade.min_distance or min_distance
        max_distance = fade.max_distance or max_distance
        max_height_difference = fade.max_height_difference or max_height_difference
        node_name = fade.node_name or node_name
    end

    local ok, err = pcall(function()
        Fade.unregister_unit(system._fade_system, record.unit)
        Fade.register_unit(system._fade_system, record.unit,
            min_distance, max_distance, max_height_difference, node_name)
        Fade.set_min_fade(system._fade_system, record.unit, 0)
    end)
    if not ok then
        fade_restore_failures = fade_restore_failures + 1
        report("fade_restore", "Could not restore native minion fade registration: " .. tostring(err))
    end
end

local wound_system = teletubby_wounds.install({
    on_native_calculated = surface_blood.native_wound_calculated,
    on_native_applied = surface_blood.native_wound_applied,
    mod = mod,
    records = records,
    alive = alive,
    report = report,
    copy_scaled_pose = copy_scaled_pose,
    restore_visual_after_native_wound = function(record)
        local restored = native_link.relink_after_native_wound(record)
        d4_limb_gibs.refresh_native_gibs()
        if restored then d4_limb_gibs.refresh_record_caps(record) end
        return restored
    end,
    -- User explicitly reprioritized away from standalone WoundPatch. Preserve
    -- native wound bookkeeping/isolation, but do not create visible geometry
    -- wounds during custom gib development.
    presentation_enabled = false,
})

local initialize_native_surface = wound_system.initialize_record
wound_system.initialize_record = function(record)
    local result = initialize_native_surface(record)
    surface_blood.initialize_record(record)
    return result
end

local function slot_visible(slot)
    return slot.visible ~= false and slot.state ~= "unequipped"
end

local function weapon_slot(record, name)
    local inventory = record.extension._inventory
    local metadata = inventory and inventory.slots and inventory.slots[name]
    return metadata ~= nil and metadata.is_weapon == true
end

local function get_outline_system()
    local manager = Managers and Managers.state and Managers.state.extension
    if not manager then return nil end
    local ok, system = pcall(manager.system, manager, "outline_system")
    return ok and system or nil
end

local function original_outline_layer(record, layer, visible, active)
    -- The native outline renderer draws hidden enemies in a separate pass.
    -- Disable that pass on the original root and loadout, then enable it only
    -- on our replacement. Keep the outline system's logical state untouched.
    if alive(record.unit) then Unit.set_material_layer(record.unit, layer, visible) end
    for name, slot in pairs(record.extension._slots or {}) do
        local metadata = record.extension._inventory and record.extension._inventory.slots[name]
        local keep_weapon = weapon_slot(record, name) and metadata.use_outline == true and active
            and slot.state == "wielded" and not weapon_proxy.is_active(record, name)
        local show = (visible or keep_weapon) and slot_visible(slot)
        if alive(slot.unit) then Unit.set_material_layer(slot.unit, layer, show) end
        for _, attachment in pairs(slot.attachments or {}) do
            if alive(attachment) then Unit.set_material_layer(attachment, layer, show) end
        end
    end
end

local function sync_outline(record, system, restoring)
    local data = system and system._unit_extension_data and system._unit_extension_data[record.unit]
    -- visible_material_layers already includes the native visibility predicate,
    -- priority selection and cinematic/death/global visibility decisions.
    local active = record.outline_scratch or {}
    record.outline_scratch = active
    for layer in pairs(active) do active[layer] = nil end
    for _, layer in ipairs(data and data.visible_material_layers or {}) do active[layer] = true end
    local fallback = false
    for layer in pairs(active) do
        if not bound_outline_layers[layer] then fallback = true end
    end
    -- A future layer needs its own compiled shader binding. Until supported,
    -- show the native enemy during that outline instead of losing the skill's
    -- visual cue. Its native renderer retains its own colors/depth behavior.
    fallback = not restoring and fallback
    local previous = record.outline_layers or {}
    local changed = record.outline_dirty or restoring or false
    if fallback ~= (record.native_outline_fallback or false) then changed = true end
    for layer in pairs(active) do if not previous[layer] then changed = true end end
    for layer in pairs(previous) do if not active[layer] then changed = true end end
    if changed then
        local all_layers = {}
        for layer in pairs(previous) do all_layers[layer] = true end
        for layer in pairs(active) do all_layers[layer] = true end
        -- Root operations may also traverse linked children; apply the overlay
        -- last so it cannot inherit the original model's hidden outline pass.
        for layer in pairs(all_layers) do
            original_outline_layer(record, layer, (restoring or fallback) and active[layer] == true, active[layer] == true)
        end
        if alive(record.visual) then
            for layer in pairs(all_layers) do
                if bound_outline_layers[layer] then
                    Unit.set_material_layer(record.visual, layer, not restoring and not fallback and active[layer] == true)
                    if not restoring and not fallback and active[layer] == true
                            and (layer == "minion_outline_reversed_depth"
                                or layer == "minion_outline_combat_ability_reversed_depth") then
                        -- Saved GPU comparison: the simple costume accumulates
                        -- less native hologram brightness than layered enemies.
                        -- Scale amplitude only; retain native scan/Fresnel/depth
                        -- masks and the direct layer's original soft edge.
                        local green = layer == "minion_outline_combat_ability_reversed_depth" and 0.073 or 0
                        Unit.set_vector3_for_material(record.visual, layer, "holo_color", Vector3(0.158 * 2.25, green * 2.25, 0))
                    end
                end
            end
            weapon_proxy.sync_outline(record, all_layers, active, bound_outline_layers, restoring or fallback)
            Unit.set_unit_culling(record.visual, restoring or fallback or next(active) == nil, true)
            if not restoring and (fallback or record.native_outline_fallback) then
                original_visibility(record, fallback)
                Unit.set_unit_visibility(record.visual, not fallback, true)
                if not fallback then
                    local mesh_ok, mesh_error = intact_meshes.refresh(record)
                    if not mesh_ok then error(mesh_error) end
                end
            end
        end
        record.native_outline_fallback = fallback
        if not record.native_link or record.weapon_hands then
            weapon_proxy.refresh_visibility(record)
        end
        local saved = {}
        for layer in pairs(active) do saved[layer] = true end
        record.outline_layers = saved
        record.outline_dirty = false
        record.outline_color_key = nil
        if fallback then
            report("outline_fallback", "An unbound native outline layer is active; temporarily showing the original enemy to preserve the skill's outline.")
        end
        if not restoring and next(active) ~= nil and not record.asset.outline_logged then
            mod:info("%s outline bridge active; native layer: %s", record.asset.id, tostring(next(active)))
            record.asset.outline_logged = true
        end
    end
    if not restoring and not fallback and alive(record.visual) and next(active) ~= nil then
        local top = data.outlines and data.outlines[1]
        local setting = top and data.settings and data.settings[top.name]
        local color = setting and setting.color or top and top.color
        if color then
            if record.outline_color_key == nil or record.outline_r ~= color[1]
                    or record.outline_g ~= color[2] or record.outline_b ~= color[3] then
                local vector = Vector3(color[1], color[2], color[3])
                for layer in pairs(active) do
                    if bound_outline_layers[layer] then
                        Unit.set_vector3_for_material(record.visual, layer, "outline_color", vector)
                    end
                end
                -- The Teletubby body and cosmetic weapon proxy are separate
                -- runtime units. If only the body gets outline_color, the proxy
                -- falls back to the shader's default (red in the user's current
                -- outline setup), which looks like a red emissive weapon.
                weapon_proxy.sync_outline_color(record, active, vector)
                record.outline_color_key = true
                record.outline_r, record.outline_g, record.outline_b = color[1], color[2], color[3]
            end
        end
    end
end

local function safe_sync_outline(record, system, restoring)
    local ok, err = pcall(sync_outline, record, system, restoring)
    if not ok then
        record.outline_dirty = true
        report("outline", "Teletubbies outline synchronization failed: " .. tostring(err))
    end
end

local function setup_weapon_hands(record)
    record.weapon_hands = {}
    local palms = palm_profiles[record.asset and record.asset.name]
    if not palms then return false end

    for _, joint in ipairs(record.pose_nodes or {}) do
        local target = joint[5]
        local side = target == "j_lefthand" and "left"
            or target == "j_righthand" and "right"
        if side and palms[side] then
            record.weapon_hands[side] = {
                node = joint[2],
                palm = palms[side],
            }
        end
    end

    return record.weapon_hands.left ~= nil and record.weapon_hands.right ~= nil
end

local function update_weapon_protected(record, force_visibility)
    weapon_proxy.update(record)
    if force_visibility then
        weapon_proxy.refresh_visibility(record, true)
        weapon_proxy.force_hide_active_native(record)
    end
end

local function update_weapon_presentation(record, force_visibility)
    local ok, err = pcall(update_weapon_protected, record, force_visibility)
    if not ok then
        pcall(weapon_proxy.clear, record)
        report("weapon_presentation",
            "Cosmetic weapon presentation failed; restored native weapon visuals: " .. tostring(err))
    end
    return ok
end

-- Hide render objects only. Never disable the enemy unit, physics, actor,
-- animation state machine, extensions, network state, or hitboxes.
original_visibility = function(record, visible)
    local extension = record.extension
    if alive(record.unit) then
        Unit.set_unit_objects_visibility(record.unit, visible)
    end
    for name, slot in pairs(extension._slots or {}) do
        local keep_weapon = weapon_slot(record, name) and slot.state == "wielded"
            and not weapon_proxy.is_active(record, name)
        local show = (visible or keep_weapon) and slot_visible(slot)
        if alive(slot.unit) then
            Unit.set_unit_visibility(slot.unit, show, true)
        end
        for _, attachment in pairs(slot.attachments or {}) do
            if alive(attachment) then
                Unit.set_unit_visibility(attachment, show, true)
            end
        end
    end
end

local function hide_original_while_waiting(record)
    if record.awaiting_visual_hidden then return end
    if alive(record.unit) then Unit.set_unit_objects_visibility(record.unit, false) end
    for _, slot in pairs(record.extension._slots or {}) do
        if alive(slot.unit) then Unit.set_unit_visibility(slot.unit, false, true) end
        for _, attachment in pairs(slot.attachments or {}) do
            if alive(attachment) then Unit.set_unit_visibility(attachment, false, true) end
        end
    end
    record.awaiting_visual_hidden = true
    pending_native_hides = pending_native_hides + 1
end

local function restore_waiting_asset(asset)
    for _, record in pairs(records) do
        if record.asset == asset and record.awaiting_visual_hidden and not alive(record.visual) then
            record.awaiting_visual_hidden = nil
            record.failed = true
            local ok = pcall(original_visibility, record, true)
            if ok then pending_native_restores = pending_native_restores + 1 end
        end
    end
end

local function hide_exact_native_gib(record, gib_unit, zone_name, flesh)
    if not alive(gib_unit) then return false end
    record.hidden_native_gibs = record.hidden_native_gibs or {}
    if record.hidden_native_gibs[gib_unit] then return true end

    local ok, hidden = pcall(d4_limb_gibs.hide_exact_carrier,
        record, gib_unit, zone_name, flesh)
    local err = hidden
    ok = ok and hidden == true
    if ok then
        record.hidden_native_gibs[gib_unit] = true
        native_gibs_hidden = native_gibs_hidden + 1
        return true
    end

    native_gib_hide_failures = native_gib_hide_failures + 1
    mod:warning(
        "Teletubbies exact native gib hide failed | zone=%s | err=%s",
        tostring(zone_name), tostring(err)
    )
    return false
end

local function destroy_visual(record, restore)
    fg_probe.drop(record)
    surface_blood.cleanup_record(record)
    local was_native_link = record.native_link == true
    local had_visual = alive(record.visual)

    -- Corpse-side limb caps are children of record.visual/tb_rightarm, not of
    -- the detached native gib carrier. Unlink them before the parent visual is
    -- destroyed so the engine never sees a live custom child on parent teardown.
    local cap_cleanup_ok, cap_cleanup_err =
        pcall(teletubby_gibs.cleanup_record, record)
    if not cap_cleanup_ok then
        report(
            "limb_cap_record_cleanup",
            "Could not unlink Teletubby corpse-side limb cap before visual deletion: "
                .. tostring(cap_cleanup_err)
        )
    end

    local d4_cleanup_ok, d4_cleanup_err =
        pcall(d4_limb_gibs.cleanup_record, record)
        pcall(d4_torso_gibs.cleanup_record, record)
    if not d4_cleanup_ok then
        report(
            "d4_limb_record_cleanup",
            "Could not unlink D4 limb/cap visuals before Teletubby visual deletion: "
                .. tostring(d4_cleanup_err)
        )
    end

    restore_native_fade(record)
    weapon_proxy.clear(record)

    if restore and alive(record.unit) then
        local ok, err = pcall(original_visibility, record, true)
        if not ok then report("restore", "Could not restore an original visual: " .. tostring(err)) end
        safe_sync_outline(record, get_outline_system(), true)
    end

    if was_native_link then
        native_link.destroy(record, {
            restore_native_fade = restore_native_fade,
            wound_system = wound_system,
        }, false)
        if had_visual then total_removed = total_removed + 1 end
    elseif alive(record.visual) then
        pcall(World.unlink_unit, record.world, record.visual, false)
        local ok, err = pcall(World.destroy_unit, record.world, record.visual)
        if not ok then report("destroy", "Could not destroy a Po visual: " .. tostring(err)) end
        total_removed = total_removed + 1
    end

    wound_system.clear_record(record)
    record.visual = nil
    record.pose_nodes = nil
    record.root_alignment_offset = nil
    record.corpse_reference_hips = nil
    record.corpse_reference_offset = nil
    record.next_ground_check = nil
    record.leg_grounding_calibrated = nil
    record.native_foot_surface_offset = nil
    record.visual_foot_surface_offset = nil
    record.leg_grounding = nil
    record.max_weakpoint_height_error = nil
    record.native_hips_node = nil
    record.gibbed_targets = nil
    record.hidden_native_gibs = nil
    record.awaiting_visual_hidden = nil
    record.fade_overridden = nil
    record.weapon_hands = nil
    record.native_link = nil
    record.native_link_spec = nil
    record.native_link_hidden_gear = nil
    record.outline_layers, record.outline_color_key = nil, nil
    record.native_outline_fallback = nil
    record.outline_dirty = true
end

local function clear_records(restore)
    for unit, record in pairs(records) do
        destroy_visual(record, restore)
        records[unit] = nil
    end
    scene_pose_timing.reset()
end

local function choose_normal_asset(family)
    local choice = mod:get("variant") or "random"
    local offset = family == "guard" and 4 or 0
    for index = 1, 4 do
        local asset = assets[offset + index]
        if choice == asset.name then return asset end
    end
    return assets[offset + math.random(1, 4)]
end

local function choose_asset(family)
    return choose_normal_asset(family)
end

local function release_native_assets()
    for _, state in pairs(native_asset_states) do
        state.ready = false
        if api and state.ticket then api.release(state.ticket) end
        state.ticket = nil
        state.retry_at = 0
    end
    native_mode_loaded = false
end

local function release_assets()
    fg_probe.release()
    native_material_binding.release()
    for _, asset in ipairs(assets) do
        asset.ready = false
        if api and asset.ticket then api.release(asset.ticket) end
        asset.ticket = nil
        asset.retry_at = 0
    end
    release_native_assets()
    teletubby_gibs.release()
    d4_limb_gibs.release()
    d4_torso_gibs.release()
    surface_blood.release()
end

local function restore_waiting_native(spec)
    for _, record in pairs(records) do
        if record.awaiting_visual_hidden and not alive(record.visual)
            and native_link.spec(record.family, record.asset.name) == spec then
            record.awaiting_visual_hidden = nil
            record.failed = true
            pcall(original_visibility, record, true)
        end
    end
end

local function refresh_native_mode()
    if native_mode_checked then return end
    native_mode_checked = true
    native_mode_registered = native_link.registered(api)
    if native_mode_registered then
        mod:info("Native-linked Teletubby asset set detected; using TF2-style LINK_MODE_NODE_NAME architecture.")
    end
end

local function ensure_native_assets()
    if not native_mode_registered then return false end
    local all_ready = true

    for _, state in pairs(native_asset_states) do
        if state.ticket then
            local status = api.status(state.ticket)
            if status ~= "loaded" and status ~= "pending" then
                api.release(state.ticket)
                state.ticket, state.ready = nil, false
            end
        end

        if not state.ticket and clock >= (state.retry_at or 0) then
            state.retry_at = clock + 5
            local spec = state.spec
            local logical_id = "Teletubbies:" .. spec.id
            local new_ticket, err = api.acquire(mod, logical_id, function(loaded_ticket, loaded_asset, load_error)
                if loaded_ticket ~= state.ticket or not enabled then return end
                if load_error then
                    state.ready = false
                    restore_waiting_native(spec)
                    report("native_load_" .. spec.id, logical_id .. " failed: " .. tostring(load_error))
                    return
                end

                state.ready = api.can_get_resource("unit", spec.resource) == true
                if state.ready then
                    mod:info("Native-linked asset loaded: %s (%s)", spec.id, tostring(loaded_asset.package_name))
                else
                    restore_waiting_native(spec)
                    report("native_missing_" .. spec.id,
                        spec.resource .. " is not visible. Rebuild native-linked assets and rerun the Custom Assets patcher.")
                end
            end, { prioritize = true, resident = true, reference_name = logical_id })
            state.ticket = new_ticket
            if not new_ticket then
                state.ready = false
                restore_waiting_native(spec)
                report("native_acquire_" .. spec.id, logical_id .. " is not registered: " .. tostring(err))
            end
        end

        all_ready = all_ready and state.ready
    end

    native_mode_loaded = all_ready
    return all_ready
end

local function native_asset_ready(spec)
    local state = spec and native_asset_states[spec.id]
    return native_mode_registered and state ~= nil and state.ready == true
end

local function ensure_assets()
    if not enabled or not Managers or not Managers.package then return false end
    if package_manager ~= Managers.package then
        if package_manager ~= nil then clear_records(true) end
        release_assets()
        package_manager = Managers.package
        native_mode_checked = false
        native_mode_registered = false
        native_mode_loaded = false
    end

    api = get_mod("CustomAssets")
    if not api or not api.is_api_compatible or not api.is_api_compatible(1) then
        report("api", "Custom Assets API 1 is required. Install CustomAssets and put it before Teletubbies in mod_load_order.txt.")
        return false
    end

    -- Detached gib visuals are optional presentation assets. Their package load
    -- may fail without blocking the ordinary Teletubby replacement; Stage-1
    -- still hides native human gib renderers and preserves native gib physics.
    -- Costume and blood both need their reference provider before unit loads.
    if not surface_blood.ensure_assets(mod, clock) then return false end
    teletubby_gibs.ensure_assets(mod, clock)
    d4_limb_gibs.ensure_assets(mod, clock)
    d4_torso_gibs.ensure_assets(mod, clock)

    refresh_native_mode()
    if native_mode_registered then
        if not native_material_binding.prepare(api,clock)then return false end
        return ensure_native_assets()
    end

    for _, asset in ipairs(assets) do
        if asset.ticket then
            local status = api.status(asset.ticket)
            if status ~= "loaded" and status ~= "pending" then
                api.release(asset.ticket)
                asset.ticket, asset.ready = nil, false
            end
        end
        if not asset.ticket and clock >= (asset.retry_at or 0) then
            asset.retry_at = clock + 5
            local logical_id = "Teletubbies:" .. asset.id
            local new_ticket, err = api.acquire(mod, logical_id, function(loaded_ticket, loaded_asset, load_error)
                if loaded_ticket ~= asset.ticket or not enabled then return end
                if load_error then
                    asset.ready = false
                    restore_waiting_asset(asset)
                    report("load_" .. asset.name, asset.id .. " resource loading failed: " .. tostring(load_error))
                    return
                end
                asset.ready = api.can_get_resource("unit", asset.resource) == true
                if asset.ready then
                    mod:info("%s asset loaded: %s (%s)", asset.id, asset.resource, loaded_asset.package_name)
                else
                    restore_waiting_asset(asset)
                    report("missing_" .. asset.name, asset.id .. " UNIT is unavailable. Close Darktide and run the Custom Assets patcher.")
                end
            end, { prioritize = true, resident = true, reference_name = logical_id })
            asset.ticket = new_ticket
            if not new_ticket then report("acquire_" .. asset.name, logical_id .. " is not registered: " .. tostring(err)) end
        end
    end

    return true
end

local function spawn_visual(record)
    if not alive(record.unit) or alive(record.visual) then return end

    if native_mode_registered then
        local spec = native_link.spec(record.family, record.asset.name)
        if not native_asset_ready(spec) then return end

        local ok, err = native_link.spawn(record, {
            native_asset_ready = native_asset_ready,
            suppress_native_fade = suppress_native_fade,
            restore_native_fade = restore_native_fade,
            wound_system = wound_system,
            safe_sync_outline = safe_sync_outline,
            get_outline_system = get_outline_system,
            pose_profile = rig_profiles[record.family][record.asset.name],
            arm_direction_profile = arm_direction_profiles[record.family],
        })
        if not ok then
            record.failed = true
            failed_spawns = failed_spawns + 1
            pcall(original_visibility, record, true)
            report("native_spawn_" .. tostring(spec and spec.id),
                "Native-linked Teletubby spawn failed; restored the original enemy: " .. tostring(err))
            return
        end

        local layout_ok, layout_error = intact_meshes.initialize(record)
        if not layout_ok then
            destroy_visual(record, true)
            record.failed = true
            report("optimized_body_layout", tostring(layout_error))
            return
        end
        native_material_binding.stage(record)
        record.awaiting_visual_hidden = nil
        setup_weapon_hands(record)
        update_weapon_presentation(record, true)
        record.outline_dirty = true
        safe_sync_outline(record, get_outline_system(), false)
        total_spawned = total_spawned + 1
        native_spawned = native_spawned + 1
        if spec and not record.asset.native_spawn_logged then
            mod:info("First native-linked %s attached with LINK_MODE_NODE_NAME; breed: %s.",
                spec.id, tostring(record.extension._breed_name))
            record.asset.native_spawn_logged = true
        end
        return
    end

    if not record.asset.ready then return end
    local unit
    local ok, err = pcall(function()
        unit = World.spawn_unit_ex(record.world, record.asset.resource, nil, Unit.world_pose(record.unit, 1))
        if not alive(unit) then error("World.spawn_unit_ex returned no live unit") end
        record.visual = unit
        record.profile = rig_profiles[record.family][record.asset.name]
        record.scale = visual_scale() * record.profile.calibrated_scale
        record.head_node = Unit.node(record.unit, "j_head")
        record.native_hips_node = Unit.node(record.unit, "j_hips")
        record.source_head_node = Unit.node(unit, record.profile.source_head)
        World.link_unit(record.world, unit, 1, record.unit, 1, World.LINK_MODE_NONE)
        Unit.set_local_pose(unit, 1, Matrix4x4.identity())
        Unit.set_local_scale(unit, 1, Vector3(record.scale, record.scale, record.scale))
        pcall(Unit.set_permutation_for_materials, unit, "HAVE_WOUNDS", false, true)
        -- Keep the replacement hidden only while this spawn function builds its
        -- first valid mapped pose. It is revealed in the same frame, so the
        -- player does not see the native enemy for a 0.55-second warmup.
        record.root_alignment_offset = nil
        record.max_weakpoint_height_error = 0
        record.corpse_reference_hips = nil
        record.corpse_reference_offset = nil
        pcall(Unit.set_unit_visibility, unit, false, true)
        -- The native FadeSystem recursively affects linked render children.
        -- The original minion is hidden anyway, so unregister only its visual
        -- fade while this replacement exists. This preserves stable scene-graph
        -- pose inheritance without making the Teletubby translucent.
        suppress_native_fade(record)
        record.pose_nodes = {}
        for _, joint in ipairs(record.profile.joints) do
            record.pose_nodes[#record.pose_nodes + 1] = {
                Unit.node(record.unit, joint.target), Unit.node(unit, joint.source),
                joint.parent_index, joint.correction, joint.target, joint.source,
            }
        end
        setup_weapon_hands(record)
        wound_system.initialize_record(record)
        copy_scaled_pose(record)
        pcall(Unit.set_unit_visibility, record.visual, true, true)
        record.awaiting_visual_hidden = nil
        original_visibility(record, false)
        weapon_proxy.update(record)
        record.outline_dirty = true
        safe_sync_outline(record, get_outline_system(), false)
    end)
    if not ok then
        if alive(unit) then pcall(World.destroy_unit, record.world, unit) end
        record.visual = nil
        record.awaiting_visual_hidden = nil
        pcall(original_visibility, record, true)
        record.failed = true
        failed_spawns = failed_spawns + 1
        report("spawn_" .. record.asset.name, record.asset.id .. " replacement failed; kept the original enemy visible: " .. tostring(err))
        return
    end
    total_spawned = total_spawned + 1
    if not record.asset.spawn_logged then
        mod:info("First %s ordinary enemy attached successfully; breed: %s; head alignment enabled.", record.asset.id, record.extension._breed_name)
        record.asset.spawn_logged = true
    end
end

-- After native animation update RETURNS, BEFORE scene/physics update begins.
-- Scene callbacks run under a physics write lock and must never write poses.
-- Late local bone/root/proxy writes produce a different visible pose from the
-- pose submitted to the engine's temporal skin/history data.
local function update_scene_presentation(world)
    local timer = presentation_perf.start()
    for _, record in pairs(records) do
        if record.world==world and record.native_link and record.pose_nodes and alive(record.unit) and alive(record.visual) then
            local ok, err = native_material_binding.apply(record)
            local hold
            if ok then ok, err, hold = fg_probe.before_pose(record)end
            if ok and not hold then ok, err = native_link.update_pose(record)end
            if not ok then
                native_pose_bridge_failures = native_pose_bridge_failures + 1
                report("native_pose_bridge",
                    "Native Source-chain rotation bridge failed; restored the original enemy: " .. tostring(err))
                destroy_visual(record, true)
                record.failed = true
            else
                if record.d4_hidden_meshes or record.d4_caps then
                    d4_limb_gibs.refresh_record_caps(record)
                end
                d4_torso_gibs.refresh_record(record)
                native_material_binding.after_pose(record)
                surface_blood.refresh_record(record)
                update_weapon_presentation(record, false)
            end
        elseif record.world==world and record.pose_nodes and alive(record.unit) and alive(record.visual) then
            local ok, err = pcall(copy_scaled_pose, record)
            if not ok then
                report("scaled_pose", "Could not update a scaled visual; restored the original enemy: " .. tostring(err))
                destroy_visual(record, true)
                record.failed = true
            end
        end
    end
    presentation_perf.finish("world", timer)
end
scene_pose_timing.install(mod,function(world)
    if not enabled then return false end
    for _,record in pairs(records)do
        if record.world==world and record.pose_nodes and alive(record.unit)and alive(record.visual)then return true end
    end
    return false
end,update_scene_presentation)

-- Visibility-only suppression stays after native scene work. No bone, root,
-- cap or weapon-proxy transforms are changed after temporal pose submission.
mod:hook_safe("WorldManager", "update", function()
    -- Reapply after native animation/visibility work without descending into
    -- any custom render child or native weapon attached to the carrier.
    d4_limb_gibs.refresh_native_gibs()
    if enabled then
        local ground_timer = presentation_perf.start()
        for _, record in pairs(records) do
            local ok, err = native_link.sample_grounding(record)
            if not ok then report("ground_contact", "Could not sample cosmetic plantar contact: " .. tostring(err)) end
        end
        presentation_perf.finish("grounding", ground_timer)
    end
    native_material_binding.after_scene() -- Bounded read-only scene comparison.
end)

local function track(extension)
    local family = breed_families[extension._breed_name]
    if not enabled or not family or DEDICATED_SERVER then return end
    local unit = extension._unit
    if not alive(unit) or not extension._world then return end
    if not records[unit] then
        records[unit] = { unit = unit, extension = extension, world = extension._world, family = family, asset = choose_asset(family) }
    end
    return records[unit]
end

local function scan_existing()
    local extension_manager = Managers and Managers.state and Managers.state.extension
    if not extension_manager then return end
    local ok, system = pcall(extension_manager.system, extension_manager, "visual_loadout_system")
    if not ok or not system then return end
    for _, extension in pairs(system._unit_to_extension_map or {}) do track(extension) end
end

mod:hook_safe("MinionVisualLoadoutExtension", "init", track)
mod:hook_safe("MinionVisualLoadoutExtension", "extensions_ready", function(extension)
    local record = track(extension)
    if not record or record.failed or alive(record.visual) then return end

    -- If the selected asset is already resident, replace in this same callback.
    -- This matches TF2ExampleMod more closely: the original body is hidden by
    -- spawn_visual/native_link.spawn before a rendered frame, while native
    -- weapon visibility never needs a hide/show round-trip.
    if native_mode_registered then
        local spec = native_link.spec(record.family, record.asset.name)
        if native_asset_ready(spec) then
            spawn_visual(record)
        else
            hide_original_while_waiting(record)
        end
    elseif record.asset.ready then
        spawn_visual(record)
    else
        hide_original_while_waiting(record)
    end
end)
mod:hook_safe("MinionVisualLoadoutExtension", "destroy", function(extension)
    local record = records[extension._unit]
    if record then
        destroy_visual(record, false)
        records[extension._unit] = nil
    end
end)

-- Native loadout changes can re-show an item. Reapply only after those events,
-- without changing the loadout's stored visibility or synchronizing any RPC.
local function rehide(extension)
    local record = records[extension._unit]
    if record and alive(record.visual) then
        record.outline_dirty = true
        local fallback = record.native_outline_fallback == true
        local ok, err
        if record.native_link and not fallback then
            ok = native_link.refresh_native_visibility(record)
            if ok then update_weapon_presentation(record, true) end
        else
            ok, err = pcall(original_visibility, record, fallback)
            if ok then update_weapon_presentation(record, true) end
        end
        if not ok then report("rehide", "Could not hide a changed original loadout: " .. tostring(err)) end
    end
end
for _, method in ipairs({
    "_set_slot_visibility", "_update_unit_mesh_states", "gib_from_queue",
    "_wield_slot", "_unwield_slot", "_drop_slot", "_unequip_slot",
    "wield_slot", "unwield_slot", "drop_slot", "unequip_slot",
}) do
    mod:hook_safe("MinionVisualLoadoutExtension", method, rehide)
end

-- D4 uses two authoritative lifecycles:
-- 1. MinionGibbing.gib: after a successful native state transition, commit the
--    corpse-side Teletubby sever/cap. This also covers *_remove routes that
--    never create a detached carrier.
-- 2. spawn_gib_from_queue: only after the exact native detached physics unit
--    has been appended to _gibs[zone], attach the matching render-only limb.
local function handle_authoritative_gib_spawn(
    minion_gibbing,
    gib_settings,
    hit_zone_name,
    hit_zone_gib_template
)
    authoritative_spawn_observed = authoritative_spawn_observed + 1

    local record = records[minion_gibbing._unit]
    if not record or not alive(record.visual) then
        authoritative_spawn_no_record = authoritative_spawn_no_record + 1
        mod:info(
            "DETACHED_GIB_TRACE no-record | zone=%s | breed=%s | record=%s",
            tostring(hit_zone_name),
            tostring(minion_gibbing._breed and minion_gibbing._breed.name),
            tostring(record ~= nil)
        )
        return
    end

    local hit_zone_gibs =
        minion_gibbing._gibs and minion_gibbing._gibs[hit_zone_name]
    local carrier =
        hit_zone_gibs and hit_zone_gibs[#hit_zone_gibs] or nil
    if not carrier or not alive(carrier) then
        authoritative_spawn_no_event = authoritative_spawn_no_event + 1
        mod:info(
            "DETACHED_GIB_TRACE no-carrier | zone=%s | gibs=%d | variant=%s | family=%s",
            tostring(hit_zone_name),
            hit_zone_gibs and #hit_zone_gibs or 0,
            tostring(record.asset and record.asset.name),
            tostring(record.family)
        )
        return
    end

    -- V9 true waist carrier, or explicit center-mass/tentacle arm alias.
    if record.native_link and d4_torso_gibs.capture_carrier(
        record, hit_zone_name, carrier, gib_settings, hit_zone_gib_template,
        minion_gibbing._flesh_gibs and minion_gibbing._flesh_gibs[carrier]) then
        return
    end
    if record.native_link and (hit_zone_name == "center_mass" or hit_zone_name == "tentacle") then
        local alias_event = d4_limb_gibs.capture_authoritative_detached_event(
            record, hit_zone_name, carrier, gib_settings, hit_zone_gib_template,
            minion_gibbing._flesh_gibs and minion_gibbing._flesh_gibs[carrier])
        if alias_event then d4_limb_gibs.commit_detached_event(record, alias_event);return end
    end
    -- V8 accepted exact native suppression remains the asset/error fallback.
    if record.native_link and d4_limb_gibs.native_body_fallback_zone(hit_zone_name) then
        local ok, err = d4_limb_gibs.suppress_native_body_carrier(
            record, hit_zone_name, carrier,
            minion_gibbing._flesh_gibs and minion_gibbing._flesh_gibs[carrier])
        if ok then
            mod:info("D4_NATIVE_BODY fallback | zone=%s | exact_carrier=true | source_corpse=retained",
                tostring(hit_zone_name))
        else
            mod:warning("D4_NATIVE_BODY fallback-failed | zone=%s | reason=%s",
                tostring(hit_zone_name), tostring(err))
        end
        return
    end

    -- Preserve the already game-PASS detached-head path unchanged apart from
    -- hiding only its exact native carrier instead of unrelated native gibs.
    local head_event =
        teletubby_gibs.capture_authoritative_head_event(
            record, hit_zone_name, carrier)
    if head_event then
        mod:info(
            "DETACHED_GIB_TRACE captured | kind=head | zone=%s | gibs=%d | variant=%s | family=%s",
            tostring(hit_zone_name), #hit_zone_gibs,
            tostring(record.asset and record.asset.name),
            tostring(record.family)
        )
        hide_exact_native_gib(record, carrier, hit_zone_name,
            minion_gibbing._flesh_gibs and minion_gibbing._flesh_gibs[carrier])
        teletubby_gibs.commit_head_event(record, head_event)
        return
    end

    local limb_event, limb_err =
        d4_limb_gibs.capture_authoritative_detached_event(
            record,
            hit_zone_name,
            carrier,
            gib_settings,
            hit_zone_gib_template,
            minion_gibbing._flesh_gibs and minion_gibbing._flesh_gibs[carrier]
        )

    if not limb_event then
        authoritative_spawn_no_event = authoritative_spawn_no_event + 1
        mod:info(
            "DETACHED_GIB_TRACE no-event | zone=%s | gibs=%d | variant=%s | family=%s | native_link=%s | reason=%s",
            tostring(hit_zone_name), #hit_zone_gibs,
            tostring(record.asset and record.asset.name),
            tostring(record.family), tostring(record.native_link == true),
            tostring(limb_err)
        )
        return
    end

    -- Callback evidence agreed with the body-side pending route. The D4
    -- module spawns the custom child first and hides THIS exact native carrier's
    -- own render objects and exact flesh companion without recursing into the
    -- child, only after the replacement is live. If the custom asset is still
    -- loading, native presentation remains visible until takeover succeeds.
    d4_limb_gibs.commit_detached_event(record, limb_event)

    mod:info(
        "DETACHED_GIB_TRACE captured | kind=%s | zone=%s | gibs=%d | variant=%s | family=%s",
        tostring(limb_event.route), tostring(hit_zone_name), #hit_zone_gibs,
        tostring(record.asset and record.asset.name), tostring(record.family)
    )
end

mod:hook_require("scripts/extension_systems/visual_loadout/visual_loadout_system", function(VisualLoadoutSystem)
    mod:hook_safe(VisualLoadoutSystem, "queue_gib_spawn", function(
        _system, unit, gib_settings, position, rotation, zone,
        _attack_direction, _damage_profile, template)
        d4_torso_gibs.observe_queue(unit, gib_settings, position, rotation, zone, template)
    end)
end)

mod:hook_require("scripts/managers/minion/minion_gibbing", function(MinionGibbing)
    mod:hook(
        MinionGibbing,
        "gib",
        function(
            func,
            minion_gibbing,
            hit_zone_name_or_nil,
            attack_direction,
            damage_profile,
            override_gib_type,
            optional_override_gib_forces,
            optional_is_critical_strike
        )
            local record = records[minion_gibbing._unit]
            local head_before = minion_gibbing._gibs and minion_gibbing._gibs.head ~= nil
            local before = d4_limb_gibs.capture_pre_gib_state(minion_gibbing)
            local attempt = record and d4_limb_gibs.capture_body_attempt(record) or nil
            local torso_attempt = d4_torso_gibs.begin(
                record, minion_gibbing, hit_zone_name_or_nil, attempt, before)

            local result = func(
                minion_gibbing,
                hit_zone_name_or_nil,
                attack_direction,
                damage_profile,
                override_gib_type,
                optional_override_gib_forces,
                optional_is_critical_strike
            )

            if result and record and record.native_link and alive(record.visual) then
                local body_ok, body_err = d4_limb_gibs.suppress_native_body_stumps(
                    record, before, minion_gibbing._gibs)
                if not body_ok then
                    mod:warning("D4_NATIVE_BODY stump-failed | reason=%s", tostring(body_err))
                end
            end

            -- Head stumps belong to successful body gib(), even for crushing/
            -- remove routes with no later detached carrier callback. Never
            -- shrink tb_neck: the torso contains partly neck-weighted vertices.
            if result and record and alive(record.visual) and not head_before
                and minion_gibbing._gibs and minion_gibbing._gibs.head ~= nil then
                local head_ok, head_err = d4_limb_gibs.commit_head_sever(
                    record, minion_gibbing._gibs.head)
                if not head_ok then
                    mod:warning("D4_HEAD_SEVER fail-closed | reason=%s", tostring(head_err))
                else
                    mod:info("D4_HEAD_SEVER committed | meshes=15,16,17 | native_stumps=%d",
                        #minion_gibbing._gibs.head)
                end
            end

            if result and record and attempt and alive(record.visual) then
                local zone = d4_limb_gibs.resolve_newly_gibbed_zone(
                    record,
                    hit_zone_name_or_nil,
                    before,
                    minion_gibbing._gibs
                )
                if zone then
                    -- At gib() return the zone list contains only body-side
                    -- stumps for ordinary queued routes. *_remove routes also
                    -- land here but will never receive the detached callback.
                    local native_stumps = {}
                    for _, gib_unit in ipairs(
                        minion_gibbing._gibs[zone] or {}
                    ) do
                        native_stumps[#native_stumps + 1] = gib_unit
                    end

                    local sever, sever_err =
                        d4_limb_gibs.commit_body_sever(
                            record,
                            zone,
                            before,
                            attempt,
                            native_stumps
                        )
                    if sever then
                        mod:info(
                            "D4_BODY_SEVER committed | zone=%s | route=%s | variant=%s | family=%s | native_stumps=%d",
                            tostring(zone), tostring(sever.route),
                            tostring(record.asset and record.asset.name),
                            tostring(record.family), #native_stumps
                        )
                    elseif sever_err ~= "already_committed" then
                        mod:warning(
                            "D4_BODY_SEVER fail-closed | zone=%s | reason=%s",
                            tostring(zone), tostring(sever_err)
                        )
                    end
                end
            end

            d4_torso_gibs.finish(torso_attempt, result, minion_gibbing._gibs)
            return result
        end
    )

    mod:hook_safe(
        MinionGibbing,
        "spawn_gib_from_queue",
        function(
            minion_gibbing,
            _unit,
            gib_settings,
            _gib_position,
            _gib_rotation,
            hit_zone_name,
            _attack_direction,
            _damage_profile,
            hit_zone_gib_template
        )
            handle_authoritative_gib_spawn(
                minion_gibbing,
                gib_settings,
                hit_zone_name,
                hit_zone_gib_template
            )
        end
    )
end)

-- UnitSpawnerManager may synchronously destroy a native gib inside
-- mark_for_deletion. Retire the render-only Teletubby child before calling the
-- native function. cleanup_carrier matches exact carrier identity only.
mod:hook_require(
    "scripts/foundation/managers/unit_spawner/unit_spawner_manager",
    function(UnitSpawnerManager)
        mod:hook(
            UnitSpawnerManager,
            "mark_for_deletion",
            function(func, unit_spawner_manager, unit)
                -- The minion itself also owns a linked replacement plus cap
                -- children. Clean these before native parent deletion, rather
                -- than waiting for extension teardown after the parent dies.
                local record = records[unit]
                if record then
                    destroy_visual(record, false)
                    records[unit] = nil
                end
                local cleanup_ok, cleanup_err =
                    pcall(teletubby_gibs.cleanup_carrier, unit)
                if not cleanup_ok then
                    report(
                        "detached_gib_carrier_cleanup",
                        "Could not unlink detached Teletubby render child before native gib deletion: "
                            .. tostring(cleanup_err)
                    )
                end
                local d4_cleanup_ok, d4_cleanup_err =
                    pcall(d4_limb_gibs.cleanup_carrier, unit)
                    pcall(d4_torso_gibs.cleanup_carrier, unit)
                if not d4_cleanup_ok then
                    report(
                        "d4_detached_carrier_cleanup",
                        "Could not unlink D4 detached render child before native gib deletion: "
                            .. tostring(d4_cleanup_err)
                    )
                end
                return func(unit_spawner_manager, unit)
            end
        )
    end
)

mod:hook_safe("MinionVisualLoadoutExtension", "_send_on_show_hide_weapon_event", function(extension, should_hide)
    local record = records[extension._unit]
    if record and alive(record.visual) then
        weapon_proxy.native_show_hide(record, should_hide)
        if record.native_link then
            native_link.refresh_native_visibility(record)
            update_weapon_presentation(record, true)
        else
            weapon_proxy.refresh_visibility(record)
            weapon_proxy.force_hide_active_native(record)
        end
    end
end)

mod:hook_safe("MinionVisualLoadoutExtension", "_send_on_death_event", function(extension)
    local record = records[extension._unit]
    if record and alive(record.visual) then
        weapon_proxy.native_death(record)
        if not record.dead then
            record.dead = true
            record.dead_at = clock
            if not record.native_link then
                -- Legacy 40-bone visuals still need explicit ragdoll-root tracking.
                pcall(Unit.set_local_scale, record.visual, 1,
                    Vector3(record.scale, record.scale, record.scale))
                if record.native_hips_node then
                    record.corpse_reference_hips = Vector3Box(
                        native_node_local_position(record, record.native_hips_node))
                    record.corpse_reference_offset = Vector3Box(
                        Unit.local_position(record.visual, 1))
                end
            end
            -- Native-linked visuals inherit the parent's ragdoll bones directly
            -- through LINK_MODE_NODE_NAME and need no corpse root correction.
        end

        if record.native_link then
            -- Corpse/death setup may replace the parent's Fade registration.
            -- Re-assert exact no-proximity-fade after the native death event.
            suppress_native_fade(record, true)
            pcall(Unit.set_unit_visibility, record.visual, true, true)
            local mesh_ok, mesh_error = intact_meshes.refresh(record)
            if not mesh_ok then report("optimized_death_visibility", tostring(mesh_error)) end
        end
    end
end)

local function mark_outline_dirty(system, unit)
    local record = records[unit]
    if record then record.outline_dirty = true end
end
for _, method in ipairs({ "add_outline", "remove_outline", "remove_all_outlines", "_show_outline", "_hide_outline", "on_remove_extension" }) do
    mod:hook_safe("OutlineSystem", method, mark_outline_dirty)
end
mod:hook_safe("OutlineSystem", "update", function(system)
    local timer = presentation_perf.start()
    for _, record in pairs(records) do
        if alive(record.visual) then safe_sync_outline(record, system, false) end
    end
    presentation_perf.finish("outline", timer)
end)

mod.update = function(dt)
    if not enabled then return end
    local timer = presentation_perf.start()
    clock = clock + (dt or 0)
    native_material_binding.advance_frame()
    -- Process package-generation reset before any module acquires a provider.
    -- Otherwise the first blood update acquires a ticket that ensure_assets
    -- immediately releases, then reacquires in the same frame.
    ensure_assets()
    fg_probe.update(clock)
    teletubby_gibs.update(dt)
    d4_limb_gibs.update(dt)
    d4_torso_gibs.update()
    surface_blood.update(clock)
    if clock >= scan_at then
        scan_at = clock + 2
        scan_existing()
    end
    local budget = 12
    for unit, record in pairs(records) do
        if not alive(unit) then
            destroy_visual(record, false)
            records[unit] = nil
        elseif not record.failed and not alive(record.visual) and budget > 0 then
            local can_spawn = record.asset.ready
            if native_mode_registered then
                can_spawn = native_asset_ready(native_link.spec(record.family, record.asset.name))
            end
            if can_spawn then
                spawn_visual(record)
                budget = budget - 1
            end
        end
    end
    presentation_perf.finish("maintenance", timer)
    presentation_perf.update(mod, dt, records)
end

mod.on_all_mods_loaded = function()
    mod:info("Teletubbies D4 runtime candidate ready; native-linked bodies use the Source-chain bridge, detached heads keep the proven exact-carrier path, and full limb dismemberment uses the audited two-lifecycle contract: corpse sever/cap at successful MinionGibbing.gib and render-only detached limb only on the exact native spawn_gib_from_queue carrier. Native gibs remain physics/collision/lifecycle authority.")
end

mod.on_disabled = function()
    enabled = false
    clear_records(true)
    release_assets()
end

mod.on_enabled = function()
    enabled = true
    scan_at = 0
    for _, asset in ipairs(assets) do asset.retry_at = 0 end
    for _, state in pairs(native_asset_states) do state.retry_at = 0 end
end

mod.on_setting_changed = function(setting_id)
    if setting_id ~= "variant" and setting_id ~= "aligned_visual_scale" then return end
    if native_mode_registered and setting_id == "aligned_visual_scale" then
        mod:echo("Native-link mode locks visual scale in the compiled asset so weakpoint and sole anchors cannot drift; the legacy size setting is ignored.")
        return
    end
    for _, record in pairs(records) do
        destroy_visual(record, true)
        if setting_id == "variant" then record.asset = choose_asset(record.family) end
        record.failed = false
    end
end

mod.on_game_state_changed = function(status, state_name)
    if status == "enter" and state_name == "StateGameplay" then
        ensure_assets()
    elseif status == "exit" and state_name == "StateGameplay" then
        clear_records(true)
        release_assets()
    end
end

mod.on_unload = function()
    enabled = false
    clear_records(true)
    release_assets()
    if api then api.release_owner(mod) end
end

