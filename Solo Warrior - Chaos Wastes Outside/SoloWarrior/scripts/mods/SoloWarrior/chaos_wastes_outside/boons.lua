local mod = get_mod("SoloWarrior")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")
local Realms = mod._realms_integration

local Boons = {}
local PRICES = { minoris = 150, majoris = 500 }
local WAVE_ROTATION = { 3, 6, 9 }
local TECH_REMNANT_LOOT_TYPE = "small"
local STATUS_REFRESH_SECONDS = 1
local remote_status = nil
local remote_status_requested_at = 0
local remote_status_pending = false
local remote_purchase_pending = false
local remote_request_id = 0
local remote_purchase_request_id = 0
local remote_purchase_started_at = 0
local RPC_STATUS_REQUEST = "sw_cwo_boon_status_request"
local RPC_STATUS_REPLY = "sw_cwo_boon_status_reply"
local RPC_PURCHASE_REQUEST = "sw_cwo_boon_purchase_request"
local RPC_PURCHASE_REPLY = "sw_cwo_boon_purchase_reply"
local purchase_for_player
local last_status_request_by_peer = {}
local last_purchase_request_by_peer = {}

local function expedition()
	local game_mode_manager = Managers.state and Managers.state.game_mode
	local game_mode = game_mode_manager and game_mode_manager.game_mode and game_mode_manager:game_mode()
	local logic = game_mode and game_mode._game_mode_logic
	return State.is_active() and logic and logic._loot_handler and logic
end

local function tech_remnants(logic)
	local handler = logic and logic._loot_handler
	if not handler or type(handler.collected_team_loot_by_type) ~= "function" then return nil end
	return handler:collected_team_loot_by_type(TECH_REMNANT_LOOT_TYPE)
end

local function player_tech_remnants(logic, player)
	local handler = logic and logic._loot_handler
	if mod._is_multiplayer_session_active and mod._is_multiplayer_session_active()
		and handler and type(handler.collected_player_loot_by_type_telemetry_only) == "function"
		and player and type(player.peer_id) == "function" then
		return handler:collected_player_loot_by_type_telemetry_only(player:peer_id(), TECH_REMNANT_LOOT_TYPE) or 0
	end
	return tech_remnants(logic)
end

local function refund_tech_remnants(logic, peer_id, amount)
	local handler = logic and logic._loot_handler
	if not handler or type(handler._add_player_loot_by_type) ~= "function" then return false end
	handler:_add_player_loot_by_type(amount, TECH_REMNANT_LOOT_TYPE, peer_id)
	local game_session = Managers.state and Managers.state.game_session
	if game_session then
		game_session:send_rpc_clients("rpc_client_expedition_loot_collected", peer_id, amount, TECH_REMNANT_LOOT_TYPE, false)
	end
	return true
end

local function player_and_handler()
	local player = Managers.player and Managers.player:local_player_safe(1)
	local handler = mod._cwo_mission_buffs_manager and mod._cwo_mission_buffs_manager._mission_buffs_handler
	return player, handler, handler and handler._persistent_data
end

local function is_multiplayer_server()
	local active = type(mod._is_multiplayer_session_active) == "function"
		and mod._is_multiplayer_session_active() == true
	return active, active and Realms and Realms.is_authority() == true
end

local function player_for_engine_peer(engine_peer_id)
	if type(engine_peer_id) ~= "string" then return nil end
	local players = Managers.player and Managers.player.human_players and Managers.player:human_players()
	if type(players) ~= "table" then return nil end
	for _, player in pairs(players) do
		if player and player.is_human_controlled and player:is_human_controlled()
			and player.peer_id and type(player:peer_id()) == "string"
			and string.lower(player:peer_id()) == string.lower(engine_peer_id) then
			return player
		end
	end
	return nil
end

local function pool_size(persistent, player, getters)
	if not persistent or not player then return 0 end
	local total = 0
	for _, getter_name in ipairs(getters) do
		local getter = persistent[getter_name]
		if type(getter) == "function" then
			local ok, buffs = pcall(getter, persistent, player)
			if ok and type(buffs) == "table" then total = total + #buffs end
		end
	end
	return total
end

local function available(player, persistent)
	local minoris = pool_size(persistent, player, {
		"get_player_priority_family_buffs_available", "get_player_family_buffs_available",
	})
	local majoris = 0
	if persistent and type(persistent.get_legendary_buffs_available_for_player) == "function" then
		local ok, pools = pcall(persistent.get_legendary_buffs_available_for_player, persistent, player)
		if ok and type(pools) == "table" then
			for _, buffs in pairs(pools) do
				if type(buffs) == "table" then majoris = majoris + #buffs end
			end
		end
	end
	return minoris, majoris
end

local function register_realms_boon_rpcs()
	if not Realms or type(Realms.register_rpc) ~= "function" then return end
	Realms.register_rpc(RPC_STATUS_REQUEST, function(sender_peer_id, payload)
		local active, is_server = is_multiplayer_server()
		if not active or not is_server or type(payload) ~= "table"
			or type(payload.request_id) ~= "number" or payload.request_id < 1
			or payload.request_id ~= math.floor(payload.request_id) then return end
		if payload.request_id <= (last_status_request_by_peer[sender_peer_id] or 0) then return end
		last_status_request_by_peer[sender_peer_id] = payload.request_id
		local player = player_for_engine_peer(sender_peer_id)
		local logic = expedition()
		local manager = mod._cwo_mission_buffs_manager
		local handler = manager and manager._mission_buffs_handler
		local persistent = handler and handler._persistent_data
		local currency = logic and player and player_tech_remnants(logic, player)
		if type(currency) ~= "number" or not persistent then return end
		local minoris, majoris = available(player, persistent)
		Realms.send(RPC_STATUS_REPLY, sender_peer_id, {
			request_id = payload.request_id,
			currency = currency,
			minoris = minoris,
			majoris = majoris,
		})
	end)
	Realms.register_rpc(RPC_STATUS_REPLY, function(sender_peer_id, payload)
		if not Realms.is_host_peer(sender_peer_id) or type(payload) ~= "table"
			or type(payload.request_id) ~= "number" or payload.request_id ~= remote_request_id
			or type(payload.currency) ~= "number" or type(payload.minoris) ~= "number"
			or type(payload.majoris) ~= "number" then return end
		remote_status = { currency = payload.currency, minoris = payload.minoris,
			majoris = payload.majoris, received_at = os.clock() }
		remote_status_pending = false
	end)
	Realms.register_rpc(RPC_PURCHASE_REQUEST, function(sender_peer_id, payload)
		local active, is_server = is_multiplayer_server()
		if not active or not is_server or type(payload) ~= "table"
			or type(payload.request_id) ~= "number" or payload.request_id < 1
			or payload.request_id ~= math.floor(payload.request_id)
			or (payload.kind ~= "minoris" and payload.kind ~= "majoris") then return end
		if payload.request_id <= (last_purchase_request_by_peer[sender_peer_id] or 0) then return end
		last_purchase_request_by_peer[sender_peer_id] = payload.request_id
		local player = player_for_engine_peer(sender_peer_id)
		local ok, reason = false, "admitted_player_not_found"
		if player then ok, reason = purchase_for_player(payload.kind, player:peer_id(), player) end
		Realms.send(RPC_PURCHASE_REPLY, sender_peer_id, {
			request_id = payload.request_id,
			ok = ok == true,
			reason = tostring(reason or ""),
		})
	end)
	Realms.register_rpc(RPC_PURCHASE_REPLY, function(sender_peer_id, payload)
		if not Realms.is_host_peer(sender_peer_id) or type(payload) ~= "table"
			or type(payload.request_id) ~= "number" or payload.request_id ~= remote_purchase_request_id
			or type(payload.ok) ~= "boolean" then return end
		remote_purchase_pending = false
		remote_purchase_started_at = 0
		remote_status = nil
		remote_status_requested_at = 0
		if not payload.ok then
			mod:echo(mod:localize("cwo_shop_purchase_failed", tostring(payload.reason or "purchase_rejected")))
		end
	end)
end

function Boons.status()
	local logic = expedition()
	local player, _, persistent = player_and_handler()
	local multiplayer_active, is_server = is_multiplayer_server()
	if multiplayer_active and not is_server then
		local now = os.clock()
		if remote_status_pending and now - remote_status_requested_at > STATUS_REFRESH_SECONDS * 5 then
			remote_status_pending = false
		end
		if not remote_status_pending and now - remote_status_requested_at >= STATUS_REFRESH_SECONDS
			and Realms and Realms.available() then
			remote_status_requested_at = now
			remote_request_id = remote_request_id + 1
			local sent = Realms.send(RPC_STATUS_REQUEST, "host", { request_id = remote_request_id })
			remote_status_pending = sent == true
		end
		if remote_status and now - remote_status.received_at <= STATUS_REFRESH_SECONDS * 3 then
			return { enabled = true, currency = remote_status.currency,
				minoris = remote_status.minoris, majoris = remote_status.majoris,
				pending = remote_purchase_pending, minoris_price = PRICES.minoris,
				majoris_price = PRICES.majoris }
		end
		return { enabled = false, currency = 0, minoris = 0, majoris = 0,
			pending = true, minoris_price = PRICES.minoris, majoris_price = PRICES.majoris }
	end
	local balance = logic and player_tech_remnants(logic, player)
	if not logic or not player or balance == nil then return { enabled = false, currency = 0, minoris = 0, majoris = 0 } end
	local minoris, majoris = available(player, persistent)
	return {
		enabled = true,
		currency = balance,
		pending = State.get().purchase_pending ~= nil,
		minoris = minoris,
		majoris = majoris,
		minoris_price = PRICES.minoris,
		majoris_price = PRICES.majoris,
	}
end

purchase_for_player = function(kind, peer_id, player)
	local logic = expedition()
	local manager = mod._cwo_mission_buffs_manager
	local handler = manager and manager._mission_buffs_handler
	local persistent = handler and handler._persistent_data
	local selector = manager and manager._mission_buffs_selector
	if not logic or not player or not handler or not persistent or not selector then
		return false, "Mortis boon system is unavailable"
	end
	local player_unit = player.player_unit
	if not player_unit or not ALIVE[player_unit] or not ScriptUnit.has_extension(player_unit, "buff_system") then
		return false, "Player is not ready to receive a boon"
	end
	local family_ok, family = pcall(handler.get_buff_family_selected_by_player, handler, player)
	if not family_ok or not family then return false, "choose an archetype first" end
	local minoris_count, majoris_count = available(player, persistent)
	if kind == "minoris" and minoris_count < 1 then return false, "Minoris pool is exhausted" end
	if kind == "majoris" and majoris_count < 3 then return false, "fewer than three Majoris choices remain" end
	local price = PRICES[kind]
	local loot_handler = logic._loot_handler
	local balance = player_tech_remnants(logic, player)
	if balance == nil or type(loot_handler.server_deduct_loot) ~= "function" then return false, "Tech Remnants are unavailable" end
	if balance < price then return false, "not enough Tech Remnants" end
	if not loot_handler:server_deduct_loot(price, peer_id) then return false, "Tech Remnants deduction failed" end

	local pending_choice_count
	local selected_rotation
	local applied, apply_error = pcall(function()
		if kind == "minoris" then
			selector:give_family_buff_to_player(player)
		else
			selected_rotation = (State.get().majoris_index or 0) % #WAVE_ROTATION + 1
			pending_choice_count = handler:get_num_legendary_buff_choices_pending_for_player(player)
			selector:create_legendary_buff_choice_for_player(player, WAVE_ROTATION[selected_rotation], 3)
			selector:try_start_new_buff_choice_for_player(player)
			local after = handler:get_num_legendary_buff_choices_pending_for_player(player)
			if type(pending_choice_count) ~= "number" or type(after) ~= "number" or after <= pending_choice_count then
				error("Could not create a personal Majoris choice")
			end
		end
	end)
	local after_minoris, after_majoris = available(player, persistent)
	local verified = applied and (kind == "minoris" and after_minoris < minoris_count
		or kind == "majoris" and after_majoris < majoris_count)
	if not verified then
		if not refund_tech_remnants(logic, peer_id, price) then
			mod:error("Could not refund Tech Remnants after personal boon purchase failure")
		end
		return false, applied and "Personal boon purchase did not complete" or tostring(apply_error)
	end
	if selected_rotation then State.get().majoris_index = selected_rotation end
	return true
end

function Boons.purchase(kind)
	if kind ~= "minoris" and kind ~= "majoris" then return false, "unknown boon tier" end
	local multiplayer_active, is_server = is_multiplayer_server()
	if multiplayer_active and not is_server then
		if remote_purchase_pending then return false, "a boon purchase is already pending" end
		if not Realms or not Realms.available() then return false, "Realms network is unavailable" end
		remote_purchase_request_id = remote_purchase_request_id + 1
		local started, reason = Realms.send(RPC_PURCHASE_REQUEST, "host", {
			request_id = remote_purchase_request_id,
			kind = kind,
		})
		if not started then return false, tostring(reason or "Realms boon request failed") end
		remote_purchase_pending = true
		remote_purchase_started_at = os.clock()
		return true
	end
	local logic = expedition()
	local player, handler, persistent = player_and_handler()
	if not logic or not player or not handler or not persistent then return false, "Mortis boon system is unavailable" end
	if multiplayer_active then
		return purchase_for_player(kind, player:peer_id(), player)
	end
	local family_ok, family = pcall(handler.get_buff_family_selected_by_player, handler, player)
	if not family_ok or not family then return false, "choose an archetype first" end
	if State.get().purchase_pending then return false, "a boon purchase is already pending" end
	local minoris_count, majoris_count = available(player, persistent)
	if kind == "minoris" and minoris_count < 1 then return false, "Minoris pool is exhausted" end
	if kind == "majoris" and majoris_count < 3 then return false, "fewer than three Majoris choices remain" end
	local price = PRICES[kind]
	local peer_id = player:peer_id()
	local loot_handler = logic._loot_handler
	local balance = player_tech_remnants(logic, player)
	if balance == nil or type(loot_handler.server_deduct_loot) ~= "function" then return false, "Tech Remnants are unavailable" end
	if balance < price then return false, "not enough Tech Remnants" end
	if not loot_handler:server_deduct_loot(price, peer_id) then return false, "Tech Remnants deduction failed" end

	State.get().purchase_pending = {
		kind = kind,
		minoris_before = minoris_count,
		majoris_before = majoris_count,
		peer_id = peer_id,
	}
	local ok, err
	if kind == "minoris" then
		ok, err = pcall(Managers.event.trigger, Managers.event, "mission_buffs_event_request_family_buff_for_all")
	else
		local index = (State.get().majoris_index or 0) % #WAVE_ROTATION + 1
		ok, err = pcall(Managers.event.trigger, Managers.event, "mission_buffs_event_request_legendary_buff_choice", WAVE_ROTATION[index], 3)
		if ok then State.get().majoris_index = (State.get().majoris_index or 0) + 1 end
	end
	if not ok then
		State.get().purchase_pending = nil
		if not refund_tech_remnants(logic, peer_id, price) then
			mod:error("Could not refund Tech Remnants after boon purchase failure")
		end
		return false, tostring(err)
	end
	return true
end

function Boons.update_pending_purchase()
	if remote_purchase_pending and os.clock() - remote_purchase_started_at > 12 then
		remote_purchase_pending = false
		remote_purchase_started_at = 0
		mod:echo(mod:localize("cwo_shop_purchase_failed", "request_timeout"))
	end
	local pending = State.get().purchase_pending
	if not pending then return end
	local player, _, persistent = player_and_handler()
	if not player or not persistent or pending.peer_id ~= player:peer_id() then return end
	local minoris, majoris = available(player, persistent)
	local completed = pending.kind == "minoris" and minoris < pending.minoris_before
		or pending.kind == "majoris" and majoris < pending.majoris_before
	if completed then State.get().purchase_pending = nil end
end

mod.boon_shop_status = Boons.status
mod.purchase_boon = Boons.purchase
mod.update_pending_boon_purchase = Boons.update_pending_purchase
register_realms_boon_rpcs()

return Boons
