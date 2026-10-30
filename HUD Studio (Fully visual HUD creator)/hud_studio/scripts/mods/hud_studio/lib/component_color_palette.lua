---@class ComponentStateColors
---@field neutral number[]
---@field hover number[]
---@field active number[]
---@field hover_active number[]
---@field disabled number[]
---@field error number[]

---@class ComponentPalette
---@field backing ComponentStateColors
---@field text ComponentStateColors
---@field border ComponentStateColors

---@class ComponentStateColorsOverride
---@field neutral? number[]
---@field hover? number[]
---@field active? number[]
---@field hover_active? number[]
---@field disabled? number[]
---@field error? number[]

---@class ComponentPaletteOverride
---@field backing? ComponentStateColorsOverride
---@field text? ComponentStateColorsOverride
---@field border? ComponentStateColorsOverride

---@param mod DMFMod
return function(mod)
	---@class ComponentColorPalette
	local ComponentColorPalette = {}

	local Colors = mod.dl.colors

	local STATES = {
		"neutral",
		"hover",
		"active",
		"hover_active",
		"disabled",
		"error",
	}

	local COMPONENTS = { "backing", "text", "border" }
	local COMPONENT_SET = { backing = true, text = true, border = true }

	local STATE_SET = {}
	for i = 1, #STATES do
		STATE_SET[STATES[i]] = true
	end

	local DEFAULT_LIGHTNESS_AMOUNT = 0.10

	local STATE_LIGHTNESS = {
		neutral = 0,
		hover = 0.08,
		active = -0.08,
		hover_active = -0.04,
	}
	local DISABLED_ALPHA_FACTOR = 0.5

	local BORDER_LIGHTNESS = 0.06

	local ERROR_COLOR = { 255, 220, 105, 105 }
	local ERROR_BACKING_TINT = 0.25
	local CONTRAST_THRESHOLD = 0.179

	local WHITE = { 255, 255, 255, 255 }
	local BLACK = { 255, 0, 0, 0 }

	local function copy_color(color)
		return { color[1], color[2], color[3], color[4] }
	end

	local function fail(message)
		mod:error("[ComponentColorPalette] " .. message)
		return nil
	end

	local function is_valid_color(color, name)
		if type(color) ~= "table" then
			fail(name .. " must be an ARGB table")
			return false
		end

		for i = 1, 4 do
			local channel = color[i]

			if type(channel) ~= "number" or channel < 0 or channel > 255 then
				fail(name .. "[" .. i .. "] must be a number between 0 and 255, got " .. tostring(channel))
				return false
			end
		end

		return true
	end

	local function shift_lightness(color, delta)
		local h, s, l = Colors.rgb_to_hsl(color[2] / 255, color[3] / 255, color[4] / 255)
		local r, g, b = Colors.hsl_to_rgb(h, s, math.clamp(l + delta, 0, 1))

		return { color[1], r * 255, g * 255, b * 255 }
	end

	local function luminance(color)
		local function linearize(channel)
			channel = channel / 255

			if channel <= 0.04045 then
				return channel / 12.92
			end

			return ((channel + 0.055) / 1.055) ^ 2.4
		end

		return 0.2126 * linearize(color[2]) + 0.7152 * linearize(color[3]) + 0.0722 * linearize(color[4])
	end

	---@class ComponentColorHelpers
	local helpers = {}

	---@param color number[]
	---@param amount? number HSL lightness 0..1, default 0.10
	---@return number[]
	function helpers.lighten(color, amount)
		return shift_lightness(color, amount or DEFAULT_LIGHTNESS_AMOUNT)
	end

	---@param color number[]
	---@param amount? number HSL lightness 0..1, default 0.10
	---@return number[]
	function helpers.darken(color, amount)
		return shift_lightness(color, -(amount or DEFAULT_LIGHTNESS_AMOUNT))
	end

	---@param color number[]
	---@param value number 0..255
	---@return number[]
	function helpers.alpha(color, value)
		local result = copy_color(color)
		result[1] = math.clamp(value, 0, 255)

		return result
	end

	---@param color number[]
	---@param factor number
	---@return number[]
	function helpers.alpha_mul(color, factor)
		local result = copy_color(color)
		result[1] = math.clamp(result[1] * factor, 0, 255)

		return result
	end

	---@param color number[]
	---@param other number[]
	---@param amount number 0 = `color`, 1 = `other`
	---@return number[]
	function helpers.mix(color, other, amount)
		return Colors.lerp_color(color, other, amount)
	end

	---@param backing number[]
	---@param light? number[] default white
	---@param dark? number[] default black
	---@return number[]
	function helpers.contrast(backing, light, dark)
		if luminance(backing) > CONTRAST_THRESHOLD then
			return copy_color(dark or BLACK)
		end

		return copy_color(light or WHITE)
	end

	ComponentColorPalette.helpers = helpers
	ComponentColorPalette.STATES = STATES

	local base_color_of = setmetatable({}, { __mode = "k" })

	---@class ComponentStateColors
	local Part = {}
	local PART_META = { __index = Part }

	---@return number[] base copy of the colour `new` was called with for this part
	function Part:base()
		return copy_color(base_color_of[self])
	end

	---@param amount? number HSL lightness 0..1, default 0.10
	---@return number[]
	function Part:lighten(amount)
		return helpers.lighten(base_color_of[self], amount)
	end

	---@param amount? number HSL lightness 0..1, default 0.10
	---@return number[]
	function Part:darken(amount)
		return helpers.darken(base_color_of[self], amount)
	end

	---@param value number 0..255
	---@return number[]
	function Part:alpha(value)
		return helpers.alpha(base_color_of[self], value)
	end

	---@param factor number
	---@return number[]
	function Part:alpha_mul(factor)
		return helpers.alpha_mul(base_color_of[self], factor)
	end

	---@param other number[]
	---@param amount number 0 = this part's base, 1 = `other`
	---@return number[]
	function Part:mix(other, amount)
		return helpers.mix(base_color_of[self], other, amount)
	end

	---@param light? number[] default white
	---@param dark? number[] default black
	---@return number[]
	function Part:contrast(light, dark)
		return helpers.contrast(base_color_of[self], light, dark)
	end

	---@param states table<string, number[]>
	---@param base_color number[]
	---@return ComponentStateColors
	local function make_part(states, base_color)
		base_color_of[states] = copy_color(base_color)

		return setmetatable(states, PART_META)
	end

	local function color_or(color, fallback, name)
		if color == nil or not is_valid_color(color, name) then
			return copy_color(fallback)
		end

		return copy_color(color)
	end

	---@param palette ComponentPalette
	---@param overrides? ComponentPaletteOverride
	---@return ComponentPalette
	function ComponentColorPalette.tweak(palette, overrides)
		overrides = overrides or {}

		local result = {}

		for component, state_overrides in pairs(overrides) do
			if not COMPONENT_SET[component] then
				fail("unknown component '" .. tostring(component) .. "'")
			else
				for state in pairs(state_overrides) do
					if not STATE_SET[state] then
						fail("unknown state '" .. component .. "." .. tostring(state) .. "'")
					end
				end
			end
		end

		for component_index = 1, #COMPONENTS do
			local component = COMPONENTS[component_index]
			local base = palette[component]
			local state_overrides = overrides[component] or {}
			local states = {}

			for i = 1, #STATES do
				local state = STATES[i]
				states[state] = color_or(state_overrides[state], base[state], component .. "." .. state)
			end

			result[component] = make_part(states, base_color_of[base])
		end

		return result
	end

	---@param backing_color number[]
	---@param text_color number[]
	---@param overrides? ComponentPaletteOverride
	---@param border_color? number[] default: the backing shifted by BORDER_LIGHTNESS
	---@return ComponentPalette
	function ComponentColorPalette.new(backing_color, text_color, overrides, border_color)
		if not is_valid_color(backing_color, "backing_color") then
			backing_color = WHITE
		end

		if not is_valid_color(text_color, "text_color") then
			text_color = BLACK
		end

		local direction = luminance(backing_color) > CONTRAST_THRESHOLD and -1 or 1

		if border_color == nil or not is_valid_color(border_color, "border_color") then
			border_color = shift_lightness(backing_color, BORDER_LIGHTNESS * direction)
		end

		local base = {
			backing = make_part({}, backing_color),
			text = make_part({}, text_color),
			border = make_part({}, border_color),
		}

		for state, lightness in pairs(STATE_LIGHTNESS) do
			local delta = lightness * direction

			base.backing[state] = delta == 0 and backing_color or shift_lightness(backing_color, delta)
			base.border[state] = delta == 0 and border_color or shift_lightness(border_color, delta)
			base.text[state] = text_color
		end

		base.backing.disabled = helpers.alpha_mul(backing_color, DISABLED_ALPHA_FACTOR)
		base.text.disabled = helpers.alpha_mul(text_color, DISABLED_ALPHA_FACTOR)
		base.border.disabled = helpers.alpha_mul(border_color, DISABLED_ALPHA_FACTOR)

		base.backing.error = helpers.mix(backing_color, ERROR_COLOR, ERROR_BACKING_TINT)
		base.text.error = ERROR_COLOR
		base.border.error = ERROR_COLOR

		return ComponentColorPalette.tweak(base, overrides)
	end

	return ComponentColorPalette
end
