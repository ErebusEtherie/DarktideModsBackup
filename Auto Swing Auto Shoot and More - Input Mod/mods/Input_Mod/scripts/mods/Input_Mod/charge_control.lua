-- Charge targets decide when to request a shot. Never change charge or timing data.
local Charge = {}
Charge.__index = Charge
local function finite(value)
    return type(value)=="number" and value==value and value~=math.huge and value~=-math.huge
end
function Charge.percent(value)
    if not finite(value) then return 100 end
    return math.max(0,math.min(100,math.floor(value+0.5)))
end
function Charge.action_time(elapsed,scale)
    if not finite(elapsed) or not finite(scale) or scale<=0 then
        error("Charge timing unavailable; retaining original input")
    end
    -- Supported overload-charge action kinds use inverted scaling below 1.
    if scale<1 then return elapsed/scale end
    return elapsed*scale
end
function Charge.inspect(template,name)
    local family
    if name:match("^plasmagun_") then family="plasma"
    elseif name:match("^forcestaff_") then family="staff"
    else return nil end
    local profile={family=family,actions={}}
    for action_name,action in pairs(template.actions or {}) do
        local entry=(template.action_inputs or {})[action.start_input]
        local first=entry and entry.input_sequence and entry.input_sequence[1]
        if (action.kind=="overload_charge" or action.kind=="overload_charge_position_finder"
            or action.kind=="overload_charge_target_finder")
            and first and first.input=="action_two_hold" and first.value==true then
            for input,chain in pairs(action.allowed_chain_actions or {}) do
                local input_data=template.action_inputs[input]
                local sequence=input_data and input_data.input_sequence
                local press=sequence and sequence[1]
                if press and press.input=="action_one_pressed" and press.value==true and #sequence==1 then
                    profile.actions[action_name]={
                        chain_time=type(chain.chain_time)=="number" and chain.chain_time or 0,
                        retry=math.max(0.2,(input_data.buffer_time or 0)+0.05)}
                    break
                end
            end
        end
    end
    if next(profile.actions) then return profile end
end
function Charge.new() return setmetatable({},Charge) end
function Charge:clear()
    self.weapon,self.action,self.start,self.sent_at=nil,nil,nil,nil
end
function Charge:step(input)
    if not input.enabled or not input.held or input.priority or input.protected or not input.profile then
        self:clear();return nil
    end
    if self.weapon~=input.weapon or self.action~=input.action or self.start~=input.start then
        self:clear()
        self.weapon,self.action,self.start=input.weapon,input.action,input.start
    end
    -- Own primary while secondary is held: manual or automatic primary must not
    -- prematurely discharge the charge. Keep secondary held through native recovery.
    local out={primary=false}
    local config=input.profile.actions[input.action]
    if not config then return out end
    if not finite(input.level) or input.level<0 or input.level>1
        or not finite(input.time_in_action) or not finite(input.now) then
        self:clear()
        error("Charge telemetry unavailable; retaining original input")
    end
    -- Replicated full charge can be just below 1 (e.g. 0.9999999404).
    -- Match the native action's reported cap instead of waiting for literal 1.
    local target=Charge.percent(input.target)/100
    if finite(input.max_charge) and input.max_charge>0 and input.max_charge<=1 then
        target=math.min(target,input.max_charge)
    end
    if input.level < target or input.time_in_action < config.chain_time then return out end
    if not self.sent_at or input.now < self.sent_at or input.now-self.sent_at >= config.retry then
        self.sent_at=input.now
        out.primary=true
    end
    return out
end
return Charge
