---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_hotkey_chip_component then
	return mod.hud_studio_ide_hotkey_chip_component
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local FONT, FONT_PLUS = mod.dl.fonts.fonts("proxima_nova_medium", "machine_medium")

local KEY_FONT_SIZE = 11
local PLUS_FONT_SIZE = KEY_FONT_SIZE

local PLATE_PAD = 5

local TEXT_PAD = 3
local PLUS = "+"

local plt = mod.dl.component_color.new(C.COLOR.IDE_BG, C.COLOR.CTRL_TEXT)

local COLOR = {
	key = plt.text:alpha(225),
	plus = plt.text:alpha(140),
	key_chip_bg = plt.backing:darken(0.01),
}

---@class IdeHotkeyChip
local IdeHotkeyChip = {}

IdeHotkeyChip.keys = function(name, ...)
	return { name = name, combination = { ... } }
end

local function text_width(d, text, font_size)
	return TextMetrics.measure(d.ui_renderer, text, false, font_size) + TEXT_PAD
end

local function plate_width(d, data)
	local combination = data.combination
	local key_count = #combination
	local width = PLATE_PAD * 2
	for i = 1, key_count do
		width = width + text_width(d, combination[i], KEY_FONT_SIZE)
	end
	if key_count > 1 then
		width = width + (key_count - 1) * (text_width(d, PLUS, PLUS_FONT_SIZE))
	end
	return width
end

function IdeHotkeyChip.draw_plate(d, x, y, z, h, data)
	local plate_w = plate_width(d, data)
	d:rect_rounded(x, y, z, plate_w, h, COLOR.key_chip_bg)

	local combination = data.combination
	local plus_w = text_width(d, PLUS, PLUS_FONT_SIZE)
	local cursor_x = x + PLATE_PAD
	for i = 1, #combination do
		if i > 1 then
			d:text_center(PLUS, PLUS_FONT_SIZE, cursor_x, y, z + 1, plus_w, h, COLOR.plus, FONT_PLUS)
			cursor_x = cursor_x + plus_w
		end
		local key_w = text_width(d, combination[i], KEY_FONT_SIZE)
		d:text_center(combination[i], KEY_FONT_SIZE, cursor_x, y, z + 1, key_w, h, COLOR.key, FONT)
		cursor_x = cursor_x + key_w
	end
	return plate_w
end

mod.hud_studio_ide_hotkey_chip_component = IdeHotkeyChip

return IdeHotkeyChip
