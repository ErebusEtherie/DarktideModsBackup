-- Newly authored input sequencing. Native states decide acceptance and motion.
local Slide={}
local direction_keys={"move_forward","move_backward","move_left","move_right"}
Slide.__index=Slide
local function finite(n)
    return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge
end
local function setting(value,default,lo,hi)
    if not finite(value) then return default end
    return math.max(lo,math.min(hi,value))
end
function Slide.new() return setmetatable({},Slide) end
function Slide:clear()
    self.phase,self.sent,self.last_attempt,self.spent,self.owns_crouch=nil,nil,nil,nil,nil
    self.blocked_direction,self.stalled_since,self.converted_sprint=nil,nil,nil
    self.dodge_entry,self.tapped,self.last_tapped_entry=nil,nil,nil
    self.window_since,self.slide_started,self.slide_delay,self.slide_hold=nil,nil,nil,nil
end
function Slide:release(s)
    local owned=self.owns_crouch
    self.phase,self.sent=nil,nil
    if owned and s.crouched and not s.manual_crouch then
        return {crouching=false,crouch=false,hold_to_crouch=true}
    end
    self.owns_crouch=nil
end
function Slide:step(s)
    -- The game's unset cooldown sentinel is negative infinity.
    if not s.valid or not finite(s.now) or type(s.cooldown)~="number"
        or s.cooldown~=s.cooldown or s.cooldown==math.huge then self:clear();return nil end
    local raw=s.raw
    for _,key in ipairs(direction_keys) do
        if not finite(raw[key]) or raw[key]<0 or raw[key]>1 then self:clear();return nil end
    end
    local x=raw.move_right-raw.move_left
    local y=raw.move_forward-raw.move_backward
    local backward=y < -0.1
    local sideways=math.abs(x)>0.1 and math.abs(y)<=0.1
    -- Any forward input leaves native running/strafe behavior alone.
    -- Optional legacy gating reads native Sprint actions, supporting hold and toggle bindings.
    local chord=(not s.require_sprint or raw.sprinting or raw.sprint) and raw.move_forward<=0.1
        and ((s.backwards and backward) or (s.sideways and sideways))
    if not s.enabled or not chord or s.manual_crouch or raw.dodge or raw.jump or raw.jump_held then
        self.spent,self.last_attempt=nil,nil
        self.blocked_direction,self.stalled_since=nil,nil
        local release=self:release(s)
        if self.converted_sprint and raw.move_forward>0.1 and raw.sprinting
            and not raw.hold_to_sprint and not s.sprinting then
            release=release or {};release.sprint=true
        end
        self.converted_sprint=nil
        return release
    end
    if s.state~="walking" and s.state~="sprinting" and s.state~="dodging" and s.state~="sliding" then
        self.spent=nil
        return self:release(s)
    end
    local direction=(x>.1 and "R" or x<-.1 and "L" or "")..(backward and "B" or "")
    if self.blocked_direction and self.blocked_direction~=direction then
        self.blocked_direction,self.stalled_since,self.spent,self.last_attempt=nil,nil,nil,nil
    end
    if s.stop_obstruction then
        if not finite(s.speed) or not finite(s.wanted_speed) then
            return self:release(s)
        end
        if not self.blocked_direction and s.wanted_speed>=0.5 and s.speed<=0.1 then
            self.stalled_since=self.stalled_since or s.now
            if s.now-self.stalled_since>=0.15 then self.blocked_direction=direction end
        else
            self.stalled_since=nil
        end
        if self.blocked_direction==direction then return self:release(s) end
    else
        self.blocked_direction,self.stalled_since=nil,nil
    end
    -- Restore toggle-sprint only when an actual/native sprint request was converted.
    self.converted_sprint=raw.sprinting or raw.sprint
    local out={sprint=false,sprinting=false,hold_to_sprint=true}
    if self.phase=="request" and s.state=="dodging" then
        if finite(s.entered) and s.entered>=self.sent and s.entered<=s.now and s.now-self.sent<=0.5
            and s.entered~=self.last_tapped_entry then
            self.phase="dodge";self.dodge_entry=s.entered;self.tapped=false
        else
            self.phase=nil
        end
    end
    if self.phase=="dodge" and s.state=="sliding" then
        self.phase="slide";self.slide_started=s.now
    end
    if self.phase=="slide" and s.state=="sliding" then
        -- Only extend our own crouch hold; native motion and clearance still apply.
        local hold=s.now-self.slide_started<(self.slide_hold or 0)
        out.crouching=hold;out.crouch=false;out.hold_to_crouch=true
        return out
    end
    if self.phase=="dodge" and s.state=="dodging" then
        if s.entered~=self.dodge_entry then self.phase=nil;return out end
        if self.tapped then
            -- One input sample only, even if the game never transitions to slide.
            out.crouching=false;out.crouch=false;out.hold_to_crouch=true
            return out
        end
        local window=s.now-s.entered>0.2 or (finite(s.distance_left) and s.distance_left<0.3)
        if window then self.window_since=self.window_since or s.now else self.window_since=nil end
        local ready=window and s.now-self.window_since>=(self.slide_delay or 0)
        if ready and s.started_crouched==false and finite(s.distance_left) and s.distance_left>0
            and finite(s.speed) and finite(s.slide_speed) and s.speed>s.slide_speed then
            self.owns_crouch=true;self.tapped=true;self.last_tapped_entry=s.entered
            out.crouching=true;out.crouch=true;out.hold_to_crouch=true
        end
        return out
    end
    if self.phase=="dodge" or self.phase=="slide" then self.phase=nil end
    if self.owns_crouch then
        local release=self:release(s)
        if release then for k,v in pairs(release) do out[k]=v end;return out end
    end
    if self.phase=="request" then
        if s.now>=self.sent and s.now-self.sent<0.5 then return out end
        self.phase=nil
    end
    -- Never convert a manual dodge or a pre-existing sprint slide.
    if s.state~="walking" or s.sprinting or s.crouched then return out end
    if s.dodges_available~=true then return out end
    if s.now<s.cooldown or (s.repeat_held==false and self.spent) then return out end
    if self.last_attempt and s.now>=self.last_attempt and s.now-self.last_attempt<setting(s.slide_repeat_interval,.15,.15,2) then return out end
    local direction_settings=backward and "slide_backwards" or "slide_sideways"
    self.slide_delay=setting(s[direction_settings.."_delay"],0,0,.4)
    self.slide_hold=setting(s[direction_settings.."_hold"],0,0,1)
    self.window_since,self.slide_started=nil,nil
    out.dodge=true
    self.phase,self.sent,self.last_attempt,self.spent="request",s.now,s.now,true
    return out
end
return Slide
