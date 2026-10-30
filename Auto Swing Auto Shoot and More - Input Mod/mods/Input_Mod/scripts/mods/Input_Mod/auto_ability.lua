-- Ordinary local combat-ability inputs; native charges and action rules still apply.
local AutoAbility={}
AutoAbility.__index=AutoAbility
local ability_keys={"combat_ability_pressed","combat_ability_hold","combat_ability_release"}
local states={walking=true,sprinting=true,dodging=true,sliding=true,jumping=true,falling=true}
local conflicts={"weapon_extra_pressed","weapon_extra_hold","grenade_ability_pressed",
    "grenade_ability_hold","weapon_reload_pressed","weapon_reload_hold","interact_hold",
    "quick_wield","wield_scroll_up","wield_scroll_down","wield_1","wield_2",
    "wield_3","wield_3_gamepad","wield_4","wield_5"}
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
function AutoAbility.new() return setmetatable({},AutoAbility) end
function AutoAbility:clear()
    self.unit,self.name,self.ready_since,self.next_press=nil,nil,nil,nil
    self.pending,self.active_seen,self.owns_hold=false,false,false
    self.handler,self.frame,self.edits,self.assisted=nil,nil,nil,false
    self.now=nil
end
function AutoAbility:decide(handler,cache,index,options,busy)
    if options.auto_ability_enabled~=true then self:clear();return nil,false end
    local player=Managers.player and Managers.player:local_player_safe(1)
    if not player then self:clear();return nil,false end
    if handler._player~=player then return nil,false end
    local unit=player.player_unit
    local mode=Managers.state and Managers.state.game_mode
    local mode_name=mode and mode:game_mode_name()
    local ui=Managers.ui
    if not unit or not ALIVE[unit] or not mode_name or mode_name=="hub" or mode_name=="hub_singleplay"
        or mode_name=="prologue_hub" or (ui and (ui:has_active_view() or next(ui:inputs_in_use())~=nil)) then
        self:clear();return nil,false
    end
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    local extension=ScriptUnit.has_extension(unit,"ability_system")
    if not data or not data:is_local_unit() or not extension then self:clear();return nil,false end
    local character=data:read_component("character_state")
    local disabled=data:read_component("disabled_character_state")
    local inventory=data:read_component("inventory")
    local equipped=extension:equipped_abilities()
    local equipped_ability=equipped and equipped.combat_ability
    local session=Managers.state and Managers.state.game_session
    local step=session and session.fixed_time_step
    if not character or not states[character.state_name] or not disabled or disabled.is_disabled
        or not equipped_ability or not inventory or (inventory.wielded_slot~="slot_primary"
        and inventory.wielded_slot~="slot_secondary" and inventory.wielded_slot~="slot_grenade_ability")
        or not finite(handler._frame) or not finite(step) or step<=0 then self:clear();return nil,false end
    local now=handler._frame*step
    if self.unit~=unit or self.name~=equipped_ability.name or (self.now and now<self.now) then self:clear() end
    self.unit,self.name,self.now=unit,equipped_ability.name,now
    if self.handler==handler and self.frame==handler._frame then return self.edits,self.assisted end
    local lookup=handler._action_lookup
    local function held(name)
        local row=lookup[name] and cache[lookup[name]]
        return row and row[index]==true or false
    end
    for _,name in ipairs(ability_keys) do
        local row=lookup[name] and cache[lookup[name]]
        if not row or type(row[index])~="boolean" then self:clear();return nil,false end
        -- Never change a physical ability press, hold, release, or cancellation.
        if row[index] then self:clear();return nil,false end
    end
    local blocked=busy==true
    for _,name in ipairs(conflicts) do blocked=blocked or held(name) end
    local blitz=data:read_component("grenade_ability_action")
    blocked=blocked or (blitz and blitz.current_action_name~="none")
    local component=data:read_component("combat_ability")
    local action=data:read_component("combat_ability_action")
    local active=(component and component.active) or (action and action.current_action_name~="none")
    local ready=extension:can_use_ability("combat_ability")==true
    local edits,assisted=nil,false
    -- A one-sample press followed by release also activates hold-to-aim shouts/dashes.
    if self.owns_hold then
        edits={combat_ability_pressed=false,combat_ability_hold=false,combat_ability_release=true}
        self.owns_hold=false
        assisted=true
    end
    if blocked then
        self.ready_since,self.next_press,self.pending,self.active_seen=nil,nil,false,false
    elseif active then
        self.ready_since,self.next_press=nil,nil
        self.active_seen=true
        assisted=assisted or self.pending==true
    else
        if self.active_seen then self.pending=false;self.active_seen=false end
        if not ready then
            self.ready_since,self.next_press,self.pending=nil,nil,false
        else
            self.ready_since=self.ready_since or now
            local delay=tonumber(options.auto_ability_delay_seconds) or 0
            delay=finite(delay) and math.max(0,math.min(10,delay)) or 0
            if not edits and now-self.ready_since+1e-7>=delay and (not self.next_press or now>=self.next_press) then
                edits={combat_ability_pressed=true,combat_ability_hold=true,combat_ability_release=false}
                self.pending,self.owns_hold=true,true
                self.next_press=now+.25
            end
            assisted=assisted or self.pending==true
        end
    end
    self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,edits,assisted
    return edits,assisted
end
return AutoAbility
