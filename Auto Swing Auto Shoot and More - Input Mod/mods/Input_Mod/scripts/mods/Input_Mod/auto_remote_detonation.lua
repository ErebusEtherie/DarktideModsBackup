-- Optional ordinary Blitz input for the Arbites Cyber-Mastiff's Remote Detonation.
-- Never writes ability state or sends a companion order directly.
local Remote = {}
Remote.__index = Remote

local allowed_states = {walking=true,sprinting=true,dodging=true,sliding=true,jumping=true,falling=true}
local conflicts = {
    "combat_ability_pressed","combat_ability_hold","weapon_extra_pressed","weapon_extra_hold",
    "action_one_pressed","action_one_hold","action_two_pressed","action_two_hold",
    "weapon_reload_pressed","weapon_reload_hold","interact_hold",
    "quick_wield","wield_scroll_up","wield_scroll_down","wield_1","wield_2",
    "wield_3","wield_3_gamepad","wield_4","wield_5",
}
local function finite(value)
    return type(value)=="number" and value==value and math.abs(value)<math.huge
end

function Remote.new() return setmetatable({},Remote) end
function Remote:clear()
    self.unit,self.owns_hold,self.next_press,self.handler,self.frame,self.edits=nil,false,nil,nil,nil,nil
end

function Remote:decide(handler,cache,index,enabled,busy)
    if not enabled then self:clear();return nil end
    local player=Managers.player and Managers.player:local_player_safe(1)
    if not player or handler._player~=player then self:clear();return nil end
    local unit=player.player_unit
    local mode=Managers.state and Managers.state.game_mode
    local mode_name=mode and mode:game_mode_name()
    local ui=Managers.ui
    if not unit or not HEALTH_ALIVE[unit] or not mode_name or mode_name=="hub"
        or mode_name=="hub_singleplay" or mode_name=="prologue_hub"
        or ui and (ui:has_active_view() or next(ui:inputs_in_use())~=nil) then
        self:clear();return nil
    end
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    local ability=ScriptUnit.has_extension(unit,"ability_system")
    local spawner=ScriptUnit.has_extension(unit,"companion_spawner_system")
    local companions=spawner and spawner:companion_units()
    local dog=companions and companions[1]
    local breed_data=dog and ALIVE[dog] and ScriptUnit.has_extension(dog,"unit_data_system")
    local breed=breed_data and breed_data:breed()
    if not data or not data:is_local_unit() or not ability or not dog or not breed
        or breed.name~="companion_dog" then self:clear();return nil end
    local equipped=ability:equipped_abilities()
    local blitz=equipped and equipped.grenade_ability
    local character=data:read_component("character_state")
    local disabled=data:read_component("disabled_character_state")
    local inventory=data:read_component("inventory")
    local session=Managers.state and Managers.state.game_session
    local step=session and session.fixed_time_step
    if not blitz or blitz.name~="adamant_whistle" or not character
        or not allowed_states[character.state_name] or not disabled or disabled.is_disabled
        or not inventory or (inventory.wielded_slot~="slot_primary"
        and inventory.wielded_slot~="slot_secondary" and inventory.wielded_slot~="slot_grenade_ability")
        or not finite(handler._frame) or not finite(step) or step<=0 then
        self:clear();return nil
    end
    local now=handler._frame*step
    if self.unit~=unit then self:clear() end
    self.unit=unit
    if self.handler==handler and self.frame==handler._frame then return self.edits end
    local lookup=handler._action_lookup
    local function held(name)
        local row=lookup[name] and cache[lookup[name]]
        return row and row[index]==true or false
    end
    for _,name in ipairs({"grenade_ability_pressed","grenade_ability_hold","grenade_ability_release"}) do
        local row=lookup[name] and cache[lookup[name]]
        if not row or type(row[index])~="boolean" or row[index] then
            self:clear();return nil -- physical Blitz input owns this action
        end
    end
    local edits
    if self.owns_hold then
        edits={grenade_ability_pressed=false,grenade_ability_hold=false,grenade_ability_release=true}
        self.owns_hold=false
    else
        local blocked=busy==true
        for _,name in ipairs(conflicts) do blocked=blocked or held(name) end
        local action=data:read_component("grenade_ability_action")
        local combat_action=data:read_component("combat_ability_action")
        blocked=blocked or action and action.current_action_name~="none"
            or combat_action and combat_action.current_action_name~="none"
        local charges=ability:remaining_ability_charges("grenade_ability")
        if not blocked and finite(charges) and charges>=2
            and ability:can_use_ability("grenade_ability")==true
            and (not self.next_press or now>=self.next_press) then
            edits={grenade_ability_pressed=true,grenade_ability_hold=true,grenade_ability_release=false}
            self.owns_hold=true
            self.next_press=now+0.75 -- retry only if native input did not spend a charge
        end
    end
    self.handler,self.frame,self.edits=handler,handler._frame,edits
    return edits
end

return Remote
