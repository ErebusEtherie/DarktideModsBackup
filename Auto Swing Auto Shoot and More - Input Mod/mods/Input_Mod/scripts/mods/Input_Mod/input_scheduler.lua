-- Pure decision logic. The adapter supplies snapshots; this module uses no game API.
local Scheduler = {}
Scheduler.__index = Scheduler

function Scheduler.new()
    return setmetatable({swing = false, fire = true, phase = false, elapsed = 0,
        request = nil, request_age = 0, previous_special = false,
        previous_ability = false, weapon = nil, serial = 0}, Scheduler)
end

function Scheduler:clear()
    self.swing = false
    self.phase, self.elapsed = false, 0
    self.request, self.request_age = nil, 0
    self.request_tapped=false
    self.previous_special, self.previous_ability = false, false
    self.previous_blitz = false
    self.weapon = nil
end

function Scheduler:toggle_swing()
    self.swing = not self.swing
    self.phase, self.elapsed = false, 0
    return self.swing
end

function Scheduler:step(dt, input)
    local out = {primary = nil, priority = nil, block = false}
    if type(dt) ~= "number" or dt ~= dt or dt < 0 or dt > 0.5 or not input.valid then
        self:clear()
        return out
    end
    if self.weapon ~= nil and self.weapon ~= input.weapon then
        self:clear()
    end
    self.weapon = input.weapon
    local ability_edge = input.ability and not self.previous_ability
    local special_edge = input.special and not self.previous_special
    local blitz_edge = input.blitz and not self.previous_blitz
    self.previous_blitz = input.blitz == true
    self.previous_ability = input.ability == true
    self.previous_special = input.special == true
    if ability_edge then
        self.request_tapped=false
        self.request, self.request_age = "ability", 0
        self.serial = self.serial + 1
    elseif blitz_edge and self.request ~= "ability" then
        if not input.keep_blitz_swing then self.swing = false end
        self.request_tapped=false
        self.request, self.request_age = "blitz", 0
        self.serial = self.serial + 1
    elseif special_edge and self.request ~= "ability" and self.request ~= "blitz" then
        self.request_tapped=false
        self.request, self.request_age = "special", 0
        self.serial = self.serial + 1
    end
    if self.request and (input.acknowledged == self.request
        or (self.request == "ability" and input.protect_ability)) then
        self.request, self.request_age = nil, 0
    end
    if self.request then
        self.request_age = self.request_age + dt
        if self.request_age > 0.8 then
            self.request, self.request_age = nil, 0
        else
            local continue_fire = self.request == "ability" and input.continue_ability_fire == true
            if not continue_fire then out.primary = false end
            if not (input.protect_ability and self.request ~= "ability") then
                out.priority = self.request
                -- Combat ability templates have their own block-cancel input.
                -- Never manufacture that input while activating an ability.
                out.block = self.request ~= "ability" and input.can_block_cancel == true and not input.protected and not self.request_tapped
                if out.block then self.request_tapped=true end
            elseif input.needs_confirmation then
                out.primary = nil
            end
            -- Ability retries can coexist with physically held ranged fire.
            -- Keep its cadence; the native action handler owns firing locks.
            if not continue_fire then
                self.phase, self.elapsed = false, 0
                return out
            end
        end
    end
    if input.protected then
        -- A targeting ability may need the player's own attack to confirm it.
        if not input.needs_confirmation then out.primary = false end
        self.phase, self.elapsed = false, 0
        return out
    end
    if input.manual_secondary then
        self.phase, self.elapsed = false, 0
        return out
    end
    local repeating = (input.melee and self.swing and not input.primary)
        or (input.repeat_fire and self.fire and input.primary)
    if repeating and input.melee and not input.primary and input.swing_ready==false then
        self.phase, self.elapsed = false, 0
        out.primary=false
        return out
    end
    if not repeating then
        self.phase, self.elapsed = false, 0
        return out
    end
    -- Manual primary while auto swing is on remains available for heavy attacks.
    -- Never replay missed pulses after a long frame.
    self.elapsed = self.elapsed + dt
    if not self.phase and (input.melee or input.immediate_fire or self.elapsed >= 0.04) then
        self.phase, self.elapsed = true, 0
    elseif self.phase then
        self.phase, self.elapsed = false, 0
    end
    out.primary = self.phase
    return out
end

return Scheduler
