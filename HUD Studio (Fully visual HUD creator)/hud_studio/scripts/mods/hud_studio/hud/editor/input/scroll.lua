
local mod = get_mod("hud_studio")

if mod.hud_studio_scroll then
	return mod.hud_studio_scroll
end

local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local floor = math.floor
local ceil = math.ceil

---@class ScrollView
---@field scroll number|nil
---@field accum number|nil  wheel travel not yet a whole step

local Scroll = {}

function Scroll.max(count, visible)
	local max_scroll = count - visible
	return max_scroll > 0 and max_scroll or 0
end

function Scroll.clamp(view, max_scroll)
	local scroll = view.scroll or 0
	if scroll > max_scroll then
		scroll = max_scroll
	end
	if scroll < 0 then
		scroll = 0
	end
	view.scroll = scroll
	return scroll
end

function Scroll.claim(d, id, x, y, w, h, z)
	if not d:in_rect(x, y, w, h) then
		return
	end
	z = z or 0
	if d.scroll_id == nil or z >= (d.scroll_z or 0) then
		d.scroll_id = id
		d.scroll_z = z
	end
end

---@return integer
function Scroll.notches(d, view, strength)
	if d.wheel == 0 or d.scroll_id_prev ~= view then
		return 0
	end
	local accum = (view.accum or 0) + d.wheel * strength
	local steps = accum >= 0 and floor(accum) or ceil(accum)
	view.accum = accum - steps
	return steps
end

function Scroll.wheel(d, view, max_scroll, strength)
	local steps = Scroll.notches(d, view, strength)
	if steps == 0 then
		return false
	end
	local before = view.scroll or 0
	view.scroll = before - steps
	return Scroll.clamp(view, max_scroll) ~= before
end

function Scroll.reveal(view, first, last, window, max_scroll)
	local scroll = view.scroll or 0
	if first < scroll then
		scroll = first
	elseif last > scroll + window then
		scroll = last - window
	end
	view.scroll = scroll
	view.accum = 0
	Scroll.clamp(view, max_scroll)
end

function Scroll.centre(view, first, last, window, max_scroll)
	local scroll = view.scroll or 0
	local margin = floor(window / 3)
	if first < scroll + margin or last > scroll + window - margin then
		scroll = floor((first + last - window) / 2 + 0.5)
	end
	view.scroll = scroll
	view.accum = 0
	Scroll.clamp(view, max_scroll)
end

function Scroll.thumb(track_y, track_h, visible, count, scroll, max_scroll, min_h)
	local thumb_h = track_h * visible / count
	if min_h and thumb_h < min_h then
		thumb_h = min_h
	end
	return track_y + (track_h - thumb_h) * (scroll / max_scroll), thumb_h
end

---@param d Draw
---@param thumb_color? argb_table  default COLOR.SCROLL_THUMB
function Scroll.draw_bar(d, x, y, w, h, z, thumb_z, visible, count, scroll, max_scroll, min_h, thumb_color, track_color)
	d:rect(x, y, z, w, h, track_color or Constants.COLOR.CTRL_BG)
	local thumb_y, thumb_h = Scroll.thumb(y, h, visible, count, scroll, max_scroll, min_h)
	d:rect(x, thumb_y, thumb_z, w, thumb_h, thumb_color or Constants.COLOR.SCROLL_THUMB)
end

mod.hud_studio_scroll = Scroll

return Scroll
