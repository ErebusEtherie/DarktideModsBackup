
local mod = get_mod("hud_studio")

if mod.hud_studio_link_component then
	return mod.hud_studio_link_component
end

local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")

---@class LinkOpts
---@field on_follow fun(target: string)?  an article target was pressed
---@field missing boolean?  the target resolves to nothing: drawn disabled
---@field styles ButtonStyles?  in place of Link.STYLES

local LINK_COLOR = { 255, 56, 189, 248 }

---@class Link
local Link = {}

Link.COLOR = LINK_COLOR

---@type ButtonStyles
Link.STYLES = {
	text = {
		neutral = { color = LINK_COLOR, align = "left", pad = { h = 0, v = 0 } },
		hover = { color = { 255, 170, 215, 255 } },
	},
	backing = {
		neutral = { color = { 0, 0, 0, 0 } },
		hover = { color = { 40, 120, 190, 255 } },
		active = { color = { 70, 120, 190, 255 } },
		disabled = { color = { 0, 0, 0, 0 } },
	},
}

---@param target string
---@return boolean
function Link.is_url(target)
	return target:match("^%a[%w+.%-]*:") ~= nil
end

---@type TooltipSpec
local OPEN_TOOLTIP = { id = "help_link_tooltip" }
---@type TooltipSpec
local COPY_TOOLTIP = { id = "help_link_copy_tooltip" }

local _pressed = false
---@type ButtonOpts
local BUTTON_OPTS = {
	shape = "square",
	on_mousedown = function()
		_pressed = true
	end,
}

---@param d Draw
---@param id any
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param label string  "" to draw only the hover shade, over text drawn elsewhere
---@param target string
---@param opts LinkOpts?
---@return boolean followed  pressed this frame (and not missing)
function Link.draw(d, id, x, y, z, w, h, label, target, opts)
	local is_url = Link.is_url(target)

	BUTTON_OPTS.styles = opts and opts.styles or Link.STYLES
	BUTTON_OPTS.tooltip = is_url and COPY_TOOLTIP or OPEN_TOOLTIP
	BUTTON_OPTS.disabled = opts and opts.missing or false

	_pressed = false
	Button.draw(d, id, x, y, z, w, h, label, BUTTON_OPTS)
	if not _pressed then
		return false
	end

	if is_url then
		mod.dl.clipboard.copy(target, "generic")
	elseif opts and opts.on_follow then
		opts.on_follow(target)
	end
	return true
end

mod.hud_studio_link_component = Link

return Link
