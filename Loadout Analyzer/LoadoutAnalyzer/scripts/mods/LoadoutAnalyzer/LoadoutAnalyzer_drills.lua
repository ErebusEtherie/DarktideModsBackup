local mod = get_mod("LoadoutAnalyzer")

-- ---------------------------------------------------------------------------
-- Timed Psykhanium drills. The Psykhanium is hosted locally (host_singleplay in
-- game_mode_settings_shooting_range.lua), so the client has server authority over
-- spawning, buffs and ammo there. Drills refuse to start anywhere else.
--
-- idle -> countdown (enemies fade in) -> running -> idle + report
-- Running ends when every drill enemy is dead, the time limit passes, or the
-- player stops it. The mod window starts drills and shows the report.
--
-- Hostile drills make enemies fight back. The Psykhanium keeps the player safe three
-- ways, and each is lifted only for the drill's own enemies and duration, so the
-- arena's stock enemies stay passive:
--   enemy perception       off at spawn; hook in LoadoutAnalyzer.lua, flag around our spawns
--   player unperceivable   re-added by a scenario loop; wrapped in LoadoutAnalyzer.lua
--   player invulnerable    set once at scenario start; toggled here
-- Going down ends the drill with a forced revive, because dying here can crash the game.
--
-- The arena's stock enemies fade out when a drill starts and respawn when it ends.
-- The Psykhanium also muffles combat sound through its music zone, which is lifted during a drill.
-- ---------------------------------------------------------------------------

local COUNTDOWN = 4
local CORPSE_CLEAR_DELAY = 3
local SPAWN_RAMP_DURATION = 2
local SPAWN_DISTANCE = 10
local SPAWN_SPACING = 2
local SPAWN_COLUMNS = 6
local SPAWN_TRIES = 2
local NAV_SEARCH_HEIGHT = 3
local ENEMY_SIDE_ID = 2
local STATUS_LOG_INTERVAL = 5

local drill = { phase = "idle" }
-- Read by HudElementLoadoutAnalyzer.
mod.drill_hud = { timer_text = nil }
local report_requested = false
local arena_held = false
local corpses, corpses_clear_t
local fading = {}
local heal_when_up = false

local VIEW_NAME = "loadout_analyzer_view"
mod.VIEW_NAME = VIEW_NAME

-- Everything the mod window edits, with defaults for a first run.
function mod.drill_settings()
    local scenario = mod.catalog_entry("scenarios", mod:get("drill_scenario")) or mod.catalog.scenarios[1]
    if scenario.opens_wave_menu then scenario = mod.wave_scenario(scenario) end
    local refill = mod:get("drill_refill")
    local difficulty = mod.catalog_entry("difficulties", mod:get("drill_difficulty")) or mod.catalog_entry("difficulties", "damnation")
    return {
        scenario = scenario,
        boost = mod.catalog_entry("boosts", mod:get("drill_boost")) or mod.catalog.boosts[1],
        difficulty = difficulty.opens_havoc_menu and mod.havoc_difficulty() or difficulty,
        time_limit = mod:get("drill_time_limit") or mod.catalog.default_time_limit,
        refill = refill == nil or refill,
        label = mod:get("drill_label") or "",
        hostile = mod:get("drill_hostile") == true,
    }
end

-- True once after a drill ends, so the window opens on the report.
function mod.drill_report_requested()
    local requested = report_requested
    report_requested = false
    return requested
end

local function clock()
    return Managers.time:time("main")
end

local function in_psykhanium()
    local game_mode = Managers.state and Managers.state.game_mode
    return game_mode and game_mode:game_mode_name() == "shooting_range"
end

local function scenario_system()
    return Managers.state.extension:system("scripted_scenario_system")
end

-- Removes a live enemy with the game's dissolve visual, but none of its ending:
-- ScriptedScenarioSystem.dissolve_unit finishes with a real instakill, so a damage number, a
-- death scream and an execute sound. Despawning skips the death.
--
-- The despawn has to wait for update_fades, which runs inside the game's frame. A mod update runs
-- before it, when POSITION_LOOKUP's vectors are stale, and a buff's stop function that reads one
-- (Rotten Armour) then errors halfway through removing the unit, which crashes the engine.
local function remove_quietly(system, unit, t)
    if not ALIVE[unit] then return end
    if not ScriptUnit.has_extension(unit, "wounds_system") then
        -- Nothing to fade, and the game's own path for these already despawns.
        system:dissolve_unit(unit, t)
    elseif system._spawning_minions and system._spawning_minions[unit] then
        -- Its spawn-in effect drives the same wound, so a fade would fight it.
        fading[unit] = false
    else
        local MinionDissolveUtility = mod:original_require("scripts/extension_systems/scripted_scenario/minion_dissolve_utility")
        fading[unit] = MinionDissolveUtility.start_dissolve(unit, t, false)
    end
end

local function update_fades(t)
    if not next(fading) then return end
    local MinionDissolveUtility = mod:original_require("scripts/extension_systems/scripted_scenario/minion_dissolve_utility")
    for unit, dissolve_data in pairs(fading) do
        if not HEALTH_ALIVE[unit] then
            -- Killed mid-fade: it's a corpse now, and despawning one is the corpse cleanup's job.
            fading[unit] = nil
            if ALIVE[unit] then
                corpses = corpses or {}
                corpses[unit] = true
                corpses_clear_t = clock() + CORPSE_CLEAR_DELAY
            end
        elseif not dissolve_data or MinionDissolveUtility.update_dissolve(unit, dissolve_data, t) then
            fading[unit] = nil
            Managers.state.minion_spawn:despawn_minion(unit)
        end
    end
end

-- Runs in place of the stock enemies loop, which respawns anything dead, so returns true
-- while that loop has to wait. Clearing a slot is how the loop's first spawn looks to it, so
-- it brings the enemy back with its usual delay. Locked slots hold an indicator, not an enemy.
function mod.drill_hold_stock_enemies(system, step_data, t)
    update_fades(t)
    if arena_held then
        if not step_data.la_held then
            step_data.la_held = true
            Wwise.set_state("music_zone", "on")
            for _, spawn_data in pairs(step_data.spawn_datas) do
                if spawn_data.was_unlocked and HEALTH_ALIVE[spawn_data.unit] then
                    remove_quietly(system, spawn_data.unit, t)
                end
            end
            mod.dlog("stock enemies removed")
        end
        return true
    end
    if step_data.la_held then
        step_data.la_held = false
        Wwise.set_state("music_zone", "shooting_range")
        for _, spawn_data in pairs(step_data.spawn_datas) do
            if spawn_data.was_unlocked then
                if spawn_data.unit then system:dissolve_unit(spawn_data.unit, t) end
                spawn_data.unit, spawn_data.dissolve_t = nil, nil
            end
        end
        mod.dlog("stock enemies released")
    end
    return false
end

-- Positions in rows in front of the player, snapped to the nav mesh.
local function spawn_points(player_unit, count, system)
    local NavQueries = mod:original_require("scripts/utilities/nav_queries")
    local player_pos = POSITION_LOOKUP[player_unit]
    local look = Quaternion.forward(Unit.world_rotation(player_unit, 1))
    local forward = Vector3.normalize(Vector3(look.x, look.y, 0))
    local right = Vector3(forward.y, -forward.x, 0)
    local facing_player = Quaternion.look(-forward, Vector3.up())
    local nav_world, traverse_logic = system:nav_world(), system:traverse_logic()

    -- Big waves go wider rather than far back, and blocked spots are made up for further on.
    local columns = math.max(SPAWN_COLUMNS, math.ceil(math.sqrt(count)))
    local points = {}
    for i = 0, count * SPAWN_TRIES - 1 do
        if #points == count then break end
        local row = math.floor(i / columns)
        local column = i % columns
        local lateral = (column - (columns - 1) / 2) * SPAWN_SPACING
        local wanted = player_pos + forward * (SPAWN_DISTANCE + row * SPAWN_SPACING) + right * lateral
        local on_mesh = NavQueries.position_on_mesh(nav_world, wanted, NAV_SEARCH_HEIGHT, NAV_SEARCH_HEIGHT, traverse_logic)
        if on_mesh then points[#points + 1] = Vector3Box(on_mesh) end
    end
    return points, facing_player
end

-- A combat ability's stance (Rampage and the like) outlives the run it was used in, so a new drill
-- would start with it half spent. The buffs are finished the game's own way and drop on its next update.
local ABILITY_EXTRA_BUFFS = {
    broker_punk_rage_stance = true, broker_punk_rage_ramping_melee_power = true, broker_punk_rage_exhaustion = true,
}

local function end_ability_stance(player_unit)
    local ability = ScriptUnit.extension(player_unit, "ability_system")
    local buff_extension = ScriptUnit.extension(player_unit, "buff_system")
    local names = {}
    for name in pairs(ABILITY_EXTRA_BUFFS) do names[name] = true end
    local pause = ability:ability_pause_cooldown_settings("combat_ability")
    if pause and pause.duration_tracking_buff then names[pause.duration_tracking_buff] = true end
    for _, instance in pairs(buff_extension._buffs_by_index) do
        if names[instance:template_name()] then instance:force_finish() end
    end
end

local function refill(player_unit)
    local stance_ok, stance_err = pcall(end_ability_stance, player_unit)
    if not stance_ok then mod.dlog("ending ability stance failed: %s", tostring(stance_err)) end
    local Ammo = mod:original_require("scripts/utilities/ammo")
    local unit_data = ScriptUnit.extension(player_unit, "unit_data_system")
    for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
        local component = unit_data:write_component(slot)
        if component.max_ammunition_reserve > 0 then
            Ammo.add_to_clip(component, Ammo.missing_ammo_in_clips(component))
            component.current_ammunition_reserve = component.max_ammunition_reserve
        end
    end
    local ability = ScriptUnit.extension(player_unit, "ability_system")
    -- pocketable_ability is the Hive Scum's syringe. Only classes that have one get it.
    for _, ability_type in ipairs({ "combat_ability", "grenade_ability", "pocketable_ability" }) do
        if ability_type ~= "pocketable_ability" or ability:has_ability_type(ability_type) then
            local ok, err = pcall(function()
                ability:set_ability_charges(ability_type, ability:max_ability_charges(ability_type))
            end)
            if not ok then mod:echo("%s", mod:localize("echo_refill_failed", ability_type, tostring(err))) end
        end
    end
end

local function restore_player(player_unit)
    local health = ScriptUnit.extension(player_unit, "health_system")
    -- Both heal types: one clears corruption, the other normal damage.
    health:add_heal(health:max_health(), "blessing")
    health:add_heal(health:max_health(), "healing_station")
    local toughness = ScriptUnit.has_extension(player_unit, "toughness_system")
    if toughness then toughness:recover_percentage_toughness(100, true, "melee_kill") end
end

local function player_is_down(player_unit)
    local PlayerUnitStatus = mod:original_require("scripts/utilities/attack/player_unit_status")
    local unit_data = ScriptUnit.extension(player_unit, "unit_data_system")
    return PlayerUnitStatus.is_knocked_down(unit_data:read_component("character_state"))
        or PlayerUnitStatus.is_netted(unit_data:read_component("disabled_character_state"))
end

-- Dying leaves the unit in the dead state for a few seconds, then despawns it for good,
-- because the Psykhanium never respawns anyone.
local function player_is_gone(player_unit)
    if not player_unit or not ALIVE[player_unit] then return true end
    local PlayerUnitStatus = mod:original_require("scripts/utilities/attack/player_unit_status")
    local unit_data = ScriptUnit.extension(player_unit, "unit_data_system")
    return PlayerUnitStatus.is_dead(unit_data:read_component("character_state"))
end

local function end_hostility()
    if not mod.drill_hostile_active then return end
    mod.drill_hostile_active = false
    local player_unit = Managers.player:local_player(1).player_unit
    if player_is_gone(player_unit) then return end
    ScriptUnit.extension(player_unit, "health_system"):set_invulnerable(true)
    if player_is_down(player_unit) then
        ScriptUnit.extension(player_unit, "unit_data_system"):write_component("assisted_state_input").force_assist = true
        -- The game ignores corruption changes while knocked down, so this heal can't clear it.
        heal_when_up = true
    end
    restore_player(player_unit)
end

local function update_heal_when_up()
    if not heal_when_up then return end
    local player_unit = Managers.player:local_player(1).player_unit
    if not player_unit or not ALIVE[player_unit] then
        heal_when_up = false
    elseif not player_is_down(player_unit) then
        heal_when_up = false
        restore_player(player_unit)
        mod.dlog("healed after the revive")
    end
end

-- Build State can start a drill with health or toughness missing.
local function restore_changed_player()
    if not drill.player_changed then return end
    drill.player_changed = false
    local player_unit = Managers.player:local_player(1).player_unit
    if player_unit and ALIVE[player_unit] then
        restore_player(player_unit)
        local profile = Managers.player:local_player(1):profile()
        if profile and profile.archetype and profile.archetype.name == "psyker" then mod.build_state_clear_peril(player_unit) end
    end
end

local function restore_difficulty()
    if drill.previous_challenge then
        Managers.state.difficulty:set_challenge(drill.previous_challenge)
        Managers.state.difficulty:set_resistance(drill.previous_resistance)
        drill.previous_challenge, drill.previous_resistance = nil, nil
    end
end

-- ------------------------------------------------------------------------ flow

local function finish(reason)
    mod.dlog("drill finishing: %s", tostring(reason))
    mod.drill_killed = false
    -- Saved with the run. It says how many enemies Havoc's modifiers reached by the end.
    local run = mod.rec_stop(reason, true, { havoc = mod.havoc_summary() })
    mod.havoc_remove_penalties()
    mod.coherency_end()
    end_hostility()
    restore_changed_player()
    local system = scenario_system()
    local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
    local t = FixedFrame.get_latest_fixed_time()
    -- Corpses wait: the stock loop also gives a dead enemy time to finish dying first.
    corpses, corpses_clear_t = corpses or {}, clock() + CORPSE_CLEAR_DELAY
    for unit in pairs(drill.units or {}) do
        if HEALTH_ALIVE[unit] then
            remove_quietly(system, unit, t)
        elseif ALIVE[unit] then
            corpses[unit] = true
        end
    end
    arena_held = false
    restore_difficulty()
    mod.havoc_end()
    drill.phase, drill.units = "idle", nil
    mod.drill_hud.timer_text = nil
    if run then
        mod.report_publish(run)
        -- Not over another open menu: Last Report still has it.
        if not Managers.ui:has_active_view() then
            report_requested = true
            Managers.ui:open_view(VIEW_NAME)
        end
    end
end

-- Returns an error message for the window to show, or nil once the drill is started.
function mod.drill_start()
    if drill.phase ~= "idle" then
        return mod:localize("drill_already_running")
    end
    if not in_psykhanium() then
        return mod:localize("drill_only_psykhanium")
    end
    local player = Managers.player:local_player(1)
    local player_unit = player and player.player_unit
    if not player_unit or not ALIVE[player_unit] then
        return mod:localize("drill_no_player")
    end
    if mod.rec_state.active then
        return mod:localize("drill_stop_recording_first")
    end

    local settings = mod.drill_settings()
    local scenario, boost, difficulty = settings.scenario, settings.boost, settings.difficulty
    mod.dlog("drill_start: %s, boost %s, difficulty %s, limit %ds, refill %s, hostile %s",
        scenario.signature or scenario.id, boost.id, tostring(difficulty.id), settings.time_limit, tostring(settings.refill), tostring(settings.hostile))

    if #scenario.spawns == 0 then
        return mod:localize("drill_wave_empty")
    end

    mod.havoc_begin(difficulty)
    local queue = {}
    for _, spawn in ipairs(scenario.spawns) do
        for _ = 1, spawn.count do queue[#queue + 1] = mod.havoc_replace_breed(spawn.breed) end
    end

    local system = scenario_system()
    local points, rotation = spawn_points(player_unit, #queue, system)
    mod.dlog("spawn points: %d of %d", #points, #queue)
    if #points < #queue then
        mod.havoc_end()
        return mod:localize("drill_no_floor", #points, #queue)
    end

    -- Enemy health is read at spawn, so the difficulty must change first.
    drill.previous_challenge = Managers.state.difficulty:get_challenge()
    drill.previous_resistance = Managers.state.difficulty:get_resistance()
    Managers.state.difficulty:set_challenge(difficulty.challenge)
    Managers.state.difficulty:set_resistance(difficulty.resistance)
    mod.dlog("challenge %s -> %s, resistance %s -> %s", tostring(drill.previous_challenge), tostring(difficulty.challenge),
        tostring(drill.previous_resistance), tostring(difficulty.resistance))
    -- Before the refill, because an aura can raise the ammo reserve.
    mod.coherency_begin(player_unit)
    if settings.refill then refill(player_unit) end
    if settings.hostile then restore_player(player_unit) end

    local PerceptionSettings = mod:original_require("scripts/settings/perception/perception_settings")
    local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
    local t = FixedFrame.get_latest_fixed_time()
    local units = {}
    mod.drill_spawning_hostile = settings.hostile
    for i, breed_name in ipairs(queue) do
        local unit = system:spawn_breed_ramping(breed_name, points[i]:unbox(), rotation, t, SPAWN_RAMP_DURATION, ENEMY_SIDE_ID, nil, PerceptionSettings.aggro_states.aggroed)
        units[unit] = true
        -- The twins' void shield starts depleted (their toughness template) and the game's own spawns fill it
        -- through `optional_init_toughness`, which spawn_breed_ramping doesn't pass. Filling it is harmless for the rest.
        local toughness = ScriptUnit.has_extension(unit, "toughness_system")
        if toughness and toughness.set_toughness_damage then toughness:set_toughness_damage(0, true) end
        mod.dlog("spawned %s: %s", breed_name, tostring(unit))
        Managers.event:trigger("add_world_marker_unit", "damage_indicator", unit)
    end
    mod.drill_spawning_hostile = false
    arena_held = true

    drill.scenario, drill.boost, drill.difficulty = scenario, boost, difficulty
    drill.units, drill.target_count = units, #queue
    drill.time_limit, drill.label, drill.hostile = settings.time_limit, settings.label, settings.hostile
    drill.coherency_names = {}
    for _, aura in ipairs(mod.coherency_chosen()) do drill.coherency_names[#drill.coherency_names + 1] = aura.name end
    drill.go_t = clock() + COUNTDOWN
    drill.phase = "countdown"
end

-- What a Custom Wave held, by display name. A preset's name already says.
local function spawns_text(scenario)
    if not scenario.signature then return nil end
    local parts = {}
    for _, spawn in ipairs(scenario.spawns) do
        parts[#parts + 1] = string.format("%d x %s", spawn.count, mod.breed_display_name(spawn.breed, spawn.name))
    end
    return table.concat(parts, ", ")
end

local function go()
    -- Before the recorder, so its metadata says what landed.
    mod.havoc_apply(drill.units, drill.hostile)
    mod.dlog("havoc: %s", mod.havoc_summary())
    local started = mod.rec_start({
        targets = drill.units,
        meta = {
            drill = drill.scenario.id,
            wave = drill.scenario.signature,
            -- Display names, in the player's language, for the report and la_stats.py.
            drill_name = drill.scenario.name,
            boost = drill.boost.id,
            boost_name = drill.boost.name,
            difficulty = drill.difficulty.id,
            difficulty_name = drill.difficulty.name,
            target_count = drill.target_count,
            spawns = spawns_text(drill.scenario),
            drill_challenge = Managers.state.difficulty:get_challenge(),
            time_limit = drill.time_limit,
            label = drill.label,
            hostile = drill.hostile,
            havoc = mod.havoc_summary(),
            coherency = table.concat(drill.coherency_names, ", "),
        },
    })
    if not started then
        finish("stopped")
        return
    end
    -- Enemies can't notice the player until now, however long the countdown takes.
    if drill.hostile then
        mod.drill_hostile_active = true
        ScriptUnit.extension(Managers.player:local_player(1).player_unit, "health_system"):set_invulnerable(false)
    end
    local FixedFrameUtility = mod:original_require("scripts/utilities/fixed_frame")
    local state_text
    state_text, drill.player_changed = mod.build_state_apply(FixedFrameUtility.get_latest_fixed_time())
    mod.dlog("build state: %s", state_text)
    mod.rec_note_build_state(state_text)
    -- After the recorder so the stimm shows up in the log.
    if drill.boost.buff then
        local player_unit = Managers.player:local_player(1).player_unit
        local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
        ScriptUnit.extension(player_unit, "buff_system"):add_internally_controlled_buff(drill.boost.buff, FixedFrame.get_latest_fixed_time())
    end
    drill.end_t = clock() + drill.time_limit
    drill.next_status_t = clock() + STATUS_LOG_INTERVAL
    mod.dlog("drill running: boost %s, hostile active %s", tostring(drill.boost.buff), tostring(mod.drill_hostile_active))
    drill.phase = "running"
end

local function clear_corpses()
    if not corpses or clock() < corpses_clear_t then return end
    local system = scenario_system()
    local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")
    local t = FixedFrame.get_latest_fixed_time()
    for unit in pairs(corpses) do
        if ALIVE[unit] then system:dissolve_unit(unit, t) end
    end
    corpses, corpses_clear_t = nil, nil
end

function mod.drill_update()
    update_heal_when_up()
    clear_corpses()
    local phase = drill.phase
    if phase == "idle" then return end
    local remaining_go = drill.go_t - clock()
    if phase == "countdown" then
        if remaining_go > 0 then
            mod.drill_hud.timer_text = mod:localize("hud_starting", drill.scenario.name, math.ceil(remaining_go))
        else
            go()
        end
        return
    end

    mod.havoc_update()
    local alive = 0
    for unit in pairs(drill.units) do
        if ALIVE[unit] and HEALTH_ALIVE[unit] then alive = alive + 1
        else mod.rec_unreported_kill(unit) end
    end
    local remaining = drill.end_t - clock()
    if clock() >= drill.next_status_t then
        drill.next_status_t = clock() + STATUS_LOG_INTERVAL
        mod.dlog("running: %.0fs left, %d of %d alive, %d shots, %d hits, %.0f damage",
            remaining, alive, drill.target_count, mod.rec_state.s.shots, mod.rec_state.s.hits, mod.rec_state.s.damage)
    end
    local player_unit = Managers.player:local_player(1).player_unit
    -- Waits for the knockdown even after a killing hit: finishing sooner would miss the revive.
    if player_is_gone(player_unit) then
        finish("died")
    elseif drill.hostile and player_is_down(player_unit) then
        finish(mod.drill_killed and "died" or "downed")
    elseif alive == 0 then
        finish("all_dead")
    elseif remaining <= 0 then
        finish("time_limit")
    else
        mod.drill_hud.timer_text = mod:localize("hud_running", remaining, alive, drill.target_count)
    end
end

function mod.drill_active()
    return drill.phase ~= "idle"
end

function mod.drill_stop()
    finish("stopped")
end

-- The game state is going away, so its units and managers can't be touched.
function mod.drill_abort()
    corpses, corpses_clear_t = nil, nil
    fading = {}
    heal_when_up = false
    arena_held = false
    mod.coherency_abort()
    if drill.phase == "idle" then return end
    mod.rec_stop("left_psykhanium", true)
    mod.drill_killed = false
    mod.drill_hostile_active = false
    drill.previous_challenge = nil
    mod.havoc_end()
    drill.phase, drill.units = "idle", nil
    mod.drill_hud.timer_text = nil
    if Managers.ui:view_instance(VIEW_NAME) then Managers.ui:close_view(VIEW_NAME) end
end

-- ------------------------------------------------------------------- error guards

-- A failed drill must not leave the player vulnerable or the difficulty changed.
local function recover()
    mod.dlog("recovering from a drill error, phase %s", tostring(drill.phase))
    mod.drill_killed = false
    if not pcall(mod.rec_stop, "error", true) then mod.rec_force_stop() end
    mod.drill_spawning_hostile = false
    arena_held = false
    corpses, corpses_clear_t = nil, nil
    fading = {}
    pcall(mod.havoc_remove_penalties)
    pcall(mod.coherency_end)
    pcall(end_hostility)
    pcall(restore_changed_player)
    mod.drill_hostile_active = false
    pcall(restore_difficulty)
    mod.havoc_end()
    drill.phase, drill.units = "idle", nil
    mod.drill_hud.timer_text = nil
end

local raw_start, raw_update, raw_stop = mod.drill_start, mod.drill_update, mod.drill_stop

function mod.drill_start()
    local ok, result = mod.guard("drill_start", raw_start)
    if ok then return result end
    recover()
    return mod:localize("drill_failed")
end

function mod.drill_update()
    if not mod.guard("drill_update", raw_update) then recover() end
end

function mod.drill_stop()
    if not mod.guard("drill_stop", raw_stop) then recover() end
end

