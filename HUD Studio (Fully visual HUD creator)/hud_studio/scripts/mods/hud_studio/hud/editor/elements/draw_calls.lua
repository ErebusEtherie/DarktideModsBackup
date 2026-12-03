
local mod = get_mod("hud_studio")

if mod.hud_studio_draw_calls then
	return mod.hud_studio_draw_calls
end

local UIRenderer = require("scripts/managers/ui/ui_renderer")
local Pixel = mod.dl.pixel
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local GuiDirect = mod:core(mod.hud_studio_gui_direct, "blocks/gui_direct")

---@type { quads: integer }
local draw_stats = mod.hud_studio_draw_stats or { quads = 0 }
mod.hud_studio_draw_stats = draw_stats

local FONT = mod.dl.fonts.validated("arial")
local Gui = rawget(_G, "Gui")
local math_rad = math.rad
local tonumber = tonumber

---@alias TextAlignment "left" | "center" | "right" | "top" | "bottom"

local _v_align = {
	["top"] = Gui and Gui.VerticalAlignTop,
	["center"] = Gui and Gui.VerticalAlignCenter,
	["bottom"] = Gui and Gui.VerticalAlignBottom,
}

local _h_align = {
	["left"] = Gui and Gui.HorizontalAlignLeft,
	["center"] = Gui and Gui.HorizontalAlignCenter,
	["right"] = Gui and Gui.HorizontalAlignRight,
}

local _text_align = {
	["left"] = {
		horizontal_alignment = Gui and Gui.HorizontalAlignLeft,
		vertical_alignment = Gui and Gui.VerticalAlignCenter,
	},
	["center"] = {
		horizontal_alignment = Gui and Gui.HorizontalAlignCenter,
		vertical_alignment = Gui and Gui.VerticalAlignCenter,
	},
	["right"] = {
		horizontal_alignment = Gui and Gui.HorizontalAlignRight,
		vertical_alignment = Gui and Gui.VerticalAlignCenter,
	},
}

local COLOR = {
	OUTLINE = { 255, 73, 73, 73 },
	FIELD_SHADOW = { 255, 60, 60, 60 },
}

local WHITE = { 255, 255, 255, 255 }

local _rotated_size = { 0, 0 }

local _alpha = 1

local _dim = 1
local _faded = { 0, 0, 0, 0 }

local function fade(color)
	local alpha = _alpha * _dim
	if alpha == 1 or not color then
		return color
	end
	_faded[1], _faded[2], _faded[3], _faded[4] = color[1] * alpha, color[2], color[3], color[4]
	return _faded
end

local CARET_TO_LEFT = "content/ui/materials/hud/backgrounds/weapon_frame_arrow"
local ROUNDED_SQUARE = "content/ui/materials/bars/plain_thin_fill"

local Draw = {
	ui_renderer = UIRenderer,
	cx = 0,
	cy = 0,
	t = 0,
	has_cursor = false,
	left_pressed = false,
	left_held = false,
	left_released = false,
	right_pressed = false,
	right_held = false,
	middle_pressed = false,
	pressed_button = nil,
	active_id = nil,
	active_button = nil,
	hot_id = nil,
	hot_z = 0,
	hot_id_prev = nil,
	wheel = 0,
	scroll_id = nil,
	scroll_z = 0,
	scroll_id_prev = nil,
}

Draw.LEFT_PRESSED_ID = "left_pressed"
Draw.LEFT_HELD_ID = "left_held"
Draw.RIGHT_PRESSED_ID = "right_pressed"
Draw.RIGHT_HELD_ID = "right_hold"

function Draw:set_pointer(input_service, t)
	self.t = t
	local cursor = input_service and input_service:get("cursor")
	local inv = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.inverse_scale) or 1

	self.has_cursor = cursor ~= nil
	if cursor then
		self.cx = cursor[1] * inv
		self.cy = cursor[2] * inv
	end
	self.left_pressed = (input_service and input_service:get("left_pressed")) or false
	local left_was_held = self.left_held
	self.left_held = (input_service and input_service:get("left_hold")) or false

	self.left_released = left_was_held and not self.left_held
	self.right_pressed = (input_service and input_service:get("right_pressed")) or false
	self.right_held = (input_service and input_service:get("right_hold")) or false

	self.middle_pressed = (input_service and input_service:get("middle_pressed")) or false
	self.pressed = self.left_pressed or self.right_pressed
	self.held = self.left_held or self.right_held

	self.pressed_button = ((self.left_pressed or self.left_held) and "left")
		or ((self.right_pressed or self.right_held) and "right")
		or nil

	self.hot_id_prev = self.hot_id
	self.hot_id = nil
	self.hot_z = 0

	self.hot_owner_prev = self.hot_owner
	self.hot_owner = nil

	self.hot_ctrl_prev = self.hot_ctrl
	self.hot_ctrl = nil
	self.hot_row_prev = self.hot_row
	self.hot_row = nil

	local axis = input_service and input_service:get("scroll_axis")
	self.wheel = (axis and axis[2]) or 0
	self.scroll_id_prev = self.scroll_id
	self.scroll_id = nil
	self.scroll_z = 0
end

function Draw:in_rect(x, y, w, h)
	return not self.pointer_off
		and self.cx >= x and self.cx <= x + w and self.cy >= y and self.cy <= y + h
end

function Draw:pad_rect_unsafe(rect, hr, vr)
	rect.x = rect.x + hr
	rect.y = rect.y + vr
	rect.w = rect.w - (hr * 2)
	rect.h = rect.h - (vr * 2)
	return rect
end

local _ui_scale = 1
local _hud_scale = 1

function Draw:ui_scale()
	_ui_scale = (self.ui_renderer and self.ui_renderer.scale) or (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.scale) or 1
	return _ui_scale
end

function Draw:hud_scale()
	_hud_scale = _ui_scale * HudScale.pct()

	return _hud_scale
end

---@param alpha number
function Draw:set_alpha(alpha)
	_alpha = alpha
end

---@param dim number
function Draw:set_dim(dim)
	_dim = dim
end

---@return number
function Draw:alpha()
	return _alpha
end

function Draw:rect(x, y, z, w, h, color, rotation)
	draw_stats.quads = draw_stats.quads + 1
	color = fade(color)
	x, y, w, h = Pixel.rect(x, y, w, h)
	rotation = tonumber(rotation) or 0
	if rotation == 0 then
		GuiDirect.rect(self.ui_renderer, x, y, z, w, h, color)
	else
		GuiDirect.rect_rotated(self.ui_renderer, x, y, z, w, h, math_rad(rotation), w * 0.5, h * 0.5, color)
	end
end

local TRIANGLE_POSITION = { 0, 0, 0 }
local TRIANGLE_STYLE = { color = nil, triangle_corners = { { 0, 0 }, { 0, 0 }, { 0, 0 } } }

function Draw:triangle(x1, y1, x2, y2, x3, y3, z, color)
	draw_stats.quads = draw_stats.quads + 1
	local corners = TRIANGLE_STYLE.triangle_corners
	corners[1][1], corners[1][2] = Pixel.snap(x1), Pixel.snap(y1)
	corners[2][1], corners[2][2] = Pixel.snap(x2), Pixel.snap(y2)
	corners[3][1], corners[3][2] = Pixel.snap(x3), Pixel.snap(y3)
	TRIANGLE_POSITION[3] = z
	TRIANGLE_STYLE.color = fade(color)
	UIRenderer.draw_triangle(self.ui_renderer, TRIANGLE_POSITION, nil, TRIANGLE_STYLE)
end

function Draw:circle(x, y, z, w, h, color)
	draw_stats.quads = draw_stats.quads + 32
	x, y, w, h = Pixel.rect(x, y, w, h)
	_rotated_size[1], _rotated_size[2] = w, h
	UIRenderer.draw_circle(self.ui_renderer, Vector3(x + w * 0.5, y + h * 0.5, z), w * 0.5, _rotated_size, fade(color))
end

function Draw:rect_rounded(x, y, z, w, h, color, uv, rotation)
	self:texture(ROUNDED_SQUARE, x, y, z, w, h, color, uv, rotation, true)
end

function Draw:texture(material, x, y, z, w, h, color, uv, rotation, hold_until_ready)
	if not material or (hold_until_ready and not MaterialDeps.ready_to_draw(material)) then
		return
	end

	if CompositeMaterial.is_texture(material) then
		material = CompositeMaterial.drawable(material, self.ui_renderer)
		if not material then
			return
		end
	end

	draw_stats.quads = draw_stats.quads + 1
	x, y, w, h = Pixel.rect(x, y, w, h)
	color = fade(color or WHITE)
	rotation = tonumber(rotation) or 0

	if rotation ~= 0 then
		GuiDirect.bitmap_rotated(self.ui_renderer, material, x, y, z, w, h, math_rad(rotation), w * 0.5, h * 0.5, color, uv)
	elseif uv then
		GuiDirect.bitmap_uv(self.ui_renderer, material, x, y, z, w, h, uv, color)
	else
		GuiDirect.bitmap(self.ui_renderer, material, x, y, z, w, h, color)
	end
end

local shadow_heavy, shadow_light, shadow_size_addition =
	"content/ui/materials/frames/dropshadow_heavy", "content/ui/materials/frames/dropshadow_medium", 6

local _drop_shadows = {
	light = shadow_light,
	heavy = shadow_heavy,
}

function Draw:drop_shadow(x, y, z, w, h, alpha, strength, size_delta)
	strength = strength and (_drop_shadows[strength] or shadow_heavy) or shadow_heavy

	if MaterialDeps.ready_to_draw(strength) then
		size_delta = size_delta or 0
		self:texture(
			strength,
			x - (shadow_size_addition + size_delta),
			y - (shadow_size_addition + size_delta),
			z,
			w + ((shadow_size_addition + size_delta) * 2),
			h + ((shadow_size_addition + size_delta) * 2),
			Color.black(alpha or 80, true)
		)
	end
end

local _gradient_material_v, _gradient_material_h =
	"content/ui/materials/gradients/gradient_vertical", "content/ui/materials/gradients/gradient_horizontal"

local _gradient_map = {
	["up"] = {
		material = _gradient_material_v,
		uv = nil,
	},
	["down"] = {
		material = _gradient_material_v,
		uv = mod.dl.uv.flip_y(),
	},
	["left"] = {
		material = _gradient_material_h,
		uv = nil,
	},
	["right"] = {
		material = _gradient_material_h,
		uv = mod.dl.uv.flip_x(),
	},
}

function Draw:gradient(x, y, z, w, h, direction, color)
	local grad = _gradient_map[direction or "down"] or _gradient_map["down"]
	if MaterialDeps.ready_to_draw(grad.material) then
		self:texture(grad.material, x, y, z, w, h, color or Color.black(150, true), grad.uv)
	end
end

function Draw:caret(x, y, z, is_open, color, size)

	if not MaterialDeps.ready_to_draw(CARET_TO_LEFT) then
		return
	end

	size = size or 7
	local inset = 12.5 - size / 2
	self:texture(
		CARET_TO_LEFT,
		(x or 0) + inset,
		(y or 0) + inset + (is_open and 0 or -1),
		z or 1,
		size,
		size,
		color or WHITE,
		mod.dl.uv.flip_x(),
		is_open and -90 or 0
	)
end

local function draw_text(ui_renderer, text, size, x, y, z, w, h, color, font_type, align, shadow, custom_align)

	local opts
	if not custom_align then
		opts = _text_align[align or "left"] or _text_align["left"]
	else
		opts = {
			vertical_alignment = _v_align[custom_align[1] or "center"] or _v_align["center"],
			horizontal_alignment = _h_align[custom_align[2] or "left"] or _h_align["left"],
		}
	end
	opts.shadow = shadow and true or nil

	GuiDirect.text(
		ui_renderer,
		tostring(text),
		size * _ui_scale,
		font_type or FONT,
		Pixel.snap(x),
		Pixel.snap(y),
		z,
		w,
		h,
		fade(color),
		opts
	)
end

local _fit_cache = {}
local _fit_cache_count = 0
local _fit_cache_scale = nil
local FIT_CACHE_MAX = 2048

function Draw:fit_text_size(text, size, font_type, max_w)
	text = tostring(text or "")
	if text == "" or not max_w or max_w <= 0 then
		return size
	end
	local scale = self:ui_scale()
	if scale ~= _fit_cache_scale then
		_fit_cache, _fit_cache_count, _fit_cache_scale = {}, 0, scale
	end
	local font = font_type or FONT
	local key = text .. "|" .. tostring(size) .. "|" .. tostring(font) .. "|" .. tostring(max_w)
	local cached = _fit_cache[key]
	if cached then
		return cached
	end

	local lines = 1
	for _ in text:gmatch("\n") do
		lines = lines + 1
	end
	local fitted = size
	while fitted > 1 do
		local ok, rows = pcall(UIRenderer.word_wrap, self.ui_renderer, text, font, fitted * scale, max_w)
		if not ok or type(rows) ~= "table" then
			return size
		end
		if #rows <= lines then
			break
		end
		fitted = math.max(fitted - 1, 1)
	end
	if _fit_cache_count >= FIT_CACHE_MAX then
		_fit_cache, _fit_cache_count = {}, 0
	end
	_fit_cache[key] = fitted
	_fit_cache_count = _fit_cache_count + 1
	return fitted
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
---@param align TextAlignment[]
function Draw:text(text, size, x, y, z, w, h, color, font_type, shadow, align)
	draw_text(self.ui_renderer, text, size, x, y, z, w, h, color, font_type, "left", shadow, align)
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
function Draw:text_left(text, size, x, y, z, w, h, color, font_type, shadow)
	draw_text(self.ui_renderer, text, size, x, y, z, w, h, color, font_type, "left", shadow)
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
function Draw:text_center(text, size, x, y, z, w, h, color, font_type, shadow)
	draw_text(self.ui_renderer, text, size, x, y, z, w, h, color, font_type, "center", shadow)
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
function Draw:text_right(text, size, x, y, z, w, h, color, font_type, shadow)
	draw_text(self.ui_renderer, text, size, x, y, z, w, h, color, font_type, "right", shadow)
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
---@param pad number?
function Draw:text_left_fit(text, size, x, y, z, w, h, color, font_type, shadow, pad)
	local fit = self:fit_text_size(text, size, font_type, w - (pad or 0))
	draw_text(self.ui_renderer, text, fit, x, y, z, w, h, color, font_type, "left", shadow)
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
---@param pad number?
function Draw:text_center_fit(text, size, x, y, z, w, h, color, font_type, shadow, pad)
	local fit = self:fit_text_size(text, size, font_type, w - (pad or 0))
	draw_text(self.ui_renderer, text, fit, x, y, z, w, h, color, font_type, "center", shadow)
end

---@param text string
---@param size number
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param color argb_table?
---@param font_type FS_Font?
---@param shadow boolean?
---@param pad number?
function Draw:text_right_fit(text, size, x, y, z, w, h, color, font_type, shadow, pad)
	local fit = self:fit_text_size(text, size, font_type, w - (pad or 0))
	draw_text(self.ui_renderer, text, fit, x, y, z, w, h, color, font_type, "right", shadow)
end

local DrawOutlineStyle = {
	thin = "thin",
	dashed = "dashed",
	round = "round",
	thick = "thick",
}

local DrawOutlineStyleDefault = DrawOutlineStyle.thin

local DrawOutlineMaterials = {
	[DrawOutlineStyle.thin] = "content/ui/materials/frames/frame_tile_1px",
	[DrawOutlineStyle.thick] = "content/ui/materials/frames/line_light",
	[DrawOutlineStyle.round] = "content/ui/materials/bars/plain_thin_line",
	[DrawOutlineStyle.dashed] = "content/ui/materials/frames/line_thin_dashed_animated",
}

local DrawOutlineMaterialDefault = DrawOutlineMaterials["thin"]

function Draw:outline(x, y, z, w, h, color, style, uv)
	self:texture(
		DrawOutlineMaterials[style or DrawOutlineStyleDefault] or DrawOutlineMaterialDefault,
		x or 0,
		y or 0,
		z or 0,
		w,
		h,
		color or COLOR.OUTLINE,
		uv,
		nil,
		true
	)
end

function Draw:outline_edges(x0, y0, x1, y1, z, color, style)
	self:outline(x0, y0, z, x1 - x0, y1 - y0, color, style)
end

local DrawCalls = {}

local _bound = setmetatable({}, { __mode = "k" })

function DrawCalls.bind(ui_renderer)
	local d = _bound[ui_renderer]
	if not d then
		d = setmetatable({ ui_renderer = ui_renderer }, { __index = Draw })
		_bound[ui_renderer] = d
	end
	return d
end

function DrawCalls.setup(ui_renderer)
	local d = DrawCalls.bind(ui_renderer)
	d:ui_scale()
	d:hud_scale()
	return d
end

mod.hud_studio_draw_calls = DrawCalls

return DrawCalls
