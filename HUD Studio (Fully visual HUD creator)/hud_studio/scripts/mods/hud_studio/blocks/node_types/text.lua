---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.nodes_text then
	return mod.nodes_text
end

local Registry = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Pixel = mod:core(mod.hud_studio_pixel, "blocks/pixel")
local Color = mod:core(mod.hud_studio_color, "blocks/color")

local UIRenderer = require("scripts/managers/ui/ui_renderer")
local Vector3 = Vector3
local Vector2 = Vector2

local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")

local DEFAULT_FONT = "proxima_nova_bold"
local DEFAULT_FONT_SIZE = 22
local DEFAULT_COLOR = { 255, 255, 255, 255 }

local BOX_W = 1000
local BOX_H = 100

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

---@class TextFields : EditorDoc
---@field visible boolean
---@field offset number[]
---@field text string|number
---@field color number[]
---@field font_size number
---@field size number[]
---@field shadow boolean
---@field align string

---@class TextNode : NodeType
local Text = {
	id = "text",
	label = "Text",
	bindable = { "visible", "offset", "text", "color", "font_size", "size", "shadow", "shrink_to_fit", "align" },

	value_editor = { kind = "text", modes = { "fixed", "localized" } },

	style_knobs = { "visible", "offset", "size", "color", "font_type", "font_size", "shadow", "shrink_to_fit", "align" },
	callbacks = {

		value = {
			fields = { "visible", "offset", "size", "text", "color", "font_size", "shadow", "shrink_to_fit", "align" },
			scope = { "sources", "my", "state", "block", "t", "dt" },
		},
		style = { scope = { "sources", "my", "value", "state", "block", "t", "dt" } },
	},
}

function Text.default_size()
	return {
		100,
		26,
	}
end

local MAX_SEGMENTS = 10

local SEGMENTS = {}
for i = 1, MAX_SEGMENTS do
	local suffix = (i == 1) and "" or tostring(i)
	SEGMENTS[i] = {
		value = "text" .. suffix,
		loc = "loc_id" .. suffix,
		mode = "mode" .. suffix,
		decimals = "decimals" .. suffix,
	}
end

local DECIMAL_FMT = {}
for decimal_places = 0, 5 do
	DECIMAL_FMT[decimal_places] = "%." .. decimal_places .. "f"
end

local _segment_buffer = {}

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

---@param segment table         one SEGMENTS entry (precomputed slot names)
---@param values table
---@param block_name string?
---@param style table?          the node's static style, holding the per-segment decimals knobs
---@return string?
local function resolve_segment(segment, values, block_name, style)
	local raw

	raw = values[segment.value]

	if raw == nil then
		return nil
	end
	if type(raw) == "number" then

		local decimals = math.clamp(math.floor(tonumber(style and style[segment.decimals]) or 0), 0, 5)
		return string.format(DECIMAL_FMT[decimals], raw)
	end
	return tostring(raw)
end

---@param ui_renderer table
---@param x number
---@param y number
---@param z number
---@param scale number
---@param values table
---@param style table?
---@param block_name string?  owning block's name, used to namespace a localized key
function Text.draw(ui_renderer, x, y, z, scale, values, style, block_name)
	local color = Color.rgba(values.color) or (style and style.color) or DEFAULT_COLOR
	if color[1] <= 0 then
		return
	end

	local text
	if values.value_mode == "chain" then
		local count = 0
		for i = 1, MAX_SEGMENTS do
			local part = resolve_segment(SEGMENTS[i], values, block_name, style)
			if part ~= nil and part ~= "" then
				count = count + 1
				_segment_buffer[count] = part
			end
		end
		if count == 0 then
			return
		end
		text = (count == 1) and _segment_buffer[1] or table.concat(_segment_buffer, "", 1, count)
	else
		text = resolve_segment(SEGMENTS[1], values, block_name, style)
		if text == nil then
			return
		end
	end

	local font = (style and style.font_type) or DEFAULT_FONT

	local render_scale = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.scale) or 1

	local design_font_size = (tonumber(values.font_size) or (style and style.font_size) or DEFAULT_FONT_SIZE) * scale

	local size = values.size or (style and style.size)
	local box_w = (size and size[1]) or BOX_W
	local box_h = (size and size[2]) or BOX_H

	local shadow_on = values.shadow
	if shadow_on == nil then
		shadow_on = style and style.shadow
	end
	DRAW_OPTIONS.shadow = shadow_on and true or nil

	local align = values.align or (style and style.align)
	local gui_align = GUI_ALIGN[align] or GUI_ALIGN[DEFAULT_ALIGN]

	DRAW_OPTIONS.horizontal_alignment = gui_align.horizontal_alignment
	DRAW_OPTIONS.vertical_alignment = gui_align.vertical_alignment

	local font_size = design_font_size * render_scale
	if values.shrink_to_fit or (style and style.shrink_to_fit) then
		local max_w = box_w * scale
		if render_scale ~= _fit_cache_scale then
			_fit_cache, _fit_cache_count, _fit_cache_scale = {}, 0, render_scale
		end
		local key = text .. "\0" .. design_font_size .. "\0" .. font .. "\0" .. max_w
		local fitted = _fit_cache[key]
		if not fitted then

			local ok, size_fit =
				pcall(UIRenderer.scaled_font_size_by_width, ui_renderer, text, font, design_font_size, max_w)
			if ok and type(size_fit) == "number" then
				local pad = (SHRINK_TO_FIT_PAD[font] or SHRINK_TO_FIT_PAD_DEFAULT) * size_fit / SHRINK_TO_FIT_PAD_REF

				local budget = max_w - pad
				if budget < 1 then
					budget = 1
				end
				ok, size_fit = pcall(UIRenderer.scaled_font_size_by_width, ui_renderer, text, font, size_fit, budget)
			end
			fitted = (ok and type(size_fit) == "number") and size_fit or design_font_size
			if _fit_cache_count >= FIT_CACHE_MAX then
				_fit_cache, _fit_cache_count = {}, 0
			end
			_fit_cache[key] = fitted
			_fit_cache_count = _fit_cache_count + 1
		end
		font_size = fitted * render_scale
	end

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

	UIRenderer.draw_text(
		ui_renderer,
		tostring(text),
		font_size,
		font,
		Vector3(Pixel.snap(draw_x), Pixel.snap(draw_y), z),
		Vector2(box_w * scale, box_h * scale),
		color,
		DRAW_OPTIONS
	)
end

Registry.register(Text)

mod.nodes_text = Text

return Text
