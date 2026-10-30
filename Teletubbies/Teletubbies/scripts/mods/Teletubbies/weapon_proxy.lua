local VisualLoadoutCustomization = require("scripts/extension_systems/visual_loadout/utilities/visual_loadout_customization")
local SideColor = require("scripts/utilities/side_color")

-- Visual-only weapon mirrors for the Teletubby overlay.
-- Native weapons remain authoritative for gameplay, muzzle, collision and drops.
-- We spawn an unregistered cosmetic copy only while a weapon is wielded, then
-- copy ranged weapons at their authoritative muzzle pose; melee/shield
-- copies translate the native attach point to the Teletubby palm.
-- No source arm bone is rotated here.
local M = {}
local MinionVisualLoadout = require("scripts/utilities/minion_visual_loadout")
local fx_scope


local function alive(unit)
    return unit ~= nil and Unit.alive(unit)
end

local function slot_visible(slot)
    return slot.visible ~= false and slot.state ~= "unequipped" and slot.state ~= "dropped"
end

local function weapon_metadata(record, name)
    local inventory = record.extension._inventory
    local slots = inventory and inventory.slots
    local metadata = slots and slots[name]
    -- Vanguard shields are gameplay/loadout weapon surfaces even on builds
    -- where slot metadata does not consistently advertise is_weapon.
    if name == "slot_shield" then
        return metadata or { is_weapon = true, use_outline = true }
    end
    return metadata and metadata.is_weapon == true and metadata or nil
end

local VANGUARD_BREEDS = {
    cultist_vanguard = true,
    renegade_vanguard = true,
}

local function proxy_mode(record, name, slot)
    if slot.state == "wielded" then return "wielded" end

    -- Vanguard shield users are a dual-hand special case in the native loadout:
    -- slot_shield is the one marked "wielded", while slot_melee_weapon remains
    -- "unwielded" even though its unwielded attach node can be a hand weapon
    -- attach. 0.2.15 hid that native slot to stop it floating on the invisible
    -- human rig, which also made the hammer disappear. Mirror only this known
    -- hand-carried companion case as a cosmetic proxy.
    if VANGUARD_BREEDS[record.extension._breed_name]
        and name == "slot_melee_weapon" and slot.state == "unwielded" then
        local slots = record.extension._slots or {}
        local shield = slots.slot_shield
        local shield_active_or_dropped = shield
            and (shield.state == "wielded" or shield.state == "dropped")
        if shield_active_or_dropped then
            local item = slot.item_data
            local node = item and (item.unwielded_attach_node or item.attach_node)
            local text = tostring(node or "")
            if text:find("weaponattach", 1, true) then return "companion" end
        end
    end

    return nil
end

local function attach_node_for_mode(slot, mode)
    local item = slot.item_data
    if not item then return nil end
    if mode == "companion" then
        return item.unwielded_attach_node or item.attach_node
    end
    return item.wielded_attach_node
end

local function side_for_slot(name, slot, mode)
    local node = attach_node_for_mode(slot, mode)
    local text = tostring(node or "")
    if text:find("left", 1, true) then return "left" end
    if text:find("right", 1, true) then return "right" end
    if tostring(name):find("shield", 1, true) then return "left" end
    return "right"
end

local function flatten_units(root, attachment_map)
    local result, seen = {}, {}
    local function add(unit)
        if unit and not seen[unit] then
            seen[unit] = true
            result[#result + 1] = unit
        end
    end
    add(root)
    if type(attachment_map) == "table" then
        for parent, children in pairs(attachment_map) do
            add(parent)
            if type(children) == "table" then
                for _, child in pairs(children) do add(child) end
            end
        end
    end
    return result
end

local function proxy_flow_event(proxy, event)
    if not Unit.flow_event then return end
    for _, unit in ipairs(proxy.units or {}) do
        if alive(unit) then pcall(Unit.flow_event, unit, event) end
    end
end

local function sync_proxy_flow_visibility(proxy, visible)
    if proxy.flow_visible == visible then return false end
    proxy.flow_visible = visible
    proxy_flow_event(proxy, visible and "show_weapon" or "hide_weapon")
    return true
end

local function filtered_inherited_override(item, item_definitions)
    if type(item) == "string" then item = item_definitions and item_definitions[item] end
    if type(item) ~= "table" then return nil end

    local textures
    for _, entry in pairs(item.texture_material_overrides or {}) do
        if entry.material_slot == nil or entry.material_slot == "" then
            textures = textures or {}
            textures[#textures + 1] = entry
        end
    end

    -- Minion material override slots are applied to the native character root
    -- after weapon slots have already been linked. Scalar/vector overrides and
    -- texture-for-all-materials calls use recursive=true, so native weapons
    -- inherit them. A freestanding proxy does not. Mirror only the fields that
    -- actually propagate from the parent; do not copy root-only material swaps.
    return {
        scalar_material_overrides = item.scalar_material_overrides,
        vector2_material_overrides = item.vector2_material_overrides,
        vector3_material_overrides = item.vector3_material_overrides,
        vector4_material_overrides = item.vector4_material_overrides,
        texture_material_overrides = textures,
    }
end

local function apply_parent_visual_state(record, proxy)
    local extension = record.extension
    local item_definitions = extension._item_definitions

    for _, slot in pairs(extension._material_override_slots or {}) do
        local item_data = slot.item_data
        for _, override in pairs(item_data and item_data.material_override_items or {}) do
            local filtered = filtered_inherited_override(override, item_definitions)
            if filtered then
                pcall(
                    VisualLoadoutCustomization.apply_material_override_item,
                    proxy.unit,
                    proxy.unit,
                    false,
                    filtered,
                    false,
                    item_definitions
                )
            end
        end
    end

    local breed = extension._breed
    local variables = breed and breed.side_color_material_variables
    if variables and SideColor and SideColor.minion_color then
        local ok, tint = pcall(SideColor.minion_color, record.unit)
        if ok and tint then
            local _, r, g, b = Quaternion.to_elements(tint)
            local color = Vector3(r, g, b)
            for index = 1, #variables do
                pcall(Unit.set_vector3_for_materials, proxy.unit, variables[index], color, true)
            end
        end
    end

    proxy.parent_visual_state_applied = true
    return true
end

local function sync_proxy_shield_state(proxy, slot)
    local shield = slot.shield_settings
    if not shield then
        if proxy.shield_state == nil then return false end
        proxy.shield_state = nil
        return true
    end

    local state_index = shield.current_state or 0
    if proxy.shield_state == state_index then return false end
    proxy.shield_state = state_index
    if state_index <= 0 then return true end

    local wanted = shield.unit_states and shield.unit_states[state_index]
    if wanted and Unit.set_visibility then
        for _, mesh in ipairs(wanted.meshes_to_hide or {}) do
            pcall(Unit.set_visibility, proxy.unit, mesh, false, true)
        end
        for _, mesh in ipairs(wanted.meshes_to_show or {}) do
            pcall(Unit.set_visibility, proxy.unit, mesh, true, true)
        end
    end

    local material = shield.update_material_scalar
    local value = material and material.scalar_values and material.scalar_values[state_index]
    if value ~= nil and Unit.set_vector2_for_materials then
        pcall(Unit.set_vector2_for_materials, proxy.unit, material.variable_name, Vector3(value, 1, 0), true)
    end
    return true
end

local function sync_proxy_runtime_state(record, proxy, slot, visible)
    local changed = false
    if not proxy.parent_visual_state_applied then
        changed = apply_parent_visual_state(record, proxy) or changed
    end
    changed = sync_proxy_flow_visibility(proxy, visible) or changed
    changed = sync_proxy_shield_state(proxy, slot) or changed
    if changed then
        record.weapon_proxy_visual_state_syncs = (record.weapon_proxy_visual_state_syncs or 0) + 1
    end
    return changed
end

local function destroy_proxy(record, name)
    local proxies = record.weapon_proxies
    local proxy = proxies and proxies[name]
    if not proxy then return end
    local spawner = Managers and Managers.state and Managers.state.unit_spawner
    for index = #(proxy.units or {}), 1, -1 do
        local unit = proxy.units[index]
        if alive(unit) then
            local deleted = false
            if spawner and spawner.mark_for_deletion then
                deleted = pcall(spawner.mark_for_deletion, spawner, unit)
            end
            if not deleted and record.world then
                pcall(World.destroy_unit, record.world, unit)
            end
        end
    end
    proxies[name] = nil
    record.outline_dirty = true
end

local function spawn_proxy(record, name, slot, side)
    local spawner = Managers and Managers.state and Managers.state.unit_spawner
    local item_definitions = record.extension._item_definitions
    if not spawner or not item_definitions or not slot.item_data then
        return nil, "visual loadout context unavailable"
    end

    local attach_settings = {
        world = record.world,
        unit_spawner = spawner,
        character_unit = record.unit,
        item_definitions = item_definitions,
        attach_pose = Unit.world_pose(slot.unit, 1),
        is_minion = true,
        breed_name = record.extension._breed_name,
    }

    local ok, unit, attachment_map = pcall(
        VisualLoadoutCustomization.spawn_item,
        slot.item_data,
        attach_settings,
        nil,
        false,
        false,
        false,
        nil,
        nil
    )
    if not ok or not alive(unit) then
        return nil, ok and "spawn_item returned no live unit" or tostring(unit)
    end

    return {
        unit = unit,
        units = flatten_units(unit, attachment_map),
        side = side,
        source_slot_unit = slot.unit,
        item_data = slot.item_data,
        fx_nodes = {},
        visible = true,
        pose_ok = false,
        flow_visible = nil,
        shield_state = nil,
        parent_visual_state_applied = false,
        item_name = slot.item_data.name,
    }
end

local function zero_position(pose)
    return Matrix4x4.transform(pose, Vector3(0, 0, 0))
end

local function set_proxy_visibility(proxy, visible)
    if proxy.visible == visible then return end
    proxy.visible = visible
    for _, unit in ipairs(proxy.units or {}) do
        if alive(unit) then Unit.set_unit_visibility(unit, visible, true) end
    end
end

local function native_slot_visible(slot)
    return slot.visible ~= false and slot.state ~= "unequipped"
end

local function desired_native_slot_visibility(record, name, slot, proxy_active)
    if record.native_outline_fallback then
        return native_slot_visible(slot)
    end
    if slot.state == "dropped" then
        -- Most dropped weapons are authoritative detached world/gameplay
        -- visuals and should stay visible. Vanguard shields are the known
        -- exception: after shield break the loadout slot render can remain at
        -- its last hand/attach transform while Darktide owns the actual
        -- gameplay break/drop separately. Showing that slot is the historical
        -- "floating shield" regression, so suppress only this render surface.
        if VANGUARD_BREEDS[record.extension._breed_name] and name == "slot_shield" then
            return false
        end
        return native_slot_visible(slot)
    end
    -- Carried/sheathed slots remain hidden with the human rig. A currently
    -- wielded native weapon is shown only as the fail-closed fallback when no
    -- cosmetic proxy owns presentation.
    return not record.native_weapons_hidden_by_flow
        and slot.state == "wielded" and not proxy_active and native_slot_visible(slot)
end

local function set_unit_render_visibility(unit, visible)
    if not alive(unit) then return end
    -- Minion loadout code can re-assert mesh visibility after wield/unwield
    -- transitions. Drive both visibility APIs so the authoritative native
    -- gameplay weapon never remains as a second visible copy while a cosmetic
    -- proxy is active.
    Unit.set_unit_visibility(unit, visible, true)
    if Unit.set_unit_objects_visibility then
        Unit.set_unit_objects_visibility(unit, visible)
    end
end

local function set_native_slot_visibility(record, name, slot, visible, force)
    record.native_slot_visibility_cache = record.native_slot_visibility_cache or {}
    local cache = record.native_slot_visibility_cache[name]
    local same_target = cache
        and cache.unit == slot.unit
        and cache.attachments == slot.attachments
        and cache.visible == visible

    if same_target and not force then return false end

    set_unit_render_visibility(slot.unit, visible)
    for _, attachment in pairs(slot.attachments or {}) do
        set_unit_render_visibility(attachment, visible)
    end
    record.native_slot_visibility_cache[name] = {
        unit = slot.unit,
        attachments = slot.attachments,
        visible = visible,
    }
    return true
end

local function refresh_slot_visibility(record, name, slot, force)
    local proxy = record.weapon_proxies and record.weapon_proxies[name]
    local mode = proxy_mode(record, name, slot)
    local proxy_active = proxy and alive(proxy.unit) and proxy.pose_ok == true and mode ~= nil
        and slot_visible(slot) and not record.native_outline_fallback and not record.native_weapons_hidden_by_flow
    if proxy then
        if proxy.outline_active ~= (proxy_active == true) then
            proxy.outline_active = proxy_active == true
            record.outline_dirty = true
            record.outline_color_key = nil
        end
        set_proxy_visibility(proxy, proxy_active == true)
        sync_proxy_runtime_state(record, proxy, slot, proxy_active == true)
    end
    local native_visible = desired_native_slot_visibility(record, name, slot, proxy_active == true)
    local wrote_visibility = set_native_slot_visibility(record, name, slot, native_visible == true, force == true)
    if proxy_active and wrote_visibility then
        record.native_weapon_hide_refreshes = (record.native_weapon_hide_refreshes or 0) + 1
    end
end

function M.clear(record)
    if record.weapon_proxies then
        local names = {}
        for name in pairs(record.weapon_proxies) do names[#names + 1] = name end
        for _, name in ipairs(names) do destroy_proxy(record, name) end
    end
    for name, slot in pairs(record.extension._slots or {}) do
        if weapon_metadata(record, name) then
            set_native_slot_visibility(record, name, slot, native_slot_visible(slot), true)
        end
    end
    record.weapon_proxies = nil
    record.weapon_proxy_failed = nil
    record.weapon_proxy_generation = nil
    record.native_slot_visibility_cache = nil
end

local function update_pose(record, proxy, slot, mode, name)
    if name == "slot_ranged_weapon" and not M.fx_bridge_ready then
        if not alive(slot.unit) then return false, "native ranged weapon unavailable" end
        -- Exact pose includes scale. Every cloned attachment/muzzle retains
        -- the native item's transform, where hitscan and shot FX originate.
        Unit.set_local_pose(proxy.unit, 1, Unit.world_pose(slot.unit, 1))
        proxy.pose_source = "native_ranged_world_pose"
        proxy.last_gap = 0
        return true
    end
    local hand = record.weapon_hands and record.weapon_hands[proxy.side]
    if not hand or not alive(record.visual) or not alive(slot.unit) then
        return false, "hand or weapon unavailable"
    end

    local palm_pose = Unit.world_pose(record.visual, hand.node)
    local palm = Matrix4x4.transform(palm_pose, Vector3(hand.palm[1], hand.palm[2], hand.palm[3]))

    local node_name = attach_node_for_mode(slot, mode)
    if node_name == nil then return false, tostring(mode) .. " attach node unavailable" end
    -- Node indices are stable for one carrier lifetime. World pose stays live.
    local attach_node = proxy.attach_node
    if proxy.attach_parent ~= record.unit or proxy.attach_name ~= node_name then
        local ok, node = pcall(Unit.node, record.unit, node_name)
        if not ok then return false, "native " .. tostring(mode) .. " attach node unavailable" end
        attach_node = node
        proxy.attach_parent, proxy.attach_name, proxy.attach_node = record.unit, node_name, node
    end

    local native_attach = zero_position(Unit.world_pose(record.unit, attach_node))
    local native_weapon_pose = Unit.world_pose(slot.unit, 1)
    local native_root = zero_position(native_weapon_pose)
    local target = native_root + (palm - native_attach)

    -- The cosmetic copy keeps the exact native weapon orientation and internal
    -- root offset. Only its world translation moves with the Teletubby palm.
    if name == "slot_ranged_weapon" then
        -- Retain native orientation AND scale, then change only cosmetic root
        -- translation. Scoped MinionFxExtension lookups use this proxy muzzle;
        -- native hitscan and inventory are never redirected.
        Unit.set_local_pose(proxy.unit, 1, native_weapon_pose)
        proxy.pose_source = "source_palm_with_scoped_fx"
    else
        Unit.set_local_rotation(proxy.unit, 1, Unit.world_rotation(slot.unit, 1))
        proxy.pose_source = "source_palm_translation"
    end
    Unit.set_local_position(proxy.unit, 1, target)
    proxy.last_gap = 0
    return true
end

function M.is_active(record, name)
    local proxy = record.weapon_proxies and record.weapon_proxies[name]
    if not proxy or not alive(proxy.unit) or proxy.pose_ok ~= true or record.native_outline_fallback
        or record.native_weapons_hidden_by_flow then return false end
    local slot = record.extension._slots and record.extension._slots[name]
    return slot ~= nil and proxy_mode(record, name, slot) ~= nil and slot_visible(slot)
end

function M.update(record)
    record.weapon_proxies = record.weapon_proxies or {}
    record.weapon_proxy_failed = record.weapon_proxy_failed or {}

    local generation = (record.weapon_proxy_generation or 0) + 1
    record.weapon_proxy_generation = generation
    for name, slot in pairs(record.extension._slots or {}) do
        local metadata = weapon_metadata(record, name)
        local mode = metadata and slot and proxy_mode(record, name, slot)
        local should_proxy = mode ~= nil and slot_visible(slot)
            and alive(slot.unit) and slot.item_data ~= nil

        if should_proxy then
            local proxy = record.weapon_proxies[name]
            if proxy and (proxy.source_slot_unit ~= slot.unit or proxy.item_data ~= slot.item_data) then
                destroy_proxy(record, name)
                proxy = nil
            end
            if not proxy and record.weapon_proxy_failed[name] ~= slot.unit then
                local created, err = spawn_proxy(record, name, slot, side_for_slot(name, slot, mode))
                if created then
                    record.weapon_proxies[name] = created
                    proxy = created
                    record.weapon_proxy_failed[name] = nil
                    -- A new freestanding item needs both current layers
                    -- and color even when the body's outline has not changed.
                    record.outline_dirty = true
                    record.outline_color_key = nil
                else
                    record.weapon_proxy_failed[name] = slot.unit
                    record.weapon_proxy_last_error = err
                    record.weapon_proxy_failure_count = (record.weapon_proxy_failure_count or 0) + 1
                end
            end
            if proxy then
                proxy.update_generation = generation
                proxy.mode = mode
                proxy.side = side_for_slot(name, slot, mode)
                local ok = update_pose(record, proxy, slot, mode, name)
                proxy.pose_ok = ok == true
                if not ok then set_proxy_visibility(proxy, false) end
            end
            refresh_slot_visibility(record, name, slot, false)
        else
            record.weapon_proxy_failed[name] = nil
            if record.weapon_proxies[name] then destroy_proxy(record, name) end
            if metadata then
                local native_visible = desired_native_slot_visibility(record, name, slot, false)
                set_native_slot_visibility(record, name, slot, native_visible == true, false)
            end
        end
    end

    -- Lua pairs permits deleting the current key; no per-frame seen/stale tables.
    for name, proxy in pairs(record.weapon_proxies) do
        if proxy.update_generation ~= generation then destroy_proxy(record, name) end
    end
end

function M.refresh_visibility(record, force)
    for name, slot in pairs(record.extension._slots or {}) do
        if weapon_metadata(record, name) then refresh_slot_visibility(record, name, slot, force == true) end
    end
end

function M.force_hide_active_native(record)
    -- Explicit recovery path for a native loadout event that may have re-shown
    -- the authoritative weapon behind our back. Normal steady-state updates use
    -- the visibility cache and do not rewrite render visibility every frame.
    for name, slot in pairs(record.extension._slots or {}) do
        if M.is_active(record, name) then
            if set_native_slot_visibility(record, name, slot, false, true) then
                record.native_weapon_hide_refreshes = (record.native_weapon_hide_refreshes or 0) + 1
            end
        end
    end
end

function M.sync_runtime_state(record)
    for name, slot in pairs(record.extension._slots or {}) do
        local proxy = record.weapon_proxies and record.weapon_proxies[name]
        if proxy and alive(proxy.unit) then
            sync_proxy_runtime_state(record, proxy, slot, M.is_active(record, name))
        end
    end
end

function M.native_show_hide(record, should_hide)
    record.native_weapons_hidden_by_flow = should_hide == true
    for name, slot in pairs(record.extension._slots or {}) do
        local proxy = record.weapon_proxies and record.weapon_proxies[name]
        if proxy and alive(proxy.unit) then
            sync_proxy_flow_visibility(proxy, not should_hide and M.is_active(record, name))
        end
    end
end

function M.native_death(record)
    for _, proxy in pairs(record.weapon_proxies or {}) do
        if alive(proxy.unit) then proxy_flow_event(proxy, "on_death") end
    end
end

function M.sync_outline(record, all_layers, active_layers, bound_layers, restoring_native)
    for name, proxy in pairs(record.weapon_proxies or {}) do
        local metadata = weapon_metadata(record, name)
        local draw = not restoring_native and M.is_active(record, name)
            and metadata and metadata.use_outline == true
        local outlined = false
        for layer in pairs(all_layers or {}) do
            -- Preserve exactly the native-selected, compiled layer set.
            local enabled = bound_layers[layer] == true and draw and active_layers[layer] == true
            outlined = outlined or enabled
            for _, unit in ipairs(proxy.units or {}) do
                if alive(unit) then Unit.set_material_layer(unit, layer, enabled) end
            end
        end
        -- Native OutlineSystem disables culling for outlined linked loadout.
        -- These copies are freestanding and cannot inherit that root call.
        -- Without this, cover can cull the item before its x-ray pass runs.
        for _, unit in ipairs(proxy.units or {}) do
            if alive(unit) then Unit.set_unit_culling(unit, not outlined, true) end
        end
    end
end

function M.sync_outline_color(record, active_layers, vector)
    if not vector then return end
    for name, proxy in pairs(record.weapon_proxies or {}) do
        local metadata = weapon_metadata(record, name)
        if M.is_active(record, name) and metadata and metadata.use_outline == true then
            for layer in pairs(active_layers or {}) do
                for _, unit in ipairs(proxy.units or {}) do
                    if alive(unit) then
                        pcall(Unit.set_vector3_for_material, unit, layer, "outline_color", vector)
                    end
                end
            end
        end
    end
end

-- Resolve only nodes on our cosmetic item, never from a nearby enemy.
function M.fx_node(record, source_name, lookup)
    if not record or not M.is_active(record, "slot_ranged_weapon") then return nil end
    local proxy = record.weapon_proxies.slot_ranged_weapon
    local sources = proxy.item_data and proxy.item_data.fx_sources
    local node_name = lookup == false and source_name or sources and sources[source_name]
    if not node_name then return nil end
    local cached = proxy.fx_nodes[node_name]
    if cached and alive(cached.unit) then return cached.unit, cached.node end
    for _, unit in ipairs(proxy.units) do
        if alive(unit) and Unit.has_node(unit, node_name) then
            local node = Unit.node(unit, node_name)
            proxy.fx_nodes[node_name] = {unit = unit, node = node}
            return unit, node
        end
    end
end

function M.install_fx_bridge(mod, get_record)
    mod:hook(MinionVisualLoadout, "attachment_unit_and_node_from_node_name",
        function(func, item, source_name, lookup)
            if fx_scope and item == fx_scope.native_slot then
                local unit, node = M.fx_node(fx_scope.record, source_name, lookup)
                if unit then return unit, node end
            end
            return func(item, source_name, lookup)
        end)
    local function scoped(func, extension, slot_name, ...)
        local record = get_record(extension._unit)
        if slot_name ~= "slot_ranged_weapon" or not record or not M.is_active(record, slot_name) then
            return func(extension, ...)
        end
        -- Scoped to these local presentation-only functions. Restore even when
        -- another FX hook throws; never replace slot_item or native inventory.
        local previous = fx_scope
        fx_scope = {record = record, native_slot = record.extension._slots[slot_name]}
        local ok, value = pcall(func, extension, ...)
        fx_scope = previous
        if not ok then error(value) end
        return value
    end
    mod:hook("MinionFxExtension", "_trigger_inventory_vfx",
        function(func, extension, effect, slot_name, source_name)
            return scoped(func, extension, slot_name, effect, slot_name, source_name)
        end)
    mod:hook("MinionFxExtension", "_trigger_unit_line_fx",
        function(func, extension, effect, slot_name, source_name, end_position)
            return scoped(func, extension, slot_name, effect, slot_name, source_name, end_position)
        end)
    mod:hook("MinionFxExtension", "_trigger_inventory_wwise_event",
        function(func, extension, event, slot_name, source_name, target, ranged)
            return scoped(func, extension, slot_name, event, slot_name, source_name, target, ranged)
        end)
    M.fx_bridge_ready = true
end

function M.status(records)
    local active, failures, hide_refreshes, visual_syncs = 0, 0, 0, 0
    for _, record in pairs(records or {}) do
        for name in pairs(record.weapon_proxies or {}) do
            if M.is_active(record, name) then active = active + 1 end
        end
        failures = failures + (record.weapon_proxy_failure_count or 0)
        hide_refreshes = hide_refreshes + (record.native_weapon_hide_refreshes or 0)
        visual_syncs = visual_syncs + (record.weapon_proxy_visual_state_syncs or 0)
    end
    return active, failures, hide_refreshes, visual_syncs
end

function M.describe(record)
    local parts = {}
    local wielded = record.extension._wielded_slot_name
    for name, slot in pairs(record.extension._slots or {}) do
        if weapon_metadata(record, name) then
            local proxy = record.weapon_proxies and record.weapon_proxies[name]
            local mode = proxy_mode(record, name, slot)
            local item = slot.item_data
            parts[#parts + 1] = string.format(
                "%s[state=%s,wielded=%s,mode=%s,proxy=%s,active=%s,item=%s,wield_node=%s,unwield_node=%s,flow=%s,shield=%s,pose=%s]",
                tostring(name), tostring(slot.state), tostring(wielded == name), tostring(mode),
                tostring(proxy ~= nil), tostring(M.is_active(record, name)),
                tostring((proxy and proxy.item_name) or (item and item.name) or "?"),
                tostring(item and item.wielded_attach_node),
                tostring(item and (item.unwielded_attach_node or item.attach_node)),
                tostring(proxy and proxy.flow_visible),
                tostring(proxy and proxy.shield_state),
                tostring(proxy and proxy.pose_source)
            )
        end
    end
    return table.concat(parts, " ")
end

return M
