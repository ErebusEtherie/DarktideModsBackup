-- One tap at a time. Power Sword and Arc Maul upkeep verifies the powered state
-- and recovers only after an inactive, finished, drained input attempt.
local AutoWeaponSpecial={}
AutoWeaponSpecial.__index=AutoWeaponSpecial

local supported={
    WeaponSpecialHitCharges=true,
    WeaponSpecialKillCountCharges=true,
    WeaponSpecialBlockCharges=true,
    WeaponSpecialCooldownCharges=true,
    WeaponSpecialExplodeOnImpactCooldown=true,
    WeaponSpecialCharging=true,
    WeaponSpecialDeactivateAfterNumActivations=true,
}
-- These Power Swords have no filling resource: native powered state is readiness.
-- The same class also serves chain/force weapons, which must remain unsupported.
local standard_power_swords={powersword_p1_m1=true,powersword_p1_m2=true}
local function standard_power_sword(template)
    return template.weapon_special_class=="WeaponSpecialDeactivateAfterNumActivations"
        and standard_power_swords[template.name]==true
end
local special_keys={"weapon_extra_pressed","weapon_extra_hold","weapon_extra_release"}
local attack_keys={"start_attack","light_attack"}
local states={walking=true,sprinting=true,dodging=true,sliding=true,jumping=true,falling=true}
local conflicts={
    "action_two_pressed","action_two_hold",
    "combat_ability_pressed","combat_ability_hold","grenade_ability_pressed","grenade_ability_hold",
    "weapon_reload_pressed","weapon_reload_hold","interact_hold","quick_wield",
    "wield_scroll_up","wield_scroll_down","wield_1","wield_2","wield_3",
    "wield_3_gamepad","wield_4","wield_5",
}

local function finite(value)
    return type(value)=="number" and value==value and math.abs(value)<math.huge
end

local function input_matches(entry,wanted)
    for _,part in ipairs(entry and entry.input_sequence or {}) do
        if wanted=="special" and (part.input=="weapon_extra_pressed" or part.input=="weapon_extra_hold") and part.value==true then return true end
        if wanted=="primary" and (part.input=="action_one_pressed" or part.input=="action_one_hold") then return true end
    end
    return false
end

local function chain_ready(template,action,weapon,now,wanted)
    if not action then return true end
    local start=weapon and weapon.start_t
    local speed=weapon and weapon.time_scale or 1
    if not finite(start) or not finite(speed) or speed<=0 then return false end
    local elapsed=(now-start)*speed
    for name,chain in pairs(action.allowed_chain_actions or {}) do
        if input_matches((template.action_inputs or {})[name],wanted)
            and type(chain)=="table" and (chain.chain_time==nil or finite(chain.chain_time) and elapsed>=chain.chain_time) then
            return true
        end
    end
    return false
end

local function attack_buffer(template)
    local duration=.3
    for _,name in ipairs(attack_keys) do
        local entry=(template.action_inputs or {})[name]
        if entry and finite(entry.buffer_time) then duration=math.max(duration,math.min(2,entry.buffer_time)) end
    end
    return duration+.05
end

local function has_special_input(template)
    for _,entry in pairs(template.action_inputs or {}) do
        for _,element in ipairs(entry.input_sequence or {}) do
            if (element.input=="weapon_extra_pressed" or element.input=="weapon_extra_hold")
                and element.value==true then return true end
        end
    end
    return false
end

local function resource_full(template,component)
    local class_name=template.weapon_special_class
    local tweak=template.weapon_special_tweak_data
    if not supported[class_name] or type(tweak)~="table" then return nil end
    if class_name=="WeaponSpecialDeactivateAfterNumActivations" then
        if not standard_power_sword(template) or type(component.special_active)~="boolean" then return nil end
        return component.special_active==false
    end
    if class_name=="WeaponSpecialCharging" then
        local heat=component.overheat_current_percentage
        if not finite(heat) then return nil end
        return heat<=.00001 and tostring(component.overheat_state or "idle")=="idle"
    end
    local maximum=tweak.max_charges or tweak.max_num_charges or component.max_num_special_charges
    local current=component.num_special_charges
    if not finite(maximum) or maximum<=0 or not finite(current) then return nil end
    return current+1e-7>=maximum
end

local function fully_ready(template,component)
    return component.special_active==false and resource_full(template,component)==true
end

local function action_active(data,name)
    local action=data:read_component(name)
    return action and action.current_action_name and action.current_action_name~="none"
        and action.template_name~="none"
end

local function queue_empty(unit)
    local extension=ScriptUnit.has_extension(unit,"action_input_system")
    if not extension or type(extension.peek_next_input)~="function" then return nil end
    local ok,input=pcall(extension.peek_next_input,extension,"weapon_action")
    if not ok then return nil end
    return input==nil
end

local function special_buffer(template)
    local duration=.5
    for _,entry in pairs(template.action_inputs or {}) do
        if input_matches(entry,"special") and finite(entry.buffer_time) then
            duration=math.max(duration,entry.buffer_time)
        end
    end
    return duration+.25
end

function AutoWeaponSpecial.new(log)
    return setmetatable({log=log},AutoWeaponSpecial)
end

function AutoWeaponSpecial:note(event,now,component)
    if self.log then
        pcall(self.log,string.format("[weapon-special] %s t=%.2f charges=%s active=%s failures=%s",
            event,now,tostring(component.num_special_charges),tostring(component.special_active),tostring(self.power_failures or 0)))
    end
end

function AutoWeaponSpecial:clear()
    self.unit,self.template_name,self.now=nil,nil,nil
    self.owns_hold,self.attempted,self.pending,self.confirmed=false,false,false,false
    self.handler,self.frame,self.edits,self.assisted=nil,nil,nil,false
    self.phase,self.deadline,self.quiet_until,self.control,self.interrupted=nil,nil,nil,nil,nil
    self.power_wanted,self.power_sent_at,self.power_safe_since,self.power_failures=nil,nil,nil,nil
end

function AutoWeaponSpecial:pause()
    -- Preserve in-flight taps across pauses; re-wield is handled explicitly.
    -- The physical input sample supplies the released button while paused.
    self.owns_hold=false
    self.handler,self.frame,self.edits,self.assisted=nil,nil,nil,false
    self.phase,self.control=nil,nil
    self.power_safe_since=nil
    return nil,false
end

-- Continuously verify the native powered state. Never infer success from a tap.
function AutoWeaponSpecial:persistent_decide(now,unit,template,component,action,weapon,special_starting,blocked,defense,edits)
    local function result(assisted) return edits,assisted==true end
    if component.special_active==true then
        self.pending,self.confirmed=false,true
        self.phase,self.power_safe_since,self.power_failures=nil,nil,0
        self.control={owned=true,resume=chain_ready(template,action,weapon,now,"primary")}
        return result(edits~=nil)
    end
    if component.special_active~=false then return result(edits~=nil) end
    if not self.power_wanted then
        self.phase,self.control=nil,nil
        return result(edits~=nil)
    end
    if defense or blocked then
        self.power_safe_since=nil
        if self.phase=="preparing" then self.phase=nil end
        if defense then self.control={defense=true} end
        return result(false)
    end
    if special_starting then
        -- A slow/native activation must finish before another toggle is considered.
        self.power_safe_since=nil
        self.pending=true
        self.power_sent_at=self.power_sent_at or now
        self.deadline=self.deadline or now+4
        self.control={owned=true,guard=now<self.deadline}
        return result(edits~=nil or self.control.guard)
    end
    if self.pending then
        local empty=queue_empty(unit)
        if empty==true then self.power_safe_since=self.power_safe_since or now else self.power_safe_since=nil end
        self.power_sent_at=self.power_sent_at or now
        self.deadline=self.deadline or now+4
        if self.power_safe_since and now-self.power_safe_since>=.25
            and now-self.power_sent_at>=special_buffer(template) then
            self.pending=false
            self.power_failures=(self.power_failures or 0)+1
            self.phase="recovering"
            self.deadline=now+math.min(4,.75*2^math.min(3,self.power_failures-1))
            self:note("inactive-after-attempt",now,component)
            return result(edits~=nil)
        end
        -- Unknown/still-buffered input fails open, never permitting a duplicate tap.
        self.control={owned=true,guard=now<self.deadline}
        return result(edits~=nil or self.control.guard)
    end
    if self.phase=="recovering" then
        if now<self.deadline then return result(edits~=nil) end
        self.phase=nil
    end
    if edits then return result(true) end
    if self.phase~="preparing" then
        self.phase="preparing";self.quiet_until=now+attack_buffer(template);self.deadline=now+5
    end
    self.control={guard=true}
    if now>=self.deadline then
        self.phase,self.control="recovering",nil;self.deadline=now+1
        return result(false)
    end
    if now<self.quiet_until or not chain_ready(template,action,weapon,now,"special") then return result(true) end
    local empty=queue_empty(unit)
    if empty==false or (self.power_sent_at and empty~=true) then return result(true) end
    edits={weapon_extra_pressed=true,weapon_extra_hold=true,weapon_extra_release=false}
    self.owns_hold,self.attempted,self.pending,self.confirmed=true,true,true,false
    self.phase,self.deadline,self.power_sent_at="waiting",now+4,now
    self.power_safe_since=nil
    self.control={guard=true,owned=true}
    self:note("tap-on",now,component)
    return edits,true
end

function AutoWeaponSpecial:decide(handler,cache,index,options,busy,auto_swing)
    if options.auto_weapon_special_enabled~=true then self:clear();return nil,false end
    local player=Managers.player and Managers.player:local_player_safe(1)
    if not player then self:clear();return nil,false end
    -- Another handler must not erase the local player's one-shot latch.
    if handler._player~=player then return nil,false end
    local unit=player.player_unit
    local mode=Managers.state and Managers.state.game_mode
    local mode_name=mode and mode:game_mode_name()
    local ui=Managers.ui
    if not unit or not ALIVE[unit] or not mode_name or mode_name=="hub" or mode_name=="hub_singleplay"
        or mode_name=="prologue_hub" then
        self:clear();return nil,false
    end
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    local visual=ScriptUnit.has_extension(unit,"visual_loadout_system")
    if not data or not data:is_local_unit() or not visual then self:clear();return nil,false end
    local inventory=data:read_component("inventory")
    local character=data:read_component("character_state")
    local disabled=data:read_component("disabled_character_state")
    if not inventory or not character or not disabled then return self:pause() end
    local template=visual:weapon_template_from_slot("slot_primary")
    local component=data:read_component("slot_primary")
    if type(template)~="table" or not component then return self:pause() end
    local class_name=template.weapon_special_class
    if not supported[class_name] then self:clear();return nil,false end
    local session=Managers.state and Managers.state.game_session
    local step=session and session.fixed_time_step
    if not finite(handler._frame) or not finite(step) or step<=0 then self:clear();return nil,false end
    local now=handler._frame*step
    local template_name=template.name or tostring(template)
    if self.unit~=unit or self.template_name~=template_name or self.now and now<self.now then self:clear() end
    self.unit,self.template_name,self.now=unit,template_name,now
    if self.handler==handler and self.frame==handler._frame then return self.edits,self.assisted end
    self.control=nil

    local full=resource_full(template,component)
    if full==nil then return self:pause() end
    local sword_mode=standard_power_sword(template)
    local arc_weapon=class_name=="WeaponSpecialHitCharges"
    local persistent=sword_mode or arc_weapon
    if sword_mode then self.power_wanted=true end
    if arc_weapon then
        local minimum=template.weapon_special_tweak_data.num_charges_to_activate
        if not finite(minimum) or minimum<=0 then minimum=1 end
        if full then self.power_wanted=true end
        if component.num_special_charges<minimum then self.power_wanted=false end
    end
    if self.pending and component.special_active==true then
        -- Observe acceptance; attacks resume at the native chain window below.
        self.pending,self.confirmed=false,true
        self.phase="activated"
        self.interrupted=nil
        if persistent then self:note("confirmed-on",now,component) end
    end
    if not full then
        self.attempted=false
    elseif component.special_active==true then
        -- Covers manual activation and already-powered weapons on first sample.
        -- Generic resource modes retain their original one-shot latch.
        self.attempted=true
    end
    if inventory.wielded_slot~="slot_primary" or not states[character.state_name] or disabled.is_disabled
        or (ui and (ui:has_active_view() or next(ui:inputs_in_use())~=nil))
        or not has_special_input(template) then return self:pause() end

    local lookup=handler._action_lookup
    local function held(name)
        local row=lookup[name] and cache[lookup[name]]
        return row and row[index]==true or false
    end
    for _,name in ipairs(special_keys) do
        local row=lookup[name] and cache[lookup[name]]
        if not row or type(row[index])~="boolean" then return self:pause() end
        if row[index] then
            -- Respect a manual toggle (including turning a full maul OFF).
            self.attempted,self.pending=true,false
            if persistent then
                -- Physical Special still passes through; it only pauses automatic
                -- upkeep until its native action/input has settled, not for this wield.
                self.pending=true;self.power_sent_at=now;self.power_safe_since=nil;self.deadline=now+4
            end
            return self:pause()
        end
    end

    local edits
    if self.owns_hold then
        edits={weapon_extra_pressed=false,weapon_extra_hold=false,weapon_extra_release=true}
        self.owns_hold=false
    end
    local weapon_action=data:read_component("weapon_action")
    local action=weapon_action and template.actions and template.actions[weapon_action.current_action_name]
    local special_starting=action and type(action.kind)=="string" and action.kind:find("special",1,true)
    if special_starting and self.phase~="waiting" and self.phase~="activated" then self.attempted=true end
    local defense=held("action_two_pressed") or held("action_two_hold") or held("dodge")
        or held("jump") or held("jump_held") or character.state_name=="dodging"
    local blocked=busy==true
        or action_active(data,"combat_ability_action") or action_active(data,"grenade_ability_action")
    for _,name in ipairs(conflicts) do blocked=blocked or held(name) end
    if not auto_swing and not persistent then blocked=blocked or held("action_one_pressed") or held("action_one_hold") end
    local ready=fully_ready(template,component)

    if persistent then
        local power_edits,power_assisted=self:persistent_decide(now,unit,template,component,action,weapon_action,
            special_starting,blocked,defense,edits)
        self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,power_edits,power_assisted
        return power_edits,power_assisted
    end

    if defense then
        -- Never steal a defensive input, even in the middle of activation.
        -- Only a genuinely interrupted, unconfirmed automatic attempt may be
        -- re-armed after defense ends and the old native action has finished.
        if self.phase=="waiting" then self.interrupted=true end
        if self.phase=="preparing" then self.phase=nil end
        self.control={defense=true}
        self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,edits,false
        return edits,false
    end
    if self.interrupted then
        if component.special_active==true then
            self.interrupted=nil
        elseif special_starting or blocked then
            self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,edits,false
            return edits,false
        else
            self.interrupted,self.phase,self.pending,self.attempted=nil,nil,false,false
            self.quiet_until=now+attack_buffer(template)
        end
    end
    if blocked then
        if self.phase=="preparing" then self.phase=nil end
        self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,edits,false
        return edits,false
    end

    if self.phase=="activated" then
        -- Let auto-swing use the native attack-chain window instead of waiting
        -- for the entire activation animation. No extra special input is sent.
        self.control={resume=chain_ready(template,action,weapon_action,now,"primary"),owned=true}
        if not special_starting then self.phase=nil end
    elseif self.phase=="waiting" then
        if now>=self.deadline then
            -- Fail open: never lock swinging indefinitely or spam retries.
            self.phase,self.pending=nil,false
        else
            self.control={guard=auto_swing==true,owned=true}
        end
    end

    if ready and not self.attempted and not special_starting and not edits then
        if auto_swing then
            if self.phase~="preparing" then
                self.phase="preparing"
                self.quiet_until=math.max(self.quiet_until or 0,now+attack_buffer(template))
                self.deadline=now+5
            end
            self.control={guard=true}
            if now>=self.deadline then
                self.phase,self.control,self.attempted=nil,nil,true
            elseif now<self.quiet_until or not chain_ready(template,action,weapon_action,now,"special") then
                self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,edits,true
                return edits,true
            end
        end
    elseif self.phase=="preparing" then
        self.phase,self.control=nil,nil
    end
    if ready and not self.attempted and not special_starting and not edits then
        edits={weapon_extra_pressed=true,weapon_extra_hold=true,weapon_extra_release=false}
    self.owns_hold,self.attempted,self.pending,self.confirmed=true,true,true,false
    self.phase,self.deadline="waiting",now+4
        self.control={guard=auto_swing==true,owned=true}
    end
    local assisted=edits~=nil or self.control and self.control.guard==true or false
    self.handler,self.frame,self.edits,self.assisted=handler,handler._frame,edits,assisted
    return edits,assisted
end

AutoWeaponSpecial.fully_ready=fully_ready
return AutoWeaponSpecial
