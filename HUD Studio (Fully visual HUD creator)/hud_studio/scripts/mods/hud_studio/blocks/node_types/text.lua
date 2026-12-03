---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_nodes_text then
	return mod.hud_studio_nodes_text
end

local Registry = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local GuiDirect = mod:core(mod.hud_studio_gui_direct, "blocks/gui_direct")
local Pixel = mod.dl.pixel
local Color = mod.dl.colors

local UIRenderer = require("scripts/managers/ui/ui_renderer")
local Vector2 = Vector2
local math_rad = math.rad
local math_cos = math.cos
local math_sin = math.sin
local math_floor = math.floor
local math_ceil = math.ceil
local math_clamp = math.clamp
local string_format = string.format
local table_concat = table.concat
local tonumber = tonumber
local tostring = tostring
local type = type
local pcall = pcall

local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")

---@type { quads: integer }
local draw_stats = mod.hud_studio_draw_stats or { quads = 0 }
mod.hud_studio_draw_stats = draw_stats

---@class TextNodeStats
---@field block_name string?   the profiler finds the block by it, for the row's label
---@field seconds number
---@field changes integer
---@field fit_misses integer
---@field last string?

---@class TextStats
---@field timing boolean       set by the profiler; all but `formats` are idle while false
---@field draws integer
---@field chars integer
---@field shadowed integer
---@field formats integer
---@field fits integer
---@field fit_misses integer
---@field prep number          seconds: string resolve + layout setup
---@field fit number           seconds: shrink-to-fit lookup / measuring
---@field engine number        seconds: the engine text draw (GuiDirect.text)
---@field nodes table<table, TextNodeStats>

---@type TextStats
local text_stats = mod.hud_studio_text_stats
	or {
		timing = false,
		draws = 0,
		chars = 0,
		shadowed = 0,
		formats = 0,
		fits = 0,
		fit_misses = 0,
		prep = 0,
		fit = 0,
		engine = 0,
		nodes = setmetatable({}, { __mode = "k" }),
	}

text_stats.clock = text_stats.clock or os.clock
mod.hud_studio_text_stats = text_stats

local DEFAULT_FONT = "proxima_nova_bold"
local DEFAULT_FONT_SIZE = 22

local FONT_SIZE_MAX = 240
local DEFAULT_COLOR = { 255, 255, 255, 255 }

local BOX_W = 1000
local BOX_H = 100

local EXTENT_W = 160

local SHRINK_TO_FIT_PAD_REF = DEFAULT_FONT_SIZE
local SHRINK_TO_FIT_PAD_DEFAULT = 9
local SHRINK_TO_FIT_PAD = {
	mono_tide_bold = SHRINK_TO_FIT_PAD_DEFAULT - 2,
	mono_tide_medium = SHRINK_TO_FIT_PAD_DEFAULT - 2,
	mono_tide_regular = SHRINK_TO_FIT_PAD_DEFAULT - 2,
	mono_tide_light = SHRINK_TO_FIT_PAD_DEFAULT - 2,
	proxima_nova_light = SHRINK_TO_FIT_PAD_DEFAULT - 3,
	rexlia = SHRINK_TO_FIT_PAD_DEFAULT - 3,
	arial = SHRINK_TO_FIT_PAD_DEFAULT - 4,
	friz_quadrata = SHRINK_TO_FIT_PAD_DEFAULT - 4,
	itc_novarese_bold = SHRINK_TO_FIT_PAD_DEFAULT - 4,
	itc_novarese_medium = SHRINK_TO_FIT_PAD_DEFAULT - 4,
	machine_medium = SHRINK_TO_FIT_PAD_DEFAULT - 4,
	proxima_nova_medium = SHRINK_TO_FIT_PAD_DEFAULT - 4,
	proxima_nova_bold = SHRINK_TO_FIT_PAD_DEFAULT - 5,
}

local DEFAULT_ALIGN = "top_left"

local Gui = rawget(_G, "Gui")

local GUI_ALIGN = {
	top_left = {
		vertical_alignment = Gui.VerticalAlignTop,
		horizontal_alignment = Gui.HorizontalAlignLeft,
	},
	top_center = {
		vertical_alignment = Gui.VerticalAlignTop,
		horizontal_alignment = Gui.HorizontalAlignCenter,
	},
	top_right = {
		vertical_alignment = Gui.VerticalAlignTop,
		horizontal_alignment = Gui.HorizontalAlignRight,
	},
	center_left = {
		vertical_alignment = Gui.VerticalAlignCenter,
		horizontal_alignment = Gui.HorizontalAlignLeft,
	},

	center_center = {
		vertical_alignment = Gui.VerticalAlignCenter,
		horizontal_alignment = Gui.HorizontalAlignCenter,
	},
	center_right = {
		vertical_alignment = Gui.VerticalAlignCenter,
		horizontal_alignment = Gui.HorizontalAlignRight,
	},
	bottom_left = {
		vertical_alignment = Gui.VerticalAlignBottom,
		horizontal_alignment = Gui.HorizontalAlignLeft,
	},
	bottom_center = {
		vertical_alignment = Gui.VerticalAlignBottom,
		horizontal_alignment = Gui.HorizontalAlignCenter,
	},
	bottom_right = {
		vertical_alignment = Gui.VerticalAlignBottom,
		horizontal_alignment = Gui.HorizontalAlignRight,
	},
}

GUI_ALIGN.left = GUI_ALIGN.top_left
GUI_ALIGN.center = GUI_ALIGN.top_center
GUI_ALIGN.right = GUI_ALIGN.top_right

local DRAW_OPTIONS = {
	vertical_alignment = Gui.VerticalAlignTop,
	horizontal_alignment = Gui.HorizontalAlignLeft,
}

local FIT_CACHE_MAX = 2048
local _fit_cache = {}
local _fit_cache_count = 0
local _fit_cache_scale = nil

---@class TextFields
---@field visible boolean
---@field offset number[]
---@field text string|number
---@field color number[]
---@field backing_color number[]
---@field font_size number
---@field size number[]
---@field shadow boolean
---@field shadow_mode string       "engine" (or unset), "text" or "fixed"
---@field shadow_lightness number  "text": percent of the text colour
---@field shadow_opacity number    "text": percent of the text's alpha
---@field shadow_color number[]    "fixed"
---@field align string
---@field flip "flip_none"|"flip_x"|"flip_y"|"flip_xy"  the mirror, by name (not a uv rect)
---@field rotation number

---@class TextNode : NodeType
local Text = {
	id = "text",
	label = "Text",
	bindable = {
		"visible",
		"offset",
		"text",
		"color",
		"backing_color",
		"font_size",
		"size",
		"shadow",
		"shrink_to_fit",
		"align",
	},

	value_editor = { kind = "text", modes = { "fixed", "localized" } },

	fields_class = "TextFields",
	style_knobs = {
		"visible",
		"offset",
		"size",
		"color",
		"backing_color",
		"font_type",
		"font_size",
		"shadow",
		"shadow_mode",
		"shadow_lightness",
		"shadow_opacity",
		"shadow_color",
		"shrink_to_fit",
		"align",

		"flip",
		"rotation",
	},
	callbacks = {

		value = {
			fields = {
				"visible",
				"offset",
				"size",
				"text",
				"color",
				"backing_color",
				"font_size",
				"shadow",
				"shrink_to_fit",
				"align",
				"flip",
				"rotation",
			},
			scope = { "sources", "my", "state", "block", "node", "t", "dt", "became_visible", "gamemode" },
		},
		style = { scope = { "sources", "my", "value", "state", "block", "node", "t", "dt", "became_visible", "gamemode" } },
	},
}

function Text.default_size()
	return {
		160,
		22,
	}
end

local BACKING_MIN_ALPHA = 2

local BACKING_PAD_W = 1 / 1.5
local BACKING_PAD_H = 1 / 3

local BACKING_MEASURE_H = 100000

---@class BackingMemo
---@field text string?
---@field font string?
---@field font_size number?
---@field wrap_w number?
---@field ui_scale number?
---@field count integer        wrapped rows; 0 when the measure failed
---@field widths number[]      per-row text width, design px
---@field row_h number         one row's full (ascender..descender) height, design px
---@field pitch number         distance between consecutive rows' tops, design px

---@type table<table, BackingMemo>
local _backing_memo = setmetatable({}, { __mode = "k" })

local function to_design_scale(ui_renderer)
	return ui_renderer.inverse_scale or (1 / (ui_renderer.scale or 1))
end

local DEFAULT_SHADOW_LIGHTNESS = 25
local DEFAULT_SHADOW_OPACITY = 100
local DEFAULT_SHADOW_COLOR = { 255, 0, 0, 0 }

local _shadow_color = {}

---@param color number[]  { a, r, g, b }
---@param style table?
---@return number[]?
function Text.shadow_color(color, style)
	local mode = style and style.shadow_mode
	local shade = _shadow_color
	if mode == "fixed" then
		local fixed = style.shadow_color or DEFAULT_SHADOW_COLOR
		shade[1], shade[2], shade[3], shade[4] = fixed[1] * color[1] / 255, fixed[2], fixed[3], fixed[4]
		return shade
	elseif mode == "text" then
		local lightness = (tonumber(style.shadow_lightness) or DEFAULT_SHADOW_LIGHTNESS) / 100
		local opacity = (tonumber(style.shadow_opacity) or DEFAULT_SHADOW_OPACITY) / 100
		return Color.shade(shade, color, lightness, opacity)
	end
	return nil
end

function Text.default_shadow_color()
	return { 255, 0, 0, 0 }
end

---@param style table?
---@return integer
function Text.z_extra(style)
	local mode = style and style.shadow_mode
	return (mode == "text" or mode == "fixed") and 1 or 0
end

local FLIP_SIGNS = {
	flip_x = { -1, 1 },
	flip_y = { 1, -1 },
	flip_xy = { -1, -1 },
}

---@class TextTransform
---@field angle number    radians clockwise
---@field cosine number
---@field sine number
---@field flip_x number   1 or -1
---@field flip_y number
---@field pivot_x number  design px
---@field pivot_y number

---@type TextTransform
local _transform = { angle = 0, cosine = 1, sine = 0, flip_x = 1, flip_y = 1, pivot_x = 0, pivot_y = 0 }

---@return TextTransform?
local function resolve_transform(values, style, pivot_x, pivot_y)
	local degrees = tonumber(values.rotation or (style and style.rotation)) or 0

	local flip = FLIP_SIGNS[values.flip or values.uv or (style and style.uv)]
	if degrees == 0 and not flip then
		return nil
	end
	local transform = _transform
	transform.angle = math_rad(degrees)
	transform.cosine, transform.sine = math_cos(transform.angle), math_sin(transform.angle)
	transform.flip_x, transform.flip_y = flip and flip[1] or 1, flip and flip[2] or 1
	transform.pivot_x, transform.pivot_y = pivot_x, pivot_y
	return transform
end

---@param transform TextTransform
local function transform_matrix(ui_renderer, transform, x, y)
	local render_scale = ui_renderer.scale or 1
	local axis_x_x, axis_x_y = transform.cosine * transform.flip_x, transform.sine * transform.flip_x
	local axis_y_x, axis_y_y = -transform.sine * transform.flip_y, transform.cosine * transform.flip_y
	local pivot_x = (transform.pivot_x - x) * render_scale
	local pivot_y = (transform.pivot_y - y) * render_scale
	return Matrix4x4.from_elements(
		axis_x_x,
		axis_x_y,
		0,
		axis_y_x,
		axis_y_y,
		0,
		0,
		0,
		1,
		x * render_scale + pivot_x - (pivot_x * axis_x_x + pivot_y * axis_y_x),
		y * render_scale + pivot_y - (pivot_x * axis_x_y + pivot_y * axis_y_y),
		0
	)
end

---@param transform TextTransform?
local function draw_plate(ui_renderer, x, y, z, w, h, color, transform)
	draw_stats.quads = draw_stats.quads + 1
	if not transform then
		local px, py, pw, ph = Pixel.rect(x, y, w, h)
		GuiDirect.rect(ui_renderer, px, py, z, pw, ph, color)
		return
	end

	if transform.flip_x < 0 then
		x = 2 * transform.pivot_x - x - w
	end
	if transform.flip_y < 0 then
		y = 2 * transform.pivot_y - y - h
	end
	if transform.angle == 0 then
		GuiDirect.rect(ui_renderer, x, y, z, w, h, color)
		return
	end
	GuiDirect.rect_rotated(ui_renderer, x, y, z, w, h, transform.angle, transform.pivot_x - x, transform.pivot_y - y, color)
end

local _backing_scratch = { count = 0, widths = {}, row_h = 0, pitch = 0 }
local _measure_box = { 0, BACKING_MEASURE_H }

---@param entry BackingMemo
---@param font_size number  the DRAWN size (render scale applied), as handed to draw_text
---@param wrap_w number     the layout box width in design px, as handed to draw_text
local function measure_backing(ui_renderer, entry, text, font, font_size, wrap_w)
	local ui_scale = ui_renderer.scale or 1
	local to_design = to_design_scale(ui_renderer)

	local rows = UIRenderer.word_wrap(ui_renderer, text, font, font_size, wrap_w)
	local count = #rows
	local widths = entry.widths
	for i = 1, count do
		widths[i] = UIRenderer.text_size(ui_renderer, rows[i], font, font_size) * to_design
	end

	local _, row_h = UIRenderer.text_size(ui_renderer, rows[1] or text, font, font_size, nil, nil, true)
	row_h = row_h * to_design
	local pitch = row_h
	if count > 1 then

		_measure_box[1] = wrap_w * ui_scale
		local _, block_h = UIRenderer.text_size(ui_renderer, text, font, font_size, _measure_box, nil, true)
		pitch = (block_h * to_design - row_h) / (count - 1)
		if pitch < row_h * 0.5 then

			pitch = row_h
		end
	end
	entry.count, entry.row_h, entry.pitch = count, row_h, pitch
end

---@param node table?
---@param gui_align table  the GUI_ALIGN entry the text draws with
---@param transform TextTransform?  the glyphs' rotation / flip, which the plates follow
local function draw_backing(
	ui_renderer,
	node,
	text,
	font,
	font_size,
	x,
	y,
	z,
	box_w,
	box_h,
	gui_align,
	color,
	transform
)
	local entry = _backing_scratch
	if node then
		entry = _backing_memo[node]
		if not entry then
			entry = { count = 0, widths = {}, row_h = 0, pitch = 0 }
			_backing_memo[node] = entry
		end
	end
	local ui_scale = ui_renderer.scale or 1
	if
		not node
		or entry.text ~= text
		or entry.font ~= font
		or entry.font_size ~= font_size
		or entry.wrap_w ~= box_w
		or entry.ui_scale ~= ui_scale
	then
		entry.text, entry.font, entry.font_size, entry.wrap_w, entry.ui_scale = text, font, font_size, box_w, ui_scale
		if not pcall(measure_backing, ui_renderer, entry, text, font, font_size, box_w) then
			entry.count = 0
		end
	end
	local count = entry.count
	if count == 0 then
		return
	end

	local to_design = to_design_scale(ui_renderer)
	local pad_w = font_size * to_design * BACKING_PAD_W
	local pad_h = font_size * to_design * BACKING_PAD_H
	local row_h, pitch, widths = entry.row_h, entry.pitch, entry.widths

	local block_h = (count - 1) * pitch + row_h
	local top = y
	if gui_align.vertical_alignment == Gui.VerticalAlignCenter then
		top = y + (box_h - block_h) * 0.5
	elseif gui_align.vertical_alignment == Gui.VerticalAlignBottom then
		top = y + box_h - block_h
	end
	local centered = gui_align.horizontal_alignment == Gui.HorizontalAlignCenter
	local right = gui_align.horizontal_alignment == Gui.HorizontalAlignRight

	local first_y = top - (pitch - row_h) * 0.5
	local plate_y = first_y - pad_h * 0.5
	for i = 1, count do
		local next_y = first_y + i * pitch
		if i == count then
			next_y = next_y + pad_h * 0.5
		end
		local row_w = widths[i]

		if row_w > 0 then
			local row_x = x
			if centered then
				row_x = x + (box_w - row_w) * 0.5
			elseif right then
				row_x = x + box_w - row_w
			end
			draw_plate(ui_renderer, row_x - pad_w * 0.5, plate_y, z, row_w + pad_w, next_y - plate_y, color, transform)
		end
		plate_y = next_y
	end
end

local MAX_SEGMENTS = 10

local SEGMENTS = {}
for i = 1, MAX_SEGMENTS do
	local suffix = (i == 1) and "" or tostring(i)
	SEGMENTS[i] = {
		index = i,
		value = "text" .. suffix,
		loc = "loc_id" .. suffix,
		mode = "mode" .. suffix,
		decimals = "decimals" .. suffix,
		prefix = "prefix" .. suffix,
		suffix = "suffix" .. suffix,
		hide_when = "hide_when" .. suffix,
		separator = "separator" .. suffix,
		visible = "segment_visible" .. suffix,
		color = "segment_color" .. suffix,
		size = "segment_size" .. suffix,
	}
end

local DECIMAL_FMT = { [-1] = "%.14g" }
for decimal_places = 0, 5 do
	DECIMAL_FMT[decimal_places] = "%." .. decimal_places .. "f"
end

local _segment_buffer = {}

local EMPTY = {}

local _localized_by_block = {}

---@param block_name string?
---@param key string           bare authoring key, pre-namespacing
---@return string
local function localize_segment(block_name, key)
	local block_key = block_name or ""
	local by_key = _localized_by_block[block_key]
	if by_key == nil then
		by_key = {}
		_localized_by_block[block_key] = by_key
	end
	local resolved = by_key[key]
	if resolved == nil then

		local namespaced = key
		if block_key ~= "" then
			local UserLoc = mod.hud_studio_user_loc
			namespaced = (UserLoc and UserLoc.key(block_key, key)) or (block_key .. "." .. key)
		end
		resolved = mod:localize(namespaced)
		by_key[key] = resolved
	end
	return resolved
end

---@class TextPlanSegment

---@field index integer

---@field value string

---@field decimals string

---@field code boolean?
---@field hide_zero boolean

---@field max_chars integer?
---@field prefix string?
---@field suffix string?
---@field separator string?

---@field visible string?

---@field accent string?

---@field color_value string?

---@field argb integer?

---@field size number?

---@field tagged boolean

---@class TextPlan
---@field count integer

---@field tagged boolean

---@field sized boolean
---@field [integer] TextPlanSegment

local ACCENT_FIELDS = { accent1 = "color2", accent2 = "color3" }

local SEGMENT_MAX_CHARS = 50

local clip_chars = mod.dl.utf8.clip
local utf8_length = mod.dl.utf8.length
local strip_tags = mod.dl.str.strip_rich_text
local RESET_TAG = "{#reset()}"

---@param color number[]  { a, r, g, b }
---@return integer
local function pack_argb(color)
	local alpha = math_clamp(math_floor(tonumber(color[1]) or 255), 0, 255)
	local red = math_clamp(math_floor(tonumber(color[2]) or 0), 0, 255)
	local green = math_clamp(math_floor(tonumber(color[3]) or 0), 0, 255)
	local blue = math_clamp(math_floor(tonumber(color[4]) or 0), 0, 255)
	return alpha * 16777216 + red * 65536 + green * 256 + blue
end

---@type TextPlan
local PLAN_SINGLE = {
	count = 1,
	tagged = false,
	sized = false,
	{ index = 1, value = SEGMENTS[1].value, decimals = SEGMENTS[1].decimals, hide_zero = false, tagged = false },
}

---@type TextPlan
local PLAN_SINGLE_CODE = {
	count = 1,
	tagged = false,
	sized = false,
	{
		index = 1,
		value = SEGMENTS[1].value,
		decimals = SEGMENTS[1].decimals,
		hide_zero = false,
		tagged = false,
		code = true,
	},
}

---@param binding any
---@return boolean
local function is_code(binding)
	return type(binding) == "table" and binding.kind == "code"
end

---@param document_values table
---@param style table?
---@param bound table?
---@return TextPlan
local function build_plan(document_values, style, bound)
	if document_values.value_mode ~= "chain" then
		return (bound and is_code(bound[SEGMENTS[1].value])) and PLAN_SINGLE_CODE or PLAN_SINGLE
	end
	local plan = { count = 0, tagged = false, sized = false }
	style = style or EMPTY
	local order = style.segment_order
	if type(order) ~= "table" then
		order = nil
	end
	local listed = {}
	for position = 1, order and #order or MAX_SEGMENTS do
		local slot = order and order[position] or position
		local names = SEGMENTS[slot]
		local literal = names and document_values[names.value]
		if
			names
			and not listed[slot]
			and (not bound or (literal ~= nil and literal ~= "") or bound[names.value] ~= nil)
		then
			listed[slot] = true
			local segment = {
				index = slot,
				value = names.value,
				decimals = names.decimals,
				hide_zero = style[names.hide_when] == "zero",
				tagged = false,
			}
			if bound and is_code(bound[names.value]) then
				segment.max_chars = SEGMENT_MAX_CHARS
				segment.code = true
			end
			local prefix, suffix = style[names.prefix], style[names.suffix]
			if type(prefix) == "string" and prefix ~= "" then
				segment.prefix = prefix
			end
			if type(suffix) == "string" and suffix ~= "" then
				segment.suffix = suffix
			end
			local separator = style[names.separator]
			if type(separator) == "string" and separator ~= "" then
				segment.separator = separator
			end
			if not bound or bound[names.visible] ~= nil then
				segment.visible = names.visible
			end
			local color = style[names.color]
			if type(color) == "table" then
				segment.argb = pack_argb(color)
			elseif color ~= nil then
				segment.accent = ACCENT_FIELDS[color]
			end

			if (bound or document_values)[names.color] ~= nil then
				segment.color_value = names.color
			end
			local size = tonumber(style[names.size])
			if size and size > 0 and size ~= 100 then
				segment.size = size / 100
				plan.sized = true
			end
			if segment.argb or segment.accent or segment.color_value or segment.size then
				segment.tagged = true
				plan.tagged = true
			end
			plan.count = plan.count + 1
			plan[plan.count] = segment
		end
	end
	return plan
end

---@class TextState
---@field plan TextPlan?

---@field values table?

---@field text string?

---@field plain string?

---@field basis number?

---@field number_raw number[]
---@field number_decimals integer[]
---@field number_str string[]

---@field tag_argb integer[]
---@field tag_px integer[]
---@field tag (string|false)[]

---@field retag_raw string[]
---@field retag_tag string[]
---@field retag_str string[]

---@field fit_text string?
---@field fit_size number?
---@field fit_font string?
---@field fit_w number?
---@field fit_scale number?
---@field fitted number?
---@field fit_plan TextPlan?

---@field sized_factor number?

---@return TextState
local function new_state()
	return {
		number_raw = {},
		number_decimals = {},
		number_str = {},
		tag_argb = {},
		tag_px = {},
		tag = {},
		retag_raw = {},
		retag_tag = {},
		retag_str = {},
	}
end

---@type table<table, TextState>
local _states = setmetatable({}, { __mode = "k" })

local _scratch_state = new_state()

---@param segment TextPlanSegment
---@param style table?
---@param patch table?
---@return integer
local function segment_decimals(segment, style, patch)
	if segment.code then
		return -1
	end
	local key = segment.decimals
	return math_clamp(math_floor(tonumber((patch and patch[key]) or (style and style[key])) or 0), 0, 5)
end

---@param segment TextPlanSegment
---@param values table
---@return boolean
local function segment_hidden(segment, raw, values)
	return (segment.hide_zero and raw == 0) or (segment.visible ~= nil and values[segment.visible] == false)
end

---@param segment TextPlanSegment
---@return string
local function segment_string(segment, raw)
	local text = tostring(raw)

	local max_chars = segment.max_chars
	if max_chars and #text > max_chars then
		local plain = strip_tags(text)

		if utf8_length(plain) > max_chars then
			text = clip_chars(plain, max_chars)
		end
	end
	return text
end

---@param state TextState
---@param segment TextPlanSegment
---@param raw number
---@param style table?
---@param patch table?
---@return string
local function format_number(state, segment, raw, style, patch)
	local decimals = segment_decimals(segment, style, patch)
	local index = segment.index
	if state.number_raw[index] ~= raw or state.number_decimals[index] ~= decimals then
		text_stats.formats = text_stats.formats + 1
		state.number_raw[index], state.number_decimals[index] = raw, decimals
		state.number_str[index] = string_format(DECIMAL_FMT[decimals], raw)
	end
	return state.number_str[index]
end

---@param state TextState
---@param segment TextPlanSegment
---@param values table
---@param style table?
---@param basis number?  the drawn px font size, nil before the first draw
---@return string?
local function segment_tag(state, segment, values, style, basis)
	local packed = segment.argb or -1
	local accent = segment.accent
	if accent then
		local color = Color.rgba(values[accent]) or (style and style[accent])
		if type(color) == "table" then
			packed = pack_argb(color)
		end
	end
	local bound_color = segment.color_value and Color.rgba(values[segment.color_value])
	if bound_color then
		packed = pack_argb(bound_color)
	end
	local px = 0
	if segment.size and basis then
		px = math_floor(basis * segment.size + 0.5)
	end
	local index = segment.index
	if state.tag_argb[index] ~= packed or state.tag_px[index] ~= px then
		state.tag_argb[index], state.tag_px[index] = packed, px
		local tag = false
		if packed >= 0 then
			local alpha = math_floor(packed / 16777216)
			local red = math_floor(packed / 65536) % 256
			local green = math_floor(packed / 256) % 256
			tag = "color(" .. red .. "," .. green .. "," .. packed % 256
			tag = tag .. (alpha < 255 and ("," .. alpha .. ")") or ")")
		end
		if px > 0 then
			tag = (tag and (tag .. ";") or "") .. "size(" .. px .. ")"
		end
		state.tag[index] = tag and ("{#" .. tag .. "}")
	end
	return state.tag[index] or nil
end

---@param state TextState
---@param index integer
---@param raw string
---@param tag string
---@return string
local function retag(state, index, raw, tag)
	if state.retag_raw[index] ~= raw or state.retag_tag[index] ~= tag then
		state.retag_raw[index], state.retag_tag[index] = raw, tag
		state.retag_str[index] = raw:find(RESET_TAG, 1, true) and raw:gsub("{#reset%(%)}", RESET_TAG .. tag) or raw
	end
	return state.retag_str[index]
end

---@param plan TextPlan
---@param state TextState
---@param values table
---@param style table?
---@param patch table?
---@param basis number?
---@return string?
local function compose_text(plan, state, values, style, patch, basis)
	local buffer = _segment_buffer
	local count = 0

	local separator
	for position = 1, plan.count do
		local segment = plan[position]
		local raw = values[segment.value]
		if raw ~= nil and raw ~= "" and not segment_hidden(segment, raw, values) then
			if type(raw) == "number" then
				raw = format_number(state, segment, raw, style, patch)
			else
				raw = segment_string(segment, raw)
			end
			if separator then
				count = count + 1
				buffer[count] = separator
			end
			separator = segment.separator
			local tag = segment.tagged and segment_tag(state, segment, values, style, basis) or nil
			if tag then
				count = count + 1
				buffer[count] = tag
				raw = retag(state, segment.index, raw, tag)
			end
			if segment.prefix then
				count = count + 1
				buffer[count] = segment.prefix
			end
			count = count + 1
			buffer[count] = raw
			if segment.suffix then
				count = count + 1
				buffer[count] = segment.suffix
			end
			if tag then
				count = count + 1
				buffer[count] = RESET_TAG
			end
		end
	end
	if count == 0 then
		return nil
	end
	return (count == 1) and buffer[1] or table_concat(buffer, "", 1, count)
end

---@param node Node
---@param values table
---@param patch table?
function Text.compose(node, values, patch)
	local state = _states[node]
	if not state then
		state = new_state()
		_states[node] = state
	end
	local plan = state.plan

	if not plan or state.values ~= values or mod.hud_studio_editor_active == true then
		plan = build_plan(node.values or EMPTY, node.style, node.callbacks and node.callbacks.value or EMPTY)
		state.plan = plan
	end
	state.values = values
	state.plain = nil
	state.text = compose_text(plan, state, values, node.style, patch, state.basis)
end

---@param node Node
---@return number[]? color
function Text.preview_color(node)
	local state = _states[node]
	local values, style = state and state.values, node.style
	return (values and Color.rgba(values.color)) or (style and style.color) or nil
end

---@param node Node
---@param slot integer
---@return string? text
---@return boolean hidden  the segment had a value but was not drawn
---@return number[]? color  its colour binding's last result
function Text.segment_preview(node, slot)
	local state = _states[node]
	local plan, values = state and state.plan, state and state.values
	if not (plan and values) then
		return nil, false
	end
	for position = 1, plan.count do
		local segment = plan[position]
		if segment.index == slot then
			local raw = values[segment.value]
			if raw == nil or raw == "" then
				return nil, false
			end
			local hidden = segment_hidden(segment, raw, values)
			local color = segment.color_value and Color.rgba(values[segment.color_value]) or nil
			if type(raw) == "number" then
				return string_format(DECIMAL_FMT[segment_decimals(segment, node.style)], raw), hidden, color
			end
			return segment_string(segment, raw), hidden, color
		end
	end
	return nil, false
end

---@param node Node
---@return string?
function Text.chain_preview(node)
	local state = _states[node]
	local text = state and state.text
	return text and strip_tags(text) or nil
end

---@param text string
---@param state TextState?
---@return string
local function shadow_text(text, state)
	if state and state.shadow_source == text then
		return state.shadow_text
	end
	local plain = text:find("{#color", 1, true) and (text:gsub("{#color%b()}", "")) or text
	if state then
		state.shadow_source, state.shadow_text = text, plain
	end
	return plain
end

---@param ui_renderer table
---@param x number
---@param y number
---@param z number
---@param scale number
---@param values table
---@param style table?
---@param block_name string?  owning block's name, used to namespace a localized key
---@param node table?  the node being drawn; keys its composed string and the backing memo
function Text.draw(ui_renderer, x, y, z, scale, values, style, block_name, node)
	local color = Color.rgba(values.color) or (style and style.color) or DEFAULT_COLOR
	if color[1] <= 0 then
		return
	end
	local timing = text_stats.timing

	local clock = text_stats.clock
	local t_start = timing and clock() or 0

	local state = node and _states[node]
	local plan, text
	if state and state.values == values then
		plan, text = state.plan, state.text
	else
		state = nil
		plan = build_plan(values, style, nil)
		text = compose_text(plan, _scratch_state, values, style, nil, nil)
	end

	if text == nil then
		return
	end

	local font = (style and style.font_type) or DEFAULT_FONT
	if SimpleAssets.is_ref(font) then

		font = SimpleAssets.font(font) or DEFAULT_FONT
	end

	local render_scale = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.scale) or 1

	local authored_size = tonumber(values.font_size)
	if authored_size ~= authored_size then

		authored_size = nil
	end
	authored_size = authored_size or tonumber(style and style.font_size) or DEFAULT_FONT_SIZE
	if authored_size > FONT_SIZE_MAX then
		authored_size = FONT_SIZE_MAX
	end
	local design_font_size = authored_size * scale

	local size = values.size or (style and style.size)
	local box_w = (size and size[1]) or BOX_W
	local box_h = (size and size[2]) or BOX_H

	local shadow_on = values.shadow
	if shadow_on == nil then
		shadow_on = style and style.shadow
	end
	local shadow_color = shadow_on and Text.shadow_color(color, style) or nil
	DRAW_OPTIONS.shadow = (shadow_on and not shadow_color) and true or nil

	local align = values.align or (style and style.align)
	local gui_align = GUI_ALIGN[align] or GUI_ALIGN[DEFAULT_ALIGN]

	DRAW_OPTIONS.horizontal_alignment = gui_align.horizontal_alignment
	DRAW_OPTIONS.vertical_alignment = gui_align.vertical_alignment

	local font_size = design_font_size * render_scale
	local t_fit = timing and clock() or 0
	local fit_missed = false
	if values.shrink_to_fit or (style and style.shrink_to_fit) then
		if timing then
			text_stats.fits = text_stats.fits + 1
		end

		local fit_text = text
		if plan.tagged then
			fit_text = state and state.plain or strip_tags(text)
			if state then
				state.plain = fit_text
			end
		end
		local max_w = box_w * scale
		local fitted
		local sized_factor = 1
		if
			state
			and state.fit_text == fit_text
			and state.fit_size == design_font_size
			and state.fit_font == font
			and state.fit_w == max_w
			and state.fit_scale == render_scale
			and state.fit_plan == plan
		then
			fitted, sized_factor = state.fitted, state.sized_factor
		else
			if render_scale ~= _fit_cache_scale then
				_fit_cache, _fit_cache_count, _fit_cache_scale = {}, 0, render_scale
			end
			local key = fit_text .. "\0" .. design_font_size .. "\0" .. font .. "\0" .. max_w
			fitted = _fit_cache[key]
			if not fitted then
				fit_missed = true

				local ok, size_fit =
					pcall(UIRenderer.scaled_font_size_by_width, ui_renderer, fit_text, font, design_font_size, max_w)
				if ok and type(size_fit) == "number" then
					local pad = (SHRINK_TO_FIT_PAD[font] or SHRINK_TO_FIT_PAD_DEFAULT)
						* size_fit
						/ SHRINK_TO_FIT_PAD_REF

					local budget = max_w - pad
					if budget < 1 then
						budget = 1
					end
					ok, size_fit =
						pcall(UIRenderer.scaled_font_size_by_width, ui_renderer, fit_text, font, size_fit, budget)
				end
				fitted = (ok and type(size_fit) == "number") and size_fit or design_font_size
				if _fit_cache_count >= FIT_CACHE_MAX then
					_fit_cache, _fit_cache_count = {}, 0
				end
				_fit_cache[key] = fitted
				_fit_cache_count = _fit_cache_count + 1
			end

			if plan.sized then
				local basis = fitted * render_scale
				local sized_text = compose_text(plan, state or _scratch_state, values, style, nil, basis)
				local ok, width = pcall(UIRenderer.text_size, ui_renderer, sized_text, font, basis)
				if ok and type(width) == "number" then
					width = width * to_design_scale(ui_renderer)
					local pad = (SHRINK_TO_FIT_PAD[font] or SHRINK_TO_FIT_PAD_DEFAULT) * fitted / SHRINK_TO_FIT_PAD_REF
					local budget = max_w - pad
					if budget < 1 then
						budget = 1
					end
					if width > budget then
						sized_factor = budget / width
					end
				end
			end
			if state then
				state.fit_text, state.fit_size, state.fit_font = fit_text, design_font_size, font
				state.fit_w, state.fit_scale, state.fitted = max_w, render_scale, fitted
				state.fit_plan, state.sized_factor = plan, sized_factor
			end
		end
		font_size = fitted * render_scale * sized_factor
	end

	if plan.sized then
		if not state then
			text = compose_text(plan, _scratch_state, values, style, nil, font_size)
		elseif state.basis ~= font_size then
			state.basis = font_size
			text = compose_text(plan, state, values, style, nil, font_size)
			state.text = text
		end
	end
	local t_engine = timing and clock() or 0

	local draw_x, draw_y = x, y
	if not size then
		if DRAW_OPTIONS.horizontal_alignment == Gui.HorizontalAlignCenter then
			draw_x = x - box_w * scale * 0.5
		elseif DRAW_OPTIONS.horizontal_alignment == Gui.HorizontalAlignRight then
			draw_x = x - box_w * scale
		end
		if DRAW_OPTIONS.vertical_alignment == Gui.VerticalAlignCenter then
			draw_y = y - box_h * scale * 0.5
		elseif DRAW_OPTIONS.vertical_alignment == Gui.VerticalAlignBottom then
			draw_y = y - box_h * scale
		end
	end

	local foot_w = (size and box_w or EXTENT_W) * scale
	local foot_h = (size and box_h or math_ceil(authored_size)) * scale
	local transform = resolve_transform(values, style, x + foot_w * 0.5, y + foot_h * 0.5)

	local backing_color = Color.rgba(values.backing_color) or (style and style.backing_color)
	local text_z = z
	if backing_color and backing_color[1] > BACKING_MIN_ALPHA then
		draw_backing(
			ui_renderer,
			node,
			text,
			font,
			font_size,
			draw_x,
			draw_y,
			z,
			box_w * scale,
			box_h * scale,
			gui_align,
			backing_color,
			transform
		)
		text_z = z + 1
	end
	if shadow_color then
		text_z = text_z + 1
	end

	draw_stats.quads = draw_stats.quads + 1
	if transform then
		local render_scale = ui_renderer.scale or 1
		GuiDirect.text_3d(
			ui_renderer,
			text,
			font_size,
			font,
			transform_matrix(ui_renderer, transform, draw_x, draw_y),
			text_z,
			Vector2(box_w * scale * render_scale, box_h * scale * render_scale),
			color
		)
	else
		GuiDirect.text(
			ui_renderer,
			text,
			font_size,
			font,
			Pixel.snap(draw_x),
			Pixel.snap(draw_y),
			text_z,
			box_w * scale,
			box_h * scale,
			color,
			DRAW_OPTIONS,
			node,
			shadow_color,
			shadow_color and shadow_text(text, state)
		)
	end

	if timing then
		local t_end = clock()
		local s = text_stats
		s.prep = s.prep + (t_fit - t_start)
		s.fit = s.fit + (t_engine - t_fit)
		s.engine = s.engine + (t_end - t_engine)
		s.draws = s.draws + 1
		s.chars = s.chars + #text
		if shadow_on then
			s.shadowed = s.shadowed + 1
		end
		if fit_missed then
			s.fit_misses = s.fit_misses + 1
		end
		if node then
			local per = s.nodes[node]
			if not per then
				per = {
					block_name = block_name,
					seconds = 0,
					changes = 0,
					fit_misses = 0,
				}
				s.nodes[node] = per
			end
			per.seconds = per.seconds + (t_end - t_start)
			if per.last ~= text then
				per.changes = per.changes + 1
				per.last = text
			end
			if fit_missed then
				per.fit_misses = per.fit_misses + 1
			end
		end
	end
end

Text.value_segments = MAX_SEGMENTS

Text.segment_max_chars = SEGMENT_MAX_CHARS

---@param node Node
function Text.seed(node)
	node.values.text = "Text"

	node.style.shadow = true
	node.style.size = Text.default_size()
end

---@param node Node
---@return number w, number h
function Text.extent(node)
	local font_size = (node.style and node.style.font_size) or DEFAULT_FONT_SIZE
	return EXTENT_W, math.ceil(font_size)
end

Text.swatch_color = { 255, 230, 230, 230 }

local _swatch_font = nil

function Text.draw_swatch(d, x, y, z, size, color)
	_swatch_font = _swatch_font or mod.dl.fonts.validated("itc_novarese_medium")
	local font_size = size - 2
	d:text_left("T", font_size, x + 4, y, z + 1, font_size, font_size, color, _swatch_font, true)
end

local ALIGN_ROWS = { "top", "center", "bottom" }
local ALIGN_COLUMNS = { "left", "center", "right" }

local ALIGN_LINE_COLOR = { 255, 215, 215, 215 }

local ALIGN_LINE_WIDTHS = { 0.8, 0.5 }
local ALIGN_LINE_H = 2
local ALIGN_LINE_GAP = 2
local ALIGN_CELL_INSET = 2

---@param column integer
---@param row integer
---@return DropdownGridSlotDrawCallback
local function align_slot_draw(column, row)
	return function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
		local d = slot_state.draw
		local inner_x = slot_x + ALIGN_CELL_INSET
		local inner_y = slot_y + ALIGN_CELL_INSET
		local inner_w = slot_w - ALIGN_CELL_INSET * 2
		local inner_h = slot_h - ALIGN_CELL_INSET * 2

		local line_count = #ALIGN_LINE_WIDTHS
		local block_h = line_count * ALIGN_LINE_H + (line_count - 1) * ALIGN_LINE_GAP
		local line_y = inner_y + (inner_h - block_h) * row * 0.5
		for i = 1, line_count do
			local line_w = math.floor(inner_w * ALIGN_LINE_WIDTHS[i])
			local line_x = inner_x + (inner_w - line_w) * column * 0.5
			d:rect(line_x, line_y, slot_z, line_w, ALIGN_LINE_H, ALIGN_LINE_COLOR)
			line_y = line_y + ALIGN_LINE_H + ALIGN_LINE_GAP
		end
	end
end

---@type DropdownGridOption[]?
local _align_options = nil
local function align_options()
	if not _align_options then
		local options = {}
		for row = 1, #ALIGN_ROWS do
			for column = 1, #ALIGN_COLUMNS do
				local value = ALIGN_ROWS[row] .. "_" .. ALIGN_COLUMNS[column]
				options[#options + 1] = {
					value = value,
					text = mod:localize("align_" .. value),
					slot_draw = align_slot_draw(column - 1, row - 1),
				}
			end
		end
		_align_options = options
	end
	return _align_options
end

local ALIGN_ALIASES = { left = "top_left", center = "top_center", right = "top_right" }

local _font_options = nil
local function font_options()
	if _font_options then
		return _font_options
	end
	local font_types = mod.dl.fonts.font_types()
	if not font_types or #font_types == 0 then
		return {}
	end
	local options = {}
	for i = 1, #font_types do
		local name = font_types[i].font_type

		options[i] = { value = name, text = name, font = true }
	end
	_font_options = options
	return options
end

---@param node Node
---@param field string
---@param fixed_set boolean
local function transform_field_active(node, field, fixed_set)
	if fixed_set then
		return true
	end
	local rec = node.callbacks and node.callbacks.value and node.callbacks.value[field]
	return rec ~= nil and rec.kind ~= nil and rec.kind ~= "fixed"
end

---@param node Node
local function has_shadow(node)
	return transform_field_active(node, "shadow", node.style ~= nil and node.style.shadow == true)
end

local function shadow_from_text(node)
	return has_shadow(node) and node.style ~= nil and node.style.shadow_mode == "text"
end

local function shadow_shows_color(node)
	return has_shadow(node) and not (node.style ~= nil and node.style.shadow_mode == "text")
end

local function shadow_is_engine(node)
	return Text.z_extra(node.style) == 0
end

local function shadow_mode_options()
	return {
		{ value = "engine", text = mod:localize("shadow_mode_engine") },
		{ value = "text", text = mod:localize("shadow_mode_text") },
		{ value = "fixed", text = mod:localize("field_mode_fixed") },
	}
end

---@param node Node
local function transformed(node)
	local style = node.style
	return transform_field_active(node, "rotation", (tonumber(style and style.rotation) or 0) ~= 0)
		or transform_field_active(node, "flip", FLIP_SIGNS[style and style.uv] ~= nil)
end

Text.fields = {
	text = { type = "text", label = mod:localize("field_label_text") },

	font_type = {
		type = "enum",
		label = mod:localize("field_label_font_type"),

		enum = { options = font_options, default = DEFAULT_FONT, store = "style", font_file = true },
		tooltip = { id = "field_font_type_tooltip", perf = "none" },
	},
	font_size = {
		type = "number",
		label = mod:localize("field_label_font_size"),
		store = "style",
		number = { min = 4, max = FONT_SIZE_MAX, default = DEFAULT_FONT_SIZE },
		tooltip = { id = "field_font_size_tooltip", perf = "none" },
	},

	backing_color = {
		type = "color",
		label = mod:localize("field_label_backing_color"),
		tooltip = { id = "field_backing_color_tooltip", perf = "low" },
	},
	shadow = {
		type = "bool",
		label = mod:localize("field_label_shadow"),
		tooltip = { id = "field_shadow_tooltip", perf = "low_to_medium" },
	},
	shadow_mode = {
		type = "enum",
		label = mod:localize("field_label_shadow_mode"),
		enum = { options = shadow_mode_options, default = "engine", store = "style" },
		tooltip = { id = "field_shadow_mode_tooltip", perf = "none" },
		visible_when = has_shadow,
		row_fields = { "shadow_lightness", "shadow_opacity" },
		below_fields = { "shadow_color" },
	},
	shadow_lightness = {
		type = "number",
		label = mod:localize("field_label_shadow_lightness"),
		store = "style",
		number = { min = 0, max = 400, step = 5, default = DEFAULT_SHADOW_LIGHTNESS },
		tooltip = { id = "field_shadow_lightness_tooltip", perf = "none" },
		visible_when = shadow_from_text,
		companion = true,
	},
	shadow_opacity = {
		type = "number",
		label = mod:localize("field_label_opacity"),
		store = "style",
		number = { min = 0, max = 100, step = 5, default = DEFAULT_SHADOW_OPACITY },
		tooltip = { id = "field_shadow_opacity_tooltip", perf = "none" },
		visible_when = shadow_from_text,
		companion = true,
	},
	shadow_color = {
		type = "color",
		label = mod:localize("field_label_color"),
		tooltip = { id = "field_shadow_color_tooltip", perf = "none" },
		visible_when = shadow_shows_color,
		disabled_when = shadow_is_engine,
		disabled_id = "field_shadow_color_engine_disabled",
		disabled_value = DEFAULT_SHADOW_COLOR,
		companion = true,
	},
	shrink_to_fit = {
		type = "bool",
		label = mod:localize("field_label_shrink_to_fit"),
		tooltip = { id = "field_shrink_to_fit_tooltip", perf = "low_to_medium" },
	},

	align = {
		type = "enum",
		label = mod:localize("field_label_align"),
		enum = {
			options = align_options,
			default = DEFAULT_ALIGN,
			store = "style",
			dropdown_grid = { columns = 3 },
			aliases = ALIGN_ALIASES,
		},
		tooltip = { id = "field_align_tooltip", perf = "none" },
		disabled_when = transformed,
		disabled_id = "field_align_rotated_disabled",
	},
}

Registry.register(Text)

mod.hud_studio_nodes_text = Text

return Text
