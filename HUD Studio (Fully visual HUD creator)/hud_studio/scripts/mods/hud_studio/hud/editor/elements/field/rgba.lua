
local mod = get_mod("hud_studio")

if mod.hud_studio_rgba_component then
	return mod.hud_studio_rgba_component
end

local ColorSwatch = mod:core(mod.hud_studio_color_swatch_component, "hud/editor/elements/field/color_swatch")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

local lerp_color = mod.dl.colors.lerp_color
local GAP = 6

local CHANNEL_MAX_W = 70

local CHANNEL_PREFIXES = { "A", "R", "G", "B" }
local CHANNEL_TOOLTIPS = {
	{ id = "color_channel_alpha_tooltip" },
	{ id = "color_channel_red_tooltip" },
	{ id = "color_channel_green_tooltip" },
	{ id = "color_channel_blue_tooltip" },
}

local ALPHA_SLOT = 1
local PLATE_FULL = {
	{ 255, 255, 255, 255 },
	{ 255, 255, 0, 0 },
	{ 255, 0, 255, 0 },
	{ 255, 0, 0, 255 },
}

local UNSET_BASE = { 255, 0, 0, 0 }
local INPUT_OPTS = { placeholder = false }

local Rgba = {}

function Rgba.parts(x, y, w, h)
	local channels_x = x + h + GAP
	local count = #CHANNEL_PREFIXES
	local channels_w = math.min(x + w - channels_x, count * CHANNEL_MAX_W + (count - 1) * GAP)
	local channels = {}
	for i = 1, count do
		local cell_x, cell_w = Band.col(channels_x, channels_w, count, GAP, i)
		channels[i] = {
			input = { x = cell_x, y = y, w = cell_w, h = h },
		}
	end
	return {
		swatch = { x = x, y = y, w = h, h = h },
		channels = channels,
	}
end

local function channel_ctrl(ctrl, slot)
	return Control.numeric({

		prefix = ctrl.bare_channels and " " or CHANNEL_PREFIXES[slot],

		token = (ctrl.token or tostring(ctrl)) .. "/channel." .. slot,
		min = 0,
		max = 255,
		decimals = 0,
		rebinds = ctrl.rebinds,
		undo_snapshot = ctrl,
		prefix_color = {},
		get = function()
			local color = ctrl.get()
			return color and color[slot]
		end,
		set = function(value)
			local color = ctrl.get() or UNSET_BASE
			local written = { color[1] or 0, color[2] or 0, color[3] or 0, color[4] or 0 }
			written[slot] = value
			ctrl.set(written)
		end,
	})
end

function Rgba.draw(d, ctrl, parts, z, full_alpha)
	---@type RgbaZone | nil
	local pressed_zone = nil
	local pressed_channel, pressed_input = nil, nil
	local disabled = Field.disabled(ctrl)
	local tooltip = nil

	local sw = parts.swatch
	local color = ctrl.get()
	local swatch_hovered, swatch_pressed = Field.test(d, ctrl, ctrl, sw.x, sw.y, sw.w, sw.h, z)
	if swatch_pressed then
		pressed_zone = "swatch"
	end
	if swatch_hovered then
		tooltip = ctrl.tooltip or Tooltip.loc("color_picker_open_tooltip")
	end
	ColorSwatch.draw(d, sw, color, z)

	local channels = ctrl.channels
	if not channels then
		channels = {}
		for slot = 1, #CHANNEL_PREFIXES do
			channels[slot] = channel_ctrl(ctrl, slot)
		end

		for slot = 1, #channels do
			channels[slot].tab_next = channels[slot % #channels + 1]
			channels[slot].tab_prev = channels[(slot - 2) % #channels + 1]
		end
		ctrl.channels = channels
	end

	for slot = 1, #channels do
		local channel = channels[slot]
		local input = parts.channels[slot].input

		channel.owner = ctrl.owner
		channel.disabled = ctrl.disabled

		local strength = (color and color[slot] or 0) / 255
		if slot ~= ALPHA_SLOT then
			strength = strength * (color and color[ALPHA_SLOT] or 0) / 255
		end

		lerp_color(TextInput.AFFIX_BG, PLATE_FULL[slot], strength, channel.prefix_color)

		local pressed, hovered, typed =
			TextInput.draw(d, channel, input, TextEdit.is_focused(channel.token), z, INPUT_OPTS)
		if hovered then

			tooltip = disabled and ctrl.tooltip or CHANNEL_TOOLTIPS[slot]
		end
		if pressed then
			pressed_zone, pressed_channel, pressed_input = "channel", channel, typed
		end
	end

	if tooltip then
		local faded_alpha = d:alpha()
		d:set_alpha(full_alpha or faded_alpha)
		Tooltip.draw(d, tooltip, disabled)
		d:set_alpha(faded_alpha)
	end

	return pressed_zone, pressed_channel, pressed_input
end

mod.hud_studio_rgba_component = Rgba

return Rgba
