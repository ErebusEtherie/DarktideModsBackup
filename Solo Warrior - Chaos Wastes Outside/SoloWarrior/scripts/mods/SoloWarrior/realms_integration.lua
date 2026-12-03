local mod = get_mod("SoloWarrior")
local MatchmakingConstants = require("scripts/settings/network/matchmaking_constants")
local HOST_TYPES = MatchmakingConstants.HOST_TYPES
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")

local Integration = {}
local RPC_RUN_CONTEXT = "sw_run_context"
local RPC_RUN_CONTEXT_REQUEST = "sw_run_context_request"
local RPC_RUN_CONTEXT_ACK = "sw_run_context_ack"
local RPC_RUN_CONTEXT_CANCEL = "sw_run_context_cancel"
local RETRY_INTERVAL = 3
local MAX_CONTEXT_RETRIES = 8
local update_pending_transition

local state = mod._realms_integration_state
if not state then
	state = {
		rpc_handlers = {},
		registered = false,
		registration_retry_at = 0,
		known_peers = {},
		run_had_remote_players = false,
		pending_peers = {},
		context_id = 0,
		last_context_id = 0,
		client_context = nil,
		request_at = 0,
	}
	mod._realms_integration_state = state
end
state.registration_retry_at = state.registration_retry_at or 0

local function realms_api()
	local realms = get_mod and get_mod("Realms")
	if type(realms) ~= "table" or type(realms.network_register) ~= "function"
		or type(realms.network_send) ~= "function"
		or type(realms.network_is_available) ~= "function" then
		return nil
	end
	return realms
end

function Integration.role()
	local session = Managers and Managers.multiplayer_session
	if not session or type(session.host_type) ~= "function" then return nil end
	local ok, host_type = pcall(session.host_type, session)
	if not ok or host_type ~= HOST_TYPES.player then return nil end
	local connection = Managers.connection
	if not connection then return nil end
	local host_ok, is_host, client_ok, is_client
	if type(connection.is_host) == "function" then host_ok, is_host = pcall(connection.is_host, connection) end
	if type(connection.is_client) == "function" then client_ok, is_client = pcall(connection.is_client, connection) end
	if host_ok and is_host then return "host" end
	if client_ok and is_client then return "client" end
	return nil
end

function Integration.is_active()
	return Integration.role() ~= nil
end

-- A player-hosted session can still be a one-person Solo Play run. Use the
-- connected human roster, not host_type/role alone, for Solo-only mechanics.
function Integration.has_remote_players()
	local has_remote_players = false
	local connection = Managers and Managers.connection
	if connection and type(connection.is_client) == "function" then
		local ok, is_client = pcall(connection.is_client, connection)
		if ok and is_client == true then has_remote_players = true end
	end

	if not has_remote_players then
		local player_manager = Managers and Managers.player
		if player_manager and type(player_manager.human_players) == "function" then
			local ok, players = pcall(player_manager.human_players, player_manager)
			if ok and type(players) == "table" then
				local count = 0
				for _ in pairs(players) do
					count = count + 1
					if count > 1 then
						has_remote_players = true
						break
					end
				end
			end
		end
	end

	-- Realms reports remote peers only, never the local player.
	if not has_remote_players then
		for _ in pairs(state.known_peers) do
			has_remote_players = true
			break
		end
	end
	if has_remote_players then state.run_had_remote_players = true end
	return state.run_had_remote_players == true
end

function Integration.track_campaign_players()
	if mod._solo_warrior_campaign_active ~= true then return false end
	local multiple = Integration.has_remote_players()
	local player_manager = Managers and Managers.player
	if not multiple and player_manager and type(player_manager.human_players) == "function" then
		local ok, players = pcall(player_manager.human_players, player_manager)
		if ok and type(players) == "table" then
			local count = 0
			for _ in pairs(players) do
				count = count + 1
				if count > 1 then multiple = true; break end
			end
		end
	end
	if multiple then mod._solo_warrior_campaign_had_multiple_players = true end
	return multiple
end

function Integration.reset_campaign_player_history()
	state.run_had_remote_players = false
	mod._solo_warrior_campaign_had_multiple_players = false
end

function Integration.is_authority()
	if Integration.role() ~= "host" then return false end
	local game_session = Managers and Managers.state and Managers.state.game_session
	if not game_session or type(game_session.is_server) ~= "function" then return false end
	local ok, is_server = pcall(game_session.is_server, game_session)
	return ok and is_server == true
end

function Integration.is_host_peer(peer_id)
	if Integration.role() ~= "client" or type(peer_id) ~= "string" then return false end
	local connection = Managers and Managers.connection
	if not connection or type(connection.host) ~= "function" then return false end
	local ok, host_peer_id = pcall(connection.host, connection)
	return ok and type(host_peer_id) == "string"
		and string.lower(peer_id) == string.lower(host_peer_id)
end

function Integration.register_rpc(rpc_name, callback)
	if type(rpc_name) ~= "string" or rpc_name == "" or type(callback) ~= "function" then
		return false, "invalid Realms RPC registration"
	end
	state.rpc_handlers[rpc_name] = callback
	if state.registered then
		local realms = realms_api()
		if not realms then return false, "Realms network API is unavailable" end
		return realms.network_register(mod, rpc_name, callback)
	end
	return true
end

function Integration.send(rpc_name, recipient, ...)
	local realms = realms_api()
	if not realms then return false, "Realms network API is unavailable" end
	local ok, available = pcall(realms.network_is_available)
	if not ok or not available then return false, "Realms network is unavailable" end
	return realms.network_send(mod, rpc_name, recipient, ...)
end

function Integration.available()
	local realms = realms_api()
	if not realms then return false end
	local ok, available = pcall(realms.network_is_available)
	return ok and available == true
end

local function valid_run_context(context)
	if type(context) ~= "table" or context.version ~= tostring(mod.version)
		or type(context.id) ~= "number" or context.id < 1 or context.id ~= math.floor(context.id)
		or type(context.difficulty) ~= "number" or context.difficulty < 0
		or context.difficulty > 3 or context.difficulty ~= math.floor(context.difficulty)
		or type(context.mode) ~= "string" then
		return false
	end
	local campaign_node
	if context.campaign_node_id ~= nil then
		local campaign = mod._campaign_api
		if type(context.campaign_node_id) ~= "string" or not campaign
			or type(campaign.node) ~= "function" then return false end
		campaign_node = campaign.node(context.campaign_node_id)
		if not campaign_node or tonumber(campaign_node.tier) ~= context.difficulty then return false end
	end
	if context.mode == "chaos_wastes_outside" then
		return context.mission_id == "exp_wastes" and type(context.time_of_day) == "string"
			and (context.time_of_day == "day" or context.time_of_day == "dawn" or context.time_of_day == "darkness")
			and type(context.expedition_event_id) == "string"
			and (not campaign_node or campaign_node.launch_handler == "chaos_wastes_outside"
				and campaign_node.time_of_day == context.time_of_day
				and campaign_node.expedition_event == context.expedition_event_id)
	elseif context.mode == "solo_warrior" then
		return type(context.mission_id) == "string" and MissionTemplates[context.mission_id] ~= nil
			and type(context.condition_id) == "string"
			and (context.condition_id == "default" or CircumstanceTemplates[context.condition_id] ~= nil)
			and type(context.expedition_event_id) == "string"
			and (context.expedition_event_id == "none" or context.expedition_event_id == "lightning"
				or context.expedition_event_id == "sand_vortex" or context.expedition_event_id == "nurgle_flies")
			and (not campaign_node or campaign_node.launch_handler == nil
				and mod._campaign_api.mission_id(context.campaign_node_id) == context.mission_id)
	end
	return false
end

local function apply_run_context(context)
	if not valid_run_context(context) then return false, "invalid or incompatible Solo Warrior run context" end
	if context.id < state.last_context_id then return false, "stale Solo Warrior run context" end
	state.run_had_remote_players = false
	local director = mod._director
	if not director or type(director.prepare_multiplayer_run) ~= "function" then
		return false, "Solo Warrior run preparation is unavailable"
	end
	mod:set("difficulty_tier", context.difficulty, false)
	mod._active_difficulty_tier = context.difficulty
	mod._menu_mission_id = context.mission_id
	mod._menu_mode = "custom"
	mod._menu_circumstance_id = context.mode == "chaos_wastes_outside" and "default" or context.condition_id
	mod._menu_expedition_event_id = context.expedition_event_id
	local prepared, reason = director.prepare_multiplayer_run(
		context.mission_id,
		context.difficulty,
		mod._menu_circumstance_id,
		context.expedition_event_id,
		false
	)
	if not prepared then return false, reason end
	mod._solo_warrior_launch_pending = true
	mod._solo_warrior_campaign_active = context.campaign_node_id ~= nil
	mod._solo_warrior_campaign_node_id = context.campaign_node_id
	mod._solo_warrior_campaign_had_multiple_players = false
	mod._solo_warrior_debug_campaign_run = nil
	if context.mode == "chaos_wastes_outside" then
		local prepare_cwo = mod._cwo_prepare_multiplayer
		if type(prepare_cwo) ~= "function" then return false, "Chaos Wastes Outside preparation is unavailable" end
		local cwo_ok, cwo_reason = prepare_cwo({
			mission_id = context.mission_id,
			campaign_node_id = context.campaign_node_id,
			time_of_day = context.time_of_day,
			expedition_event_id = context.expedition_event_id,
		})
		if not cwo_ok then
			if mod._cwo_abort_launch then mod._cwo_abort_launch("remote CWO context rejected") end
			return false, cwo_reason
		end
	end
	state.last_context_id = context.id
	state.client_context = table.clone(context)
	return true
end

function Integration.can_queue_mission_transition()
	if Integration.role() ~= "host" or not Integration.is_authority() then return false end
	local realms = realms_api()
	if not realms or type(realms.queue_mission_transition) ~= "function" then return false end
	return Integration.available()
end

function Integration.queue_mission_transition(mission_context, run_context)
	if not Integration.can_queue_mission_transition() then
		return false, "Realms host transition API is unavailable"
	end
	if type(mission_context) ~= "table" or type(mission_context.mission_name) ~= "string"
		or not MissionTemplates[mission_context.mission_name] or type(run_context) ~= "table"
		or mission_context.mission_name ~= run_context.mission_id then
		return false, "Invalid Solo Warrior Realms mission context"
	end
	local realms = realms_api()
	if not Integration.set_host_run_context(run_context) then
		return false, "Solo Warrior mission context could not be published"
	end
	local director = mod._director
	local prepared, prepare_reason = false, "Solo Warrior host preparation is unavailable"
	if director and type(director.prepare_multiplayer_run) == "function" then
		prepared, prepare_reason = director.prepare_multiplayer_run(run_context.mission_id, run_context.difficulty,
			run_context.mode == "chaos_wastes_outside" and "default" or run_context.condition_id,
			run_context.expedition_event_id, true)
	end
	if not prepared then
		Integration.send(RPC_RUN_CONTEXT_CANCEL, "others")
		Integration.clear_run_context()
		if director and type(director.restore_bot_restrictions) == "function" then director.restore_bot_restrictions() end
		if director and type(director.reset) == "function" then director.reset() end
		mod:error("Solo Warrior could not prepare the Realms host transition: %s", tostring(prepare_reason))
		return false, tostring(prepare_reason or "Solo Warrior host preparation failed")
	end
	if run_context.mode == "chaos_wastes_outside" then
		local prepare_cwo = mod._cwo_prepare_multiplayer
		local cwo_ok, cwo_reason = false, "Expedition preparation is unavailable"
		if type(prepare_cwo) == "function" then
			cwo_ok, cwo_reason = prepare_cwo({
				mission_id = run_context.mission_id,
				campaign_node_id = run_context.campaign_node_id,
				time_of_day = run_context.time_of_day,
				expedition_event_id = run_context.expedition_event_id,
			})
		end
		if not cwo_ok then
			Integration.send(RPC_RUN_CONTEXT_CANCEL, "others")
			Integration.clear_run_context()
			if mod._cwo_abort_launch then mod._cwo_abort_launch("Realms Expedition preparation failed") end
			if director and type(director.restore_bot_restrictions) == "function" then director.restore_bot_restrictions() end
			if director and type(director.reset) == "function" then director.reset() end
			mod:error("Solo Warrior could not prepare the Realms Expedition transition: %s", tostring(cwo_reason))
			return false, tostring(cwo_reason or "Expedition preparation failed")
		end
	end
	local campaign_node_id = run_context.campaign_node_id
	mod._solo_warrior_campaign_active = campaign_node_id ~= nil
	mod._solo_warrior_campaign_node_id = campaign_node_id
	mod._solo_warrior_campaign_had_multiple_players = false
	mod._solo_warrior_debug_campaign_run = nil
	mod._solo_warrior_launch_pending = nil
	mod._solo_warrior_realms_transition_pending = true
	mod._solo_warrior_campaign_launch_pending = nil
	mod._solo_warrior_campaign_launch_node_id = nil
	mod._solo_warrior_campaign_debug_launch = nil
	state.pending_transition = {
		mission_context = table.clone(mission_context),
		context_id = state.host_context and state.host_context.id,
		deadline = os.clock() + RETRY_INTERVAL * MAX_CONTEXT_RETRIES + 6,
		mode = run_context.mode,
	}
	if update_pending_transition then update_pending_transition() end
	return true
end

update_pending_transition = function()
	local transition = state.pending_transition
	if not transition or Integration.role() ~= "host" then return end
	local waiting = false
	for peer_id in pairs(state.known_peers) do
		local peer = state.pending_peers[peer_id]
		if peer and peer.rejected then
			transition.failure = "A Realms peer rejected Solo Warrior run context"
			break
		elseif not peer or not peer.acked then
			waiting = true
		end
	end
	if transition.failure or waiting and os.clock() >= transition.deadline then
		local reason = transition.failure or "Timed out waiting for Realms peers to prepare Solo Warrior"
		state.pending_transition = nil
		Integration.send(RPC_RUN_CONTEXT_CANCEL, "others")
		Integration.clear_run_context()
		mod._solo_warrior_realms_transition_pending = nil
		if transition.mode == "chaos_wastes_outside" and mod._cwo_abort_launch then
			mod._cwo_abort_launch("Realms peer preparation failed")
		end
		local director = mod._director
		if director and type(director.restore_bot_restrictions) == "function" then director.restore_bot_restrictions() end
		if director and type(director.reset) == "function" then director.reset() end
		mod:echo(reason)
		return
	end
	if waiting then return end
	local realms = realms_api()
	if not realms or type(realms.queue_mission_transition) ~= "function" then
		transition.failure = "Realms mission-transition API became unavailable"
		update_pending_transition()
		return
	end
	local ok, queued, reason = pcall(realms.queue_mission_transition, mod, transition.mission_context)
	if not ok or queued ~= true then
		state.pending_transition = nil
		Integration.send(RPC_RUN_CONTEXT_CANCEL, "others")
		Integration.clear_run_context()
		mod._solo_warrior_realms_transition_pending = nil
		if transition.mode == "chaos_wastes_outside" and mod._cwo_abort_launch then
			mod._cwo_abort_launch("Realms rejected mission transition")
		end
		local director = mod._director
		if director and type(director.restore_bot_restrictions) == "function" then director.restore_bot_restrictions() end
		if director and type(director.reset) == "function" then director.reset() end
		mod:echo(tostring(reason or queued or "Realms rejected mission transition"))
		return
	end
	state.pending_transition = nil
end

local function send_context_to_peer(peer_id)
	local context = state.host_context
	if not context or type(peer_id) ~= "string" or not state.known_peers[peer_id] then return false end
	local now = os.clock()
	local pending = state.pending_peers[peer_id]
	if pending and (pending.acked or pending.rejected or now < pending.retry_at
		or pending.attempts >= MAX_CONTEXT_RETRIES) then
		return pending.acked == true
	end
	pending = pending or { attempts = 0 }
	pending.attempts = pending.attempts + 1
	pending.retry_at = now + RETRY_INTERVAL
	state.pending_peers[peer_id] = pending
	local sent = Integration.send(RPC_RUN_CONTEXT, peer_id, context)
	pending.last_send_accepted = sent == true
	return sent == true
end

function Integration.set_host_run_context(context)
	if type(context) ~= "table" then return false end
	state.run_had_remote_players = false
	state.context_id = state.context_id + 1
	context.id = state.context_id
	context.version = tostring(mod.version)
	if not valid_run_context(context) then
		mod:error("Refused invalid Realms run context")
		return false
	end
	state.host_context = table.clone(context)
	state.pending_peers = {}
	if Integration.role() == "host" and Integration.available() then
		for peer_id in pairs(state.known_peers) do send_context_to_peer(peer_id) end
	end
	return true
end

function Integration.clear_run_context()
	state.host_context = nil
	state.run_had_remote_players = false
	state.pending_peers = {}
	state.pending_transition = nil
	state.last_context_id = 0
	state.client_context = nil
	state.request_at = 0
end

local function register_handlers()
	if state.registered then return end
	local realms = realms_api()
	if not realms then return end
	local function register(rpc_name, callback)
		local ok, reason = realms.network_register(mod, rpc_name, callback)
		if not ok then mod:error("Could not register Realms RPC %s: %s", rpc_name, tostring(reason)) end
	end
	register(RPC_RUN_CONTEXT, function(sender_peer_id, context)
		if not Integration.is_host_peer(sender_peer_id) then return end
		local applied, reason
		if valid_run_context(context) and state.client_context and context.id == state.last_context_id then
			applied = true
		else
			applied, reason = apply_run_context(context)
		end
		if not applied then mod:error("Rejected Realms Solo Warrior context: %s", tostring(reason)) end
		Integration.send(RPC_RUN_CONTEXT_ACK, "host", context and context.id or 0, applied == true, tostring(reason or ""))
	end)
	register(RPC_RUN_CONTEXT_REQUEST, function(sender_peer_id)
		if Integration.role() == "host" then send_context_to_peer(sender_peer_id) end
	end)
	register(RPC_RUN_CONTEXT_ACK, function(sender_peer_id, context_id, accepted, reason)
		if Integration.role() ~= "host" or type(context_id) ~= "number"
			or type(accepted) ~= "boolean" then return end
		local pending = state.pending_peers[sender_peer_id]
		if pending and state.host_context and context_id == state.host_context.id then
			pending.acked = accepted
			pending.rejected = not accepted
			pending.reason = type(reason) == "string" and string.sub(reason, 1, 160) or nil
			if not accepted then
				mod:error("Realms peer %s rejected Solo Warrior run context: %s",
					tostring(sender_peer_id), tostring(pending.reason))
			end
		end
	end)
	register(RPC_RUN_CONTEXT_CANCEL, function(sender_peer_id)
		if not Integration.is_host_peer(sender_peer_id) then return end
		state.client_context = nil
		state.last_context_id = 0
		mod._solo_warrior_realms_transition_pending = nil
		mod._solo_warrior_launch_pending = nil
		if mod._cwo_abort_launch then mod._cwo_abort_launch("Realms mission transition cancelled") end
		local director = mod._director
		if director and type(director.restore_bot_restrictions) == "function" then director.restore_bot_restrictions() end
		if director and type(director.reset) == "function" then director.reset() end
	end)
	for rpc_name, callback in pairs(state.rpc_handlers) do register(rpc_name, callback) end
	state.registered = true
	if type(realms.network_on_peer_joined) == "function" then
		local ok, reason = realms.network_on_peer_joined(mod, function(peer_id)
			state.known_peers[peer_id] = true
			if Integration.role() == "host" then
				send_context_to_peer(peer_id)
			elseif Integration.is_host_peer(peer_id) then
				Integration.send(RPC_RUN_CONTEXT_REQUEST, "host")
			end
		end)
		if not ok then mod:error("Could not register Realms peer-joined callback: %s", tostring(reason)) end
	end
	if type(realms.network_on_peer_left) == "function" then
		local ok, reason = realms.network_on_peer_left(mod, function(peer_id)
			state.known_peers[peer_id] = nil
			state.pending_peers[peer_id] = nil
		end)
		if not ok then mod:error("Could not register Realms peer-left callback: %s", tostring(reason)) end
	end
end

local function install_debug_loadout_override()
	local realms = get_mod and get_mod("Realms")
	local session = realms and realms._session
	if not session or type(session.loadout_changes_allowed) ~= "function"
		or session._solo_warrior_debug_loadout_hooked then
		return
	end
	session._solo_warrior_debug_loadout_hooked = true

	-- Realms owns profile sync. Permit its host to use the loadout screen during
	-- an explicitly launched Solo Warrior mission only when Debug Mode is on.
	-- Guests continue to follow the host's advertised Realms setting.
	mod:hook(session, "loadout_changes_allowed", function(func, ...)
		local mechanism = Managers and Managers.mechanism and Managers.mechanism._mechanism
		local data = mechanism and mechanism._mechanism_data
		local solo_warrior_mission = mod._solo_warrior_run_active == true
			and mod._solo_warrior_mission_id ~= nil
			and data and data.mission_name == mod._solo_warrior_mission_id
		if solo_warrior_mission and mod:get("show_progress_debug") == true
			and Integration.role() == "host" then
			return true
		end
		return func(...)
	end)
end

function Integration.on_all_mods_loaded()
	register_handlers()
	install_debug_loadout_override()
end

function Integration.update(dt)
	if not state.registered and os.clock() >= state.registration_retry_at then
		state.registration_retry_at = os.clock() + RETRY_INTERVAL
		register_handlers()
	end
	local role = Integration.role()
	if role == "host" and state.host_context and Integration.available() then
		for peer_id in pairs(state.known_peers) do
			local pending = state.pending_peers[peer_id]
			if not pending or not pending.acked and not pending.rejected
				and pending.attempts < MAX_CONTEXT_RETRIES and os.clock() >= (pending.retry_at or 0) then
				send_context_to_peer(peer_id)
			end
		end
	elseif role == "client" and not state.client_context then
		local now = os.clock()
		if now >= (state.request_at or 0) and Integration.available() then
			state.request_at = now + RETRY_INTERVAL
			Integration.send(RPC_RUN_CONTEXT_REQUEST, "host")
		end
	end
	if update_pending_transition then update_pending_transition() end
end

mod._realms_integration = Integration
return Integration
