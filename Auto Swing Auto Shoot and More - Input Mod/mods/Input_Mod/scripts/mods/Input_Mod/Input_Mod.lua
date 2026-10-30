local mod = get_mod("Input_Mod")
-- Preserve the former shared choice when splitting target modes by ability.
if mod:get("target_family_modes_migrated") ~= true then
    local priority=mod:get("target_priority_mode")
    if type(priority)~="boolean" then priority=mod:get("target_closest_mode")~=true end
    for _,family in ipairs({"dog","skull","focus"}) do
        mod:set(family.."_priority_mode",priority)
    end
    mod:set("target_family_modes_migrated",true)
end
local prefix = "Input_Mod/scripts/mods/Input_Mod/"
mod:io_dofile(prefix .. "auto_login")
local Scheduler = mod:io_dofile(prefix .. "input_scheduler")
local auto_ability=mod:io_dofile(prefix .. "auto_ability").new()
local auto_weapon_special=mod:io_dofile(prefix .. "auto_weapon_special").new(function(line)
    if mod:get("weapon_diagnostics_enabled")~=false then mod:info(line) end
end)
local ability_profiles=mod:io_dofile(prefix .. "auto_ability_profiles").new(mod)
local Rules = mod:io_dofile(prefix .. "weapon_rules")
local Charge = mod:io_dofile(prefix .. "charge_control")
local Peril = mod:io_dofile(prefix .. "peril_control")
local Plasma = mod:io_dofile(prefix .. "plasma_control")
local plasma_control=Plasma.new()
local diagnostics_enabled,diagnostics_all=true,false
local weapon_diagnostics=mod:io_dofile(prefix .. "weapon_diagnostics").new(function(line) mod:info(line) end)
local function trace_weapon(data,weapon,raw,t,stage,edits,details)
    if not diagnostics_enabled or (not diagnostics_all and not weapon.template_name:match("^forcestaff_")) then return end
    -- Protect diagnostics independently: a missing component must not stop inputs.
    pcall(function()
        local function read(name)
            if not name then return end
            local ok,value=pcall(data.read_component,data,name)
            if ok then return value end
        end
        local charge=read("action_module_charge")
        local warp=read("warp_charge")
        local s=details or {}
        s.now,s.stage,s.weapon,s.action,s.start=t,stage,weapon.template_name,weapon.current_action_name,weapon.start_t
        s.held=raw.action_two_hold or raw.action_two_pressed or raw.action_one_hold or raw.action_one_pressed
        local ability=read("combat_ability_action")
        s.ability_action=ability and ability.current_action_name
        s.ability_pressed=raw.combat_ability_pressed
        s.ability_hold=raw.combat_ability_hold
        s.ability_out=edits.combat_ability_pressed
        s.held=s.held or s.ability_pressed or s.ability_hold
        s.raw_secondary=raw.action_two_hold
        s.raw_primary=raw.action_one_hold
        s.manual_fire=raw.action_one_pressed
        s.level,s.max_charge=charge and charge.charge_level,charge and charge.max_charge
        s.peril,s.peril_state=warp and warp.current_percentage,warp and warp.state
        s.fire=edits.action_one_pressed
        if s.fire==nil then s.fire=raw.action_one_pressed end
        s.primary_out=edits.action_one_hold
        if s.primary_out==nil then s.primary_out=raw.action_one_hold end
        local inventory=read("inventory")
        local slot=inventory and read(inventory.wielded_slot)
        s.heat=slot and slot.overheat_current_percentage
        s.ammo=slot and slot.current_ammunition_clip
        s.secondary=edits.action_two_hold
        if s.secondary==nil then s.secondary=raw.action_two_hold end
        s.reload=edits.weapon_reload_hold
        weapon_diagnostics:sample(s)
    end)
end
local SlideAdapter = mod:io_dofile(prefix .. "slide_adapter")
local CompanionPriorities = mod:io_dofile(prefix .. "companion_priorities")
local ManualMarkRetry = mod:io_dofile(prefix .. "manual_mark_retry")
local DaemonhostLook = mod:io_dofile(prefix .. "daemonhost_look")
local FocusTarget = mod:io_dofile(prefix .. "focus_target")
local AutoRemote = mod:io_dofile(prefix .. "auto_remote_detonation")
local AquilaSwing = mod:io_dofile(prefix .. "aquila_swing")
local aquila_swing = AquilaSwing.new()
local SwingRecovery = mod:io_dofile(prefix .. "swing_recovery")
local swing_recovery = SwingRecovery.new()
local auto_remote=AutoRemote.new()
local slide_adapter=SlideAdapter.new()
local AlwaysRun=mod:io_dofile(prefix .. "always_run_adapter")
local AutoRun=mod:io_dofile(prefix .. "autorun_adapter")
local autorun=AutoRun.new()
local autojog=AutoRun.new()
local function in_hub()
    local mode=Managers and Managers.state and Managers.state.game_mode
    local name=mode and mode:game_mode_name()
    return name=="hub" or name=="hub_singleplay" or name=="prologue_hub"
end
local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")
local WarpCharge = require("scripts/utilities/warp_charge")
local AbilityTemplates = require("scripts/settings/ability/ability_templates/ability_templates")
local scheduler = Scheduler.new()
local charge_control=Charge.new()
local peril_control=Peril.new()
local peril_enabled=true
local options={}
local hub_run_options={autorun_sprint=true}
local charge_settings={}
local memo = setmetatable({}, {__mode="k"})
local failed = false
local last_handler, last_frame, last_edits, last_unit
local last_primary, last_block = false, false
local last_secondary=false
local acknowledged, protected_special
local sent_serial, sent_at
local generated_extra_hold, generated_ability_hold = false, false
local generated_blitz_hold = false
local swing_owned, stop_requested = false, false
local brain_safe_start=false
local extra_quell=0
local swap_request
local deferred_switch
local swing_start_requested=false
local swap_keys={"quick_wield","wield_scroll_up","wield_scroll_down","wield_1","wield_2"}
local cancel_keys={"wield_3","wield_3_gamepad","wield_4","wield_5","weapon_reload_pressed","weapon_reload_hold"}
-- Scratch inputs are overwritten completely; returned edits remain independent.
local raw_inputs={}
local function brain_threshold(player, unit)
    local base=WarpCharge.archetype_warp_charge_template(player)
    local buff=ScriptUnit.has_extension(unit,"buff_system")
    local stats=buff and buff:stat_buffs()
    return 1-(1-(base and base.extreme_threshold or .97))*(stats and stats.warp_charge_amount or 1)
end
local keys = {"action_one_pressed","action_one_hold","action_one_release",
    "action_two_pressed","action_two_hold","action_two_release",
    "weapon_extra_pressed","weapon_extra_hold","weapon_extra_release",
    "combat_ability_pressed","combat_ability_hold","combat_ability_release",
    "grenade_ability_pressed","grenade_ability_hold","grenade_ability_release"}

local input_errors={}
for _,name in ipairs(keys) do input_errors[name]="Input sample format changed: "..name end

local function reset(preserve_swing)
    local resume_swing=preserve_swing and scheduler.swing
    local resume_start=preserve_swing and swing_start_requested
    local resume_weapon=preserve_swing and scheduler.weapon
    local resume_unit=preserve_swing and last_unit
    if not preserve_swing then aquila_swing:clear();swing_recovery:clear() end
    swap_request=nil
    deferred_switch=nil
    swing_start_requested=false
    scheduler:clear()
    brain_safe_start=false
    charge_control:clear()
    peril_control:clear()
    plasma_control:clear()
    last_handler,last_frame,last_edits,last_unit=nil,nil,nil,nil
    last_primary,last_block=false,false
    last_secondary=false
    sent_serial,sent_at=nil,nil
    generated_extra_hold,generated_ability_hold=false,false
    generated_blitz_hold=false
    acknowledged,protected_special=nil,nil
    swing_owned,stop_requested=false,false
    if resume_swing then
        scheduler.swing=true
        scheduler.weapon=resume_weapon
        last_unit=resume_unit
    end
    if resume_start then swing_start_requested=true;last_unit=resume_unit end
end
local function settings()
    local _,ability_enabled,ability_delay,weapon_special_enabled=ability_profiles:sync()
    options.auto_ability_enabled=ability_enabled
    options.auto_ability_delay_seconds=ability_delay
    options.auto_weapon_special_enabled=weapon_special_enabled
    diagnostics_enabled=mod:get("weapon_diagnostics_enabled")~=false
    diagnostics_all=mod:get("weapon_diagnostics_all")==true
    options.dog_auto_remote=mod:get("dog_auto_remote")==true
    scheduler.fire = mod:get("auto_fire_enabled") ~= false
    -- Peril Protection has its own menu master. Pausing repeated shooting must
    -- not also remove the player's enabled protection from a held staff attack.
    peril_enabled = mod:get("staff_peril_protection") ~= false
    local seconds=tonumber(mod:get("peril_extra_quell_seconds")) or 0
    extra_quell=seconds==seconds and math.max(0,math.min(3,seconds)) or 0
    for _,name in ipairs({"auto_swing_enabled","swing_gauntlet","swing_stop_block","shoot_guns",
        "shoot_staff_primary","shoot_assail","shoot_brain_burst","peril_early_fire","peril_auto_quell","plasma_heat_protection","priority_enabled",
        "priority_special","priority_ability","priority_blitz","priority_swap","priority_block_tap","slide_enabled","slide_sideways",
        "slide_backwards","slide_repeat","slide_stop_obstruction","autorun_enabled","autorun_sprint","autojog_enabled"}) do
        options[name]=mod:get(name)~=false
    end
    do
        local value=tonumber(mod:get("slide_sideways_delay"))
        options.slide_sideways_delay=value and value==value and math.max(0,math.min(0.4,value)) or 0
    end
    do
        local value=tonumber(mod:get("slide_sideways_hold"))
        options.slide_sideways_hold=value and value==value and math.max(0,math.min(1,value)) or 0
    end
    do
        local value=tonumber(mod:get("slide_backwards_delay"))
        options.slide_backwards_delay=value and value==value and math.max(0,math.min(0.4,value)) or 0
    end
    do
        local value=tonumber(mod:get("slide_backwards_hold"))
        options.slide_backwards_hold=value and value==value and math.max(0,math.min(1,value)) or 0
    end
    do
        local value=tonumber(mod:get("slide_repeat_interval"))
        options.slide_repeat_interval=value and value==value and math.max(0.15,math.min(2,value)) or 0.15
    end
    options.slide_require_sprint=mod:get("slide_require_sprint")==true
    options.slide_keybind_only=mod:get("slide_keybind_only")==true
    options.sprint_key_walks=mod:get("sprint_key_walks")==true
    options.always_run_enabled=mod:get("always_run_enabled")==true
    options.mourningstar_always_run_enabled=mod:get("mourningstar_always_run_enabled")==true
    options.autorun_sprint=true
    hub_run_options.autorun_enabled=options.autojog_enabled
    for _,family in ipairs({"plasma","staff"}) do
        charge_settings[family]={enabled=mod:get(family.."_auto_charge")~=false,
            target=Charge.percent(mod:get(family.."_charge_percent"))}
    end
end
local function stop_on_error(err)
    auto_ability:clear()
    auto_weapon_special:clear()
    auto_remote:clear()
    mod.slide_held=false
    mod.slide_toggled=false
    reset()
    autorun:clear();autojog:clear()
    slide_adapter:clear()
    if not failed then mod:warning("Input Mod stopped; original inputs retained: " .. tostring(err)) end
    failed=true
end
mod.toggle_auto_swing = function()
    if not mod:is_enabled() or failed then return end
    if not options.auto_swing_enabled then return end
    local stopping=scheduler.swing or swing_start_requested or (swap_request and swap_request.auto_swing)
    if stopping then
        scheduler.swing=false
        swing_recovery:clear()
        swing_start_requested=false
        if swap_request and swap_request.auto_swing then swap_request=nil end
        stop_requested=swing_owned
    else
        -- Arm only after a valid melee sample; never leave a hidden ranged toggle.
        swing_start_requested=true
        swap_request=nil
        stop_requested=false
    end
    last_handler,last_frame,last_edits=nil,nil,nil
end
local function chat_toggle_allowed()
    if not mod:is_enabled() or failed then return false end
    -- DMF's non-global keybind flag does not filter menus/chat. Do not let
    -- typing or rebinding this key silently persist a pause for the next match.
    local ui=Managers and Managers.ui
    local manager=Managers and Managers.player
    local player=manager and manager:local_player_safe(1)
    local unit=player and player.player_unit
    local mode=Managers and Managers.state and Managers.state.game_mode
    if not ui or ui:has_active_view() or next(ui:inputs_in_use() or {})~=nil
        or not unit or not ALIVE[unit] or not mode or not mode:game_mode_name() then return false end
    return true
end
mod.toggle_auto_ability = function()
    if not chat_toggle_allowed() then return end
    ability_profiles:sync()
    if not ability_profiles.character then return end
    if mod:get("auto_ability_enabled")~=true then
        mod:echo("Automatic ability use: OFF (enable this build in Mod Options)")
        return
    end
    -- Save only the selected build, without the broad setting-change reset.
    -- The status message reflects the resulting state without stopping other automation.
    mod:set("auto_ability_active",mod:get("auto_ability_active")~=true,false)
    ability_profiles:setting_changed("auto_ability_active")
    auto_ability:clear()
    settings()
    last_handler,last_frame,last_edits=nil,nil,nil
    mod:echo("Automatic ability use: " .. (mod:get("auto_ability_active")==true and "ON" or "OFF"))
end
mod.toggle_auto_fire = function()
    if not chat_toggle_allowed() then return end
    mod:set("auto_fire_enabled", not scheduler.fire, true)
    settings()
    mod:echo("Auto shoot: " .. (scheduler.fire and "ON" or "OFF"))
end
mod.hold_slide_movement=function(held)
    if held and (not mod:is_enabled() or failed or not options.slide_enabled or not options.slide_keybind_only) then return end
    mod.slide_held=held==true
    slide_adapter:cancel()
    last_handler,last_frame,last_edits=nil,nil,nil
end
mod.toggle_slide_movement=function()
    if not mod:is_enabled() or failed or not options.slide_enabled or not options.slide_keybind_only then return end
    mod.slide_held=false
    mod.slide_toggled=not mod.slide_toggled
    slide_adapter:cancel()
    last_handler,last_frame,last_edits=nil,nil,nil
    settings()
end
mod.toggle_always_run=function()
    if not mod:is_enabled() or failed then return end
    mod:set("always_run_enabled",not options.always_run_enabled,true)
    settings()
end
mod.toggle_autorun=function()
    if in_hub() or not mod:is_enabled() or failed or not options.autorun_enabled then return end
    autorun:toggle()
end
mod.toggle_autojog=function()
    if not in_hub() or not mod:is_enabled() or failed or not options.autojog_enabled then return end
    autojog:toggle()
end
local function reset_all() mod.slide_held=false;mod.slide_toggled=false;reset();auto_ability:clear();auto_weapon_special:clear();auto_remote:clear();slide_adapter:clear();autorun:clear();autojog:clear();CompanionPriorities.clear();ManualMarkRetry.clear();DaemonhostLook.clear();FocusTarget.clear() end
mod.on_enabled=function() failed=false;reset_all();settings() end
mod.on_disabled=reset_all
mod.on_unload=reset_all
mod.on_game_state_changed=reset_all
mod.on_setting_changed=function(setting)
    ability_profiles:setting_changed(setting)
    mod.slide_held=false;mod.slide_toggled=false;reset();auto_ability:clear();auto_remote:clear()
    if setting=="auto_weapon_special_enabled" then auto_weapon_special:clear() else auto_weapon_special:pause() end
    slide_adapter:cancel();autorun:clear();autojog:clear();ManualMarkRetry.clear();settings();CompanionPriorities.refresh();DaemonhostLook.refresh();FocusTarget.refresh()
end
mod.update=function(dt)
    if ability_profiles:sync() then auto_ability:clear();auto_weapon_special:clear();settings() end
    CompanionPriorities.update()
    ManualMarkRetry.update()
    DaemonhostLook.update()
    FocusTarget.update()
    local ui=Managers and Managers.ui
    if mod.slide_held and (not mod:is_enabled() or failed or not ui
        or ui:has_active_view() or next(ui:inputs_in_use())~=nil) then
        mod.hold_slide_movement(false)
    end
end
mod.on_all_mods_loaded=function() settings();CompanionPriorities.refresh();DaemonhostLook.refresh();FocusTarget.refresh() end
settings()
CompanionPriorities.install(mod)
ManualMarkRetry.install(mod)
DaemonhostLook.install(mod, CompanionPriorities)
FocusTarget.install(mod, CompanionPriorities)
local SmartTagSystem = require("scripts/extension_systems/smart_tag/smart_tag_system")
mod:hook(SmartTagSystem, "cancel_tag", function(original, self, tag_id, remover_unit, external_removal)
    CompanionPriorities.on_cancel_tag(tag_id, remover_unit, external_removal)
    FocusTarget.on_cancel_tag(tag_id, remover_unit, external_removal)
    ManualMarkRetry.on_cancel_tag(remover_unit, external_removal)
    return original(self, tag_id, remover_unit, external_removal)
end)

-- Explicit non-grenade exceptions. Unknown/new Blitzes retain stop behavior.
local swing_blitz_exceptions={adamant_whistle=true,zealot_throwing_knives=true,
    cryptic_servo_skull_order=true,cryptic_servo_skull_order_base=true,
    cryptic_servo_skull_order_base_inactive=true}
local function blitz_preserves_swing(unit)
    local extension=ScriptUnit.has_extension(unit,"ability_system")
    local equipped=extension and extension:equipped_abilities()
    local blitz=equipped and equipped.grenade_ability
    return blitz and swing_blitz_exceptions[blitz.name]==true or false
end
local function local_player()
    return Managers.player and Managers.player:local_player_safe(1)
end
local function decide(handler, cache, index, ability_edits, auto_assisted, special_edits, auto_special_assisted, remote_edits)
    local player=local_player()
    if not player then reset();return nil end
    if handler._player~=player then return nil end
    local mode=Managers.state and Managers.state.game_mode
    local mode_name=mode and mode:game_mode_name()
    if mode_name=="hub" or mode_name=="hub_singleplay" or mode_name=="prologue_hub" then reset();return nil end
    local lookup=handler._action_lookup
    local raw=raw_inputs
    for _,name in ipairs(keys) do
        local row=lookup[name] and cache[lookup[name]]
        assert(row and type(row[index])=="boolean", input_errors[name])
        raw[name]=row[index]
    end
    if remote_edits then
        for name,value in pairs(remote_edits) do raw[name]=value end
    end
    if ability_edits then for name,value in pairs(ability_edits) do raw[name]=value end end
    if special_edits then for name,value in pairs(special_edits) do raw[name]=value end end
    local swap_input
    for _,name in ipairs(swap_keys) do
        raw[name]=lookup[name] and cache[lookup[name]][index]==true or false
        if raw[name] then swap_input=name end
    end
    if swap_input and not (options.priority_enabled and options.priority_swap) then reset();return nil end
    for _,name in ipairs(cancel_keys) do
        if lookup[name] and cache[lookup[name]][index]==true then reset();return nil end
    end
    local unit=player.player_unit
    local ui=Managers.ui
    if not unit or not ALIVE[unit] or not mode_name or mode_name=="hub" or mode_name=="hub_singleplay" or mode_name=="prologue_hub"
        or (ui and (ui:has_active_view() or next(ui:inputs_in_use())~=nil)) then
        reset();return nil
    end
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    if not data or not data:is_local_unit() then reset();return nil end
    local keep_blitz_swing=blitz_preserves_swing(unit)
    local state=data:read_component("character_state").state_name
    local disabled=data:read_component("disabled_character_state").is_disabled
    if last_unit and last_unit~=unit then reset() end
    last_unit=unit
    if disabled then reset();return nil end
    local aquila_preserve=aquila_swing:preserve(unit,data,Managers.time:time("gameplay"),scheduler.swing)
    local interaction=data:read_component("interaction")
    local interacting=lookup.interact_hold and cache[lookup.interact_hold][index]==true
    if interacting or state=="interacting" then
        -- Yield all inputs to net removal, remembering only the swing latch.
        -- Other interactions retain their existing stop behavior.
        reset(interaction and interaction.type=="remove_net" and not swap_input
            and not raw.grenade_ability_pressed and not raw.grenade_ability_hold)
        return nil
    end
    if state=="stunned" or state=="catapulted" or state=="lunging" then
        -- Remember explicit switching while native reactions own input. A
        -- switch cancels swing immediately, even if the game cannot wield yet.
        local inventory=data:read_component("inventory")
        local pending=deferred_switch
        if not pending and swap_request and not swap_request.auto_swing then
            pending={input=swap_request.input,slot=swap_request.slot}
        end
        local requested=swap_input
        if raw.grenade_ability_pressed or raw.grenade_ability_hold then
            requested="grenade_ability_pressed"
        end
        if requested then
            swing_start_requested=false
            if requested~="grenade_ability_pressed" or not keep_blitz_swing or swap_input then
                scheduler.swing=false
            end
            pending=nil
            local assisted=options.priority_enabled and
                (requested=="grenade_ability_pressed" and options.priority_blitz
                 or requested~="grenade_ability_pressed" and options.priority_swap)
            if assisted then pending={input=requested,slot=inventory.wielded_slot} end
        end
        swing_recovery:remember(unit,scheduler.weapon,Managers.time:time("gameplay"),scheduler.swing)
        reset(true)
        deferred_switch=pending
        if pending then last_unit=unit end
        return nil
    end
    if state~="walking" and state~="sprinting" and state~="dodging" and state~="sliding" and state~="jumping" and state~="falling" then
        -- Deployment can briefly leave the ordinary movement states. Keep the
        -- melee latch only while the Aquila ability still owns this transition.
        reset(not swap_input and aquila_preserve);return nil
    end
    if handler==last_handler and handler._frame==last_frame then return last_edits end
    local weapon=data:read_component("weapon_action")
    local inventory=data:read_component("inventory")
    if deferred_switch then
        local pending=deferred_switch
        deferred_switch=nil
        if pending.slot==inventory.wielded_slot and not swap_input
            and not raw.grenade_ability_pressed and not raw.grenade_ability_hold
            and not raw.combat_ability_pressed and not raw.combat_ability_hold
            and not raw.weapon_extra_pressed and not raw.weapon_extra_hold then
            if pending.input=="grenade_ability_pressed" then
                raw.grenade_ability_pressed=true
            else
                swap_input=pending.input
            end
        end
    end
    -- Switching takes precedence over a swing-start request, even when an
    -- ability or special is also pressed in this sample.
    if swap_input or raw.grenade_ability_pressed or raw.grenade_ability_hold then
        if swap_input or not keep_blitz_swing then scheduler.swing=false end
        swing_start_requested=false
        if swap_request then swap_request.auto_swing=nil end
    end
    -- Quick knives and skull pointing temporarily use the Blitz slot. Let
    -- their native actions finish without treating them as a permanent swap.
    if keep_blitz_swing and scheduler.swing and inventory.wielded_slot=="slot_grenade_ability"
        and (weapon.template_name=="zealot_throwing_knives"
            or weapon.template_name=="cryptic_servo_skull_order_point") then
        reset(true);return nil
    end
    if SwingRecovery.temporary(inventory,weapon) then
        -- Native combat equipment and the broker syringe return to the prior
        -- weapon. Yield the entire action without forgetting an existing swing.
        if swap_input then reset() else
            swing_recovery:remember(unit,scheduler.weapon,Managers.time:time("gameplay"),scheduler.swing)
            reset(true)
        end
        return nil
    end
    local template=rawget(WeaponTemplates,weapon.template_name)
    if not template then
        -- A short template gap after a native interruption is a pause. Only
        -- the original slot may resume; stale/foreign gaps still stop input.
        reset(not swap_input and swing_recovery:waiting(unit,inventory.wielded_slot,
            Managers.time:time("gameplay"),scheduler.swing))
        return nil
    end
    swing_recovery:clear()
    local rules=memo[template]
    if not rules then
        rules=Rules.inspect(template)
        rules.charge=Charge.inspect(template,weapon.template_name)
        rules.blitz=weapon.template_name=="psyker_throwing_knives" and "assail"
            or weapon.template_name=="psyker_smite" and "brain_burst" or nil
        if rules.blitz then
            rules.ranged=true
            rules.repeat_fire=rules.blitz=="assail"
        end
        rules.peril=(weapon.template_name:match("^forcestaff_") or rules.blitz) and Peril.inspect(template)
        memo[template]=rules
    end
    if not rules.melee and not rules.ranged then
        trace_weapon(data,weapon,raw,Managers.time:time("gameplay"),"native_weapon",{})
        reset();return nil
    end
    local ability=data:read_component("combat_ability_action")
    local ability_template=rawget(AbilityTemplates,ability.template_name)
    local ability_active=ability_template~=nil and ability.current_action_name~="none"
    local ability_settings=ability_template and ability_template.actions[ability.current_action_name]
    local blitz_action=data:read_component("grenade_ability_action")
    local blitz_active=blitz_action and rawget(AbilityTemplates,blitz_action.template_name)~=nil
        and blitz_action.current_action_name~="none"
    local special_active=rules.special_actions[weapon.current_action_name] or
        (protected_special and protected_special.name==weapon.current_action_name and protected_special.start==weapon.start_t)
    if not special_active then protected_special=nil end
    local confirmation=false
    if ability_active and ability_template and ability_settings then
        local placement=ability_settings.place_configuration
        if placement and (placement.key_input=="action_one_pressed" or placement.key_input=="action_one_hold") then
            confirmation=true
        end
        for input in pairs(ability_settings.allowed_chain_actions or {}) do
            local entry=ability_template.action_inputs[input]
            for _,element in ipairs(entry and entry.input_sequence or {}) do
                if element.input=="action_one_pressed" or element.input=="action_one_hold" then confirmation=true end
            end
        end
    end
    local primary=raw.action_one_hold or raw.action_one_pressed
    local ability_press=raw.combat_ability_pressed or raw.combat_ability_hold
    local special_press=raw.weapon_extra_pressed or raw.weapon_extra_hold
    local blitz_press=raw.grenade_ability_pressed or raw.grenade_ability_hold
    local action=template.actions[weapon.current_action_name]
    local special_control=auto_weapon_special.control
    local dodge_row=lookup.dodge and cache[lookup.dodge]
    local jump_row=lookup.jump and cache[lookup.jump]
    local defend_special=options.auto_weapon_special_enabled and
        (raw.action_two_pressed or raw.action_two_hold or dodge_row and dodge_row[index]==true
            or jump_row and jump_row[index]==true or state=="dodging" or special_control and special_control.defense)
    if defend_special and scheduler.request=="special" then scheduler.request=nil end
    -- Manual block/dodge wins over weapon-special protection. For our own
    -- confirmed activation, resume at the native chain point, not animation end.
    if defend_special or (special_control and special_control.owned and special_control.resume) then
        special_active=false
    end
    if defend_special then auto_special_assisted=false end
    local alternate=rules.hybrid and data:read_component("alternate_fire")
    local melee_mode=rules.melee or (rules.hybrid and not (alternate and alternate.is_active)
        and not raw.action_two_hold and not raw.action_two_pressed)
    local staff=weapon.template_name:match("^forcestaff_")~=nil
    local blitz_enabled=rules.blitz and options["shoot_"..rules.blitz] and scheduler.fire
    local brain=rules.blitz=="brain_burst" and blitz_enabled
    local assist_special=auto_special_assisted or (options.priority_enabled and options.priority_special)
    local assist_ability=auto_assisted or (options.priority_enabled and options.priority_ability)
    local assist_blitz=options.priority_enabled and options.priority_blitz
    -- A cooldown tap is native input, not a request to interrupt an attack.
    -- Query only for manual admission/retry; automatic ability use already
    -- checks readiness and accepted actions retain their own native lifetime.
    local ability_ready=false
    if not auto_assisted and not ability_active and (ability_press or scheduler.request=="ability") then
        local extension=ScriptUnit.has_extension(unit,"ability_system")
        if extension and type(extension.can_use_ability)=="function" then
            local ok,ready=pcall(extension.can_use_ability,extension,"combat_ability")
            ability_ready=ok and ready==true
        end
    end
    if scheduler.request=="ability" and not ability_active and not auto_assisted and not ability_ready then
        scheduler.request,scheduler.request_age,scheduler.request_tapped=nil,0,false
    end
    -- Holding either attack keeps ranged automation engaged through combat
    -- ability activation. Explicit special/Blitz inputs and targeting retain
    -- priority; native animation/weapon locks still decide when shots occur.
    local continue_ability_fire=scheduler.fire and rules.ranged and not melee_mode and not rules.blitz
        and (ability_press or ability_active or auto_assisted or scheduler.request=="ability")
        and (primary or raw.action_two_hold or raw.action_two_pressed) and not confirmation
        and not special_press and not special_active and not auto_special_assisted
        and not blitz_press and not blitz_active
        and scheduler.request~="special" and scheduler.request~="blitz"
    if blitz_press and not keep_blitz_swing then scheduler.swing=false end
    local native_priority=(not assist_special and (special_press or special_active))
        or (not assist_ability and not continue_ability_fire and ((ability_press and ability_ready) or ability_active))
        or (not assist_blitz and (blitz_press or blitz_active))
    if not options.auto_swing_enabled then scheduler.swing=false end
    local t=Managers.time:time("gameplay")
    local dt=Managers.state.game_session.fixed_time_step
    local swap_completed=swap_request and swap_request.slot~=inventory.wielded_slot
    local start_after_swap=swap_completed and swap_request.auto_swing
        and inventory.wielded_slot=="slot_primary" and rules.melee
    if swap_request and (swap_request.slot~=inventory.wielded_slot or t-swap_request.started>0.8
        or ability_press or (blitz_press and not swap_request.blitz) or special_press) then swap_request=nil end
    if swap_input and (not swap_request or swap_request.input~=swap_input)
        and not ability_press and not blitz_press and not special_press then
        -- Save the physical request, then stop automation without losing held fire.
        reset()
        swap_request={input=swap_input,slot=inventory.wielded_slot,started=t}
    end
    if ability_press or blitz_press or (special_press and not auto_special_assisted) or not options.auto_swing_enabled then
        swing_start_requested=false
        start_after_swap=false
    end
    if swing_start_requested then
        swing_start_requested=false
        if melee_mode and (not rules.hybrid or options.swing_gauntlet) then
            start_after_swap=true
        elseif inventory.wielded_slot~="slot_primary" and lookup.wield_1 then
            swap_request={input="wield_1",slot=inventory.wielded_slot,started=t,auto_swing=true}
        end
    end
    if start_after_swap and not swap_input then
        scheduler:clear()
        scheduler:toggle_swing()
    end
    if swap_request then
        local edits={action_one_pressed=false,action_one_hold=false,
            action_one_release=last_primary or raw.action_one_hold or raw.action_one_release}
        local block=not swap_request.tapped and options.priority_block_tap
            and Rules.can_tap_block(rules,action) and not ability_active and not special_active
        swap_request.tapped=true
        edits.action_two_hold=block or false
        edits.action_two_pressed=block and not last_block or false
        edits.action_two_release=not block and (last_block or raw.action_two_hold or raw.action_two_release)
        if block then
            local entry=action and template.action_inputs[action.stop_input]
            local sequence=entry and entry.input_sequence
            local first=sequence and sequence[1]
            if action.kind=="windup" and first and #sequence==1 and first.hold_input=="action_one_hold"
                and first.input=="action_two_pressed" and first.value==true then
                edits.action_one_hold=true
                edits.action_one_release=false
            end
        end
        for _,name in ipairs(swap_keys) do if lookup[name] then edits[name]=false end end
        if swap_request.blitz then
            -- The native unwield has accepted Blitz. Do not replay activation or
            -- let held attacks fire the old weapon while its slot is changing.
            edits.grenade_ability_pressed=false
        end
        -- Native wield has zero input buffer. Offer it each sample until accepted,
        -- rather than missing a legal window during a quarter-second retry gap.
        if not block and not swap_request.accepted then
            edits[swap_request.input]=true
        end
        if lookup.toggle_ads then edits.toggle_ads=false end
        last_primary,last_block=edits.action_one_hold,block
        trace_weapon(data,weapon,raw,t,"swap",edits)
        last_handler,last_frame,last_edits=handler,handler._frame,edits
        return edits
    end
    local snapshot={valid=true,weapon=inventory.wielded_slot..":"..weapon.template_name,
        melee=melee_mode and (not rules.hybrid or options.swing_gauntlet),
        repeat_fire=rules.repeat_fire and not melee_mode
            and ((staff and options.shoot_staff_primary) or (rules.blitz and blitz_enabled)
                or (not staff and not rules.blitz and options.shoot_guns)),primary=primary,
        immediate_fire=(staff or rules.blitz=="assail") and (swap_completed
            or ((scheduler.weapon~=nil or rules.blitz=="assail")
                and scheduler.weapon~=inventory.wielded_slot..":"..weapon.template_name)),
        -- Keep requesting light combos during native recovery/chain windows.
        swing_ready=action==nil or action.kind=="sweep" or special_control and special_control.resume==true,
        -- Automatic weapon specials own a single tap, never a scheduler retry.
        -- Combat ability/manual requests retain their existing assistance.
        special=not defend_special and assist_special and special_press and not auto_special_assisted,ability=assist_ability and ability_press and (ability_ready or ability_active) and not auto_assisted,
        blitz=assist_blitz and raw.grenade_ability_pressed,keep_blitz_swing=keep_blitz_swing,acknowledged=acknowledged,
        continue_ability_fire=continue_ability_fire,
        protected=((auto_assisted or (assist_ability and ability_active)) and not continue_ability_fire)
            or auto_special_assisted or (assist_special and special_active) or (assist_blitz and blitz_active),
        protect_ability=auto_assisted or ability_active,needs_confirmation=confirmation or blitz_active,
        manual_secondary=(defend_special and not continue_ability_fire) or native_priority
            or (rules.melee and (raw.action_two_hold or raw.action_two_pressed)),
        can_block_cancel=options.priority_block_tap and Rules.can_tap_block(rules,action)}
    if scheduler.weapon and scheduler.weapon~=snapshot.weapon then swing_owned,stop_requested=false,false end
    local out=scheduler:step(dt,snapshot)
    if primary or snapshot.protected or out.priority or not melee_mode or not scheduler.weapon then
        swing_owned,stop_requested=false,false
    end
    if scheduler.swing and melee_mode and not primary and out.primary==true then swing_owned=true end
    local stopping=stop_requested and swing_owned
    local cancel_windup=false
    if stopping then
        stop_requested=false
        out.primary=false
        local entry=action and template.action_inputs[action.stop_input]
        local sequence=entry and entry.input_sequence
        local first=sequence and sequence[1]
        cancel_windup=options.swing_stop_block and action and action.kind=="windup" and first
            and first.hold_input=="action_one_hold" and first.input=="action_two_pressed"
            and first.value==true and #sequence==1
        -- Only real melee weapons block; the Gauntlet's secondary aims.
        out.block=options.swing_stop_block and (rules.melee and action
            and (action.kind=="windup" or action.kind=="sweep") or cancel_windup==true)
        swing_owned=false
    end
    acknowledged=nil
    -- Ability input retry and attack priority are separate: holding fire keeps
    -- charge cycles AND peril/heat protection running alongside the ability.
    local attack_priority=(out.priority~=nil and not (continue_ability_fire and out.priority=="ability"))
        or (scheduler.request~=nil and not (continue_ability_fire and scheduler.request=="ability")) or native_priority
    local profile=rules.charge
    local config=profile and charge_settings[profile.family]
    local charge_level,charge_time,charge_max
    if profile and profile.actions[weapon.current_action_name] and config.enabled and scheduler.fire
        and raw.action_two_hold and not snapshot.protected and not attack_priority then
        local component=data:read_component("action_module_charge")
        charge_level=component and component.charge_level
        charge_max=component and component.max_charge
        charge_time=Charge.action_time(t-weapon.start_t,weapon.time_scale or 1)
    end
    local charge_out=charge_control:step({enabled=config and config.enabled and scheduler.fire,
        held=raw.action_two_hold,priority=attack_priority,protected=snapshot.protected,
        profile=profile,weapon=snapshot.weapon,action=weapon.current_action_name,start=weapon.start_t,
        level=charge_level,max_charge=charge_max,time_in_action=charge_time,now=t,
        target=config and config.target})
    local plasma_mode
    if profile and profile.family=="plasma" and scheduler.fire and options.plasma_heat_protection then
        local heat=data:read_component(inventory.wielded_slot)
        local charging=profile.actions[weapon.current_action_name]
        local weapon_extension=ScriptUnit.has_extension(unit,"weapon_system")
        local buff_extension=ScriptUnit.has_extension(unit,"buff_system")
        plasma_mode=plasma_control:step({enabled=true,held=raw.action_two_hold or raw.action_two_pressed,
            priority=attack_priority or snapshot.protected,
            weapon=snapshot.weapon,action=weapon.current_action_name,start=weapon.start_t,
            heat=heat and heat.overheat_current_percentage,exploding=heat and heat.overheat_state=="exploding",
            charging=charging~=nil,chain_time=charging and charging.chain_time,
            time=charging and Charge.action_time(t-weapon.start_t,weapon.time_scale or 1),dt=dt,
            rate=charging and Plasma.rate(weapon_extension and weapon_extension:charge_template(),
                buff_extension and buff_extension:stat_buffs())})
    else plasma_control:clear() end
    local peril_mode
    if rules.peril and peril_enabled and (not rules.blitz or blitz_enabled) then
        assert(lookup.weapon_reload_hold,"Quell input unavailable")
        local warp=data:read_component("warp_charge")
        local charging=profile and profile.actions[weapon.current_action_name]
        local budget
        if charging then
            local weapon_extension=ScriptUnit.has_extension(unit,"weapon_system")
            local buff_extension=ScriptUnit.has_extension(unit,"buff_system")
            budget=Peril.charge_budget(weapon_extension and weapon_extension:charge_template(),
                buff_extension and buff_extension:stat_buffs(),charging.chain_time,dt)
        end
        local safe_brain_action=brain and brain_safe_start and action
            and (action.kind=="smite_targeting" or action.kind=="damage_target")
        local threshold=brain and brain_threshold(player,unit) or .99
        if not brain and budget then
            -- Trigger while there is still time for the native firing request,
            -- rather than waiting until the safety check has already closed it.
            threshold=math.min(threshold,math.max(0,1-budget.rate*dt*4))
        end
        peril_mode=peril_control:step({enabled=not safe_brain_action,weapon=snapshot.weapon,
            threshold=threshold,extra_quell=extra_quell,
            held=primary or raw.action_two_hold or raw.action_two_pressed,
            priority=attack_priority or snapshot.protected,
            auto_quell=options.peril_auto_quell,
            peril=warp and warp.current_percentage,exploding=warp and warp.state=="exploding",
            now=t,action=weapon.current_action_name,start=weapon.start_t,
            resume=brain and math.max(0,threshold-.001) or budget and budget.resume,
            can_fire=options.peril_early_fire and charging and config.enabled and scheduler.fire and raw.action_two_hold
                and charge_time and charge_time>=charging.chain_time and budget
                and warp and type(warp.current_percentage)=="number"
                and warp.current_percentage+budget.rate*dt*2<1})
    else
        peril_control:clear()
    end
    local edits={}
    if out.primary~=nil then
        if rules.ranged and not melee_mode and not stopping and not attack_priority and not snapshot.protected then
            -- Preserve held fire for charge/automatic behavior; only repeat presses.
            edits.action_one_pressed=out.primary or raw.action_one_pressed
        else
            edits.action_one_hold=out.primary
            edits.action_one_pressed=out.primary and not last_primary
            edits.action_one_release=not out.primary and (last_primary or raw.action_one_release)
        end
    end
    if brain and primary and not raw.action_two_hold and not raw.action_two_pressed
        and not snapshot.protected and not out.priority and not native_priority then
        -- Brain Burst is a held lock-on charge, not a stream of clicks. Keep
        -- holding until the native auto-discharge, then release during recovery.
        local hold=not (action and action.kind=="damage_target")
        edits.action_one_hold=hold
        edits.action_one_pressed=hold and not last_primary
        edits.action_one_release=not hold and last_primary
    end
    if charge_out then
        edits.action_one_pressed=charge_out.primary
        edits.action_one_hold=charge_out.primary
        edits.action_one_release=not charge_out.primary and (last_primary or raw.action_one_release)
        -- This feature explicitly follows a held secondary button, even if the
        -- user otherwise uses toggle ADS. Only this input sample is changed.
        if lookup.toggle_ads then edits.toggle_ads=false end
    end
    if stopping then
        -- Native attack_cancel tests the held primary in the SAME sample.
        edits.action_one_hold=cancel_windup==true
        edits.action_one_pressed=false
        edits.action_one_release=not cancel_windup and (last_primary or raw.action_one_release)
        edits.action_two_hold=out.block or raw.action_two_hold
        edits.action_two_pressed=out.block and not last_block or raw.action_two_pressed
        edits.action_two_release=not edits.action_two_hold and last_block or raw.action_two_release
        if lookup.toggle_ads then edits.toggle_ads=false end
    end
    if out.priority then
        -- Blocking and starting an ability in the same sample can cancel that ability.
        -- Keep a held secondary/ADS through an ability; do not synthesize a
        -- fresh secondary press (which is native ability block-cancel input).
        if not (continue_ability_fire and out.priority=="ability") then
            edits.action_two_hold=out.block
            edits.action_two_pressed=out.block and not last_block
            edits.action_two_release=not out.block and last_block
        end
        if out.block then
            local entry=action and template.action_inputs[action.stop_input]
            local seq=entry and entry.input_sequence
            local first=seq and seq[1]
            if action and action.kind=="windup" and first and #seq==1
                and first.hold_input=="action_one_hold" and first.input=="action_two_pressed" and first.value==true then
                edits.action_one_hold=true
                edits.action_one_pressed=false
                edits.action_one_release=false
            end
        end
        edits.weapon_extra_pressed=false
        edits.weapon_extra_hold=false
        edits.weapon_extra_release=false
        edits.combat_ability_pressed=false
        edits.combat_ability_hold=false
        edits.combat_ability_release=false
        edits.grenade_ability_pressed=false
        edits.grenade_ability_hold=false
        edits.grenade_ability_release=false
        if not out.block then
            local stem=out.priority=="ability" and "combat_ability"
                or out.priority=="blitz" and "grenade_ability" or "weapon_extra"
            -- Blitz, like wield, has no native input buffer. Retry every sample
            -- until acknowledged; other priority actions keep their own cadence.
            local send=out.priority=="blitz" or sent_serial~=scheduler.serial or not sent_at or t-sent_at>=rules.retry_delay
            edits[stem.."_pressed"]=send
            if send then sent_serial,sent_at=scheduler.serial,t end
            edits[stem.."_hold"]=raw[stem.."_hold"] or send
            edits[stem.."_release"]=raw[stem.."_release"]
        end
    else
        sent_serial,sent_at=nil,nil
        if snapshot.protected then
            -- Automated or held secondary input must not immediately cancel a channel.
            edits.action_two_hold=false
            edits.action_two_pressed=false
            edits.action_two_release=false
            if ability_active then
                edits.weapon_extra_pressed=false
                edits.weapon_extra_hold=false
                edits.weapon_extra_release=false
                if assist_blitz and scheduler.request=="blitz" then
                    edits.grenade_ability_pressed=false
                    edits.grenade_ability_hold=false
                    edits.grenade_ability_release=false
                end
            end
        elseif last_block and not stopping then
            edits.action_two_release=not raw.action_two_hold
        end
    end
    if generated_extra_hold and not raw.weapon_extra_hold and not edits.weapon_extra_hold then
        edits.weapon_extra_release=true
    end
    if generated_ability_hold and not raw.combat_ability_hold and not edits.combat_ability_hold then
        edits.combat_ability_release=true
    end
    if generated_blitz_hold and not raw.grenade_ability_hold and not edits.grenade_ability_hold then
        edits.grenade_ability_release=true
    end
    if plasma_mode then
        local fire=plasma_mode=="fire"
        local hold=fire or plasma_mode=="wait"
        edits.action_one_pressed=fire;edits.action_one_hold=fire
        edits.action_one_release=not fire and (last_primary or raw.action_one_release)
        edits.action_two_pressed=hold and raw.action_two_pressed
        edits.action_two_hold=hold
        edits.action_two_release=not hold and (last_secondary or raw.action_two_hold or raw.action_two_release)
        if lookup.toggle_ads then edits.toggle_ads=false end
        charge_control:clear()
    end
    if peril_mode then
        -- Peril owns staff attack inputs; ability requests remain untouched.
        -- Quell uses the game's reload-hold sequence, which clears native queues
        -- when accepted. A charge already at 100% is quelled, never discharged.
        local fire=peril_mode=="fire"
        local secondary=fire or peril_mode=="wait"
        edits.action_one_pressed=fire
        edits.action_one_hold=fire
        edits.action_one_release=not fire and (last_primary or raw.action_one_release)
        edits.action_two_pressed=secondary and raw.action_two_pressed
        edits.action_two_hold=secondary
        edits.action_two_release=not secondary and (last_secondary or raw.action_two_release)
        edits.weapon_reload_hold=peril_mode=="quell"
        if lookup.toggle_ads then edits.toggle_ads=false end
        charge_control:clear()
    end
    trace_weapon(data,weapon,raw,t,"decision",edits,{charge_time=charge_time,
        target=config and config.target,auto=config and config.enabled and scheduler.fire,
        peril_mode=peril_mode,auto_shoot=scheduler.fire,peril_enabled=peril_enabled,
        auto_quell=options.peril_auto_quell,priority=out.priority or scheduler.request or native_priority,
        protected=snapshot.protected})
    generated_extra_hold=edits.weapon_extra_hold==true and not raw.weapon_extra_hold
    generated_ability_hold=edits.combat_ability_hold==true and not raw.combat_ability_hold
    generated_blitz_hold=edits.grenade_ability_hold==true and not raw.grenade_ability_hold
    last_primary=edits.action_one_hold
    if last_primary==nil then last_primary=raw.action_one_hold end
    last_block=out.block
    last_secondary=edits.action_two_hold
    if last_secondary==nil then last_secondary=raw.action_two_hold end
    last_handler,last_frame,last_edits=handler,handler._frame,edits
    return edits
end

local hooked_input=setmetatable({}, {__mode="k"})
local hooked_action=setmetatable({}, {__mode="k"})
mod:hook_require("scripts/managers/player/player_game_states/human_input_handler", function(class)
    if hooked_input[class] then return end
    hooked_input[class]=true
    mod:hook(class,"_parse_input",function(func,self,cache,service,index)
        func(self,cache,service,index)
        if failed or not mod:is_enabled() then return end
        -- Check here too: a preset switch cannot leak an enabled setting into an input sample.
        local changed,ability_enabled,ability_delay,weapon_special_enabled=ability_profiles:sync()
        if changed then auto_ability:clear();auto_weapon_special:clear();settings() end
        -- Require both this build's permission and the current menu switch on
        -- every sample, before either worker can emit or reuse input edits.
        options.auto_ability_enabled=ability_enabled and mod:get("auto_ability_enabled")==true
        options.auto_ability_delay_seconds=ability_delay
        options.auto_weapon_special_enabled=weapon_special_enabled and mod:get("auto_weapon_special_enabled")==true
        local fa=get_mod("Field_Awareness")
        local perf=fa and fa.performance_watch
        local started,memory_before
        if perf then started,memory_before=perf:start("input_decision") end
        local ability_ok,ability_edits,auto_assisted=pcall(auto_ability.decide,auto_ability,self,cache,index,options,
            scheduler.request~=nil or swap_request~=nil or deferred_switch~=nil)
        if not ability_ok then stop_on_error(ability_edits);return end
        local remote_ok,remote_edits=pcall(auto_remote.decide,auto_remote,self,cache,index,options.dog_auto_remote,
            auto_assisted or ability_edits~=nil or scheduler.request~=nil or swap_request~=nil or deferred_switch~=nil)
        if not remote_ok then stop_on_error(remote_edits);return end
        local special_ok,special_edits,auto_special_assisted=pcall(auto_weapon_special.decide,auto_weapon_special,
            self,cache,index,options,auto_assisted or remote_edits~=nil or scheduler.request~=nil or swap_request~=nil or deferred_switch~=nil,
            options.auto_swing_enabled and (scheduler.swing or swing_start_requested))
        if not special_ok then stop_on_error(special_edits);return end
        local ok,edits=pcall(decide,self,cache,index,ability_edits,auto_assisted,special_edits,auto_special_assisted,remote_edits)
        if perf then perf:finish("input_decision",started,memory_before) end
        if not ok then stop_on_error(edits);return end
        local power_guard=auto_weapon_special.control and auto_weapon_special.control.guard==true
        local always_ok,always_edits=pcall(AlwaysRun.decide,self,cache,index,options)
        if not always_ok then stop_on_error(always_edits);return end
        if always_edits and not power_guard then
            for name,value in pairs(always_edits) do cache[self._action_lookup[name]][index]=value end
        end
        local movement_ok,movement_edits=pcall(slide_adapter.decide,slide_adapter,self,cache,index,options,power_guard)
        if not movement_ok then stop_on_error(movement_edits);return end
        if movement_edits and next(movement_edits) and not power_guard then autorun:clear();autojog:clear() end
        local runner=autorun
        local run_options=options
        if in_hub() then
            autorun:clear()
            runner=autojog
            run_options=hub_run_options
        else autojog:clear() end
        local run_ok,run_edits=true,nil
        if not power_guard then run_ok,run_edits=pcall(runner.decide,runner,self,cache,index,run_options) end
        if not run_ok then stop_on_error(run_edits);return end
        -- Apply in original precedence order without modifying memoized edits.
        local lookup=self._action_lookup
        if ability_edits then for name,value in pairs(ability_edits) do cache[lookup[name]][index]=value end end
        if special_edits then for name,value in pairs(special_edits) do cache[lookup[name]][index]=value end end
        if remote_edits then for name,value in pairs(remote_edits) do cache[lookup[name]][index]=value end end
        if edits then for name,value in pairs(edits) do cache[lookup[name]][index]=value end end
        if run_edits and not power_guard then for name,value in pairs(run_edits) do cache[lookup[name]][index]=value end end
        if movement_edits then for name,value in pairs(movement_edits) do cache[lookup[name]][index]=value end end
        -- A held walk override wins over auto-run sprint requests too.
        if always_edits and always_edits.sprinting==false then
            for name,value in pairs(always_edits) do cache[lookup[name]][index]=value end
        end
    end)
end)
mod:hook_require("scripts/utilities/action/action_handler", function(class)
    if hooked_action[class] then return end
    hooked_action[class]=true
    mod:hook_safe(class,"start_action",function(self,id,objects,name,params,action,used_input,t)
        if failed or not mod:is_enabled() then return end
        local player=local_player()
        if not player or self._unit~=player.player_unit then return end
        if swap_request and id=="weapon_action" and action and action.kind=="unwield" then
            -- Stop relative wheel/quick-wield retries before the slot changes.
            swap_request.accepted=true
        end
        if id=="weapon_action" then
            if name=="action_charge_target_sticky" or name=="action_charge_target_lock_on" then
                local data=ScriptUnit.has_extension(player.player_unit,"unit_data_system")
                local warp=data and data:read_component("warp_charge")
                brain_safe_start=warp and type(warp.current_percentage)=="number"
                    and warp.current_percentage<brain_threshold(player,player.player_unit) or false
            elseif name~="action_use_power" then brain_safe_start=false end
        end
        if id=="grenade_ability_action" or (id=="weapon_action" and
            (used_input=="grenade_ability" or used_input=="grenade_ability_pressed")) then
            acknowledged="blitz"
            if scheduler.request=="blitz" and id=="weapon_action" and action and action.kind=="unwield" then
                local data=ScriptUnit.has_extension(player.player_unit,"unit_data_system")
                local inventory=data and data:read_component("inventory")
                if inventory then
                    swap_request={input="grenade_ability_pressed",slot=inventory.wielded_slot,
                        started=t,accepted=true,tapped=true,blitz=true}
                    scheduler.request=nil
                    acknowledged=nil
                end
            end
        elseif id=="combat_ability_action" then acknowledged="ability"
        elseif id=="weapon_action" and (used_input=="weapon_extra_pressed" or used_input=="weapon_extra_hold") then
            acknowledged="special"
            protected_special={name=name,start=t}
        end
    end)
end)
