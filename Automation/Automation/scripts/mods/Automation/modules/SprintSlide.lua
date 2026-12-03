-- Alternate native sprint and slide inputs. No movement, animation or stamina state is forged.
local Constants=require("scripts/settings/player_character/player_character_constants")
local Flow={}
Flow.__index=Flow
local RELEVANT={sprint=true,sprinting=true,crouch=true,crouching=true,hold_to_crouch=true,hold_to_sprint=true}
local MANUAL={"crouching","crouch","action_one_hold","action_two_hold","weapon_extra_hold","weapon_extra_pressed",
    "weapon_reload_pressed","weapon_reload_hold","combat_ability_pressed","grenade_ability_pressed",
    "quick_wield","wield_1","wield_2","wield_3","wield_4","wield_5","jump","dodge"}
function Flow:new(mod) return setmetatable({mod=mod},self) end
function Flow:clear()
    self._unit=nil; self._time=nil; self.active=false; self.phase=nil
    self.x,self.y=nil,nil; self.distance=0
end
local function positive(v) return v==true or type(v)=="number" and v>0 end
function Flow:_sample(service,physical,t)
    local player=Managers.player:local_player_safe(1)
    local unit=player and player.player_unit
    if self._unit~=unit then self:clear(); self._unit=unit end
    self._time=t
    local data=unit and ScriptUnit.has_extension(unit,"unit_data_system")
    local character=data and data:read_component("character_state")
    local locomotion=data and data:read_component("locomotion")
    local ground=data and data:read_component("inair_state")
    local forward=positive(physical(service,"move_forward")) and not positive(physical(service,"move_backward"))
    local state=character and character.state_name
    local phase=self.mod.psyker_phase and self.mod.psyker_phase()
    local pending=self.mod.controls and self.mod.controls:manual_control_pending()
    local weapon=data and data:read_component("weapon_action")
    local action_name=weapon and weapon.current_action_name or ""
    local busy=action_name:find("reload",1,true) or action_name:find("vent",1,true)
        or action_name:find("charge",1,true)
    local manual=false
    for _,name in ipairs(MANUAL) do if positive(physical(service,name)) then manual=true; break end end
    local valid=state=="sprinting" or state=="walking" or state=="sliding"
    if not forward or not valid or manual or pending or busy or not locomotion or not locomotion.position
        or ground and ground.on_ground==false or phase=="quelling" or phase=="quell_pending" or phase=="ability_wait" or phase=="overloaded" then
        self:clear(); self._time=t; return
    end
    local mode=self.mod:get("sprint_mode")
    local sprint_held=positive(physical(service,"sprinting"))
    local intent=self.mod.controls and self.mod.controls.shared and self.mod.controls.shared.movement_sprint_intent
    if mode=="hold" and not sprint_held or mode=="hold_walk" and sprint_held
        or mode=="toggle" and intent and not intent() then
        self:clear(); self._time=t; return
    end
    local position=locomotion.position
    local x,y=position.x,position.y
    if type(x)~="number" or type(y)~="number" then return end
    if not self.active then
        if state~="sprinting" then return end
        self.active=true; self.phase="run"; self.distance=0
    end
    if self.phase=="run" then
        if state=="sprinting" and self.x then
            local step=math.sqrt((x-self.x)^2+(y-self.y)^2)
            if step<4 then self.distance=self.distance+step else self.distance=0 end
        end
        if state=="sliding" then self.phase="slide"
        elseif state~="sprinting" then self.distance=0
        elseif self.distance>=2 then self.phase="enter"; self.started=t end
    elseif self.phase=="enter" then
        if state=="sliding" then self.phase="slide"
        elseif t-self.started>0.7 then self.phase="run"; self.distance=0 end
    elseif self.phase=="slide" then
        local elapsed=t-(character.entered_t or t)
        local velocity=locomotion.velocity_current
        local speed=velocity and math.sqrt(velocity.x^2+velocity.y^2) or 0
        local commit=Constants.slide_commit_time or 0.65
        if state~="sliding" or elapsed>=commit and (speed<=3.2 or elapsed>=1.2) then
            self.phase="resume"; self.started=t
        end
    elseif self.phase=="resume" then
        if state=="sprinting" then self.phase="run"; self.distance=0
        elseif t-self.started>1 then self:clear(); self._time=t; return end
    end
    self.x,self.y=x,y
end
function Flow:input(service,name,value,physical)
    if not self.mod:get("sprint_slide_cycle") or not RELEVANT[name] then return value end
    local t=service._last_time or Managers.time:time("gameplay")
    if self._time~=t then
        self:_sample(service,physical,Managers.time:time("gameplay"))
        self._time=t
    end
    if not self.active then return value end
    if name=="hold_to_crouch" or name=="hold_to_sprint" then return true end
    if name=="crouch" or name=="crouching" then return self.phase=="enter" or self.phase=="slide" end
    if name=="sprinting" then return true end
    if name=="sprint" then return self.phase=="resume" end
    return value
end
return Flow
