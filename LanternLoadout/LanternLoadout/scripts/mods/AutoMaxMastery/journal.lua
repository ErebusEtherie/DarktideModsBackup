-- Only plain data is saved; promises, views and account tokens never enter settings.
local Journal = {}
local T = function(text) return text end
function Journal.localize(fn) T = fn end
local fields = { "pattern", "name", "mark", "account_id", "character_id", "offer_id",
    "caps", "spent", "owned", "seen", "order", "baseline", "bought", "sacrificed",
    "sacrifice_started", "initial_remaining", "observed_remaining", "mastery_level", "max_level",
    "events", "last_event", "pending_action", "verify_sacrifice", "phase", "mode", "completed",
    "finish_reason", "paused", "failed", "uncertain", "claimed", "wallet", "current_xp", "target_xp" }

local function copy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for key, item in pairs(value) do
        assert(type(key) == "string" or type(key) == "number", T("Invalid journal key"))
        assert(type(item) == "table" or type(item) == "string" or type(item) == "number" or type(item) == "boolean", T("Invalid journal value"))
        out[key] = copy(item)
    end
    return out
end

function Journal.capture(r, revision)
    local out = { version = 1, revision = revision }
    for _, key in ipairs(fields) do out[key] = copy(r[key]) end
    return out
end

function Journal.restore(value, Core)
    assert(type(value) == "table" and value.version == 1, T("Saved run format is unsupported."))
    local r = Core.new(value.pattern, value.caps)
    assert(type(value.account_id) == "string" and type(value.character_id) == "string", T("Saved run identity is missing."))
    assert(type(value.spent) == "table" and Core.finite(value.spent.credits) and Core.finite(value.spent.plasteel), T("Saved spending is invalid."))
    assert(type(value.owned) == "table" and type(value.order) == "table" and type(value.seen) == "table" and type(value.baseline) == "table", T("Saved purchase receipts are missing."))
    assert(Core.finite(value.bought) and Core.finite(value.sacrificed), T("Saved counts are invalid."))
    local ordered = {}
    for _, id in ipairs(value.order) do
        assert(type(id) == "string" and value.seen[id] and not value.baseline[id] and not ordered[id], T("Saved receipt ownership is invalid."))
        ordered[id] = true
    end
    assert(#value.order == value.bought, T("Saved purchase count does not match receipts."))
    for id, record in pairs(value.owned) do
        assert(ordered[id] and type(record) == "table" and type(record.upgraded) == "boolean", T("Saved weapon receipt is invalid."))
    end
    for _, key in ipairs(fields) do r[key] = copy(value[key]) end
    r.paused, r.finished = true, nil
    return r
end

function Journal.reconcile(r, snap)
    local a = r.pending_action
    if not a then return true end
    if a.kind == "upgrade" then
        local item = snap.items[a.id]
        if item and item.pattern == r.pattern and item.rarity == 2 and not item.protected and item.xp then
            if not a.spent_recorded then
                for currency, amount in pairs(a.cost) do r.spent[currency] = r.spent[currency] + amount end
            end
            r.owned[a.id].upgraded, r.owned[a.id].xp = true, item.xp
        else
            return false, T("The interrupted upgrade is unconfirmed. No operation will be repeated. Review this weapon at Hadron.")
        end
    elseif a.kind == "sacrifice" then
        for _, id in ipairs(a.ids) do
            if snap.items[id] then return false, T("The interrupted sacrifice is not fully confirmed. No weapons will be consumed again.") end
        end
        if snap.remaining > math.max(0, a.before - a.xp) then
            return false, T("The interrupted sacrifice has no matching mastery XP. Review it manually.")
        end
        for _, id in ipairs(a.ids) do
            if r.owned[id] then r.owned[id] = nil; r.sacrificed = r.sacrificed + 1 end
        end
        r.sacrifice_started, r.verify_sacrifice = true, nil
    elseif a.kind == "claim" then
        if snap.remaining ~= 0 or type(snap.mastery.claimed_level) ~= "number" or snap.mastery.claimed_level < r.max_level - 1 then
            return false, T("The interrupted reward claim is unconfirmed. Open Masteries to check it manually.")
        end
        r.claimed = true
    else
        return false, T("An interrupted purchase has no complete receipt. Review inventory manually; this run cannot resume.")
    end
    r.pending_action, r.uncertain, r.failed = nil, nil, nil
    return true
end

return Journal
