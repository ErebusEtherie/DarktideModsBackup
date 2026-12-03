---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_toolbar_constants then
	return mod.hud_studio_toolbar_constants
end

local plt = mod.dl.component_color.new({ 255, 46, 46, 46 }, { 255, 220, 220, 220 })

plt.backing.hover = plt.backing:darken(0.04)
plt.backing.active = plt.backing:darken(0.07)

---@class ToolbarConstants
local ToolbarConstants = {
	L = {
		PAD = 6,
		BTN_GROUP_GAP = 8,
		BTN_GAP = 2,
		BTN_TOP_H = 22,
		BTN_H = 24,
		BTN_W = 24 + 2,
		TOOLBAR_H = 20 + 6 * 2 + 1,
		TOP_TOOLBAR_H = 20 + 6 * 2,
		TOOLBAR_Y_OFFSET = -2,
	},
	C = {
		ICON = { 255, 220, 220, 220 },
		ICON_DISABLED = { 255, 100, 100, 100 },

		BTN_BG = plt.backing.neutral,
		BTN_BG_HOVER = plt.backing.hover,
		BTN_BG_ACTIVE = plt.backing.active,
	},
}

local colors = ToolbarConstants.C
---@type ButtonBackingStyles
local icon_backing = {
	neutral = { color = colors.BTN_BG },
	hover = { color = colors.BTN_BG_HOVER },
	active = { color = colors.BTN_BG_ACTIVE },
	disabled = { color = colors.BTN_BG },
}

ToolbarConstants.ICON_BUTTON_W = 26

---@type ButtonStyles
ToolbarConstants.ICON_BUTTON_STYLES = {
	backing = icon_backing,
	text = { neutral = { color = colors.ICON }, disabled = { color = colors.ICON_DISABLED } },
}

---@type ButtonStyles
ToolbarConstants.ICON_BUTTON_STYLES_OFF = {
	backing = icon_backing,
	text = { neutral = { color = colors.ICON_DISABLED } },
}

mod.hud_studio_toolbar_constants = ToolbarConstants

return ToolbarConstants
