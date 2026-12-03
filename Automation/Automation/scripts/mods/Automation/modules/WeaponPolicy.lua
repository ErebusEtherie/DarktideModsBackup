-- Native weapon metadata, cached by template identity. No server stats are changed.
local Policy={}
local cache=setmetatable({},{__mode="k"})
function Policy.is_weapon_slot(slot)
    return slot=="slot_primary" or slot=="slot_secondary"
end
function Policy.weapon_equipped()
    local players=Managers and Managers.player
    local player=players and players:local_player_safe(1)
    local unit=player and player.player_unit
    local weapon=unit and ScriptUnit.has_extension(unit,"weapon_system")
    local inventory=weapon and weapon._inventory_component
    return Policy.is_weapon_slot(inventory and inventory.wielded_slot)
end
local function requires(rule,input,value)
    for _,step in ipairs(rule and rule.input_sequence or {}) do
        if step.input==input and step.value==value then return true end
        if step.hold_input==input and value==true then return true end
        for _,entry in ipairs(step.inputs or {}) do
            if entry.input==input and entry.value==value then return true end
        end
    end
    return false
end
Policy.requires=requires
function Policy.read(template)
    if not template then return {} end
    if cache[template] then return cache[template] end
    local p={primary_charge=false,secondary_charge=false,has_special=false,chains={}}
    local inputs=template.action_inputs or {}
    for _,action in pairs(template.actions or {}) do
        local kind=action.kind or ""
        local start=inputs[action.start_input]
        if requires(start,"weapon_extra_hold",true) or requires(start,"weapon_extra_pressed",true) then p.has_special=true end
        if type(action.start_input)=="string" then
            p.chains[action.start_input]=true
            if action.start_input:find("special_action",1,true) then p.has_special=true end
        end
        if kind:find("charge",1,true) and not kind:find("vent",1,true) then
            if requires(start,"action_one_hold",true) and kind=="charge_ammo" then p.primary_charge=true end
            if requires(start,"action_two_hold",true) then p.secondary_charge=true end
        end
        for name in pairs(action.allowed_chain_actions or {}) do
            p.chains[name]=true
            if requires(inputs[name],"weapon_extra_hold",true) or requires(inputs[name],"weapon_extra_pressed",true) then p.has_special=true end
            if type(name)=="string" and name:find("special_action",1,true) then p.has_special=true end
        end
    end
    p.inputs=inputs
    cache[template]=p
    return p
end
function Policy.melee_action(template,action)
    if action=="special_heavy" then action="heavy_attack" end
    if not template or not template.actions then return action end
    local p=Policy.read(template)
    if action=="special_action" or action=="special_invert" then
        if (template.name or ""):find("ogryn_powermaul_slabshield",1,true) then return "none" end
        if not p.has_special then return "none" end
    elseif action=="push" and not p.chains.push then return "none"
    elseif action=="push_attack" and not (p.chains.push_follow_up or p.chains.push_follow_up_early_release) then return "none"
    elseif action=="block" and not p.chains.block then return "none" end
    return action
end
return Policy
