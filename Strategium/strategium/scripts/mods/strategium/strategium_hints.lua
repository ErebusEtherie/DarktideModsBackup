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
	end
end

local function character_entry(cid)
	local entry = C.per_character[cid]

	if not entry then
		entry = {}
		C.per_character[cid] = entry
	end

	return entry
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
		-- either), so it isn't asked.
		try_promise(function ()
			return store:get_credits_store(true)
		end, function (result)
			entry.credits_rotation_end = result and tonumber(result.current_rotation_end) or nil
		end)
		try_promise(function ()
			return store:get_marks_store_temporary()
		end, function (result)
			entry.marks_rotation_end = result and tonumber(result.current_rotation_end) or nil
		end)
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

	if not C.account_at or t - C.account_at >= ACCOUNT_EVERY then
		fetch_account()
	elseif Board and Board.stale() and t - (C.board_at or -math.huge) >= BOARD_RETRY then
		fetch_board()
	end
end

-- Leaving Melk's: the contract may have just been made (or a reward taken),
-- so the operative is asked again straight away.
Hints.install = function ()
	mod:hook_safe(CLASS.ContractsBackgroundView, "on_exit", function (self)
		local cid = C.character_id
		local entry = cid and C.per_character[cid]

		if entry then
			entry.fetched_at = nil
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

-- done, total: tasks of a contract still in progress, drawn as marks on
-- Melk's tile; nil when there is nothing to draw (no contract, a reward to
-- claim, or every task done).
Hints.marks = function (hint_id)
	if hint_id ~= "contracts" or not mod:get("live_status") then
		return nil
	end

	local cid = C.character_id
	local entry = cid and C.per_character[cid] or {}
	local done, total = entry.contract_done, entry.contract_total

	if entry.contract_reward or not done or not total or total <= 0 or done >= total then
		return nil
	end

	return done, total
end

-- A sentence added to a room's description in the info line, or nil.
Hints.detail = function (hint_id)
	if not mod:get("live_status") then
		return nil
	end

	local cid = C.character_id
	local entry = cid and C.per_character[cid] or {}

	if hint_id == "contracts" then
		local left = seconds_until(entry.marks_rotation_end)

		return left and mod:localize("detail_new_marks_stock", duration(left)) or nil
	end

	return nil
end

-- line, waiting: the status line for a room's hint id (or nil), and whether
-- something is waiting there (a reward, event missions). compact: the short
-- form for a tile; the full form is for the info line.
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
		local left = seconds_until(entry.credits_rotation_end)

		if left then
			return say("hint_new_stock", "hint_new_stock_short", duration(left)), false
		end
	elseif hint_id == "shrine" then
		local plasteel = C.wallet.plasteel

		if plasteel then
			return mod:localize("hint_plasteel", compact and compact_number(plasteel) or group_digits(plasteel)), false
		end
	elseif hint_id == "contracts" then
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
