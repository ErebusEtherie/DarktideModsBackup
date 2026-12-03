local mod = get_mod("LoadoutAnalyzer")

mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_catalog")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_wave")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_io")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_loadout_dump")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_recorder")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_report")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_history")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_build_state")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_havoc")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_coherency")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_drills")
mod:io_dofile("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_scenarios")

mod:add_require_path("LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/views/loadout_analyzer_view")

mod.dlog("loaded")

mod.on_all_mods_loaded = function()
    mod.dlog("registering view %s", mod.VIEW_NAME)
    mod:register_view({
        view_name = mod.VIEW_NAME,
        view_settings = {
            init_view_function = function() return true end,
            class = "LoadoutAnalyzerView",
            display_name = mod:localize("mod_name"),
            -- The window draws only rects and text, so any UI package will do.
            package = "packages/ui/views/options_view/options_view",
            path = "LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/views/loadout_analyzer_view",
            state_bound = false,
            disable_game_world = false,
            game_world_blur = 0,
            load_always = true,
            load_in_hub = true,
            enter_sound_events = { "wwise/events/ui/play_ui_enter_short" },
            exit_sound_events = { "wwise/events/ui/play_ui_back_short" },
        },
        view_transitions = {},
        view_options = {},
    })
end

-- During a drill the key stops it, so the report comes up without aiming at a button.
-- Otherwise it toggles the window, but never over chat or another menu.
mod.toggle_window = function()
    local ui = Managers.ui
    if not ui or ui:chat_using_input() then return end
    mod.dlog("key pressed: drill active %s, window open %s, other menu %s",
        tostring(mod.drill_active()), tostring(ui:view_instance(mod.VIEW_NAME) ~= nil), tostring(ui:has_active_view()))
    if mod.drill_active() then
        mod.drill_stop()
        return
    end
    local view = ui:view_instance(mod.VIEW_NAME)
    if view then
        if not view:is_writing() then ui:close_view(mod.VIEW_NAME) end
    elseif not ui:has_active_view() then
        ui:open_view(mod.VIEW_NAME)
    end
end

mod:register_hud_element({
    class_name = "HudElementLoadoutAnalyzer",
    filename = "LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/HudElementLoadoutAnalyzer",
    use_hud_scale = true,
    visibility_groups = { "alive" },
})

-- Concrete action classes only: subclasses copy parent methods when the class is
-- created, so ActionWeaponBase hooks never fire. Wrappers look the handler up per
-- call so a hot-reload swaps it in place; rec_call pcalls it so a recorder bug can
-- never take down the game function it observes.
for _, class_name in ipairs(mod.REC_CRIT_CLASSES) do
    mod:hook_safe(class_name, "_check_for_critical_strike", function(...) if mod.rec_state.active then mod.rec_call("rec_on_crit_roll", ...) end end)
end
for _, class_name in ipairs(mod.REC_AMMO_CLASSES) do
    mod:hook_safe(class_name, "_spend_ammunition", function(...) if mod.rec_state.active then mod.rec_call("rec_on_ammo", ...) end end)
end
-- How the blessing report knows what a blessing did, from the game's own damage path. The player's stat
-- table is rebuilt in _update_stat_buffs_and_keywords once per fixed frame, so the state read straight
-- after is the state the damage is worked out with. DamageCalculation.calculate is run again with the
-- same arguments and a blessing's share taken out of the stat table, which gives the exact damage it
-- added. The class is the concrete one, because a subclass copies its parent's methods.
mod:hook_safe("PlayerUnitBuffExtension", "_update_stat_buffs_and_keywords", function(self, t)
    if mod.rec_state.active then mod.rec_call("rec_on_stat_update", self, t) end
end)
-- The crit roll is a pure function of chance, counter and seed, so a crit-chance blessing's effect is read
-- by rolling again with its share of the chance removed (rec_on_crit_flip, then rec_on_crit_roll).
local CriticalStrike = mod:original_require("scripts/utilities/attack/critical_strike")
mod:hook(CriticalStrike, "is_critical_strike", function(func, chance, prd_state, seed)
    local crit, new_state, new_seed = func(chance, prd_state, seed)
    if mod.rec_state.active then mod.rec_call("rec_on_crit_flip", func, chance, prd_state, seed, crit) end
    return crit, new_state, new_seed
end)
local DamageCalculation = mod:original_require("scripts/utilities/attack/damage_calculation")
mod:hook(DamageCalculation, "calculate", function(func, ...)
    if not mod.rec_state.active then return func(...) end
    -- The game's table.pack returns the count separately, and there is no table.unpack
    local args = { n = select("#", ...), ... }
    local function pack(...) return { n = select("#", ...), ... } end
    local results = pack(func(...))
    mod.rec_call("rec_on_calculate", func, args, results)
    return unpack(results, 1, results.n)
end)

-- Every class that runs proc buffs. A subclass copies its parent's methods when it's created, so each
-- needs its own hook, and the ones that call their parent's would count a proc twice, hence the depth.
local PROC_BUFF_CLASSES = {
    "ProcBuff", "ParentProcBuff", "WeaponTraitParentProcBuff", "WeaponTraitActivatedParentProcBuff",
    "WeaponTraitTargetNumberParentProcBuff", "WeaponTraitProcConditionalSwitchBuff", "ActiveTimeOffsetProcBuff",
    "ServerOnlyProcBuff", "ProcExtendableDurationBuff",
}
local proc_depth = 0
for _, class_name in ipairs(PROC_BUFF_CLASSES) do
    mod:hook(class_name, "update_proc_events", function(func, self, ...)
        if not mod.rec_state.active or proc_depth > 0 then return func(self, ...) end
        local _, before = pcall(mod.rec_proc_snapshot, self)
        proc_depth = 1
        local previous_buff = mod.rec_state.in_buff
        mod.rec_state.in_buff = self:template_name()
        local ok, activated, procced = pcall(func, self, ...)
        mod.rec_state.in_buff = previous_buff
        proc_depth = 0
        if not ok then error(activated, 0) end
        mod.rec_call("rec_on_proc", self, procced, before)
        return activated, procced
    end)
end
-- Buffs a blessing puts on an enemy (brittleness): the game adds them while the blessing's proc is running.
for _, method in ipairs({ "add_internally_controlled_buff", "add_externally_controlled_buff" }) do
    mod:hook_safe("MinionBuffExtension", method, function(self, template_name, _, ...)
        if not mod.rec_state.active then return end
        if mod.rec_state.in_buff then mod.rec_call("rec_on_target_buff", template_name) end
        -- Whoever adds warp fire, for splitting Soulblaze's damage by source.
        if template_name == "warp_fire" then mod.rec_call("rec_on_burn_added", self, ...) end
    end)
end

-- An enemy's stat table is rebuilt in its update; the debuff's share is read straight after (see rec_on_minion_stats).
mod:hook_safe("MinionBuffExtension", "_update_stat_buffs_and_keywords", function(self, t)
    if mod.rec_state.active and mod.rec_state.target_names then mod.rec_call("rec_on_minion_stats", self, t) end
end)

-- Heat and peril a blessing takes off. Only the calls made while one of its buffs is running count,
-- so the reload's venting and the talents' stay out. The amount is what the gauge really dropped by.
local function vent_hook(module, field, kind)
    mod:hook(module, "decrease_immediate", function(func, remove_percentage, component, ...)
        if not mod.rec_state.active or not mod.rec_state.in_buff then return func(remove_percentage, component, ...) end
        local before = component[field]
        local results = { func(remove_percentage, component, ...) }
        if type(before) == "number" and type(component[field]) == "number" then
            mod.rec_call("rec_on_vent", before - component[field], kind)
        end
        return unpack(results)
    end)
end
vent_hook(mod:original_require("scripts/utilities/overheat"), "overheat_current_percentage", "heat")
vent_hook(mod:original_require("scripts/utilities/warp_charge"), "current_percentage", "peril")
mod:hook_safe("AttackReportManager", "add_attack_result", function(...) if mod.rec_state.active then mod.rec_call("rec_on_hit", ...) end end)

-- Dodges and blocks. ActionBlock's subclasses call this start through super, so one hook covers them.
mod:hook_safe("PlayerCharacterStateDodging", "on_enter", function(...) if mod.rec_state.active then mod.rec_call("rec_on_dodge_start", ...) end end)
local DODGE_PROCS = { on_successful_dodge = true, on_ranged_dodge = true, on_sprint_dodge = true }
mod:hook_safe("PlayerUnitBuffExtension", "add_proc_event", function(self, event, params)
    if DODGE_PROCS[event] and mod.rec_state.active then mod.rec_call("rec_on_dodge_proc", self, event, params) end
end)
-- What a client gets instead of those events, and the deaths its kill reports can leave out.
mod:hook_safe("PlayerUnitFxExtension", "rpc_play_exclusive_player_sound", function(...) if mod.rec_state.active then mod.rec_call("rec_on_dodge_sound", ...) end end)
mod:hook_safe("MinionDeathManager", "set_dead", function(...) if mod.rec_state.active then mod.rec_call("rec_on_minion_set_dead", ...) end end)
mod:hook_safe("ActionBlock", "start", function(...) if mod.rec_state.active then mod.rec_call("rec_on_block_start", ...) end end)
mod:hook_safe("ActionBlock", "finish", function(...) if mod.rec_state.active then mod.rec_call("rec_on_block_end", ...) end end)
mod:hook_safe(mod:original_require("scripts/utilities/attack/block"), "player_blocked_attack", function(...)
    if mod.rec_state.active then mod.rec_call("rec_on_attack_blocked", ...) end
end)

-- Hostile drills: see the header of LoadoutAnalyzer_drills.lua.
mod:hook("GameModeManager", "should_disable_minion_perception", function(func, self, ...)
    if mod.drill_spawning_hostile then return false end
    return func(self, ...)
end)

mod:hook_require("scripts/extension_systems/training_grounds/shooting_range_steps", function(steps)
    local loop = steps.sr_unperceivable_loop
    -- The game keeps this table across a mod reload, so rewrap from the original: the old
    -- wrapper would keep reading the flag from the previous load of this file.
    local original = loop.la_original or loop.condition_func
    loop.la_original = original
    mod.dlog("wrapped sr_unperceivable_loop")
    loop.condition_func = function(system, player, ...)
        if not mod.drill_hostile_active then return original(system, player, ...) end
        local unit = player.player_unit
        if ALIVE[unit] and system:has_scenario_buff(unit, "tg_player_unperceivable") then
            system:remove_scenario_buff(unit, "tg_player_unperceivable")
            mod.dlog("removed tg_player_unperceivable")
        end
        return false
    end

    -- Keeps the arena's stock enemies out of a drill. Rewrapped for the same reason as above.
    local enemies_loop = steps.enemies_loop
    local original_enemies = enemies_loop.la_original or enemies_loop.condition_func
    enemies_loop.la_original = original_enemies
    enemies_loop.condition_func = function(system, player, scenario_data, step_data, t, ...)
        local ok, held = mod.guard("drill_hold_stock_enemies", mod.drill_hold_stock_enemies, system, step_data, t)
        if ok and held then return false end
        return original_enemies(system, player, scenario_data, step_data, t, ...)
    end
end)

-- Havoc drills: see the header of LoadoutAnalyzer_havoc.lua. The Psykhanium's game mode class,
-- because subclasses copy GameModeBase's methods. Not added to the extension table, which the
-- game mode updates and destroys.
mod:hook("GameModeTrainingGrounds", "extension", function(func, self, name)
    if name == "havoc" then
        local havoc = mod.havoc_extension()
        if havoc then return havoc end
    end
    return func(self, name)
end)

mod:hook("BtUseStimAction", "run", function(func, self, unit, breed, blackboard, scratchpad, action_data, ...)
    return func(self, unit, breed, blackboard, scratchpad, mod.havoc_stim_action(unit, breed, action_data), ...)
end)

-- Fighting minions in this mode can get a nil threshold for their combat range, which
-- the game compares against a number. 9999 means "can't be suppressed", as creature_spawner does.
mod:hook("MinionSuppressionExtension", "_get_threshold_and_max_value", function(func, self)
    local threshold, max_value = func(self)
    return threshold or 9999, max_value or 9999
end)

-- Attacks on the player, for the toughness numbers in hostile reports. The attacked unit is the
-- 20th argument of calculate_attack_result, so 19th in the varargs.
local ATTACKED_UNIT_VARARG, CURRENT_TOUGHNESS_DAMAGE_VARARG = 19, 14
local CURRENT_HEALTH_DAMAGE_VARARG, CURRENT_PERMANENT_DAMAGE_VARARG, MAX_HEALTH_VARARG = 8, 9, 10
local DamageTakenCalculation = mod:original_require("scripts/utilities/attack/damage_taken_calculation")
mod:hook(DamageTakenCalculation, "calculate_attack_result", function(func, damage, ...)
    local result, health_damage, permanent_damage, toughness_damage, absorbed = func(damage, ...)
    if mod.rec_state.active then
        local player = Managers.player:local_player(1)
        local attacked_unit = select(ATTACKED_UNIT_VARARG, ...)
        if player and attacked_unit == player.player_unit then
            local toughness = ScriptUnit.has_extension(attacked_unit, "toughness_system")
            mod.rec_call("rec_on_attack_taken", damage, select(CURRENT_TOUGHNESS_DAMAGE_VARARG, ...) or 0, toughness_damage or 0,
                toughness and toughness:max_toughness() or 0, {
                    health = math.min(health_damage or 0, math.max(0, (select(MAX_HEALTH_VARARG, ...) or 0) - (select(CURRENT_HEALTH_DAMAGE_VARARG, ...) or 0))),
                    corruption = math.min(permanent_damage or 0, math.max(0, (select(MAX_HEALTH_VARARG, ...) or 0) - (select(CURRENT_PERMANENT_DAMAGE_VARARG, ...) or 0))),
                })
        end
    end
    return result, health_damage, permanent_damage, toughness_damage, absorbed
end)

-- Damage kills outright instead of knocking down once corruption leaves one wound, which a
-- single Havoc hit can do. A hostile drill ends on going down, so it takes the knockdown, and
-- dying would strand the player: the Psykhanium doesn't respawn anyone. The report still says died.
local PlayerDeath = mod:original_require("scripts/utilities/player_death")
mod:hook(PlayerDeath, "die", function(func, unit, despawn_time, attacking_unit, reason)
    local player = Managers.player:local_player(1)
    if reason == "damage" and mod.drill_hostile_active and player and unit == player.player_unit then
        mod.dlog("drill: lethal hit became a knockdown")
        mod.drill_killed = true
        return PlayerDeath.knock_down(unit)
    end
    return func(unit, despawn_time, attacking_unit, reason)
end)

-- Coherency partners: see the header of LoadoutAnalyzer_coherency.lua.
mod:hook("UnitCoherencyExtension", "_calculate_should_be_active_buffs", function(func, self, t)
    local active = func(self, t)
    mod.coherency_add_buffs(self, active)
    return active
end)

mod:hook("UnitCoherencyExtension", "num_units_in_coherency", function(func, self)
    return func(self) + mod.coherency_extra_units(self)
end)

-- Keep loadouts.json current: the inventory view is where presets/gear change.
mod:hook_safe("InventoryBackgroundView", "on_exit", function()
    mod.dump_loadouts(true)
end)

mod.update = function()
    mod.drill_update()
    if mod.rec_state.active then mod.rec_call("rec_update") end
end

mod.on_game_state_changed = function(status, state_name)
    mod.dlog("game state %s %s", tostring(status), tostring(state_name))
    if status == "exit" and state_name == "StateGameplay" then
        mod.drill_abort()
        -- One file per mission, with its summary even if the player never pressed stop.
        if mod.rec_state.active then
            local ok, run = mod.guard("rec_stop", mod.rec_stop, "left_mission")
            if ok and run then mod.guard("report_publish", mod.report_publish, run) end
        end
    end
end

mod.on_unload = function(exit_game)
    if exit_game then
        mod.rec_stop("exit", true)
        mod.debug_close()
    end
end
