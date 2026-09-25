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
---@field since fun(state: table, key: string, value: any): number               seconds since `value` last changed under `key`; 0 on the frame it changes
---@field changed fun(state: table, key: string, value: any): boolean            true only on the frame `value` differs from last frame's
---@field ease fun(k: number, name: string?): number                             shape a 0..1 progress: linear | in_quad | out_quad | in_out | out_back
---@field remap fun(v: number, in_lo: number, in_hi: number, out_lo: number, out_hi: number, clamp: boolean?): number  rescale v from one range to another
---@field osc fun(period: number, lo: number?, hi: number?, phase: number?): number  sine oscillation over `period` seconds, in lo..hi (default 0..1)
---@field mix fun(a: table, b: table, k: number, out: table?): table             blend two { r, g, b, a } / { x, y } arrays; pass `out` to reuse a table
---@field every fun(state: table, key: string, period: number): boolean       true on one frame per `period` seconds -- a repeating tick, no maths on t
---@field shake fun(amp : number, out: table?): number[] | number, number       smooth sine shake for amplitude 'amp', reuses 'out' if passed
local Anim = {}

local exp = math.exp
local sin = math.sin
local pi = math.pi
local math_sin = math.sin

local function frame()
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
	local dt = frame().dt or 0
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

	local dt = frame().dt or 0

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
local function every_slot(key)
	local name = key ~= nil and every_slots[key]
	if not name then
		name = slot(key) .. "_every"
		if key ~= nil then
			every_slots[key] = name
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
	local t = frame().t or 0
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
		state[k] = { value = value, t = frame().t or 0 }
		return false
	end
	if rec.value ~= value then
		rec.value = value
		rec.t = frame().t or 0
		return true
	end
	return false
end

---@param state table
---@param key string
---@param period number  seconds between ticks
---@return boolean
function Anim.every(state, key, period)
	if type(state) ~= "table" or type(period) ~= "number" or period <= 0 then
		return false
	end
	local k = every_slot(key)
	local t = frame().t or 0
	local due = state[k]
	if due == nil or t < due - period then

		state[k] = t + period
		return false
	end
	if t < due then
		return false
	end
	state[k] = t + period
	return true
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
	local t = frame().t or 0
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
	if amp <= 0 then
		if out then
			return out
		end

		return 0, 0
	end

	local t = frame().t or 0

	if out then
		out[1] = (math_sin(t * 53.0) + math_sin(t * 97.0)) * 0.5 * amp
		out[2] = (math_sin(t * 53.0) + math_sin(t * 97.0)) * 0.5 * amp

		return out
	end

	return (math_sin(t * 53.0) + math_sin(t * 97.0)) * 0.5 * amp, (math_sin(t * 61.0) + math_sin(t * 89.0)) * 0.5 * amp
end

mod.hud_studio_anim = Anim

return Anim
