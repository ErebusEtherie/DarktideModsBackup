local mod = get_mod("strategium")

--[[
	One line of live status per room, plus a "something is waiting here" mark.

	Fetching is careful about the backend:
	  * per-operative data (Brunt's stock, contracts, wallet) is fetched once you
	    settle on an operative (SETTLE seconds without switching), cached per
	    operative, and refreshed only when it can have changed (Brunt's when the
	    stock turns over, the rest every PER_CHARACTER_EVERY seconds)
	  * account-wide data (missions on the board, Havoc rank) every ACCOUNT_EVERY
	  * an operative with no contract is not asked again for NO_CONTRACT_RETRY
	  * every operative's stock at Brunt's and Melk's, for god roll curios: one
	    shop at a time, each again only when it turns over (see God rolls)
	Lines are worked out at draw time from the cache, so timers keep counting.
--]]

local Hints = {}

local Board

Hints.set_deps = function (deps)
	Board = deps.board
end

local SETTLE = 0.6
local PER_CHARACTER_EVERY = 120
local ACCOUNT_EVERY = 300
local NO_CONTRACT_RETRY = 600
local BOARD_RETRY = 30

local C = mod:persistent_table("strategium_hints", {
	t = 0,
	character_id = nil,
	settled_id = nil,
	changed_at = 0,
	account_at = nil,
	board_at = nil,
	havoc_rank = nil,
	havoc_end = nil,
	wallet = {},
	per_character = {},
})

Hints.cache = C

local function now()
	return C.t
end

local function server_time_ms()
	local backend = Managers.backend
	local time = Managers.time

	if not backend or not time then
		return nil
	end

	local ok, ms = pcall(function ()
		return backend:get_server_time(time:time("main"))
	end)

	return ok and ms or nil
end

local function group_digits(n)
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()

	return (out:gsub("^ ", ""))
end

Hints.group_digits = group_digits

local function duration(seconds)
	seconds = math.max(0, math.floor(seconds or 0))

	local days = math.floor(seconds / 86400)
	local hours = math.floor(seconds % 86400 / 3600)
	local minutes = math.floor(seconds % 3600 / 60)

	if days >= 1 then
		return mod:localize("time_days", days)
	elseif hours >= 1 then
		return mod:localize("time_hours_minutes", hours, minutes)
	end

	return mod:localize("time_minutes", math.max(1, minutes))
end

Hints.duration = duration

-- true when the promise was made (fn can fail before it asks anything).
local function try_promise(fn, on_value, on_error)
	local ok, promise = pcall(fn)

	if ok and type(promise) == "table" and promise.next then
		promise:next(function (value)
			pcall(on_value, value)
		end):catch(function (err)
			if on_error then
				pcall(on_error, err)
			end
		end)

		return true
	end

	return false
end

local function character_entry(cid)
	local entry = C.per_character[cid]

	if not entry then
		entry = {}
		C.per_character[cid] = entry
	end

	return entry
end

-- ------------------------------------------------------------------ god rolls

--[[
	God roll curios: a curio in an operative's own stock at Brunt's or Melk's
	whose main stat is the best those shops sell, +17% Toughness, +21% Max
	Health or +3 Stamina (its perks don't count). The operative you're on
	has their two shops looked through with the rest of their own fetch;
	every other operative's are asked once character select has settled,
	one shop at a time and SHOP_GAP apart. A shop is asked again when its
	stock turns over, after you've been in it (you may have bought it), or
	SHOP_RETRY after it couldn't be asked.
--]]
local SHOP_GAP = 0.5
local SHOP_RETRY = 120
local SHOP_TIMEOUT = 30

-- The two shops by their rooms' hint ids, and each one's store for a class
-- (as StoreNames.by_archetype has them: credit and mark).
local SHOPS = {
	{
		id = "armoury",
		store = "get_%s_credits_store",
	},
	{
		id = "contracts",
		store = "get_%s_marks_store",
	},
}

Hints.SHOPS = SHOPS

-- The main stats that make a god roll, by their buff, at the number the
-- game prints for the shops' best roll.
local GOD_ROLLS = {
	gadget_innate_toughness_increase = {
		stat = "toughness",
		best = 17,
	},
	gadget_innate_health_increase = {
		stat = "health",
		best = 21,
	},
	gadget_stamina_increase = {
		stat = "stamina",
		best = 3,
	},
}

Hints.GOD_ROLLS = GOD_ROLLS

-- The number the game prints for a buff at a roll, as TraitValueParser
-- works it out: a lerped stat at its lerp, a stepped one at its step, and
-- a percentage as a whole percent.
local function printed_value(template, lerp_value)
	local shown = template.localization_info or {}
	local stats = template.lerped_stat_buffs or template.stat_buffs or {}

	for stat, value in pairs(stats) do
		if template.lerped_stat_buffs then
			value = (value.lerp_value_func or math.lerp)(value.min, value.max, lerp_value)
		elseif template.class_name == "stepped_range_buff" then
			value = value[math.round(math.lerp(1, #value, lerp_value))]
		end

		if type(value) ~= "number" then
			return nil
		end

		return shown[stat] == "percentage" and math.round(value * 100) or value
	end

	return nil
end

Hints.printed_value = printed_value

-- The god roll an offer is, or nil: a curio still for sale whose main stat
-- prints at the shops' best.
local function offer_god_roll(offer)
	if type(offer) ~= "table" or offer.state ~= "active" or not (offer.sku and offer.sku.category == "item_instance") then
		return nil
	end

	local description = offer.description
	local MasterItems = require("scripts/backend/master_items")
	local BuffTemplates = require("scripts/settings/buff/buff_templates")
	local item = type(description) == "table" and MasterItems.get_store_item_instance(description)

	if not item or item.item_type ~= "GADGET" then
		return nil
	end

	for _, trait in ipairs(item.traits or {}) do
		local trait_item = MasterItems.get_item(trait.id)
		local buff = trait_item and trait_item.trait
		local god = buff and GOD_ROLLS[buff]
		local template = god and BuffTemplates[buff]
		local lerp_value = tonumber(trait.value)
		local value = template and lerp_value and printed_value(template, lerp_value)

		if value and value >= god.best then
			return {
				stat = god.stat,
				value = value,
				gear_id = description.gear_id or description.gearId,
			}
		end
	end

	return nil
end

-- Every god roll among a shop's offers, in the shop's order.
local function god_rolls_in(offers)
	local rolls = {}

	for _, offer in ipairs(type(offers) == "table" and offers or {}) do
		local ok, roll = pcall(offer_god_roll, offer)

		if ok and roll then
			rolls[#rolls + 1] = roll
		end
	end

	return rolls
end

local function stock_of(entry, shop_id)
	entry.shops = entry.shops or {}

	local stock = entry.shops[shop_id]

	if not stock then
		stock = {}
		entry.shops[shop_id] = stock
	end

	return stock
end

-- A curio you've bought can still be on offer as the backend has it, so the
-- game looks for each one among the operative's items
-- (CreditsVendorView._get_store); the god rolls are looked for the same way
-- (only they are, so it's rare).
local function drop_owned(cid, stock)
	local gear = Managers.data_service and Managers.data_service.gear
	local rolls = stock.rolls

	if not gear or #rolls == 0 then
		return
	end

	try_promise(function ()
		return gear:fetch_inventory(cid, nil, {
			"GADGET",
		})
	end, function (items)
		if stock.rolls ~= rolls or type(items) ~= "table" then
			return
		end

		local kept = {}

		for _, roll in ipairs(rolls) do
			if not (roll.gear_id and items[roll.gear_id]) then
				kept[#kept + 1] = roll
			end
		end

		stock.rolls = kept
	end)
end

-- A shop's stock as it came: its god rolls, and when it turns over. (One that
-- came already over, a clock out of step, waits SHOP_RETRY to be asked
-- again, not the next moment.)
local function record_shop(cid, shop_id, offers, rotation_end)
	local stock = stock_of(character_entry(cid), shop_id)
	local ms = server_time_ms()

	stock.pending = nil
	stock.failed_at = rotation_end and ms and ms > rotation_end + 5000 and now() or nil
	stock.rotation_end = rotation_end
	stock.rolls = god_rolls_in(offers)

	drop_owned(cid, stock)
end

local function shop_failed(stock)
	stock.pending = nil
	stock.failed_at = now()
end

local function shop_asked(stock)
	stock.pending = true
	stock.asked_at = now()
end

local function fetch_wallet()
	local store = Managers.data_service and Managers.data_service.store

	if not store then
		return
	end

	try_promise(function ()
		return store:combined_wallets()
	end, function (wallets)
		for _, kind in ipairs({ "credits", "marks", "plasteel", "diamantine", "aquilas" }) do
			local ok, amount = pcall(function ()
				return wallets:by_type(kind).balance.amount
			end)

			C.wallet[kind] = ok and amount or C.wallet[kind]
		end
	end)
end

local function fetch_character(cid)
	local entry = character_entry(cid)
	local t = now()
	local data = Managers.data_service
	local interfaces = Managers.backend and Managers.backend.interfaces

	entry.fetched_at = t

	fetch_wallet()

	if data and data.store then
		local store = data.store

		-- Brunt's, the Commissary and Melk's limited stock all turn over on a
		-- timer (the store front's currentRotationEnd, server ms). The
		-- Commissary's catalogue doesn't rotate (no timer in its own screen
		-- either), so it isn't asked. Brunt's and Melk's stock is the
		-- operative's own offers, which are looked through for god rolls.
		local credits = stock_of(entry, "armoury")
		local marks = stock_of(entry, "contracts")

		shop_asked(credits)

		if not try_promise(function ()
			return store:get_credits_store(true)
		end, function (result)
			entry.credits_rotation_end = result and tonumber(result.current_rotation_end) or nil

			record_shop(cid, "armoury", result and result.offers, entry.credits_rotation_end)
		end, function ()
			shop_failed(credits)
		end) then
			shop_failed(credits)
		end

		shop_asked(marks)

		if not try_promise(function ()
			return store:get_marks_store_temporary()
		end, function (result)
			entry.marks_rotation_end = result and tonumber(result.current_rotation_end) or nil

			record_shop(cid, "contracts", result and result.offers, entry.marks_rotation_end)
		end, function ()
			shop_failed(marks)
		end) then
			shop_failed(marks)
		end
	end

	if interfaces and interfaces.contracts and not (entry.no_contract_until and t < entry.no_contract_until) then
		-- create_if_missing must be false: nil means "create one".
		try_promise(function ()
			return interfaces.contracts:get_current_contract(cid, nil, false)
		end, function (contract)
			local tasks = contract and contract.tasks

			if type(tasks) ~= "table" then
				-- Asked without creating one: none yet this week. The game
				-- makes it when you open Melk's.
				entry.no_contract_until = now() + NO_CONTRACT_RETRY
				entry.contract_done = nil
				entry.contract_new = contract == nil

				return
			end

			entry.contract_new = false

			local done = 0

			for i = 1, #tasks do
				if tasks[i].fulfilled then
					done = done + 1
				end
			end

			entry.contract_done = done
			entry.contract_total = #tasks
			entry.contract_reward = contract.fulfilled and not contract.rewarded or false
			entry.contract_refresh = tonumber(contract.refreshTime)
		end, function ()
			entry.no_contract_until = now() + NO_CONTRACT_RETRY
			entry.contract_done = nil
		end)
	end
end

-- The board, the same fetch the Mission Board screen makes.
local function fetch_board()
	C.board_at = now()

	local service = Managers.data_service and Managers.data_service.mission_board

	if service and Board then
		try_promise(function ()
			return service:fetch(nil, 1)
		end, function (result)
			Board.store(result)
		end)
	end
end

local function fetch_account()
	C.account_at = now()

	local interfaces = Managers.backend and Managers.backend.interfaces

	fetch_board()

	if interfaces and interfaces.havoc then
		try_promise(function ()
			return interfaces.havoc:latest()
		end, function (latest)
			C.havoc_rank = latest and tonumber(latest.rank) or nil
			C.havoc_end = latest and tonumber(latest.end_time) or nil
		end)
	end
end

-- The operatives on character select, in its order (none while it still
-- loads: nothing of ours is asked then).
local function operatives()
	local ui = Managers.ui
	local view = ui and ui:view_instance("main_menu_view")
	local list = {}

	if not view or view._strategium_settled == false then
		return list
	end

	for _, widget in ipairs(view._character_list_widgets or {}) do
		local profile = widget.content and widget.content.profile
		local archetype = profile and profile.archetype

		if profile and profile.character_id and archetype and archetype.name then
			list[#list + 1] = {
				id = profile.character_id,
				archetype = archetype.name,
			}
		end
	end

	return list
end

local function shop_due(stock, ms, t)
	if stock.pending then
		return t - (stock.asked_at or t) >= SHOP_TIMEOUT
	elseif stock.failed_at then
		return t - stock.failed_at >= SHOP_RETRY
	elseif not stock.rolls then
		return true
	end

	return stock.rotation_end ~= nil and ms ~= nil and ms > stock.rotation_end + 5000
end

-- One operative's shop, from the backend's store for their class (what the
-- game's StoreService asks for the operative you're on).
local function ask_shop(op, shop)
	local backend = Managers.backend
	local store = backend and backend.interfaces and backend.interfaces.store
	local name = string.format(shop.store, op.archetype)
	local stock = stock_of(character_entry(op.id), shop.id)
	local ok, authenticated = pcall(function ()
		return backend:authenticated()
	end)

	if not (store and store[name]) or not (ok and authenticated) then
		shop_failed(stock)

		return
	end

	shop_asked(stock)

	if not try_promise(function ()
		return store[name](store, Application.time_since_launch(), op.id)
	end, function (front)
		local data = type(front) == "table" and front.data or {}

		record_shop(op.id, shop.id, data.personal, tonumber(data.currentRotationEnd))
	end, function ()
		shop_failed(stock)
	end) then
		shop_failed(stock)
	end
end

-- The others' shops, down the list, one at a time (none while any shop is
-- out) and SHOP_GAP apart. (The operative you're on has theirs with the rest
-- of their own fetch: as you settle, as their stock turns over, after you've
-- been in a shop.) With nothing due it looks again a second later.
local function sweep_shops(t, cid)
	if t < (C.shop_next or 0) then
		return
	end

	local ms = server_time_ms()
	local due_op, due_shop

	C.shop_next = t + 1

	for _, op in ipairs(operatives()) do
		local entry = character_entry(op.id)

		for _, shop in ipairs(SHOPS) do
			local stock = stock_of(entry, shop.id)

			if stock.pending and t - (stock.asked_at or t) < SHOP_TIMEOUT then
				C.shop_next = t + SHOP_GAP

				return
			elseif not due_op and op.id ~= cid and shop_due(stock, ms, t) then
				due_op, due_shop = op, shop
			end
		end
	end

	if due_op then
		ask_shop(due_op, due_shop)

		C.shop_next = t + SHOP_GAP
	end
end

-- Called every frame while the Strategium is on screen. on_settled(cid) runs
-- once each time the selected operative has been stable for SETTLE seconds.
Hints.update = function (dt, cid, on_settled)
	C.t = C.t + (dt or 0)

	if not mod:get("live_status") then
		return
	end

	local t = now()

	if cid ~= C.character_id then
		C.character_id = cid
		C.changed_at = t
	end

	if cid and C.settled_id ~= cid and t - C.changed_at >= SETTLE then
		C.settled_id = cid

		local entry = character_entry(cid)

		if not entry.fetched_at or t - entry.fetched_at >= PER_CHARACTER_EVERY then
			fetch_character(cid)
		end

		if on_settled then
			on_settled(cid)
		end
	elseif cid and C.settled_id == cid then
		local entry = character_entry(cid)
		local ms = server_time_ms()
		local stock_turned = false

		for _, key in ipairs({ "credits_rotation_end", "marks_rotation_end" }) do
			local rotation_end = entry[key]

			if rotation_end and ms and ms > rotation_end + 5000 then
				stock_turned = true
			end
		end

		if t - (entry.fetched_at or -math.huge) >= PER_CHARACTER_EVERY or stock_turned and t - entry.fetched_at > 10 then
			fetch_character(cid)
		end
	end

	if cid and C.settled_id == cid then
		sweep_shops(t, cid)
	end

	if not C.account_at or t - C.account_at >= ACCOUNT_EVERY then
		fetch_account()
	elseif Board and Board.stale() and t - (C.board_at or -math.huge) >= BOARD_RETRY then
		fetch_board()
	end
end

-- Leaving a shop: you may have bought its god roll, so the operative is
-- asked again straight away (their shops, wallet and contract).
local function left_shop()
	local cid = C.character_id
	local entry = cid and C.per_character[cid]

	if entry then
		entry.fetched_at = nil
	end

	return entry
end

-- Leaving Melk's: the contract may have just been made (or a reward taken)
-- too.
Hints.install = function ()
	mod:hook_safe(CLASS.CreditsVendorBackgroundView, "on_exit", function (self)
		left_shop()
	end)
	mod:hook_safe(CLASS.ContractsBackgroundView, "on_exit", function (self)
		local entry = left_shop()

		if entry then
			entry.no_contract_until = nil
			entry.contract_new = nil
		end
	end)
end

-- Forces the next update to fetch everything again.
Hints.invalidate = function ()
	C.account_at = nil
	C.board_at = nil
	C.settled_id = nil
	C.shop_next = nil
	C.per_character = {}
end

-- ------------------------------------------------------------------ live event

local function live_event_id()
	local live = Managers.live_event

	if not live then
		return nil
	end

	local ok, id = pcall(live.active_event_id, live)

	return ok and id or nil
end

local function event_name(live, id)
	local ok_name, name_key = pcall(live.get_event_name, live, id)
	local ok_loc, name = pcall(Localize, name_key)

	if not ok_name or not ok_loc or type(name) ~= "string" or name == "" or string.find(name, "^<") then
		return nil
	end

	return name
end

local function live_event()
	local live = Managers.live_event
	local id = live_event_id()

	if not id then
		return nil
	end

	local name = event_name(live, id)
	local ok_left, left = pcall(live.event_time_left, live, nil, id)

	if not name then
		return nil
	end

	return name, ok_left and left or nil
end

-- The current challenge: the first objective not done yet, else the last.
local function current_segment(segments)
	for i = 1, #segments do
		local segment = segments[i]

		if not segment.complete and not segment.locked then
			return segment, false
		end
	end

	return segments[#segments], true
end

-- What a reward is called: an item's name, or an amount of a currency.
local function reward_text(reward)
	if type(reward) ~= "table" then
		return nil
	end

	if reward.type == "currency" then
		local WalletSettings = require("scripts/settings/wallet_settings")
		local settings = WalletSettings[reward.currency]
		local ok, name = pcall(Localize, settings and settings.display_name)

		if settings and ok and type(name) == "string" and not string.find(name, "^<") then
			return mod:localize("reward_amount", group_digits(tonumber(reward.amount) or 0), name)
		end

		return nil
	end

	local ok, name = pcall(function ()
		local MasterItems = require("scripts/backend/master_items")
		local item = MasterItems.get_item(reward.id or reward.item_id)

		return item and Localize(item.display_name)
	end)

	if ok and type(name) == "string" and name ~= "" and not string.find(name, "^<") then
		return name
	end

	return nil
end

Hints.reward_text = reward_text

-- The first tier not reached yet: "500 Ordo Dockets", "Gilded Mantle +1".
local function next_reward(tiers, progress)
	for _, tier in ipairs(tiers) do
		local target = tonumber(tier.target)

		if target and target > progress then
			local rewards = tier.rewards or {}
			local text = reward_text(rewards[1])

			if not text then
				return nil
			end

			if #rewards > 1 then
				text = mod:localize("reward_and_more", text, #rewards - 1)
			end

			return mod:localize("event_next_reward", text)
		end
	end

	return nil
end

--[[
	The live event, for the event strip, or nil when none is on:
	  name       the event's name
	  time       "5d left"
	  objective  the current challenge in the game's own words (the event
	             page's label: the objective's condition with its target)
	  numbers    "1 230 / 2 000" for that challenge, or "Complete"
	  fraction   progress through every reward tier, 0..1
	  ticks      where each reward tier but the last sits on that bar, 0..1
	  next_reward  "Next: 500 Ordo Dockets", the first tier not reached yet
--]]
Hints.event = function ()
	if not mod:get("live_status") then
		return nil
	end

	local live = Managers.live_event
	local id = live_event_id()

	if not id then
		return nil
	end

	local name = event_name(live, id)
	local ok_left, left = pcall(live.event_time_left, live, nil, id)

	if not name or not ok_left or not left or left <= 0 then
		return nil
	end

	local ok_tiers, tiers = pcall(live.get_event_tiers, live, id)
	local ok_segments, segments = pcall(live.event_segment_progress, live, nil, id)
	local ok_progress, progress = pcall(live.event_progress, live, nil, id)

	tiers = ok_tiers and type(tiers) == "table" and tiers or {}
	segments = ok_segments and type(segments) == "table" and segments or {}
	progress = ok_progress and tonumber(progress) or 0

	local result = {
		id = id,
		name = name,
		time = mod:localize("event_time_left", duration(left)),
		objective = "",
		numbers = "",
		fraction = 0,
		ticks = {},
	}

	local last = tiers[#tiers]
	local max = last and tonumber(last.target) or 0

	if max > 0 then
		result.fraction = math.clamp(progress / max, 0, 1)

		for i = 1, #tiers - 1 do
			local target = tonumber(tiers[i].target)

			if target and target > 0 and target < max and #result.ticks < 12 then
				result.ticks[#result.ticks + 1] = target / max
			end
		end
	end

	result.next_reward = next_reward(tiers, progress)

	local segment, all_done = current_segment(segments)

	if segment then
		local ok_label, label = pcall(Localize, segment.condition, true, {
			target = segment.ceiling,
		})

		if ok_label and type(label) == "string" and not string.find(label, "^<") then
			result.objective = label
		end

		if all_done and segment.complete then
			result.numbers = mod:localize("event_complete")
		else
			result.numbers = mod:localize("event_numbers", group_digits(segment.progress or 0), group_digits(segment.span or 0))
		end
	end

	return result
end

local function penances_to_claim()
	local achievements = Managers.achievements

	if not achievements then
		return false
	end

	local ok, claim = pcall(achievements.is_reward_to_claim, achievements)

	return ok and claim or false
end

-- 230934 -> "231k", 5296916 -> "5.3M": numbers short enough for a tile.
local function compact_number(n)
	n = math.floor(n or 0)

	if n >= 1000000 then
		return string.format("%.1fM", n / 1000000)
	elseif n >= 10000 then
		return string.format("%dk", math.floor(n / 1000 + 0.5))
	end

	return group_digits(n)
end

Hints.compact_number = compact_number

local function seconds_until(ms_value)
	local ms = server_time_ms()

	if not ms_value or not ms then
		return nil
	end

	local left = (ms_value - ms) / 1000

	return left > 0 and left or nil
end

-- Event missions up (something to play: gold edge), else when the next
-- mission goes up; the info line adds the Maelstrom count.
local function missions_line(compact)
	if not Board or not Board.has_data() then
		return nil, false
	end

	local events = #Board.event_missions()

	if events > 0 then
		local full, short = "hint_event_missions", "hint_event_missions_short"

		if events == 1 then
			full, short = "hint_event_mission", "hint_event_mission_short"
		end

		return mod:localize(compact and short or full, events), true
	end

	local left = Board.next_new_in()
	local line = left and mod:localize(compact and "hint_new_missions_short" or "hint_new_missions", duration(left))

	if not compact then
		local maelstrom = #Board.maelstrom_missions()

		if maelstrom > 0 then
			line = line and mod:localize("hint_with_maelstrom", line, maelstrom) or mod:localize("hint_maelstrom_up", maelstrom)
		end
	end

	return line, false
end

-- A shop's god rolls while its stock lasts, or nil.
local function shop_rolls(entry, shop_id)
	local stock = entry.shops and entry.shops[shop_id]
	local rolls = stock and stock.rolls

	if not rolls or #rolls == 0 then
		return nil
	end

	local ms = server_time_ms()

	if stock.rotation_end and ms and ms >= stock.rotation_end then
		return nil
	end

	return rolls
end

-- Each stat's words: in full, and short for a tile or an operative.
local STAT_TEXT = {
	toughness = {
		"god_roll_toughness",
		"god_roll_toughness",
	},
	health = {
		"god_roll_health",
		"god_roll_health_short",
	},
	stamina = {
		"god_roll_stamina",
		"god_roll_stamina",
	},
}

-- "+21% Max Health", or short "+21% Health".
local function stat_text(roll, short)
	local keys = STAT_TEXT[roll.stat]

	return keys and mod:localize(keys[short and 2 or 1], roll.value) or ""
end

Hints.stat_text = stat_text

-- A shop's god rolls as its room's line: "+21% Health curio" on a tile,
-- "God roll curio: +21% Max Health" in the info line.
local function god_roll_line(rolls, compact)
	if compact then
		if #rolls == 1 then
			return mod:localize("hint_god_roll_short", stat_text(rolls[1], true))
		end

		return mod:localize("hint_god_rolls_short", #rolls)
	end

	local stats = {}

	for i, roll in ipairs(rolls) do
		stats[i] = stat_text(roll)
	end

	return mod:localize(#rolls == 1 and "hint_god_roll" or "hint_god_rolls", table.concat(stats, ", "))
end

local NO_ROLLS = {}

-- An operative's god rolls, Brunt's first, each with its shop's hint id:
-- { { shop = "armoury", stat = "health", value = 21 }, ... }.
Hints.god_rolls = function (cid)
	local entry = cid and mod:get("live_status") and C.per_character[cid]
	local out

	for _, shop in ipairs(entry and SHOPS or NO_ROLLS) do
		for _, roll in ipairs(shop_rolls(entry, shop.id) or NO_ROLLS) do
			out = out or {}
			out[#out + 1] = {
				shop = shop.id,
				stat = roll.stat,
				value = roll.value,
			}
		end
	end

	return out or NO_ROLLS
end

-- done, total: tasks of a contract still in progress, drawn as marks on
-- Melk's tile; nil when there is nothing to draw (no contract, a reward to
-- claim, every task done, or a god roll to say).
Hints.marks = function (hint_id)
	if hint_id ~= "contracts" or not mod:get("live_status") then
		return nil
	end

	local cid = C.character_id
	local entry = cid and C.per_character[cid] or {}
	local done, total = entry.contract_done, entry.contract_total

	if entry.contract_reward or not done or not total or total <= 0 or done >= total or shop_rolls(entry, "contracts") then
		return nil
	end

	return done, total
end

-- A sentence added to a room's description in the info line, or nil. (A god
-- roll takes Brunt's line, so its stock's timer moves here.)
Hints.detail = function (hint_id)
	if not mod:get("live_status") then
		return nil
	end

	local cid = C.character_id
	local entry = cid and C.per_character[cid] or {}

	if hint_id == "contracts" then
		local left = seconds_until(entry.marks_rotation_end)

		return left and mod:localize("detail_new_stock", duration(left)) or nil
	elseif hint_id == "armoury" and shop_rolls(entry, "armoury") then
		local left = seconds_until(entry.credits_rotation_end or entry.shops.armoury.rotation_end)

		return left and mod:localize("detail_new_stock", duration(left)) or nil
	end

	return nil
end

-- line, waiting, bright: the status line for a room's hint id (or nil),
-- whether something is waiting there (a reward, event missions, a god
-- roll), and whether it's a god roll (drawn in the bright accent). compact:
-- the short form for a tile; the full form is for the info line.
Hints.get = function (hint_id, compact)
	if not mod:get("live_status") then
		return nil, false
	end

	local cid = C.character_id
	local entry = cid and C.per_character[cid] or {}
	local function say(full_id, short_id, ...)
		return mod:localize(compact and short_id or full_id, ...)
	end

	if hint_id == "missions" then
		return missions_line(compact)
	elseif hint_id == "havoc" then
		if C.havoc_rank and C.havoc_rank > 0 then
			local left = seconds_until(C.havoc_end)

			if left then
				return say("hint_havoc_rank_reset", "hint_havoc_rank_reset_short", C.havoc_rank, duration(left)), false
			end

			return mod:localize("hint_havoc_rank", C.havoc_rank), false
		end
	elseif hint_id == "penances" then
		if penances_to_claim() then
			return say("hint_penances", "hint_penances_short"), true
		end
	elseif hint_id == "armoury" then
		local rolls = shop_rolls(entry, "armoury")

		if rolls then
			return god_roll_line(rolls, compact), true, true
		end

		local left = seconds_until(entry.credits_rotation_end)

		if left then
			return say("hint_new_stock", "hint_new_stock_short", duration(left)), false
		end
	elseif hint_id == "contracts" then
		local rolls = shop_rolls(entry, "contracts")

		if rolls then
			return god_roll_line(rolls, compact), true, true
		end

		if entry.contract_reward then
			return say("hint_contract_reward", "hint_contract_reward_short"), true
		end

		if entry.contract_new then
			return say("hint_contract_new", "hint_contract_new_short"), true
		end

		local done, total = entry.contract_done, entry.contract_total
		local reset = seconds_until(entry.contract_refresh)

		if done and total and total > 0 then
			if done >= total and reset then
				return say("hint_contract_done", "hint_contract_done_short", duration(reset)), false
			elseif reset and not compact then
				return mod:localize("hint_contracts_reset", done, total, duration(reset)), false
			end

			return say("hint_contracts", "hint_contracts_short", done, total), false
		end

		-- No contract to show: the event, which lives at Melk's.
		local name, left = live_event()

		if name and left and left > 0 then
			if compact then
				return mod:localize("hint_live_event_short", duration(left)), false
			end

			return mod:localize("hint_live_event", name, duration(left)), false
		end

		local stock = seconds_until(entry.marks_rotation_end)

		if stock then
			return say("hint_new_stock", "hint_new_stock_short", duration(stock)), false
		end
	elseif hint_id == "vestures" then
		if C.wallet.aquilas then
			return mod:localize("hint_aquilas", compact and compact_number(C.wallet.aquilas) or group_digits(C.wallet.aquilas)), false
		end
	end

	return nil, false
end

return Hints
