---@class mod : DL_Mod
local mod = get_mod("hud_studio")
local math_min = math.min
local math_floor = math.floor
local tonumber = tonumber
local type = type

if mod.hud_studio_thresholds then
	return mod.hud_studio_thresholds
end

local Thresholds = {}

Thresholds.DEFAULT_COLOR = { 255, 120, 220, 255 }

Thresholds.DEFAULT_NUMBER = 1

Thresholds.PAYLOADS = {
	color = { key = "color", default = Thresholds.DEFAULT_COLOR, bar_style = "color" },
	number = { key = "number", default = Thresholds.DEFAULT_NUMBER, bar_style = "material" },
}

Thresholds.DEFAULT_PAYLOAD = "color"

---@param spec table|nil
---@return table descriptor { key, default, bar_style }
function Thresholds.payload(spec)
	local id = spec ~= nil and spec.payload or nil
	return Thresholds.PAYLOADS[id] or Thresholds.PAYLOADS[Thresholds.DEFAULT_PAYLOAD]
end

Thresholds.BOOL_ROWS = {
	{ text = "True" },
	{ text = "False" },
	{ text = "Unset" },
}

function Thresholds.pct(current, max)
	local c = tonumber(current) or 0
	local m = tonumber(max) or 0
	if m <= 0 then
		return 0
	end
	return c / m * 100
end

function Thresholds.value(current)
	return tonumber(current) or 0
end

---@param v any
---@return integer index
function Thresholds.bool_index(v)
	if v == nil then
		return 3
	end
	return v and 1 or 2
end

---@param list table[]|nil
---@param v any
---@return table|nil entry
function Thresholds.bool_at(list, v)
	if not list then
		return nil
	end
	local e = list[Thresholds.bool_index(v)]
	return (type(e) == "table") and e or nil
end

function Thresholds.at(list, pct)
	if not list or #list == 0 then
		return nil
	end
	local best, lowest = nil, nil
	for i = 1, #list do
		local e = list[i]
		if type(e) == "table" and type(e.pct) == "number" then
			if e.pct <= pct and (not best or e.pct > best.pct) then
				best = e
			end
			if not lowest or e.pct < lowest.pct then
				lowest = e
			end
		end
	end
	return best or lowest
end

function Thresholds.held(entry, payload)
	local held = entry and entry[payload.key]
	if held == nil then
		return payload.default
	end
	return held
end

function Thresholds.pair_at(list, value)
	local entry = Thresholds.at(list, value)
	if not entry then
		return nil, nil, 0
	end
	local next_entry = nil
	for i = 1, #list do
		local e = list[i]
		if type(e) == "table" and type(e.pct) == "number" and e.pct > entry.pct then
			if not next_entry or e.pct < next_entry.pct then
				next_entry = e
			end
		end
	end
	if not next_entry then
		return entry, nil, 0
	end
	local k = (value - entry.pct) / (next_entry.pct - entry.pct)

	if k < 0 then
		k = 0
	elseif k > 1 then
		k = 1
	end
	return entry, next_entry, k
end

function Thresholds.behaviour(spec)
	local behaviour = spec.behaviour
	if behaviour == nil or Thresholds.payload(spec).key ~= "color" then
		return nil
	end
	if behaviour == "gradient" and spec.scale == "boolean" then
		return nil
	end
	return behaviour
end

function Thresholds.blend(from, to, k, out)
	if type(from) ~= "table" or type(to) ~= "table" then
		return from
	end
	return mod.dl.colors.lerp_color(from, to, k, out)
end

function Thresholds.bar_pair(count, position, reach)
	reach = reach or 0.5
	local along = position * count

	local segment = math_min(math_floor(along), count - 1)
	local within = along - segment
	if within >= 1 - reach and segment < count - 1 then
		return segment + 1, (within - (1 - reach)) / (reach * 2)
	end
	if within < reach and segment > 0 then
		return segment, 0.5 + within / (reach * 2)
	end
	return segment + 1, 0
end

Thresholds.SMOOTH_SECONDS = 0.25

Thresholds.SMOOTH_GAP = 1

function Thresholds.smooth(state, entry, color, t)
	local last_t = state.t
	state.t = t
	local previous = state.color
	state.color = color

	if type(color) ~= "table" or type(previous) ~= "table" or t - last_t > Thresholds.SMOOTH_GAP then
		state.entry, state.started = entry, nil
		return color
	end

	if entry ~= state.entry then

		local shown = state.started and state.out or previous
		local from = state.from or {}
		for i = 1, 4 do
			from[i] = shown[i]
		end
		state.from, state.entry, state.started = from, entry, t
	end

	local started = state.started
	if not started then
		return color
	end
	local blend = (t - started) / Thresholds.SMOOTH_SECONDS
	if blend >= 1 then
		state.started = nil
		return color
	end
	state.out = mod.dl.colors.lerp_color(state.from, color, blend, state.out)
	return state.out
end

function Thresholds.bands(list, default, scale)
	local color = default or Thresholds.DEFAULT_COLOR

	local entries, indices = {}, {}
	if scale == "boolean" then
		local count = #Thresholds.BOOL_ROWS
		for i = 1, count do
			local e = list and list[i]
			local slot = count + 1 - i
			entries[slot] = (type(e) == "table") and e or false
			indices[slot] = i
		end
	else

		local order = {}
		for i = 1, list and #list or 0 do
			local e = list[i]
			if type(e) == "table" and type(e.pct) == "number" then
				order[#order + 1] = i
			end
		end

		table.sort(order, function(a, b)
			local a_pct, b_pct = list[a].pct, list[b].pct
			if a_pct == b_pct then
				return a < b
			end
			return a_pct < b_pct
		end)
		for i = 1, #order do
			entries[i] = list[order[i]]
			indices[i] = order[i]
		end
	end

	local n = #entries
	if n == 0 then
		return { { color = color } }
	end
	local bands = {}
	for i = 1, n do
		local e = entries[i] or nil
		bands[i] = {
			color = (e and e.color) or color,
			entry = e,
			index = indices[i],
		}
	end
	return bands
end

mod.hud_studio_thresholds = Thresholds

return Thresholds
