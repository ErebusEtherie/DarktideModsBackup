---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_scale then
	return mod.hud_studio_scale
end

---@class HudScale
local HudScale = {}

local pcall = pcall

local DEFAULT = 100

local MIN_PCT = 0.05

---@return number
function HudScale.pct()
	local ok, data = pcall(function()
		return Managers.save:account_data()
	end)
	local settings = ok and data and data.interface_settings
	local hud_scale = (settings and settings.hud_scale) or DEFAULT
	local p = hud_scale / 100
	if p < MIN_PCT then
		p = MIN_PCT
	end
	return p
end

local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")

---@return number screen_w, number screen_h
function HudScale.screen()
	local inv = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.inverse_scale) or 1
	local w = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.width) or 1920
	local h = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.height) or 1080
	return w * inv, h * inv
end

---@return number w, number h
function HudScale.resolution()
	local w = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.width) or 1920
	local h = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.height) or 1080
	return w, h
end

---@param name string?
---@param screen_w number?
---@param screen_h number?
---@return number x, number y   the anchor's point on the design-space screen
function HudScale.anchor_point(name, screen_w, screen_h)
	local w, h = screen_w, screen_h
	if not (w and h) then
		w, h = HudScale.screen()
	end
	local x, y = w * 0.5, h * 0.5
	if name == "left" or name == "top_left" or name == "bottom_left" then
		x = 0
	elseif name == "right" or name == "top_right" or name == "bottom_right" then
		x = w
	end
	if name == "top" or name == "top_left" or name == "top_right" then
		y = 0
	elseif name == "bottom" or name == "bottom_left" or name == "bottom_right" then
		y = h
	end
	return x, y
end

---@param node table?
---@param w number  the drawn width, screen px
---@param h number  the drawn height, screen px
---@param scale number  design px -> screen px
---@return number dx, number dy
function HudScale.size_anchor_shift(node, w, h, scale)
	local bind = node and node.callbacks and node.callbacks.value and node.callbacks.value.size
	local anchor = bind and bind.kind == "code" and bind.anchor
	if not anchor or anchor == "origin" or anchor == "top_left" then
		return 0, 0
	end
	local authored = node.style and node.style.size
	if not authored then
		return 0, 0
	end
	local fraction_x, fraction_y = HudScale.anchor_point(anchor, 1, 1)
	return ((authored[1] or 0) * scale - w) * fraction_x, ((authored[2] or 0) * scale - h) * fraction_y
end

mod.hud_studio_scale = HudScale

return HudScale
