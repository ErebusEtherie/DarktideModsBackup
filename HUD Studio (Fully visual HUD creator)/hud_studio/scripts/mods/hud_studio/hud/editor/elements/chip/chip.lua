
local mod = get_mod("hud_studio")

if mod.hud_studio_chip_component then
	return mod.hud_studio_chip_component
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local Chip = {}

local TEXT_SIZE = 10
local PADDING_X = 5

Chip.TEXT_SIZE = TEXT_SIZE
Chip.H = 16

Chip.GAP = 6

Chip.COLOR = {
	TEXT = { 255, 240, 240, 240 },
	DISABLED = { 255, 84, 84, 84 },
	ERROR = { 255, 150, 48, 48 },
	ON = { 255, 52, 120, 60 },
	OFF_BRIGHT = { 255, 208, 140, 70 },
	OFF = { 255, 168, 100, 30 },
	INFO = { 255, 48, 96, 150 },
	UNSAVED = { 255, 214, 40, 130 },
}

function Chip.width(d, text)
	return TextMetrics.measure(d.ui_renderer, text, false, TEXT_SIZE) + PADDING_X * 2
end

function Chip.draw(d, text, x, y, z, color, width)
	width = width or Chip.width(d, text)
	d:rect_rounded(x, y, z, width, Chip.H, color)
	d:text_center(text, TEXT_SIZE, x, y, z + 1, width, Chip.H, Chip.COLOR.TEXT)
	return width
end

mod.hud_studio_chip_component = Chip

return Chip
