-- Read-only capability discovery from the equipped template, not a weapon-name list.
local Rules = {}
local function keyword(template, wanted)
    for _, value in ipairs(template.keywords or {}) do
        if value == wanted then return true end
    end
    return false
end
function Rules.inspect(template)
    local result = {melee=keyword(template,"melee"), ranged=keyword(template,"ranged"),
        special_inputs={}, special_actions={}, ability_inputs={combat_ability=true}, block_inputs={}, repeat_fire=false,
        retry_delay=0.5, hybrid=keyword(template,"grenadier_gauntlet")}
    for name, data in pairs(template.action_inputs or {}) do
        local sequence = data.input_sequence or {}
        local first = sequence[1]
        -- Release-driven follow-ups are also part of a manually started special.
        if first and first.input=="weapon_extra_hold" and first.value==false then
            result.special_inputs[name]=true
        end
        if first and first.value == true then
            if first.input == "weapon_extra_pressed" or first.input == "weapon_extra_hold" then
                result.special_inputs[name] = true
                result.retry_delay=math.max(result.retry_delay,(data.buffer_time or 0)+0.05)
            elseif first.input == "combat_ability_pressed" then
                result.ability_inputs[name] = true
            elseif first.input == "action_two_hold" then
                result.block_inputs[name] = true
            elseif first.input == "action_one_pressed" and not first.hold_input and #sequence == 1 then
                result.repeat_fire = result.ranged
            end
        end
    end
    for name, action in pairs(template.actions or {}) do
        if result.special_inputs[action.start_input] then result.special_actions[name]=true end
        for input, chain in pairs(action.allowed_chain_actions or {}) do
            if result.special_inputs[input] and type(chain.action_name)=="string" then
                result.special_actions[chain.action_name]=true
            end
        end
    end
    -- Some staff chains reuse a normal primary action after a special or vent.
    -- Protect those only when the observed raw special actually started them.
    for name in pairs(result.special_actions) do
        local action=template.actions[name]
        local entry=action and template.action_inputs[action.start_input]
        local first=entry and entry.input_sequence and entry.input_sequence[1]
        if first and (first.input=="action_one_pressed" or first.input=="action_one_hold") then
            result.special_actions[name]=nil
        end
    end
    return result
end
function Rules.can_tap_block(rules, action)
    if not rules.melee or not action or (action.kind ~= "windup" and action.kind ~= "sweep") then return false end
    -- A normal block tap: native buffering/chain rules determine acceptance.
    return next(rules.block_inputs)~=nil
end
return Rules
