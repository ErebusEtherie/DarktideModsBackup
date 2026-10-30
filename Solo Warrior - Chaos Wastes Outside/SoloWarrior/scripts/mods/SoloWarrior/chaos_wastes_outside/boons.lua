local mod = get_mod("SoloWarrior")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")

local Boons = {}
local PRICES = { minoris = 150, majoris = 500 }
local WAVE_ROTATION = { 3, 6, 9 }
local TECH_REMNANT_LOOT_TYPE = "small"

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

function Boons.status()
	local logic = expedition()
	local player, _, persistent = player_and_handler()
	local balance = logic and tech_remnants(logic)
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

function Boons.purchase(kind)
	if kind ~= "minoris" and kind ~= "majoris" then return false, "unknown boon tier" end
	local logic = expedition()
	local player, handler, persistent = player_and_handler()
	if not logic or not player or not handler or not persistent then return false, "Mortis boon system is unavailable" end
	local family_ok, family = pcall(handler.get_buff_family_selected_by_player, handler, player)
	if not family_ok or not family then return false, "choose an archetype first" end
	if State.get().purchase_pending then return false, "a boon purchase is already pending" end
	local minoris_count, majoris_count = available(player, persistent)
	if kind == "minoris" and minoris_count < 1 then return false, "Minoris pool is exhausted" end
	if kind == "majoris" and majoris_count < 3 then return false, "fewer than three Majoris choices remain" end
	local price = PRICES[kind]
	local peer_id = player:peer_id()
	local loot_handler = logic._loot_handler
	local balance = tech_remnants(logic)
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

return Boons
