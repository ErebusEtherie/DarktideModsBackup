-- Reusable weapon snapshots. Observes input; never modifies it.
local Trace={}
local fields={"stage","weapon","action","start","raw_primary","raw_secondary","manual_fire",
 "level","max_charge","charge_time","target","peril","peril_state","peril_mode","auto_shoot","peril_enabled","auto_quell","heat","ammo",
 "ability_action","ability_pressed","ability_hold","ability_out","priority","protected","auto","primary_out","secondary","reload"}
function Trace.new(log)
 local self={requests=0,transitions=0}
 function self:sample(s)
  if type(s.now)~="number" or s.now~=s.now or math.abs(s.now)==math.huge then return end
  if s.weapon~=self.weapon then
   self.weapon=s.weapon;self.requests,self.transitions=0,0
   self.action,self.start=nil,nil
  end
  if s.action~=self.action or s.start~=self.start then
   self.transitions=self.transitions+1;self.action,self.start=s.action,s.start
  end
  if s.fire then self.requests=self.requests+1 end
  local ability_changed=s.ability_action~=self.ability_action or s.ability_pressed~=self.ability_pressed
   or s.ability_hold~=self.ability_hold or s.ability_out~=self.ability_out
  self.ability_action,self.ability_pressed,self.ability_hold,self.ability_out=s.ability_action,s.ability_pressed,s.ability_hold,s.ability_out
  if not s.held and not self.active and not ability_changed then return end
  if s.held then self.active=true end
  if not ability_changed and self.next_time and s.now<self.next_time and s.now>=self.last_time then return end
  self.last_time=s.now;self.next_time=s.now+1
  self.active=s.held
  local parts={string.format("[WEAPON_TRACE] t=%.3f",s.now)}
  for _,key in ipairs(fields) do parts[#parts+1]=key.."="..tostring(s[key]) end
  parts[#parts+1]="fire_requests="..self.requests
  parts[#parts+1]="transitions="..self.transitions
  log(table.concat(parts," "))
  self.requests,self.transitions=0,0
 end
 return self
end
return Trace
