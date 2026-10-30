-- Forward input only; native movement, stamina and sprint rules remain authoritative.
local M={}
M.__index=M
function M.new() return setmetatable({active=false},M) end
function M:clear()
    self.active=false
    self.handler,self.frame,self.edits,self.unit=nil,nil,nil,nil
end
function M:toggle()
    self.active=not self.active
    self.handler,self.frame,self.edits=nil,nil,nil
end
function M:decide(handler,cache,index,options)
    if not self.active then return nil end
    local player=Managers.player and Managers.player:local_player_safe(1)
    if not player then self:clear();return nil end
    if handler._player~=player then return nil end
    local unit=player.player_unit
    local ui=Managers.ui
    if not options.autorun_enabled or not unit or not ALIVE[unit]
        or self.unit and self.unit~=unit
        or (ui and ui:has_active_view()) then
        self:clear();return nil
    end
    self.unit=unit
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    if not data or not data:is_local_unit() then self:clear();return nil end
    local character=data:read_component("character_state")
    local disabled=data:read_component("disabled_character_state")
    local movement=data:read_component("movement_state")
    local state=character and character.state_name
    if not disabled or disabled.is_disabled or movement and movement.is_crouching
        or (state~="hub_jog" and state~="walking" and state~="sprinting" and state~="jumping" and state~="falling") then
        self:clear();return nil
    end
    if self.handler==handler and self.frame==handler._frame then return self.edits end
    local function input(name)
        local key=handler._action_lookup[name]
        local row=key and cache[key]
        return row and row[index]
    end
    local forward,backward=input("move_forward"),input("move_backward")
    if type(forward)~="number" or type(backward)~="number" or forward~=forward or backward~=backward
        or math.abs(forward)>.05 or math.abs(backward)>.05
        or input("crouch") or input("crouching") or input("dodge") or input("interact_hold") then
        self:clear();return nil
    end
    local edits={move_forward=1}
    -- Hold-style request avoids repeatedly toggling native sprint or
    -- injecting sprint presses that would interrupt attacks every sample.
    if options.autorun_sprint and input("sprinting")~=nil and input("hold_to_sprint")~=nil then
        edits.sprinting=true
        edits.hold_to_sprint=true
    end
    self.handler,self.frame,self.edits=handler,handler._frame,edits
    return edits
end
return M
