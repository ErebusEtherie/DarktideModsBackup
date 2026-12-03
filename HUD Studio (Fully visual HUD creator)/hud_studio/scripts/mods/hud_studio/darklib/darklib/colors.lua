
local math_clamp = math.clamp
local floor = math.floor
local max = math.max
local min = math.min
local type = type

local function round_byte(v)
	v = floor(v * 255 + 0.5)
	if v < 0 then
		return 0
	elseif v > 255 then
		return 255
	end
	return v
end

local function clamp01(v)
	if v < 0 then
		return 0
	elseif v > 1 then
		return 1
	end
	return v
end

local function write_stop(out, color)
	out[1] = color[1] or 255
	out[2] = color[2] or 255
	out[3] = color[3] or 255
	out[4] = color[4] or 255
	return out
end

---@param mod mod
return function(mod)
	---@class DL_Colors
	local Colors = {}

	function Colors.rgba(value)
		if
			type(value) == "table"
			and type(value[1]) == "number"
			and type(value[2]) == "number"
			and type(value[3]) == "number"
			and type(value[4]) == "number"
		then
			return value
		end
		return nil
	end

	function Colors.shade(out, color, lightness, opacity)
		local red, green, blue = color[2] * lightness, color[3] * lightness, color[4] * lightness
		out[1] = color[1] * opacity
		out[2] = red < 255 and red or 255
		out[3] = green < 255 and green or 255
		out[4] = blue < 255 and blue or 255
		return out
	end

	function Colors.to_argb(alpha, color)

		if not color or type(color) ~= "table" then

			return { 255, 255, 255, 255 }
		end

		if #color == 4 then
			return { alpha, color[2], color[3], color[4] }
		end

		return { alpha, color[1], color[2], color[3] }
	end

	function Colors.to_rgb(color)

		if not color or type(color) ~= "table" then

			return { 255, 255, 255 }
		end

		if #color == 3 then
			return color
		end

		return {
			color[2],
			color[3],
			color[4],
		}
	end

	function Colors.to_argb_string(alpha, color)

		if not color or type(color) ~= "table" then
			return "255,255,255,255"
		end
		if #color == 4 then
			return string.format("%d,%d,%d,%d", alpha, color[2], color[3], color[4])
		end
		return string.format("%d,%d,%d,%d", alpha, color[1], color[2], color[3])
	end

	function Colors.to_rgb_string(color)

		if not color or type(color) ~= "table" then
			return "255,255,255"
		end
		if #color == 3 then
			return string.format("%d,%d,%d", color[1], color[2], color[3])
		end
		return string.format("%d,%d,%d", color[2], color[3], color[4])
	end

	function Colors.from_string(str)
		if type(str) ~= "string" then
			return nil
		end

		local channels = {}
		for token in str:gmatch("%d+") do
			channels[#channels + 1] = math.min(tonumber(token), 255)
		end

		if #channels == 3 then
			return { 255, channels[1], channels[2], channels[3] }
		end

		if #channels == 4 then
			return channels
		end

		return nil
	end

	function Colors.to_hue(color)
		local rgb = Colors.to_rgb(color)

		local r, g, b = rgb[1] / 255, rgb[2] / 255, rgb[3] / 255

		local max = math.max(r, g, b)
		local min = math.min(r, g, b)
		local d = max - min

		if d == 0 then
			return 0
		elseif max == r then
			return (60 * ((g - b) / d) + 360) % 360
		elseif max == g then
			return 60 * ((b - r) / d + 2)
		else
			return 60 * ((r - g) / d + 4)
		end
	end

	function Colors.to_saturation(color)
		local rgb = Colors.to_rgb(color)

		local r, g, b = rgb[1] / 255, rgb[2] / 255, rgb[3] / 255
		local max = math.max(r, g, b)
		local min = math.min(r, g, b)

		if max == 0 then
			return 0
		end

		return (max - min) / max
	end

	local function hue_to_channel(p, q, t)
		if t < 0 then
			t = t + 1
		elseif t > 1 then
			t = t - 1
		end
		if t < 1 / 6 then
			return p + (q - p) * 6 * t
		elseif t < 1 / 2 then
			return q
		elseif t < 2 / 3 then
			return p + (q - p) * (2 / 3 - t) * 6
		end
		return p
	end

	---@return number r, number g, number b
	function Colors.hsl_to_rgb(h, s, l)
		if s <= 0 then
			return l, l, l
		end
		local q = l < 0.5 and l * (1 + s) or l + s - l * s
		local p = 2 * l - q
		return hue_to_channel(p, q, h + 1 / 3), hue_to_channel(p, q, h), hue_to_channel(p, q, h - 1 / 3)
	end

	---@return number h, number s, number l
	function Colors.rgb_to_hsl(r, g, b)
		local mx, mn = max(r, g, b), min(r, g, b)
		local l = (mx + mn) * 0.5
		if mx == mn then
			return 0, 0, l 
		end
		local d = mx - mn
		local s = l > 0.5 and d / (2 - mx - mn) or d / (mx + mn)
		local h
		if mx == r then
			h = (g - b) / d + (g < b and 6 or 0)
		elseif mx == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		return h / 6, s, l
	end

	---@param color number[]|nil
	---@return number h, number s, number l, number a
	function Colors.argb_to_hsla(color)
		color = color or {}
		local a = (color[1] or 255) / 255
		local r = (color[2] or 0) / 255
		local g = (color[3] or 0) / 255
		local b = (color[4] or 0) / 255
		local h, s, l = Colors.rgb_to_hsl(r, g, b)
		return h, s, l, a
	end

	---@return number[]
	function Colors.hsla_to_argb(h, s, l, a)
		local r, g, b = Colors.hsl_to_rgb(clamp01(h), clamp01(s), clamp01(l))
		return { round_byte(a), round_byte(r), round_byte(g), round_byte(b) }
	end

	---@param colors table<string, rgb_table | argb_table>
	---@return { key: string, value: rgb_table }[]
	function Colors.sort_colors(colors)
		local array = {}

		for k, v in pairs(colors) do
			array[#array + 1] = {
				key = k,
				value = v,
			}
		end

		local function hsv(color)
			local rgb = Colors.to_rgb(color)

			local r, g, b = rgb[1] / 255, rgb[2] / 255, rgb[3] / 255
			local max = math.max(r, g, b)
			local min = math.min(r, g, b)
			local d = max - min

			local s = max == 0 and 0 or d / max
			local v = max

			local h = 0
			if d ~= 0 then
				if max == r then
					h = (60 * ((g - b) / d) + 360) % 360
				elseif max == g then
					h = 60 * ((b - r) / d + 2)
				else
					h = 60 * ((r - g) / d + 4)
				end
			end

			return h, s, v
		end

		table.sort(array, function(a, b)
			local ah, as, av = hsv(a.value)
			local bh, bs, bv = hsv(b.value)

			local agray = as < 0.25
			local bgray = bs < 0.25

			if agray ~= bgray then
				return not agray
			end

			if agray and bgray then
				return av < bv
			end

			return ah < bh
		end)

		return array
	end

	function Colors.lerp_color(from_color, to_color, blend, out)
		out = out or {}
		blend = math_clamp(blend or 0, 0, 1)

		out[1] = (from_color[1] or 255) + ((to_color[1] or 255) - (from_color[1] or 255)) * blend
		out[2] = (from_color[2] or 0) + ((to_color[2] or 0) - (from_color[2] or 0)) * blend
		out[3] = (from_color[3] or 0) + ((to_color[3] or 0) - (from_color[3] or 0)) * blend
		out[4] = (from_color[4] or 0) + ((to_color[4] or 0) - (from_color[4] or 0)) * blend

		return out
	end

	local function hold_blend(blend, hold)
		if not hold or hold <= 0 then
			return blend
		end

		if hold >= 1 then
			return blend >= 1 and 1 or 0
		end

		if blend <= hold then
			return 0
		end

		local t = (blend - hold) / (1 - hold)

		return t * t * (3 - 2 * t)
	end

	function Colors.palette_color(heat, palette, out, hold)
		out = out or {}
		palette = palette or {}
		local stop_count = #palette

		if stop_count == 0 then
			out[1], out[2], out[3], out[4] = 255, 255, 210, 90
			return out
		end

		if heat <= 0 or stop_count == 1 then
			return write_stop(out, palette[1])
		end

		if heat >= 1 then
			return write_stop(out, palette[stop_count])
		end

		local palette_position = heat * (stop_count - 1)
		local position_floor = floor(palette_position)
		local segment_index = position_floor + 1

		local segment_blend = hold_blend(palette_position - position_floor, hold)

		return Colors.lerp_color(palette[segment_index], palette[segment_index + 1], segment_blend, out)
	end

	function Colors.gradient_color(heat, stops, out, hold)
		out = out or {}
		stops = stops or {}
		local stop_count = #stops

		if stop_count == 0 then
			out[1], out[2], out[3], out[4] = 255, 255, 210, 90
			return out
		end

		if stop_count == 1 or heat <= stops[1].position then
			return write_stop(out, stops[1].color)
		end

		if heat >= stops[stop_count].position then
			return write_stop(out, stops[stop_count].color)
		end

		for i = 1, stop_count - 1 do
			local low, high = stops[i], stops[i + 1]

			if heat < high.position then
				local span = high.position - low.position

				if span <= 0 then
					return write_stop(out, high.color)
				end

				return Colors.lerp_color(low.color, high.color, hold_blend((heat - low.position) / span, hold), out)
			end
		end

		return write_stop(out, stops[stop_count].color)
	end

	return Colors
end
