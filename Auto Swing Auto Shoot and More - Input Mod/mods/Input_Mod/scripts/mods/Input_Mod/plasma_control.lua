-- Requests ordinary inputs only; never changes heat, ammo, damage or actions.
local M={};M.__index=M
local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
function M.new()return setmetatable({},M)end
function M:clear()self.weapon=nil;self.cooling=nil;self.fired_action=nil;self.fired_start=nil end
function M.rate(template,stats)
 if not template or not finite(template.overheat_percent) or not finite(template.charge_duration)
  or template.charge_duration<=0 or not finite(template.full_charge_overheat_percent) then return nil end
 stats=stats or {}
 local multiplier=(stats.overheat_amount or 1)*(stats.overheat_over_time_amount or 1)
 if not finite(multiplier) or multiplier<0 then return nil end
 return math.max(template.overheat_percent/template.charge_duration,template.full_charge_overheat_percent)*multiplier
end
function M:step(s)
 if not s.enabled or not s.held or s.priority then self:clear();return nil end
 if self.weapon~=s.weapon then self:clear();self.weapon=s.weapon end
 if not finite(s.heat) or not finite(s.dt) or s.dt<0 then
  self:clear();error("Plasma heat telemetry unavailable; retaining original input")
 end
 if s.exploding then self.cooling=true;return "block" end
 if self.cooling then
  if s.heat>.90 then return "block" end
  self.cooling=nil;self.fired_action=nil;self.fired_start=nil
 end
 if s.heat>=.99 then self.cooling=true;return "block" end
 if not s.charging then self.fired_action=nil;self.fired_start=nil;return nil end
 if not finite(s.rate) or s.rate<0 or not finite(s.time) or not finite(s.chain_time) then
  self:clear();error("Plasma charge budget unavailable; retaining original input")
 end
 local margin=math.max(.01,s.rate*s.dt*4)
 local remaining=math.max(0,s.chain_time-s.time)
 -- If the legal shot window cannot be reached safely, release secondary now.
 if remaining>0 and s.heat+s.rate*remaining+margin>=.99 then self.cooling=true;return "block" end
 if s.heat+margin>=.99 then
  if remaining==0 and s.heat+s.rate*s.dt*2<.99 then
   if self.fired_action==s.action and self.fired_start==s.start then return "wait" end
   self.fired_action=s.action;self.fired_start=s.start
   return "fire"
  end
  self.cooling=true;return "block"
 end
 return nil
end
return M
