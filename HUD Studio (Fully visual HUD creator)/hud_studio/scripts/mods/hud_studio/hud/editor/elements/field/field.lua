
local mod = get_mod("hud_studio")

if mod.hud_studio_field_component then
	return mod.hud_studio_field_component
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")

local COLOR = {
	TEXT = { 255, 225, 225, 225 },
	BACKING = { 255, 60, 60, 60 },
	OUTLINE = { 255, 68, 68, 68 },
}

local TEXT_DRAW = {
	left = "text_left_fit",
	left_fit = "text_left_fit",
	center = "text_center_fit",
	center_fit = "text_center_fit",
	right = "text_right_fit",
	right_fit = "text_right_fit",
}

local OUTLINE_STYLE = { round = "round", square = "thin" }

local EMPTY = {}

local function part_opts(part)
	if type(part) == "table" then
		return part
	end
	return part == true and EMPTY or nil
end

local function offset_box(x, y, part)
	local offsets = part.offsets
	if offsets then
		return x + (offsets.x or 0), y + (offsets.y or 0)
	end
	return x, y
end

local Field = {}

function Field.draw(d, x, y, z, w, h, opts)
	local round = opts.shape == "round"

	local outline = part_opts(opts.outline)
	if outline then
		local box_x, box_y = offset_box(x, y, outline)
		d:outline(
			box_x,
			box_y,
			z,
			w,
			h,
			outline.color or COLOR.OUTLINE,
			OUTLINE_STYLE[round and "round" or "square"],
			outline.uv
		)
		z = z + 1
	end

	local backing = part_opts(opts.backing)
	if backing then
		local box_x, box_y = offset_box(x, y, backing)
		if round then
			d:rect_rounded(box_x, box_y, z, w, h, backing.color or COLOR.BACKING, backing.uv)
		else
			d:rect(box_x, box_y, z, w, h, backing.color or COLOR.BACKING)
		end
		z = z + 1

		local material = backing.material
		if type(material) == "string" then
			d:texture(material, box_x, box_y, z, w, h, nil, nil, nil, true)
			z = z + 1
		elseif type(material) == "table" then
			local material_x, material_y = offset_box(x, y, material)
			d:texture(material.value, material_x, material_y, z, w, h, material.color, material.uv, nil, true)
			z = z + 1
		end
	end

	local text = part_opts(opts.text)
	if text and text.value ~= nil and text.value ~= "" then
		local pad = text.pad
		local pad_x = pad and pad.h or math.min(4, w * (8 / 24))
		local pad_y = pad and pad.v or 0
		local box_x, box_y = offset_box(x, y, text)
		d[TEXT_DRAW[text.align or "left"] or "text"](
			d,
			text.value,
			text.size or 13,
			box_x + pad_x,
			box_y + pad_y,
			z,
			w - pad_x * 2,
			h - pad_y * 2,
			text.color or COLOR.TEXT,
			text.font
		)
		z = z + 1
	end

	return z
end

Field.CONTROL_SHAPE = "round"

local _box_backing = {}
local _box_opts = { backing = _box_backing }

function Field.box(d, x, y, z, w, h, color, outline, shape)
	_box_opts.shape = shape or Field.CONTROL_SHAPE
	_box_opts.outline = outline or false
	_box_backing.color = color
	return Field.draw(d, x, y, z, w, h, _box_opts) - 1
end

function Field.controls_round()
	return Field.CONTROL_SHAPE == "round"
end

function Field.style(styles, defaults, part, state_name, key)
	local caller_part = styles and styles[part]
	local default_part = defaults[part]
	local value
	if state_name ~= "neutral" then
		local style = caller_part and caller_part[state_name]
		value = style and style[key]
		if value == nil then
			style = default_part and default_part[state_name]
			value = style and style[key]
		end
	end
	if value == nil then
		local style = caller_part and caller_part.neutral
		value = style and style[key]
	end
	if value == nil then
		local style = default_part and default_part.neutral
		value = style and style[key]
	end
	return value
end

local function copy_deep(source)
	if type(source) ~= "table" then
		return source
	end
	local copy = {}
	for key, value in pairs(source) do
		copy[key] = copy_deep(value)
	end
	return copy
end

function Field.tweak(base, ...)
	local copy = copy_deep(base)
	for pair = 1, select("#", ...), 2 do
		local path, value = select(pair, ...)
		local node = copy
		local key = path:match("^[^.]+")
		for next_key in path:gmatch("%.([^.]+)") do
			if type(node[key]) ~= "table" then
				node[key] = {}
			end
			node, key = node[key], next_key
		end
		node[key] = value
	end
	return copy
end

function Field.style_part(styles, defaults, part, state_name)
	local caller_part = styles and styles[part]
	local default_part = defaults[part]
	local value = caller_part and caller_part[state_name]
	if value == nil then
		value = default_part and default_part[state_name]
	end
	if value == nil then
		value = caller_part and caller_part.neutral
	end
	if value == nil then
		value = default_part and default_part.neutral
	end
	return value
end

function Field.test(d, ctrl, id, x, y, w, h, z)
	local hovered, _, _, pressed = CursorState.test(d, id, x, y, w, h, z)
	local disabled = ctrl.disabled
	if type(disabled) == "function" then
		if pressed and disabled() then
			pressed = false
		end
	elseif disabled then
		return false, false
	end
	return hovered, pressed
end

function Field.disabled(ctrl)
	local disabled = ctrl.disabled
	if type(disabled) == "function" then
		return disabled() and true or false
	end
	return disabled and true or false
end

mod.hud_studio_field_component = Field

return Field
