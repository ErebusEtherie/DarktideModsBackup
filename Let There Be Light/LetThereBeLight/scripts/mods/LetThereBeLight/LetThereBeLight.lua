local mod = get_mod("LetThereBeLight")

local CameraHandler = require("scripts/managers/player/player_game_states/camera_handler")
local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")
local LightControllerSystem = require("scripts/extension_systems/light_controller/light_controller_system")
local ShadingEnvironmentSystem = require("scripts/extension_systems/shading_environment/shading_environment_system")
local WeatherExtension = require("scripts/extension_systems/weather/weather_extension")
local WwiseGameSyncSettings = require("scripts/settings/wwise_game_sync/wwise_game_sync_settings")

-- What each handled theme changes, so the mission looks and sounds like the same map without a
-- modifier. lamps: no theme light groups and the theme level's own lamps off. environment: no theme
-- shading environment and no theme audio state. fire: Inferno's particles, weather and flow fires.
local THEMES = {
    dawn = { setting = "normalize_dawn", lamps = true, environment = true, message = "dawn_standard_environment_active" },
    ember = { setting = "normalize_inferno", lamps = true, environment = true, fire = true, message = "inferno_standard_environment_active" },
    ventilation_purge = { setting = "remove_ventilation_purge_fog", lamps = true, environment = true, message = "ventilation_purge_fog_removed" },
    toxic_gas = { setting = "normalize_toxic_gas", lamps = true, environment = true, message = "toxic_gas_standard_environment_active" },
}

local DARKNESS = {
    lights_on = { lamps = true, message = "power_interruption_atmospheric_lighting_active" },
    normal_environment = { lamps = true, environment = true, message = "power_interruption_standard_lighting_active" },
}

for tag, entry in pairs(THEMES) do
    entry.tag = tag
end

for _, entry in pairs(DARKNESS) do
    entry.tag = "darkness"
end

local HUNTING_GROUNDS_EVENT = "wwise/events/world/play_hunting_grounds_occasionals"
local NO_CHANGES = {}

local env = NO_CHANGES
local env_owner = nil
local theme_units = {}

local function noop() end

-- The game loads exactly one theme: Havoc's when there is Havoc data, else the circumstance's
-- (local_theme_state.lua:34-65). Decided once per circumstance manager (new mission) or setting
-- change; LOS mutators only change what enemies see (stealth_01 has the darkness one).
local function build_env(state)
    local havoc = state.difficulty and state.difficulty:get_parsed_havoc_data()
    local template = state.circumstance:template()
    local tag = havoc and havoc.theme or template and template.theme_tag

    if tag == "darkness" then
        return DARKNESS[mod:get("power_interruption_mode")] or NO_CHANGES
    end

    local entry = THEMES[tag]

    return entry and mod:get(entry.setting) and entry or NO_CHANGES
end

local function mission_env()
    local state = Managers.state
    local circumstance_manager = state and state.circumstance

    if circumstance_manager ~= env_owner then
        env_owner = circumstance_manager
        env = circumstance_manager and build_env(state) or NO_CHANGES
    end

    return env
end

-- A theme spawns as nested levels named "<theme package>.level". Read directly: ThemePackage falls
-- back to the default theme for a tag the map lacks (theme_package.lua:24-38).
local function collect_theme_units(level, level_name, tag)
    local units = {}
    local file_path = level_name and level_name .. "_mission_themes"

    if not (level and file_path and Application.can_get_resource("lua", file_path)) then
        return units
    end

    local theme_level_names = {}

    for _, theme_name in pairs(require(file_path)[tag] or {}) do
        theme_level_names[theme_name .. ".level"] = true
    end

    local nested_levels = Level.nested_levels(level)

    for i = 1, #nested_levels do
        local nested_level = nested_levels[i]

        if theme_level_names[Level.name(nested_level)] then
            local nested_units = Level.units(nested_level, true)

            for j = 1, #nested_units do
                units[nested_units[j]] = true
            end
        end
    end

    return units
end

-- Some theme fires and their sounds are started by the unit's own flow and follow the unit, out of
-- reach of Lua. Theme units without collision whose only component, if any, is a ParticleEffect
-- have no network state, so moving them far below the map takes their fire and sound away.
local HIDDEN_OFFSET = Vector3Box(0, 0, -10000)

local function decoration_unit(unit)
    if Unit.num_actors(unit) > 0 then
        return false
    end

    local guid = Unit.get_data(unit, "component_guids", 1)

    return guid == nil
        or Unit.get_data(unit, "component_guids", 2) == nil
        and Unit.get_data(unit, "components", guid, "name") == "ParticleEffect"
end

local function move_away_decoration_units(units)
    local offset = HIDDEN_OFFSET:unbox()

    for unit in pairs(units) do
        if Unit.alive(unit) and decoration_unit(unit) then
            Unit.set_local_position(unit, 1, Unit.local_position(unit, 1) + offset)
        end
    end
end

-- Level unit components initialize after this call: the theme units are known before any
-- component runs, and every manager the decisions read exists.
mod:hook_require("scripts/game_states/game/gameplay_sub_states/gameplay_init_step_states/gameplay_init_step_extension_units", function(GameplayInitStepExtensionUnits)
    mod:hook(GameplayInitStepExtensionUnits, "_init_extension_unit_registration", function(func, self, world, shared_state, ...)
        local current = mission_env()

        theme_units = (current.lamps or current.fire)
            and collect_theme_units(shared_state.level, shared_state.level_name, current.tag)
            or {}

        if current.message and mod:get("chat_notification") then
            mod:echo("%s", mod:localize(current.message))
        end

        func(self, world, shared_state, ...)

        if current.fire then
            move_away_decoration_units(theme_units)
        end
    end)
end)

-- A standard mission applies no light groups, so every lamp keeps its component start state, and
-- the theme level's lamps do not exist there. Groups are first applied here, after the managers
-- exist (light_controller_system.lua:82-86). Deterministic: no RPC and nothing for hot join
-- (light_controller_extension.lua:77-86); flow, server RPCs and hot join still apply.
mod:hook(LightControllerSystem, "on_gameplay_post_init", function(func, self, level, ...)
    if not mission_env().lamps then
        return func(self, level, ...)
    end

    self._mission_settings_light_groups = {}
    func(self, level, ...)

    local extensions = self:unit_to_extension_map()

    for unit in pairs(theme_units) do
        local extension = extensions[unit]

        if extension then
            extension:set_enabled(false, true)
        end
    end
end)

-- Expedition locations and safe zones apply their themes' light groups again
-- (expedition_spawner.lua:741-766); without themes no group is set (light_controller_system.lua:88-100).
mod:hook(LightControllerSystem, "on_theme_changed", function(func, self, themes, ...)
    return func(self, not mission_env().lamps and themes or nil, ...)
end)

local function theme_shading_environment(func, self, themes)
    if mission_env().environment then
        return nil
    end

    return func(self, themes)
end

mod:hook(CameraHandler, "_get_theme_shading_environment", theme_shading_environment)
mod:hook(ShadingEnvironmentSystem, "_fetch_theme_shading_environments", theme_shading_environment)

mod:hook_require("scripts/components/particle_effect", function(ParticleEffect)
    -- The only flow event in init is "particle_effect_component_init", which starts the effect's
    -- sounds. Muting Unit.flow_event for this call avoids hooking every flow event in the game.
    mod:hook(ParticleEffect, "init", function(func, self, unit)
        if not (mission_env().fire and theme_units[unit]) then
            return func(self, unit)
        end

        local flow_event = Unit.flow_event

        Unit.flow_event = noop
        func(self, unit)
        Unit.flow_event = flow_event
    end)

    mod:hook(ParticleEffect, "_create_particle", function(func, self)
        if not (mission_env().fire and theme_units[self._unit]) then
            return func(self)
        end
    end)
end)

-- Priority 0 never wins in WeatherSystem.get_current_particles, so the volume is ignored.
mod:hook(WeatherExtension, "setup_from_component", function(func, self, world_particles, screen_particles, priority)
    if mission_env().fire and theme_units[self._unit] then
        return func(self, "", "", 0)
    end

    return func(self, world_particles, screen_particles, priority)
end)

-- The circumstance template sets the theme's audio state; WwiseGameSyncManager pushes the group's
-- state to Wwise every update, so this lasts the whole mission. Keyed on the template's own theme,
-- which is the one that state belongs to. Hunting Grounds keeps its state and sounds.
mod:hook_require("scripts/managers/wwise_game_sync/wwise_state_groups/wwise_state_group_circumstance", function(WwiseStateGroupCircumstance)
    mod:hook(WwiseStateGroupCircumstance, "on_gameplay_post_init", function(func, self, level)
        func(self, level)

        local current = mission_env()
        local template = current.environment and CircumstanceTemplates[Managers.state.circumstance:circumstance_name()]

        if template and template.theme_tag == current.tag then
            local hunting_grounds = template.wwise_event_init == HUNTING_GROUNDS_EVENT

            self:_set_wwise_state(hunting_grounds and "hunting_grounds_01" or WwiseGameSyncSettings.default_group_state)
        end
    end)
end)

mod.on_setting_changed = function()
    env, env_owner = NO_CHANGES, nil
end

mod.on_game_state_changed = function(status, state_name)
    if status == "exit" and state_name == "StateGameplay" then
        env, env_owner = NO_CHANGES, nil
        theme_units = {}
    end
end
