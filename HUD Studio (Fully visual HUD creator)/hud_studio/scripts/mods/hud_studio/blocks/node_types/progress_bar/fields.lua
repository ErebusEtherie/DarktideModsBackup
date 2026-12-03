
local mod = get_mod("hud_studio")

if mod.hud_studio_progress_bar_fields then
	return mod.hud_studio_progress_bar_fields
end

local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

local function is_curved(node)
	return node.style ~= nil and node.style.shape == "curved"
end

local function is_straight(node)
	return node.style == nil or (node.style.shape or "straight") == "straight"
end

---@param node Node
---@param field string  "fill_material" | "bg_material"
local function has_material(node, field)
	if not is_straight(node) then
		return false
	end
	local bindings = node.callbacks and node.callbacks.value
	local binding = bindings and bindings[field]
	local stored = node.style and node.style[field]
	if SimpleAssets.is_ref(stored) then
		local _, path = SimpleAssets.split(stored)
		stored = path ~= "" and stored or nil
	end
	return stored ~= nil
		or (binding ~= nil and binding.kind ~= nil and binding.kind ~= "fixed")
end

local function has_fill_material(node)
	return has_material(node, "fill_material")
end

---@param node Node
local function has_ghost(node)
	local bindings = node.callbacks and node.callbacks.value
	local binding = bindings and bindings.ghost_color
	return (node.style ~= nil and (node.style.ghost_color ~= nil or node.style.ghost_mode ~= nil))
		or (binding ~= nil and binding.kind ~= nil and binding.kind ~= "fixed")
end

local SHAPE_VALUES = { "straight", "curved", "ring" }

local PREVIEW_FILL_SECONDS = 1
local PREVIEW_PAUSE_SECONDS = 0.2
local PREVIEW_REST_FRACTION = 0.6

local PREVIEW_HOVER_STALE_SECONDS = 0.1
local PREVIEW_FILL_COLOR = { 255, 120, 220, 255 }

local PREVIEW_TEXTURED_FILL_COLOR = { 255, 255, 255, 255 }
local PREVIEW_BG_COLOR = { 255, 25, 25, 25 }

local PREVIEW_STRAIGHT_THICKNESS = 0.3
local PREVIEW_STRAIGHT_MIN_THICKNESS = 4
local PREVIEW_SLOT_SIZE = 56
local PREVIEW_FIT_SLOT_SIZE = 72

local VERTICAL_ORIENTATIONS = { top_bottom = true, bottom_top = true, center_vertical = true }

local PREVIEW_BOXES = {}
for side, pins in pairs({ left = { 0, 0.5 }, right = { 1, 0.5 }, top = { 0.5, 0 }, bottom = { 0.5, 1 } }) do
	local horizontal = pins[2] == 0.5
	for prefix, fraction in pairs({ semicircle_ = 0.5, ring_ = 0.5 }) do
		local box = { horizontal and fraction or 1, horizontal and 1 or fraction, pins[1], pins[2] }
		PREVIEW_BOXES[prefix .. side] = box
		PREVIEW_BOXES[prefix .. side .. "_reversed"] = box
	end
end

local preview_hovered_style = nil
local preview_hover_started = 0
local preview_hover_last_seen = 0

local PREVIEW_VALUES = { current = 0, max = 1 }

---@param shape string
---@param orientation string?
---@return table style
local function preview_style(shape, orientation)
	return {
		shape = shape,
		orientation = orientation,
		color = PREVIEW_FILL_COLOR,
		bg_color = PREVIEW_BG_COLOR,
		size = { 0, 0 },
	}
end

---@param bar NodeType
---@param style table
---@return DropdownGridSlotDrawCallback
local function bar_slot_draw(bar, style)
	return function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
		local d = slot_state.draw
		local fraction = PREVIEW_REST_FRACTION
		if slot_state.hovered then
			local now = d.t or 0
			if preview_hovered_style ~= style or now - preview_hover_last_seen > PREVIEW_HOVER_STALE_SECONDS then
				preview_hovered_style, preview_hover_started = style, now
			end
			preview_hover_last_seen = now
			local cycle = (now - preview_hover_started) % (PREVIEW_FILL_SECONDS + PREVIEW_PAUSE_SECONDS)
			fraction = math.min(cycle, PREVIEW_FILL_SECONDS) / PREVIEW_FILL_SECONDS
		end
		PREVIEW_VALUES.current = fraction

		local material = bar.implicit_material(PREVIEW_VALUES, style)
		if material and not MaterialDeps.ready_to_draw(material) then
			return
		end

		local bar_w, bar_h = slot_w, slot_h
		local pin_x, pin_y = 0.5, 0.5
		local box = PREVIEW_BOXES[style.orientation]

		if box and style.shape == "ring" and slot_state.index == 0 then
			box = nil
		end
		if box then
			bar_w, bar_h = slot_w * box[1], slot_h * box[2]
			pin_x, pin_y = box[3], box[4]
		elseif (style.shape or "straight") == "straight" then
			local thickness =
				math.max(PREVIEW_STRAIGHT_MIN_THICKNESS, math.floor(math.min(slot_w, slot_h) * PREVIEW_STRAIGHT_THICKNESS))
			if VERTICAL_ORIENTATIONS[style.orientation] then
				bar_w = thickness
			else
				bar_h = thickness
			end
		end
		style.size[1], style.size[2] = bar_w, bar_h
		bar.draw(
			d.ui_renderer,
			slot_x + (slot_w - bar_w) * pin_x,
			slot_y + (slot_h - bar_h) * pin_y,
			slot_z,
			1,
			PREVIEW_VALUES,
			style
		)
	end
end

local TEXTURE_CARRIER = "content/ui/materials/base/ui_default_base"
local TEXTURE_CARRIER_SLOT = "texture_map"

---@param texture string
---@return DropdownGridSlotDrawCallback
local function texture_slot_draw(texture)
	local descriptor = { material = TEXTURE_CARRIER, values = { [TEXTURE_CARRIER_SLOT] = texture } }
	return function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
		local d = slot_state.draw
		if not MaterialDeps.ready_to_draw(TEXTURE_CARRIER) then
			return
		end
		local material = CompositeMaterial.resolve(d.ui_renderer, descriptor)
		if material then
			d:texture(material, slot_x, slot_y, slot_z, slot_w, slot_h)
		end
	end
end

---@param options DropdownGridOption[]
---@param stored any
---@param by_value table<string, DropdownGridOption[]>
---@param at integer
---@return DropdownGridOption[]
local function with_stored_option(options, stored, by_value, at)
	if type(stored) ~= "string" then
		return options
	end
	local extended = by_value[stored]
	if extended then
		return extended
	end
	for i = 1, #options do
		if options[i].value == stored then
			return options
		end
	end
	local text
	if SimpleAssets.is_ref(stored) then
		local _, path = SimpleAssets.split(stored)
		text = path
	else
		text = mod.dl.str.machine_to_human_text(stored:match("([^/]+)$"))
	end
	extended = {}
	for i = 1, #options do
		extended[i] = options[i]
	end
	table.insert(extended, at, { value = stored, text = text, slot_draw = stored })
	by_value[stored] = extended
	return extended
end

local BROWSE_SLOT_TEXT_SIZE = 20
local BROWSE_SLOT_TEXT_COLOR = { 255, 200, 200, 200 }

---@type DropdownGridSlotDrawCallback
local function browse_slot_draw(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
	slot_state.draw:text_center("...", BROWSE_SLOT_TEXT_SIZE, slot_x, slot_y, slot_z, slot_w, slot_h, BROWSE_SLOT_TEXT_COLOR)
end

local function flip_options()
	local options = {}
	for _, value in ipairs({ "flip_none", "flip_x", "flip_y", "flip_xy" }) do
		options[#options + 1] = { value = value, text = mod:localize(value) }
	end
	return options
end

local FILL_FLIP_W = 90

---@param field string  the material's style key
---@param flip_key string  the flip's style key
---@return fun(node: Node): FormControl
local function flip_control(field, flip_key)
	return function(node)
		return Control.dropdown({
		trailing = true,
		trailing_w = FILL_FLIP_W,
		tooltip = { id = "field_flip_tooltip" },
		options = flip_options,
		hidden = function()
			return not has_material(node, field)
		end,
		get = function()
			return (node.style and node.style[flip_key]) or "flip_none"
		end,
		set = function(v)
			node.style = node.style or {}
			node.style[flip_key] = (v ~= "flip_none") and v or nil
		end,
	})
	end
end

---@param bar NodeType  the progress bar node type these specs belong to
---@return table<string, FieldSpec>
local function build(bar)
	---@type DropdownGridOption[]?
	local shape_cache = nil

	---@return DropdownGridOption[]
	local function shape_options()
		if not shape_cache then
			local options = {}
			for _, value in ipairs(SHAPE_VALUES) do
				options[#options + 1] = {
					value = value,

					text = mod:localize("shape_" .. value),
					slot_draw = bar_slot_draw(bar, preview_style(value, bar.default_orientation(value))),
				}
			end
			shape_cache = options
		end
		return shape_cache
	end

	---@type table<string, DropdownGridOption[]>
	local orientation_cache = {}

	---@param node Node
	---@return DropdownGridOption[]
	local function orientation_options(node)
		local shape = (node.style and node.style.shape) or "straight"
		local options = orientation_cache[shape]
		if not options then
			options = {}
			for _, value in ipairs(bar.orientations(shape) or {}) do
				options[#options + 1] = {
					value = value,
					text = mod:localize(value),
					slot_draw = bar_slot_draw(bar, preview_style(shape, value)),
				}
			end
			orientation_cache[shape] = options
		end
		return options
	end

	---@type table<Node, DropdownGridOption[]>
	local fill_fit_cache = setmetatable({}, { __mode = "k" })

	---@param node Node
	---@return DropdownGridOption[]
	local function fill_fit_options(node)
		local options = fill_fit_cache[node]
		if not options then
			options = {}
			for _, value in ipairs({ "reveal", "stretch" }) do
				local style = preview_style("straight")
				style.fill_fit = value
				style.color = PREVIEW_TEXTURED_FILL_COLOR
				options[#options + 1] = {
					value = value,
					text = mod:localize("fill_fit_" .. value),
					slot_draw = bar_slot_draw(bar, style),
					preview_style = style,
				}
			end
			fill_fit_cache[node] = options
		end
		local node_style = node.style
		for _, option in ipairs(options) do
			local style = option.preview_style
			style.fill_material = node_style and node_style.fill_material
			style.fill_flip = node_style and node_style.fill_flip
			style.orientation = node_style and node_style.orientation
		end
		return options
	end

	---@param node Node
	---@param shape string
	local function reset_orientation_for_shape(node, shape)
		node.style = node.style or {}
		node.style.orientation = bar.default_orientation(shape)
	end

	---@type DropdownGridOption[]?
	local fill_texture_cache = nil

	---@return DropdownGridOption[]
	local function fill_texture_options()
		if not fill_texture_cache then
			local options = {}
			for _, entry in ipairs(bar.fill_textures()) do
				options[#options + 1] = {
					value = entry.id,
					text = mod:localize("fill_texture_" .. entry.id),
					slot_draw = entry.texture and texture_slot_draw(entry.texture),
				}
			end
			fill_texture_cache = options
		end
		return fill_texture_cache
	end

	---@type DropdownGridOption[]?
	local material_cache = nil
	local material_picks = {}

	---@param field string
	---@return fun(node: Node): DropdownGridOption[]
	local function material_options(field)
		return function(node)
			if not material_cache then
				local options = {
					{ value = nil, text = mod:localize("fill_material_solid") },
					{
						action = "open_texture_browser",
						text = mod:localize("texture_browser_open_tooltip"),
						slot_draw = browse_slot_draw,
					},
				}
				for _, path in ipairs(bar.fill_materials()) do
					options[#options + 1] = {
						value = path,
						text = mod.dl.str.machine_to_human_text(path:match("([^/]+)$")),
						slot_draw = path,
					}
				end
				material_cache = options
			end
			return with_stored_option(material_cache, node.style and node.style[field], material_picks, 3)
		end
	end

	local fields = {

		size = { type = "vector", label = mod:localize("field_label_size"), size_anchor = true },
		color = {
			type = "color",
			label = mod:localize("field_label_color"),
			tooltip = { id = "field_bar_color_tooltip", perf = "none" },
		},
		bg_color = {
			type = "color",
			label = mod:localize("field_label_bg_color"),
			tooltip = { id = "field_bg_color_tooltip", perf = "low" },
		},

		bg_material = {
			type = "enum",
			label = mod:localize("field_label_bg_material"),
			tooltip = { id = "field_bg_material_tooltip", perf = "low" },
			visible_when = is_straight,
			enum = {
				options = material_options("bg_material"),
				store = "style",
				dropdown_grid = { columns = 5 },
				trailing = flip_control("bg_material", "bg_flip"),
				image = true,
			},
		},		outline_color = {
			type = "color",
			label = mod:localize("field_label_outline_color"),
			tooltip = { id = "field_outline_color_tooltip", perf = "none" },
			visible_when = is_curved,
		},

		fill_shadow_color = {
			type = "color",
			label = mod:localize("field_label_fill_shadow_color"),
			tooltip = { id = "field_fill_shadow_color_tooltip", perf = "medium_to_high" },
			visible_when = is_straight,
		},

		ghost_color = {
			type = "color",
			label = mod:localize("field_label_ghost_color"),
			tooltip = { id = "field_ghost_color_tooltip", perf = "low" },
		},
		ghost_speed = {
			type = "number",
			label = mod:localize("field_label_ghost_speed"),
			tooltip = { id = "field_ghost_speed_tooltip", perf = "none" },
			visible_when = has_ghost,
			number = { min = 0.1, max = 30, step = 0.5, decimals = 1, default = bar.default_ghost_speed },
		},
		ghost_delay = {
			type = "number",
			label = mod:localize("field_label_ghost_delay"),
			tooltip = { id = "field_ghost_delay_tooltip", perf = "none" },
			visible_when = has_ghost,
			number = { min = 0, max = 5, step = 0.1, decimals = 1, default = bar.default_ghost_delay },
		},

		current = { type = "number", label = mod:localize("field_label_current"), number = { decimals = 1 } },
		max = { type = "number", label = mod:localize("field_label_max"), number = { decimals = 1, default = 100 } },

		segments = {
			type = "number",
			label = mod:localize("field_label_segments"),
			tooltip = { id = "field_segments_tooltip", perf = "low_to_high" },
			number = { min = 1, max = bar.MAX_SEGMENTS, default = 1 },
		},

		segment_gap = {
			type = "number",
			label = mod:localize("field_label_segment_gap"),
			tooltip = { id = "field_segment_gap_tooltip", perf = "none" },
			number = { min = 0, max = 64, default = bar.default_segment_gap },
		},

		thickness = {
			type = "number",
			label = mod:localize("field_label_thickness"),
			tooltip = { id = "field_thickness_tooltip", perf = "none" },
			visible_when = is_curved,
			number = { min = 0.005, max = 0.5, step = 0.005, decimals = 3, default = bar.default_thickness },
		},
		outline_thickness = {
			type = "number",
			label = mod:localize("field_label_outline_thickness"),
			tooltip = { id = "field_outline_thickness_tooltip", perf = "none" },
			visible_when = is_curved,
			number = { min = 0, max = 0.2, step = 0.005, decimals = 3, default = bar.default_outline_thickness },
		},

		shape = {
			type = "enum",
			label = mod:localize("field_label_shape"),
			tooltip = { id = "field_shape_tooltip", perf = "low" },
			enum = {
				options = shape_options,
				default = "straight",
				store = "style",
				dropdown_grid = { columns = 3, slot_size = PREVIEW_SLOT_SIZE },

				on_set = reset_orientation_for_shape,
			},
		},

		orientation = {
			type = "enum",
			label = mod:localize("field_label_orientation"),
			tooltip = { id = "field_orientation_tooltip", perf = "none_to_low" },
			enum = {
				options = orientation_options,
				default = function(node)
					return bar.default_orientation(node.style and node.style.shape)
				end,
				store = "style",

				dropdown_grid = { columns = 4, slot_size = PREVIEW_SLOT_SIZE },
			},
		},

		full_color_range = {
			type = "bool",
			label = mod:localize("field_label_full_color_range"),
			tooltip = { id = "field_tooltip_full_color_range", perf = "high" },
			visible_when = is_curved,
		},

		fill_texture = {
			type = "enum",
			label = mod:localize("field_label_fill_texture"),
			tooltip = { id = "field_fill_texture_tooltip", perf = "none" },
			visible_when = is_curved,
			enum = {
				options = fill_texture_options,
				default = bar.default_fill_texture,
				store = "style",
				dropdown_grid = { columns = 5 },
			},
		},
		fill_material = {
			type = "enum",
			label = mod:localize("field_label_fill_material"),
			tooltip = { id = "field_fill_material_tooltip", perf = "low" },
			visible_when = is_straight,
			enum = {
				options = material_options("fill_material"),
				store = "style",
				dropdown_grid = { columns = 5 },
				trailing = flip_control("fill_material", "fill_flip"),
				image = true,
			},
		},
		fill_fit = {
			type = "enum",
			label = mod:localize("field_label_fill_fit"),
			tooltip = { id = "field_fill_fit_tooltip", perf = "none" },
			visible_when = has_fill_material,
			enum = {
				options = fill_fit_options,
				default = "reveal",
				store = "style",
				dropdown_grid = { columns = 2, slot_size = PREVIEW_FIT_SLOT_SIZE },
			},
		},
	}

	for field, tint in pairs(bar.TINTS) do
		local function follows_fill(node)
			return node.style ~= nil and node.style[tint.mode] == bar.FOLLOW_FILL
		end
		fields[field].tint = tint
		fields[tint.lightness] = {
			type = "number",
			label = mod:localize("field_label_shadow_lightness"),
			store = "style",
			number = { min = 0, max = 400, step = 5, default = tint.default_lightness },
			tooltip = { id = "field_tint_lightness_tooltip", perf = "none" },
			visible_when = follows_fill,
			companion = true,
		}
		fields[tint.opacity] = {
			type = "number",
			label = mod:localize("field_label_opacity"),
			store = "style",
			number = { min = 0, max = 100, step = 5, default = tint.default_opacity },
			tooltip = { id = "field_tint_opacity_tooltip", perf = "none" },
			visible_when = follows_fill,
			companion = true,
		}
	end
	return fields
end

mod.hud_studio_progress_bar_fields = build

return build
