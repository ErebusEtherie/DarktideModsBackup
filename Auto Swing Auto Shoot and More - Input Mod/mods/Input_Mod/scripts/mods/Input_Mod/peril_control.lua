-- Native input requests only. No peril values or game actions are changed.
local Peril = {}
Peril.__index = Peril
local function finite(n)
    return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge
end
function Peril.inspect(template)
    for _,action in pairs(template.actions or {}) do
        local entry=(template.action_inputs or {})[action.start_input]
        local seq=entry and entry.input_sequence
        local first=seq and seq[1]
        if action.kind=="vent_warp_charge" and first and #seq==1
            and first.input=="weapon_reload_hold" and first.value==true then return true end
    end
    return false
end
function Peril.new() return setmetatable({},Peril) end
function Peril.charge_budget(template,buffs,window,dt)
    local amount=template and template.warp_charge_percent
    local duration=template and template.charge_duration
    local full=template and template.full_charge_warp_charge_percent
    local start=template and (template.start_warp_charge_percent or 0)
    local multiplier=buffs and buffs.warp_charge_amount or 1
    local over_time=buffs and buffs.warp_charge_over_time_amount or 1
    if not finite(amount) or amount<0 or not finite(duration) or duration<=0
        or not finite(full) or full<0 or not finite(start) or start<0
        or not finite(multiplier) or multiplier<0 or not finite(over_time) or over_time<0
        or not finite(window) or window<0 or not finite(dt) or dt<=0 then return nil end
    local rate=math.max(amount/duration,full)*multiplier*over_time
    -- Leave enough room to get to the NEXT legal firing window. A fixed tiny
    -- reduction can otherwise trap a fast-peril staff in charge/quell cycles.
    return {rate=rate,resume=math.max(0,math.min(.97,.99-rate*(window+2*dt)-start*multiplier*over_time))}
end
function Peril:clear()
    self.weapon,self.phase,self.action,self.start,self.since,self.previous,self.resume=nil,nil,nil,nil,nil,nil,nil
    self.extra_since=nil
end
function Peril:step(s)
    if not s.enabled or s.priority or not s.held then self:clear();return nil end
    if self.weapon~=s.weapon then self:clear();self.weapon=s.weapon end
    if not finite(s.peril) or s.peril<0 or s.peril>1 or not finite(s.now) then
        self.phase="blocked"
        return "blocked"
    end
    if s.exploding then self.phase="blocked";return "blocked" end
    -- Invalid telemetry / an actual explosion still require manual intervention.
    -- An unaccepted quell input is retried separately below; it must not latch.
    if self.phase=="blocked" then return "blocked" end
    local previous=self.previous
    local rise=previous and math.max(0,s.peril-previous) or 0
    self.previous=s.peril
    if self.phase=="quell_rearm" then
        self.phase="quell";self.since=s.now
        return s.auto_quell==false and "hold" or "quell"
    end
    if self.phase=="quell" then
        if s.peril<=(self.resume or .97) then
            local extra=finite(s.extra_quell) and math.max(0,math.min(3,s.extra_quell)) or 0
            self.extra_since=self.extra_since or s.now
            if s.auto_quell~=false and s.peril>0 and s.now>=self.extra_since and s.now-self.extra_since<extra then
                return "quell"
            end
            self.phase=nil;self.extra_since=nil;return "release"
        end
        if s.auto_quell==false then return "hold" end
        -- Progress resets the watchdog: a slow but successful quell must continue.
        if previous and s.peril<previous-.00001 then self.since=s.now end
        if s.now<self.since or s.now-self.since>=2 then
            self.phase="quell_rearm";self.since=s.now
            return "release"
        end
        return "quell"
    end
    if self.phase=="firing" then
        -- Wait for an observed action transition, not an assumed successful shot.
        -- A missed shot request is abandoned before any automatic retry.
        if s.action~=self.action or s.start~=self.start or s.peril>=1
            or s.now<self.since or s.now-self.since>=0.2 then
            self.phase="quell";self.since=s.now;return s.auto_quell==false and "hold" or "quell"
        end
        return "wait"
    end
    local threshold=finite(s.threshold) and s.threshold or .99
    if s.peril>=threshold or s.peril+rise>=threshold then
        self.extra_since=nil
        self.resume=s.resume or .97
        if s.can_fire and s.peril<1 then
            self.phase="firing";self.action=s.action;self.start=s.start;self.since=s.now
            return "fire"
        end
        self.phase="quell";self.since=s.now;return s.auto_quell==false and "hold" or "quell"
    end
    return nil
end
return Peril
