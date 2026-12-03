-- Automation | Sicarius | TioKill
-- One physical press creates one consumable intent. Never retry a Blitz press.
local Throws = {}
Throws.__index = Throws

function Throws:new(mod)
    return setmetatable({mod = mod, down = false, accepted_at = -math.huge, sample_t = nil, value = false}, self)
end

function Throws:clear()
    self.down = false
    self.accepted_at = -math.huge
    self.sample_t = nil
    self.value = false
end

function Throws:filter(raw_pressed, raw_held, t, knife)
    if self.sample_t == t then return self.value end
    self.sample_t = t
    local mode = self.mod:get(knife and "knife_mode" or "grenade_mode") or "single"
    local held = raw_held == true or raw_pressed == true
    local edge = raw_pressed == true and not self.down
    local delay = tonumber(self.mod:get("throw_repeat_delay")) or 0.6
    if delay ~= delay then delay = 0.6 end
    delay = math.max(0.3, math.min(2, delay))
    self.value = mode == "vanilla" and raw_pressed == true
        or edge
        or (mode == "repeat_held" and held and t - self.accepted_at >= delay)
    self.down = held
    if self.value then self.accepted_at = t end
    return self.value
end

return Throws
