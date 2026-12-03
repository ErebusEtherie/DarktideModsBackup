---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_nodes_rect then
	return mod.hud_studio_nodes_rect
end

local Registry = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local DrawCalls = mod:core(mod.hud_studio_draw_calls, "hud/editor/elements/draw_calls")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Color = mod.dl.colors
local math_max = math.max
local math_min = math.min
local type = type

---@class RectFields
---@field visible boolean
---@field offset number[]
---@field color number[]
---@field size number[]
---@field material string
---@field material_fallback string
---@field color_fallback number[]
---@field flip "flip_none"|"flip_x"|"flip_y"|"flip_xy"  the mirror, by name (not a uv rect)
---@field clip number[][]  the uv rect to keep, { {u0, v0}, {u1, v1} }: build it with the `uv` global (uv.clip_left(0.5))
---@field rotation number

---@class RectNode : NodeType
local Rect = {
	id = "rect",
	label = "Rectangle",
	bindable = { "visible", "offset", "color", "size", "material", "material_fallback", "color_fallback" },
	value_editor = { kind = "material_browser" },

	style_knobs = { "visible", "offset", "size", "color" },
	fields_class = "RectFields",
	callbacks = {
		value = {

			fields = {
				"visible",
				"offset",
				"color",
				"size",
				"material",
				"flip",
				"clip",
				"rotation",
				"material_fallback",
				"color_fallback",
			},
			scope = { "sources", "my", "state", "block", "node", "t", "dt", "became_visible", "gamemode" },
		},
		style = {
			scope = { "sources", "my", "value", "state", "block", "node", "t", "dt", "became_visible", "gamemode" },
		},
	},
}

local UV = mod.dl.uv

local uv_map = {
	flip_none = UV.none(),
	flip_x = UV.flip_x(),
	flip_y = UV.flip_y(),
	flip_xy = UV.flip_xy(),
}

function Rect.uv_name_to_value(uv_name)
	return uv_map[uv_name] or nil
end

local clip_builders = {
	clip_left = UV.clip_left,
	clip_right = UV.clip_right,
	clip_top = UV.clip_top,
	clip_bottom = UV.clip_bottom,
	clip_center_x = UV.clip_center_x,
	clip_center_y = UV.clip_center_y,
	clip_top_left = UV.clip_top_left,
	clip_top_right = UV.clip_top_right,
	clip_bottom_left = UV.clip_bottom_left,
	clip_bottom_right = UV.clip_bottom_right,
	clip_top_center = UV.clip_top_center,
	clip_bottom_center = UV.clip_bottom_center,
	clip_left_center = UV.clip_left_center,
	clip_right_center = UV.clip_right_center,
	clip_center = UV.clip_center,
	clip_inset = UV.inset,
}

local function percent_to_frac(percent)
	return math_min(math_max(percent / 100, 0), 1)
end

local flip_transforms = {
	flip_x = UV.flip_x_of,
	flip_y = UV.flip_y_of,
	flip_xy = UV.flip_xy_of,
}

local function resolve_clip(values, style)
	local coded = values.clip
	if type(coded) == "table" then
		return coded
	end
	local mode = values.clip_mode or (style and style.clip_mode)
	local builder = mode and clip_builders[mode]
	if not builder then
		return nil
	end
	local amount = values.clip_amount or (style and style.clip_amount) or 50
	local amount_y = values.clip_amount_y or (style and style.clip_amount_y) or amount
	return builder(percent_to_frac(amount), percent_to_frac(amount_y))
end

local function build_uvs(values, style)
	local uvs = resolve_clip(values, style)
	local flip = values.flip or values.uv or (style and style.uv)
	local transform = flip and flip_transforms[flip]
	if transform then
		uvs = transform(uvs or UV.none())
	end
	return uvs
end

---@class UvMemo
---@field mode string?
---@field amount number?
---@field amount_y number?
---@field flip string?
---@field uvs number[][]?

---@type table<table, UvMemo>
local _uv_memo = setmetatable({}, { __mode = "k" })

---@param values table
---@param style table?
---@param node table?  memo key; nil builds uncached
---@return number[][]?
local function resolve_uvs(values, style, node)

	if not node or type(values.clip) == "table" then
		return build_uvs(values, style)
	end
	local mode = values.clip_mode or (style and style.clip_mode)
	local amount = values.clip_amount or (style and style.clip_amount)
	local amount_y = values.clip_amount_y or (style and style.clip_amount_y)
	local flip = values.flip or values.uv or (style and style.uv)
	local entry = _uv_memo[node]
	if not entry then
		entry = {}
		_uv_memo[node] = entry
	elseif entry.mode == mode and entry.amount == amount and entry.amount_y == amount_y and entry.flip == flip then
		return entry.uvs
	end
	entry.mode, entry.amount, entry.amount_y, entry.flip = mode, amount, amount_y, flip
	entry.uvs = build_uvs(values, style)
	return entry.uvs
end

local function has_fallback(values, style)
	return (values.material_fallback or (style and style.material_fallback)) ~= nil
		or (values.color_fallback or (style and style.color_fallback)) ~= nil
end

local function uses_material(node, values, style)
	local bind = node and node.callbacks and node.callbacks.value and node.callbacks.value.material
	if bind ~= nil then
		return bind.kind == "source"
	end
	return has_fallback(values, style)
end

local drawable_material = CompositeMaterial.drawable

Rect.source_filters = {
	material = function(material)
		if material == nil then
			return false
		end
		local base = CompositeMaterial.base(material)
		if base and MaterialDeps.require(base) == "unmapped" then
			return false
		end
		return material
	end,
}

---@param values table
---@param style table?
---@return string|nil
function Rect.implicit_material(values, style)
	return CompositeMaterial.base(values.material_fallback or (style and style.material_fallback))
end

function Rect.default_color()
	return {
		255,
		255,
		255,
		255,
	}
end

function Rect.default_size()
	return {
		100,
		100,
	}
end

local DEFAULT_COLOR = Rect.default_color()
local DEFAULT_SIZE = Rect.default_size()
local EMPTY_SCREEN = {}

---@param node table?
---@return number? x, number? y, number? w, number? h
function Rect.screen_box(node)
	local bind = node and node.callbacks and node.callbacks.value and node.callbacks.value.size
	if not (bind and bind.kind == "screen") then
		return nil
	end
	local spec = bind.screen or EMPTY_SCREEN
	local screen_w, screen_h = HudScale.screen()
	local w = screen_w * (spec.width or 100) / 100
	local h = screen_h * (spec.height or 100) / 100
	return (screen_w - w) * 0.5, (screen_h - h) * 0.5, w, h
end

---@param ui_renderer table
---@param x number
---@param y number
---@param z number
---@param scale number
---@param values table
---@param style table?
---@param block_name string?

---@param node table?
function Rect.draw(ui_renderer, x, y, z, scale, values, style, block_name, node)

	local d = DrawCalls.bind(ui_renderer)
	local color = Color.rgba(values.color) or (style and style.color) or DEFAULT_COLOR
	if color[1] <= 0 then
		return
	end
	local material = values.material or (style and style.material)
	local screen_x, screen_y, screen_w, screen_h = Rect.screen_box(node)
	local w, h
	if screen_x then
		x, y, w, h = screen_x, screen_y, screen_w, screen_h
	else
		local size = values.size or (style and style.size) or DEFAULT_SIZE
		w = (size[1] or 0) * scale
		h = (size[2] or 0) * scale
		local shift_x, shift_y = HudScale.size_anchor_shift(node, w, h, scale)
		x, y = x + shift_x, y + shift_y
	end

	local authored = material
	material = drawable_material(material, ui_renderer)

	if not material and (SimpleAssets.is_ref(authored) or CompositeMaterial.is_texture(authored)) then
		return
	end

	if material then

		local uvs = resolve_uvs(values, style, node)
		local rotation = values.rotation or (style and style.rotation)
		d:texture(material, x, y, z, w, h, color, uvs, rotation)
		return
	end

	if uses_material(node, values, style) then
		local fallback = drawable_material(values.material_fallback or (style and style.material_fallback), ui_renderer)
		if fallback then
			local fallback_color = Color.rgba(values.color_fallback) or (style and style.color_fallback)
			d:texture(fallback, x, y, z, w, h, fallback_color or color)
		end
		return
	end

	d:rect(x, y, z, w, h, color)
end

---@param node Node
function Rect.seed(node)
	node.style.color = Rect.default_color()
	node.style.size = Rect.default_size()
end

Rect.extent = { 80, 24 }

Rect.swatch_color = { 255, 255, 255, 255 }

function Rect.draw_swatch(d, x, y, z, size, color)
	d:rect(x + 1, y + 1, z, size - 2, size - 2, color)
end

local function has_material(node)
	local material = node.values and node.values.material
	if material ~= nil and material ~= "" then
		return true
	end

	return Schema.is_resolved(node.callbacks and node.callbacks.value and node.callbacks.value.material)
end

local function material_is_source(node)
	local bind = node.callbacks and node.callbacks.value and node.callbacks.value.material
	return bind ~= nil and bind.kind == "source"
end

local function has_fallback_material(node)
	if not material_is_source(node) then
		return false
	end
	local material = node.values and node.values.material_fallback
	if material ~= nil and material ~= "" then
		return true
	end
	return Schema.is_resolved(node.callbacks and node.callbacks.value and node.callbacks.value.material_fallback)
end

Rect.fields = {

	size = { type = "vector", label = mod:localize("field_label_size"), screen = true, size_anchor = true },
	material = {
		type = "material",
		label = mod:localize("field_label_material"),
		tooltip = { id = "field_material_tooltip", perf = "none_to_low" },
	},

	material_fallback = {
		type = "material",
		label = mod:localize("field_label_material_fallback"),
		tooltip = { id = "field_fallback_tooltip", perf = "none" },
		visible_when = material_is_source,
	},
	color_fallback = {
		type = "color",
		label = mod:localize("field_label_color_fallback"),
		tooltip = { id = "field_fallback_tooltip", perf = "none" },
		visible_when = has_fallback_material,
	},
	flip = {
		type = "dropdown",
		label = mod:localize("field_label_flip"),
		tooltip = { id = "field_flip_tooltip", perf = "none" },
		visible_when = has_material,
	},
	clip = {
		type = "clip",
		label = mod:localize("field_label_clip"),
		tooltip = { id = "field_clip_tooltip", perf = "none" },
		visible_when = has_material,
	},

	rotation = {
		type = "number",
		label = mod:localize("field_label_rotation"),
		tooltip = { id = "field_rotation_rect_tooltip", perf = "none" },
		number = { min = -360, max = 360, default = 0 },
		no_data_source = true,
		visible_when = has_material,
	},
}

Registry.register(Rect)

mod.hud_studio_nodes_rect = Rect

return Rect
