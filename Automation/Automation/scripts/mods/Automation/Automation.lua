-- Automation 1.1.0 | Sicarius | TioKill
-- Native-action sequencer; see SOURCE_PROVENANCE.md for origin and audit scope.
local mod = get_mod("Automation")
local ROOT = "Automation/scripts/mods/Automation/modules/"
local function load(name) return mod:io_dofile(ROOT .. name) end
mod.version = "1.1.0"
mod.settings = {master_enabled = true}
mod.physical_inputs = {}
local initialized, runtime_enabled = false, true

function mod:ready()
    return initialized and runtime_enabled and self.settings.master_enabled
end
function mod:is_operational() return self:ready() end

mod.diagnostics = load("Diagnostics"):new(mod)
local hook_bus = load("HookBus"):new(mod)
load("Language").install(mod)
local controls
local shot_gate = load("CrosshairGate"):new(mod)
local ranged = load("RangedRuntime"):new(mod,shot_gate)
local slide_cycle = load("SprintSlide"):new(mod)
local menu_runtime = load("MenuRuntime"):new(mod)
local input_cache, cache_service, cache_t, cache_fixed_t = {}, nil, nil, nil

local WeaponContext=load("WeaponContext")
local SettingsStore=load("SettingsStore")
local CycleMachine=load("CycleMachine")
local cycle
mod.action_timing = load("ActionTiming")
local psyker = load("PsykerRuntime")
local ability_auto = load("AbilityAutomation"):new(mod,psyker.warp)
mod.ability_auto = ability_auto
mod.purgatio_compat=load("PurgatioCompat"):new(mod,psyker.warp)
local throws = load("ThrowController"):new(mod)

local function ui_active()
    return not Managers or not Managers.ui or Managers.ui:using_input()
end
local function gameplay_time()
    local clock = Managers and Managers.time
    if not clock or not clock:has_timer("gameplay") then return nil end
    return clock:time("gameplay")
end
local function local_unit()
    local manager = Managers and Managers.player
    local player = manager and manager:local_player_safe(1)
    return player and player.player_unit
end
local function is_local(self)
    return self and (self._player_unit or self._unit) and (self._player_unit or self._unit) == local_unit()
end

function mod.kill_sequence()
    if cycle then cycle:clear() end
end

local function clear()
    mod.kill_sequence()
    shot_gate:clear()
    ranged:clear(); slide_cycle:clear()
    ability_auto:clear()
    psyker.clear()
    throws:clear()
    if controls then controls:clear() end
    for name in pairs(input_cache) do input_cache[name] = nil end
    cache_service, cache_t, cache_fixed_t = nil, nil, nil
    for name in pairs(mod.physical_inputs) do mod.physical_inputs[name] = nil end
end
local function refresh()
    mod.settings.master_enabled = mod:get("master_enabled") ~= false
    mod.settings.always_charge = false
    mod.settings.always_charge_threshold = 100
    mod.settings.halt_on_interrupt = false
    mod.settings.halt_on_interrupt_types = "interruption_action_both"
    mod.settings.interrupt = "reset"
    mod.settings.overload_protection = true
    psyker.refresh()
    ability_auto:refresh()
    if controls then controls:refresh() end
end
local function build()
    if initialized then return end
    mod.weapon_manager=WeaponContext:new()
    mod.bind_manager=SettingsStore:new(mod)
    cycle=CycleMachine:new(mod.weapon_manager,mod.bind_manager,mod.diagnostics)
    mod.cycle_machine=cycle
    initialized=true
end

-- Evaluate native callbacks directly so another mod's retry cannot masquerade as a physical press.
local function physical(service, name)
    local rule = service._actions and service._actions[name]
    if not rule and name == "automation_dodge_held" and service._rework_action_rule then
        local ok, built = pcall(service._rework_action_rule, service, {key_alias="dodge", type="held"})
        if ok and built then service._actions[name] = built; rule = built end
    end
    if not rule then return false end
    if rule.filter then return rule.eval_func(rule.eval_obj, rule.eval_param) end
    local value = rule.default_func()
    local combine = CLASS.InputService.ACTION_TYPES[rule.type].combine_func
    for _, callback in ipairs(rule.callbacks) do value = combine(value, callback()) end
    return value
end

local MANUAL_PRIORITY={"combat_ability_pressed","quick_wield","wield_1","wield_2","wield_3","wield_4","wield_5"}
local CYCLE_INPUTS={action_one_hold=true,action_one_pressed=true,action_two_hold=true,action_two_pressed=true,
    weapon_extra_hold=true,weapon_extra_pressed=true,weapon_extra_release=true,quick_wield=true}
local CORE_EXTRA={weapon_extra=true,weapon_reload=true,weapon_reload_hold=true,combat_ability_pressed=true}
local function cycle_input(service, name, upstream)
    if not CYCLE_INPUTS[name] and not CORE_EXTRA[name] then return upstream end
    local value = physical(service, name)
    mod.physical_inputs[name] = value
    local unit = local_unit()
    local weapon = unit and ScriptUnit.has_extension(unit, "weapon_system")
    local inventory = weapon and weapon._inventory_component
    local slot = inventory and inventory.wielded_slot
    local player = Managers.player:local_player_safe(1)
    local profile = player and player:profile()
    local archetype = profile and profile.archetype and profile.archetype.name
    local result = upstream
    local ranged_owned=false
    local purgatio_owned=mod.purgatio_compat:owns_ranged()
    -- Weapon cycling/firing never owns a Blitz channel, even for the Psyker.
    local cycles_allowed = slot == "slot_primary" or slot == "slot_secondary"
    local psyker_allowed=cycles_allowed or slot=="slot_grenade_ability"
    if cycles_allowed and CYCLE_INPUTS[name] and not purgatio_owned then
        local manual=ability_auto:pending(service._last_time or gameplay_time()) or controls and controls:manual_control_pending()
        for _,id in ipairs(MANUAL_PRIORITY) do
            if physical(service,id) then manual=true; break end
        end
        -- Reload, physical block and weapon special are explicit player intent.
        if physical(service,"weapon_reload_hold") or physical(service,"weapon_extra_hold")
            or (slot=="slot_primary" and physical(service,"action_two_hold")) then manual=true end
        if manual then
            cycle:clear()
        elseif cycle.swap or mod.weapon_manager:weapon_type()=="MELEE" then
            result=cycle:input(service,name,result,physical)
        else
            cycle:clear()
            result=ranged:input(service,name,result,physical)
            ranged_owned=ranged:owns_input(service,name)
        end
    elseif not cycles_allowed then cycle:clear() end
    if archetype == "psyker" and psyker_allowed then
        local ok, override = mod.diagnostics:call("psyker_input", psyker.input, name, result, value,not (ranged_owned or purgatio_owned))
        if ok and override ~= nil then result = override end
    end
    return result
end
local function cycle_source(service, name)
    local raw = physical(service,name)
    local ok, out = mod.diagnostics:call("cycles",cycle_input,service,name,raw)
    if ok then return out end
    return raw
end
controls = load("ControlsRuntime"):new(mod,physical)
mod.controls = controls
mod.psyker_phase = function() return psyker.warp:phase() end
mod.health_summary = function()
    return "weapon="..tostring(mod.weapon_manager and mod.weapon_manager.name)
        .." cycle="..tostring(cycle and cycle:diagnostic_status())
        .." warp="..tostring(psyker.warp:phase())
        .." gaze="..tostring(psyker.warp:scriers_stage())
        .." sprint="..tostring(mod:get("sprint_mode"))
        .." buffering=true"
        .." ability_auto="..tostring(ability_auto.reason)
        .." aim_gate="..tostring(mod:get("crosshair_fire_enabled")==true and shot_gate.armed)
        .." aim_ready="..tostring(shot_gate._ready==true).." aim_reason="..tostring(shot_gate.reason)
        .." ranged_owner="..(mod.purgatio_compat:owns_ranged() and "Purgatio" or "Automation")
        .." soulblaze="..psyker.soulblaze_stats.status.."/"..psyker.soulblaze_stats.requested.."/"..psyker.soulblaze_stats.confirmed
end

local AUTOMATIC_MOVEMENT={sprint=true,sprinting=true,crouch=true,crouching=true,dodge=true,jump=true,jump_held=true}
local function psyker_blitz_busy(service,unit,data)
    local extension=ScriptUnit.has_extension(unit,"weapon_system")
    local inventory=extension and extension._inventory_component
    if not inventory or inventory.wielded_slot~="slot_grenade_ability" then return false end
    local player=Managers.player:local_player_safe(1)
    local profile=player and player:profile()
    if not profile or not profile.archetype or profile.archetype.name~="psyker" then return false end
    if physical(service,"action_one_hold") or physical(service,"action_two_hold")
        or physical(service,"action_one_pressed") or physical(service,"action_two_pressed") then return true end
    local action=data:read_component("weapon_action")
    local name=action and action.current_action_name
    return type(name)=="string" and name~="" and name~="none" and not name:find("wield",1,true)
end

local function process(service, name, upstream)
    local t = gameplay_time()
    if not mod:ready() or service.type ~= "Ingame" or not t then return upstream end
    if ui_active() then clear(); return upstream end
    local unit = local_unit()
    if not unit or not HEALTH_ALIVE[unit] then clear(); return upstream end
    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    if not data or data.is_resimulating then return upstream end
    local sample_t = service._last_time or t
    local extension=Managers.state and Managers.state.extension
    local fixed_t=extension and extension.latest_fixed_t and extension:latest_fixed_t() or t
    if cache_service ~= service or cache_t ~= sample_t or cache_fixed_t ~= fixed_t then
        for id in pairs(input_cache) do input_cache[id] = nil end
        cache_service, cache_t, cache_fixed_t = service, sample_t, fixed_t
    end
    if name~="combat_ability_pressed" and input_cache[name] ~= nil and not mod.purgatio_compat:owns_input(name) then return input_cache[name] end
    local value = upstream
    if name == "grenade_ability_pressed" then
        local player = Managers.player:local_player_safe(1)
        local profile = player and player:profile()
        if profile and profile.archetype and profile.archetype.name ~= "psyker" then
            local ext = ScriptUnit.has_extension(unit, "ability_system")
            local abilities = ext and ext._equipped_abilities
            local blitz = abilities and abilities.grenade_ability
            value = throws:filter(physical(service,name),physical(service,"grenade_ability_hold"),t,
                blitz and blitz.name == "zealot_throwing_knives")
        end
    end
    value = controls:apply("movement",physical,service,name,value)
    local slide_ok,slide_value=mod.diagnostics:call("sprint_slide",slide_cycle.input,slide_cycle,service,name,value,physical)
    if slide_ok then value=slide_value end
    local manual_shot=physical(service,"action_one_pressed")==true
    local trigger=physical(service,"action_one_hold") or manual_shot
        or ranged:secondary_intent(service,physical)
    local blocked = (name=="action_one_hold" or name=="action_one_pressed") and shot_gate:enabled()
        and not manual_shot and (not trigger or not shot_gate:ready(sample_t))
    local ok, cycled = mod.diagnostics:call("cycles",cycle_input,service,name,value)
    if ok then value = cycled end
    value = controls:apply("recovery",cycle_source,service,name,value)
    if name=="combat_ability_pressed" then
        local ability_ok,ability_value=mod.diagnostics:call("ability_auto",ability_auto.input,ability_auto,
            name,value,physical(service,name),sample_t,unit,physical,service)
        if ability_ok then value=ability_value end
    end
    -- Automation must not cancel a Psyker Blitz with generated movement.
    -- Explicit player movement keeps native priority, including manual cancellation.
    if AUTOMATIC_MOVEMENT[name] and value==true and physical(service,name)~=true
        and (ability_auto:pending(sample_t) or psyker_blitz_busy(service,unit,data)) then value=false end
    if blocked then
        local phase=psyker.warp:phase()
        value = name=="action_one_hold" and phase~="quelling" and phase~="quell_pending" and phase~="ability_wait" and phase~="overloaded"
            and physical(service,"action_one_hold") and ranged._time==sample_t
            and ranged._template==mod.weapon_manager:current_template()
            and ranged._policy and ranged._policy.primary_charge and ranged._charging or false
    end
    if shot_gate:enabled() and (name=="action_one_hold" or name=="action_one_pressed")
        and not trigger then value=false end
    -- A planted slab shield has a native release input. Never synthesize its hold.
    if name=="weapon_extra_hold" or name=="weapon_extra_pressed" then
        local weapon=mod.weapon_manager:weapon_name()
        if weapon and weapon:find("ogryn_powermaul_slabshield",1,true) then value=physical(service,name) end
    end
    input_cache[name] = value
    return value
end

local input_installed = false
local function install_input()
    if input_installed then return end
    local function input_hook(func, service, name, ...)
        local value = func(service, name, ...)
        if not service._actions or not service._actions[name] then return value end
        local ok, result = mod.diagnostics:call("input_router", process, service, name, value)
        if ok then return result end
        return value
    end
    mod:hook(CLASS.InputService, "_get", input_hook)
    mod:hook(CLASS.InputService, "_get_simulate", input_hook)
    input_installed = true
end

function mod.on_all_mods_loaded()
    build(); refresh(); clear(); controls:dispatch("on_all_mods_loaded"); mod.purgatio_compat:install(); install_input(); hook_bus:install()
    for _,name in ipairs({"cycles","psyker_input","warp","warp_abilities","ability_auto","weapon_status","sprint_status","binds","brain_input","choque_em_area","ruptura_cerebral","soulblaze"}) do mod.diagnostics:register(name) end
    mod.diagnostics:event("startup", "ready", "cycles, Psyker, movement, recovery, combat response; locale="..load("Language").current(mod))
    mod.diagnostics:flush(true)
    if mod.command then
        mod:command("automation_status", "Show local Automation session diagnostics", function()
            mod.diagnostics:flush(true)
            mod:echo("Automation %s / %s / log=%s / %s", mod.version, mod:ready() and "enabled" or "disabled", mod.diagnostics.writes > 0 and "written" or "unavailable", mod.diagnostics.path)
        end)
    end
end
function mod.on_enabled()
    runtime_enabled = true
    if initialized then refresh(); clear() end
end
function mod.on_disabled()
    runtime_enabled = false
    clear(); psyker.restore()
end
function mod.on_game_state_changed(status, state)
    controls:dispatch("on_game_state_changed", status, state)
    clear()
    mod.diagnostics:event("game_state", tostring(status), tostring(state))
end
function mod.on_setting_changed(name)
    if not initialized then return end
    clear()
    if name == "interface_language" then menu_runtime:language_changed() end
    if name == "crosshair_fire_enabled" then shot_gate.armed = true end
    if mod.bind_manager:bind_setting(name) then mod.bind_manager:set_bind_setting(name) end
    refresh()
end
function mod.mod_enable_toggle()
    if ui_active() then return end
    runtime_enabled = not runtime_enabled
    clear()
    if runtime_enabled then refresh() else psyker.restore() end
end
function mod.crosshair_fire_toggle()
    if mod:ready() and not ui_active() and mod:get("crosshair_fire_enabled") == true then
        shot_gate.armed = not shot_gate.armed
        clear()
        mod.diagnostics:event("crosshair_gate", shot_gate.armed and "armed" or "bypass", "hotkey")
    end
end
function mod.select_equipped_melee()
    local name=initialized and mod.weapon_manager:get_equipped("MELEE")
    if name then mod:set("melee_weapon_selection",name,true) end
end
function mod.select_equipped_ranged()
    local name=initialized and mod.weapon_manager:get_equipped("RANGED")
    if name then mod:set("ranged_weapon_selection",name,true) end
end
function mod.update()
    mod.diagnostics:update()
    if not initialized then return end
    mod.purgatio_compat:install()
    menu_runtime:update()
    if mod:ready() and gameplay_time() then
        if ui_active() then clear(); return end
        mod.weapon_manager:refresh_weapon()
    end
end

mod:hook_safe(CLASS.PlayerUnitWeaponExtension, "on_slot_wielded", function(self)
    if not initialized or not is_local(self) then return end
    ranged:clear(); shot_gate:clear()
    for name in pairs(input_cache) do input_cache[name]=nil end
    cache_service,cache_t,cache_fixed_t=nil,nil,nil
    mod.weapon_manager:refresh_weapon()
    local inventory=self._inventory_component
    local slot=inventory and inventory.wielded_slot
    if slot~="slot_primary" and slot~="slot_secondary" then cycle:clear()
    else cycle:slot_changed() end
end)
mod:hook_safe(CLASS.PlayerCharacterStateStunned, "on_enter", function(self, unit, dt, t, previous, params)
    if not initialized or unit ~= local_unit() then return end
    local cause = params and params.disorientation_type or ""
    if string.find(cause, "thunder_hammer", 1, true) then return end
    cycle:clear()
end)
