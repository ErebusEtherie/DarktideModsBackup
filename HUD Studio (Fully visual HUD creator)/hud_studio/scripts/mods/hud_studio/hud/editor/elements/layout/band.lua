---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_layout_band then
	return mod.hud_studio_layout_band
end

---@class LayoutBand
---@field l number  next x handed out on the left
---@field r number  right edge of the free span
---@field gap number  default gap between items

---@class Band
local Band = {}

---@param band table
---@return LayoutBand
function Band.reset(band, x, w, pad, gap)
	band.l, band.r, band.gap = x + pad, x + w - pad, gap
	return band
end

---@param band LayoutBand
---@param gap number?  space after this item (defaults to band.gap)
---@return number x
function Band.left(band, w, gap)
	local x = band.l
	band.l = x + w + (gap or band.gap)
	return x
end

---@param band LayoutBand
---@param gap number?  space before this item, toward the next right-packed one (defaults to band.gap)
---@return number x
function Band.right(band, w, gap)
	local x = band.r - w
	band.r = x - (gap or band.gap)
	return x
end

---@param band LayoutBand
---@return number x, number w
function Band.rest(band)
	return band.l, band.r - band.l
end

local floor = math.floor

---@param x number
---@param w number
---@param n integer
---@param gap number
---@param i integer
---@param wide integer?
---@param extra number?
---@return number x, number w
function Band.col(x, w, n, gap, i, wide, extra)
	local base = (w - gap * (n - 1)) / n
	local share = 0
	if wide and n > 1 then
		extra = extra or 0
		share = extra / (n - 1)
	else
		wide, extra = nil, 0
	end

	local slot = base - share
	local left = (i - 1) * (slot + gap)
	if wide and wide < i then
		left = left + extra + share
	end
	local cell = (i == wide) and (slot + extra + share) or slot
	local l = floor(left + 0.5)
	local r = (i == n) and w or floor(left + cell + 0.5)
	return x + l, r - l
end

---@param x number
---@param w number
---@param n integer
---@param gap number
---@param i integer
---@param before number
---@param weight number
---@param total number
---@return number x, number w
function Band.share(x, w, n, gap, i, before, weight, total)
	local unit = (w - gap * (n - 1)) / total
	local left = before * unit + (i - 1) * gap
	local l = floor(left + 0.5)
	local r = (i == n) and w or floor(left + weight * unit + 0.5)
	return x + l, r - l
end

mod.hud_studio_layout_band = Band

return Band
