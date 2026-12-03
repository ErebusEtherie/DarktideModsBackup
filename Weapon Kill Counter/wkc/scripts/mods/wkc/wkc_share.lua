local mod = get_mod("wkc")

local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

local MOD_ID = "wkc.kills"
local PAYLOAD_VERSION = 1
local POLL_INTERVAL = 2
local SLOTS = { "slot_primary", "slot_secondary" }
local EXTRA_TTL = 600
local INSPECT_FIELDS = { "_preview_player", "_player" }
local SCAN_MODES = { hub = true, shooting_range = true }
local FRIEND_SCAN_INTERVAL = 120
local FRIEND_SCAN_WINDOW = 10
local FRIENDS_TAB = 1

local manifold = nil
local unsubscribe = nil
local payload = nil
local signature = nil
local poll_t = 0
local peer_rev = -1
local peer_cache = nil
local gear_map = nil
local announced = {}
local readers = {}
local extra = {}
local nearby = {}
local with_you = {}
local clock = 0
local friends = {}
local friend_ids = {}
local wkc_friends = {}
local scan_found = {}
local scan_next = 0
local scan_until = -1
local scanning = false
local fetching = false
local away = true

mod._share_rev = 0

local function local_player()
	local pm = Managers and Managers.player
	if not (pm and pm.local_player_safe) then return nil end
	return pm:local_player_safe(1)
end

local function account_id_of(obj)
	if type(obj) ~= "table" or rawget(obj, "__deleted") then return nil end
	if type(obj.account_id) ~= "function" then return nil end
	local id = obj:account_id()
	if type(id) ~= "string" or id == "" then return nil end
	return id
end

local function display_name_of(obj)
	if type(obj) ~= "table" then return nil end
	local n
	if type(obj.name) == "function" then
		n = obj:name()
	elseif type(obj.name) == "string" then
		n = obj.name
	elseif type(obj.character_name) == "function" then
		n = obj:character_name()
	end
	if type(n) == "string" and n ~= "" then return n end
	return nil
end

local function loadout_of(player)
	local profile = player:profile()
	if type(profile) ~= "table" then return nil end
	local loadout = profile.loadout
	if type(loadout) ~= "table" then return nil end
	return loadout
end

local function item_in_slot(player, slot_name)
	local player_unit = player.player_unit
	if player_unit and ALIVE[player_unit] then
		local visual = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
		if visual and visual.item_in_slot then
			local live = visual:item_in_slot(slot_name)
			if type(live) == "table" then return live end
		end
	end

	local loadout = loadout_of(player)
	local item = loadout and loadout[slot_name]
	if type(item) == "table" then return item end

	return nil
end

local function template_of(item)
	local template = WeaponTemplate.weapon_template_from_item(item)
	if type(template) ~= "table" then return nil end
	local name = template.name
	if type(name) ~= "string" or name == "" or name == "unarmed" then return nil end
	return name
end

local function build(keep)
	local player = local_player()
	if not player then return nil end

	local weapons, found, per_instance
	if keep and payload then
		weapons, found, per_instance = payload.w, true, payload.i
	else
		weapons, found = {}, false
		for i = 1, #SLOTS do
			local item = item_in_slot(player, SLOTS[i])
			local name = item and template_of(item)
			if name then
				local bucket = mod._bucket_for(name, item)
				weapons[name] = (bucket and bucket.kills) or 0
				found = true
			end
		end
		per_instance = mod._per_instance() or nil
	end

	if not found then return nil end
	local p = { v = PAYLOAD_VERSION, w = weapons, i = per_instance }
	if mod._sync_gen then
		p.r = mod._sync_gen()
		p.q = mod._sync_request()
	end
	return p
end
mod._share_build = build

local function signature_of(p)
	local parts = {}
	for name, kills in pairs(p.w) do
		parts[#parts + 1] = name .. "=" .. kills
	end
	table.sort(parts)
	return table.concat(parts, ",") .. (p.i and "|i" or "") .. "|" .. tostring(p.r) .. "|" .. (p.q or "")
end

local function game_mode_name()
	local gm = Managers and Managers.state and Managers.state.game_mode
	if not (gm and gm.game_mode_name) then return nil end
	return gm:game_mode_name()
end

local function in_mission()
	local modes = mod._MISSION_GAME_MODES
	return (modes and modes[game_mode_name()]) == true
end

function mod._share_bump()
	mod._share_rev = mod._share_rev + 1
end

function mod._share_refresh(keep)
	if not manifold then return end
	local p = build(keep)
	if not p then return end
	local sig = signature_of(p)
	if sig == signature then return end
	signature = sig
	payload = p
	manifold.mark_dirty(MOD_ID)
end

local function other_players()
	local out = {}
	local pm = Managers and Managers.player
	if not (pm and pm.players) then return out end
	local players = pm:players()

	local me = local_player()
	local my_account = account_id_of(me)
	for _, p in pairs(players) do
		if type(p) == "table" and p ~= me then
			local account = account_id_of(p)
			if not (my_account and account == my_account) then
				out[#out + 1] = p
			end
		end
	end
	return out
end

function mod._share_rebuild_gear_map()
	local map = {}
	local players = other_players()
	for i = 1, #players do
		local loadout = loadout_of(players[i])
		if loadout then
			for j = 1, #SLOTS do
				local item = loadout[SLOTS[j]]
				local gear_id = type(item) == "table" and item.gear_id or nil
				if type(gear_id) == "string" and gear_id ~= "" then
					map[gear_id] = players[i]
				end
			end
		end
	end
	gear_map = map
	return map
end

local function party_member_for(account_id)
	local members = manifold.members()
	for i = 1, #members do
		if account_id_of(members[i]) == account_id then return members[i] end
	end
	return nil
end

local function reader_for(account_id)
	local reader = readers[account_id]
	if reader then return reader end
	if not (Managers and Managers.presence) then return nil end

	local entry = nil
	local function presence()
		if not (entry and entry:is_alive()) then
			entry = Managers.presence:get_presence(account_id)
		end
		return entry
	end
	reader = {
		account_id = function() return account_id end,
		presence = presence,
		name = function()
			local current = presence()
			return current and current:character_name() or nil
		end,
	}
	readers[account_id] = reader
	return reader
end

local function remember(account_id)
	if type(account_id) == "string" and account_id ~= "" and account_id ~= account_id_of(local_player()) then
		extra[account_id] = clock + EXTRA_TTL
	end
end

local function extra_accounts()
	local out = {}
	for account_id, expires in pairs(extra) do
		if expires < clock then
			extra[account_id] = nil
		else
			out[#out + 1] = account_id
		end
	end
	local party = Managers and Managers.party_immaterium
	local incoming = party and party:advertisement_request_to_join_list()
	if type(incoming) == "table" then
		local own = account_id_of(local_player())
		for account_id in pairs(incoming) do
			if not extra[account_id] and account_id ~= own then out[#out + 1] = account_id end
		end
	end
	return out
end

local function readable_for(player)
	if not manifold then return nil, "no_library" end
	if type(player) == "table" and rawget(player, "__deleted") then return nil, "unresolved" end
	local account_id = account_id_of(player)

	if account_id then
		local member = party_member_for(account_id)
		if member then return member, "party" end
	end

	if type(player) == "table" and type(player.presence) == "function" then
		return player, "presence"
	end

	if account_id then
		local reader = reader_for(account_id)
		if reader then return reader, "account" end
	end

	return nil, "unresolved"
end
mod._share_readable_for = readable_for

local function keep_readers(players, finder, friend_list)
	local kept = {}
	local function keep(account_id)
		if account_id and readers[account_id] then
			kept[account_id] = readers[account_id]
		end
	end
	keep(account_id_of(mod._inspected_player))
	for i = 1, #players do
		keep(account_id_of(players[i]))
	end
	for i = 1, #finder do
		keep(finder[i])
	end
	for i = 1, #friend_list do
		keep(friend_list[i])
	end
	if mod._sync_busy then
		local a, b = mod._sync_busy()
		keep(a)
		keep(b)
	end
	for _, reader in pairs(kept) do
		reader.presence()
	end
	readers = kept
end

function mod._share_inspected_from_view(view)
	if type(view) ~= "table" then return nil end
	for i = 1, #INSPECT_FIELDS do
		local p = view[INSPECT_FIELDS[i]]
		if type(p) == "table"
			and (type(p.account_id) == "function" or type(p.presence) == "function") then
			return p
		end
	end
	return nil
end

local function owner_of_item(item)
	if mod._inspected_player then return mod._inspected_player end
	local gear_id = type(item) == "table" and item.gear_id or nil
	if type(gear_id) ~= "string" or gear_id == "" then return nil end
	local map = gear_map or mod._share_rebuild_gear_map()
	return map[gear_id]
end

local function payload_of(owner)
	if peer_rev ~= mod._share_rev then
		peer_rev = mod._share_rev
		peer_cache = {}
	end

	local cached = peer_cache[owner]
	if cached ~= nil then return cached or nil end

	local found = false
	local readable = readable_for(owner)
	if readable then
		local data = manifold.get(readable, MOD_ID)
		if type(data) == "table" and type(data.w) == "table" then
			found = data
		end
	end

	peer_cache[owner] = found
	return found or nil
end

local function weapons_of(owner)
	local data = payload_of(owner)
	return data and data.w or nil
end

function mod._share_kills_for_item(item, template_name)
	local owner = owner_of_item(item)
	if not owner then return nil, false end
	if not manifold or type(template_name) ~= "string" then return nil, true end

	local weapons = weapons_of(owner)
	if not weapons then return nil, true end

	local kills = weapons[template_name]
	if type(kills) ~= "number" or kills < 0 then return nil, true end
	return kills, true
end

function mod._share_per_instance_for_item(item)
	local owner = owner_of_item(item)
	if not owner then return false, false end
	if not manifold then return false, true end
	local data = payload_of(owner)
	return (data and data.i) and true or false, true
end

local function announce_pass(players, finder)
	local by_account = {}
	local own = account_id_of(local_player())
	local here = {}
	local function offer(who, with)
		local account_id = account_id_of(who)
		if not account_id or account_id == own then return end
		local entry = by_account[account_id]
		if not entry then
			entry = { who = who }
			by_account[account_id] = entry
		end
		entry.name = entry.name or display_name_of(who)
		if with then here[account_id] = true end
	end

	local members = manifold.members()
	for i = 1, #members do
		local m = members[i]
		if not manifold.is_myself(m) then offer(m, true) end
	end
	for i = 1, #players do
		offer(players[i], true)
	end
	if mod._inspected_player then
		offer(mod._inspected_player, false)
	end
	for i = 1, #finder do
		offer(reader_for(finder[i]), false)
	end
	with_you = here

	local found = {}
	for account_id, entry in pairs(by_account) do
		local readable = readable_for(entry.who)
		if readable and type(manifold.has_mod(readable, MOD_ID)) == "string" then
			found[account_id] = readable
			if not announced[account_id] and entry.name
				and (here[account_id] or not friends[account_id])
				and type(manifold.get(readable, MOD_ID)) == "table" then
				announced[account_id] = true
				mod:echo(mod:localize("wkc_share_also_using", entry.name))
			end
		end
	end
	for account_id in pairs(extra) do
		local entry = by_account[account_id]
		if entry and entry.name and not found[account_id] then
			extra[account_id] = nil
		end
	end
	nearby = found
end

function mod._share_quiet(account_id)
	return friends[account_id] == true and not with_you[account_id]
end

local function fetch_friends()
	local social = Managers.data_service and Managers.data_service.social
	if not (social and social.fetch_friends) then return end
	fetching = true
	social:fetch_friends():next(function(list)
		fetching = false
		local all, ids = {}, {}
		if type(list) == "table" then
			for i = 1, #list do
				local account_id = account_id_of(list[i])
				if account_id and not all[account_id] then
					all[account_id] = true
					ids[#ids + 1] = account_id
				end
			end
		end
		friends = all
		friend_ids = ids
		scan_found = {}
		scan_until = clock + FRIEND_SCAN_WINDOW
		scanning = true
	end):catch(function()
		fetching = false
	end)
end

local function friend_poll()
	local out = {}
	if not SCAN_MODES[game_mode_name()] then
		away = true
		return out
	end
	if away then
		away = false
		scan_next = clock
	end
	if clock >= scan_next and not fetching then
		scan_next = clock + FRIEND_SCAN_INTERVAL
		fetch_friends()
	end

	if scanning and clock >= scan_until then
		scanning = false
		wkc_friends = scan_found
	end

	if scanning then
		for i = 1, #friend_ids do out[#out + 1] = friend_ids[i] end
	else
		for account_id in pairs(wkc_friends) do out[#out + 1] = account_id end
	end

	for i = 1, #out do
		local account_id = out[i]
		local reader = reader_for(account_id)
		if reader and type(manifold.get(reader, MOD_ID)) == "table" then
			scan_found[account_id] = reader
			wkc_friends[account_id] = reader
		end
	end
	return out
end

local function with_friends(list)
	if not SCAN_MODES[game_mode_name()] or next(wkc_friends) == nil then return list end
	local merged = {}
	for account_id, reader in pairs(wkc_friends) do merged[account_id] = reader end
	for account_id, reader in pairs(list) do merged[account_id] = reader end
	return merged
end

function mod._share_social_mark(content)
	if content.party_panel then return false end
	local view = content.parent
	if not (view and view._current_list_index == FRIENDS_TAB) then return false end
	local info = content.player_info
	if not info then return false end
	if content.wkc_info ~= info or not content.wkc_account then
		content.wkc_info = info
		content.wkc_account = account_id_of(info)
	end
	local account_id = content.wkc_account
	return account_id ~= nil and friends[account_id] == true and wkc_friends[account_id] ~= nil
end

function mod._share_update(dt)
	if not local_player() then return end
	if mod._sync_update then mod._sync_update(dt or 0) end
	clock = clock + (dt or 0)
	poll_t = poll_t + (dt or 0)
	if poll_t < POLL_INTERVAL then return end
	poll_t = 0

	mod._share_rebuild_gear_map()

	if not manifold then return end

	local players = other_players()
	local finder = extra_accounts()
	local friend_list = friend_poll()
	announce_pass(players, finder)
	keep_readers(players, finder, friend_list)

	local mission = in_mission()
	if mod._sync_poll then mod._sync_poll(manifold, with_friends(nearby), mission) end
	mod._share_refresh(mission)
end

function mod._share_note_inspect()
	local player = mod._inspected_player
	if not player then
		mod:info("share: could not identify the inspected player")
		return
	end

	local _, route = readable_for(player)
	local weapons = manifold and weapons_of(player) or nil
	local n = 0
	if weapons then
		for _ in pairs(weapons) do n = n + 1 end
	end

	mod:info(("share: inspect route=%s weapons=%d"):format(route, n))
end

function mod._share_init()
	if manifold or not mod:is_enabled() then return end

	local vox = get_mod("Vox Manifold")
	local api = vox and vox.api
	if type(api) ~= "table" or type(api.register) ~= "function" then return end

	local ok, err = api.register(MOD_ID, mod, function() return payload end)
	if not ok then
		mod:error("Vox Manifold rejected the registration: " .. tostring(err))
		return
	end

	manifold = api

	if type(api.on_update) == "function" then
		unsubscribe = api.on_update(function()
			mod._share_bump()
			if mod._overlay_layout_bumped then mod._overlay_layout_bumped() end
		end)
	end

	mod._share_refresh()
end

function mod._share_shutdown()
	if mod._sync_shutdown then mod._sync_shutdown() end
	if unsubscribe then
		unsubscribe()
		unsubscribe = nil
	end
	if manifold and manifold.unregister then
		manifold.unregister(MOD_ID)
	end
	manifold = nil
	payload = nil
	signature = nil
	readers = {}
	extra = {}
	nearby = {}
	with_you = {}
	wkc_friends = {}
	scan_found = {}
	scanning = false
	away = true
	mod._share_bump()
end

mod:hook_safe("PartyImmateriumManager", "send_request_to_join_party", function(_, group)
	local members = group.members
	if not members then return end
	for i = 1, #members do
		remember(members[i].account_id)
	end
end)

mod:hook_safe("PartyImmateriumManager", "invite_to_party", function(_, invitee_account_id)
	remember(invitee_account_id)
end)

mod:hook_safe("PartyImmateriumManager", "_handle_immaterium_invite", function(_, _, _, inviter_account_id)
	remember(inviter_account_id)
end)

mod:hook_safe("PartyImmateriumManager", "_handle_request_to_join", function(_, joiner_account_id)
	remember(joiner_account_id)
end)

mod.on_enabled = function()
	mod._share_init()
end

mod.on_disabled = function()
	mod._share_shutdown()
end

mod.on_unload = function()
	mod._share_shutdown()
end
