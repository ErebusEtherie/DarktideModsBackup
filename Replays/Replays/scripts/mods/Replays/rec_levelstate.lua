local mod = get_mod("Replays")

local C = mod.rec.const
local R = mod.rec.reader

local LS = {}

local lua_os = Mods and Mods.lua and Mods.lua.os
local clock = lua_os and lua_os.clock or nil

if not clock then
	clock = rawget(_G, "Application") and Application.time_since_launch or function() return 0 end
end

LS.clock = clock
LS.budget = 0.003
LS.period = 1 / 30
LS.index = nil
LS.groups = {}
LS.applied = {}
LS.flows = {}
LS.holding = false
LS.play_count = { tick = nil, n = 0 }

LS.transient = {
	rpc_destructible_damage_taken = true,
	rpc_health_station_use = true,
}

LS.destroys = {
	rpc_destructible_last_destruction = "rpc_sync_destructible",
}

LS.fx_follow_ups = {
	"on_particle_link",
	"on_particle_link_pose",
	"on_particle_piece",
	"on_particle_move",
	"on_particle_var",
	"on_particle_material",
	"on_particle_surface",
}
LS.fx_min_life = 0.25
LS.fx_horizon = 120
LS.fx_more_cap = 6

function LS.fx_new()
	return { open_tick = {}, open_at = {}, open_more = {}, spans = {} }
end

LS.fx = LS.fx_new()

function LS.fx_born(state, pid)
	local fx = LS.fx

	fx.open_tick[pid] = state.tick
	fx.open_at[pid] = state.frame_at
	fx.open_more[pid] = nil
end

function LS.fx_touched(state, pid)
	local fx = LS.fx
	local at = state.frame_at

	if not fx.open_tick[pid] or fx.open_at[pid] == at then
		return
	end

	local more = fx.open_more[pid]

	if not more then
		more = {}
		fx.open_more[pid] = more
	end

	local n = #more

	if n >= LS.fx_more_cap or more[n] == at then
		return
	end

	more[n + 1] = at
end

function LS.fx_stopped(state, pid)
	local fx = LS.fx
	local born = fx.open_tick[pid]

	if not born then
		return
	end

	local at, more = fx.open_at[pid], fx.open_more[pid]

	fx.open_tick[pid] = nil
	fx.open_at[pid] = nil
	fx.open_more[pid] = nil

	if not at or (state.tick - born) * LS.period < LS.fx_min_life then
		return
	end

	local spans = fx.spans

	spans[#spans + 1] = { pid, born, state.tick, at, more or false }
end

function LS.fx_running(target_tick)
	LS.build_until(target_tick + math.ceil(LS.fx_horizon / LS.period))

	local spans = LS.fx.spans
	local wanted, frames, seen, count = {}, {}, {}, 0

	for i = 1, #spans do
		local span = spans[i]

		if span[2] <= target_tick and target_tick < span[3] then
			wanted[span[1]] = span[2]
			count = count + 1

			if not seen[span[4]] then
				seen[span[4]] = true
				frames[#frames + 1] = span[4]
			end

			local more = span[5]

			for k = 1, more and #more or 0 do
				if not seen[more[k]] then
					seen[more[k]] = true
					frames[#frames + 1] = more[k]
				end
			end
		end
	end

	table.sort(frames)

	return frames, wanted, count
end

LS.transient_events = {
	on_hit = true,
	create_particle = true,
}

LS.stories = {
	rpc_flow_state_story_played = "played",
	rpc_flow_state_story_stopped = "stopped",
}

LS.platform_msgs = {
	rpc_moveable_platform_set_direction = true,
}

LS.platform_baseline = {}
LS.anim_baseline = {}
LS.pose_baseline = {}
LS.state_baseline = {}
LS.story_holds = {}
LS.frame = 0
LS.anims = nil
LS.anim_scan_chunk = 2048
LS.anim_checks = 4
LS.anim_scratch = {}
LS.refire_seq = -1

LS.baseline_readers = {
	rpc_set_corruptor_eye_active = { arg = 2, field = "_eye_is_active", default = false },
	rpc_set_corruptor_eye_hidden = { arg = 2, field = "_eye_is_hidden", default = false },
	rpc_luggable_socket_set_visibility = { arg = 3, field = "_visible", default = false, level_arg = 2 },
	rpc_chest_set_state = { arg = 2, field = "_current_state", lookup = "chest_states" },
	rpc_light_controller_set_enabled = { arg = 2, field = "_enabled", default = false },
	rpc_set_animation_target = { arg = 2, field = "_animation_target", default = 0, same_arg = 4 },
	rpc_health_station_sync_charges = { arg = 2, field = "_charge_amount", default = 0 },
	rpc_moveable_platform_set_story = { arg = 2, field = "_story_name" },
	rpc_event_synchronizer_demolition_target_override = { arg = 2, field = "_override_objective_markers", present = true },
	rpc_prop_anim_set_variable = { arg = 4, variable = 3, level_arg = 2 },
	rpc_prop_anim_event_variable_float = { arg = 5, variable = 4, level_arg = 2 },
}

LS.restorable_interacts = {}
LS.interact_fields = {}

for name, field in pairs({ SET_ACTIVE = "_active", SET_MISSING = false, ELECTRIFIED = "_is_electrified" }) do
	local kind = C.INTERACT_OP and C.INTERACT_OP[name]

	if kind then
		LS.restorable_interacts[kind] = true
		LS.interact_fields[kind] = field
	end
end

LS.spec_index = {}

for index, spec in ipairs(C.LEVEL_MSG) do
	LS.spec_index[spec[2]] = index
end

function LS.class_of(index)
	local spec = C.LEVEL_MSG[index]

	if not spec then
		return nil
	end

	if spec.minigame then
		return "minigame"
	end

	if LS.transient[spec[2]] then
		return "transient"
	end

	if LS.stories[spec[2]] then
		return "story"
	end

	if LS.platform_msgs[spec[2]] then
		return "platform"
	end

	if spec[3] == "networked_timer_system" then
		return "timer"
	end

	if spec[3] == "decoder_device_system" then
		return "decoder"
	end

	return "state"
end

function LS.msg_group(index, args)
	local class = LS.class_of(index)

	if class ~= "state" and class ~= "story" and class ~= "timer" and class ~= "decoder" and class ~= "platform" then
		return nil
	end

	local spec = C.LEVEL_MSG[index]
	local name = spec[2]

	if class == "story" then
		return "story|" .. tostring(args[1]), "story", class
	end

	if class == "platform" then
		return "platform|" .. tostring(args[1]), index, class
	end

	if class == "timer" or class == "decoder" then
		return class .. "|" .. tostring(args[1]), index, class
	end

	local system = spec[3]
	local unit = tostring(args[spec.unit_arg or 1])

	if system == "component" then
		return "component|" .. unit .. "|" .. tostring(args[3]), index .. "|" .. tostring(args[4]), class
	elseif system == "flow_state" then
		return "flow|" .. unit .. "|" .. tostring(args[2]) .. "|" .. tostring(args[5]), index, class
	elseif name == "rpc_prop_anim_set_variable" then
		return "prop_var|" .. unit .. "|" .. tostring(args[3]), index, class
	elseif name == "rpc_prop_anim_event_variable_float" then
		return "prop_var|" .. unit .. "|" .. tostring(args[4]), index, class
	end

	if LS.destroys[name] then
		return system .. "|" .. unit, LS.spec_index[LS.destroys[name]], class
	end

	return system .. "|" .. unit, index, class
end

function LS.door_group(level_index)
	return "door|" .. tostring(level_index), "door", "door"
end

function LS.interact_group(kind, unit_id, is_level_unit)
	if not is_level_unit or not LS.restorable_interacts[kind] then
		return nil
	end

	return "interact|" .. tostring(unit_id), kind, "interact"
end

function LS.anim_group(level_index, event_index)
	return "anim|" .. tostring(level_index), event_index or "anim", "anim"
end

function LS.simple_group(level_index, eid, flags)
	if eid ~= nil and eid ~= C.INVALID_ID or level_index == nil or level_index == 0xFFFFFFFF or bit.band(flags or 0, C.SIMPLE_ANIM_FLAG.RESTATE) ~= 0 then
		return nil
	end

	return "simple|" .. tostring(level_index), "simple", "simple"
end

function LS.count_next(counter, tick)
	if counter.tick ~= tick then
		counter.tick = tick
		counter.n = 0
	end

	counter.n = counter.n + 1

	return (tick or 0) * 65536 + counter.n
end

function LS.next_seq(tick)
	return LS.count_next(LS.play_count, tick)
end

function LS.ready()
	return LS.index ~= nil
end

function LS.holds(index)
	local class = LS.class_of(index)
	local spec = C.LEVEL_MSG[index]

	if class == "transient" or (spec and LS.destroys[spec[2]]) then
		return true
	end

	return LS.holding and LS.index ~= nil and class ~= "minigame"
end

function LS.holds_other()
	return LS.holding and LS.index ~= nil
end

function LS.note(group, seq)
	if group then
		LS.applied[group] = seq
	end
end

function LS.note_msg(index, args, seq)
	LS.note(LS.msg_group(index, args), seq)
end

function LS.add(tick, seq, group, rkey, class, kind, args, n)
	if not group then
		return
	end

	local entry = LS.groups[group]

	if not entry then
		entry = { key = group, class = class, records = {} }
		LS.groups[group] = entry
	end

	local records = entry.records

	records[#records + 1] = { seq = seq, tick = tick, rkey = rkey, kind = kind, args = args, n = n }
end

function LS.index_sink(index_state)
	local sink = setmetatable({}, { __index = function() return LS.noop end })
	local counter = index_state.counter

	function sink.on_level_msg(_, index, args, n)
		local tick = index_state.tick
		local seq = LS.count_next(counter, tick)
		local group, rkey, class = LS.msg_group(index, args)

		LS.add(tick, seq, group, rkey, class, index, args, n)

		if group and LS.ahead(index_state, tick) then
			LS.remember_state(index, args)
		end
	end

	function sink.on_door(_, level_index, state_id, animate)
		local tick = index_state.tick
		local seq = LS.count_next(counter, tick)
		local group, rkey, class = LS.door_group(level_index)

		LS.add(tick, seq, group, rkey, class, "door", { level_index, state_id }, 2)
		LS.remember_anim_ahead(index_state, level_index, tick)
	end

	function sink.on_interact(_, kind, unit_id, is_level_unit, value)
		local tick = index_state.tick
		local seq = LS.count_next(counter, tick)
		local group, rkey, class = LS.interact_group(kind, unit_id, is_level_unit)

		LS.add(tick, seq, group, rkey, class, "interact", { kind, unit_id, value }, 3)

		local extension = group and LS.ahead(index_state, tick) and LS.interactee(unit_id)

		if extension then
			LS.remember_interact(kind, unit_id, is_level_unit, extension)
		end
	end

	function sink.on_level_anim_state(_, level_index, state)
		local tick = index_state.tick
		local seq = LS.count_next(counter, tick)
		local group, _, class = LS.anim_group(level_index)

		LS.add(tick, seq, group, "state", class, "anim_state", { level_index, state }, 2)
		LS.remember_anim_ahead(index_state, level_index, tick)
	end

	function sink.on_level_anim(_, level_index, event_index, name)
		local tick = index_state.tick
		local seq = LS.count_next(counter, tick)
		local group, rkey, class = LS.anim_group(level_index, event_index)

		LS.add(tick, seq, group, rkey, class, "anim", { level_index, event_index, name }, 3)
		LS.remember_anim_ahead(index_state, level_index, tick)
	end

	function sink.on_simple_anim(_, level_index, eid, from, to, speed, flags, identity)
		local tick = index_state.tick
		local seq = LS.count_next(counter, tick)
		local group, rkey, class = LS.simple_group(level_index, eid, flags)

		LS.add(tick, seq, group, rkey, class, "simple", { level_index, from, to, speed, flags, identity }, 6)
	end

	function sink.on_particle(_, pid)
		LS.fx_born(index_state, pid)
	end

	function sink.on_particle_stop(_, pid)
		LS.fx_stopped(index_state, pid)
	end

	function sink.on_level_flow(_, level_id, name)
		if name then
			LS.flows[#LS.flows + 1] = { index_state.tick, level_id, name }
		end
	end

	local function touched(_, pid)
		LS.fx_touched(index_state, pid)
	end

	for i = 1, #LS.fx_follow_ups do
		sink[LS.fx_follow_ups[i]] = touched
	end

	return sink
end

function LS.noop() end

function LS.ahead(state, tick)
	local live = state.live_tick

	return live ~= nil and live >= 0 and tick > live
end

function LS.remember_anim_ahead(state, level_index, tick)
	if not LS.anim_baseline[level_index] and LS.ahead(state, tick) then
		LS.remember_anim(level_index, mod.rec.world.level_unit(level_index))
	end
end

function LS.interactee(unit_id)
	local play = mod.rec.playback
	local system = play and play.interactee_system()
	local unit = system and mod.rec.world.level_unit(unit_id)

	return unit and system._unit_to_extension_map[unit] or nil
end

function LS.begin(path, period)
	LS.reset()

	if type(path) ~= "string" then
		return false
	end

	local reader = R.open(path)

	if not reader then
		return false
	end

	reader.level_remap = mod.rec.world.level_remap
	reader.ending_tick = R.ending_tick(reader)

	R.seek_offset(reader, reader.stream_offset)

	local state = { reader = reader, tick = -1, done = false, counter = { tick = nil, n = 0 } }

	state.sink = LS.index_sink(state)

	LS.index = state
	LS.period = period or LS.period
	LS.anims = { scan_at = 1, list = {}, next = 1, base = {}, poses = {}, last = {}, changes = {}, skip = {}, tick = nil, jump_left = 0 }

	return true
end

function LS.reset()
	local state = LS.index

	if state and state.reader then
		R.close(state.reader)
	end

	LS.index = nil
	LS.groups = {}
	LS.applied = {}
	LS.flows = {}
	LS.fx = LS.fx_new()
	LS.holding = false
	LS.play_count = { tick = nil, n = 0 }
	LS.platform_baseline = {}
	LS.anim_baseline = {}
	LS.pose_baseline = {}
	LS.state_baseline = {}
	LS.story_holds = {}
	LS.anims = nil
end

function LS.finish_index(state, counter)
	state.done = true

	if LS.index == state then
		LS.fx.open_tick = {}
		LS.fx.open_at = {}
		LS.fx.open_more = {}
	end

	if state.reader then
		R.close(state.reader)
	end

	state.reader = nil
end

function LS.step(state)
	state.frame_at = R.tell(state.reader)

	local tick, _, w, frame_end = R.next_frame(state.reader)

	if not tick then
		LS.finish_index(state, "playback.levelstate_indexed")

		return false
	end

	state.tick = tick

	R.dispatch(state.reader, w, frame_end, state.sink)

	return true
end

function LS.begin_catch_up()
	LS.holding = true
	LS.play_count = { tick = nil, n = 0 }
end

function LS.end_catch_up()
	LS.holding = false
end

function LS.build_until(tick)
	local state = LS.index

	if not state then
		return false
	end

	while not state.done and state.tick < tick do
		LS.step(state)
	end

	return state.done or state.tick >= tick
end

function LS.update(live_tick)
	LS.frame = LS.frame + 1

	LS.release_stories()
	LS.watch_anims(live_tick)

	local state = LS.index

	if not state or state.done then
		return
	end

	local stop_at = clock() + LS.budget

	state.live_tick = live_tick

	repeat
		if not LS.step(state) then
			break
		end
	until clock() >= stop_at

	state.live_tick = nil
end

function LS.copy(args, n)
	local copy = {}

	for i = 1, n do
		copy[i] = args[i]
	end

	return copy
end

function LS.story_time(start, elapsed)
	local time = (type(start) == "number" and start or 0) + math.max(elapsed, 0)
	local max = require("scripts/network_lookup/network_constants").story_time.max

	if time > max then
		time = max
	end

	return time
end

function LS.play_story(story_id, time)
	LS.apply_msg(LS.spec_index.rpc_flow_state_story_stopped, { story_id, time }, 2)

	return LS.apply_msg(LS.spec_index.rpc_flow_state_story_played, { story_id, time }, 2)
end

function LS.hold_story(story_id, time, key, seq)
	LS.story_holds[story_id] = { time = time, key = key, seq = seq, frame = LS.frame }

	return LS.play_story(story_id, time)
end

function LS.release_stories()
	for story_id, hold in pairs(LS.story_holds) do
		if LS.frame - hold.frame >= 2 then
			LS.story_holds[story_id] = nil

			if LS.applied[hold.key] == hold.seq then
				LS.apply_msg(LS.spec_index.rpc_flow_state_story_stopped, { story_id, hold.time }, 2)
			end
		end
	end
end

function LS.timer_extension(unit_id)
	local world = mod.rec.world
	local unit = world and world.level_unit(unit_id)

	if not unit then
		return nil
	end

	return ScriptUnit.has_extension(unit, "networked_timer_system")
end

function LS.timer_state(records, last, target_tick, extension)
	local max = rawget(extension, "_max_speed_modifier") or 1
	local reset = rawget(extension, "_reset_speed_modifier_on_state_change") ~= false
	local duration = rawget(extension, "_duration") or 0
	local s = { active = false, counting = false, total = 0, speed = 1, duration = nil }
	local last_time = nil
	local period = LS.period

	local function advance(time)
		if last_time and s.active and s.counting and s.total < duration then
			s.total = math.min(s.total + (time - last_time) * s.speed, duration)
		end

		last_time = time
	end

	for i = 1, last do
		local record = records[i]
		local spec = C.LEVEL_MSG[record.kind]
		local name = spec and spec[2]
		local args = record.args

		advance(record.tick * period)

		if name == "rpc_networked_timer_sync_state" then
			s.active = args[2] == true
			s.counting = args[3] == true
			s.total = type(args[4]) == "number" and args[4] or 0
			s.speed = max * math.min(math.max(type(args[5]) == "number" and args[5] or 0, 0), 1)
		elseif name == "rpc_networked_timer_start" then
			s.active, s.counting = true, true

			if reset then
				s.speed = 1
			end
		elseif name == "rpc_networked_timer_pause" then
			s.counting = false

			if reset then
				s.speed = 1
			end
		elseif name == "rpc_networked_timer_stop" then
			s.active, s.counting, s.total = false, false, 0

			if reset then
				s.speed = 1
			end
		elseif name == "rpc_networked_timer_finished" then
			s.active, s.counting, s.total = false, false, 0
		elseif name == "rpc_networked_timer_fast_forward" then
			s.speed = math.min(math.max(s.speed, 1) + 1, max)
		elseif name == "rpc_networked_timer_set_speed_modifier" then
			s.speed = max * math.min(math.max(type(args[2]) == "number" and args[2] or 0, 0), 1)
		elseif name == "rpc_networked_timer_set_duration" and type(args[2]) == "number" then
			duration = args[2]
			s.duration = args[2]
		end
	end

	advance(target_tick * period)

	s.normalized = max > 0 and s.speed / max or 0

	return s
end

function LS.apply_msg(index, args, n)
	local world = mod.rec.world

	if not world then
		return false
	end

	LS.remember_state(index, args)

	return world.on_level_msg(index, args, n) == true
end

function LS.apply_timer(group, last, target_tick)
	local records = group.records
	local unit_id = records[last].args[1]
	local extension = LS.timer_extension(unit_id)

	if not extension then
		return false
	end

	local s = LS.timer_state(records, last, target_tick, extension)

	if s.duration then
		LS.apply_msg(LS.spec_index.rpc_networked_timer_set_duration, { unit_id, s.duration }, 2)
	end

	return LS.apply_msg(LS.spec_index.rpc_networked_timer_sync_state, { unit_id, s.active, s.counting, s.total, s.normalized }, 5)
end

function LS.decoder_state(records, last)
	local s = { enabled = false, placed = false, started = false, interrupted = false, finished = false }

	for i = 1, last do
		local spec = C.LEVEL_MSG[records[i].kind]
		local name = spec and spec[2]
		local args = records[i].args

		if name == "rpc_decoder_device_hot_join" then
			s.enabled, s.placed, s.started, s.interrupted, s.finished = args[2] == true, args[3] == true, args[4] == true, args[5] == true, args[6] == true
		elseif name == "rpc_decoder_device_enable_unit" then
			s.enabled = true
		elseif name == "rpc_decoder_device_place_unit" then
			s.placed = true
		elseif name == "rpc_decoder_device_start_decode" then
			s.started, s.interrupted = true, false
		elseif name == "rpc_decoder_device_decode_interrupt" then
			s.interrupted = true
		elseif name == "rpc_decoder_device_finished" then
			s.finished = true
		end
	end

	return s
end

function LS.apply_decoder(group, last)
	local unit_id = group.records[last].args[1]
	local s = LS.decoder_state(group.records, last)
	local ok = LS.apply_msg(LS.spec_index.rpc_decoder_device_hot_join, { unit_id, s.enabled, s.placed, s.started, s.interrupted, s.finished }, 6)

	if s.finished then
		LS.apply_msg(LS.spec_index.rpc_decoder_device_finished, { unit_id }, 1)
	end

	return ok
end

function LS.timer_running(group, last, target_tick)
	local extension = LS.timer_extension(group.records[last].args[1])

	if not extension then
		return false
	end

	local s = LS.timer_state(group.records, last, target_tick, extension)

	return s.active and s.counting
end

function LS.event_name(event_id)
	return require("scripts/utilities/component").event_lookup[event_id]
end

function LS.apply_record(record, target_tick)
	local kind = record.kind
	local play = mod.rec.playback

	if kind == "door" then
		return play and play.apply_door(record.args[1], record.args[2], false) or false
	elseif kind == "interact" then
		return play and play.apply_interact(record.args[1], record.args[2], true, record.args[3]) or false
	elseif kind == "anim" then
		return play and play.apply_level_anim(record.args[1], record.args[2], record.args[3]) or false
	elseif kind == "simple" then
		local a = record.args

		return play and play.apply_simple_anim(a[1], a[2], a[3], a[4], a[5], a[6], (target_tick - record.tick) * LS.period) or false
	end

	local spec = C.LEVEL_MSG[kind]

	if not spec then
		return false
	end

	local name = spec[2]
	local args = LS.copy(record.args, record.n)

	if spec[3] == "component" and LS.transient_events[LS.event_name(args[4]) or ""] then
		return false
	end

	if LS.destroys[name] then
		local world = mod.rec.world
		local visible = true

		if world and world.destructible_visible then
			visible = world.destructible_visible(args[1]) ~= false
		end

		return LS.apply_msg(LS.spec_index[LS.destroys[name]], { args[1], args[2], 0, visible, true }, 5)
	end

	if spec[3] == "flow_state" and not LS.stories[name] then
		args[4] = true
	elseif name == "rpc_sync_destructible" then
		args[5] = true
	elseif name == "rpc_flow_state_story_played" then
		return LS.play_story(args[1], LS.story_time(args[2], (target_tick - record.tick) * LS.period))
	elseif name == "rpc_flow_state_story_stopped" then
		return LS.hold_story(args[1], args[2], (LS.msg_group(kind, args)), record.seq)
	elseif name == "rpc_set_animation_target" and type(args[2]) == "number" then
		args[4] = args[2]

		return LS.apply_msg(kind, args, math.max(record.n or 0, 4))
	end

	return LS.apply_msg(kind, args, record.n)
end

function LS.platform_story(unit_id)
	local unit = mod.rec.world.level_unit(unit_id)
	local extension = unit and ScriptUnit.has_extension(unit, "moveable_platform_system")

	if not extension then
		return nil
	end

	local manager = Managers.state.network_story
	local name, level = rawget(extension, "_story_name"), rawget(extension, "_level")
	local stories = rawget(manager, "_levels")[level]
	local story = stories and stories[name]

	if not story then
		return nil
	end

	return {
		extension = extension,
		manager = manager,
		story = story,
		name = name,
		level = level,
		storyteller = rawget(manager, "_storyteller"),
	}
end

function LS.read_platform(p)
	local states = p.manager.NETWORK_STORY_STATES
	local time = 0

	if p.story.state ~= states.not_created then
		time = p.storyteller:time(p.story.id)
	end

	return {
		time = time,
		speed = p.story.speed or 0,
		state = p.story.state,
		direction = rawget(p.extension, "_story_direction"),
	}
end

function LS.set_platform(p, time, speed, state, direction)
	local manager = p.manager
	local states = manager.NETWORK_STORY_STATES

	if state == states.not_created then
		return false
	end

	if p.story.state == states.not_created then
		manager:_create_story(p.name, p.level)
	end

	local story = p.story

	p.storyteller:set_time(story.id, time)
	p.storyteller:set_speed(story.id, speed)

	story.speed = speed

	manager:_change_state(story, state)

	p.extension._story_direction = direction

	return true
end

function LS.show_platform_parts(p)
	local unit = rawget(p.extension, "_unit")

	if not unit or not Unit.alive(unit) then
		return 0
	end

	local shown = 0

	for i = 1, Unit.data_table_size(unit, "attached_items") or 0 do
		local part = Unit.get_data(unit, "attached_items", i)

		if part and Unit.alive(part) then
			Unit.set_unit_visibility(part, true)

			shown = shown + 1
		end
	end

	return shown
end

LS.platform_direction = { "none", "forward", "backward" }

function LS.platform_at(group, last, target_tick, length, speed_forward, speed_backward)
	local move = nil

	for i = last or 0, 1, -1 do
		local direction = LS.platform_direction[group.records[i].args[2]]

		if direction == "forward" or direction == "backward" then
			move = group.records[i]

			break
		end
	end

	if not move then
		return nil
	end

	local elapsed = math.max(0, (target_tick - move.tick) * LS.period)

	if LS.platform_direction[move.args[2]] == "forward" then
		local time = elapsed * speed_forward

		if time >= length then
			return length, 0, "pause_at_end", "none"
		end

		return time, speed_forward, "playing", "forward"
	end

	local time = length - elapsed * speed_backward

	if time <= 0 then
		return 0, 0, "pause_at_start", "none"
	end

	return time, -speed_backward, "playing", "backward"
end

function LS.apply_platform(group, last, target_tick)
	local records = group.records
	local unit_id = records[1] and records[1].args[1]
	local p = unit_id and LS.platform_story(unit_id)

	if not p then
		return false
	end

	LS.remember_platform(unit_id)

	local baseline = LS.platform_baseline[unit_id]
	local length = p.manager:get_story_length(p.name, p.level)
	local speed_forward = rawget(p.extension, "_story_speed_forward") or 1
	local speed_backward = rawget(p.extension, "_story_speed_backward") or 1
	local time, speed, state, direction = LS.platform_at(group, last, target_tick, length, speed_forward, speed_backward)

	if not time then
		return LS.set_platform(p, baseline.time, baseline.speed, baseline.state, baseline.direction)
	end

	LS.show_platform_parts(p)

	return LS.set_platform(p, time, speed, state, direction)
end

function LS.remember_anim(level_index, unit)
	if LS.anim_baseline[level_index] or not unit or not Unit.alive(unit) or not Unit.has_animation_state_machine(unit) then
		return false
	end

	local state = Unit.animation_get_state(unit)

	if #state == 0 then
		return false
	end

	local copy = {}

	for i = 1, #state do
		copy[i] = state[i]
	end

	LS.anim_baseline[level_index] = copy
	LS.pose_baseline[level_index] = LS.read_poses(unit)

	return true
end

function LS.read_poses(unit)
	local poses = {}

	for i = 2, Unit.num_scene_graph_items(unit) do
		poses[i - 1] = Matrix4x4Box(Unit.local_pose(unit, i))
	end

	return poses
end

function LS.set_poses(unit, poses)
	for i = 1, #poses do
		Unit.set_local_pose(unit, i + 1, poses[i]:unbox())
	end
end

function LS.rewind_anim(level_index, state)
	if state and not LS.pose_restore_allowed then
		state = nil
	end

	local unit = mod.rec.world.level_unit(level_index)

	LS.remember_anim(level_index, unit)

	local baseline = state or LS.anim_baseline[level_index]

	if not baseline then
		return false
	end

	if not unit or not Unit.has_animation_state_machine(unit) then
		return false
	end

	if #Unit.animation_get_state(unit) ~= #baseline then
		return false
	end

	Unit.animation_set_state(unit, unpack(baseline))

	if not state then
		LS.set_poses(unit, LS.pose_baseline[level_index])
	end

	return true
end

function LS.copy_state(state, n)
	local copy = {}

	for i = 1, n do
		copy[i] = state[i]
	end

	return copy
end

function LS.same_state(a, state, n)
	if #a ~= n then
		return false
	end

	for i = 1, n do
		if a[i] ~= state[i] then
			return false
		end
	end

	return true
end

function LS.scan_anim_units(w, units)
	local stop = math.min(w.scan_at + LS.anim_scan_chunk - 1, #units)

	for i = w.scan_at, stop do
		local unit = units[i]

		if unit and Unit.alive(unit) and Unit.has_animation_state_machine(unit) then
			local state, n = Unit.animation_get_state(unit, LS.anim_scratch)

			if n > 0 then
				local base = LS.copy_state(state, n)

				w.list[#w.list + 1] = i
				w.base[i] = base
				w.last[i] = base
				w.poses[i] = LS.read_poses(unit)
			end
		end
	end

	w.scan_at = stop + 1
end

function LS.check_anim_unit(w, units, i)
	local unit = units[i]

	if w.skip[i] or not unit or not Unit.alive(unit) then
		return
	end

	local state, n = Unit.animation_get_state(unit, LS.anim_scratch)

	if n == 0 or LS.same_state(w.last[i], state, n) then
		return
	end

	local copy = LS.copy_state(state, n)

	w.last[i] = copy

	if w.jump_left > 0 then
		return
	end

	local changes = w.changes[i]

	if not changes then
		changes = {}
		w.changes[i] = changes
	end

	changes[#changes + 1] = { tick = w.tick, state = copy }
end

function LS.watch_anims(live_tick)
	local w = LS.anims
	local units = w and rawget(Managers.state.unit_spawner, "_level_unit_array")

	if not units then
		return
	end

	w.tick = live_tick

	if w.scan_at <= #units then
		LS.scan_anim_units(w, units)

		return
	end

	local list = w.list

	for _ = 1, math.min(LS.anim_checks, #list) do
		if w.next > #list then
			w.next = 1
		end

		LS.check_anim_unit(w, units, list[w.next])

		w.next = w.next + 1

		if w.jump_left > 0 then
			w.jump_left = w.jump_left - 1
		end
	end
end

function LS.recorded_anim(i)
	return LS.groups["anim|" .. i] ~= nil or LS.groups["door|" .. i] ~= nil or LS.groups["simple|" .. i] ~= nil
end

function LS.rewind_flow_anims(target_tick)
	local w = LS.anims
	local units = w and w.tick and rawget(Managers.state.unit_spawner, "_level_unit_array")

	if not units then
		return false
	end

	w.jump_left = #w.list

	if target_tick >= w.tick then
		return false
	end

	local reset = false

	for i = 1, #w.list do
		local index = w.list[i]
		local unit = units[index]

		if not w.skip[index] and LS.recorded_anim(index) then
			w.skip[index] = true
			w.changes[index] = nil
		end

		if not w.skip[index] and unit and Unit.alive(unit) then
			local changes = w.changes[index]
			local keep = changes and #changes or 0

			while keep > 0 and changes[keep].tick > target_tick do
				changes[keep] = nil
				keep = keep - 1
			end

			local wanted = keep > 0 and changes[keep].state or w.base[index]
			local state, n = Unit.animation_get_state(unit, LS.anim_scratch)

			if n == #wanted and not LS.same_state(wanted, state, n) then
				Unit.animation_set_state(unit, unpack(wanted))

				if keep == 0 then
					LS.set_poses(unit, w.poses[index])
				end

				reset = true
			end

			w.last[index] = wanted
		end
	end

	w.tick = target_tick

	return reset
end

function LS.refire_flow_states()
	for key, group in pairs(LS.groups) do
		local first = group.records[1]
		local spec = first and C.LEVEL_MSG[first.kind]

		if group.class == "state" and spec and spec[3] == "flow_state" and LS.applied[key] ~= nil then
			LS.applied[key] = LS.refire_seq
		end
	end
end

function LS.read_baseline(index, args)
	local spec = C.LEVEL_MSG[index]
	local reader = spec and LS.baseline_readers[spec[2]]

	if not reader or type(args) ~= "table" then
		return nil
	end

	local is_level = true

	if reader.level_arg then
		is_level = args[reader.level_arg] == true
	end

	local unit = is_level and mod.rec.world.level_unit(args[1]) or nil
	local value = nil

	if reader.variable then
		if not unit or not Unit.has_animation_state_machine(unit) or not mod.rec.world.level_anim_fits(args[1]) then
			return nil
		end

		value = Unit.animation_get_variable(unit, args[reader.variable])
	else
		local system = unit and Managers.state.extension:system(spec[3])
		local map = system and rawget(system, "_unit_to_extension_map")
		local extension = map and map[unit]

		if not extension then
			return nil
		end

		value = rawget(extension, reader.field)

		if reader.lookup then
			value = require("scripts/network_lookup/network_lookup")[reader.lookup][value]
		elseif reader.present then
			value = value ~= nil
		elseif value == nil then
			value = reader.default
		end
	end

	local copy = LS.copy(args, #args)

	copy[reader.arg] = value

	if reader.same_arg then
		copy[reader.same_arg] = value
	end

	return copy
end

function LS.remember_interact(kind, unit_id, is_level_unit, extension)
	local group, rkey = LS.interact_group(kind, unit_id, is_level_unit)
	local key = group and group .. "|" .. tostring(rkey)

	if not key or LS.state_baseline[key] then
		return false
	end

	local field = LS.interact_fields[kind]
	local value = field and rawget(extension, field) or false

	LS.state_baseline[key] = { interact = true, args = { kind, unit_id, value and 1 or 0 }, n = 3 }

	return true
end

function LS.remember_platform(unit_id)
	if LS.platform_baseline[unit_id] then
		return false
	end

	local p = LS.platform_story(unit_id)

	if not p then
		return false
	end

	LS.platform_baseline[unit_id] = LS.read_platform(p)

	return true
end

function LS.remember_state(index, args)
	local group, rkey, class = LS.msg_group(index, args)

	if class == "platform" and type(args) == "table" then
		return LS.remember_platform(args[1])
	end

	if class ~= "state" or not group then
		return false
	end

	local key = group .. "|" .. tostring(rkey)

	if LS.state_baseline[key] then
		return false
	end

	local baseline = LS.read_baseline(index, args)

	if not baseline then
		return false
	end

	LS.state_baseline[key] = { index = index, args = baseline, n = #baseline }

	return true
end

function LS.apply_baseline(entry)
	if entry.interact then
		local play = mod.rec.playback

		return play and play.apply_interact(entry.args[1], entry.args[2], true, entry.args[3]) or false
	end

	return LS.apply_msg(entry.index, LS.copy(entry.args, entry.n), entry.n)
end

function LS.baselines_missing(group, present)
	local list = {}
	local done = {}
	local records = group.records

	for i = 1, #records do
		local rkey = records[i].rkey

		if not present[rkey] and not done[rkey] then
			done[rkey] = true

			local entry = LS.state_baseline[group.key .. "|" .. tostring(rkey)]

			if entry then
				list[#list + 1] = entry
			end
		end
	end

	return list
end

function LS.last_at(records, target_tick)
	for i = #records, 1, -1 do
		if records[i].tick <= target_tick then
			return i
		end
	end

	return nil
end

function LS.flow_default(group)
	local first = group.records[1]
	local args = first and first.args

	if not args then
		return nil
	end

	local unit = not args[5] and mod.rec.world.level_unit(args[1]) or nil
	local unit_states = rawget(Managers.state.networked_flow_state, "_object_states")[unit]
	local state_name = unit_states and unit_states.lookup[args[2]]
	local state = state_name and unit_states.states[state_name]
	local default = state and state.default_value

	if default == nil then
		return nil
	end

	return { args[1], args[2], default, true, args[5] }
end

function LS.earliest_tick()
	local earliest = nil

	for _, group in pairs(LS.groups) do
		local first = group.records[1]

		if first and (earliest == nil or first.tick < earliest) then
			earliest = first.tick
		end
	end

	return earliest
end

function LS.infer_start_states(current_tick)
	local inferred = 0

	for _, group in pairs(LS.groups) do
		local first = group.records[1]
		local spec = first and C.LEVEL_MSG[first.kind]
		local args = first and first.args

		if group.class == "state" and spec and spec[2] == "rpc_flow_state_bool_changed" and type(args[3]) == "boolean" and args[4] ~= true then
			local default = LS.flow_default(group)

			if default and default[3] == args[3] then
				local start = { args[1], args[2], not args[3], true, args[5] }

				table.insert(group.records, 1, { seq = 0, tick = 0, rkey = first.rkey, kind = first.kind, args = start, n = 5 })

				if first.tick > (current_tick or 0) and LS.apply_msg(first.kind, start, 5) then
					LS.applied[group.key] = 0
				end

				inferred = inferred + 1
			end
		end
	end

	return inferred
end

function LS.revert(group)
	local class = group.class
	local first = group.records[1]

	if class == "state" and first and C.LEVEL_MSG[first.kind] and C.LEVEL_MSG[first.kind][3] == "flow_state" then
		local args = LS.flow_default(group)

		if args then
			return LS.apply_msg(first.kind, args, 5)
		end
	elseif class == "story" and first then
		return LS.hold_story(first.args[1], 0, group.key, nil)
	elseif class == "anim" and first then
		return LS.rewind_anim(first.args[1])
	elseif class == "simple" and first then
		local play = mod.rec.playback
		local a = first.args

		return play and play.apply_simple_anim(a[1], a[2], a[3], a[4], a[5], a[6], nil) or false
	elseif class == "state" or class == "interact" then
		local reverted = 0
		local list = LS.baselines_missing(group, {})

		for i = 1, #list do
			if LS.apply_baseline(list[i]) then
				reverted = reverted + 1
			end
		end

		if reverted > 0 then
			return true
		end
	end

	return false
end

function LS.plan(target_tick, settings)
	local plan = {}

	for key, group in pairs(LS.groups) do
		local records = group.records
		local last = LS.last_at(records, target_tick)
		local class = group.class
		local applied = LS.applied[key]

		if class == "anim" and not (settings and settings.playback_level) then
			last = nil
			applied = nil
		end

		if last then
			local wanted = records[last].seq
			local stale = applied ~= wanted

			if class == "platform" then
				plan[#plan + 1] = { seq = wanted, group = group, last = last, wanted = wanted, platform = true, late = true }
			elseif class == "timer" then
				if stale or LS.timer_running(group, last, target_tick) then
					plan[#plan + 1] = { seq = wanted, group = group, last = last, wanted = wanted, timer = true }
				end
			elseif class == "decoder" then
				if stale then
					plan[#plan + 1] = { seq = wanted, group = group, last = last, wanted = wanted, decoder = true }
				end
			elseif class == "story" then
				local spec = C.LEVEL_MSG[records[last].kind]

				if stale or (spec and LS.stories[spec[2]] == "played") then
					plan[#plan + 1] = { seq = wanted, group = group, record = records[last], wanted = wanted }
				end
			elseif stale then
				local seen = {}
				local first_seq = wanted
				local pose = nil

				for i = last, 1, -1 do
					local record = records[i]

					if class == "anim" and record.kind == "anim_state" then
						if LS.pose_restore_allowed then
							pose = record

							break
						end
					elseif not seen[record.rkey] then
						seen[record.rkey] = true
						plan[#plan + 1] = { seq = record.seq, group = group, record = record, wanted = wanted }

						if record.seq < first_seq then
							first_seq = record.seq
						end
					end
				end

				if class == "anim" then
					plan[#plan + 1] = {
						seq = math.min(first_seq, pose and pose.seq or first_seq) - 0.5,
						group = group,
						anim_rewind = records[1].args[1],
						pose = pose and pose.args[2] or nil,
						wanted = wanted,
					}
				elseif class == "state" or class == "interact" then
					local list = LS.baselines_missing(group, seen)

					for i = 1, #list do
						plan[#plan + 1] = { seq = first_seq - 0.5, group = group, baseline = list[i] }
					end
				end
			end
		elseif class == "platform" then
			plan[#plan + 1] = { seq = records[1].seq, group = group, platform = true, late = true }
		elseif applied then
			plan[#plan + 1] = { seq = records[1].seq, group = group, revert = true }
		end
	end

	table.sort(plan, function(a, b)
		if (a.late == true) ~= (b.late == true) then
			return b.late == true
		end

		return a.seq < b.seq
	end)

	return plan
end

function LS.restore(target_tick, settings)
	if not LS.index then
		return 0
	end

	LS.build_until(target_tick)

	if LS.rewind_flow_anims(target_tick) then
		LS.refire_flow_states()
	end

	local plan = LS.plan(target_tick, settings)
	local applied = 0

	for i = 1, #plan do
		local step = plan[i]
		local ok = false

		if step.anim_rewind then
			ok = LS.rewind_anim(step.anim_rewind, step.pose)
			LS.applied[step.group.key] = step.wanted
		elseif step.baseline then
			ok = LS.apply_baseline(step.baseline)
		elseif step.platform then
			ok = LS.apply_platform(step.group, step.last, target_tick)
			LS.applied[step.group.key] = step.wanted
		elseif step.revert then
			ok = LS.revert(step.group)
			LS.applied[step.group.key] = nil
		elseif step.timer then
			ok = LS.apply_timer(step.group, step.last, target_tick)
			LS.applied[step.group.key] = step.wanted
		elseif step.decoder then
			ok = LS.apply_decoder(step.group, step.last)
			LS.applied[step.group.key] = step.wanted
		else
			ok = LS.apply_record(step.record, target_tick)
			LS.applied[step.group.key] = step.wanted
		end

		if ok then
			applied = applied + 1
		end
	end

	return applied
end

return LS
