
local mod = get_mod("hud_studio")

if mod.hud_studio_close_button_component then
	return mod.hud_studio_close_button_component
end

local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")

local COLOR = {
	BG = { 180, 223, 48, 48 },
	BG_HOVER = { 255, 175, 30, 30 },
	BG_ACTIVE = { 255, 150, 27, 27 },
}

---@type ButtonStyles
local STYLES = {
	backing = {
		neutral = { color = COLOR.BG },
		hover = { color = COLOR.BG_HOVER },
		active = { color = COLOR.BG_ACTIVE },
	},
}

local CLOSE_TOOLTIP = { id = "close_button_tooltip" }

local CloseButton = {}

function CloseButton.draw(d, rect, z, opts)
	opts = opts or {}

	Button.draw(d, "close_button_" .. (opts.id or "?"), rect.x, rect.y, z, rect.w, rect.h, "X", {
		styles = opts.styles or STYLES,
		tooltip = opts.tooltip or CLOSE_TOOLTIP,
		on_click = opts.on_click,
	})
end

mod.hud_studio_close_button_component = CloseButton

return CloseButton
