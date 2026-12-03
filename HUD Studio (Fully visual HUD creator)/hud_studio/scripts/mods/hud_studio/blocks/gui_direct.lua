---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_gui_direct then
	return mod.hud_studio_gui_direct
end

local Color, Vector2, Vector3 = Color, Vector2, Vector3
local Gui = rawget(_G, "Gui")
local Gui2 = rawget(_G, "Gui2")
local GuiMaterialFlag = rawget(_G, "GuiMaterialFlag")
local UIFonts = require("scripts/managers/ui/ui_fonts")
local bit_or = bit.bor
local max, floor = math.max, math.floor
local gui_rect_3d = Gui.rect_3d
local gui_slug_text_3d = Gui.slug_text_3d
local gui2_rect = Gui2.rect
local gui2_bitmap = Gui2.bitmap
local gui2_bitmap_uv = Gui2.bitmap_uv
local gui2_bitmap_3d = Gui2.bitmap_3d
local gui2_slug_text = Gui2.slug_text
local gui2_update_slug_text = Gui2.update_slug_text
local select = select
local pairs = pairs
local type = type

---@class GuiDirect
local GuiDirect = {}

---@class PassSettings
---@field renderer table?
---@field settings table?
---@field start_layer number?
---@field scale number?
---@field gui userdata
---@field layer number            start_layer or 0
---@field render_pass string?     hdr-suffixed, for rects and bitmaps
---@field text_pass string?       the base pass; text takes no hdr suffix
---@field snap boolean
---@field intensity number
---@field material_flags integer? for a string material
---@field text_material_flags integer
---@field text_flags_add integer  Gui.RenderPass when the renderer draws to a render pass
local _pass = { layer = 0, snap = false, intensity = 1, text_material_flags = 0, text_flags_add = 0 }

local function material_flags(ui_renderer, render_settings, flags)
	if render_settings and render_settings.material_flags then
		flags = flags and bit_or(flags, render_settings.material_flags) or render_settings.material_flags
	end
	if ui_renderer.render_pass_flag then
		flags = bit_or(flags or 0, GuiMaterialFlag.GUI_RENDER_PASS_LAYER)
	end
	return flags
end

---@return PassSettings
local function pass_of(ui_renderer)
	local render_settings = ui_renderer.render_settings
	local start_layer = render_settings and render_settings.start_layer
	local scale = ui_renderer.scale
	local pass = _pass
	if
		pass.renderer == ui_renderer
		and pass.settings == render_settings
		and pass.start_layer == start_layer
		and pass.scale == scale
	then
		return pass
	end

	pass.renderer, pass.settings, pass.start_layer, pass.scale = ui_renderer, render_settings, start_layer, scale
	pass.gui = ui_renderer.gui
	pass.layer = start_layer or 0
	local base = ui_renderer.base_render_pass
	pass.text_pass = base
	pass.render_pass = (base and render_settings and render_settings.hdr) and (base .. "_hdr") or base
	pass.snap = (render_settings and render_settings.snap_pixel_positions or false) and scale >= 1
	pass.intensity = render_settings and render_settings.color_intensity_multiplier or 1
	pass.material_flags = material_flags(ui_renderer, render_settings, nil)
	pass.text_material_flags = material_flags(ui_renderer, render_settings, 0)
	pass.text_flags_add = ui_renderer.render_pass_flag and Gui.RenderPass or 0
	return pass
end

local _rect_options = {}
local _bitmap_options = {}
local _bitmap_3d_options = {}

---@param pass PassSettings
local function tint(color, pass)
	if not color then
		return nil
	end
	local settings = pass.settings
	local alpha = settings and settings.alpha_multiplier or 1
	local intensity = pass.intensity
	return Color(color[1] * alpha, color[2] * intensity, color[3] * intensity, color[4] * intensity)
end

local function scaled(value, scale)
	local result = value * scale
	if value > 0 and result < 1 then
		return 1
	end
	return result
end

---@param color argb_table
function GuiDirect.rect(ui_renderer, x, y, z, w, h, color)
	local pass = pass_of(ui_renderer)
	local scale = pass.scale
	local options = _rect_options
	options.color = tint(color, pass)
	options.render_pass = pass.render_pass
	options.snap_pixel_positions = pass.snap
	gui2_rect(pass.gui, Vector3(x * scale, y * scale, z + pass.layer), Vector3(w * scale, h * scale, 0), options)
end

function GuiDirect.rect_rotated(ui_renderer, x, y, z, w, h, angle, pivot_x, pivot_y, color)
	local pass = pass_of(ui_renderer)
	local scale = pass.scale
	local tm = Rotation2D(Vector3.zero(), angle, Vector2(scaled(pivot_x, scale), scaled(pivot_y, scale)))
	local translation = Matrix4x4.translation(tm)
	local origin_x, origin_y = scaled(x, scale), scaled(y, scale)
	if pass.snap then
		origin_x, origin_y = floor(origin_x + 0.5), floor(origin_y + 0.5)
	end
	translation.x = translation.x + origin_x
	translation.z = translation.z + origin_y
	Matrix4x4.set_translation(tm, translation)
	gui_rect_3d(
		pass.gui,
		tm,
		Vector3.zero(),
		z + pass.layer,
		Vector3(scaled(w, scale), scaled(h, scale), 0),
		tint(color, pass)
	)
end

---@param pass PassSettings
local function bitmap_options(pass, color)
	local options = _bitmap_options
	options.color = tint(color, pass)
	options.render_pass = pass.render_pass
	options.snap_pixel_positions = pass.snap
	return options
end

---@param material string|userdata
function GuiDirect.bitmap(ui_renderer, material, x, y, z, w, h, color)
	local pass = pass_of(ui_renderer)
	local scale = pass.scale
	gui2_bitmap(
		pass.gui,
		material,
		type(material) == "string" and pass.material_flags or 0,
		Vector3(x * scale, y * scale, z + pass.layer),
		Vector3(w * scale, h * scale, 0),
		bitmap_options(pass, color)
	)
end

---@param material string|userdata
function GuiDirect.bitmap_uv(ui_renderer, material, x, y, z, w, h, uvs, color)
	local pass = pass_of(ui_renderer)
	local scale = pass.scale
	local uv00, uv11 = uvs[1], uvs[2]
	gui2_bitmap_uv(
		pass.gui,
		material,
		type(material) == "string" and pass.material_flags or 0,
		Vector2(uv00[1], uv00[2]),
		Vector2(uv11[1], uv11[2]),
		Vector3(x * scale, y * scale, z + pass.layer),
		Vector3(w * scale, h * scale, 0),
		bitmap_options(pass, color)
	)
end

---@param material string|userdata
function GuiDirect.bitmap_rotated(ui_renderer, material, x, y, z, w, h, angle, pivot_x, pivot_y, color, uvs)
	local pass = pass_of(ui_renderer)
	local scale = pass.scale
	local tm = Rotation2D(Vector3.zero(), angle, Vector2(scaled(pivot_x, scale), scaled(pivot_y, scale)))
	tm = Rotation2D.translate(tm, Vector3(x, y, z), scale)

	local options = _bitmap_3d_options
	options.color = tint(color, pass)
	if uvs then
		options.uv00 = Vector2(uvs[1][1], uvs[1][2])
		options.uv11 = Vector2(uvs[2][1], uvs[2][2])
	else
		options.uv00, options.uv11 = nil, nil
	end
	options.render_pass = pass.render_pass
	options.position_offset = nil
	options.size = Vector3(scaled(w, scale), scaled(h, scale), 0)
	options.snap_pixel_positions = pass.snap

	gui2_bitmap_3d(
		pass.gui,
		material,
		type(material) == "string" and pass.material_flags,
		tm,
		pass.layer + max(z, 1),
		options
	)
end

GuiDirect.retain_text = not mod:get("debug") and true or false

---@class RetainedText
---@field id any        the engine's retained id
---@field gui userdata  the gui_retained it lives on
---@field renderer table the renderer it was drawn through; says whether gui is still alive
---@field frame integer the sweep frame it was last drawn in
---@field inputs table  the submitted values, compared field by field

---@type table<any, RetainedText>
local _retained = {}
local _retained_frame = 0

local _logged_destroy_failures = {}

local function renderer_alive(renderer)
	local ui_manager = Managers.ui
	local data = ui_manager and ui_manager._renderers[renderer.name]
	return data ~= nil and data.renderer == renderer
end

---@param record RetainedText
local function destroy_retained(record)
	if not renderer_alive(record.renderer) then
		return
	end
	local ok, err = pcall(Gui.destroy_text, record.gui, record.id)
	if not ok and not _logged_destroy_failures[err] then
		_logged_destroy_failures[err] = true
		mod.dl.log.info("gui_direct: retained text destroy failed: %s", tostring(err))
	end
end

function GuiDirect.sweep_retained()
	local frame = _retained_frame
	for key, record in pairs(_retained) do
		if record.frame ~= frame then
			destroy_retained(record)
			_retained[key] = nil
		end
	end
	_retained_frame = frame + 1
end

function GuiDirect.clear_retained()
	for _, record in pairs(_retained) do
		destroy_retained(record)
	end
	_retained = {}
end

local function same_inputs(inputs, ...)
	for i = 1, select("#", ...) do
		if inputs[i] ~= select(i, ...) then
			return false
		end
	end
	return true
end

local function store_inputs(inputs, ...)
	for i = 1, select("#", ...) do
		inputs[i] = select(i, ...)
	end
end

local function retained_text(ui_renderer, key, pass, text, font_path, font_size, x, y, z, w, h, color, options)
	local gui = ui_renderer.gui_retained
	if not gui or mod.hud_studio_editor_active then
		return false
	end
	local record = _retained[key]
	if record and (record.renderer ~= ui_renderer or record.gui ~= gui) then

		destroy_retained(record)
		_retained[key] = nil
		record = nil
	end

	if record and record.frame == _retained_frame then
		return false
	end

	local alpha = pass.settings and pass.settings.alpha_multiplier or 1
	local intensity = pass.intensity
	local a, r, g, b = color[1] * alpha, color[2] * intensity, color[3] * intensity, color[4] * intensity

	if a < 1 or text == "" then
		return true, false
	end
	local px, py, pz, sw, sh =
		scaled(x, pass.scale), scaled(y, pass.scale), z + pass.layer, scaled(w, pass.scale), scaled(h, pass.scale)
	if
		record
		and same_inputs(
			record.inputs,
			text,
			font_path,
			font_size,
			px,
			py,
			pz,
			sw,
			sh,
			a,
			r,
			g,
			b,
			options.shadow,
			options.horizontal_alignment,
			options.vertical_alignment,
			options.flags,
			options.material_flags,
			options.render_pass,
			options.snap_pixel_positions
		)
	then
		record.frame = _retained_frame
		return true, true
	end

	options.color = Color(a, r, g, b)
	local position, size = Vector3(px, py, pz), Vector3(sw, sh, 0)
	if record then

		record.id = gui2_update_slug_text(gui, record.id, text, font_path, font_size, position, size, options)
			or record.id
	else
		record = { gui = gui, renderer = ui_renderer, inputs = {} }
		record.id = gui2_slug_text(gui, text, font_path, font_size, position, size, options)
		_retained[key] = record
	end
	record.frame = _retained_frame
	store_inputs(
		record.inputs,
		text,
		font_path,
		font_size,
		px,
		py,
		pz,
		sw,
		sh,
		a,
		r,
		g,
		b,
		options.shadow,
		options.horizontal_alignment,
		options.vertical_alignment,
		options.flags,
		options.material_flags,
		options.render_pass,
		options.snap_pixel_positions
	)
	return true, false
end

local SHADOW_OFFSET_X, SHADOW_OFFSET_Y = 0.05, 0.025
local _shadow_layers = setmetatable({}, { __mode = "k" })

local function retained_shadow(
	ui_renderer,
	key,
	unchanged,
	pass,
	text,
	font_path,
	font_size,
	x,
	y,
	z,
	w,
	h,
	color,
	options
)
	local layer = _shadow_layers[key]
	if not layer then
		layer = {}
		_shadow_layers[key] = layer
	end
	local a, r, g, b = color[1], color[2], color[3], color[4]
	local record = _retained[layer]
	if unchanged and record and layer.a == a and layer.r == r and layer.g == g and layer.b == b then
		record.frame = _retained_frame
		return
	end
	layer.a, layer.r, layer.g, layer.b = a, r, g, b
	local to_design = font_size / pass.scale
	local layer_x, layer_y = x + SHADOW_OFFSET_X * to_design, y + SHADOW_OFFSET_Y * to_design
	retained_text(ui_renderer, layer, pass, text, font_path, font_size, layer_x, layer_y, z, w, h, color, options)
end

local function immediate_text(pass, text, font_path, font_size, x, y, z, w, h, color, options)
	local scale = pass.scale
	options.color = tint(color, pass)
	gui2_slug_text(
		pass.gui,
		text,
		font_path,
		font_size,
		Vector3(scaled(x, scale), scaled(y, scale), z + pass.layer),
		Vector3(scaled(w, scale), scaled(h, scale), 0),
		options
	)
end

---@param options table
---@param retain_key any?  draw retained under this key (one text per key per frame)
---@param shadow_color argb_table?  draws a shadow layer at z - 1; leave options.shadow off with it
---@param shadow_text string?  the layer's string
function GuiDirect.text(
	ui_renderer,
	text,
	font_size,
	font_type,
	x,
	y,
	z,
	w,
	h,
	color,
	options,
	retain_key,
	shadow_color,
	shadow_text
)
	local pass = pass_of(ui_renderer)
	local font_data = UIFonts.data_by_type(font_type)
	local font_path = font_data.path
	options.material_flags = pass.text_material_flags
	options.flags = (font_data.render_flags or 0) + pass.text_flags_add
	options.render_pass = pass.text_pass
	options.snap_pixel_positions = pass.snap
	if retain_key and color and GuiDirect.retain_text then
		local retained, unchanged =
			retained_text(ui_renderer, retain_key, pass, text, font_path, font_size, x, y, z, w, h, color, options)
		if retained then
			if shadow_color then
				retained_shadow(
					ui_renderer,
					retain_key,
					unchanged,
					pass,
					shadow_text,
					font_path,
					font_size,
					x,
					y,
					z - 1,
					w,
					h,
					shadow_color,
					options
				)
			end
			return
		end
	end
	if shadow_color then
		local to_design = font_size / pass.scale
		local layer_x, layer_y = x + SHADOW_OFFSET_X * to_design, y + SHADOW_OFFSET_Y * to_design
		immediate_text(pass, shadow_text, font_path, font_size, layer_x, layer_y, z - 1, w, h, shadow_color, options)
	end
	immediate_text(pass, text, font_path, font_size, x, y, z, w, h, color, options)
end

---@param size userdata  Vector2, screen px
function GuiDirect.text_3d(ui_renderer, text, font_size, font_type, tm, layer, size, color)
	local pass = pass_of(ui_renderer)
	local font_data = UIFonts.data_by_type(font_type)
	local flags = (font_data.render_flags or 0) + pass.text_flags_add
	layer = pass.layer + layer
	local material = pass.material_flags
	if material then
		gui_slug_text_3d(
			pass.gui,
			text,
			font_data.path,
			font_size,
			tm,
			Vector3.zero(),
			layer,
			size,
			tint(color, pass),
			"flags",
			flags,
			"material_flags",
			material
		)
	else
		gui_slug_text_3d(
			pass.gui,
			text,
			font_data.path,
			font_size,
			tm,
			Vector3.zero(),
			layer,
			size,
			tint(color, pass),
			"flags",
			flags
		)
	end
end

mod.hud_studio_gui_direct = GuiDirect

return GuiDirect
