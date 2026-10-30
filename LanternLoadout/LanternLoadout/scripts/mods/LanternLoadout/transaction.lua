-- Sequential transaction runner. Dependency injection permits offline failure tests.
local M = {}
function M.quote(plan, core)
    local q = {character = plan.character, slot = plan.slot, selections = core.copy(plan.selections),
        nodes = plan.apply_talents and core.copy(plan.nodes) or {}, operations = {}, marks = {},
        stimm = plan.apply_talents and plan.specialization and core.copy(plan.specialization.node_tiers) or {}}
    for slot, change in pairs(plan.marks or {}) do q.marks[slot] = {gear_id = change.gear_id, id = change.id} end
    for _, op in ipairs(plan.operations) do
        if op.enabled then q.operations[#q.operations + 1] = {recipe = op.recipe, gear_id = op.gear_id,
            index = op.index, id = op.id, tier = op.tier, extra = core.copy(op.extra), costs = core.copy(op.costs)} end
    end
    return q
end
function M.run(plan, consent, A, Store, status)
    local C, P = A.Core, A.Promise
    assert(consent.overwrite and C.equal(consent.overwrite, M.quote(plan, C)), "Explicit confirmation of this target slot is required.")
    local operations = {}
    for _, op in ipairs(plan.operations) do if op.enabled then operations[#operations + 1] = op end end
    assert(#operations == 0 or (consent.spending and C.equal(consent.spending, M.quote(plan, C))), "Explicit spending consent for this exact quote is required.")
    assert(not plan.apply_talents or plan.talent_valid, "Talent tree is invalid or exceeds the available points.")
    -- The server refuses one item in two slots; stop before anything is spent.
    local final, seen = C.copy(plan.original and plan.original.loadout or {}), {}
    for slot, id in pairs(plan.selections or {}) do final[slot] = id end
    for slot, id in pairs(final) do
        assert(not seen[id], "One item would be equipped in two slots (" .. tostring(seen[id]) .. " and " .. slot .. "); nothing was changed. Review again.")
        seen[id] = slot
    end
    A.guard(plan)
    local expected, journal, snapshot_path = {}, {schema = 1, state = "preflight", completed = {}, pending = nil,
        quote = M.quote(plan, C)}, nil
    for _, selected in pairs(plan.items) do expected[selected.id] = A.fingerprint(selected.item) end
    local function record(state, pending)
        journal.state, journal.pending = state, pending
        if snapshot_path then Store.journal(snapshot_path, journal) end
        status(state, journal)
    end
    local function completed(label)
        journal.completed[#journal.completed + 1] = label
        record("verified: " .. label)
    end
    local function fresh()
        A.guard(plan)
        return P.all(A.inventory(plan.character, true), #operations > 0 and A.wallet(true) or P.resolved({})):next(function(r)
            A.guard(plan)
            for id, fingerprint in pairs(expected) do
                assert(r[1][id] and C.equal(A.fingerprint(r[1][id]), fingerprint), "Selected weapon changed or disappeared; review again.")
            end
            return r
        end)
    end
    -- Mark changes are free and come first, so crafting quotes are rechecked
    -- against the weapon as it will be equipped.
    local marks = {}
    for _, change in pairs(plan.marks or {}) do marks[#marks + 1] = change end
    table.sort(marks, function(a, b) return tostring(a.gear_id) < tostring(b.gear_id) end)
    local function mark_next(index)
        local change = marks[index]
        if not change then return P.resolved() end
        return fresh():next(function()
            record("changing mark " .. index .. "/" .. #marks, change.label)
            return A.switch_mark(plan, change)
        end):next(function()
            return A.inventory(plan.character, true)
        end):next(function(inv)
            local item = assert(inv[change.gear_id], "Weapon missing after the mark change; result uncertain.")
            assert(item.name == change.id, "The mark did not change; stop and check the weapon in Inventory.")
            expected[change.gear_id] = A.fingerprint(item)
            completed(change.label)
            return mark_next(index + 1)
        end)
    end
    local craft_next
    -- A purchase gives a new weapon: verify receipt, inventory and the exact
    -- Docket deduction, then equip that weapon in the planned slot.
    local function buy(index, op)
        local before_wallet, gear_id
        return fresh():next(function(r)
            assert(C.affordable(op.costs, r[2]), "Insufficient resources; transaction stopped before the purchase.")
            before_wallet = C.copy(r[2])
            record("buying " .. index .. "/" .. #operations, op.label)
            return A.purchase(plan, op)
        end):next(function(id)
            gear_id = id
            return P.all(A.inventory(plan.character, true), A.wallet(true))
        end):next(function(result)
            local inv, wallet = result[1], result[2]
            local item = assert(inv[gear_id], "Bought weapon is not in the inventory; result uncertain.")
            assert(item.name == op.id, "Brunt's Armoury delivered a different weapon; stopped. It stays in your inventory.")
            for currency, cost in pairs(op.costs) do
                assert(wallet[currency] == before_wallet[currency] - cost,
                    "Resource balance differs from the confirmed purchase: " .. currency .. ". Stop and inspect your wallet.")
            end
            local slot = op.extra.slot
            plan.selections[slot] = gear_id
            plan.items[slot] = {id = gear_id, item = item, display = A.describe and A.describe(item) or {name = op.id}, match_kind = "exact", bought = true}
            expected[gear_id] = A.fingerprint(item)
            completed(op.label)
            return craft_next(index + 1)
        end)
    end
    -- Blessing tiers bought with mastery points: no currency moves; verified by
    -- reading the Blessing Library again before the blessing is crafted.
    local function unlock(index, op)
        local item
        return fresh():next(function(r)
            item = assert(r[1][op.gear_id], "Weapon missing before the blessing unlock.")
            return A.resource_data(item)
        end):next(function(data)
            A.guard(plan)
            record("unlocking blessing " .. index .. "/" .. #operations, op.label)
            return A.unlock_blessing(op, data)
        end):next(function()
            return A.resource_data(item)
        end):next(function(data)
            assert(A.blessing_usable(data, op.id, op.tier), "The blessing tier is still locked after unlocking; stopped before crafting.")
            completed(op.label)
            return craft_next(index + 1)
        end)
    end
    craft_next = function(index)
        local op = operations[index]
        if not op then return P.resolved() end
        if op.recipe == "purchase" then return buy(index, op) end
        if op.recipe == "unlock_blessing" then return unlock(index, op) end
        local before_wallet
        return fresh():next(function(r)
            assert(C.affordable(op.costs, r[2]), "Insufficient resources; transaction stopped before the next spend.")
            before_wallet = C.copy(r[2])
            local item = r[1][op.gear_id]
            return P.all(A.resource_data(item), A.refresh_costs()):next(function(data)
                A.guard(plan)
                -- The adapter rechecks current unlocks and quotes; it cannot add operations.
                A.recheck_unlock(op, data[1])
                A.quote_again(op, item)
                record("crafting " .. index .. "/" .. #operations, op.label)
                return A.craft(op, item)
            end)
        end):next(function()
            return P.all(A.inventory(plan.character, true), A.wallet(true))
        end):next(function(result)
            local inv, wallet = result[1], result[2]
            local item = assert(inv[op.gear_id], "Crafted item missing; result uncertain.")
            if not A.verify_operation(op, item) then
                -- Name what Hadron actually did, so the next step is clear.
                local got = A.operation_result and A.operation_result(op, item)
                if got and got.id == op.id and got.tier and op.tier and got.tier < op.tier then
                    error("Hadron applied it at tier " .. got.tier .. " instead of " .. op.tier .. ". The weapon may need more Expertise for that tier: Empower it (up to 500) and review again. Nothing after this step was crafted.", 0)
                end
                error("The crafted result is not what was requested; nothing after this step was crafted. Check the weapon at Hadron, then review again.", 0)
            end
            -- Hadron works out the price itself, and it depends on the weapon's
            -- level, so it can come out below the quote; never above the approval.
            for currency, cost in pairs(op.costs) do
                local spent = (before_wallet[currency] or 0) - (wallet[currency] or 0)
                assert(spent <= cost, "Hadron charged " .. spent .. " " .. currency .. " instead of the approved " .. cost ..
                    ". Stopped before anything else was spent; check your wallet.")
            end
            for currency, amount in pairs(before_wallet) do
                assert(op.costs[currency] or (wallet[currency] or 0) >= amount,
                    "Hadron also took " .. currency .. ", which wasn't part of the approved cost. Stopped; check your wallet.")
            end
            expected[op.gear_id] = A.fingerprint(item)
            completed(op.label)
            return craft_next(index + 1)
        end)
    end
    record("checking current loadout")
    return fresh():next(function()
        return A.fetch_profile(plan.character)
    end):next(function(profile)
        A.guard(plan)
        for slot, id in pairs(plan.original.loadout) do
            assert(profile.loadout[slot] and profile.loadout[slot].gear_id == id, "Equipment changed after review.")
        end
        assert(C.equal(profile.selected_nodes or {}, plan.original.nodes), "Talents changed after review.")
        local original_marks = {}
        for _, change in ipairs(marks) do
            local selected
            for _, entry in pairs(plan.items) do if entry.id == change.gear_id then selected = entry end end
            original_marks[change.gear_id] = selected and selected.item.name
        end
        snapshot_path = Store.snapshot({schema = 1, character = plan.character, slot = plan.slot,
            class = plan.build.class, version = plan.version, preset = C.copy(plan.preset),
            loadout = C.copy(plan.original.loadout), nodes = C.copy(plan.original.nodes), marks = original_marks})
        journal.snapshot = snapshot_path
        record("snapshot saved")
        return mark_next(1)
    end):next(function()
        return craft_next(1)
    end):next(function()
        A.guard(plan)
        if next(plan.selections) then record("equipping weapons", "equipment request"); return A.equip(plan) end
        return P.resolved()
    end):next(function()
        if next(plan.selections) then completed("equipment request acknowledged") end
        A.guard(plan)
        if plan.apply_talents then record("applying talents", "talent request") end
        return A.talents(plan)
    end):next(function()
        if plan.apply_talents then completed("talent request acknowledged") end
        record("verifying backend loadout")
        return A.verify_loadout(plan)
    end):next(function(profile)
        A.save_preset(plan, profile)
        completed("selected preset updated; game save queued after backend verification")
        record("complete")
        return {ok = true, journal = journal, snapshot = snapshot_path}
    end):catch(function(err)
        journal.error = C.error_message(err)
        -- Preserve the original error even if the disk becomes unavailable.
        pcall(record, "stopped / partial or uncertain result", journal.pending)
        return {ok = false, journal = journal, snapshot = snapshot_path, error = journal.error}
    end)
end
return M
