-- Automation | Sicarius | TioKill
-- Live native state, deliberately separate from cycle planning and persistence.
local Context={}
Context.__index=Context
function Context:new() return setmetatable({},self) end
function Context:refresh_weapon()
    local manager=Managers and Managers.player
    local player=manager and manager:local_player_safe(1)
    local unit=player and player.player_unit
    self.extension=unit and ScriptUnit.has_extension(unit,"weapon_system")
    self.data=unit and ScriptUnit.has_extension(unit,"unit_data_system")
    local inventory=self.extension and self.extension._inventory_component
    self.slot=inventory and inventory.wielded_slot
    local items=self.extension and self.extension._weapons
    self.weapon=items and items[self.slot]
    self.template=self.weapon and self.weapon.weapon_template
    self.name=self.template and self.template.name
    self.type=self.slot=="slot_primary" and "MELEE" or self.slot=="slot_secondary" and "RANGED" or nil
end
function Context:weapon_name() self:refresh_weapon(); return self.name end
function Context:weapon_type() self:refresh_weapon(); return self.type end
function Context:current_template() self:refresh_weapon(); return self.template end
function Context:get_equipped(kind)
    self:refresh_weapon()
    local slot=kind=="MELEE" and "slot_primary" or "slot_secondary"
    local weapon=self.extension and self.extension._weapons and self.extension._weapons[slot]
    return weapon and weapon.weapon_template and weapon.weapon_template.name
end
function Context:is_aiming()
    self:refresh_weapon()
    local alternate=self.data and self.data:read_component("alternate_fire")
    return alternate and alternate.is_active==true or false
end
function Context:snapshot()
    self:refresh_weapon()
    local component=self.data and self.data:read_component("weapon_action")
    local handlers=self.extension and self.extension._action_handler
    local registered=handlers and handlers._registered_components
    local native=registered and registered.weapon_action
    local slot=self.weapon and self.weapon.inventory_slot_component
    return self.template,component,native and native.running_action,slot and slot.special_active==true
end
return Context
