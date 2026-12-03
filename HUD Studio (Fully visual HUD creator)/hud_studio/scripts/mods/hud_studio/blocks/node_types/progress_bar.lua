---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Registry = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local Context = mod:core(mod.hud_studio_context, "engine/context")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Color = mod.dl.colors
local Straight = mod:core(mod.hud_studio_progress_bar_straight, "blocks/node_types/progress_bar/straight")
local Curved = mod:core(mod.hud_studio_progress_bar_curved, "blocks/node_types/progress_bar/curved")
local Ring = mod:core(mod.hud_studio_progress_bar_ring, "blocks/node_types/progress_bar/ring")
local Fields = mod:core(mod.hud_studio_progress_bar_fields, "blocks/node_types/progress_bar/fields")
local math_floor = math.floor
local math_exp = math.exp
local tonumber = tonumber
local type = type

local BG_COLOR = { 200, 20, 20, 20 }
local SWATCH_TRACK = { 75, 0, 0, 0 }
local DEFAULT_SIZE = { 100, 20 }
local DEFAULT_SHAPE = "straight"

local SEGMENT_GAP = 3

local MAX_SEGMENTS = 200

local GHOST_SPEED = 4
local GHOST_DELAY = 0.3

local GHOST_SNAP = 0.001

local GHOST_STALE_SECONDS = 0.25

local FOLLOW_FILL = "fill"

---@class ProgressBarTint
---@field mode string  style key: FOLLOW_FILL, or unset
---@field lightness string  style key: percent of the fill's channels
---@field opacity string  style key: percent of the fill's alpha
---@field default_lightness number
---@field default_opacity number
---@field shade number[]  rewritten per draw; draws are sequential

---@type table<string, ProgressBarTint>
local TINTS = {
	bg_color = {
		mode = "bg_mode",
		lightness = "bg_lightness",
		opacity = "bg_opacity",
		default_lightness = 25,
		default_opacity = 100,
		shade = {},
	},
	fill_shadow_color = {
		mode = "fill_shadow_mode",
		lightness = "fill_shadow_lightness",
		opacity = "fill_shadow_opacity",
		default_lightness = 100,
		default_opacity = 100,
		shade = {},
	},
	ghost_color = {
		mode = "ghost_mode",
		lightness = "ghost_lightness",
		opacity = "ghost_opacity",
		default_lightness = 100,
		default_opacity = 50,
		shade = {},
	},
}
local BG_TINT, FILL_SHADOW_TINT, GHOST_TINT = TINTS.bg_color, TINTS.fill_shadow_color, TINTS.ghost_color

---@class ProgressBarShape
---@field orientations string[]  dropdown order; [1] is the default
---@field material string?  material the canvas must have resident before drawing
---@field implicit_material? fun(values: table, style: table?): string?  overrides `material`
---@field fill_textures? ProgressBarFillTexture[]  authored fillTex picks (curved)
---@field default_fill_texture? string
---@field default_thickness? number  the stroke's thickness when the node sets none (curved)
---@field default_outline_thickness? number
---@field fill_materials? string[]  authored fill material picks (straight)
---@field draw fun(ctx: ProgressBarDrawCtx)

---@type table<string, ProgressBarShape>
local SHAPES = {
	straight = Straight,
	curved = Curved,
	ring = Ring,
}

---@class ProgressBarFields
---@field visible boolean
---@field offset number[]
---@field current number
---@field max number
---@field color number[]
---@field bg_color number[]
---@field outline_color number[]
---@field segments number
---@field segment_gap number
---@field orientation ProgressBarCurvedShapeOrientation | ProgressBarStraightOrientation | ProgressBarRingShapeOrientation
---@field size number[]
---@field shape string
---@field full_color_range boolean
---@field thickness number  curved: the stroke's thickness, as a fraction of the ring; unset draws the default
---@field outline_thickness number  curved: likewise for the outline
---@field fill_texture string  curved: authored fill texture id
---@field fill_material string  straight: fill material path; unset draws solid
---@field bg_material string  straight: track material path; unset draws solid
---@field bg_flip string  straight: like fill_flip, for the track's material
---@field fill_fit string  straight: "reveal" or "stretch"-- Straight: "flip_x" | "flip_y" | "flip_xy"; unset draws unflipped.
---@field fill_flip string
---@field fill_shadow_color number[]  straight: glow around each cell's filled part; unset draws none
---@field ghost_color number[]  trail left behind when the fill drops, draining after ghost_delay; unset draws none
---@field ghost_speed number  how fast the trail drains toward the fill; higher is faster
---@field ghost_delay number  seconds the trail holds after a drop before it drains
---@field bg_mode string  "fill" shades bg_color from the fill; unset reads bg_color
---@field bg_lightness number  "fill": percent of the fill colour
---@field bg_opacity number  "fill": percent of the fill's alpha
---@field fill_shadow_mode string  like bg_mode, for fill_shadow_color
---@field fill_shadow_lightness number
---@field fill_shadow_opacity number
---@field ghost_mode string  like bg_mode, for ghost_color
---@field ghost_lightness number
---@field ghost_opacity number
---@field fill_edge number  read-only: x, y where the fill stops, block-local design px (straight only; nil otherwise)
---@field ghost_edge number  read-only: like fill_edge, for the ghost trail's end (nil with no ghost colour)

---@class ProgressBarNode : NodeType
local ProgressBar = {
	id = "progress_bar",
	label = "Progress Bar",
	bindable = {
		"visible",
		"offset",
		"current",
		"max",
		"color",
		"bg_color",
		"outline_color",
		"fill_shadow_color",
		"ghost_color",
		"segments",
		"segment_gap",
		"orientation",
	},

	fields_class = "ProgressBarFields",
	style_knobs = {
		"visible",
		"offset",
		"size",

		"shape",
		"orientation",
		"rotation",
		"segments",
		"segment_gap",
		"thickness",
		"color",
		"fill_texture",
		"fill_material",
		"fill_fit",
		"fill_shadow_color",
		"fill_shadow_lightness",
		"fill_shadow_opacity",
		"full_color_range",
		"ghost_color",
		"ghost_lightness",
		"ghost_opacity",
		"ghost_speed",
		"ghost_delay",
		"bg_color",
		"bg_lightness",
		"bg_opacity",
		"bg_material",
		"outline_color",
		"outline_thickness",
	},
	threshold_values = { current = "current", max = "max" },
	return_descriptions = { color = mod:localize("ide_return_bar_color") },
	callbacks = {
		value = {
			fields = {
				"size",
				"visible",
				"offset",
				"current",
				"max",
				"color",
				"bg_color",
				"outline_color",
				"fill_shadow_color",
				"ghost_color",
				"rotation",
				"segments",
				"segment_gap",
				"orientation",
				"fill_material",
				"bg_material",
			},
			scope = { "sources", "my", "state", "block", "node", "t", "dt", "became_visible", "gamemode" },
		},
		style = { scope = { "sources", "my", "value", "state", "block", "node", "t", "dt", "became_visible", "gamemode" } },
	},
}

---@param current any
---@param max any
---@param progress any
---@return number
local function resolve_fraction(current, max, progress)
	local p
	if current ~= nil or max ~= nil then
		current = tonumber(current) or 0
		max = tonumber(max) or 0
		p = (max > 0) and (current / max) or 0
	else
		p = tonumber(progress) or 0
	end
	if p < 0 then
		return 0
	elseif p > 1 then
		return 1
	end
	return p
end

---@param values table
---@param style table?
---@return ProgressBarShape
local function resolve_shape(values, style)
	return SHAPES[values.shape or (style and style.shape) or DEFAULT_SHAPE] or Straight
end

---@param segment_gap any
---@return number
local function resolve_segment_gap(segment_gap)
	local gap = tonumber(segment_gap)
	if not gap or gap < 0 then
		return SEGMENT_GAP
	end
	return gap
end

---@param segments any
---@return number  1..MAX_SEGMENTS
local function resolve_segments(segments)
	segments = math_floor(tonumber(segments) or 1)

	if not (segments >= 1) then
		return 1
	elseif segments > MAX_SEGMENTS then
		return MAX_SEGMENTS
	end
	return segments
end

---@class ProgressBarGhost
---@field fraction number  where the trail is drawn to
---@field last number  the fill last draw, to spot a fresh drop
---@field t number  game time of the last draw
---@field hold_until number  game time the trail starts draining

---@type table<Node, ProgressBarGhost>
local ghosts = setmetatable({}, { __mode = "k" })

---@param ghost ProgressBarGhost
---@param fraction number
---@param t number
---@param speed number
---@param delay number
---@return number trail, number hold_until
local function step_ghost(ghost, fraction, t, speed, delay)
	local dt = t - ghost.t
	if dt < 0 or dt > GHOST_STALE_SECONDS or fraction >= ghost.fraction then
		return fraction, ghost.hold_until
	end
	local hold_until = ghost.hold_until
	if fraction < ghost.last then
		hold_until = t + delay
	end
	local trail = ghost.fraction
	if t >= hold_until then
		trail = fraction + (trail - fraction) * math_exp(-speed * dt)
		if trail - fraction < GHOST_SNAP then
			trail = fraction
		end
	end
	return trail, hold_until
end

---@param node Node
---@param fraction number
---@param speed number
---@param delay number
---@return number
local function resolve_ghost(node, fraction, speed, delay)
	local t = Context.current().t or 0
	local ghost = ghosts[node]
	if not ghost then
		ghost = { fraction = fraction, last = fraction, t = t, hold_until = t }
		ghosts[node] = ghost
		return fraction
	end
	local trail, hold_until = step_ghost(ghost, fraction, t, speed, delay)
	ghost.fraction, ghost.last, ghost.t, ghost.hold_until = trail, fraction, t, hold_until
	return trail
end

---@return table
function ProgressBar.default_color()
	return table.clone(Thresholds.DEFAULT_COLOR)
end

---@return table
function ProgressBar.default_size()
	return { 200, 30 }
end

ProgressBar.MAX_SEGMENTS = MAX_SEGMENTS
ProgressBar.TINTS = TINTS
ProgressBar.FOLLOW_FILL = FOLLOW_FILL

---@return number
function ProgressBar.default_segment_gap()
	return SEGMENT_GAP
end

---@return number
function ProgressBar.default_ghost_speed()
	return GHOST_SPEED
end

---@return number
function ProgressBar.default_ghost_delay()
	return GHOST_DELAY
end

---@param shape string?
---@return string[]
function ProgressBar.orientations(shape)
	return (SHAPES[shape] or Straight).orientations
end

---@param shape string?
---@return string
function ProgressBar.default_orientation(shape)
	return ProgressBar.orientations(shape)[1]
end

---@param values table
---@param style table?
---@return string|nil
function ProgressBar.implicit_material(values, style)
	local shape = resolve_shape(values, style)
	if shape.implicit_material then
		return shape.implicit_material(values, style)
	end
	return shape.material
end

---@return ProgressBarFillTexture[]
function ProgressBar.fill_textures()
	return Curved.fill_textures
end

---@return string
function ProgressBar.default_fill_texture()
	return Curved.default_fill_texture
end

---@return number
function ProgressBar.default_thickness()
	return Curved.default_thickness
end

---@return number
function ProgressBar.default_outline_thickness()
	return Curved.default_outline_thickness
end

---@return string[]
function ProgressBar.fill_materials()
	return Straight.fill_materials
end

---@class ProgressBarDrawCtx
---@field ui_renderer table
---@field x number
---@field y number
---@field z number
---@field w number
---@field h number
---@field scale number
---@field fraction number  0..1
---@field values table
---@field style table?
---@field fill_color number[]
---@field segment_colors number[][]?  one colour per segment in fill order (1 = first to fill); nil = fill_color throughout
---@field bg_color number[]
---@field bg_authored number[]?  bg_color before its default: curved draws no track without one
---@field fill_shadow_color number[]?  straight only; nil = no glow
---@field ghost_fraction number?  0..1, >= fraction; nil = no trail
---@field ghost_color number[]?
---@field rotation number?
---@field segments number  >= 1
---@field segment_gap number  design px
---@field default_segment_gap number
---@field orientation string?

---@type ProgressBarDrawCtx
local CTX = { default_segment_gap = SEGMENT_GAP }

---@type number[][]
local SEGMENT_COLORS = {}

---@param color any  the bound `color` value
---@param segments number
---@param fill_color number[]
---@return number[][]|nil
local function resolve_segment_colors(color, segments, fill_color)
	if type(color) ~= "table" or type(color[1]) ~= "table" then
		return nil
	end
	local segment_colors = SEGMENT_COLORS
	for segment_index = 1, segments do
		segment_colors[segment_index] = Color.rgba(color[segment_index]) or fill_color
	end
	return segment_colors
end

---@param tint ProgressBarTint
---@param style table
---@param fill_color number[]
---@return number[]
local function tinted(tint, style, fill_color)
	local lightness = (tonumber(style[tint.lightness]) or tint.default_lightness) / 100
	local opacity = (tonumber(style[tint.opacity]) or tint.default_opacity) / 100
	return Color.shade(tint.shade, fill_color, lightness, opacity)
end

---@param ui_renderer table
---@param x number
---@param y number
---@param z number
---@param scale number
---@param values table
---@param style table?
---@param _block_name string?
---@param node Node?  nil for previews and swatches, which draw no trail
function ProgressBar.draw(ui_renderer, x, y, z, scale, values, style, _block_name, node)
	local size = values.size or (style and style.size) or DEFAULT_SIZE

	local ctx = CTX
	ctx.w, ctx.h = size[1] * scale, size[2] * scale
	local shift_x, shift_y = HudScale.size_anchor_shift(node, ctx.w, ctx.h, scale)
	ctx.ui_renderer, ctx.x, ctx.y, ctx.z, ctx.scale = ui_renderer, x + shift_x, y + shift_y, z, scale
	ctx.values, ctx.style = values, style
	ctx.fraction = resolve_fraction(values.current, values.max, values.progress)
	local fill_color = Color.rgba(values.color) or (style and style.color) or Thresholds.DEFAULT_COLOR
	local bg_color = Color.rgba(values.bg_color) or (style and style.bg_color) or nil
	local fill_shadow_color = Color.rgba(values.fill_shadow_color) or (style and style.fill_shadow_color) or nil
	local ghost_color = node and (Color.rgba(values.ghost_color) or (style and style.ghost_color))
	if style then
		if style.bg_mode == FOLLOW_FILL then
			bg_color = tinted(BG_TINT, style, fill_color)
		end
		if style.fill_shadow_mode == FOLLOW_FILL then
			fill_shadow_color = tinted(FILL_SHADOW_TINT, style, fill_color)
		end
		if node and style.ghost_mode == FOLLOW_FILL then
			ghost_color = tinted(GHOST_TINT, style, fill_color)
		end
	end
	ctx.fill_color, ctx.fill_shadow_color = fill_color, fill_shadow_color
	ctx.bg_authored, ctx.bg_color = bg_color, bg_color or BG_COLOR
	ctx.rotation = values.rotation or (style and style.rotation) or nil
	ctx.segments = resolve_segments(values.segments or (style and style.segments))
	ctx.segment_gap = resolve_segment_gap(values.segment_gap or (style and style.segment_gap))
	ctx.segment_colors = resolve_segment_colors(values.color, ctx.segments, fill_color)
	ctx.orientation = values.orientation or (style and style.orientation)

	if ghost_color and ghost_color[1] > 0 then
		local speed = tonumber(style and style.ghost_speed) or GHOST_SPEED
		local delay = tonumber(style and style.ghost_delay) or GHOST_DELAY
		ctx.ghost_fraction = resolve_ghost(node, ctx.fraction, speed, delay)
		ctx.ghost_color = ghost_color
	else
		ctx.ghost_fraction, ctx.ghost_color = nil, nil
	end

	resolve_shape(values, style).draw(ctx)
end

---@param get fun(field: string): any  the bar's NodeView.get_value
---@param fraction number
---@return number|nil x, number|nil y
local function edge_at(get, fraction)
	local shape = SHAPES[get("shape") or DEFAULT_SHAPE] or Straight
	if not shape.fill_edge then
		return nil
	end
	local size = get("size") or DEFAULT_SIZE
	local x, y = shape.fill_edge(
		fraction,
		size[1],
		size[2],
		get("orientation"),
		resolve_segments(get("segments")),
		resolve_segment_gap(get("segment_gap")),
		get("rotation")
	)
	local offset_x, offset_y = get("offset")
	local shift = get("shift")
	local shift_x = type(shift) == "table" and tonumber(shift[1]) or 0
	local shift_y = type(shift) == "table" and tonumber(shift[2]) or 0
	return offset_x + shift_x + x, offset_y + shift_y + y
end

ProgressBar.derived = {

	fill_edge = function(view)
		local get = view.get_value
		return edge_at(get, resolve_fraction(get("current"), get("max"), get("progress")))
	end,

	ghost_edge = function(view, node)
		local get = view.get_value
		local ghost_color = get("ghost_mode") == FOLLOW_FILL and get("color") or Color.rgba(get("ghost_color"))
		if not ghost_color or ghost_color[1] <= 0 then
			return nil
		end
		local fraction = resolve_fraction(get("current"), get("max"), get("progress"))
		local ghost = ghosts[node]
		if ghost then
			fraction = step_ghost(
				ghost,
				fraction,
				Context.current().t or 0,
				tonumber(get("ghost_speed")) or GHOST_SPEED,
				tonumber(get("ghost_delay")) or GHOST_DELAY
			)
		end
		return edge_at(get, fraction)
	end,
}

---@param node Node
function ProgressBar.seed(node)
	node.values.current, node.values.max = 60, 100
	node.style.color = ProgressBar.default_color()
	node.style.size = ProgressBar.default_size()
end

ProgressBar.extent = { 100, 20 }

ProgressBar.swatch_color = { 255, 120, 220, 255 }

function ProgressBar.draw_swatch(d, x, y, z, size, color)
	local bar_h = math_floor(size * 0.2)
	local bar_y = y + math_floor((size - bar_h) * 0.4)
	d:rect(x + 2, bar_y, z + 1, size - 4, bar_h, SWATCH_TRACK)
	d:rect(x + 2, bar_y, z + 1, size * 0.6, bar_h, color)
end

ProgressBar.fields = Fields(ProgressBar)

Registry.register(ProgressBar)

mod.hud_studio_nodes_progress_bar = ProgressBar
return ProgressBar
