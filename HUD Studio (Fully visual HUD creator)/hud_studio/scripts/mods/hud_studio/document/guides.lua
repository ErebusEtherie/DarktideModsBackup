---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_guides then
	return mod.hud_studio_guides
end

local History = mod:core(mod.hud_studio_history, "document/history")

local KEY = "editor_guides"

local EDGE = 0.0001

---@class Guide
---@field id integer   stable across sorts
---@field at number    fraction of the design screen along its axis, (0, 1)

---@class GuidesSetting
---@field h Guide[]    horizontal lines (a y fraction), sorted by `at`
---@field v Guide[]    vertical lines (an x fraction), sorted by `at`
---@field next_id integer

---@class Guides
local Guides = {}

---@type GuidesSetting|nil
local cached = nil
local revision = 0

---@param at number
---@return number
function Guides.clamp(at)
	return math.min(1 - EDGE, math.max(EDGE, at))
end

local function by_position(a, b)
	if a.at ~= b.at then
		return a.at < b.at
	end
	return a.id < b.id
end

---@param list any
---@return Guide[]
local function clean_list(list)
	local out = {}
	if type(list) ~= "table" then
		return out
	end
	for i = 1, #list do
		local guide = list[i]
		if type(guide) == "table" and type(guide.id) == "number" and type(guide.at) == "number" then
			out[#out + 1] = { id = guide.id, at = Guides.clamp(guide.at) }
		end
	end
	table.sort(out, by_position)
	return out
end

---@param list Guide[]
function Guides.sort(list)
	table.sort(list, by_position)
end

---@param value any
---@return GuidesSetting
local function clean(value)
	value = type(value) == "table" and value or {}
	local result = { h = clean_list(value.h), v = clean_list(value.v), next_id = 1 }

	local next_id = type(value.next_id) == "number" and value.next_id or 1
	for _, axis in ipairs({ "h", "v" }) do
		local list = result[axis]
		for i = 1, #list do
			next_id = math.max(next_id, list[i].id + 1)
		end
	end
	result.next_id = next_id
	return result
end

---@return GuidesSetting
function Guides.get()
	if not cached then
		cached = clean(mod:get(KEY))
	end
	return cached
end

---@return integer
function Guides.revision()
	return revision
end

---@param value GuidesSetting|nil
---@return GuidesSetting
function Guides.copy(value)
	return clean(value or Guides.get())
end

---@param value GuidesSetting|nil
function Guides.preview(value)
	cached = value
end

---@param value GuidesSetting
function Guides.set(value)
	local stored = clean(value)
	mod:set(KEY, stored, false)
	cached = nil
	revision = revision + 1
end

---@param before GuidesSetting
---@param after GuidesSetting
function Guides.commit(before, after)
	History.record(
		History.call("field", Guides.HANDLE, before, false, nil),
		History.call("field", Guides.HANDLE, after, false, nil)
	)
	Guides.set(after)
end

---@param value GuidesSetting
---@param axis "h"|"v"
---@param at number
---@return integer id
function Guides.add(value, axis, at)
	local id = value.next_id
	value.next_id = id + 1
	local list = value[axis]
	list[#list + 1] = { id = id, at = Guides.clamp(at) }
	return id
end

---@param value GuidesSetting
---@param axis "h"|"v"
---@param id integer
---@return Guide|nil, integer|nil
function Guides.find(value, axis, id)
	local list = value[axis]
	for i = 1, #list do
		if list[i].id == id then
			return list[i], i
		end
	end
	return nil, nil
end

---@param value GuidesSetting
---@param axis "h"|"v"
---@return number
function Guides.free_spot(value, axis)
	local list = value[axis]
	local best_at, best_gap = 0.5, -1
	local previous = 0
	for i = 1, #list + 1 do
		local edge = list[i] and list[i].at or 1
		if edge - previous > best_gap then
			best_gap = edge - previous
			best_at = (previous + edge) * 0.5
		end
		previous = edge
	end
	return best_at
end

---@param value GuidesSetting
---@param axis "h"|"v"
---@param cells integer
function Guides.even(value, axis, cells)
	value[axis] = {}
	for i = 1, math.floor(cells) - 1 do
		Guides.add(value, axis, i / cells)
	end
end

---@param at number
---@param size number
---@return number
function Guides.line_px(at, size)
	return math.floor(at * size + 0.5)
end

---@param list Guide[]
---@param size number
---@param low number   the span's start
---@param high number  its end
---@param reach number
---@return number|nil delta, integer|nil id
function Guides.snap_axis(list, size, low, high, reach)
	local best, best_id = nil, nil
	local middle = (low + high) * 0.5
	for i = 1, #list do
		local line = Guides.line_px(list[i].at, size)
		for edge_index = 1, 3 do
			local edge = edge_index == 1 and low or (edge_index == 2 and middle or high)
			local delta = line - edge
			if math.abs(delta) <= reach and (not best or math.abs(delta) < math.abs(best)) then
				best, best_id = delta, list[i].id
			end
		end
	end
	return best, best_id
end

---@param rows any
---@param cols any
function Guides.adopt_grid(rows, cols)
	if mod:get(KEY) ~= nil then
		return
	end
	rows = type(rows) == "number" and math.floor(rows) or 0
	cols = type(cols) == "number" and math.floor(cols) or 0
	local value = clean(nil)
	if rows <= 0 and cols <= 0 then
		for _, axis in ipairs({ "h", "v" }) do
			Guides.add(value, axis, 0.1)
			Guides.add(value, axis, 0.2)
		end
	else
		Guides.even(value, "h", rows + 1)
		Guides.even(value, "v", cols + 1)
	end
	Guides.set(value)
end

Guides.HANDLE = {
	owner = false,
	no_save = true,
	get = Guides.get,
	set = Guides.set,
}

mod.hud_studio_guides = Guides

return Guides
