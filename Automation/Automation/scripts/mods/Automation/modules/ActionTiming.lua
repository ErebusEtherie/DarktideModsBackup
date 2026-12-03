-- Automation | Sicarius | TioKill
-- Timing follows the game's ActionHandler; input durations use unscaled time.
local Timing = {}

local function scalar(value, used_input)
    if type(value) == "table" then
        return value[used_input or ""] or value.default
    end
    return value
end

function Timing.elapsed(component, now)
    return math.max(0, now - (component.start_t or now))
end

function Timing.chain_ready(chain, component, settings, running_action, now)
    if type(chain) ~= "table" then return false end
    if not chain.action_name then
        for i = 1, #chain do
            if Timing.chain_ready(chain[i], component, settings, running_action, now) then return true end
        end
        return false
    end
    local used = running_action and running_action._used_input
    local first = scalar(chain.chain_time, used)
    local last = scalar(chain.chain_until, used)
    local scale = tonumber(component.time_scale) or 1
    if scale ~= scale or scale <= 0 or scale == math.huge then scale = 1 end
    local inverted_kinds = {
        overload_charge = true, overload_charge_position_finder = true,
        overload_charge_target_finder = true, overload_charge_weapon_special = true,
        overload_target_finder = true,
    }
    local inverted = inverted_kinds[settings.kind]
    local factor = scale < 1 and inverted and scale or 1 / scale
    first = type(first) == "number" and first * factor or nil
    last = type(last) == "number" and last * factor or nil
    local elapsed = Timing.elapsed(component, now)
    local ready = first == nil or elapsed >= first or (last ~= nil and elapsed <= last)
    local requirements = chain.running_action_state_requirement
    if requirements then
        local state = running_action and running_action:running_action_state(now, elapsed)
        ready = ready and state ~= nil and requirements[state] == true
    end
    return ready == true
end

function Timing.minimum_hold(template, input_name)
    local input = template and template.action_inputs and template.action_inputs[input_name]
    local sequence = input and input.input_sequence or {}
    local duration = 0
    for i = 1, #sequence do
        duration = duration + (tonumber(sequence[i].duration) or 0)
    end
    return duration
end

function Timing.heavy_ready(chain, component, settings, running_action, now, template)
    if not Timing.chain_ready(chain, component, settings, running_action, now) then return false end
    -- Never release inside the light attack window, including slow Ogryn weapons.
    return Timing.elapsed(component, now) >= Timing.minimum_hold(template, "heavy_attack") + 1 / 60
end

-- Queue heavy windup preparation only; early light/block/push inputs can change
-- the parser hierarchy or expire its short release windows.
-- Push/follow-up and special inputs retain their native hold/release sequencing.
function Timing.can_buffer(template,input,chain,component,settings,running,now,goal)
    if input~="start_attack" or goal~="heavy_attack" then return false end
    if type(chain)~="table" or not chain.action_name or chain.running_action_state_requirement then return false end
    local rule=template.action_inputs and template.action_inputs[input]
    local buffer=tonumber(rule and rule.buffer_time) or 0
    if buffer<=1/60 or buffer>1 then return false end
    return Timing.chain_ready(chain,component,settings,running,now+buffer-1/60)
end

return Timing
