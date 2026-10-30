local mod = get_mod("realms_loadout")
if mod._loadout_transaction then return mod._loadout_transaction end

local ProfileUtils = require("scripts/utilities/profile_utils")
local os = Mods.lua.os
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local PeerEvents = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_peer_events")
-- A new RPC name keeps incompatible clients out of this acknowledgement protocol.
local RPC = "loadout_transaction_v4"
local PROTOCOL = 3
local RETRY_INTERVAL = 1
local MAX_ID, MAX_WIRE_SIZE = 2147483647, 92 * 1024
local LOCAL_BUILD_WAIT_REASONS = {
	player_loading = true, workspace_transition = true, official_write_pending = true,
	rules_loading = true, catalog_loading = true, loading = true, item_loading = true,
}
local lifetime = mod:persistent_table("loadout_transaction_lifetime")
local state = {
	role = "local", elapsed = 0, serial = 0, dirty = true,
	next_hello = 0, peers = {}, peer_sessions = {}, retired_sessions = {}, retired_hosts = {},
	context_pending = true, policy_pending = true, wake = true, build_pending = true,
}
local ProfileSection, installed_preparation
local native_preparation_hooks = setmetatable({}, { __mode = "k" })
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
local function invalidate_ready(peer)
	if not peer or not network_active() then return end
	local controller = preparation()
	if controller and controller.invalidate_ready then controller.invalidate_ready(peer) end
	if controller and not controller.invalidate_ready and controller.local_ready and controller.local_ready()
		and controller.allows_profile_changes() then controller.perform_action() end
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
	local transformed, talent_error, talent_retry = mod.realms_loadout_apply_talent_transaction(
		peer, message.identity.local_player_id, canonical, message.build, message.rules_revision)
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
		transaction.next_retry = state.elapsed + RETRY_INTERVAL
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
			elseif current.status == "awaiting" and changes_allowed() then request(peer, true) end
		end
		return
	end
	local transaction = { message = message, transaction_id = message.transaction_id, status = "waiting" }
	state.peers[peer] = transaction
	invalidate_ready(peer)
	attempt_host(transaction, peer)
end
local function receive(peer, message)
	if not mod:is_enabled() or not network_active() or type(message) ~= "table" or message.protocol ~= PROTOCOL then return end
	state.wake, state.build_pending = true, true
	peer = normalize_peer_id(peer)
	if message.type == "hello" and state.role == "host" and token(message.client_session) then
		local retired = state.retired_sessions[peer] or {}
		if retired[message.client_session] then return end
		if message.host_session ~= state.session then
			-- Discovery is not participation: registered RPCs survive DMF disable,
			-- and an old hello can outlive either endpoint's enabled lifetime.
			invalidate_ready(peer)
			request(peer, false, message.client_session)
			return
		end
		local previous = state.peer_sessions[peer]
		if previous ~= message.client_session then
			if previous then retired[previous] = true end
			state.retired_sessions[peer], state.peer_sessions[peer] = retired, message.client_session
			state.peers[peer] = { status = "awaiting", transaction_id = 0, next_retry = state.elapsed + RETRY_INTERVAL }
			mod.realms_loadout_forget_catalog_transaction(peer)
			invalidate_ready(peer)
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
			state.accepted_profile = nil
			state.reason = nil
		end
		state.host_supported = message.enrolled == true and message.client_session == state.session
		state.unsupported = false
		if changes_allowed() then
			state.dirty = new_host or message.resubmit == true or state.dirty
			state.force_resubmit = message.resubmit == true or state.force_resubmit
		end
		if not state.host_supported then
			send(peer, { type = "hello", client_session = state.session, host_session = state.host_session })
			state.next_hello = state.elapsed + RETRY_INTERVAL
		end
	elseif message.type == "submit" then
		receive_submit(peer, message)
	elseif message.type == "pause" and state.role == "host" and message.host_session == state.session
		and token(message.client_session) and message.client_session == state.peer_sessions[peer]
		and integer(message.transaction_id, 1, MAX_ID)
		and message.transaction_id > (state.peers[peer] and state.peers[peer].transaction_id or 0) then
		state.peers[peer] = {
			status = "awaiting", reason = "workspace_transition", transaction_id = message.transaction_id,
			next_retry = state.elapsed + RETRY_INTERVAL,
		}
		invalidate_ready(peer)
	elseif message.type == "leave" and state.role == "host"
		and message.host_session == state.session and message.client_session == state.peer_sessions[peer] then
		local retired = state.retired_sessions[peer] or {}
		retired[message.client_session] = true
		state.retired_sessions[peer] = retired
		state.peers[peer], state.peer_sessions[peer] = nil, nil
		mod.realms_loadout_forget_catalog_transaction(peer)
	elseif message.type == "result" and state.role == "client" and peer == state.host
		and message.host_session == state.host_session and message.client_session == state.session
		and state.local_tx and message.transaction_id == state.local_tx.transaction_id
		and message.mode == state.local_tx.message.mode then
		local transaction = state.local_tx
		if message.accepted == true and message.committed == true then
			if message.mode == "realms" then
				local profile, reason = unpack_profile(message.profile, transaction.message.identity.character_id)
				if not profile then transaction.reason = reason return end
				transaction.target = profile
			end
			transaction.status, transaction.reason = "confirming", nil
			transaction.needs_check = true
		elseif message.retry == true then
			transaction.status, transaction.reason = "submitting", message.reason
			transaction.next_send = state.elapsed + RETRY_INTERVAL
		else
			transaction.status, transaction.reason = "rejected", tostring(message.reason or "rejected")
			if transaction.intent then transaction.intent.select_workspace, transaction.select_workspace = nil, nil end
		end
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
			state.wake, state.context_pending, state.build_pending = true, true, true
			peer = normalize_peer_id(peer)
			if state.role == "host" then
				-- A successful send only confirms RPC registration, not enablement.
				request(peer, false)
			elseif state.role == "client" and peer == state.host then state.next_hello = state.elapsed end
		end)
		PeerEvents.set_left("loadout_transaction", function (peer)
			state.wake, state.context_pending = true, true
			peer = normalize_peer_id(peer)
			forget_peer(peer)
			if state.role == "client" and peer == state.host then
				state.host_supported, state.host_session, state.local_tx = false, nil, nil
			end
		end)
	end
	return true
end
local function sync_context()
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
	if connection == state.connection and role == state.role and host == state.host then return false end
	state.connection, state.role, state.host, state.session = connection, role, host, new_session(peer)
	state.host_session, state.host_supported, state.unsupported = nil, false, false
	state.local_tx, state.committed_profile = nil, nil
	state.peers, state.peer_sessions, state.retired_sessions = {}, {}, {}
	state.retired_hosts = {}
	state.serial, state.dirty, state.force_resubmit = 0, true, false
	state.intent, state.accepted_profile, state.capture_pending = nil, nil, true
	state.build_pending = true
	state.observed_mode, state.in_preparation = nil, nil
	state.reason = nil
	state.next_hello = state.elapsed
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
		local profile, profile_error = Storage.active_realms_profile()
		if not profile then return nil, profile_error end
		intent.profile = table.clone_instance(profile)
		intent.talents = mod.realms_loadout_capture_talent_intent
			and mod.realms_loadout_capture_talent_intent(intent.profile) or nil
	end
	state.intent, state.capture_pending = intent, false
	state.dirty = true
	state.wake, state.build_pending = true, true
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
	message.transaction_id, message.client_session = state.serial, state.session
	message.host_session = state.role == "host" and state.session or state.host_session
	local transaction = {
		message = message, transaction_id = state.serial, request_profile = target, target = target,
		catalog = catalog, status = "submitting", next_send = state.elapsed,
		select_workspace = state.intent.select_workspace, intent = state.intent,
	}
	state.local_tx, state.committed_profile = transaction, nil
	invalidate_ready(local_peer_id())
	if state.role == "host" then attempt_host(transaction, local_peer_id())
	elseif state.unsupported and message.mode == "official" then
		transaction.status, transaction.needs_check = "confirming", true
	end
end
local function commit_local(transaction)
	local mode = transaction.message.mode
	if local_transaction_mode() ~= mode then return end
	if not Storage.commit_loadout_transaction(transaction.target, mode, { select_workspace = transaction.select_workspace }) then return end
	state.observed_mode = mode
	transaction.status, transaction.reason = "committed", nil
	state.committed_profile = mode == "realms" and table.clone_instance(transaction.target) or nil
	state.accepted_profile = state.committed_profile and table.clone_instance(state.committed_profile) or nil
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
		invalidate_ready(peer)
		if own then
			state.committed_profile, state.force_resubmit, state.dirty, state.build_pending = nil, true, true, true
		else request(peer, true) transaction.next_retry = state.elapsed + RETRY_INTERVAL end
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
local function retry_transactions()
	if not changes_allowed() then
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
			end
		end
		discard(state.local_tx, local_peer_id())
		for peer, transaction in pairs(state.peers) do discard(transaction, peer) end
		return
	end
	if state.role == "host" then
		local function retry(transaction, peer)
			if not transaction or state.elapsed < (transaction.next_retry or 0) then return end
			transaction.next_retry = state.elapsed + RETRY_INTERVAL
			if transaction.status == "waiting" and transaction.message then attempt_host(transaction, peer)
			elseif transaction.status == "awaiting" and peer ~= local_peer_id() then request(peer, true) end
		end
		retry(state.local_tx, local_peer_id())
		for peer, transaction in pairs(state.peers) do retry(transaction, peer) end
	elseif state.role == "client" and state.host_supported and state.local_tx then
		local transaction = state.local_tx
		if transaction.status == "submitting" and state.elapsed >= transaction.next_send then
			send(state.host, transaction.message)
			transaction.next_send = state.elapsed + RETRY_INTERVAL
		end
	end
end
local function local_ready()
	if not network_active() then return false end
	local mode, transaction = local_transaction_mode(), state.local_tx
	if state.dirty or state.force_resubmit or not mode or not transaction
		or transaction.message.mode ~= mode or transaction.status ~= "committed" then return false end
	local matches = live_matches(transaction, local_peer_id())
	if not matches then transaction.needs_check, state.wake = true, true end
	return matches
end
local function local_status_ready()
	if state.role == "local" then return false end
	local mode, transaction = local_transaction_mode(), state.local_tx
	return not state.dirty and not state.force_resubmit and mode ~= nil and transaction ~= nil
		and transaction.message.mode == mode and transaction.status == "committed"
		and not transaction.needs_check
end
local function start_guard(connection, peer)
	if not mod:is_enabled() or state.role == "local" or not preparation_active() then return true end
	if not network_active() then return false, "network_unavailable" end
	if connection ~= state.connection then return false, "connection_changed" end
	peer = normalize_peer_id(peer)
	if state.role == "client" or peer == local_peer_id() then return local_ready(), "local_loadout_pending" end
	if peer then
		local transaction = state.peers[peer]
		return not transaction or transaction.status == "committed" and live_matches(transaction, peer), "remote_loadout_pending"
	end
	if not local_ready() then return false, "local_loadout_pending" end
	for remote, transaction in pairs(state.peers) do
		if transaction.status ~= "committed" or not live_matches(transaction, remote) then return false, "remote_loadout_pending" end
	end
	return true
end
local function install_guard()
	local controller = preparation()
	if installed_preparation == controller then return end
	if installed_preparation then installed_preparation.unregister_start_guard("realms_loadout_transaction") end
	installed_preparation = nil
	if controller and controller.register_start_guard then
		controller.register_start_guard("realms_loadout_transaction", start_guard)
		installed_preparation = controller
	elseif controller and controller.perform_action and not native_preparation_hooks[controller] then
		-- Current Realms exposes ready/unready actions instead of guard registration.
		-- Validate at the user action; managed hooks follow RL's enabled lifetime.
		native_preparation_hooks[controller] = true
		mod:hook(controller, "perform_action", function(func, ...)
			if not controller.local_ready() and not start_guard(current_connection()) then return false end
			local result = func(...)
			if mod.loadout_preparation_action_changed then mod.loadout_preparation_action_changed() end
			return result
		end)
	end
end
function mod.loadout_transaction_context_changed()
	state.context_pending, state.policy_pending, state.wake, state.build_pending = true, true, true, true
end
function mod.loadout_transaction_workspace_changed()
	local mode = Storage.transaction_mode()
	if mode and mode ~= state.observed_mode then
		state.capture_pending, state.dirty, state.wake, state.build_pending = changes_allowed(), true, true, true
		state.observed_mode = mode
	end
end
function mod.loadout_transaction_profile_changed(peer, id)
	peer = normalize_peer_id(peer)
	local transaction = peer == local_peer_id() and state.local_tx or state.peers[peer]
	if transaction and transaction.message and transaction.message.identity.local_player_id == id then
		transaction.needs_check = true
	end
	state.wake, state.build_pending = true, true
end
local function pending_work()
	if state.role == "local" then return false end
	if state.context_pending or state.policy_pending or state.build_pending then return true end
	if state.role == "client" and not state.host_supported then return true end
	local function waiting(transaction)
		return transaction and (transaction.needs_check or transaction.status == "waiting"
			or transaction.status == "submitting" or transaction.status == "awaiting")
	end
	if waiting(state.local_tx) then return true end
	for _, transaction in pairs(state.peers) do if waiting(transaction) then return true end end
	return false
end
function mod.update_loadout_transaction(dt)
	if not mod:is_enabled() then return end
	if not state.wake and not state.has_pending_work then return end
	state.wake = false
	state.elapsed = state.elapsed + math.max(0, dt or 0)
	if state.context_pending then
		state.context_pending = false
		local changed = sync_context()
		if not register_network(changed) then return end
		install_guard()
	end
	-- Keep context cleanup and early RPC registration above this boundary.
	if state.role == "local" then state.has_pending_work = false return end
	if state.policy_pending then
		state.policy_pending = false
		local in_preparation = preparation_active()
		if changes_allowed() and in_preparation and not state.in_preparation then state.capture_pending = true end
		state.in_preparation = in_preparation
		mod.loadout_transaction_workspace_changed()
	end
	if state.role == "client" and not state.host_supported and state.elapsed >= state.next_hello then
		local _, reason = send(state.host, { type = "hello", client_session = state.session, host_session = state.host_session })
		state.unsupported = reason == "target_rpc_unsupported"
		state.next_hello = state.elapsed + RETRY_INTERVAL
	end
	refresh_local()
	retry_transactions()
	if state.local_tx then check_transaction(state.local_tx, local_peer_id(), true) end
	if state.role == "host" then
		for peer, transaction in pairs(state.peers) do check_transaction(transaction, peer, false) end
	end
	state.has_pending_work = pending_work()
end
function mod.realms_loadout_submit_active(context)
	if not changes_allowed() then return false, "profile_changes_disallowed" end
	return capture_local_intent(context)
end
function mod.realms_loadout_pause_transaction()
	if state.role == "local" then return end
	state.wake, state.build_pending = true, true
	state.dirty, state.force_resubmit = true, true
	state.local_tx, state.committed_profile = nil, nil
	state.serial = state.serial + 1
	invalidate_ready(local_peer_id())
	if state.role == "client" and state.host_session then
		send(state.host, {
			type = "pause", host_session = state.host_session, client_session = state.session,
			transaction_id = state.serial,
		})
	end
end
function mod.realms_loadout_transaction_rules_changed(peer)
	state.wake, state.build_pending = true, true
	peer = normalize_peer_id(peer)
	if not changes_allowed() then return end
	if peer == local_peer_id() then
		if state.intent then state.intent.message = nil end
		state.dirty = true
	elseif changes_allowed() and state.role == "host" and state.peers[peer] then
		local transaction = state.peers[peer]
		if transaction.message and transaction.message.mode == "official" then return end
		transaction.status, transaction.reason = "awaiting", "rules_changed"
		transaction.next_retry = state.elapsed + RETRY_INTERVAL
		invalidate_ready(peer)
		request(peer, true)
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
function mod.realms_loadout_accepted_profile()
	local player = local_player()
	local profile = state.accepted_profile
	local transaction = state.local_tx
	if transaction and (transaction.status == "applying" or transaction.status == "confirming") then
		profile = transaction.message.mode == "realms" and transaction.target or nil
	end
	if not network_active() or state.connection ~= current_connection() or not player or player.__deleted
		or not profile or profile.character_id ~= player:character_id() then return nil end
	return table.clone_instance(profile)
end
function mod.cleanup_loadout_transaction(full_exit)
	if state.role == "client" and state.host_session then
		send(state.host, { type = "leave", host_session = state.host_session, client_session = state.session })
	end
	if installed_preparation then installed_preparation.unregister_start_guard("realms_loadout_transaction") end
	installed_preparation = nil
	state.local_tx, state.committed_profile = nil, nil
	state.intent, state.accepted_profile, state.capture_pending = nil, nil, false
	state.observed_mode, state.in_preparation = nil, nil
	state.peers, state.peer_sessions, state.retired_sessions = {}, {}, {}
	state.host_session, state.host_supported, state.unsupported = nil, false, false
	state.connection, state.role, state.dirty = nil, "local", true
	state.context_pending, state.policy_pending, state.wake = true, true, true
	state.has_pending_work, state.build_pending = false, true
	state.host, state.session = nil, nil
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
mod._loadout_transaction = { rpc = RPC, state = state, start_guard = start_guard }
return mod._loadout_transaction
