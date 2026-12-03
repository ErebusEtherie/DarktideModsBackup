-- Room rules for the loadout transaction.
local Sync = {}
Sync.__index = Sync
-- v9 supports the full 103-point native Stimm Lab recipe.
-- Older editors/hosts enforce a narrower policy and must not acknowledge it.
Sync.RPC = "loadout_rules_v1"
Sync.VERSION = 9
Sync.DEPLOYMENT_VERSION = "0.8.1"
local function integer(value, minimum)
	return type(value) == "number" and value % 1 == 0 and value >= minimum and value < 2147483647
end

local function token(value)
	return type(value) == "string" and #value > 0 and #value <= 128
end

function Sync.new(adapter)
	return setmetatable({ a = adapter, role = "local", peers = {},
		serial = 0, retired_hosts = {}, departed = {}, status = "local" }, Sync)
end

function Sync:nonce()
	self.serial = self.serial + 1
	return tostring(self.a.generation) .. ":" .. tostring(self.connection) .. ":" .. self.serial
end

function Sync:refresh_local_ready(force)
	if self.role ~= "client" or not self.ready or not self.host_present then return end
	local ready = not self.a.local_ready or self.a.local_ready() == true
	if not force and self.local_ready == ready then return end
	self.local_ready = ready
	self:send(self.host, { type = "hello", client_session = self.client_token,
		version = Sync.DEPLOYMENT_VERSION, ready = ready })
end

function Sync:status_changed(peer)
	if self.a.status_changed then self.a.status_changed(peer) end
end

function Sync:context(context)
	local role = context.role or "local"
	local changed = self.connection ~= context.connection or self.role ~= role or self.host ~= context.host
	local became_ready = context.ready and not self.ready
	self.ready = context.ready == true
	if changed then
		local old_peers = self.peers
		self.connection, self.role, self.host = context.connection, role, context.host
		self.peers, self.rules, self.retired_hosts, self.departed = {}, nil, {}, {}
		self.host_present = false
		self.client_token, self.host_token = self:nonce(), self:nonce()
		self.remote_host_token, self.local_ready = nil, nil
		self.status = role == "client" and "connecting" or role
		self.a.reset(old_peers, role)
		self.a.rules_changed(nil, true)
	end
	if became_ready then
		if self.host_present then self:refresh_local_ready(true) end
		if self.role == "host" then
			for peer, member in pairs(self.peers) do
				if member.client_token then self:publish(peer) else self:send(peer, { type = "hello_request" }) end
			end
		end
	end
	return changed
end

function Sync:send(peer, message)
	if not self.ready or not peer or self.role == "local" then return false end
	message.protocol = Sync.VERSION
	local ok, reason = self.a.send(peer, message)
	if not ok and reason == "target_rpc_unsupported" then
		local member = self.role == "client" and self or self.peers[peer]
		if member and member.status ~= "incompatible" then
			member.status = "incompatible"
			self:status_changed(peer)
			if self.role == "host" and self.a.warn_peer then self.a.warn_peer(peer, member.status) end
		end
	end
	return ok, reason
end

function Sync:joined(peer)
	if not peer then return end
	if self.role == "host" then
		if not self.peers[peer] then
			self.peers[peer] = { status = "connecting", retired = self.departed[peer] or {} }
			self:status_changed(peer)
			self:send(peer, { type = "hello_request" })
		end
	elseif self.role == "client" and peer == self.host and not self.host_present then
		self.host_present = true
		self:refresh_local_ready(true)
	end
end

function Sync:left(peer)
	if self.role == "host" then
		local member = self.peers[peer]
		if member then
			if member.client_token then member.retired[member.client_token] = true end
			self.departed[peer] = member.retired
		end
		self.peers[peer] = nil
		self.a.peer_left(peer, false)
		if self.a.member_left then self.a.member_left(peer) end
		self:status_changed(peer)
	elseif self.role == "client" and peer == self.host then
		self.host_present = false
		self.rules, self.remote_host_token = nil, nil
		self.client_token = self:nonce()
		self.status = "disconnected"
		self.a.rules_changed(nil, true)
	end
end

function Sync:publish(peer)
	local member = self.peers[peer]
	if not member or not member.client_token then return end
	local rules = self.a.host_rules(peer)
	self:send(peer, { type = "rules", host_session = self.host_token, client_session = member.client_token,
		revision = rules.revision, enabled = rules.enabled, points = rules.realms_player_points,
		auras = rules.unlock_all_auras, keystones = rules.unlock_all_keystones, stimm_points = rules.stimm_points or -1 })
end

function Sync:rules_updated(target)
	for peer, member in pairs(self.peers) do
		if not target or target == peer then
			member.ack_revision = nil
			member.status = member.status == "incompatible" and member.status or "syncing"
			self:status_changed(peer)
			self:publish(peer)
		end
	end
end

function Sync:valid_host_message(peer, message)
	return self.role == "client" and self.host_present and peer == self.host and message.client_session == self.client_token
		and token(message.host_session)
end

function Sync:receive(peer, message)
	if not self.ready or type(message) ~= "table" or message.protocol ~= Sync.VERSION then return end
	local kind = message.type
	if self.role == "host" then
		local member = self.peers[peer]
		-- Only Realms' current membership events admit a peer, never a packet itself.
		if not member then return end
		if kind == "hello" and token(message.client_session) then
			if member.retired[message.client_session] then return end
			local old_version, old_ready, old_token = member.version, member.client_ready, member.client_token
			member.version = type(message.version) == "string" and #message.version <= 40 and message.version or nil
			member.client_ready = message.ready ~= false -- Older v6 clients omit this diagnostic field.
			if member.client_token ~= message.client_session then
				if member.client_token then member.retired[member.client_token] = true end
				member.client_token = message.client_session
				member.ack_revision, member.status = nil, "syncing"
				self.a.peer_left(peer)
			end
			if old_version ~= member.version or old_ready ~= member.client_ready or old_token ~= member.client_token then self:status_changed(peer) end
			self:publish(peer)
			return
		end
		if message.client_session ~= member.client_token or not member.client_token
			or message.host_session ~= self.host_token then return end
		if kind == "rules_ack" and message.revision == self.a.host_rules(peer).revision then
			if member.ack_revision == message.revision and member.status == "synced" then return end
			member.ack_revision, member.status = message.revision, "synced"
			self:status_changed(peer)
		elseif kind == "leave" then
			self.a.peer_left(peer)
			member.retired[member.client_token] = true
			member.client_token, member.ack_revision = nil, nil
			member.status = "disabled"
			self:status_changed(peer)
			if self.a.warn_peer then self.a.warn_peer(peer, member.status) end
		end
	elseif self.role == "client" then
		if kind == "hello_request" and peer == self.host and self.host_present then
			self:refresh_local_ready(true)
			return
		end
		if not self:valid_host_message(peer, message) then return end
		if kind == "rules" then
			if not integer(message.stimm_points, -1) or message.stimm_points > 103
				or not integer(message.revision, 1) or not integer(message.points, 0) or message.points > 99
				or type(message.enabled) ~= "boolean" or type(message.auras) ~= "boolean"
				or type(message.keystones) ~= "boolean" or self.retired_hosts[message.host_session] then return end
			local previous = self.rules
			if message.host_session ~= self.remote_host_token then
				if self.remote_host_token then self.retired_hosts[self.remote_host_token] = true end
				self.remote_host_token = message.host_session
				previous = nil
			end
			if previous and message.revision < previous.revision then return end
			self:send(peer, { type = "rules_ack", host_session = self.remote_host_token,
				client_session = self.client_token, revision = message.revision })
			if not previous or previous.revision ~= message.revision then
				self.rules = { enabled = message.enabled, revision = message.revision,
					realms_player_points = message.points, unlock_all_auras = message.auras,
					unlock_all_keystones = message.keystones, stimm_points = message.stimm_points }
				self.status = message.enabled and "synced" or "disabled"
				self.a.rules_changed(self.rules, not previous)
			end
		end
	end
end

function Sync:close()
	if self.role == "client" and self.remote_host_token then
		self:send(self.host, { type = "leave", host_session = self.remote_host_token, client_session = self.client_token })
	elseif self.role == "host" then
		-- The adapter marks host rules disabled before close, so guests receive the withdrawal.
		for peer in pairs(self.peers) do self:publish(peer) end
	end
end

function Sync:deployment(peer)
	local member = self.peers[peer]
	if not member then return { status = "connecting" } end
	local status = member.status
	if status ~= "disabled" and status ~= "incompatible" and member.client_ready == false then status = "loading" end
	return { status = status, version = member.version }
end

return Sync
