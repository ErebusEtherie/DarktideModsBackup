-- Automation | Sicarius | TioKill
-- Acknowledged transitions: input requests never count as completed attacks.
local mod=get_mod("Automation")
local ROOT="Automation/scripts/mods/Automation/modules/"
local Graph=mod:io_dofile(ROOT.."NativeActionGraph")
local Timing=mod:io_dofile(ROOT.."ActionTiming")
local Policy=mod:io_dofile(ROOT.."WeaponPolicy")
local Machine={}
Machine.__index=Machine
local OWNED={action_one_hold=true,action_one_pressed=true,action_two_hold=true,action_two_pressed=true,
    weapon_extra_hold=true,weapon_extra_pressed=true,weapon_extra_release=true,quick_wield=true}
local function now()
    local state=Managers and Managers.state
    local extension=state and state.extension
    if extension and extension.latest_fixed_t then return extension:latest_fixed_t() end
    return Managers.time:time("gameplay")
end
local function committed(component,action,t,running)
    local ending=tonumber(action and action.damage_window_end)
    if not ending then return true end
    -- Native sweeps may finish early after exhausting their hit mass. Use only
    -- the current action object's state, never a stale unit-wide sweep flag.
    local sweep=running and running._action_settings==action and running._action_sweep_component
    if sweep then
        if sweep.sweep_state=="after_damage_window" then return true end
        if sweep.sweep_state=="before_damage_window" or sweep.sweep_state=="during_damage_window" then return false end
    end
    return Timing.elapsed(component,t)>=ending/math.max(0.01,tonumber(component.time_scale) or 1)
end
function Machine:new(context,store,diagnostics)
    return setmetatable({context=context,store=store,diagnostics=diagnostics,output={}},self)
end
function Machine:clear()
    self.steps=nil; self.request=nil; self.swap=nil; self.owner=nil; self.done=false
    self.sample=nil; self.sample_fixed=nil; self.last_time=nil; self.index=1
    for key in pairs(self.output) do self.output[key]=nil end
end
function Machine:status()
    local step=self.steps and self.steps[self.index or 1]
    return self.swap and "wield" or step and step.action or "idle"
end
function Machine:diagnostic_status()
    local request=self.request
    return self:status().." step="..tostring(self.index or 1).."/"..tostring(self.steps and #self.steps or 0)
        .." pending="..(request and (request.input.."->"..request.to) or "none")
end
function Machine:advance()
    self.index=self.index+1; self.request=nil; self.wait_since=nil
    if self.index>#self.steps then
        if self.repeat_at==0 then self.done=true else self.index=self.repeat_at end
    end
end
function Machine:slot_changed()
    -- Only the swap that this machine requested is allowed to survive a wield.
    if not self.swap then self:clear() end
    self.sample=nil
end
function Machine:_swap(t,component,action,running)
    local swap=self.swap
    if not swap then
        if not committed(component,action,t,running) then return end
        self.swap={origin=self.context.name,slot=self.context.slot,phase="out",since=t}
        swap=self.swap
    end
    if t-swap.since>3 then
        self.diagnostics:event("cycle","swap_timeout",tostring(swap.origin))
        self:clear(); return
    end
    if swap.phase=="out" and self.context.slot~=swap.slot then swap.phase="back"; swap.sent=nil end
    if swap.phase=="back" and self.context.slot==swap.slot then
        self.swap=nil; self:advance(); return
    end
    if not swap.sent then
        -- Do not inject this pulse until the native wield edge is open.
        local chain=action and action.allowed_chain_actions and action.allowed_chain_actions.wield
        if not action or Timing.chain_ready(chain,component,action,nil,t) then
            self.output.quick_wield=true; swap.sent=t
        end
    end
end
function Machine:_frame(service,physical)
    local t=now()
    local sample=service._last_time or t
    if self.sample==sample and self.sample_fixed==t then return end
    self.sample=sample; self.sample_fixed=t
    for key in pairs(self.output) do self.output[key]=nil end
    local held=physical(service,"action_one_hold") or physical(service,"action_one_pressed")
    local template,component,running,special=self.context:snapshot()
    if not held then self:clear(); self.sample=sample; self.sample_fixed=t; return end
    if self.last_time and t<self.last_time then self:clear(); self.sample=sample; self.sample_fixed=t end
    self.last_time=t
    if self.swap then
        for key in pairs(OWNED) do self.output[key]=false end
        local action=template and component and template.actions and template.actions[component.current_action_name]
        self:_swap(t,component or {},action,running)
        return
    end
    if self.context.type~="MELEE" or not template or not component then self:clear(); self.sample=sample; self.sample_fixed=t; return end
    if self.owner and self.owner~=template then self:clear(); self.sample=sample; self.sample_fixed=t end
    if not self.steps then
        self.steps,self.repeat_at=self.store:cycle(template.name)
        self.owner=template; self.index=1
        if #self.steps==0 then self.steps=nil; return end
    end
    for key in pairs(OWNED) do self.output[key]=false end
    if self.done then return end
    local current=component.current_action_name or "none"
    local action=template.actions and template.actions[current]
    local request=self.request
    local confirmed=false
    if request and Graph.acknowledges(template,request.from,request.input,current)
        and (current~=request.from or component.start_t~=request.start) then
        self.request=nil; self.wait_since=nil
        if request.terminal then
            if request.input=="block" then self.output.action_two_hold=true end
            self:advance()
            -- Attack release pulses are required by the native input hierarchy.
            -- Block already keeps that hierarchy open and can prepare its next
            -- step immediately without releasing the shield for a frame.
            if self.done or request.input~="block" then return end
            confirmed=true
        end
    elseif request and (current~=request.from or component.start_t~=request.start) then
        -- A native interruption invalidates the request, not the saved sequence.
        self.request=nil
    end
    local goal=Policy.melee_action(template,self.steps[self.index].action)
    if goal=="none" or (goal=="special_action" and special) or (goal=="special_invert" and not special) then self:advance(); return end
    if goal=="block" and action and action.kind=="block" then
        self.output.action_two_hold=true
        if not confirmed then self:advance() end
        return
    end
    if goal=="wield" then self:_swap(t,component,action,running); return end
    if action and not committed(component,action,t,running) then return end
    local edge,terminal=Graph.route(template,current,goal)
    if not edge then
        -- Block has no attack edge on several weapons: release its native stop
        -- input first, then start the next action from the native idle state.
        if action and action.stop_input then Graph.recipe(template,action.stop_input,0,true,self.output) end
        self.wait_since=self.wait_since or t
        if t-self.wait_since>3 then
            self.diagnostics:event("cycle","unsupported_transition",template.name..":"..goal)
            self:advance()
        end
        return
    end
    local eligible=not action or Timing.chain_ready(edge.chain,component,action,running,t)
    local elapsed=action and Timing.elapsed(component,t) or 0
    if action and action.kind=="block" then self.output.action_two_hold=true end
    -- These held inputs can finish a native input sequence and queue the action
    -- before its chain opens. Record intent before emitting them, so an early
    -- native acknowledgement cannot be mistaken for an unrelated interruption.
    if edge.input=="heavy_attack" or edge.input=="push_follow_up" then
        self.request=self.request or {input=edge.input,from=current,start=component.start_t,
            to=edge.to,terminal=terminal,since=t}
    end
    if edge.input=="heavy_attack" then
        eligible=eligible and Timing.heavy_ready(edge.chain,component,action or {},running,t,template)
        if not eligible then self.output.action_one_hold=true; return end
    elseif edge.input=="push_follow_up" then
        self.output.action_two_hold=true; self.output.action_one_hold=true
        eligible=eligible and elapsed>=Timing.minimum_hold(template,edge.input)+1/60
        if not eligible then return end
    elseif not eligible and not Timing.can_buffer(template,edge.input,edge.chain,component,action,running,t,goal) then return end
    local request=self.request
    local began=request and request.input==edge.input and request.since or t
    if Graph.recipe(template,edge.input,edge.input=="heavy_attack" and elapsed or t-began,true,self.output) then
        self.request=request or {input=edge.input,from=current,start=component.start_t,to=edge.to,
            terminal=terminal,since=t}
        self.wait_since=self.wait_since or t
        -- Native conditions may deny an unavailable special. Never trap the cycle.
        if goal:find("special",1,true) and t-self.wait_since>3 then
            self.diagnostics:event("cycle","special_unavailable",template.name)
            self:advance()
        end
    end
end
function Machine:input(service,name,value,physical)
    if not OWNED[name] then return value end
    self:_frame(service,physical)
    local override=self.output[name]
    if override~=nil then return override end
    return value
end
return Machine
