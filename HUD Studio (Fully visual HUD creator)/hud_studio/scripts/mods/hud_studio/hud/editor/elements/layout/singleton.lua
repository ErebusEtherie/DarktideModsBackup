
local mod = get_mod("hud_studio")

if mod.hud_studio_layout_singleton then
	return mod.hud_studio_layout_singleton
end

---@class Rect
---@field x number
---@field y number
---@field w number
---@field h number

local Singleton = {}

---@return Rect
function Singleton.rect(x, y, w, h)
	return { x = x or 0, y = y or 0, w = w or 0, h = h or 0 }
end

---@param r Rect
---@return Rect r
function Singleton.set(r, x, y, w, h)
	r.x, r.y, r.w, r.h = x, y, w, h
	return r
end

---@param arr Rect[]
---@param i integer
---@return Rect
function Singleton.at(arr, i)
	local r = arr[i]
	if not r then
		r = Singleton.rect()
		arr[i] = r
	end
	return r
end

---@param arr Rect[]
---@param n integer
function Singleton.trim(arr, n)
	for i = #arr, n + 1, -1 do
		arr[i] = nil
	end
end

mod.hud_studio_layout_singleton = Singleton

return Singleton
