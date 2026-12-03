-- Automation | Sicarius | TioKill
-- Equipped-ability policy. Uses native readiness/acknowledgement, never talent aliases.
local AbilityAutomation = {}
AbilityAutomation.__index = AbilityAutomation
local CHANNEL = "combat_ability"
local INPUT = "combat_ability_pressed"
local WINDOW, RETRY, RECOVERY = 0.40, 0.80, 1.0
local MANUAL = {"quick_wield", "wield_1", "wield_2", "wield_3", "wield_4", "wield_5", "action_two_pressed"}
local IMMOBILE = {knocked_down=true, dead=true, grabbed=true, consumed=true, ledge_hanging=true,
    ledge_hanging_falling=true, ledge_hanging_pull_up=true, netted=true, pounced=true,
    catapulted=true, vortex_grabbed=true, warp_grabbed=true, interacting=true}

local function number(value)
    return type(value)=="number" and value==value and value>-math.huge and value<math.huge
end
local function limit(mod, id, fallback)
    local value=tonumber(mod:get(id))
    return number(value) and math.max(0,math.min(100,value))/100 or fallback
end
local function component(data, name)
    if not data or type(data.read_component)~="function" then return nil end
    local ok, value=pcall(data.read_component,data,name)
    return ok and value or nil
end
local function call(object, method, argument)
    local fn=object and object[method]
    if type(fn)~="function" then return nil end
    local ok,value=pcall(fn,object,argument)
    return ok and value or nil
end
local function ratio(extension, method)
    local value=call(extension,method)
    if number(value) and value>=0 and value<=1.001 then return math.min(1,value) end
end
local function action_running(action)
    local name=action and action.current_action_name
    return type(name)=="string" and name~="" and name~="none"
end

function AbilityAutomation:new(mod, warp)
    local self=setmetatable({mod=mod,warp=warp},AbilityAutomation)
    self:refresh()
    self:clear()
    return self
end
function AbilityAutomation:refresh()
    self.enabled=self.mod:get("auto_ability_enabled")==true
    self.toughness=limit(self.mod,"auto_ability_toughness",0.20)
    self.health=limit(self.mod,"auto_ability_health",0.35)
    self.peril=limit(self.mod,"auto_ability_peril",0)
end
function AbilityAutomation:clear()
    self.unit=nil; self.ability=nil; self.extension=nil; self.data=nil
    self.health_extension=nil; self.toughness_extension=nil
    self.until_t=0; self.retry_t=0; self.last_t=-math.huge
    self.waiting=false; self.saw_unavailable=false; self.after_charges=nil
    self.before_charges=nil; self.before_action_t=nil; self.before_slot=nil
    self.pulse_t=-math.huge; self.next_pulse=0
    self.reason="idle"
end
function AbilityAutomation:pending(now)
    return self.until_t>0 and (not number(now) or now<self.until_t)
end
function AbilityAutomation:_cancel(now, reason)
    self.until_t=0; self.pulse_t=-math.huge
    self.retry_t=math.max(self.retry_t,now+RETRY)
    self.reason=reason
end
function AbilityAutomation:_event(status)
    local log=self.mod.diagnostics
    if log then log:event("ability_auto",status,self.ability and self.ability.name or "none") end
end
function AbilityAutomation:_bind(unit)
    local extension=ScriptUnit.has_extension(unit,"ability_system")
    local abilities=call(extension,"equipped_abilities") or extension and extension._equipped_abilities
    local ability=abilities and abilities[CHANNEL]
    if not ability then self:clear(); return false end
    if self.unit~=unit or self.extension~=extension or self.ability~=ability then
        self:clear()
        self.unit,self.extension,self.ability=unit,extension,ability
        self.data=ScriptUnit.has_extension(unit,"unit_data_system")
        self.health_extension=ScriptUnit.has_extension(unit,"health_system")
        self.toughness_extension=ScriptUnit.has_extension(unit,"toughness_system")
    end
    return self.data~=nil and not self.data.is_resimulating
end
function AbilityAutomation:_condition()
    local toughness=ratio(self.toughness_extension,"current_toughness_percent")
    if self.toughness>0 and toughness and toughness<=self.toughness+0.000001 then return true end
    local health=ratio(self.health_extension,"current_health_percent")
    if self.health>0 and health and health<=self.health+0.000001 then return true end
    local warp=component(self.data,"warp_charge")
    local peril=warp and warp.current_percentage
    -- Only a Psyker can satisfy the Peril condition; no synthetic zero fallback.
    local player=Managers.player:local_player_safe(1)
    local profile=player and player:profile()
    local archetype=profile and profile.archetype
    local psyker=type(archetype)=="table" and archetype.name=="psyker" or archetype=="psyker"
    return self.peril>0 and psyker and number(peril) and peril>=self.peril-0.000001 or false
end
function AbilityAutomation:_active()
    if call(self.extension,"is_ability_active",CHANNEL)==true then return true end
    -- Some stances outlive their ability action. Read the buff named by native metadata.
    local tweak=self.ability.ability_template_tweak_data
    local buff_name=tweak and tweak.buff_to_add
    if buff_name then
        local buffs=ScriptUnit.has_extension(self.unit,"buff_system")
        if call(buffs,"has_buff_using_buff_template",buff_name)==true then return true end
    end
    return false
end
function AbilityAutomation:_acknowledge(now, charges, action, slot)
    if self.until_t<=0 then return false end
    local consumed=number(charges) and number(self.before_charges) and charges<self.before_charges
    local started=action_running(action) and action.start_t~=self.before_action_t
    local wielded=slot=="slot_combat_ability" and slot~=self.before_slot
    if consumed or started or wielded or self:_active() then
        self.until_t=0; self.pulse_t=-math.huge; self.waiting=true
        self.after_charges=charges; self.saw_unavailable=false; self.retry_t=now+RECOVERY
        self.reason="accepted"; self:_event("accepted")
        return true
    end
    return false
end
function AbilityAutomation:input(name, upstream, physical, now, unit, read, service)
    if name~=INPUT then return upstream end
    if not self.enabled then return upstream end
    if not number(now) or now<=0 or not unit then self:clear(); return upstream end
    if now<self.last_t then self:clear() end
    if not self:_bind(unit) then self.reason="no_ability"; return upstream end
    self.last_t=now
    -- _get_simulate may delegate to the already-hooked _get in the same sample.
    -- Forward our own edge without treating that nested return as a new manual command.
    if upstream==true and physical~=true and self.pulse_t==now and self.until_t>now then return true end
    if upstream==true or physical==true then
        self:_cancel(now,"manual_or_upstream")
        return upstream or physical
    end
    local inventory=component(self.data,"inventory")
    local slot=inventory and inventory.wielded_slot
    local character=component(self.data,"character_state")
    if character and IMMOBILE[character.state_name] or slot=="slot_grenade_ability" then
        self:_cancel(now,"character_or_blitz"); return upstream
    end
    if self.mod.controls and self.mod.controls:manual_control_pending() then
        self:_cancel(now,"manual_pending"); return upstream
    end
    for _,id in ipairs(MANUAL) do
        if read(service,id)==true then self:_cancel(now,"manual_cancel"); return upstream end
    end
    local game_mode=Managers.state and Managers.state.game_mode
    if call(game_mode,"game_mode_name")=="hub" then self:_cancel(now,"hub"); return upstream end
    local action=component(self.data,"combat_ability_action")
    local charges=call(self.extension,"remaining_ability_charges",CHANNEL)
    if self:_acknowledge(now,charges,action,slot) then return upstream end
    local ready=call(self.extension,"can_use_ability",CHANNEL)==true
    local condition=self:_condition()
    if self.waiting then
        -- Wield/action acknowledgement can precede the actual charge debit.
        -- Track that later debit so restoring a charge rearms multi-charge skills.
        if number(charges) and (not number(self.after_charges) or charges<self.after_charges) then
            self.after_charges=charges
        end
        if not ready then self.saw_unavailable=true end
        local restored=number(charges) and number(self.after_charges) and charges>self.after_charges
        if not condition or ready and (self.saw_unavailable or restored) then self.waiting=false end
    end
    if not condition or not ready or self.waiting or self:_active() or action_running(action)
        or slot=="slot_combat_ability" then
        self.until_t=0; self.reason=condition and "native_busy_or_cooldown" or "threshold"
        return upstream
    end
    -- Existing Warp requests are produced before this policy. Do not interrupt buildup.
    if self.warp then
        local phase=self.warp:phase()
        if phase=="ability_wait" or self.warp:scriers_stage()=="building" then
            self:_cancel(now,"warp_priority"); return upstream
        end
    end
    if self.until_t>0 and now>=self.until_t then self:_cancel(now,"unconfirmed"); self:_event("unconfirmed") end
    if self.until_t<=0 then
        if now<self.retry_t then return upstream end
        self.until_t=now+WINDOW; self.next_pulse=now; self.pulse_t=-math.huge
        self.before_charges=charges; self.before_action_t=action and action.start_t
        self.before_slot=slot; self.reason="requested"; self:_event("requested")
    end
    if now==self.pulse_t then return true end
    if now>=self.next_pulse then
        self.pulse_t=now; self.next_pulse=now+0.06
        return true
    end
    return upstream
end
return AbilityAutomation
