local mod = get_mod("Replays")

local X = {
	in_ui = false,
	depth = 0,
	hud_depth = 0,
	bypass = 0,
	frame = 0,
	built_frame = -1,
	built_revision = -1,
	routes = {},
	bodies = {},
	marked = {},
	swapped = false,
	saved_extension = nil,
	saved_has_extension = nil,
	remote_saved = {},
	installed = false,
	patched = {},
}

X.ROUTED_SYSTEMS = {
	health = "health_system",
	toughness = "toughness_system",
	ability = "ability_system",
	unit_data = "unit_data_system",
	visual_loadout = "visual_loadout_system",
}

X.TEAMMATE_SYSTEMS = {
	health = "health_system",
	toughness = "toughness_system",
	ability = "ability_system",
	unit_data = "unit_data_system",
	visual_loadout = "visual_loadout_system",
}

X.QUERY_SYSTEMS = {
	"buff_system",
	"talent_system",
}

function X.playing()
	local play = mod.rec.playback

	return play ~= nil and play.state == "playing"
end

function X.replay_running()
	local play = mod.rec.playback

	return play ~= nil and play.state ~= nil and play.state ~= "idle"
end

function X.unbypass(...)
	X.bypass = X.bypass - 1

	return ...
end

function X.raw(fn, ...)
	X.bypass = X.bypass + 1

	return X.unbypass(fn(...))
end

function X.routed_extension(unit, system_name, ...)
	local route = X.bypass == 0 and X.routes[unit]

	if route then
		local extension = route[system_name]

		if extension ~= nil then
			return extension
		end
	end

	return X.saved_extension(unit, system_name, ...)
end

function X.routed_has_extension(unit, system_name, ...)
	local route = X.bypass == 0 and X.routes[unit]

	if route then
		local extension = route[system_name]

		if extension ~= nil then
			return extension
		end
	end

	return X.saved_has_extension(unit, system_name, ...)
end

function X.route_table(set, systems)
	local route = {}
	local any = false

	for key, system_name in pairs(systems) do
		local extension = set[key]

		if extension ~= nil then
			route[system_name] = extension
			any = true
		end
	end

	return any and route or nil
end

function X.add_queries(H, unit, route)
	if not H.query_extension then
		return
	end

	local lookup = X.swapped and X.saved_has_extension or ScriptUnit.has_extension

	for i = 1, #X.QUERY_SYSTEMS do
		local system_name = X.QUERY_SYSTEMS[i]
		local real = lookup(unit, system_name)
		local proxy = real and H.query_extension(system_name, real)

		if proxy then
			route[system_name] = proxy
		end
	end
end

function X.clear_routes()
	local routes = X.routes
	local bodies = X.bodies

	for unit in pairs(routes) do
		routes[unit] = nil
	end

	for unit in pairs(bodies) do
		bodies[unit] = nil
	end
end

function X.route_bodies(H)
	if not H.teammate_bridges then
		return 0
	end

	local entities = rawget(_G, "G_Entities")
	local count = 0

	for _, bridge in pairs(H.teammate_bridges()) do
		local body = bridge.player.player_unit

		if body and X.routes[body] == nil and not (entities and entities[body]) and Unit.alive(body) then
			local set = H.teammate_extensions(bridge.player, nil)
			local route = set and X.route_table(set, X.TEAMMATE_SYSTEMS)

			if route then
				X.routes[body] = route
				X.bodies[body] = bridge
				count = count + 1
			end
		end
	end

	return count
end

function X.mark_bodies()
	local alive = rawget(_G, "HEALTH_ALIVE")
	local H = mod.rec.hudlink

	if type(alive) ~= "table" or not H then
		return
	end

	for body, bridge in pairs(X.bodies) do
		if alive[body] == nil and H.body_reads_as_alive(bridge) then
			alive[body] = true
			X.marked[body] = true
		end
	end
end

function X.unmark_bodies()
	local alive = rawget(_G, "HEALTH_ALIVE")
	local marked = X.marked

	for body in pairs(marked) do
		marked[body] = nil

		if alive then
			alive[body] = nil
		end
	end
end

function X.build_routes()
	X.clear_routes()

	local H = mod.rec.hudlink
	local SP = mod.rec.spectate

	if not H or not H.substitution_live or not H.substitution_live() then
		return 0
	end

	local count = 0
	local hud = H.hud_instance
	local set = type(hud) == "table" and rawget(hud, "_extensions")
	local unit = type(set) == "table" and set.unit

	local own_route = nil

	if unit and Unit.alive(unit) then
		own_route = X.route_table(set, X.ROUTED_SYSTEMS)

		if own_route then
			X.add_queries(H, unit, own_route)

			X.routes[unit] = own_route
			count = count + 1
		end
	end

	if SP and SP.bots and H.bridge_for_eid and H.teammate_extensions then
		for eid, bot in pairs(SP.bots) do
			local bot_unit = bot.unit
			local bridge = bot_unit and Unit.alive(bot_unit) and H.bridge_for_eid(eid)

			if bridge then
				local set = H.teammate_extensions(bridge.player, nil)
				local route = set and X.route_table(set, X.TEAMMATE_SYSTEMS)

				if route then
					X.routes[bot_unit] = route
					count = count + 1
				end
			elseif bot_unit and own_route and eid == SP.target_eid then
				X.routes[bot_unit] = own_route
				count = count + 1
			end
		end
	end

	return count + X.route_bodies(H)
end

function X.swap_lookups()
	if X.swapped or next(X.routes) == nil then
		return false
	end

	X.saved_extension = ScriptUnit.extension
	X.saved_has_extension = ScriptUnit.has_extension
	ScriptUnit.extension = X.routed_extension
	ScriptUnit.has_extension = X.routed_has_extension
	X.swapped = true

	return true
end

function X.restore_lookups()
	if not X.swapped then
		return false
	end

	if ScriptUnit.extension == X.routed_extension then
		ScriptUnit.extension = X.saved_extension
	end

	if ScriptUnit.has_extension == X.routed_has_extension then
		ScriptUnit.has_extension = X.saved_has_extension
	end

	X.swapped = false

	return true
end

function X.identity_method(player, name, answer)
	local original = player[name]

	if type(original) ~= "function" then
		return
	end

	player[name] = function(self, ...)
		local identity = X.in_ui and rawget(self, "replays_identity")

		if identity then
			local value = answer(identity)

			if value ~= nil then
				return value
			end
		end

		return original(self, ...)
	end
end

function X.install_identity(player)
	if rawget(player, "replays_identity_installed") then
		return
	end

	player.replays_identity_installed = true

	X.identity_method(player, "is_human_controlled", function(identity)
		return identity.is_human ~= false
	end)
	X.identity_method(player, "type", function(identity)
		return identity.is_human ~= false and "RemotePlayer" or "BotPlayer"
	end)
	X.identity_method(player, "character_id", function(identity)
		local extras = identity.extras
		local profile = identity.profile

		return (extras and extras.character_id) or (profile and profile.character_id) or nil
	end)
	X.identity_method(player, "slot", function(identity)
		return identity.slot
	end)
	X.identity_method(player, "account_id", function(identity)
		return identity.account_id
	end)
end

function X.install_viewer_slot(player)
	if rawget(player, "replays_slot_installed") ~= X then
		player.replays_slot_installed = X

		X.identity_method(player, "slot", function(identity)
			return identity.slot
		end)
	end

	if rawget(player, "replays_account_installed") ~= X then
		player.replays_account_installed = X

		X.identity_method(player, "account_id", function(identity)
			if X.hud_depth > 0 then
				return identity.account_id
			end

			return nil
		end)
	end
end

function X.hud_done(...)
	X.hud_depth = math.max(X.hud_depth - 1, 0)

	return ...
end

function X.hud(func, ...)
	X.hud_depth = X.hud_depth + 1

	return X.hud_done(func(...))
end

function X.impersonate_viewer(play)
	local entry = play.local_roster_entry and play.local_roster_entry()
	local player = Managers.player and Managers.player:local_player_safe(1)

	if type(player) ~= "table" or not entry or not entry.slot then
		return false
	end

	X.install_viewer_slot(player)

	player.replays_identity = entry

	return true
end

function X.impersonate()
	local SP = mod.rec.spectate
	local play = mod.rec.playback

	if not SP or not SP.bots or not play or not play.recorded_identity then
		return 0
	end

	X.impersonate_viewer(play)

	local count = 0

	for eid, bot in pairs(SP.bots) do
		local player = bot.player
		local identity = type(player) == "table" and play.recorded_identity(eid)

		if identity then
			X.install_identity(player)

			player.replays_identity = identity

			if X.remote_saved[player] == nil then
				X.remote_saved[player] = rawget(player, "remote") == true
			end

			player.remote = true
			count = count + 1
		end
	end

	return count
end

function X.unimpersonate()
	for player, remote in pairs(X.remote_saved) do
		player.remote = remote
		X.remote_saved[player] = nil
	end
end

function X.team_revision()
	local H = mod.rec.hudlink

	return H and H.team_revision or 0
end

function X.enter(new_frame)
	X.depth = X.depth + 1

	if X.depth > 1 or not X.playing() then
		return false
	end

	if new_frame then
		X.frame = X.frame + 1
	end

	X.in_ui = true

	X.impersonate()

	local revision = X.team_revision()

	if X.built_frame ~= X.frame or X.built_revision ~= revision then
		X.built_frame = X.frame
		X.built_revision = revision

		X.build_routes()
	end

	X.swap_lookups()
	X.mark_bodies()

	return true
end

function X.leave()
	X.depth = math.max(X.depth - 1, 0)

	if X.depth > 0 then
		return
	end

	X.unmark_bodies()
	X.restore_lookups()

	if X.in_ui then
		X.in_ui = false

		X.unimpersonate()
	end
end

function X.as_game(fn, ...)
	if not X.in_ui then
		return fn(...)
	end

	X.in_ui = false
	X.bypass = X.bypass + 1

	X.unimpersonate()

	return X.back_in_ui(fn(...))
end

function X.back_in_ui(...)
	X.bypass = X.bypass - 1
	X.in_ui = true

	X.impersonate()

	return ...
end

function X.left(...)
	X.leave()

	return ...
end

function X.run(new_frame, func, ...)
	X.enter(new_frame)

	return X.left(func(...))
end

function X.install()
	if X.installed then
		return
	end

	X.installed = true

	local play = mod.rec.playback

	play.replay_hook(CLASS.UIManager, "update", function(func, self, ...)
		return X.run(true, func, self, ...)
	end)
	play.replay_hook(CLASS.UIManager, "post_update", function(func, self, ...)
		return X.run(false, func, self, ...)
	end)
	play.replay_hook(CLASS.UIManager, "render", function(func, self, ...)
		return X.run(false, func, self, ...)
	end)
	play.replay_hook(CLASS.UIHud, "draw", function(func, self, ...)
		return X.hud(func, self, ...)
	end)
end

function X.patch_history(name)
	if X.patched[name] then
		return false
	end

	local other = get_mod(name)
	local history = other and rawget(other, "history")

	if type(history) ~= "table" or type(rawget(history, "begin")) ~= "function" then
		return false
	end

	X.patched[name] = true

	mod.rec.playback.replay_hook(history, "begin", function(func, self, ...)
		if X.replay_running() then
			self.active = nil

			return
		end

		return func(self, ...)
	end)

	return true
end

function X.audio_path_from_caller(path)
	if type(path) ~= "string" then
		return path
	end

	local normalized = path:gsub("\\", "/"):gsub("^/", "")

	if normalized:match("^%a:/") or normalized:sub(1, 5) == "mods/" then
		return path
	end

	local caller, through_replays = nil, false

	for level = 3, 40 do
		local info = debug.getinfo(level, "S")
		local name = info and info.source:gsub("\\", "/"):match("/mods/([^/]+)/scripts/")

		if not name then
			break
		end

		if name == "Replays" then
			through_replays = true
		elseif name ~= "dmf" and name ~= "SimpleAudio" then
			caller = name
		end
	end

	if not through_replays or not caller then
		return path
	end

	if normalized:sub(1, #caller + 1) == caller .. "/" then
		return "mods/" .. normalized
	end

	return "mods/" .. caller .. "/audio/" .. normalized
end

function X.patch_simple_audio()
	if X.patched.SimpleAudio then
		return false
	end

	local audio = get_mod("SimpleAudio")

	if not audio or type(rawget(audio, "play_file")) ~= "function" then
		return false
	end

	X.patched.SimpleAudio = true

	mod.rec.playback.replay_hook(audio, "play_file", function(func, path, ...)
		return func(X.audio_path_from_caller(path), ...)
	end)

	return true
end

function X.on_all_mods_loaded()
	X.patch_history("state_your_name")
	X.patch_simple_audio()
end

return X
