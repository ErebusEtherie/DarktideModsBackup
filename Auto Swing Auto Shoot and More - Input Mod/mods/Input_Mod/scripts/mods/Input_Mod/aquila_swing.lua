-- Recognize the Aquila deployment while the game temporarily owns input.
local AquilaSwing = {}
AquilaSwing.__index = AquilaSwing

function AquilaSwing.new()
    return setmetatable({}, AquilaSwing)
end

function AquilaSwing:clear()
    self.unit, self.until_time = nil, nil
end

function AquilaSwing.temporary(unit, data)
    local extension = ScriptUnit.has_extension(unit, "ability_system")
    local equipped = extension and extension:equipped_abilities()
    local ability = equipped and equipped.combat_ability
    if not ability or ability.name ~= "adamant_area_buff_drone" then return false end

    local inventory = data:read_component("inventory")
    if inventory and inventory.wielded_slot == "slot_combat_ability" then return true end

    local action = data:read_component("combat_ability_action")
    return action and action.current_action_name ~= "none" or false
end

function AquilaSwing:preserve(unit, data, now, swing)
    if not swing or type(now) ~= "number" then self:clear(); return false end
    if AquilaSwing.temporary(unit, data) then
        -- Covers a short native state gap after the placement action ends.
        self.unit, self.until_time = unit, now + 2
        return true
    end
    if self.unit == unit and self.until_time and now <= self.until_time then return true end
    self:clear()
    return false
end

return AquilaSwing
