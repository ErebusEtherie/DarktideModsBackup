-- Presentation only; confirmed mastery and prepared inventory have separate bars.
local Status = {}
local T = function(text) return text end
function Status.localize(fn) T = fn end
function Status.number(value)
    if type(value) ~= "number" or value ~= value or value == math.huge then return "--" end
    return tostring(math.floor(math.max(0, value))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end
function Status.error(err, depth)
    depth = (depth or 0) + 1
    if depth > 5 then return T("The server returned an error. See the game log.") end
    if type(err) == "table" then
        local value = err.message or err.reason or err.description or err.error or err[1]
        if value then return Status.error(value, depth) end
        local code = err.code or err.status or err.status_code
        return code and string.format(T("Server error (%s). See the game log."), tostring(code))
            or T("The server returned an error. See the game log.")
    end
    return tostring(err):gsub("^.-:%d+: ", "")
end
function Status.key(keys)
    if type(keys) ~= "table" or #keys == 0 then return "/amm" end
    local names = {}
    for i = #keys, 1, -1 do names[#names + 1] = tostring(keys[i]):upper() end
    return table.concat(names, " + ")
end
function Status.event(r, text)
    r.last_event = text
    r.events = r.events or {}
    r.events[#r.events + 1] = text
    if #r.events > 12 then table.remove(r.events, 1) end
end
function Status.amounts(r)
    local green, grey, xp = 0, 0, 0
    for _, record in pairs(r.owned or {}) do
        if record.upgraded then green = green + 1; xp = xp + (record.xp or 0) else grey = grey + 1 end
    end
    return green, grey, xp
end
local function base(r)
    local n = Status.number
    local green, grey, pool = Status.amounts(r)
    local remaining = r.observed_remaining
    local target = r.target_xp
    local model = {
        title = T("AUTO MAX MASTERY"), name = r.name, mark = r.mark or "",
        mastery = r.mastery_level and string.format(T("Mastery %s / %s"), n(r.mastery_level), n(r.max_level)) or T("Reading mastery progress..."),
        xp = remaining and string.format(T("%s XP still needed  |  %s XP prepared"), n(remaining), n(pool)) or T("Reading XP requirements..."),
        ratio = target and target > 0 and math.min(1, (r.current_xp or 0) / target) or 0,
        prepared_ratio = remaining and remaining > 0 and math.min(1, pool / remaining) or 0,
        confirmed_label = T("Confirmed mastery XP"), prepared_label = T("Weapons prepared for remaining XP"),
        weapons = string.format(T("Bought %s / %s   Green %s   Grey %s   Sacrificed %s"), n(r.bought), n(r.caps.weapons), n(green), n(grey), n(r.sacrificed)),
        dockets = string.format(T("Dockets spent: %s   Budget remaining: %s"), n(r.spent.credits), n(r.caps.credits - r.spent.credits)),
        plasteel = string.format(T("Plasteel spent: %s   Budget remaining: %s"), n(r.spent.plasteel), n(r.caps.plasteel - r.spent.plasteel)),
        wallet = r.wallet and string.format(T("Account balance: %s Dockets / %s Plasteel"), n(r.wallet.credits), n(r.wallet.plasteel)) or T("Reading account balances..."),
        last_event = r.last_event or T("Existing weapons are protected."), history = table.concat(r.events or {}, "\n"),
    }
    return model, green, grey, pool
end
function Status.model(r, pending, now, hotkey)
    local n = Status.number
    local model, green, grey, pool = base(r)
    model.tone, model.stage = "running", T("Preparing weapons")
    if r.phase == "claim" or r.phase == "verify_claim" then model.stage = T("Confirming mastery and rewards")
    elseif r.sacrifice_started or r.verify_sacrifice then model.stage = T("Applying mastery XP") end
    model.detail = r.activity or T("Next step follows automatically.")
    if pending then
        model.detail = model.detail .. string.format(T(" | Waiting %ds"), math.floor(pending.age or 0))
        if (pending.age or 0) >= 8 then model.detail = model.detail .. T(" - response is taking longer than usual") end
    end
    model.estimate = T("Weapon count depends on the random rolls.")
    local remaining = r.observed_remaining
    if remaining == 0 then
        model.estimate = r.claimed and T("Maximum XP and level rewards confirmed.") or T("Maximum XP confirmed; checking level rewards.")
    elseif remaining and pool >= remaining then model.estimate = T("Enough weapons prepared. Next: sacrifice and verify XP.")
    elseif remaining and green > 0 and pool > 0 then
        model.estimate = string.format(T("About %s more weapons needed (estimate)."), n(math.ceil((remaining - pool) / (pool / green))))
    end
    model.button, model.secondary = T("Pause run"), T("Full details")
    if r.cancelled then
        model.tone, model.stage = "stopping", pending and pending.warned and T("Server response timed out") or T("Pausing after the current request")
        model.detail = r.cancelled .. T(" A submitted operation may still finish.")
        model.button, model.button_disabled = T("Waiting for server..."), true
    end
    if r.finished then
        model.tone = r.completed and "complete" or (r.failed and "error" or "stopped")
        model.stage = r.completed and T("Maximum mastery reached") or (r.failed and T("Run needs attention") or T("Run paused / stopped"))
        model.detail = r.finish_reason
        model.button = r.completed and T("Dismiss report") or T("Preview resume")
        model.button_disabled = false
        if not r.completed then model.estimate = T("Run receipts saved. Resume, prepare, or sacrifice via /amm.") end
    end
    if r.uncertain then model.estimate = T("Last operation is unconfirmed. Preview recovery; review inventory if blocked.") end
    model.footer = string.format(T("Elapsed %d:%02d | %s | /amm status for history"), math.floor((now - (r.started_at or now)) / 60), math.floor((now - (r.started_at or now)) % 60), hotkey)
    return model
end
function Status.preview(p, now, hotkey)
    local n = Status.number
    local model = base(p)
    model.tone, model.stage = "preview", p.loading and T("Reading preview - no spending") or T("Review before spending")
    model.detail = p.mode == "sacrifice" and T("Sacrifice only the recorded green weapons. This may give partial mastery XP.")
        or p.mode == "prepare" and T("Upgrade only the recorded grey weapon. Buy and sacrifice nothing.")
        or p.resuming and T("Resume recorded purchases with the original spending caps and confirmed spending.")
        or T("Buy grey, upgrade once to green, then sacrifice the new batch when it covers maximum mastery.")
    model.estimate = T("Waiting for current prices and mastery.")
    if p.bounds then
        local b = p.bounds
        model.estimate = string.format(T("Roll range: %s-%s weapons; %s-%s Dockets; %s-%s Plasteel. Estimate only."), n(b.low), n(b.high), n(b.low_credits), n(b.high_credits), n(b.low_plasteel), n(b.high_plasteel))
    end
    model.last_event = p.block_reason or (p.price and string.format(T("Grey price: %s Dockets. Next full purchase fits the budget."), n(p.price))) or model.last_event
    model.dockets = string.format(T("Docket cap: %s   Already spent: %s"), n(p.caps.credits), n(p.spent.credits))
    model.plasteel = string.format(T("Plasteel cap: %s   Already spent: %s"), n(p.caps.plasteel), n(p.spent.plasteel))
    model.footer = hotkey .. T(" or Start | Fresh checks precede every spend")
    model.button = p.invalidated and T("Refresh preview") or p.loading and T("Loading...") or p.block_reason and T("Refresh preview") or p.resuming and T("Resume run") or T("Start run")
    model.button_disabled = p.loading == true
    if p.expires and now > p.expires or p.invalidated then model.last_event = T("Selection, limits or preview age changed. Refresh before starting.") end
    model.secondary = T("Full details")
    return model
end
function Status.idle(caps, hotkey, saved)
    return { title = T("AUTO MAX MASTERY"), tone = "preview", name = T("Choose a weapon at Brunt's"), mark = "",
        stage = saved and T("Saved run available") or T("Ready when you are"),
        detail = saved and T("Select the saved weapon family and preview recovery. /amm abandon leaves all weapons in inventory and forgets the run.") or T("Select a weapon card and preview current mastery, costs and spending limits."),
        mastery = T("Buy > Upgrade once > Sacrifice"), xp = T("Only recorded purchases may be consumed."),
        confirmed_label = T("Confirmed mastery XP"), prepared_label = T("Weapons prepared for remaining XP"),
        estimate = T("No spending until a ready preview is started."), weapons = T("Caps are in Mod Options > Auto Max Mastery."),
        dockets = T("Docket cap: ") .. Status.number(caps.credits), plasteel = T("Plasteel cap: ") .. Status.number(caps.plasteel),
        wallet = "", last_event = T("Existing weapons are protected."), footer = hotkey .. T(" to preview | F7 to focus panel"),
        button = T("Preview selected weapon"), secondary = T("Full details"), ratio = 0, prepared_ratio = 0 }
end
function Status.text(m)
    local lines = {}
    for _, key in ipairs({ "name", "mark", "stage", "detail", "mastery", "xp", "weapons", "dockets", "plasteel", "wallet", "estimate", "footer", "history" }) do
        if m[key] and m[key] ~= "" then lines[#lines + 1] = m[key] end
    end
    return table.concat(lines, "\n")
end
return Status
