local mod = get_mod("AutoMaxMastery")
local Core = mod:io_dofile("LanternLoadout/scripts/mods/AutoMaxMastery/core")
local Status = mod:io_dofile("LanternLoadout/scripts/mods/AutoMaxMastery/status")
local Panel = mod:io_dofile("LanternLoadout/scripts/mods/AutoMaxMastery/panel")
local Journal = mod:io_dofile("LanternLoadout/scripts/mods/AutoMaxMastery/journal")
local text_keys = mod:io_dofile("LanternLoadout/scripts/mods/AutoMaxMastery/text_keys")
local dmf = get_mod("DMF")
local function T(text)
    -- localize() formats immediately. These templates are formatted by their caller.
    local key = text_keys[text]
    return key and dmf.quick_localize(mod, key) or text
end
Core.localize(T)
Journal.localize(T)
Status.localize(T)
local Promise = require("scripts/foundation/utilities/promise")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local Mastery = require("scripts/utilities/mastery")
local Crafting = require("scripts/settings/item/crafting_mechanicus_settings")
local Unlocks = require("scripts/settings/weapon_unlock/weapon_unlock_settings")

local session = mod:persistent_table("request_lock", {})
local run, preview
local enabled = true
local elapsed = 0
local TIMEOUT = 45
local saved = mod:get("run_journal")
local revision = type(saved) == "table" and saved.revision or 0
local own_request = false
local cached_model, cached_at = nil, -1
local panel_focused = false
local display = {}
local function read_display_settings()
    display.show = mod:get("show_progress_panel") ~= false
    display.x = mod:get("panel_x") or 1280
    display.y = mod:get("panel_y") or 100
    display.scale = mod:get("panel_scale") or 1
    display.compact = mod:get("compact_panel") == true
end
read_display_settings()
local function dirty() cached_model = nil end
local function settings()
    return { credits = math.floor(mod:get("docket_cap") or 500000),
        plasteel = math.floor(mod:get("plasteel_cap") or 10000),
        weapons = math.floor(mod:get("weapon_cap") or 60) }
end
local function save(r)
    revision = revision + 1
    local data = Journal.capture(r, revision)
    mod:set("run_journal", data)
    local dmf = get_mod("DMF")
    assert(dmf and dmf.save_unsaved_settings_to_file, T("Run journal cannot be saved. No further operations will be sent."))
    dmf.save_unsaved_settings_to_file()
    -- DMF catches set_user_setting errors internally; check the committed settings too.
    local committed = Application.user_setting("mods_settings")
    assert(committed and committed.AutoMaxMastery and committed.AutoMaxMastery.run_journal
        and committed.AutoMaxMastery.run_journal.revision == revision, T("Run journal save was not confirmed. No further operations will be sent."))
    saved = data
end

local function hotkey() return Status.key(mod:get("toggle_run")) end

local function tell(message)
    mod:echo(message)
    if Managers.event then
        Managers.event:trigger("event_add_notification_message", "default", T("Auto Max Mastery: ") .. message)
    end
end

local function player()
    return Managers.player and Managers.player:local_player(1)
end

local function brunt()
    return Managers.ui and Managers.ui:view_instance("credits_goods_vendor_view")
end

local function hide_panel()
    local view = brunt()
    local widget = view and view._widgets_by_name and view._widgets_by_name.amm_progress_panel
    if widget then widget.visible = false end
end

local function context_ok(r)
    local p = player()
    local game_mode = Managers.state and Managers.state.game_mode
    if not (enabled and game_mode and game_mode:game_mode_name() == "hub"
        and p and p:character_id() == r.character_id) then return false end
    -- Runs started by weapon family (Lantern Loadout, /amm family) need no vendor screen;
    -- the offer is read from Brunt's catalogue and every safety check still applies.
    if r.headless then return true end
    return brunt() == r.view and r.view and not r.view._destroyed
        and Managers.ui:view_active("credits_goods_vendor_view")
end

local function summary(r)
    local kept = 0
    for _ in pairs(r.owned) do kept = kept + 1 end
    return string.format(T("Bought %d; sacrificed %d; kept %d. Confirmed spending: %d Dockets, %d Plasteel."),
        r.bought, r.sacrificed, kept, r.spent.credits, r.spent.plasteel)
end

local function finish(r, message)
    if run ~= r then return end
    run = nil
    preview = nil
    r.finished, r.finish_reason = true, message
    r.paused = not r.completed
    if r.baseline then
        local ok, err = pcall(save, r)
        if not ok then r.failed = true; r.finish_reason = message .. " " .. Status.error(err); session.uncertain = true end
    end
    dirty()
    session.last_report = Status.model(r, nil, elapsed, hotkey())
    session.last_summary = message .. " " .. summary(r)
    tell(session.last_summary)
    if mod.run_finished_listener then
        pcall(mod.run_finished_listener, { pattern = r.pattern, completed = r.completed == true, message = message })
    end
    if context_ok(r) then
        pcall(function() r.view:_update_wallets() end)
    end
end

local function fail(r, reason, uncertain)
    reason = Status.error(reason)
    if r.kind == "preview" then
        r.loading, r.retry, r.block_reason = false, nil, reason
        dirty(); tell(reason); return
    end
    r.cancelled, r.failed = reason, true
    if uncertain then
        session.uncertain, r.uncertain = true, true
        reason = reason .. T(" The last operation may have completed. Preview recovery before resuming; unresolved purchases require manual review.")
    end
    mod:error("%s", reason)
    finish(r, reason)
end

-- A mutation is never retried, even when its response rejects or times out.
local function active(r) return run == r or preview == r end
local request
request = function(r, label, mutation, start_request, receive, attempt)
    if not active(r) or r.cancelled then return end
    if session.pending then return fail(r, T("Another request is still pending."), true) end
    local ticket = { label = label, age = 0, mutation = mutation }
    session.pending, r.activity = ticket, label
    dirty()
    local function rejected(err)
        if session.pending == ticket then session.pending = nil end
        if not active(r) then return end
        if not mutation and not r.cancelled and context_ok(r) and (attempt or 0) < 2 then
            local delay = 2 ^ ((attempt or 0) + 1)
            Status.event(r, string.format(T("Read failed; retrying in %ds: %s"), delay, Status.error(err)))
            r.retry = { at = elapsed + delay, call = function()
                request(r, label, false, start_request, receive, (attempt or 0) + 1)
            end }
            dirty(); return
        end
        fail(r, label .. T(" failed: ") .. Status.error(err), mutation)
    end
    own_request = true
    local ok, promise = pcall(start_request)
    own_request = false
    if not ok or not promise or type(promise.next) ~= "function" then
        return rejected(ok and T("No request handle returned") or promise)
    end
    promise:next(function(result)
        if session.pending == ticket then session.pending = nil end
        if r.kind == "preview" and not active(r) then return end
        local received, err = pcall(receive, result)
        if not received then
            if active(r) then fail(r, label .. T(" failed: ") .. Status.error(err), mutation) end
            return
        end
        if mutation then
            r.pending_action = nil
            local persisted, save_error = pcall(save, r)
            if not persisted then return fail(r, save_error, true) end
        end
        dirty()
        if not active(r) then return end
        if r.cancelled or not context_ok(r) then
            if r.kind == "preview" then preview = nil; return end
            return finish(r, r.cancelled or T("Paused because Brunt's Armoury was closed."))
        end
        -- Reads authorize the next action immediately; throttle only settled mutations.
        r.next_at = elapsed + (mutation and (r.delay or 0.1) or 0)
    end):catch(rejected)
end

local function offer_item(offer, profile)
    assert(offer and offer.state == "active", T("Select an available weapon at Brunt's Armoury."))
    assert(offer.sku and offer.sku.category == "item_instance", T("Select a weapon offer."))
    local choices = offer.description and offer.description.lootChoices
    assert(choices and #choices == 1, T("This offer does not identify exactly one weapon."))
    local item = MasterItems.get_item(choices[1])
    assert(item and item.parent_pattern, T("The weapon family could not be identified."))
    assert(item.item_type == "WEAPON_MELEE" or item.item_type == "WEAPON_RANGED", T("Select a weapon."))
    local available = false
    for level, names in ipairs(Unlocks[profile.archetype.name] or {}) do
        if level <= profile.current_level then
            for _, name in ipairs(names) do
                if name == item.name then available = true end
            end
        end
    end
    assert(available, T("This weapon is not unlocked for this character."))
    local amount = offer.price and offer.price.amount
    local price = amount and (amount.discounted_price or amount.amount)
    assert(amount and amount.type == "credits" and Core.finite(price) and price > 0,
        T("Expected an Ordo Docket price."))
    return item, price
end

local function upgrade_reserve(master)
    local config = Managers.backend.interfaces.crafting:crafting_costs()
    config = config and config.weapon
    assert(config and config.baseItemLevelSpan, T("Crafting costs are unavailable."))
    local span = config.baseItemLevelSpan
    local scale = span.scale or 1
    assert(Core.finite(scale) and scale > 0, T("Invalid crafting scale."))
    local low = (span.minInt or span.min or scale) / scale
    local high = math.max(380, (span.maxInt or span.max or 380 * scale) / scale)
    local reserve = { credits = 0, plasteel = 0 }
    local minimum = { credits = math.huge, plasteel = math.huge }
    for _, level in ipairs({ low, high }) do
        local item = { item_type = master.item_type, rarity = 1, baseItemLevel = level }
        local costs, err = Core.costs(Crafting.recipes.upgrade_item.get_costs({ item = item }))
        assert(costs, err)
        for currency, value in pairs(costs) do
            reserve[currency] = math.max(reserve[currency], value)
            minimum[currency] = math.min(minimum[currency], value)
        end
    end
    return reserve, minimum, low, high
end

local function account_read(label, promise)
    return promise:next(nil, function(err)
        return Promise.rejected({ amm_read_error = label .. ": " .. Status.error(err) })
    end)
end

local function snapshot(r)
    local services = Managers.data_service
    services.gear:invalidate_gear_cache()
    services.store:invalidate_wallets_cache()
    local _, grey, pool = Status.amounts(r)
    -- Offers are fetched fresh only when a purchase can be next. No cached price authorizes spending.
    local need_store = r.kind == "preview" or (not r.mode and grey == 0 and not r.verify_sacrifice
        and r.phase ~= "verify_claim" and (not r.observed_remaining or pool < r.observed_remaining))
    return Promise.all(
        account_read(T("Inventory read failed"), services.gear:fetch_gear()), account_read(T("Wallet read failed"), services.store:combined_wallets()),
        account_read(T("Mastery read failed"), services.mastery:get_all_masteries()),
        account_read(T("Catalogue read failed"), need_store and services.store:get_credits_goods_store(true) or Promise.resolved({ offers = {} })),
        account_read(T("Account read failed"), Managers.backend:authenticate())
    ):next(function(data)
        assert(context_ok(r), T("Brunt's Armoury or character changed."))
        local gear, wallets, masteries, store = data[1], data[2], data[3], data[4]
        local account_id = data[5] and data[5].sub
        assert(type(account_id) == "string" and account_id ~= "", T("Account identity is unavailable."))
        assert(not r.account_id or r.account_id == account_id, T("The saved run belongs to another account."))
        assert(type(gear) == "table" and wallets and type(masteries) == "table", T("Missing account data."))
        local mastery = masteries[r.pattern]
        assert(mastery and Core.finite(mastery.current_xp) and mastery.milestones and #mastery.milestones > 0,
            T("Mastery progress is unavailable."))
        local last = mastery.milestones[#mastery.milestones]
        assert(Core.finite(last.xpLimit) and last.xpLimit > 0, T("Maximum mastery XP is unavailable."))
        local remaining = math.max(0, last.xpLimit - mastery.current_xp)
        local wallet = {}
        for _, currency in ipairs({ "credits", "plasteel" }) do
            local balance = wallets:by_type(currency)
            wallet[currency] = balance and balance.balance and balance.balance.amount
            assert(Core.finite(wallet[currency]), T("Wallet is unavailable."))
        end
        local p = player()
        local profile = p:profile()
        local equipped = {}
        for _, item in pairs(profile.loadout or {}) do
            if type(item) == "table" and item.gear_id then equipped[item.gear_id] = true end
        end
        local settings = services.crafting:get_sacrifice_mastery_costs()
        assert(type(settings) == "table" and next(settings), T("Sacrifice settings are unavailable."))
        local minimum_rarity = settings.minimumRarity and settings.minimumRarity + 1 or 2
        assert(minimum_rarity <= 2, T("One upgrade no longer meets the server's sacrifice requirement."))
        local inventory = {}
        for gear_key, raw in pairs(gear) do
            local id = raw.uuid or gear_key
            inventory[id] = { id = id }
            if r.owned[id] then
                local item = MasterItems.get_item_instance(raw, id)
                assert(item, T("A run weapon could not be read."))
                local expertise, valid = Items.expertise_level(item, true)
                inventory[id] = {
                    id = id, pattern = item.parent_pattern, rarity = item.rarity,
                    protected = item.no_crafting or equipped[id] or Items.is_item_id_favorited(id)
                        or (raw.characterId and raw.characterId ~= r.character_id),
                    xp = valid and Core.xp(tonumber(expertise), Items.get_expertise_multiplier(), settings) or nil,
                    costs = item.rarity == 1 and Crafting.recipes.upgrade_item.get_costs({ item = item }) or nil,
                }
            end
        end
        local found, master, price
        for _, offer in ipairs(store and store.offers or {}) do
            if offer.offerId == r.offer_id then
                found = offer
                master, price = offer_item(offer, profile)
                assert(master.parent_pattern == r.pattern, T("Brunt's offer changed weapon family."))
                break
            end
        end
        -- Losing a store offer must not prevent verification after sacrifice.
        local reserve, minimum, low, high
        local bounds
        if master then
            reserve, minimum, low, high = upgrade_reserve(master)
            local xp_low = Core.xp(tonumber((Items.expertise_level({ item_type = master.item_type, baseItemLevel = low }, true, true))), Items.get_expertise_multiplier(), settings)
            local xp_high = Core.xp(tonumber((Items.expertise_level({ item_type = master.item_type, baseItemLevel = high }, true, true))), Items.get_expertise_multiplier(), settings)
            local xp_mid = Core.xp(tonumber((Items.expertise_level({ item_type = master.item_type, baseItemLevel = math.floor((low + high) / 2) }, true, true))), Items.get_expertise_multiplier(), settings)
            if xp_low and xp_high then
                local needed = math.max(0, remaining - pool)
                local few = math.ceil(needed / math.max(xp_low, xp_high))
                local many = math.ceil(needed / math.min(xp_low, xp_high))
                -- The extremes assume every roll is the lowest/highest; "typical" assumes middle rolls.
                local typical = math.ceil(needed / (xp_mid or (xp_low + xp_high) / 2))
                bounds = { low = few, high = many, low_credits = few * (price + minimum.credits),
                    high_credits = many * (price + reserve.credits), low_plasteel = few * minimum.plasteel, high_plasteel = many * reserve.plasteel,
                    typical = typical, typical_credits = math.floor(typical * (price + (minimum.credits + reserve.credits) / 2)),
                    typical_plasteel = math.floor(typical * (minimum.plasteel + reserve.plasteel) / 2) }
            end
        end
        return { items = inventory, wallet = wallet, remaining = remaining, mastery = mastery,
            price = price, reserve = reserve, offer = found, bounds = bounds, account_id = account_id, target_xp = last.xpLimit }
    end, function(errors)
        -- Promise.all mixes successes with failures; never stringify account payloads.
        for _, value in pairs(type(errors) == "table" and errors or {}) do
            if type(value) == "table" and value.amm_read_error then return Promise.rejected(value.amm_read_error) end
        end
        return Promise.rejected(T("Account data could not be read."))
    end)
end

local function execute(r, action, snap)
    if not context_ok(r) then return finish(r, T("Stopped because Brunt's Armoury was closed.")) end
    local checked_ids = action.ids or (action.id and { action.id }) or {}
    for _, id in ipairs(checked_ids) do
        assert(r.owned[id] and not r.baseline[id], T("Only this run's purchases may be changed."))
        assert(not Items.is_item_id_favorited(id), T("A run weapon was favorited; stopped."))
        for _, item in pairs(player():profile().loadout or {}) do
            assert(type(item) ~= "table" or item.gear_id ~= id, T("A run weapon was equipped; stopped."))
        end
    end
    if action.kind == "stop" then return finish(r, T(action.reason)) end
    -- Save the exact intent before sending it, and the receipt before the next action.
    r.pending_action = { kind = action.kind == "complete" and "claim" or action.kind,
        id = action.id, ids = action.ids, cost = action.cost, before = action.before, xp = action.xp }
    save(r)
    if action.kind == "complete" then
        r.phase = "claim"
        return request(r, T("Claim mastery levels"), true, function()
            return Managers.data_service.mastery:claim_levels_by_new_exp(snap.mastery)
        end, function()
            r.phase = "verify_claim"
        end)
    end
    if action.kind == "buy" then
        return request(r, T("Buying weapon ") .. (r.bought + 1), true, function()
            return Managers.data_service.store:purchase_item(snap.offer)
        end, function(result)
            assert(result and result.items and #result.items == 1, T("Purchase returned an unexpected number of weapons."))
            local raw = result.items[1]
            Core.record_purchase(r, raw.uuid)
            local paid = result.amount
            assert(paid and paid.type == "credits" and Core.finite(paid.amount), T("Purchase receipt is unavailable."))
            r.spent.credits = r.spent.credits + paid.amount
            r.pending_action.spent_recorded = true
            assert(paid.amount == action.cost.credits, T("Server purchase price changed; stopped."))
            local item = MasterItems.get_item_instance(raw, raw.uuid)
            assert(item and item.rarity == 1 and item.parent_pattern == r.pattern,
                T("Purchase returned an unexpected weapon or rarity; it will be kept."))
            Status.event(r, T("Bought weapon ") .. r.bought .. " for " .. Status.number(paid.amount) .. " Dockets.")
            if mod:get("detailed_notifications") then tell(r.last_event) end
        end)
    end
    if action.kind == "upgrade" then
        return request(r, T("Upgrading weapon ") .. r.bought .. T(" to green"), true, function()
            return Managers.data_service.crafting:upgrade_weapon_rarity(action.id, action.raw_costs)
        end, function(result)
            for currency, amount in pairs(action.cost) do r.spent[currency] = r.spent[currency] + amount end
            r.pending_action.spent_recorded = true
            local item = result and result.items and result.items[1]
            assert(item and #result.items == 1 and item.gear_id == action.id
                and item.rarity == 2 and item.parent_pattern == r.pattern,
                T("Consecration returned an unexpected result; no sacrifice will follow."))
            r.owned[action.id].upgraded = true
            local expertise, valid = Items.expertise_level(item, true)
            r.owned[action.id].xp = valid and Core.xp(tonumber(expertise), Items.get_expertise_multiplier(),
                Managers.data_service.crafting:get_sacrifice_mastery_costs()) or nil
            Status.event(r, "Weapon " .. r.bought .. T(" is green: ") .. Status.number(r.owned[action.id].xp)
                .. T(" sacrifice XP prepared."))
            if mod:get("detailed_notifications") or r.bought == 1 or r.bought % 5 == 0 then
                tell(r.last_event .. " " .. Status.model(r, nil, elapsed, hotkey()).xp)
            end
        end)
    end
    if action.kind == "sacrifice" then
        tell(string.format(T("Enough XP collected. Sacrificing %d new weapons for %s."), #action.ids, r.name))
        return request(r, "Sacrificing " .. #action.ids .. T(" new weapons"), true, function()
            return Managers.data_service.crafting:extract_weapon_mastery(r.pattern, action.ids)
        end, function(result)
            Core.record_sacrifice(r, action.ids, result)
            r.verify_sacrifice = action
            Status.event(r, T("Sacrifice accepted for ") .. #action.ids .. T(" weapons. Verifying mastery XP..."))
        end)
    end
    error(T("Unknown operation"))
end

local function observed(r, snap)
    r.account_id = snap.account_id
    r.initial_remaining = r.initial_remaining or snap.remaining
    r.observed_remaining, r.current_xp, r.target_xp = snap.remaining, snap.mastery.current_xp, snap.target_xp
    r.mastery_level, r.max_level = snap.mastery.mastery_level, Mastery.get_mastery_max_level(snap.mastery)
    r.wallet = snap.wallet
    for id, record in pairs(r.owned) do
        if record.upgraded and snap.items[id] then record.xp = snap.items[id].xp end
    end
end

local function step(r)
    request(r, T("Refresh inventory, wallet and mastery"), false, function()
        return snapshot(r)
    end, function(snap)
        if r.cancelled or not context_ok(r) then return end
observed(r, snap)

        if r.verify_sacrifice then
            local action = r.verify_sacrifice
            for _, id in ipairs(action.ids) do
                assert(not snap.items[id], T("A sacrificed weapon is still present; stopped without retrying."))
            end
            assert(snap.remaining <= math.max(0, action.before - action.xp), T("The server has not confirmed mastery XP; stopped without retrying."))
            r.verify_sacrifice = nil
            Status.event(r, T("Server confirmed ") .. Status.number(action.before - snap.remaining) .. T(" mastery XP toward the goal."))
        end
        if r.phase == "verify_claim" then
            assert(snap.remaining == 0, T("Maximum mastery XP was not confirmed."))
            local max_level = Mastery.get_mastery_max_level(snap.mastery)
            local claimed = snap.mastery.claimed_level
            local suffix = type(claimed) == "number" and claimed >= max_level - 1
                and "" or T(" Open Masteries to claim any remaining level rewards.")
            r.completed = true
            r.claimed = type(claimed) == "number" and claimed >= max_level - 1
            return finish(r, r.name .. T(" reached maximum mastery XP.") .. suffix)
        end
        r.ready = { action = Core.plan(r, snap), snap = snap }
        -- execute() persists this state with its intent before sending a mutation.
        -- Re-saving an unchanged receipt after every read only adds disk stalls.
    end)
end

local function selected_context()
    local p, view = player(), brunt()
    assert(p and view and not view._destroyed, T("Open Brunt's Armoury and select a weapon first."))
    local c = { character_id = p:character_id(), view = view }
    assert(context_ok(c), T("This mod runs only at Brunt's Armoury in the Mourningstar."))
    assert(not view._purchase_promise and not view._store_promise and not view._result_overlay,
        T("Wait for Brunt's current action to finish."))
    local offer = view._previewed_offer
    local item, price = offer_item(offer, p:profile())
    c.pattern, c.offer_id, c.name, c.price = item.parent_pattern, offer.offerId, Items.weapon_card_display_name(item), price
    c.mark = Items.weapon_card_sub_display_name and Items.weapon_card_sub_display_name(item) or item.name
    c.caps = settings()
    return c
end

local function prepare_preview(r)
    request(r, T("Read inventory, wallet, mastery and prices"), false, function() return snapshot(r) end, function(snap)
        observed(r, snap)
        if r.resuming then
            local ok, reason = Journal.reconcile(r, snap)
            assert(ok, T(reason))
            save(r)
            session.uncertain = nil
        end
        local action = Core.plan(r, snap)
        r.block_reason = snap.remaining == 0 and T("Maximum mastery XP is already reached. Claim any rewards in Masteries.")
            or action.kind == "stop" and T(action.reason) or nil
        r.loading, r.preview_phase, r.bounds = false, nil, snap.bounds
        r.price, r.first_action, r.expires = snap.price or r.price, action.kind, elapsed + 30
        if not r.block_reason then tell(T("Preview ready. Review the costs and press Start to proceed.")) end
    end)
end

-- Headless previews pick the family's cheapest offer from Brunt's catalogue.
local function find_offer(r)
    r.preview_phase = "offer_wait"
    request(r, T("Find the weapon at Brunt's Armoury"), false, function()
        return Managers.data_service.store:get_credits_goods_store(true)
    end, function(store)
        local profile = player():profile()
        local best
        for _, offer in ipairs(store and store.offers or {}) do
            local ok, item, price = pcall(offer_item, offer, profile)
            if ok and item.parent_pattern == r.pattern and (not best or price < best.price) then
                best = { offer = offer, item = item, price = price }
            end
        end
        assert(best, T("Brunt's Armoury has no offer for this weapon family on this character."))
        r.offer_id, r.price = best.offer.offerId, best.price
        r.name = r.name or Items.weapon_card_display_name(best.item)
        r.mark = Items.weapon_card_sub_display_name and Items.weapon_card_sub_display_name(best.item) or best.item.name
        r.preview_phase = "snapshot"
    end)
end

-- A saved run matters while it holds purchased weapons or an unsettled request;
-- otherwise there is nothing to protect and a new run may start.
local function saved_blocks(s)
    return type(s) == "table" and (s.pending_action ~= nil or next(s.owned or {}) ~= nil or s.verify_sacrifice ~= nil
        or s.phase == "claim" or s.phase == "verify_claim" or s.uncertain == true)
end
local function new_preview(c, mode)
    saved = mod:get("run_journal")
    local r
    if saved_blocks(saved) then
        r = Journal.restore(saved, Core)
        assert(r.character_id == c.character_id and r.pattern == c.pattern, T("Select the saved character and weapon family to resume, or /amm abandon to keep the weapons and forget this run."))
        r.resuming = true
    else
        assert(not mode, T("There is no saved batch to prepare or sacrifice."))
        r = Core.new(c.pattern, c.caps)
    end
    r.character_id, r.view, r.offer_id, r.headless = c.character_id, c.view, c.offer_id, c.headless
    r.name, r.mark, r.price = c.name or r.name, c.mark, c.price
    r.kind, r.mode, r.loading, r.preview_phase = "preview", mode, true, "costs"
    r.cancelled, r.finished, r.started_at, r.next_at = nil, nil, elapsed, elapsed
    preview, session.last_report = r, nil
    dirty()
    request(r, T("Load current crafting costs"), false, function()
        return Managers.backend.interfaces.crafting:refresh_all_costs()
    end, function() r.preview_phase = r.headless and "offer" or "snapshot" end)
end

local function start(r)
    if not r.resuming then r.baseline = nil end -- start revalidates inventory before recording new receipts
    r.kind, r.loading, r.paused, r.failed, r.uncertain, r.finished = nil, nil, nil, nil, nil, nil
    local configured_delay = math.max(0, mod:get("request_delay") or 0.1)
    r.delay = mod:get("fast_processing") ~= false and math.min(configured_delay, 0.1) or configured_delay
    r.next_at, r.started_at = elapsed, elapsed
    run, preview, session.last_report = r, nil, nil
    dirty()
    tell(T("Starting ") .. r.name .. T(". Press the hotkey to pause after the current request. Keep Brunt's Armoury open."))
end

function mod.toggle_run(mode)
    -- DMF function keybinds pass a pressed boolean, not a command mode.
    if mode ~= "prepare" and mode ~= "sacrifice" then mode = nil end
    if run then
        run.cancelled, run.ready, run.retry = T("Paused by you."), nil, nil
        if session.pending then tell(T("Pausing after the current request settles. A submitted operation cannot be undone.")) else finish(run, run.cancelled) end
        dirty(); return
    end
    if not enabled then return tell(T("Enable Auto Max Mastery in Mod Options first.")) end
    if session.pending then return tell(T("A request is still unresolved. Wait for it to settle; no second operation will be sent.")) end
    if session.uncertain and type(mod:get("run_journal")) ~= "table" then return tell(T("An earlier operation has no recovery journal. Review inventory and restart the game.")) end
    local ok, err = pcall(function()
        local c = selected_context()
        local p = preview
        local same_caps = p and (p.resuming or (p.caps.credits == c.caps.credits and p.caps.plasteel == c.caps.plasteel and p.caps.weapons == c.caps.weapons))
        if p and not p.loading and not p.block_reason and not p.invalidated and p.expires and elapsed <= p.expires
            and p.view == c.view and p.character_id == c.character_id and p.offer_id == c.offer_id
            and p.mode == mode and same_caps then return start(p) end
        new_preview(c, mode)
    end)
    if not ok then preview = nil; dirty(); tell(Status.error(err)) end
end

local function blocked_reason()
    if not enabled then return T("Enable Auto Max Mastery in Mod Options first.") end
    if session.pending then return T("A request is still unresolved. Wait for it to settle; no second operation will be sent.") end
    if session.uncertain and type(mod:get("run_journal")) ~= "table" then return T("An earlier operation has no recovery journal. Review inventory and restart the game.") end
end
-- Same two steps as the hotkey: the first call previews (no spending), the
-- second call on a fresh, unchanged preview starts the run. Calling it while a
-- run is active pauses it.
function mod.max_mastery_for(pattern)
    if run then mod.toggle_run(); return true end
    local reason = blocked_reason()
    if reason then tell(reason); return false, reason end
    local ok, err = pcall(function()
        assert(type(pattern) == "string" and pattern ~= "", T("No weapon family given."))
        local p, caps = preview, settings()
        if p and p.headless and p.pattern == pattern and not p.loading and not p.block_reason and not p.invalidated
            and p.expires and elapsed <= p.expires and (p.resuming or (p.caps.credits == caps.credits
            and p.caps.plasteel == caps.plasteel and p.caps.weapons == caps.weapons)) then return start(p) end
        local player_unit = player()
        assert(player_unit, T("No local character is ready."))
        local c = { character_id = player_unit:character_id(), headless = true, pattern = pattern, caps = caps }
        assert(context_ok(c), T("This works only in the Mourningstar."))
        new_preview(c, nil)
    end)
    if not ok then preview = nil; dirty(); tell(Status.error(err)); return false, Status.error(err) end
    return true
end
-- Read-only preview details for one family (nil when that family has no preview).
function mod.preview_info(pattern)
    local p = preview
    if not p or p.pattern ~= pattern then return nil end
    local fresh = not p.invalidated and p.expires ~= nil and elapsed <= p.expires
    return { loading = p.loading == true, block_reason = p.block_reason, bounds = p.bounds, price = p.price,
        name = p.name, remaining = p.observed_remaining, resuming = p.resuming == true,
        ready = not p.loading and not p.block_reason and fresh }
end
-- Drops a preview (never a run). Previews spend nothing.
function mod.cancel_preview()
    if run or not preview then return end
    preview = nil; dirty()
end
-- Per-run limits from Mod Options.
function mod.run_caps() return settings() end
-- The unfinished run that must be resumed or forgotten first (nil when none).
function mod.saved_run()
    local s = saved
    if not saved_blocks(s) then return nil end
    local held = 0
    for _ in pairs(s.owned or {}) do held = held + 1 end
    local p = player()
    return { pattern = s.pattern, name = s.name, mark = s.mark, held = held, bought = s.bought or 0,
        spent = s.spent, uncertain = s.uncertain == true, same_character = p ~= nil and p:character_id() == s.character_id }
end
-- Forgets the saved run. Weapons it bought stay in inventory.
function mod.forget_saved_run()
    if run or session.pending then return false, T("Pause the run and wait for its request before abandoning.") end
    mod:set("run_journal", false)
    get_mod("DMF").save_unsaved_settings_to_file()
    saved, preview, session.last_report, session.uncertain = nil, nil, nil, nil
    dirty(); tell(T("Saved run forgotten. All remaining weapons stay in inventory."))
    return true
end
-- Read-only state for other mods.
function mod.family_state(pattern)
    local r = run or preview
    return { model = mod.progress_model(), busy = run ~= nil or session.pending ~= nil,
        active = r ~= nil and r.pattern == pattern, running = run ~= nil and run.pattern == pattern,
        ready = preview ~= nil and preview.pattern == pattern and not preview.loading and not preview.block_reason
            and not preview.invalidated and preview.expires ~= nil and elapsed <= preview.expires }
end

function mod.focus_panel() panel_focused = not panel_focused; dirty() end
function mod.show_details() mod:echo(Status.text(mod.progress_model())) end
function mod.on_setting_changed() read_display_settings(); if preview then preview.invalidated = true end; dirty() end

-- Presentation is refreshed at most five times a second, never on every draw.
function mod.progress_model()
    if cached_model and elapsed - cached_at < 0.2 then return cached_model end
    local model = run and Status.model(run, session.pending, elapsed, hotkey())
        or preview and Status.preview(preview, elapsed, hotkey())
        or session.last_report or Status.idle(settings(), hotkey(), type(saved) == "table" and not saved.completed)
    if model == session.last_report then
        local copy = {}; for key, value in pairs(model) do copy[key] = value end; model = copy
    end
    if session.pending and not run and not preview then model.button_disabled = true end
    model.focused = panel_focused
    model.footer = panel_focused and T("Controls focused: Confirm activates | Back releases")
        or model.footer .. T(" | Secondary Action: focus")
    cached_model, cached_at = model, elapsed
    return model
end
function mod.panel_action()
    if not run and not preview and session.last_report and session.last_report.tone == "complete" then
        session.last_report = nil; dirty()
    else
        mod.toggle_run(preview and preview.mode)
    end
end

function mod.update(dt)
    elapsed = elapsed + dt
    local r = run or preview
    local pending = session.pending
    if pending then
        pending.age = pending.age + dt
        if pending.age > TIMEOUT and not pending.warned then
            pending.warned = true
            if r then r.cancelled = T("Timed out waiting for ") .. pending.label .. "." end
            tell(T("Server response timed out. No further operations will be sent; the request may still complete."))
            dirty()
        end
    end
    if not r then return end
    if not context_ok(r) then
        r.cancelled = r.cancelled or (r.headless and T("Paused because you left the Mourningstar or changed character.")
            or T("Paused because Brunt's Armoury or character changed."))
    end
    if r.kind == "preview" and not r.cancelled then
        local offer = not r.headless and r.view._previewed_offer
        local caps = settings()
        if (not r.headless and (not offer or offer.offerId ~= r.offer_id)) or (not r.resuming and (caps.credits ~= r.caps.credits or caps.plasteel ~= r.caps.plasteel or caps.weapons ~= r.caps.weapons))
            or (r.expires and elapsed > r.expires) then r.invalidated = true; dirty() end
    end
    if pending then return end
    if r.cancelled then
        if r.kind == "preview" then preview = nil; dirty(); return end
        return finish(r, r.cancelled)
    end
    if r.retry then
        if elapsed >= r.retry.at then local retry = r.retry; r.retry = nil; retry.call() end
        return
    end
    if elapsed < r.next_at then return end
    local ok, err = pcall(function()
        if r.kind == "preview" then
            if r.loading and r.preview_phase == "offer" then find_offer(r)
            elseif r.loading and r.preview_phase == "snapshot" then prepare_preview(r) end
        elseif r.ready then
            local ready = r.ready; r.ready = nil
            execute(r, ready.action, ready.snap)
        else step(r) end
    end)
    if not ok then fail(r, err, false) end
end

function mod.on_disabled()
    enabled = false
    hide_panel()
    preview = nil
    if run then run.cancelled = T("Mod disabled.") end
end
function mod.on_enabled() enabled = true end
function mod.on_unload()
    enabled = false
    hide_panel()
    preview = nil
    if run then run.cancelled = T("Mod unloaded; preview the saved run to resume.") end
end
function mod.on_game_state_changed(status, state_name)
    if status == "exit" and state_name == "StateGameplay" and run then
        run.cancelled = T("Leaving the Mourningstar.")
    end
end

-- Keep ordinary clicks from queuing a second Brunt purchase during a run.
mod:hook("VendorViewBase", "_purchase_item", function(func, self, ...)
    if run and self == run.view then
        tell(T("Auto Max Mastery is running. Stop it before buying manually."))
        return
    end
    return func(self, ...)
end)

-- Block concurrent service mutations by ordinary UI and other service-using mods.
local function mutation_guard(func, self, ...)
    if (run or session.pending) and not own_request then
        return Promise.rejected(T("Auto Max Mastery holds the crafting/purchase lock. Pause it and wait for the current request first."))
    end
    return func(self, ...)
end
mod:hook("StoreService", "purchase_item", mutation_guard)
mod:hook("CraftingService", "upgrade_weapon_rarity", mutation_guard)
mod:hook("CraftingService", "extract_weapon_mastery", mutation_guard)
for _, method in ipairs({ "upgrade_gadget_rarity", "reroll_perk_in_item", "replace_trait_in_weapon",
    "replace_perk_in_weapon", "extract_trait_from_weapon", "add_weapon_expertise" }) do
    mod:hook("CraftingService", method, mutation_guard)
end

-- Focus is explicit so Confirm cannot activate both our button and Brunt's Buy button.
mod:hook("CreditsGoodsVendorView", "_handle_input", function(func, self, input_service, ...)
    if enabled and display.show and not panel_focused and not self._result_overlay
        and input_service:get("secondary_action_pressed") then
        panel_focused = true; dirty(); return
    end
    if panel_focused and enabled and display.show then
        if input_service:get("back") then panel_focused = false; dirty()
        elseif input_service:get("confirm_pressed") then mod.panel_action()
        elseif input_service:get("secondary_action_pressed") then mod.show_details() end
        return
    end
    return func(self, input_service, ...)
end)
mod:hook("CreditsGoodsVendorView", "draw", function(func, self, ...)
    local model = enabled and display.show and mod.progress_model() or nil
    local ok, err = pcall(Panel.update, self, model, mod.panel_action, mod.show_details, display)
    if not ok and not self._amm_panel_error then
        self._amm_panel_error = true
        mod:error(T("Progress panel: %s"), Status.error(err))
        tell(T("The progress panel could not be displayed. Use /amm status for the full report."))
    end
    return func(self, ...)
end)

mod:command("amm", T("Preview/start, pause, resume, prepare, sacrifice, status, focus, or abandon a saved run."), function(arg, value)
    if arg == "status" then mod.show_details()
    elseif arg == "focus" then mod.focus_panel()
    elseif arg == "family" then mod.max_mastery_for(value)
    elseif arg == "stop" or arg == "pause" then
        if run then mod.toggle_run() else preview = nil; dirty(); tell(T("No active run.")) end
    elseif arg == "abandon" then
        local ok, reason = mod.forget_saved_run()
        if not ok then tell(reason) end
    else mod.toggle_run((arg == "prepare" or arg == "sacrifice") and arg or nil) end
end)
