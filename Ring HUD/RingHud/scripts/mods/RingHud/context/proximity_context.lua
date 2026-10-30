-- File: RingHud/scripts/mods/RingHud/context/proximity_context.lua
local mod = get_mod("RingHud")
if not mod then return {} end

local ProximitySystem = {}

local Vector3_distance_squared = Vector3.distance_squared
local Unit_world_position = Unit.world_position

-------------------------------------------------------------------------------
-- System State & Constants
-------------------------------------------------------------------------------

local ITEM_VALUES = {
    -- Healing (Value: 1-2)
    medical_crate_pocketable = { healing = 1, crate = true },
    medical_crate_deployable = { healing = 1 },
    health_station = { healing = 2 },

    -- Ammo (Value: 1-3)
    small_clip = { ammo = 1 },
    large_clip = { ammo = 2 },
    ammo_cache_pocketable = { ammo = 3, crate = true },
    ammo_cache_deployable = { ammo = 3 },

    -- Stimms (Boolean)
    syringe_corruption_pocketable = { healing = 2, stimm = true },
    syringe_power_boost_pocketable = { stimm = true },
    syringe_speed_boost_pocketable = { stimm = true },
    syringe_ability_boost_pocketable = { stimm = true },

    -- Other Crates (Boolean)
    tome_pocketable = { crate = true },
    grimoire_pocketable = { crate = true },
}

local PROXIMITY_SCAN_INTERVAL = 0.5
local RESCUE_SCAN_INTERVAL = 5
local ADD_MARKER_GRACE_S = 0.25
local MARKERS_AIO_MED_TEMPLATE_NAME = "med_marker"

local next_proximity_scan_time = 0
local next_rescue_scan_time = 0

local deferred_marker_additions = {}
local pending_medcrate_markers = {}
local processed_deployables = setmetatable({}, { __mode = "k" })
local tracked_item_types = setmetatable({}, { __mode = "k" })
local tracked_item_units = mod:persistent_table("tracked_item_units")

local RingHudItemTrackerMarker = mod:io_dofile("RingHud/scripts/mods/RingHud/context/RingHud_marker")

-- Values consumed by other RingHud files.
mod.prox_healing = 0
mod.prox_ammo = 0
mod.prox_stimm = false
mod.prox_crate = false

local are_ringhud_unit_template_hooks_done = false

-------------------------------------------------------------------------------
-- Private Helper Functions
-------------------------------------------------------------------------------

local function _reset_proximity_state()
    mod.prox_healing = 0
    mod.prox_ammo = 0
    mod.prox_stimm = false
    mod.prox_crate = false
end

local function _is_tracked_item_type(name)
    return name ~= nil and ITEM_VALUES[name] ~= nil
end

local function _track_item(unit, item_name)
    if not unit or not _is_tracked_item_type(item_name) then
        return false
    end

    tracked_item_units[unit] = unit
    tracked_item_types[unit] = item_name

    return true
end

local function _untrack_item(unit)
    tracked_item_units[unit] = nil
    tracked_item_types[unit] = nil
    pending_medcrate_markers[unit] = nil
    deferred_marker_additions[unit] = nil
    processed_deployables[unit] = nil
end

local function _hewm()
    return rawget(mod, "_hewm_world_markers")
end

-- Current Darktide stores world markers in an array. This lookup only runs for
-- the rare med-crate marker compatibility path, not during normal proximity scans.
local function _get_marker_for_unit(unit)
    local hewm = _hewm()
    local markers = hewm and hewm._markers

    if not markers or not unit then
        return nil
    end

    for i = 1, #markers do
        local marker = markers[i]

        if marker and marker.unit == unit then
            return marker
        end
    end

    return nil
end

local function _unit_has_any_marker(unit)
    return _get_marker_for_unit(unit) ~= nil
end

local function _unit_has_markers_aio_medcrate_marker(unit)
    local marker = _get_marker_for_unit(unit)

    if not marker then
        return false
    end

    local template = marker.template
    local name = template and template.name or marker.name

    if name == MARKERS_AIO_MED_TEMPLATE_NAME then
        return true
    end

    local data = marker.data

    return data
        and data.type == "medical_crate_deployable"
        and name ~= RingHudItemTrackerMarker.name
        or false
end

local function _ensure_item_template()
    local hewm = _hewm()
    local templates = hewm and hewm._marker_templates

    if not templates then
        return false
    end

    if not templates[RingHudItemTrackerMarker.name] then
        templates[RingHudItemTrackerMarker.name] = RingHudItemTrackerMarker
    end

    return true
end

local function _add_marker(unit, data_for_marker)
    if not unit or not Unit.alive(unit) then
        return
    end

    if _unit_has_markers_aio_medcrate_marker(unit) or _unit_has_any_marker(unit) then
        return
    end

    if not _ensure_item_template() then
        deferred_marker_additions[unit] = data_for_marker
        return
    end

    Managers.event:trigger(
        "add_world_marker_unit",
        RingHudItemTrackerMarker.name,
        unit,
        nil,
        nil,
        data_for_marker
    )
end

local function _handle_deployable_spawn(unit, deployable_name)
    if not unit or not Unit.alive(unit) or processed_deployables[unit] then
        return
    end

    if not _track_item(unit, deployable_name) then
        return
    end

    processed_deployables[unit] = true

    if deployable_name == "medical_crate_deployable" then
        pending_medcrate_markers[unit] = {
            t_added = Managers.time:time("main"),
            name = deployable_name,
        }
    end
end

local function _resolve_item_name(unit)
    local item_name = tracked_item_types[unit]

    if item_name then
        return item_name
    end

    item_name = Unit.get_data(unit, "pickup_type") or Unit.get_data(unit, "rh_marker_type")

    if not item_name then
        local interactee_extension = ScriptUnit.has_extension(unit, "interactee_system")

        if interactee_extension
            and interactee_extension.interaction_type
            and interactee_extension:interaction_type() == "health_station"
        then
            item_name = "health_station"
        end
    end

    if _is_tracked_item_type(item_name) then
        tracked_item_types[unit] = item_name
        return item_name
    end

    return nil
end

-- This is intentionally much slower than the normal proximity scan. Its job is
-- only to recover units missed because of a mod reload or unusual marker order.
local function _run_rescue_discovery(alive_lookup)
    local extension_manager = Managers.state.extension

    if extension_manager then
        local interactees = extension_manager:get_entities("InteracteeExtension")

        if interactees then
            for unit, extension in pairs(interactees) do
                if not tracked_item_units[unit]
                    and (not alive_lookup or alive_lookup[unit])
                    and extension.interaction_type
                    and extension:interaction_type() == "health_station"
                then
                    _track_item(unit, "health_station")
                end
            end
        end
    end

    local hud = Managers.ui and Managers.ui._hud
    local interaction_element = hud and hud:element("HudElementInteraction")
    local interaction_units = interaction_element and interaction_element._interaction_units

    if interaction_units then
        for unit, data in pairs(interaction_units) do
            if not tracked_item_units[unit] and (not alive_lookup or alive_lookup[unit]) then
                local item_name = Unit.get_data(unit, "pickup_type")

                if not _track_item(unit, item_name) then
                    local extension = data and data.extension

                    if extension
                        and extension.interaction_type
                        and extension:interaction_type() == "health_station"
                    then
                        _track_item(unit, "health_station")
                    end
                end
            end
        end
    end

    local hewm = _hewm()
    local markers = hewm and hewm._markers

    if markers then
        for i = 1, #markers do
            local marker = markers[i]
            local unit = marker and marker.unit

            if unit and not tracked_item_units[unit] and (not alive_lookup or alive_lookup[unit]) then
                local data = marker.data
                local item_name = data and data.type

                if item_name == "medical_crate_deployable" or item_name == "health_station" then
                    _track_item(unit, item_name)
                end
            end
        end
    end
end

local function _process_marker_queues()
    if next(deferred_marker_additions) ~= nil then
        local retry = deferred_marker_additions
        deferred_marker_additions = {}

        for unit, payload in pairs(retry) do
            if unit and Unit.alive(unit) then
                _add_marker(unit, payload)
            end
        end
    end

    if next(pending_medcrate_markers) == nil then
        return
    end

    local now = Managers.time:time("main")

    for unit, info in pairs(pending_medcrate_markers) do
        if not Unit.alive(unit) then
            _untrack_item(unit)
        elseif now - info.t_added >= ADD_MARKER_GRACE_S then
            if not _unit_has_markers_aio_medcrate_marker(unit) and not _unit_has_any_marker(unit) then
                _add_marker(unit, { rh_pickup_name = info.name })
            end

            pending_medcrate_markers[unit] = nil
        end
    end
end

-------------------------------------------------------------------------------
-- Public System Functions
-------------------------------------------------------------------------------

function ProximitySystem.init()
    -- Most resources are discovered by the vanilla interaction HUD. Cache their
    -- type once here so the periodic proximity scan performs no extension lookup.
    mod:hook_safe(CLASS.HudElementInteraction, "_on_interaction_marker_spawned",
        function(self_hud_interaction, unit)
            if not unit or not Unit.alive(unit) then
                return
            end

            local item_name = Unit.get_data(unit, "pickup_type")

            if not _track_item(unit, item_name)
                and ScriptUnit.has_extension(unit, "interactee_system")
            then
                local interactee_extension = ScriptUnit.extension(unit, "interactee_system")

                if interactee_extension
                    and interactee_extension.interaction_type
                    and interactee_extension:interaction_type() == "health_station"
                then
                    _track_item(unit, "health_station")
                end
            end
        end
    )

    -- Health stations can suppress their interaction marker when the player does
    -- not need healing, so register them directly when their interactee starts.
    if CLASS.InteracteeExtension then
        mod:hook_safe(CLASS.InteracteeExtension, "init", function(self, extension_init_context, unit, ...)
            if self.interaction_type and self:interaction_type() == "health_station" then
                _track_item(unit, "health_station")
            end
        end)
    end
end

function ProximitySystem.update()
    -- Marker queues are normally empty, so this is only meaningful work while a
    -- deployed med crate is waiting for its short compatibility grace period.
    _process_marker_queues()

    -- RingHud.lua owns this clock. Do not advance it here as well.
    local t_now = mod._ringhud_accumulated_time or 0

    if t_now < next_proximity_scan_time then
        return
    end

    next_proximity_scan_time = t_now + PROXIMITY_SCAN_INTERVAL
    _reset_proximity_state()

    local game_mode_manager = Managers.state and Managers.state.game_mode
    local game_mode_name = game_mode_manager and game_mode_manager:game_mode_name()

    if game_mode_name ~= "coop_complete_objective" and game_mode_name ~= "shooting_range" then
        return
    end

    local player = Managers.player and Managers.player:local_player_safe(1)
    local player_unit = player and player.player_unit
    local alive_lookup = ALIVE

    if not player_unit then
        return
    end

    local player_alive = alive_lookup and alive_lookup[player_unit]

    if player_alive == nil then
        player_alive = Unit.alive(player_unit)
    end

    if not player_alive then
        return
    end

    local range = mod._settings and mod._settings.trigger_detection_range or 0

    if range <= 0 then
        return
    end

    if t_now >= next_rescue_scan_time then
        next_rescue_scan_time = t_now + RESCUE_SCAN_INTERVAL
        _run_rescue_discovery(alive_lookup)
    end

    local player_position = Unit_world_position(player_unit, 1)

    local range_sq = range * range
    local prox_healing = 0
    local prox_ammo = 0
    local prox_stimm = false
    local prox_crate = false

    for unit in pairs(tracked_item_units) do
        local unit_alive = alive_lookup and alive_lookup[unit]

        if unit_alive == nil then
            unit_alive = Unit.alive(unit)
        end

        if not unit_alive then
            _untrack_item(unit)
        else
            local item_name = _resolve_item_name(unit)
            local values = item_name and ITEM_VALUES[item_name]

            if values then
                if Vector3_distance_squared(Unit_world_position(unit, 1), player_position) <= range_sq then
                    local healing = values.healing
                    local ammo = values.ammo

                    if healing and healing > prox_healing then
                        prox_healing = healing
                    end

                    if ammo and ammo > prox_ammo then
                        prox_ammo = ammo
                    end

                    if values.stimm then
                        prox_stimm = true
                    end

                    if values.crate then
                        prox_crate = true
                    end

                    if prox_healing == 2
                        and prox_ammo == 3
                        and prox_stimm
                        and prox_crate
                    then
                        break
                    end
                end
            end
        end
    end

    mod.prox_healing = prox_healing
    mod.prox_ammo = prox_ammo
    mod.prox_stimm = prox_stimm
    mod.prox_crate = prox_crate
end

function ProximitySystem.on_game_state_changed(status, state_name)
    if status ~= "enter" or state_name ~= "StateLoading" then
        return
    end

    next_proximity_scan_time = 0
    next_rescue_scan_time = 0

    table.clear(deferred_marker_additions)
    table.clear(pending_medcrate_markers)
    table.clear(processed_deployables)
    table.clear(tracked_item_types)
    table.clear(tracked_item_units)

    _reset_proximity_state()
end

function ProximitySystem.on_all_mods_loaded()
    if are_ringhud_unit_template_hooks_done then
        return
    end

    -- The deployed medical crate has no vanilla interaction-marker registration
    -- path that is reliable for this HUD use case, so register it at spawn.
    mod:hook_require("scripts/extension_systems/unit_templates", function(unit_templates)
        if are_ringhud_unit_template_hooks_done then
            return
        end

        local medical_crate_template = unit_templates and unit_templates.medical_crate_deployable

        if medical_crate_template then
            mod:hook_safe(medical_crate_template, "husk_init",
                function(unit)
                    _handle_deployable_spawn(unit, "medical_crate_deployable")
                end
            )
            mod:hook_safe(medical_crate_template, "local_unit_spawned",
                function(unit)
                    _handle_deployable_spawn(unit, "medical_crate_deployable")
                end
            )
        end

        are_ringhud_unit_template_hooks_done = true
    end)

    -- Register the invisible fallback marker template once when HEWM is ready.
    if type(mod.on_world_markers_init) == "function" then
        mod:on_world_markers_init(function(hewm)
            if hewm and hewm._marker_templates then
                hewm._marker_templates[RingHudItemTrackerMarker.name] = RingHudItemTrackerMarker
            end
        end)
    end
end

return ProximitySystem
