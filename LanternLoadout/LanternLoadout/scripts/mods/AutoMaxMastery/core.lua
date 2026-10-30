-- Pure decision logic. No game globals, requests or inventory mutations.
local Core = {}
local T = function(text) return text end
function Core.localize(fn) T = fn end

local function finite(n)
    return type(n) == "number" and n == n and n >= 0 and n < math.huge
end
Core.finite = finite

local function stop(reason)
    return { kind = "stop", reason = reason }
end

function Core.costs(list)
    if type(list) ~= "table" or #list == 0 then
        return nil, T("Upgrade prices are unavailable.")
    end
    local out = { credits = 0, plasteel = 0 }
    for _, cost in ipairs(list) do
        if not finite(cost.amount) then
            return nil, T("Unexpected crafting currency or price; stopped.")
        end
        -- Some cost tables retain a zero Diamantine entry for grey-to-green.
        if cost.type == "diamantine" and cost.amount == 0 then
            -- No budget and no spending are authorized for Diamantine.
        elseif out[cost.type] ~= nil then
            out[cost.type] = out[cost.type] + cost.amount
        else
            return nil, T("Unexpected crafting currency or price; stopped.")
        end
    end
    return out
end

function Core.affordable(run, wallet, costs)
    for _, currency in ipairs({ "credits", "plasteel" }) do
        local amount = costs[currency] or 0
        if not finite(amount) or not finite(wallet[currency]) then
            return false, T("Wallet or price is unavailable.")
        end
        if run.spent[currency] + amount > run.caps[currency] then
            return false, currency .. T(" spending cap reached.")
        end
        if wallet[currency] < amount then
            return false, T("Not enough ") .. currency .. "."
        end
    end
    return true
end

function Core.new(pattern, caps)
    assert(type(pattern) == "string" and pattern ~= "", T("Missing weapon family"))
    assert(finite(caps.credits) and finite(caps.plasteel) and finite(caps.weapons), T("Invalid caps"))
    return {
        pattern = pattern, caps = caps, spent = { credits = 0, plasteel = 0 },
        owned = {}, seen = {}, order = {}, baseline = nil, bought = 0, sacrificed = 0,
        sacrifice_started = false,
    }
end

function Core.xp(expertise, multiplier, settings)
    if not finite(expertise) or not finite(multiplier) or multiplier == 0 then
        return nil
    end
    -- These defaults and the spelling of sacrifice_muiltiplier match Hadron's UI.
    local minimum = settings.minimumExpertiseLevel or 0
    local base = settings.baseReward or 25
    local per_level = settings.masteryXpPerExpertiseLevel or 30
    local bonus = settings.sacrifice_muiltiplier or 6
    if not finite(minimum) or not finite(base) or not finite(per_level) or not finite(bonus)
        or expertise < minimum then
        return nil
    end
    local value = (base + ((expertise - minimum) / multiplier + 1) * per_level) * bonus
    return finite(value) and value > 0 and math.floor(value) or nil
end

function Core.plan(run, snapshot)
    if run.cancelled then return stop(run.cancelled) end
    if not snapshot or not finite(snapshot.remaining) or type(snapshot.items) ~= "table" then
        return stop(T("Inventory or mastery data is unavailable."))
    end
    if not run.baseline then
        run.baseline = {}
        for id in pairs(snapshot.items) do run.baseline[id] = true end
    end
    if snapshot.remaining == 0 then return { kind = "complete" } end
    local total_xp, green = 0, {}
    local grey
    for _, id in ipairs(run.order) do
        local record = run.owned[id]
        if record then
            local item = snapshot.items[id]
            if run.baseline[id] or not item or item.id ~= id or item.pattern ~= run.pattern then
                return stop(T("A run weapon is missing or changed. No further weapons will be consumed."))
            end
            if item.protected then return stop(T("A run weapon is equipped, favorited or uncraftable.")) end
            if record.upgraded then
                if item.rarity ~= 2 or not finite(item.xp) or item.xp <= 0 then
                    return stop(T("A run weapon has unexpected rarity or sacrifice XP."))
                end
                total_xp = total_xp + item.xp
                green[#green + 1] = id
            elseif item.rarity == 1 and not grey then
                grey = item
            else
                return stop(T("A purchased weapon changed outside this run."))
            end
        end
    end
    run.pool_xp = total_xp
    run.remaining = snapshot.remaining
    if grey then
        if run.mode == "sacrifice" then return stop(T("Finish the grey weapon first with /amm prepare.")) end
        local cost, err = Core.costs(grey.costs)
        if not cost then return stop(err) end
        local ok, reason = Core.affordable(run, snapshot.wallet, cost)
        if not ok then return stop(reason) end
        return { kind = "upgrade", id = grey.id, cost = cost, raw_costs = grey.costs }
    end
    if run.mode == "prepare" then return stop(T("Known run weapons are prepared. Preview resume or /amm sacrifice next.")) end
    if total_xp >= snapshot.remaining or (run.mode == "sacrifice" and #green > 0) then
        local ids, xp = {}, 0
        for _, id in ipairs(green) do
            ids[#ids + 1] = id
            xp = xp + snapshot.items[id].xp
            -- Native service has overlapping batches at 40+; stay below that boundary.
            if xp >= snapshot.remaining or #ids == 39 then break end
        end
        return { kind = "sacrifice", ids = ids, before = snapshot.remaining, xp = xp }
    end
    if run.mode == "sacrifice" then return stop(T("Known run weapons have been sacrificed. Mastery XP was checked.")) end
    if run.sacrifice_started then
        return stop(T("Server XP differs from the preview. Remaining mastery XP: ") .. snapshot.remaining .. ".")
    end
    if run.bought >= run.caps.weapons then return stop(T("Weapon purchase cap reached.")) end
    if not finite(snapshot.price) or snapshot.price <= 0 then return stop(T("Brunt's offer is unavailable.")) end
    local reserve = snapshot.reserve
    if not reserve then return stop(T("Upgrade allowance is unavailable.")) end
    local full_cost = { credits = snapshot.price + (reserve.credits or 0), plasteel = reserve.plasteel or 0 }
    local ok, reason = Core.affordable(run, snapshot.wallet, full_cost)
    if not ok then return stop(reason) end
    return { kind = "buy", cost = { credits = snapshot.price, plasteel = 0 } }
end

function Core.record_purchase(run, id)
    if type(id) ~= "string" or id == "" or not run.baseline or run.baseline[id] or run.seen[id] then
        error(T("Purchase did not return a unique new weapon ID."))
    end
    -- Never rediscover ownership by inventory difference, name, rarity or timestamp.
    run.owned[id] = { upgraded = false }
    run.seen[id] = true
    run.order[#run.order + 1] = id
    run.bought = run.bought + 1
end

function Core.record_sacrifice(run, ids, result)
    local confirmed = {}
    if type(result) ~= "table" or type(result.gear_ids) ~= "table" then
        error(T("Sacrifice response is missing. Check inventory before restarting."))
    end
    for _, id in ipairs(result.gear_ids) do
        if confirmed[id] then error(T("Duplicate sacrifice acknowledgement.")) end
        confirmed[id] = true
    end
    for _, id in ipairs(ids) do
        if not confirmed[id] then error(T("Server did not confirm every sacrifice. Check inventory before restarting.")) end
    end
    if #result.gear_ids ~= #ids then error(T("Unexpected sacrifice acknowledgement.")) end
    for _, id in ipairs(ids) do
        run.owned[id] = nil
        run.sacrificed = run.sacrificed + 1
    end
    run.sacrifice_started = true
end

return Core
