local mod = get_mod("Replays")

local P = mod.rec.puppets

local SP = {}

local Unit_alive = Unit.alive
local Unit_set_unit_visibility = Unit.set_unit_visibility

local MAX_BODIES = 3

SP.bots = {}
SP.by_id = {}
SP.stand_in_ids = {}
SP.hidden_ids = {}
SP.movement = nil
SP.camera_modes = nil
SP.wield_api = nil
SP.hooks_installed = false
SP.camera_hooked = false

local function trace(msg)
	mod:info("[spectate] " .. msg)
end

function SP.reset()
	SP.bots = {}
	SP.by_id = {}
	SP.hidden_ids = {}
	SP.target_eid = nil
	SP.wanted_unit = nil
	SP.ready = false
	SP.requesting = false
	SP.attempts = 0
	SP.host = nil
	SP.clock = 0
	SP.unavailable = nil
end

SP.reset()

function SP.synchronizer()
	if SP.host then
		return SP.host
	end

	SP.host = Managers.bot and Managers.bot:synchronizer_host() or nil

	return SP.host
end

function SP.player_movement()
	if not SP.movement then
		SP.movement = require("scripts/utilities/player_movement")
	end

	return SP.movement
end

function SP.modes()
	if not SP.camera_modes then
		SP.camera_modes = require("scripts/managers/player/player_game_states/utilities/camera_modes")
	end

	return SP.camera_modes
end

SP.spectating_held = setmetatable({}, { __mode = "k" })

function SP.hold_spectating_mode(handler)
	local current = rawget(handler, "_first_person_spectating_mode")

	if current == nil then
		return false
	end

	if SP.spectating_held[handler] == nil then
		SP.spectating_held[handler] = current
	end

	if current ~= true then
		handler._first_person_spectating_mode = true
	end

	return true
end

function SP.release_spectating_mode(handler)
	local held = SP.spectating_held[handler]

	if held == nil then
		return false
	end

	SP.spectating_held[handler] = nil
	handler._first_person_spectating_mode = held

	return true
end

function SP.is_our_unit(unit)
	if not unit then
		return false
	end

	for _, bot in pairs(SP.bots) do
		if bot.unit == unit then
			return true
		end
	end

	return false
end

function SP.driven_eid(unit)
	for eid, bot in pairs(SP.bots) do
		if bot.unit == unit then
			return bot.driven and eid or nil
		end
	end

	return nil
end

function SP.eid_of(unit)
	for eid, bot in pairs(SP.bots) do
		if bot.unit == unit then
			return eid
		end
	end

	return nil
end

function SP.unit_for(eid)
	local bot = SP.bots[eid]
	local unit = bot and bot.unit

	if unit and Unit_alive(unit) then
		return unit
	end

	return nil
end

function SP.slot_count()
	local n = 0

	for _ in pairs(SP.bots) do
		n = n + 1
	end

	return n
end

function SP.keep_readable(func, self, ...)
	local id = rawget(self, "_local_player_id")
	local class_table = id and SP.stand_in_ids[id] and getmetatable(self) or nil

	mod.rec.playback.crit_let_go(self)

	func(self, ...)

	if class_table then
		SP.stand_in_ids[id] = nil

		setmetatable(self, class_table)
	end
end

function SP.install_delete_hook()
	if SP.delete_hooked then
		return
	end

	SP.delete_hooked = true

	mod:hook("BotPlayer", "delete", SP.keep_readable)
end

function SP.install_hooks()
	if SP.hooks_installed then
		return
	end

	SP.hooks_installed = true

	SP.install_delete_hook()

	mod.rec.playback.replay_hook(CLASS.BotBehaviorExtension, "update", function(func, self, unit, ...)
		if SP.is_our_unit(unit) then
			return
		end

		return func(self, unit, ...)
	end)

	mod.rec.playback.replay_hook(CLASS.CameraHandler, "update", function(func, self, dt, t, player_orientation, input, ...)
		local unit = SP.wanted_unit

		if not unit or not ALIVE[unit] then
			SP.release_spectating_mode(self)

			return func(self, dt, t, player_orientation, input, ...)
		end

		local modes = SP.modes()
		local player = rawget(self, "_player")
		local viewer_unit = player and player.player_unit

		if not viewer_unit then
			SP.release_spectating_mode(self)

			return func(self, dt, t, player_orientation, input, ...)
		end

		local switched = rawget(self, "_camera_follow_unit") ~= unit

		self._mode = modes.observer

		SP.hold_spectating_mode(self)

		if switched then
			self:_switch_follow_target(unit)
		end

		self:_update_follow(switched)
		self:_update_camera_manager(dt, t)

		if switched then
			local PLAY = mod.rec.playback

			if PLAY and PLAY.restore_first_person_move then
				PLAY.restore_first_person_move(SP.target_eid)
			end
		end

		return viewer_unit
	end)

	SP.camera_hooked = true
end

function SP.prepare()
	if SP.unavailable then
		return false
	end

	if SP.ready then
		return true
	end

	SP.attempts = (SP.attempts or 0) + 1

	local host = SP.synchronizer()

	if not host or not host.add_bot then
		SP.unavailable = "this session has no bot synchronizer"

		trace("no bot synchronizer here - teammate viewpoints fall back to the free camera")

		return false
	end

	local player_manager = Managers.player

	if not player_manager or not player_manager.next_available_local_player_id then
		if SP.attempts >= 300 then
			SP.unavailable = "no player manager"
		end

		return false
	end

	SP.install_hooks()

	if not SP.camera_hooked then
		SP.unavailable = SP.unavailable or "the camera handler could not be hooked"

		return false
	end

	SP.ready = true

	return true
end

function SP.identity_for(identities, eid)
	if type(identities) ~= "table" then
		return nil
	end

	for i = 1, #identities do
		local entry = identities[i]

		if entry.eid == eid and entry.profile then
			return entry
		end
	end

	return nil
end

function SP.touch(eid)
	local bot = SP.bots[eid]

	if bot then
		SP.clock = (SP.clock or 0) + 1
		bot.used_at = SP.clock
	end
end

function SP.release(eid)
	local bot = SP.bots[eid]

	if not bot then
		return false
	end

	SP.bots[eid] = nil
	SP.by_id[bot.local_player_id] = nil

	if SP.target_eid == eid then
		SP.target_eid = nil
		SP.wanted_unit = nil
	end

	local removed = SP.remove_bot(SP.synchronizer(), bot.local_player_id)

	return removed
end

function SP.remove_bot_now(host, local_player_id)
	if Managers.player:player(Network.peer_id(), local_player_id) then
		host:remove_bot_safe(local_player_id)

		return true
	end

	if host:spawn_group_contains(local_player_id) then
		host:remove_bot(local_player_id)

		SP.stand_in_ids[local_player_id] = nil

		return true
	end

	return false
end

function SP.drop_nameplates()
	local hud = Managers.ui:get_hud()
	local nameplates = hud and hud:element("HudElementNameplates")

	if not nameplates then
		return false
	end

	nameplates:_nameplate_extension_scan()
	nameplates:_companion_nameplate_extension_scan()

	return true
end

function SP.remove_bot(host, local_player_id)
	if not host then
		return false
	end

	local X = mod.rec.compat
	local removed

	if X and X.as_game then
		removed = X.as_game(SP.remove_bot_now, host, local_player_id)
	else
		removed = SP.remove_bot_now(host, local_player_id)
	end

	if removed then
		SP.drop_nameplates()
	end

	return removed
end

function SP.evict(keep_eid)
	local oldest, oldest_at = nil, nil

	for eid, bot in pairs(SP.bots) do
		if eid ~= keep_eid and eid ~= SP.target_eid then
			local at = bot.used_at or 0

			if not oldest_at or at < oldest_at then
				oldest, oldest_at = eid, at
			end
		end
	end

	if not oldest then
		return false
	end

	return SP.release(oldest)
end

function SP.profile_copy(entry)
	local copy = {}

	for key, value in pairs(entry.profile) do
		copy[key] = value
	end

	copy.name = entry.name or copy.name

	return copy
end

function SP.spawn_body(entry)
	local host = SP.synchronizer()
	local player_manager = Managers.player

	if not host or not player_manager or not entry or not entry.eid or not entry.profile then
		return false
	end

	local peer = Network.peer_id()

	local id = player_manager:next_available_local_player_id(peer)

	while host:spawn_group_contains(id) do
		id = player_manager:next_available_local_player_id(peer, id + 1)
	end

	SP.requesting = true

	host:add_bot(id, SP.profile_copy(entry))

	SP.requesting = false

	SP.clock = (SP.clock or 0) + 1
	SP.bots[entry.eid] = { local_player_id = id, eid = entry.eid, name = entry.name, account_id = entry.account_id, used_at = SP.clock }
	SP.by_id[id] = entry.eid
	SP.stand_in_ids[id] = true

	return true
end

function SP.ensure(eid, identities)
	if not eid then
		return false
	end

	if SP.bots[eid] then
		SP.touch(eid)

		return true
	end

	if not SP.prepare() then
		return false
	end

	local entry = SP.identity_for(identities, eid)

	if not entry then
		return false
	end

	if SP.slot_count() >= MAX_BODIES then
		SP.evict(eid)
	end

	if SP.slot_count() >= MAX_BODIES then
		return false
	end

	return SP.spawn_body(entry)
end

function SP.prefetch(identities)
	if type(identities) ~= "table" or not SP.prepare() then
		return
	end

	for i = 1, #identities do
		if SP.slot_count() >= MAX_BODIES then
			return
		end

		local entry = identities[i]

		if entry.eid and entry.profile and not SP.bots[entry.eid] then
			SP.spawn_body(entry)
		end
	end
end

function SP.resolve(eid, bot)
	local player_manager = Managers.player

	if not player_manager or not player_manager.player then
		return
	end

	local player = player_manager:player(Network.peer_id(), bot.local_player_id)

	if not player then
		return
	end

	bot.player = player

	if not bot.unique_id then
		bot.unique_id = player:unique_id()
		SP.hidden_ids[bot.unique_id] = true
	end

	local unit = player.player_unit

	if not unit or not Unit_alive(unit) then
		return
	end

	bot.unit = unit
	bot.aimed = nil

	SP.name_body(bot)
	SP.hide_body(bot)
	SP.settle_aim(bot)
end

function SP.name_body(bot)
	SP.identify_body(bot)

	if bot.named or not bot.name or not bot.player then
		return
	end

	bot.named = true

	local profile = bot.player:profile()

	if type(profile) == "table" and profile.name ~= bot.name then
		profile.name = bot.name
	end
end

function SP.identify_body(bot)
	local player = bot.player
	local account_id = bot.account_id

	if not player or type(account_id) ~= "string" or account_id == "" then
		return false
	end

	if rawget(player, "_account_id") == account_id then
		return true
	end

	player._account_id = account_id

	return true
end

function SP.hide_body(bot)
	local unit = bot.unit

	if unit and Unit_alive(unit) then
		Unit_set_unit_visibility(unit, false, true)
	end
end

function SP.aim_as_teammate(unit)
	local extension = ScriptUnit.has_extension(unit, "first_person_system")

	if type(extension) ~= "table" then
		return false
	end

	local is_local = rawget(extension, "_is_local_unit")

	if is_local == false then
		return true
	end

	if is_local ~= true then
		return false
	end

	extension._is_local_unit = false

	return true
end

function SP.settle_aim(bot)
	if bot.aimed or not bot.unit then
		return bot.aimed == true
	end

	bot.aimed = SP.aim_as_teammate(bot.unit) or nil

	return bot.aimed == true
end

function SP.in_first_person(unit)
	if not unit then
		return false
	end

	local extension = ScriptUnit.has_extension(unit, "first_person_system")

	return extension ~= nil and extension:is_in_first_person_mode() == true
end

function SP.update()
	if not SP.ready then
		return
	end

	for eid, bot in pairs(SP.bots) do
		if not bot.unit or not Unit_alive(bot.unit) then
			bot.unit = nil
			bot.rig = nil

			SP.resolve(eid, bot)
		else
			if not bot.aimed then
				SP.settle_aim(bot)
			end

			SP.hide_body(bot)
		end
	end

	if SP.target_eid then
		SP.wanted_unit = SP.unit_for(SP.target_eid)
		SP.touch(SP.target_eid)
	else
		SP.wanted_unit = nil
	end
end

function SP.drive()
	if not SP.ready then
		return
	end

	local movement = SP.player_movement()

	if not movement then
		return
	end

	local PLAY = mod.rec.playback

	if not PLAY or PLAY.state ~= "playing" then
		return
	end

	local alpha = PLAY.drive_alpha or PLAY.alpha or 0

	for eid, bot in pairs(SP.bots) do
		local unit = bot.unit

		if unit and Unit_alive(unit) then
			local x, y, z = P.interpolated_position(eid, alpha)
			local dx, dy, dz = P.look_direction(eid)

			bot.driven = false

			if x and dx and SP.within_bounds(x, y, z) then
				local look = Quaternion.look(Vector3(dx, dy, dz), Vector3.up())
				local facing = Quaternion.axis_angle(Vector3.up(), math.atan2(-dx, dy))

				movement.teleport_fixed_update(unit, Vector3(x, y, z), facing)

				bot.driven = true

				PLAY.step_off_platform(unit)
				SP.aim_along(bot, look)
				PLAY.apply_camera_height(unit, eid)
				PLAY.note_body_velocity(unit, eid)
				SP.mirror_wield(eid, bot, unit)
			else
				SP.park(movement, unit, PLAY.local_unit)
			end
		end
	end
end

function SP.aim_along(bot, look)
	bot.player:set_orientation(Quaternion.yaw(look), Quaternion.pitch(look), 0)

	local input = ScriptUnit.has_extension(bot.unit, "input_system")
	local bot_input = input and input.bot_unit_input and input:bot_unit_input()

	if not bot_input then
		return false
	end

	bot_input:set_aim_rotation(look)
	bot_input:set_aiming(true, false, true)

	return true
end

function SP.bounds_limit()
	local limit = SP.limit

	if limit then
		return limit
	end

	local constants = require("scripts/network_lookup/network_constants")

	limit = math.min(constants.max_position, -constants.min_position) * 0.9

	SP.limit = limit

	return limit
end

function SP.within_bounds(x, y, z)
	local limit = SP.bounds_limit()

	return type(x) == "number" and type(y) == "number" and type(z) == "number"
		and math.abs(x) < limit and math.abs(y) < limit and math.abs(z) < limit
end

function SP.park(movement, unit, anchor)
	local position = Unit.world_position(unit, 1)

	if SP.within_bounds(position.x, position.y, position.z) then
		return false
	end

	local safe = anchor and Unit_alive(anchor) and Unit.world_position(anchor, 1)

	if not safe or not SP.within_bounds(safe.x, safe.y, safe.z) then
		safe = Vector3(0, 0, 0)
	end

	movement.teleport_fixed_update(unit, safe, Quaternion.identity())
	Unit.set_local_position(unit, 1, safe)
	World.update_unit_and_children(Unit.world(unit), unit)

	return true
end

function SP.wield_now(eid, slot)
	local bot = SP.bots[eid]
	local unit = bot and bot.unit

	if not unit or not Unit_alive(unit) then
		return false
	end

	SP.mirror_wield(eid, bot, unit, slot)

	return bot.wielded == slot
end

function SP.mirror_wield(eid, bot, unit, wanted)
	local PLAY = mod.rec.playback
	local slot = wanted or (PLAY and PLAY.recorded_slot_of and PLAY.recorded_slot_of(eid))

	if not slot or slot == bot.wielded or (not wanted and slot == bot.wield_refused) then
		return
	end

	local first = bot.wielded == nil

	if not SP.wield_api then
		SP.wield_api = require("scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout")
	end

	local loadout = ScriptUnit.has_extension(unit, "visual_loadout_system")

	if not loadout or not loadout.weapon_template_from_slot then
		return
	end

	local template = loadout:weapon_template_from_slot(slot)

	if type(template) ~= "table" then
		bot.wield_refused = slot

		return
	end

	if PLAY and PLAY.weapon_ready and not PLAY.weapon_ready(unit, slot) then
		return
	end

	SP.wield_api.wield_slot(slot, unit, Managers.time:time("gameplay"))

	bot.wielded = slot
	bot.wield_refused = nil

	if first and PLAY and PLAY.restore_first_person_move then
		PLAY.restore_first_person_move(eid)
	end
end

function SP.first_person_rig(bot)
	local unit = bot and bot.unit

	if not unit or not Unit_alive(unit) then
		return nil
	end

	if bot.rig and Unit_alive(bot.rig) then
		return bot.rig
	end

	local fp = ScriptUnit.has_extension(unit, "first_person_system")

	if not fp or not fp.first_person_unit then
		return nil
	end

	local rig = fp:first_person_unit()

	if not rig then
		return nil
	end

	bot.rig = rig

	return rig
end

function SP.apply_first_person_anim(eid, index, name)
	local bot = SP.bots[eid]

	if not bot then
		return false
	end

	local rig = SP.first_person_rig(bot)

	if not rig then
		return false
	end

	local P = mod.rec.puppets

	if P and P.resolve_anim_index then
		index = P.resolve_anim_index(rig, index, name)

		if not index then
			return false
		end
	end

	if index < 0 or index >= Unit.animation_event_count(rig) then
		return false
	end

	Unit.animation_event_by_index(rig, index)

	return true
end

function SP.set_target(eid)
	if not SP.ready or not SP.camera_hooked then
		return false
	end

	local unit = eid and SP.unit_for(eid)

	if not unit then
		return false
	end

	SP.target_eid = eid
	SP.wanted_unit = unit

	return true
end

function SP.reap(alive_fn)
	if not SP.ready or type(alive_fn) ~= "function" then
		return
	end

	for eid in pairs(SP.bots) do
		if eid ~= SP.target_eid and not alive_fn(eid) then
			SP.release(eid)
		end
	end
end

function SP.clear_target()
	if SP.target_eid == nil and SP.wanted_unit == nil then
		return
	end

	SP.target_eid = nil
	SP.wanted_unit = nil
end

function SP.teardown()
	SP.clear_target()

	local host = SP.synchronizer()

	if host then
		for _, bot in pairs(SP.bots) do
			SP.remove_bot(host, bot.local_player_id)
		end
	end

	SP.reset()
end

return SP
