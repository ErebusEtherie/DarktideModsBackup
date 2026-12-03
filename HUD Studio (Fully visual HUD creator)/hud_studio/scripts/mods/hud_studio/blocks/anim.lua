---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_anim then
	return mod.hud_studio_anim
end

local Context = mod:core(mod.hud_studio_context, "engine/context")

---@class Anim : EditorDoc
---@field approach fun(current: number, target: number, speed: number?): number  ease `current` toward `target` and return the new value
---@field approach_array fun(current: number[], target: number[], speed: number?): number[]  ease every component of `current` toward `target`, in place
---@field approach_xy fun(current_xy: number[], target_xy: number[], speed: number?): number[]  ease `current_xy` toward `target_xy`; expects { x, y }
---@field approach_rgba fun(current_rgba: number[], target_rgba: number[], speed: number?): number[]  ease a colour toward another; expects { a, r, g, b }
---@field since fun(state: table, key: string, value: any): number               seconds since `value` last changed under `key`; 0 on the update it changes
---@field changed fun(state: table, key: string, value: any): boolean            true only on the update `value` differs from the previous update's
---@field increased fun(state: table, key: string, value: any): boolean          true only on the update `value` is higher than the previous update's (numbers)
---@field decreased fun(state: table, key: string, value: any): boolean          true only on the update `value` is lower than the previous update's (numbers)
---@field ease fun(k: number, name: string?): number                             shape a 0..1 progress: linear | in_quad | out_quad | in_out | out_back
---@field remap fun(v: number, in_lo: number, in_hi: number, out_lo: number, out_hi: number, clamp: boolean?): number  rescale v from one range to another
---@field osc fun(period: number, lo: number?, hi: number?, phase: number?): number  sine oscillation over `period` seconds, in lo..hi (default 0..1)
---@field mix fun(a: table, b: table, k: number, out: table?): table             blend two { a, r, g, b } / { x, y } arrays; pass `out` to reuse a table
---@field every fun(state: table, key: string, period: number): boolean       true on one update per `period` seconds; a repeating tick, no maths on t
---@field shake fun(amp : number, out: table?): number[] | number, number       smooth sine shake for amplitude 'amp', reuses 'out' if passed
---@field play fun(state: table, key: string, trigger: any, sequence_length: (number|(string|number)[])?): number  seconds since `trigger` last turned on; -1 if it never has. Pass a length (seconds or a step list) to ignore re-triggers until it has run
---@field stop fun(state: table, key: string)                                  stop a `play` clock: it reads -1 until its trigger turns on again
---@field steps fun(seconds_elapsed: number, step_list: (string|number)[], loop: boolean?): string?, number  which step of { name, seconds, ... } is running, and how far through it (0..1)
---@field window fun(seconds_elapsed: number, slice_start_seconds: number, slice_duration_seconds: number, ease_name: string?): number  progress (0..1) through one slice of time, eased
local Anim = {}

local exp = math.exp
local sin = math.sin
local pi = math.pi
local math_sin = math.sin
local type = type
local tostring = tostring
local tonumber = tonumber

local function live()
	return Context.current()
end

---@param current number
---@param target number
---@param speed number?  default 8
---@return number
function Anim.approach(current, target, speed)

	if target == nil then
		return current
	end
	if current == nil then
		return target
	end

	speed = speed or 8
	if speed <= 0 then
		return target
	end
	local dt = live().dt or 0
	if dt <= 0 then
		return current
	end
	return target + (current - target) * exp(-speed * dt)
end

---@param current number[]  your own table -- written in place
---@param target number[]
---@param speed number?  default 8
---@return number[] current
function Anim.approach_array(current, target, speed)
	if type(current) ~= "table" or type(target) ~= "table" then
		return current
	end

	speed = speed or 8

	local dt = live().dt or 0

	local factor = 0
	if speed > 0 then
		if dt <= 0 then
			factor = 1
		else
			factor = exp(-speed * dt)
		end
	end

	for i = 1, #target do
		local to = target[i] or 0
		local from = current[i]
		current[i] = from and (to + (from - to) * factor) or to
	end

	return current
end

---@param current_xy number[]
---@param target_xy number[]
---@param speed number?  default 8
---@return number[]
Anim.approach_xy = Anim.approach_array

---@param current_rgba number[]
---@param target_rgba number[]
---@param speed number?  default 8
---@return number[]
Anim.approach_rgba = Anim.approach_array

local slots = {}
local function slot(key)
	local name = key ~= nil and slots[key]
	if not name then
		name = "__anim_" .. tostring(key)
		if key ~= nil then
			slots[key] = name
		end
	end
	return name
end

local every_slots = {}
local play_slots = {}
local function suffixed_slot(cache, key, suffix)
	local name = key ~= nil and cache[key]
	if not name then
		name = slot(key) .. suffix
		if key ~= nil then
			cache[key] = name
		end
	end
	return name
end

---@param state table   your binding's scratch (the `state` in scope)
---@param key string    a name unique within this body
---@param value any
---@return number seconds
function Anim.since(state, key, value)
	if type(state) ~= "table" then
		return 0
	end
	local k = slot(key)
	local rec = state[k]
	local t = live().t or 0
	if rec == nil then

		state[k] = { value = value, t = t }
		return 0
	end
	if rec.value ~= value then
		rec.value = value
		rec.t = t
		return 0
	end
	return t - rec.t
end

---@param state table
---@param key string
---@param value any
---@return boolean
function Anim.changed(state, key, value)
	if type(state) ~= "table" then
		return false
	end
	local k = slot(key)
	local rec = state[k]
	if rec == nil then
		state[k] = { value = value, t = live().t or 0 }
		return false
	end
	if rec.value ~= value then
		rec.value = value
		rec.t = live().t or 0
		return true
	end
	return false
end

---@return integer
local function direction(state, key, value)
	if type(state) ~= "table" then
		return 0
	end
	local k = slot(key)
	local rec = state[k]
	if rec == nil then
		state[k] = { value = value, t = live().t or 0 }
		return 0
	end
	local previous = rec.value
	if previous == value then
		return 0
	end
	rec.value = value
	rec.t = live().t or 0
	local from, to = tonumber(previous), tonumber(value)
	if not from or not to or from == to then
		return 0
	end
	return to > from and 1 or -1
end

---@param state table
---@param key string
---@param value any
---@return boolean
function Anim.increased(state, key, value)
	return direction(state, key, value) == 1
end

---@param state table
---@param key string
---@param value any
---@return boolean
function Anim.decreased(state, key, value)
	return direction(state, key, value) == -1
end

---@param state table
---@param key string
---@param period number  seconds between ticks
---@return boolean
function Anim.every(state, key, period)
	if type(state) ~= "table" or type(period) ~= "number" or period <= 0 then
		return false
	end
	local k = suffixed_slot(every_slots, key, "_every")
	local t = live().t or 0
	local due = state[k]
	if due == nil or t < due - period then

		state[k] = t + period
		return false
	end
	if t < due then
		return false
	end

	local next_due = due + period
	if t >= next_due then
		next_due = t + period
	end
	state[k] = next_due
	return true
end

---@class AnimPlayRecord
---@field trigger_was_on boolean
---@field started_at number?  `t` of the last start; nil until the first one

---@param step_list (string|number)[]
---@return number
local function step_list_seconds(step_list)
	local total_seconds = 0
	for duration_index = 2, #step_list, 2 do
		total_seconds = total_seconds + step_list[duration_index]
	end
	return total_seconds
end

---@param state table   your binding's scratch (the `state` in scope)
---@param key string    a name unique within this body
---@param trigger any   starts the clock each time it turns truthy
---@param sequence_length (number|(string|number)[])?  ignore re-triggers until this has run
---@return number seconds_elapsed  -1 when not started
function Anim.play(state, key, trigger, sequence_length)
	if type(state) ~= "table" then
		return -1
	end
	local slot_name = suffixed_slot(play_slots, key, "_play")
	---@type AnimPlayRecord
	local record = state[slot_name]
	if record == nil then
		record = { trigger_was_on = false }
		state[slot_name] = record
	end

	local now = live().t or 0
	local trigger_is_on = trigger and true or false
	if trigger_is_on and not record.trigger_was_on then
		local started_at = record.started_at
		local running_seconds = started_at and now - started_at
		local still_running = false
		if running_seconds and running_seconds >= 0 and sequence_length then
			local length_seconds = type(sequence_length) == "table" and step_list_seconds(sequence_length)
				or sequence_length
			still_running = running_seconds < length_seconds
		end
		if not still_running then
			record.started_at = now
		end
	end
	record.trigger_was_on = trigger_is_on

	local started_at = record.started_at
	if started_at == nil then
		return -1
	end
	if now < started_at then
		record.started_at = nil
		return -1
	end
	return now - started_at
end

---@param state table
---@param key string
function Anim.stop(state, key)
	if type(state) ~= "table" then
		return
	end
	---@type AnimPlayRecord?
	local record = state[suffixed_slot(play_slots, key, "_play")]
	if record then
		record.started_at = nil
	end
end

---@param seconds_elapsed number
---@param step_list (string|number)[]  { name, seconds, name, seconds, ... }
---@param loop boolean?
---@return string? current_step_name
---@return number step_progress  0..1 through the current step
function Anim.steps(seconds_elapsed, step_list, loop)
	if type(seconds_elapsed) ~= "number" or seconds_elapsed < 0 or type(step_list) ~= "table" then
		return nil, 0
	end
	local entry_count = #step_list

	if loop then
		local total_seconds = step_list_seconds(step_list)
		if total_seconds > 0 then
			seconds_elapsed = seconds_elapsed % total_seconds
		end
	end

	local step_start = 0
	local last_step_name = nil
	for name_index = 1, entry_count - 1, 2 do
		local step_name = step_list[name_index]
		local step_end = step_start + step_list[name_index + 1]
		if seconds_elapsed < step_end then

			return step_name, (seconds_elapsed - step_start) / (step_end - step_start)
		end
		step_start = step_end
		last_step_name = step_name
	end
	if last_step_name == nil then
		return nil, 0
	end
	return last_step_name, 1
end

---@param seconds_elapsed number
---@param slice_start_seconds number
---@param slice_duration_seconds number
---@param ease_name string?  see `ease`; default linear
---@return number slice_progress
function Anim.window(seconds_elapsed, slice_start_seconds, slice_duration_seconds, ease_name)
	if type(seconds_elapsed) ~= "number" or seconds_elapsed < 0 then
		return 0
	end
	local seconds_into_slice = seconds_elapsed - (slice_start_seconds or 0)
	if type(slice_duration_seconds) ~= "number" or slice_duration_seconds <= 0 then
		return seconds_into_slice >= 0 and 1 or 0
	end
	return Anim.ease(seconds_into_slice / slice_duration_seconds, ease_name)
end

local EASES = {
	linear = function(k)
		return k
	end,
	in_quad = function(k)
		return k * k
	end,
	out_quad = function(k)
		return 1 - (1 - k) * (1 - k)
	end,
	in_out = function(k)
		if k < 0.5 then
			return 2 * k * k
		end
		return 1 - 2 * (1 - k) * (1 - k)
	end,

	out_back = function(k)
		local c = 1.70158
		local f = k - 1
		return 1 + (c + 1) * f * f * f + c * f * f
	end,
}

---@param k number
---@param name string?  linear (default) | in_quad | out_quad | in_out | out_back
---@return number
function Anim.ease(k, name)
	if type(k) ~= "number" then
		return 0
	end
	if k < 0 then
		k = 0
	elseif k > 1 then
		k = 1
	end
	local fn = EASES[name or "linear"]
	return fn and fn(k) or k
end

---@param v number
---@param in_lo number
---@param in_hi number
---@param out_lo number
---@param out_hi number
---@param clamp boolean?  true == hold the output inside out_lo..out_hi
---@return number
function Anim.remap(v, in_lo, in_hi, out_lo, out_hi, clamp)
	if type(v) ~= "number" then
		return out_lo
	end
	local span = in_hi - in_lo
	if span == 0 then
		return out_lo
	end
	local k = (v - in_lo) / span
	if clamp then
		if k < 0 then
			k = 0
		elseif k > 1 then
			k = 1
		end
	end
	return out_lo + (out_hi - out_lo) * k
end

---@param period number  seconds for one full cycle
---@param lo number?     default 0
---@param hi number?     default 1
---@param phase number?  0..1, default 0
---@return number
function Anim.osc(period, lo, hi, phase)
	lo = lo or 0
	hi = hi or 1
	if type(period) ~= "number" or period <= 0 then
		return lo
	end
	local t = live().t or 0
	local k = 0.5 + 0.5 * sin(((t / period) + (phase or 0)) * 2 * pi)
	return lo + (hi - lo) * k
end

---@param a table
---@param b table
---@param k number
---@param out table?
---@return table
function Anim.mix(a, b, k, out)
	if type(a) ~= "table" then
		return b
	end
	if type(b) ~= "table" then
		return a
	end
	if type(k) ~= "number" then
		k = 0
	elseif k < 0 then
		k = 0
	elseif k > 1 then
		k = 1
	end
	out = out or {}

	local n = #a
	if #b > n then
		n = #b
	end
	for i = 1, n do
		local av = a[i] or b[i] or 0
		local bv = b[i] or a[i] or 0
		out[i] = av + (bv - av) * k
	end
	return out
end

---@param amp number
---@param out table?
---@return number, number | table
function Anim.shake(amp, out)
	if type(amp) ~= "number" or amp <= 0 then
		if out then
			return out
		end

		return 0, 0
	end

	local t = live().t or 0

	if out then
		out[1] = (math_sin(t * 53.0) + math_sin(t * 97.0)) * 0.5 * amp
		out[2] = (math_sin(t * 61.0) + math_sin(t * 89.0)) * 0.5 * amp

		return out
	end

	return (math_sin(t * 53.0) + math_sin(t * 97.0)) * 0.5 * amp, (math_sin(t * 61.0) + math_sin(t * 89.0)) * 0.5 * amp
end

mod.hud_studio_anim = Anim

return Anim
