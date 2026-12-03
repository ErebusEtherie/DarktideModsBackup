local mod = get_mod("realms_loadout")
if mod._loadout_transaction then return mod._loadout_transaction end

local ProfileUtils = require("scripts/utilities/profile_utils")
local os = Mods.lua.os
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local PeerEvents = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_peer_events")
-- A new RPC name keeps incompatible clients out of this acknowledgement protocol.
local RPC = "loadout_transaction_v4"
local PROTOCOL = 3
local Promise = require("scripts/foundation/utilities/promise")
local MAX_ID, MAX_WIRE_SIZE = 2147483647, 92 * 1024
local LOCAL_BUILD_WAIT_REASONS = {
	player_loading = true, workspace_transition = true, official_write_pending = true,
	rules_loading = true, catalog_loading = true, loading = true, item_loading = true,
}
local lifetime = mod:persistent_table("loadout_transaction_lifetime")
local state = {
	role = "local", serial = 0, dirty = true,
	peers = {}, peer_sessions = {}, retired_sessions = {}, retired_hosts = {},
	context_pending = true, build_pending = true,
}
local ProfileSection
local advance
local scheduled
local function changed(peer)
	if mod.realms_loadout_status_changed then mod.realms_loadout_status_changed(peer) end
	if Storage.pending_official_open and Storage.official_handoff_changed then Storage.official_handoff_changed() end
end
local function schedule(peer)
	if not scheduled then
		local affected = {}
		scheduled = affected
		Promise.resolved():next(function()
			if scheduled ~= affected then return end
			scheduled = nil
			if mod:is_enabled() then advance(affected) end
		end)
	end
	if peer then scheduled[peer] = true end
end
mod._realms_loadout_transaction_v2 = true

local function normalize_peer_id(peer)
	return peer and string.lower(tostring(peer)) or nil
end
local function network_active()
	return Network and type(Network.is_active) == "function" and Network.is_active() or false
end
local function local_peer_id()
	-- The Lua API exists before its native client, and survives its shutdown.
	if not network_active() then return nil end
	local peer = normalize_peer_id(Network.peer_id())
	return peer ~= "" and peer or nil
end
local function realms_mod()
	local realms = get_mod("Realms")
	return realms and realms:is_enabled() and realms or nil
end
local function preparation()
	local realms = realms_mod()
	return realms and realms._preparation
end
local function preparation_active()
	local controller = preparation()
	return controller and controller.phase() == "waiting" or false
end
local function changes_allowed()
	return Storage.realms_profile_changes_allowed()
end
local function local_transaction_mode()
	local mode, reason = Storage.transaction_mode()
	local intent, transaction = state.intent, state.local_tx
	if mode and intent and intent.select_workspace == "realms"
		and not (transaction and transaction.intent == intent and transaction.status == "rejected") then return "realms" end
	return mode, reason
end
local function current_connection()
	local manager = Managers.connection
	return manager and (manager._connection_host or manager._connection_client)
end
local function player_for_peer(peer, id)
	local manager = Managers.player
	return manager and (manager:player(peer, id) or manager:player(normalize_peer_id(peer), id))
end
local function local_player()
	return Managers.player and Managers.player:local_player_safe(1)
end
local function synchronizer()
	return state.connection and state.role == "host" and state.connection:profile_synchronizer()
end
local function queued_profile(sync, player)
	local updates = sync and sync._profile_updates
	local peer = player:peer_id()
	local by_player = updates and (updates[peer] or updates[normalize_peer_id(peer)])
	return by_player and by_player[player:local_player_id()]
end
local function new_session(peer)
	if not peer then return nil end
	lifetime.generation = (lifetime.generation or 0) + 1
	return peer .. ":" .. tostring(os.time()) .. ":" .. tostring(lifetime.generation)
end
local function integer(value, minimum, maximum)
	return type(value) == "number" and value % 1 == 0 and value >= minimum and value <= maximum
end
local function token(value)
	return type(value) == "string" and #value > 0 and #value <= 128
end
local function identity(player)
	return { account_id = player:account_id(), character_id = player:character_id(), local_player_id = player:local_player_id() }
end
local function equal(a, b)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for key, value in pairs(a) do if not equal(value, b[key]) then return false end end
	for key in pairs(b) do if a[key] == nil then return false end end
	return true
end
local function profile_section()
	if not ProfileSection then
		local realms = realms_mod()
		ProfileSection = realms and realms:io_dofile("Realms/scripts/mods/Realms/protocol/snapshot/profile")
	end
	return ProfileSection
end
local function pack_profile(profile)
	local section = profile_section()
	if not section then return nil, "profile_protocol_unavailable" end
	local ok, snapshot = pcall(section.capture_profile, profile)
	if not ok then return nil, "profile_encode" end
	local valid, reason = section.validate(snapshot, { characterId = profile.character_id })
	return valid and snapshot or nil, reason
end
local function unpack_profile(snapshot, character_id)
	local section = profile_section()
	if not section then return nil, "profile_protocol_unavailable" end
	local validated, reason = section.validate(snapshot, { characterId = character_id })
	if not validated then return nil, reason end
	local ok, profile = pcall(ProfileUtils.unpack_profile, ProfileUtils.combine_network_chunks(validated.profile_chunks))
	if not ok or type(profile) ~= "table" then return nil, "profile_decode" end
	return profile
end
local function send(peer, message)
	if not network_active() or not state.session then return false, "network_unavailable" end
	local realms = realms_mod()
	if not realms or type(realms.network_send) ~= "function" then return false, "network_unavailable" end
	message.protocol = PROTOCOL
	return realms.network_send(mod, RPC, peer, message)
end
local function hello()
	state.discovery_sent = true
	local _, reason = send(state.host, { type = "hello", client_session = state.session, host_session = state.host_session })
	state.unsupported = reason == "target_rpc_unsupported"
end
local function request(peer, resubmit, client_session)
	client_session = client_session or state.peer_sessions[peer]
	return send(peer, {
		type = "request", host_session = state.session, client_session = client_session,
		enrolled = client_session ~= nil and client_session == state.peer_sessions[peer],
		resubmit = resubmit == true,
	})
end
local function send_result(peer, transaction)
	return send(peer, {
		type = "result", host_session = state.session, client_session = transaction.message.client_session,
		transaction_id = transaction.transaction_id, mode = transaction.message.mode,
		accepted = transaction.status == "committed", committed = transaction.status == "committed",
		retry = transaction.status == "waiting", reason = transaction.reason,
		profile = transaction.status == "committed" and transaction.snapshot or nil,
	})
end
local function forget_peer(peer)
	state.peers[peer], state.peer_sessions[peer], state.retired_sessions[peer] = nil, nil, nil
	mod.realms_loadout_forget_catalog_transaction(peer)
end
local function valid_submit(message)
	local id = message.identity
	return integer(message.transaction_id, 1, MAX_ID)
		and type(id) == "table" and token(id.account_id) and token(id.character_id)
		and integer(id.local_player_id, 1, 4)
		and (message.mode == "official" or message.mode == "realms"
			and integer(message.rules_revision, 0, MAX_ID)
			and type(message.profile) == "table" and type(message.catalog) == "table" and type(message.build) == "table")
end
local function live_matches(transaction, peer)
	local player = player_for_peer(peer, transaction.message.identity.local_player_id)
	local sync = synchronizer()
	if not player or player.__deleted or not equal(identity(player), transaction.message.identity) then return false end
	if sync and (queued_profile(sync, player) or not sync:peer_profiles_synced(player:peer_id())) then return false end
	if transaction.message.mode == "official" then return true end
	if state.role == "host" and transaction.message.rules_revision ~= mod.realms_loadout_transaction_rules_revision(peer) then return false end
	return transaction.target and Storage.profiles_match(player:profile(), transaction.target, true) or false
end

-- ConnectionHost owns the native synchronizer AND the initial snapshots used
-- for later joiners. Applying only to its synchronizer leaves those snapshots stale.
local function apply_host(transaction, peer)
	if not changes_allowed() then return false, "profile_changes_disallowed" end
	if mod._realms_profile_writes_suspended then return false, "profile_writes_suspended", true end
	local message = transaction.message
	if peer == local_peer_id() and local_transaction_mode() ~= message.mode then
		return false, "workspace_transition", true
	end
	local player = player_for_peer(peer, message.identity.local_player_id)
	if not player or player.__deleted then return false, "player_loading", true end
	if not equal(identity(player), message.identity) then return false, "identity" end
	if message.mode == "official" then
		transaction.status = "applying"
		transaction.needs_check = true
		return true
	end
	local profile, reason = unpack_profile(message.profile, message.identity.character_id)
	if not profile then return false, reason end
	local canonical, catalog_error, catalog_retry, catalog = mod.realms_loadout_apply_catalog_transaction(peer, message.catalog, profile)
	if not canonical then return false, catalog_error, catalog_retry end
	local captured = peer == local_peer_id() and transaction.intent and transaction.intent.talents or nil
	local transformed, talent_error, talent_retry = mod.realms_loadout_apply_talent_transaction(
		peer, message.identity.local_player_id, canonical, message.build, message.rules_revision, captured)
	if not transformed then return false, talent_error, talent_retry end
	local snapshot, pack_error = pack_profile(transformed)
	if not snapshot then return false, pack_error end
	canonical, reason = unpack_profile(snapshot, message.identity.character_id)
	if not canonical then return false, reason end
	local connection, sync = state.connection, synchronizer()
	if not sync then return false, "synchronizer_loading", true end
	local channel
	if peer ~= local_peer_id() then
		for channel_id, connected_peer in pairs(connection:connected_peers()) do
			if normalize_peer_id(connected_peer) == peer then channel = channel_id break end
		end
		if not channel then return false, "peer_loading", true end
	end
	local previous = mod._realms_profile_apply_context
	mod._realms_profile_apply_context = {
		owner = "realms_loadout", source = "loadout_transaction", suppress_profile_transforms = true,
	}
	local called, applied, apply_error
	if channel then
		called, applied, apply_error = pcall(connection.update_remote_profile, connection,
			channel, player:peer_id(), message.identity.local_player_id, canonical, snapshot.chunks)
	else
		called, applied, apply_error = pcall(connection.update_local_profile, connection, message.identity.local_player_id, canonical)
	end
	mod._realms_profile_apply_context = previous
	if not called or not applied then return false, tostring(called and apply_error or applied), true end
	transaction.target = queued_profile(sync, player) or canonical
	transaction.snapshot, transaction.catalog = snapshot, catalog
	transaction.status = "applying"
	transaction.needs_check = true
	return true
end
local function attempt_host(transaction, peer)
	local ok, reason, retry = apply_host(transaction, peer)
	if not ok then
		transaction.status, transaction.reason = retry and "waiting" or "rejected", reason
		if not retry and transaction.intent then transaction.intent.select_workspace, transaction.select_workspace = nil, nil end
		if peer ~= local_peer_id() then send_result(peer, transaction) end
	end
end
local function receive_submit(peer, message)
	if state.role ~= "host" or message.host_session ~= state.session
		or message.client_session ~= state.peer_sessions[peer] or not token(message.client_session)
		or not valid_submit(message) then return end
	local current = state.peers[peer]
	if current and message.transaction_id <= (current.transaction_id or 0) then
		if message.transaction_id == current.transaction_id then
			if current.status == "committed" and live_matches(current, peer) or current.status == "rejected" then
				send_result(peer, current)
			elseif current.status == "waiting" then
				attempt_host(current, peer)
				if current.needs_check then schedule(peer) end
				changed(peer)
			elseif current.status == "awaiting" and current.reason ~= "rules_changed" and changes_allowed() then request(peer, true) end
		end
		return
	end
	local transaction = { message = message, transaction_id = message.transaction_id, status = "waiting" }
	state.peers[peer] = transaction
	attempt_host(transaction, peer)
	if transaction.needs_check then schedule(peer) end
	changed(peer)
end
local function current_context()
	local realms = realms_mod()
	local session = realms and realms._session
	local connection, role = current_connection(), "local"
	if network_active() and connection and session then
		if session:is_active_host() then role = "host"
		elseif session:is_active_client() then role = "client" end
	end
	local peer = role ~= "local" and local_peer_id() or nil
	if not peer then connection, role = nil, "local" end
	local host = role == "client" and normalize_peer_id(Managers.connection:host()) or nil
	return connection, role, host, peer
end
local function same_context(connection, role, host, peer)
	return connection == state.connection and role == state.role and host == state.host and peer == state.peer
end
local function receive(peer, message)
	if not mod:is_enabled() or type(message) ~= "table" or message.protocol ~= PROTOCOL then return end
	-- Connection callbacks can queue the reset just before a packet from the old room arrives.
	if not same_context(current_context()) then
		mod.loadout_transaction_context_changed()
		return
	end
	peer = normalize_peer_id(peer)
	if message.type == "hello" and state.role == "host" and token(message.client_session) then
		local retired = state.retired_sessions[peer] or {}
		if retired[message.client_session] then return end
		if message.host_session ~= state.session then
			-- Discovery is not participation: registered RPCs survive DMF disable,
			-- and an old hello can outlive either endpoint's enabled lifetime.
			request(peer, false, message.client_session)
			return
		end
		local previous = state.peer_sessions[peer]
		if previous ~= message.client_session then
			if previous then retired[previous] = true end
			state.retired_sessions[peer], state.peer_sessions[peer] = retired, message.client_session
			state.peers[peer] = { status = "awaiting", transaction_id = 0 }
			mod.realms_loadout_forget_catalog_transaction(peer)
			changed(peer)
		end
		request(peer, false)
	elseif message.type == "request" and state.role == "client" and peer == state.host
		and token(message.host_session) and not state.retired_hosts[message.host_session]
		and (message.client_session == nil or message.client_session == state.session) then
		local new_host = state.host_session ~= message.host_session
		if new_host then
			if state.host_session then
				state.retired_hosts[state.host_session] = true
				state.intent, state.capture_pending = nil, changes_allowed()
			end
			state.host_session, state.local_tx, state.committed_profile = message.host_session, nil, nil
			state.reason = nil
		end
		state.host_supported = message.enrolled == true and message.client_session == state.session
		state.unsupported = false
		if changes_allowed() then
			state.dirty = new_host or message.resubmit == true or state.dirty
			state.force_resubmit = message.resubmit == true or state.force_resubmit
		end
		if not state.host_supported then hello() end
		state.build_pending = true
		schedule()
		changed(local_peer_id())
	elseif message.type == "submit" then
		receive_submit(peer, message)
	elseif message.type == "pause" and state.role == "host" and message.host_session == state.session
		and token(message.client_session) and message.client_session == state.peer_sessions[peer]
		and integer(message.transaction_id, 1, MAX_ID)
		and message.transaction_id > (state.peers[peer] and state.peers[peer].transaction_id or 0) then
		state.peers[peer] = {
			status = "awaiting", reason = "workspace_transition", transaction_id = message.transaction_id,
		}
		changed(peer)
	elseif message.type == "leave" and state.role == "host"
		and message.host_session == state.session and message.client_session == state.peer_sessions[peer] then
		local retired = state.retired_sessions[peer] or {}
		retired[message.client_session] = true
		state.retired_sessions[peer] = retired
		state.peers[peer], state.peer_sessions[peer] = nil, nil
		mod.realms_loadout_forget_catalog_transaction(peer)
		changed(peer)
	elseif message.type == "result" and state.role == "client" and peer == state.host
		and message.host_session == state.host_session and message.client_session == state.session
		and state.local_tx and message.transaction_id == state.local_tx.transaction_id
		and message.mode == state.local_tx.message.mode then
		local transaction = state.local_tx
		if transaction.status == "committed" then return end
		if message.accepted == true and message.committed == true then
			if message.mode == "realms" then
				local profile, reason = unpack_profile(message.profile, transaction.message.identity.character_id)
				if not profile then transaction.reason = reason return end
				transaction.target = profile
			end
			transaction.status, transaction.reason = "confirming", nil
			transaction.needs_check = true
			schedule(local_peer_id())
		elseif message.retry == true then
			transaction.status, transaction.reason = "submitting", message.reason
		else
			transaction.status, transaction.reason = "rejected", tostring(message.reason or "rejected")
			if transaction.intent then transaction.intent.select_workspace, transaction.select_workspace = nil, nil end
		end
		changed(local_peer_id())
	end
end
local function register_network(replay)
	local realms = realms_mod()
	if not realms or type(realms.network_register) ~= "function" then return false end
	PeerEvents.install(realms)
	if state.network_registered ~= realms then
		if not realms.network_register(mod, RPC, receive) then return false end
		state.network_registered, replay = realms, true
	end
	if replay then
		PeerEvents.set_joined("loadout_transaction", function (peer)
			if not same_context(current_context()) then return end
			peer = normalize_peer_id(peer)
			if state.role == "host" then
				-- A successful send only confirms RPC registration, not enablement.
				request(peer, false)
			elseif state.role == "client" and peer == state.host then hello() end
			schedule(peer)
		end)
		PeerEvents.set_left("loadout_transaction", function (peer)
			if not same_context(current_context()) then return end
			peer = normalize_peer_id(peer)
			forget_peer(peer)
			if state.role == "client" and peer == state.host then
				state.host_supported, state.host_session, state.local_tx = false, nil, nil
			end
			changed(peer)
		end)
	end
	return true
end
local function sync_context()
	local connection, role, host, peer = current_context()
	if same_context(connection, role, host, peer) then return false end
	state.peer = peer
	state.connection, state.role, state.host, state.session = connection, role, host, new_session(peer)
	state.host_session, state.host_supported, state.unsupported, state.discovery_sent = nil, false, false, false
	state.local_tx, state.committed_profile = nil, nil
	state.peers, state.peer_sessions, state.retired_sessions = {}, {}, {}
	state.retired_hosts = {}
	state.serial, state.dirty, state.force_resubmit = 0, true, false
	state.intent, state.capture_pending = nil, true
	state.build_pending = true
	state.observed_mode, state.in_preparation = nil, nil
	state.reason = nil
	mod.realms_loadout_forget_catalog_transaction()
	return true
end
local function capture_local_intent(context)
	local player = local_player()
	if not player or player.__deleted then return nil, "player_loading" end
	local mode, reason = Storage.transaction_mode()
	if not mode then return nil, reason end
	local select_workspace = context and context.select_workspace == "realms" and "realms" or nil
	local intent = { mode = select_workspace or mode, identity = identity(player), select_workspace = select_workspace }
	state.observed_mode = mode
	mode = intent.mode
	if mode == "realms" then
		-- Saving drafts and asking to apply them are separate operations. Freeze
		-- all editable inputs now, including while catalog/rule loading delays build.
		local resolved = context and context.resolved or Storage.resolve_active_loadout(player:profile())
		if not resolved or not resolved.preset_id then return nil, "no saved Realms loadout" end
		if resolved.profile.character_id ~= player:character_id() then return nil, "workspace_transition" end
		intent.profile = table.clone_instance(resolved.profile)
		intent.talents = resolved.talents and table.clone_instance(resolved.talents)
		local sync = Storage.singleplayer_synchronizer()
		if sync then
			local target, _, _, reason = mod.realms_loadout_build_talent_transaction(intent.profile, intent.talents)
			if not target then return false, reason end
			local applied, apply_error = mod.realms_loadout_override_owned_profile(sync, player, player:local_player_id(), target, "singleplayer_loadout")
			if not applied then return false, apply_error end
			Storage.begin_realms_takeover(player, queued_profile(sync, player) or target)
			Storage.pending_official_open = nil
			mod._realms_active_workspace = "realms"
			return true
		end
	end
	if select_workspace == "realms" then Storage.pending_official_open = nil end
	if context then state.in_preparation = preparation_active() end
	state.intent, state.capture_pending = intent, false
	state.dirty = true
	state.build_pending = true
	return true
end
local function build_local_submission()
	local intent = state.intent
	local player = local_player()
	if not player or player.__deleted then return nil, "player_loading" end
	local mode, reason = local_transaction_mode()
	if not mode then return nil, reason end
	if not intent or mode ~= intent.mode or not equal(identity(player), intent.identity) then return nil, "workspace_transition" end
	if intent.message then return table.clone_instance(intent.message), nil, intent.target, intent.catalog end
	local message = { type = "submit", mode = mode, identity = table.clone_instance(intent.identity) }
	if mode == "official" then intent.message = message return table.clone_instance(message) end
	local transformed, build, revision, talent_error = mod.realms_loadout_build_talent_transaction(
		table.clone_instance(intent.profile), intent.talents)
	if not transformed then return nil, talent_error end
	local catalog, _, catalog_error = mod.realms_loadout_transaction_catalog(transformed)
	if not catalog then return nil, catalog_error end
	local canonical, reason, _, prepared = mod.realms_loadout_apply_catalog_transaction(local_peer_id(), catalog, transformed)
	if not canonical then return nil, reason end
	local snapshot, pack_error = pack_profile(canonical)
	if not snapshot then return nil, pack_error end
	message.profile, message.catalog, message.build, message.rules_revision = snapshot, catalog, build, revision
	local encoded, wire = pcall(cjson.encode, message)
	if not encoded or #wire > MAX_WIRE_SIZE then return nil, "transaction_oversized" end
	intent.message, intent.target, intent.catalog = message, canonical, prepared
	return table.clone_instance(message), nil, canonical, prepared
end
local function same_intent(transaction, message, target)
	if not transaction or transaction.message.mode ~= message.mode
		or not equal(transaction.message.identity, message.identity) then return false end
	if transaction.status == "rejected" and transaction.reason == "profile_changes_disallowed" then return false end
	if message.mode == "official" then return true end
	return transaction.message.rules_revision == message.rules_revision
		and equal(transaction.message.build, message.build) and equal(transaction.message.catalog, message.catalog)
		and Storage.profiles_match(transaction.request_profile, target, true)
end
local function set_local_build_reason(reason)
	local previous = state.reason
	if reason == previous then return end
	state.reason = reason
	if reason then
		local log = LOCAL_BUILD_WAIT_REASONS[reason] and mod.debug or mod.warning
		log(mod, "Loadout transaction local submission pending: role=%s reason=%s", state.role, tostring(reason))
	elseif previous then
		-- Building a message again does not mean native replication has committed it.
		local log = LOCAL_BUILD_WAIT_REASONS[previous] and mod.debug or mod.info
		log(mod, "Loadout transaction local submission built again: role=%s previous_reason=%s", state.role, tostring(previous))
	end
end
local function refresh_local()
	if not state.build_pending or state.role == "local" or not changes_allowed() then return end
	state.build_pending = false
	if state.capture_pending then
		local captured, reason = capture_local_intent()
		if not captured then state.dirty = true set_local_build_reason(reason) return end
	end
	if not state.intent or not state.dirty and not state.force_resubmit then return end
	if state.force_resubmit then state.intent.message = nil end
	local message, reason, target, catalog = build_local_submission()
	if not message then state.dirty = true set_local_build_reason(reason) return end
	set_local_build_reason(nil)
	state.dirty = false
	if same_intent(state.local_tx, message, target) and not state.force_resubmit then return end
	if state.role == "client" and not state.host_session then
		if message.mode ~= "official" or not state.unsupported then state.dirty = true return end
	end
	state.force_resubmit = false
	state.serial = state.serial + 1
	if state.serial > MAX_ID then
		state.session, state.serial = new_session(local_peer_id()), 1
		state.host_session, state.host_supported, state.dirty = nil, false, true
		return
	end
	if message.mode == "realms" then Storage.begin_realms_takeover(local_player(), target) end
	message.transaction_id, message.client_session = state.serial, state.session
	message.host_session = state.role == "host" and state.session or state.host_session
	local transaction = {
		message = message, transaction_id = state.serial, request_profile = target, target = target,
		catalog = catalog, status = "submitting",
		select_workspace = state.intent.select_workspace, intent = state.intent,
	}
	state.local_tx, state.committed_profile = transaction, nil
	if state.role == "host" then attempt_host(transaction, local_peer_id())
	elseif state.unsupported and message.mode == "official" then
		transaction.status, transaction.needs_check = "confirming", true
	end
	changed(local_peer_id())
end
local function commit_local(transaction)
	local mode = transaction.message.mode
	if local_transaction_mode() ~= mode then return end
	if not Storage.commit_loadout_transaction(transaction.target, mode, { select_workspace = transaction.select_workspace }) then return end
	state.observed_mode = mode
	transaction.status, transaction.reason = "committed", nil
	state.committed_profile = mode == "realms" and table.clone_instance(transaction.target) or nil
	if mode == "realms" then mod.realms_loadout_commit_catalog_transaction(local_peer_id(), transaction.catalog)
	else mod.realms_loadout_forget_catalog_transaction(local_peer_id()) end
end
local function check_transaction(transaction, peer, own)
	if not transaction or not transaction.message or not transaction.needs_check then return end
	transaction.needs_check = false
	local matches = live_matches(transaction, peer)
	local sync, player = synchronizer(), player_for_peer(peer, transaction.message.identity.local_player_id)
	local idle = player and not player.__deleted and sync
		and not queued_profile(sync, player) and sync:peer_profiles_synced(player:peer_id())
	-- A native write can supersede the first submission too. Only detect this
	-- after synchronization is idle; package/replication work is not a conflict.
	local applying_conflict = transaction.status == "applying" and idle and not matches
	if changes_allowed() and ((transaction.status == "committed" and not matches) or applying_conflict) then
		transaction.status, transaction.reason = "awaiting", "profile_changed_after_commit"
		if own then
			state.committed_profile, state.force_resubmit, state.dirty, state.build_pending = nil, true, true, true
			schedule(peer)
		else request(peer, true) end
	elseif transaction.status == "applying" or transaction.status == "confirming" then
		if matches then
			if own then commit_local(transaction)
			else
				transaction.status = "committed"
				if transaction.message.mode == "realms" then mod.realms_loadout_commit_catalog_transaction(peer, transaction.catalog)
				else mod.realms_loadout_forget_catalog_transaction(peer) end
				send_result(peer, transaction)
			end
		end
	end
end
local function discard_blocked()
	state.build_pending = false
	-- A later permission grant does not authorize edits made while blocked.
	state.capture_pending = false
	state.dirty, state.force_resubmit = false, false
	local current = state.local_tx
	if current and current.intent ~= state.intent then state.intent = current.intent end
	if state.intent and not (current and (current.status == "applying" or current.status == "confirming")) then
		state.intent.select_workspace = nil
	end
	-- As in Realms ProfileUpdates, discard edits not handed to the native
	-- synchronizer. Keep their IDs to reject late/replayed submissions.
	local function discard(transaction, peer)
		if transaction and (transaction.status == "waiting" or transaction.status == "submitting") then
			transaction.status, transaction.reason = "rejected", "profile_changes_disallowed"
			if transaction.intent then transaction.intent.select_workspace, transaction.select_workspace = nil, nil end
			if state.role == "host" and peer ~= local_peer_id() then send_result(peer, transaction) end
			changed(peer)
		end
	end
	discard(state.local_tx, local_peer_id())
	for peer, transaction in pairs(state.peers) do discard(transaction, peer) end
end
local function local_status_ready()
	if state.role == "local" then return false end
	local mode, transaction = local_transaction_mode(), state.local_tx
	return not state.dirty and not state.force_resubmit and mode ~= nil and transaction ~= nil
		and transaction.message.mode == mode and transaction.status == "committed"
		and not transaction.needs_check
end
function mod.loadout_transaction_context_changed()
	state.context_pending, state.build_pending = true, true
	schedule()
end
function mod.loadout_transaction_permission_changed(allowed)
	if state.role ~= "local" and not allowed then discard_blocked() end
	mod.loadout_transaction_context_changed()
end
function mod.loadout_transaction_workspace_changed()
	local mode = Storage.transaction_mode()
	if mode and mode ~= state.observed_mode then
		state.capture_pending, state.dirty, state.build_pending = changes_allowed(), true, true
		state.observed_mode = mode
		schedule()
	end
end
function mod.loadout_transaction_profile_changed(peer, id)
	peer = normalize_peer_id(peer)
	local own = peer == local_peer_id()
	local transaction = own and state.local_tx or state.peers[peer]
	if transaction and transaction.message and transaction.message.identity.local_player_id == id then
		transaction.needs_check = true
	end
	if own then state.build_pending = true end
	if own or transaction then schedule(peer) end
end
mod.loadout_transaction_profile_updated = mod.loadout_transaction_profile_changed

-- Initial snapshots can finish without replacing the host's profile.
mod:hook_safe("ProfileSynchronizerHost", "finalize_initial_sync", function(sync, _, profile_peer_id)
	local transaction = state.local_tx
	if Storage.pending_official_open and transaction and transaction.status == "applying"
		and transaction.message.mode == "official" and sync == synchronizer()
		and normalize_peer_id(profile_peer_id) == state.peer then
		transaction.needs_check = true
		schedule(state.peer)
	end
end)

advance = function(affected)
	local context = state.context_pending
	state.context_pending = false
	local new_connection = context and sync_context()
	if context and not register_network(new_connection) then return end
	if state.role == "local" then return end
	local allowed = changes_allowed()
	if context then
		local in_preparation = preparation_active()
		if allowed and in_preparation and not state.in_preparation then state.capture_pending = true end
		state.in_preparation = in_preparation
		mod.loadout_transaction_workspace_changed()
		if new_connection and state.role == "client" and not state.host_supported and not state.discovery_sent then hello() end
	end
	if not allowed then discard_blocked() end
	local own = local_peer_id()
	local function resume(transaction, peer)
		if not transaction then return end
		local status = transaction.status
		if allowed and status == "waiting" and state.role == "host" and transaction.message then
			attempt_host(transaction, peer)
		end
		check_transaction(transaction, peer, peer == own)
		if transaction.status ~= status then changed(peer) end
	end
	local previous = state.local_tx
	if allowed then refresh_local() end
	local local_tx = state.local_tx
	if allowed and state.role == "client" and state.host_supported and local_tx
		and local_tx.status == "submitting" and not local_tx.sent then
		local_tx.sent = send(state.host, local_tx.message) == true
	end
	if state.local_tx ~= previous then
		check_transaction(state.local_tx, own, true)
		if state.local_tx and state.local_tx.status == "committed" then changed(own) end
	elseif context or affected[own] or state.local_tx and state.local_tx.needs_check then
		resume(state.local_tx, own)
	end
	if state.role == "host" then
		for peer in pairs(context and state.peers or affected) do
			if peer ~= own then resume(state.peers[peer], peer) end
		end
	end
end
function mod.realms_loadout_submit_active(context)
	if not changes_allowed() then return false, "profile_changes_disallowed" end
	local ok, reason = capture_local_intent(context)
	if ok and state.role ~= "local" then
		if state.role == "client" then
			if not state.host_supported then hello() end
			local transaction = state.local_tx
			if transaction and transaction.status == "submitting" then transaction.sent = false end
		end
		schedule(local_peer_id())
	end
	return ok, reason
end
function mod.realms_loadout_has_custom_transaction()
	local intent = state.intent
	local player = local_player()
	return intent ~= nil and intent.mode == "realms" and local_transaction_mode() == "realms"
		and player ~= nil and not player.__deleted and state.connection == current_connection()
		and equal(intent.identity, identity(player))
end
function mod.realms_loadout_pause_transaction()
	if state.role == "local" then return end
	state.build_pending = true
	schedule()
	state.dirty, state.force_resubmit = true, true
	state.intent, state.capture_pending = nil, true
	state.local_tx, state.committed_profile = nil, nil
	state.serial = state.serial + 1
	if state.role == "client" and state.host_session then
		send(state.host, {
			type = "pause", host_session = state.host_session, client_session = state.session,
			transaction_id = state.serial,
		})
	end
end
function mod.realms_loadout_transaction_rules_changed(peer)
	if not changes_allowed() then return end
	peer = normalize_peer_id(peer)
	if peer == local_peer_id() then
		if state.intent then state.intent.message = nil end
		state.dirty, state.build_pending = true, true
		schedule(peer)
	elseif state.role == "host" then
		local transaction = state.peers[peer]
		local message = transaction and transaction.message
		if message and message.mode == "realms" and message.rules_revision ~= mod.realms_loadout_transaction_rules_revision(peer) then
			-- The rules RPC delivers the revision and triggers the guest's new submission.
			transaction.status, transaction.reason = "awaiting", "rules_changed"
			changed(peer)
		end
	end
end
function mod.realms_loadout_transaction_status(peer)
	peer = normalize_peer_id(peer)
	if not peer or peer == local_peer_id() then
		if state.unsupported and local_transaction_mode() == "realms" then return "unsupported" end
		if state.local_tx and state.local_tx.status == "committed" and not local_status_ready() then return "awaiting" end
		return state.local_tx and state.local_tx.status or state.unsupported and "unsupported" or "idle"
	end
	return state.peers[peer] and state.peers[peer].status or "unsupported"
end
function mod.realms_loadout_committed_profile()
	return local_status_ready() and state.committed_profile or nil
end
function mod.cleanup_loadout_transaction(full_exit)
	if state.role == "client" and state.host_session then
		send(state.host, { type = "leave", host_session = state.host_session, client_session = state.session })
	end
	state.local_tx, state.committed_profile = nil, nil
	state.intent, state.capture_pending = nil, false
	state.observed_mode, state.in_preparation = nil, nil
	state.peers, state.peer_sessions, state.retired_sessions = {}, {}, {}
	state.host_session, state.host_supported, state.unsupported = nil, false, false
	state.connection, state.role, state.dirty = nil, "local", true
	state.context_pending, state.build_pending = true, true
	scheduled = nil
	state.host, state.session, state.peer = nil, nil, nil
	state.reason = nil
	mod.realms_loadout_forget_catalog_transaction()
end
mod:command("realms_loadout_transaction", "Realms Loadout transaction status", function ()
	local transaction = state.local_tx
	mod:echo("Loadout transaction: role=%s mode=%s status=%s tx=%s reason=%s",
		tostring(state.role), tostring(transaction and transaction.message.mode),
		tostring(transaction and transaction.status or "idle"), tostring(transaction and transaction.transaction_id),
		tostring(state.reason or transaction and transaction.reason))
	for peer, remote in pairs(state.peers) do
		mod:echo("  peer=%s status=%s tx=%s reason=%s", peer, tostring(remote.status),
			tostring(remote.transaction_id), tostring(remote.reason))
	end
end)
mod._loadout_transaction = { rpc = RPC, state = state }
return mod._loadout_transaction
