-- Observe native buff lifetimes. Damage/finesse counters never grant immunity.
local FixedFrame=require("scripts/utilities/fixed_frame")
local State={}
State.__index=State
local function clock()
    local ok,t=pcall(FixedFrame.get_latest_fixed_time)
    if ok and type(t)=="number" and t==t and t<math.huge then return t end
    local manager=Managers and Managers.time
    if manager and manager:has_timer("gameplay") then return manager:time("gameplay") end
end
local function number_method(buff,method)
    local fn=buff[method]
    if type(fn)~="function" then return nil end
    local ok,value=pcall(fn,buff)
    if ok and type(value)=="number" and value==value and math.abs(value)<math.huge then return value end
end
local function inspect(self,buff,t)
    local kind=type(buff)
    if kind~="table" and kind~="userdata" then return end
    if buff._finished then return end
    local context=buff._template_context
    if context and type(context.stack_count)=="number" and context.stack_count<=0 then return end
    if type(buff.finished)=="function" then
        local ok,finished=pcall(buff.finished,buff)
        if ok and finished then return end
    end
    local template=buff._template
    if not template and type(buff.template)=="function" then
        local ok,value=pcall(buff.template,buff)
        if ok then template=value end
    end
    local name=template and template.name
    if name=="psyker_overcharge_stance" then
        self._building=true
    elseif name=="psyker_overcharge_stance_cool_off" or name=="psyker_overcharge_stance_infinite_casting" then
        local duration=number_method(buff,"duration")
        local start=number_method(buff,"start_time")
        start=start or tonumber(buff._start_time)
        if duration and duration>=0 and start and start==start and math.abs(start)<math.huge and t then
            self._finite=true
            self._remaining=math.max(self._remaining,duration+start-t,0)
            self._expiry=math.max(self._expiry,duration+start)
        else self._unknown=true end
    elseif name=="psyker_overcharge_stance_damage" or name=="psyker_overcharge_stance_finesse_damage" then
        self._bonus=true
    end
end
local function scan(self,buffs,t)
    if not buffs then return end
    for _,buff in pairs(buffs) do inspect(self,buff,t) end
end
function State:new() return setmetatable({},self) end
function State:clear()
    self._extension,self._time=nil,nil
    self.stage,self.remaining="none",nil
    self.expires_at=nil
end
function State:sample(extension)
    local t=clock()
    if t~=nil and self._extension==extension and self._time==t then return self.stage,self.remaining end
    self._extension,self._time=extension,t
    self._building,self._finite,self._unknown,self._bonus=false,false,false,false
    self._remaining=0
    self._expiry=-math.huge
    if extension then
        local indexed,active,components=extension._buffs_by_index,extension._buffs,extension._component_buffs
        scan(self,indexed,t)
        if active~=indexed then scan(self,active,t) end
        if components~=active and components~=indexed then scan(self,components,t) end
    end
    if self._building then self.stage,self.remaining="building",math.huge
    elseif self._unknown then self.stage,self.remaining="ending_unknown",nil
    elseif self._finite then self.stage,self.remaining="ending",self._remaining
    elseif self._bonus then self.stage,self.remaining="bonus_only",nil
    else self.stage,self.remaining="none",nil end
    self.expires_at=self.stage=="ending" and self._expiry or nil
    return self.stage,self.remaining
end
return State
