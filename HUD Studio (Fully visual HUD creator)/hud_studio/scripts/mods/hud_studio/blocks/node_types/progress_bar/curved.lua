---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local DrawCalls = mod:core(mod.hud_studio_draw_calls, "hud/editor/elements/draw_calls")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local Color = mod.dl.colors
local math_max = math.max
local math_min = math.min
local math_ceil = math.ceil
local math_clamp = math.clamp
local tonumber = tonumber

local MATERIAL = "content/ui/materials/effects/forcesword_bar"

local ARC_TOP = 0.995
local ARC_BOTTOM = 0.51

local SEGMENT_GAP = 0.01

local SEGMENTS_REVERSED = false

local QUAD_SCALE_X = 2.75
local QUAD_SCALE_Y = 2.75
local QUAD_OFFSET_X = 0.425
local QUAD_OFFSET_Y = 0.5

local RADIUS = 0.65
local THICKNESS = 0.04
local OUTLINE_WIDTH = 0.02

local FILL_INTENSITY = 1
local INTENSITY_MAX = 2

local OPACITY_FILL = 1.3
local OPACITY_OUTLINE = 1.3

local OVERDRAW_SCALE = 1
local OVERDRAW_MAX = 16

local RED_LADDER = {
	{ 0.85, 1 },
	{ 0.8, 2 },
	{ 0.7, 3 },
	{ 0.6, 4 },
	{ 0.5, 5 },
	{ 0.4, 6 },
	{ 0.3, 7 },
	{ 0.15, 8 },
	{ 0, 10 },
}
local ALPHA_LADDER = {
	{ 0.9, 1 },
	{ 0.8, 2 },
	{ 0.7, 3 },
	{ 0.6, 4 },
	{ 0.5, 5 },
	{ 0.4, 6 },
	{ 0.3, 8 },
	{ 0.15, 12 },
	{ 0, 14 },
}

local RED_SOLID = 0.85
local ALPHA_SOLID = 0.9
local PASSES_BASE = 1
local PASSES_BLACK = 14
local PASSES_NEUTRAL = 4
local CHANNEL_BRIGHT = 0.85
local PASSES_CHANNEL_DIM = 6
local RED_CARRIES = 0.7

local MIN_RGB = 0.1

---@type ProgressBarFillTexture[]
local FILL_TEXTURES = {
	{ id = "smoke" },
	{ id = "square", texture = "content/ui/textures/backgrounds/default_square" },
	{ id = "stripes_1", texture = "content/ui/textures/patterns/stripes_01" },
	{ id = "stripes_2", texture = "content/ui/textures/patterns/stripes_02" },
	{ id = "raster", texture = "content/ui/textures/patterns/rasters/raster_screen_04" },
}

local DEFAULT_FILL_TEXTURE = "square"

---@type table<string, ProgressBarFillTexture>
local FILL_TEXTURE_BY_ID = {}
for _, entry in ipairs(FILL_TEXTURES) do
	FILL_TEXTURE_BY_ID[entry.id] = entry
end

local DEGREES_PER_UNIT = 90 / (ARC_TOP - ARC_BOTTOM)

local SEMI_SWEEP = 180 / DEGREES_PER_UNIT
local SEMI_ARC_TOP = ARC_TOP
local SEMI_ARC_BOTTOM = SEMI_ARC_TOP - SEMI_SWEEP

local SEMI_ROTATION_TOP = 90
local SEMI_ROTATION_BOTTOM = -90

local SEMI_QUAD_DEEP = 1 / (RADIUS * 0.5)
local SEMI_QUAD_ACROSS = SEMI_QUAD_DEEP * 0.5
local SEMI_QUAD_SHIFT = 0.5

local UV = mod.dl.uv
local ORIENTATIONS = {
	curved_top_left = { uvs = UV.flip_x(), offset_x = 1, offset_y = 1, reversed = false },
	curved_top_left_reversed = { uvs = UV.flip_x(), offset_x = 1, offset_y = 1, reversed = true },
	curved_top_right = { uvs = UV.none(), offset_x = -1, offset_y = 1, reversed = false },
	curved_top_right_reversed = { uvs = UV.none(), offset_x = -1, offset_y = 1, reversed = true },
	curved_bottom_left = { uvs = UV.flip_xy(), offset_x = 1, offset_y = -1, reversed = true },
	curved_bottom_left_reversed = { uvs = UV.flip_xy(), offset_x = 1, offset_y = -1, reversed = false },
	curved_bottom_right = { uvs = UV.flip_y(), offset_x = -1, offset_y = -1, reversed = true },
	curved_bottom_right_reversed = { uvs = UV.flip_y(), offset_x = -1, offset_y = -1, reversed = false },

	semicircle_right = {
		uvs = UV.none(),
		arc_top = SEMI_ARC_TOP,
		arc_bottom = SEMI_ARC_BOTTOM,
		quad_scale_x = SEMI_QUAD_DEEP,
		quad_scale_y = SEMI_QUAD_ACROSS,
		quad_offset_x = -SEMI_QUAD_SHIFT,
		quad_offset_y = 0,
		reversed = false,
	},
	semicircle_left = {
		uvs = UV.flip_x(),
		arc_top = SEMI_ARC_TOP,
		arc_bottom = SEMI_ARC_BOTTOM,
		quad_scale_x = SEMI_QUAD_DEEP,
		quad_scale_y = SEMI_QUAD_ACROSS,
		quad_offset_x = SEMI_QUAD_SHIFT,
		quad_offset_y = 0,
		reversed = false,
	},
	semicircle_top = {
		uvs = UV.none(),
		arc_top = SEMI_ARC_TOP,
		arc_bottom = SEMI_ARC_BOTTOM,
		rotation = SEMI_ROTATION_TOP,
		swap_axes = true,
		quad_scale_x = SEMI_QUAD_DEEP,
		quad_scale_y = SEMI_QUAD_ACROSS,
		quad_offset_x = 0,
		quad_offset_y = SEMI_QUAD_SHIFT,
		reversed = true,
	},
	semicircle_bottom = {
		uvs = UV.none(),
		arc_top = SEMI_ARC_TOP,
		arc_bottom = SEMI_ARC_BOTTOM,
		rotation = SEMI_ROTATION_BOTTOM,
		swap_axes = true,
		quad_scale_x = SEMI_QUAD_DEEP,
		quad_scale_y = SEMI_QUAD_ACROSS,
		quad_offset_x = 0,
		quad_offset_y = -SEMI_QUAD_SHIFT,
		reversed = false,
	},
}

for _, name in ipairs({ "semicircle_right", "semicircle_left", "semicircle_bottom", "semicircle_top" }) do
	local twin = table.clone(ORIENTATIONS[name])
	twin.reversed = not twin.reversed
	ORIENTATIONS[name .. "_reversed"] = twin
end

---@class ProgressBarFillTexture
---@field id string
---@field texture string?

---@enum ProgressBarCurvedShapeOrientation
local orientations = {
	"curved_top_left",
	"curved_top_right",
	"curved_top_left_reversed",
	"curved_top_right_reversed",
	"curved_bottom_left",
	"curved_bottom_right",
	"curved_bottom_left_reversed",
	"curved_bottom_right_reversed",
	"semicircle_top",
	"semicircle_top_reversed",
	"semicircle_left",
	"semicircle_right",
	"semicircle_bottom",
	"semicircle_bottom_reversed",
	"semicircle_left_reversed",
	"semicircle_right_reversed",
}

---@class ProgressBarCurvedShape : ProgressBarShape
local Curved = {
	material = MATERIAL,
	fill_textures = FILL_TEXTURES,
	default_fill_texture = DEFAULT_FILL_TEXTURE,
	default_thickness = THICKNESS,
	default_outline_thickness = OUTLINE_WIDTH,
	orientations = orientations,
}

local PASS_COLOR = { 255, 255, 255, 255 }
local DEFAULT_OUTLINE = { 255, 255, 255, 255 }

local descriptors = setmetatable({}, { __mode = "k" })

local descriptor_fill_ids = setmetatable({}, { __mode = "k" })

---@type table<table, table<number, table<number, table>>>
local arc_cache = {}

local ARC_CACHE_MAX = 256
local arc_cache_count = 0

---@param count number
---@param orientation table
---@param reversed boolean
---@param gap number
---@return table  count entries of { top, bottom }
local function segment_arcs(count, orientation, reversed, gap)
	local by_gap = arc_cache[orientation]
	local by_count = by_gap and by_gap[gap]
	local cached = by_count and by_count[count]
	if cached then
		return cached
	end
	if arc_cache_count >= ARC_CACHE_MAX then
		arc_cache, arc_cache_count = {}, 0
		by_gap, by_count = nil, nil
	end
	if not by_gap then
		by_gap = {}
		arc_cache[orientation] = by_gap
	end
	if not by_count then
		by_count = {}
		by_gap[gap] = by_count
	end

	local arcs = {}
	local arc_top = orientation.arc_top or ARC_TOP
	local arc_bottom = orientation.arc_bottom or ARC_BOTTOM
	local paint = (arc_top - arc_bottom) - (count - 1) * gap
	if paint < 0 then
		paint = 0
	end
	local each = paint / count

	local bottom = arc_bottom
	for i = 1, count do
		local top = (i == count) and arc_top or bottom + each
		arcs[reversed and (count - i + 1) or i] = { top, bottom }
		bottom = top + gap
	end

	by_count[count] = arcs
	arc_cache_count = arc_cache_count + 1
	return arcs
end

local MIN_SEGMENT_ARC = 0.0018

---@param gap_px number
---@param default_px number  the px gap that maps to SEGMENT_GAP
---@param orientation table
---@param count number
---@return number
local function gap_fraction(gap_px, default_px, orientation, count)
	local fraction = SEGMENT_GAP * (gap_px / default_px)
	if count < 2 then
		return fraction
	end

	local sweep = (orientation.arc_top or ARC_TOP) - (orientation.arc_bottom or ARC_BOTTOM)
	local limit = sweep / count
	local legible = (sweep - count * MIN_SEGMENT_ARC) / (count - 1)
	if legible < limit then
		limit = legible
	end
	if fraction > limit then
		fraction = (limit > 0) and limit or 0
	end
	return fraction
end

local OVERLAY_KEY = "overlay"

---@param prefix string
---@return table<number, string>
local function segment_keys(prefix)
	return setmetatable({}, {
		__index = function(keys, index)
			local key = prefix .. index
			keys[index] = key
			return key
		end,
	})
end
local BACKGROUND_KEYS = segment_keys("background")
local GHOST_KEYS = segment_keys("ghost")

---@param style table
---@param index number|string  segment index, or an overlay / background key
---@param silence_outline boolean?
---@return table
local function descriptor_for(style, index, silence_outline)
	local per_node = descriptors[style]
	if not per_node then
		per_node = {}
		descriptors[style] = per_node
	end

	local descriptor = per_node[index]
	if not descriptor then
		descriptor = {
			material = MATERIAL,
			values = {
				amount = 0,
				glow_on_off = 0,
				lightning_opacity = 0,
				arc_top_bottom = { ARC_TOP, ARC_BOTTOM },
				fill_outline_opacity = { OPACITY_FILL, OPACITY_OUTLINE },
				outline_color = { 1, 1, 1, 1 },
				fillcolor = { 1, 1, 1, 1 },
				SizeThicknessOutline = { RADIUS, THICKNESS, OUTLINE_WIDTH },
			},
		}

		descriptor.values.fillTex = FILL_TEXTURE_BY_ID[descriptor_fill_ids[style]].texture

		if silence_outline then
			descriptor.outline_silenced = true
			descriptor.values.fill_outline_opacity[2] = 0
		end
		per_node[index] = descriptor
	end
	local size = descriptor.values.SizeThicknessOutline
	size[2] = tonumber(style.thickness) or THICKNESS
	size[3] = tonumber(style.outline_thickness) or OUTLINE_WIDTH
	return descriptor
end

---@param style table
local function sync_fill_texture(style)
	local fill_id = style.fill_texture
	if not FILL_TEXTURE_BY_ID[fill_id] then
		fill_id = DEFAULT_FILL_TEXTURE
	end
	if descriptor_fill_ids[style] == fill_id then
		return
	end
	local per_node = descriptors[style]
	if per_node then
		for _, descriptor in pairs(per_node) do
			CompositeMaterial.release(descriptor)
		end
		descriptors[style] = nil
	end
	descriptor_fill_ids[style] = fill_id
end

---@param ladder table
---@param value number
---@return number
local function ladder_passes(ladder, value)
	for i = 1, #ladder do
		local row = ladder[i]
		if value >= row[1] then
			return row[2]
		end
	end
	return 0
end

---@return number  at least 1
local function pass_count(red, green, blue, alpha)
	local max_rgb = math_max(red, green, blue)
	local passes

	if max_rgb - math_min(red, green, blue) <= max_rgb * 0.01 then
		passes = max_rgb >= 0.9 and 0 or max_rgb <= 0.15 and PASSES_BASE + PASSES_BLACK or PASSES_BASE + PASSES_NEUTRAL
	else
		passes = PASSES_BASE + (red <= RED_SOLID and ladder_passes(RED_LADDER, red) or 0)
		if red <= RED_CARRIES then
			if green < CHANNEL_BRIGHT then
				passes = passes + PASSES_CHANNEL_DIM
			end
			if blue < CHANNEL_BRIGHT then
				passes = passes + PASSES_CHANNEL_DIM
			end
		end
	end

	if alpha < ALPHA_SOLID then
		passes = passes - ladder_passes(ALPHA_LADDER, alpha)
	end

	passes = math_ceil(passes * OVERDRAW_SCALE)

	if passes < 1 then
		return 1
	end
	return passes < OVERDRAW_MAX and passes or OVERDRAW_MAX
end

---@param slot table
---@param argb table
---@param intensity number
local function write_color_slot(slot, argb, intensity)
	for channel = 1, 3 do
		local value = math_clamp(((argb[channel + 1] or 255) / 255) * intensity, MIN_RGB, 1)
		slot[channel] = (value > INTENSITY_MAX) and INTENSITY_MAX or value
	end
	slot[4] = 1
end

---@param rotation number?  degrees about the quad centre
---@param full_color_range boolean?  run the overdraw ladders
local function draw_ring(
	ui_renderer,
	descriptor,
	uvs,
	fill_argb,
	outline_argb,
	x,
	y,
	z,
	w,
	h,
	rotation,
	full_color_range
)
	write_color_slot(descriptor.values.fillcolor, fill_argb, FILL_INTENSITY)
	write_color_slot(descriptor.values.outline_color, outline_argb, 1)

	local render_settings = ui_renderer.render_settings
	local fade = (render_settings and render_settings.alpha_multiplier) or 1

	local opacity = descriptor.values.fill_outline_opacity
	opacity[1] = OPACITY_FILL * ((fill_argb[1] or 255) / 255) * fade
	opacity[2] = descriptor.outline_silenced and 0 or OPACITY_OUTLINE * ((outline_argb[1] or 255) / 255) * fade

	local material = CompositeMaterial.resolve(ui_renderer, descriptor)
	if not material then
		return
	end

	local passes = 1
	if full_color_range then
		local fillcolor = descriptor.values.fillcolor
		local red, green, blue = fillcolor[1], fillcolor[2], fillcolor[3]
		local alpha = opacity[1]

		if
			descriptor.pass_red ~= red
			or descriptor.pass_green ~= green
			or descriptor.pass_blue ~= blue
			or descriptor.pass_alpha ~= alpha
		then
			descriptor.pass_red, descriptor.pass_green, descriptor.pass_blue, descriptor.pass_alpha =
				red, green, blue, alpha
			descriptor.pass_count = pass_count(red, green, blue, alpha)
		end
		passes = descriptor.pass_count
	end

	local draw = DrawCalls.bind(ui_renderer)
	for _ = 1, passes do
		draw:texture(material, x, y, z, w, h, PASS_COLOR, uvs, rotation)
	end
end

---@param ctx ProgressBarDrawCtx
function Curved.draw(ctx)
	local style = ctx.style
	if not style then
		return
	end
	sync_fill_texture(style)
	local values = ctx.values
	local ui_renderer, x, y, z, w, h = ctx.ui_renderer, ctx.x, ctx.y, ctx.z, ctx.w, ctx.h
	local fill_argb = ctx.fill_color
	local outline_argb = Color.rgba(values.outline_color) or style.outline_color or DEFAULT_OUTLINE

	local bg_argb = ctx.bg_authored
	if bg_argb and (bg_argb[1] or 255) <= 0 then
		bg_argb = nil
	end

	local orientation = ORIENTATIONS[ctx.orientation] or ORIENTATIONS[Curved.orientations[1]]
	local segments = ctx.segments
	local gap = gap_fraction(ctx.segment_gap, ctx.default_segment_gap, orientation, segments)
	local rotation = (orientation.rotation or 0) + (tonumber(ctx.rotation) or 0)

	local quad_w, quad_h, quad_x, quad_y
	if orientation.quad_scale_x then

		local scale_w = orientation.swap_axes and h or w
		local scale_h = orientation.swap_axes and w or h
		quad_w = scale_w * orientation.quad_scale_x
		quad_h = scale_h * orientation.quad_scale_y
		quad_x = x + (w - quad_w) * 0.5 + w * orientation.quad_offset_x
		quad_y = y + (h - quad_h) * 0.5 + h * orientation.quad_offset_y
	else
		quad_w = w * QUAD_SCALE_X
		quad_h = h * QUAD_SCALE_Y
		quad_x = x + (w - quad_w) * 0.5 + w * QUAD_OFFSET_X * orientation.offset_x
		quad_y = y + (h - quad_h) * 0.5 + h * QUAD_OFFSET_Y * orientation.offset_y
	end

	local full_color_range = style.full_color_range == true
	local reversed = orientation.reversed ~= SEGMENTS_REVERSED
	local arcs = segment_arcs(segments, orientation, reversed, gap)
	local uvs = orientation.uvs

	local overlay_arc_top, overlay_arc_bottom
	local segment_colors = ctx.segment_colors
	local overlay_argb = fill_argb
	local ghost = ctx.ghost_fraction
	if ghost and ghost <= ctx.fraction then
		ghost = nil
	end

	for i = 1, segments do
		local segment_argb = segment_colors and segment_colors[i] or fill_argb
		local descriptor = descriptor_for(style, i)
		local arc = arcs[i]
		descriptor.values.arc_top_bottom[1] = arc[1]
		descriptor.values.arc_top_bottom[2] = arc[2]

		if bg_argb then
			local background = descriptor_for(style, BACKGROUND_KEYS[i], true)
			background.values.arc_top_bottom[1] = arc[1]
			background.values.arc_top_bottom[2] = arc[2]
			background.values.amount = 1
			draw_ring(
				ui_renderer,
				background,
				uvs,
				bg_argb,
				bg_argb,
				quad_x,
				quad_y,
				z,
				quad_w,
				quad_h,
				rotation,
				full_color_range
			)
		end

		local amount = ctx.fraction * segments - (i - 1)
		if amount < 0 then
			amount = 0
		elseif amount > 1 then
			amount = 1
		end

		if ghost then
			local ghost_amount = ghost * segments - (i - 1)
			if ghost_amount > 1 then
				ghost_amount = 1
			end
			if ghost_amount > amount then
				local span = arc[1] - arc[2]
				local trail = descriptor_for(style, GHOST_KEYS[i], true)
				local trail_arc = trail.values.arc_top_bottom
				if reversed then
					trail_arc[1], trail_arc[2] = arc[1] - span * amount, arc[1] - span * ghost_amount
				else
					trail_arc[1], trail_arc[2] = arc[2] + span * ghost_amount, arc[2] + span * amount
				end
				trail.values.amount = 1
				draw_ring(
					ui_renderer,
					trail,
					uvs,
					ctx.ghost_color,
					outline_argb,
					quad_x,
					quad_y,
					z + 1,
					quad_w,
					quad_h,
					rotation,
					full_color_range
				)
			end
		end

		if reversed and amount > 0 and amount < 1 then
			overlay_arc_top = arc[1]
			overlay_arc_bottom = arc[1] - (arc[1] - arc[2]) * amount
			overlay_argb = segment_argb
			amount = 0
		end

		descriptor.values.amount = amount
		draw_ring(
			ui_renderer,
			descriptor,
			uvs,
			segment_argb,
			outline_argb,
			quad_x,
			quad_y,
			z + 1,
			quad_w,
			quad_h,
			rotation,
			full_color_range
		)
	end

	if overlay_arc_top then
		local overlay = descriptor_for(style, OVERLAY_KEY, true)
		overlay.values.arc_top_bottom[1] = overlay_arc_top
		overlay.values.arc_top_bottom[2] = overlay_arc_bottom
		overlay.values.amount = 1
		draw_ring(
			ui_renderer,
			overlay,
			uvs,
			overlay_argb,
			outline_argb,
			quad_x,
			quad_y,
			z + 1,
			quad_w,
			quad_h,
			rotation,
			full_color_range
		)
	end
end

mod.hud_studio_progress_bar_curved = Curved
return Curved
