---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_events then
	return mod.hud_studio_events
end

local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")

---@class BlockEvent
---@field when Binding?                            the trigger: a `source`, `code` or `conditions` binding, or a `sound` record
---@field edge "true"|"false"|"changes"|"while"?   which change of the trigger matters; nil == "true"
---@field delay number?                            seconds the trigger must hold its state first
---@field linger number?                           "while": seconds to stay entered after it drops
---@field cooldown number?                         one-shots: seconds before it may fire again
---@field actions EventAction[]?                   what runs, in order; nil == nothing yet
---@field off boolean?                             switched off in the form; never compiled
---@field run_hidden boolean?                      keeps running while the block's conditions hide it; nil == follows the block

---@class EventAction
---@field kind string        a key of KINDS
---@field file string?       audio: the file, or "<folder>/*" for a random one (see blocks/simple_audio)
---@field volume number?     audio: percent, nil == 100
---@field volume_read { kind: "variable", variable: string }?  audio: reads the volume off a number variable; `volume` stays the fallback
---@field loop boolean|"retrigger"|nil  audio, held: false plays it once, cut off at exit; nil == a gapless loop, "retrigger" == played again as each pass ends; either plays its last pass out
---@field fade_out number?   audio: seconds to fade over on exit -- a held play-once, or what a repeat still has playing
---@field sound string?      wwise: `wwise/events/...` or a `loc_...` dialogue line
---@field pattern string?    silence: a Lua pattern over game sound names (SimpleAudio's hook_sound form)
---@field wait number?       fired: seconds after the trigger before it (first) runs
---@field every number?      fired, in a window: seconds between repeats

---@class PendingAction
---@field action EventAction
---@field at number       when it is next due, on the clock Events.schedule was given
---@field every number?   repeats this often once due; nil == runs once and is dropped
---@field playing any[]?  a repeat's playbacks still going, faded out as its window closes (Events.stop)

---@class EventHandle
---@field action EventAction?  what was entered; nil for a sound trigger's listener
---@field exit (fun(action: EventAction|nil, handle: EventHandle))?  the kind's `exit` as it stood on entry
---@field idle number?         seconds since the last vouch, counted by a started file
---@field vouched_at number?   the game's main time at the last vouch

---@class EventActionKind

---@field fire (fun(action: EventAction, values: table<string, any>|nil, playing: any[]|nil, heard: HeardSound|nil): boolean)|nil
---@field enter (fun(action: EventAction, values: table<string, any>|nil): EventHandle|nil)|nil
---@field exit (fun(action: EventAction, handle: EventHandle))|nil

---@field can_hold (fun(action: EventAction): boolean)|nil

---@type table<string, EventActionKind>
local KINDS = {
	audio = {
		fire = SimpleAudio.play,
		enter = SimpleAudio.start,
		exit = SimpleAudio.stop,
		can_hold = SimpleAudio.can_hold,
	},

	wwise = { fire = SimpleAudio.play_sound },

	replay = { fire = SimpleAudio.replay },

	silence = { enter = SimpleAudio.silence, exit = SimpleAudio.unsilence },
}

---@class Events
local Events = {}

local NO_ACTIONS = {}

Events.KIND_DEFAULT = "audio"
Events.EDGE_DEFAULT = "true"

Events.EDGE_HELD = "while"

Events.MAX_EVENTS = 8

Events.MAX_ACTIONS = 4

---@param action EventAction|nil
---@return boolean
function Events.holds(action)
	local action_kind = KINDS[action and action.kind or Events.KIND_DEFAULT]
	if not (action_kind and action_kind.enter) then
		return false
	end
	return not (action and action_kind.can_hold) or action_kind.can_hold(action)
end

---@param action EventAction|nil
---@return boolean
function Events.fires(action)
	local action_kind = KINDS[action and action.kind or Events.KIND_DEFAULT]
	return action_kind ~= nil and action_kind.fire ~= nil
end

---@param event BlockEvent
---@return EventAction[]
local function actions_of(event)
	local actions = event.actions
	return type(actions) == "table" and actions or NO_ACTIONS
end

---@param event BlockEvent
---@param values table<string, any>|nil  the block's variable values
---@return boolean ran  whether any of them did
function Events.fire(event, values)
	local actions = actions_of(event)
	local ran = false
	for i = 1, #actions do
		local action = actions[i]
		local action_kind = type(action) == "table" and KINDS[action.kind] or nil
		if action_kind and action_kind.fire and action_kind.fire(action, values) == true then
			ran = true
		end
	end
	return ran
end

---@param event BlockEvent
---@return boolean
function Events.sound_trigger(event)
	local when = event.when
	return type(when) == "table" and when.kind == "sound"
end

---@param action EventAction|nil
---@return number|nil
function Events.repeats(action)
	local every = type(action) == "table" and action.every or nil
	if type(every) == "number" and every > 0 and Events.fires(action) then
		return every
	end
	return nil
end

---@param action EventAction|nil
---@return boolean
function Events.held_in_window(action)
	return Events.repeats(action) == nil and Events.holds(action)
end

---@param event BlockEvent
---@return boolean
function Events.timed(event)
	local actions = actions_of(event)
	for i = 1, #actions do
		local action = actions[i]
		if type(action) == "table" and Events.fires(action) then
			if Events.repeats(action) or (type(action.wait) == "number" and action.wait > 0) then
				return true
			end
		end
	end
	return false
end

---@param event BlockEvent
---@return string|nil
function Events.stop_name(event)
	if not Events.sound_trigger(event) then
		return nil
	end
	local when = event.when
	if type(when.stop) == "string" and when.stop ~= "" then
		return when.stop
	end
	local exact = (when.match or SimpleAudio.MATCH_DEFAULT) == "exact"
	if exact and type(when.pattern) == "string" and when.pattern ~= "" then
		return SimpleAudio.stop_name(when.pattern)
	end
	return nil
end

---@param event BlockEvent
---@return boolean
function Events.sound_window(event)
	if Events.stop_name(event) == nil then
		return false
	end
	local actions = actions_of(event)
	for i = 1, #actions do
		if Events.repeats(actions[i]) then
			return true
		end
	end
	return false
end

---@param event BlockEvent
---@param now number
---@param pending PendingAction[]|nil  the event's list; made on the first action to queue
---@param windowed boolean|nil
---@param holding boolean|nil
---@param values table<string, any>|nil  the block's variable values
---@param heard HeardSound|nil  a sound trigger's sound
---@return PendingAction[]|nil pending
function Events.schedule(event, now, pending, windowed, holding, values, heard)
	local actions = actions_of(event)
	for i = 1, #actions do
		local action = actions[i]
		local action_kind = type(action) == "table" and KINDS[action.kind] or nil
		if action_kind and action_kind.fire and not (holding and Events.held_in_window(action)) then
			local every = windowed and Events.repeats(action) or nil
			local at = now + (type(action.wait) == "number" and action.wait > 0 and action.wait or 0)

			local playing = every and {} or nil
			if at <= now then
				action_kind.fire(action, values, playing, heard)
				at = every and (now + every) or nil
			end
			if at then
				pending = pending or {}
				pending[#pending + 1] = { action = action, at = at, every = every, playing = playing }
			end
		end
	end
	return pending
end

---@param pending PendingAction[]
---@param now number
---@param values table<string, any>|nil  the block's variable values, as they stand now
function Events.drain(pending, now, values)
	local kept = 0
	for i = 1, #pending do
		local entry = pending[i]
		local keep = true
		if entry.at <= now then
			local action_kind = KINDS[entry.action.kind]
			if action_kind and action_kind.fire then
				action_kind.fire(entry.action, values, entry.playing)
			end
			local every = entry.every
			if every then
				entry.at = entry.at + every
				if entry.at <= now then
					entry.at = now + every
				end
			else
				keep = false
			end
		end
		if keep then
			kept = kept + 1
			pending[kept] = entry
		end
	end
	for i = #pending, kept + 1, -1 do
		pending[i] = nil
	end
end

---@param pending PendingAction[]
function Events.stop(pending)
	for i = 1, #pending do
		local entry = pending[i]
		local fade_out = entry.action.fade_out
		if type(fade_out) == "number" and fade_out > 0 and entry.playing and entry.playing[1] then
			SimpleAudio.stop_playing(entry.playing, entry.action.fade_out)
		end
	end
end

---@param event BlockEvent
---@param hold_only boolean|nil
---@param on_sound (fun(now: number, heard: HeardSound))|nil
---@param on_stop (fun(now: number))|nil
---@return EventHandle[]|nil handles  nil when nothing entered
function Events.enter(event, hold_only, on_sound, on_stop, values)
	local actions = actions_of(event)
	local handles = nil
	for i = 1, #actions do
		local action = actions[i]
		local action_kind = type(action) == "table" and KINDS[action.kind] or nil
		if action_kind and action_kind.fire and (hold_only or not Events.held_in_window(action)) then
			action_kind = nil
		end
		local handle = action_kind and action_kind.enter and action_kind.enter(action, values) or nil
		if handle then
			handle.action = action
			handle.exit = action_kind.exit
			handles = handles or {}
			handles[#handles + 1] = handle
		end
	end
	if on_sound and Events.sound_trigger(event) then
		local when = event.when
		local pattern = SimpleAudio.match_pattern(when.pattern, when.match)
		local listener = SimpleAudio.listen(pattern, when.mute == true, on_sound)
		if listener then
			listener.exit = SimpleAudio.unsilence
			handles = handles or {}
			handles[#handles + 1] = listener
			if on_stop and Events.sound_window(event) then

				local stop_pattern = SimpleAudio.match_pattern(Events.stop_name(event), "exact")
				local stop_listener = SimpleAudio.listen(stop_pattern, false, on_stop)
				if stop_listener then
					stop_listener.exit = SimpleAudio.unsilence
					handles[#handles + 1] = stop_listener
				end
			end
		end
	end
	return handles
end

---@param handles EventHandle[]|nil
function Events.vouch(handles)
	if handles then
		SimpleAudio.vouch(handles)
	end
end

---@param handles EventHandle[]|nil  what enter returned
function Events.exit(handles)
	for i = 1, #(handles or NO_ACTIONS) do
		local handle = handles[i]
		if handle.exit then
			handle.exit(handle.action, handle)
		end
	end
end

mod.hud_studio_events = Events
return Events
