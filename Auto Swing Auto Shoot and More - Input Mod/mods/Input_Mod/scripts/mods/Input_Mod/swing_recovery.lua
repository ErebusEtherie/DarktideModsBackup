-- Remember only an existing swing across native reactions/temporary equipment.
local Recovery = {}
Recovery.__index = Recovery

function Recovery.new() return setmetatable({}, Recovery) end

function Recovery:clear()
    self.unit, self.weapon, self.until_time = nil, nil, nil
end

function Recovery:remember(unit, weapon, now, swing)
    if not swing or type(weapon) ~= "string" or type(now) ~= "number" then
        self:clear()
        return
    end
    self.unit, self.weapon, self.until_time = unit, weapon, now + 2
end

function Recovery:waiting(unit, slot, now, swing)
    if not swing or self.unit ~= unit or type(now) ~= "number"
        or not self.until_time or now > self.until_time or now < self.until_time - 2 then
        self:clear()
        return false
    end
    -- A different weapon slot is a real switch, never a recovery gap.
    return slot == self.weapon:match("^([^:]+):")
end

function Recovery.temporary(inventory, weapon)
    return inventory.wielded_slot == "slot_combat_ability"
        or (inventory.wielded_slot == "slot_pocketable_small"
            and weapon.template_name == "syringe_broker_pocketable")
end

return Recovery
