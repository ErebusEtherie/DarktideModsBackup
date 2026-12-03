
local mod = get_mod("hud_studio")

if mod.hud_studio_checkbox_component then
	return mod.hud_studio_checkbox_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")

local COLOR = C.COLOR
local FONT = mod.dl.fonts.validated("proxima_nova_medium")
local CLEAR = { 0, 0, 0, 0 }

local INSET = 5
local GAP = 4

local CHECK_GLYPH = mod.dl.icons.icons.check
local CHECK_SCALE = 1.6
local CHECK_NUDGE_Y = 0.4
local CHECK_COLOR = { 255, 70, 60, 60 }

---@class CheckboxTextStyles
---@field neutral? FieldTextOpts  size / color / font / align / offsets are read
---@field hover? FieldTextOpts

---@class CheckboxBackingStyles
---@field neutral? FieldBackingOpts  the cell
---@field hover? FieldBackingOpts

---@class CheckboxOutlineStyles
---@field neutral? FieldOutlineOpts | boolean  false = no outline
---@field hover? FieldOutlineOpts | boolean

---@class CheckboxBoxStyles
---@field neutral? FieldBackingOpts
---@field selected? FieldBackingOpts

---@class CheckboxStyles
---@field text? CheckboxTextStyles
---@field backing? CheckboxBackingStyles
---@field outline? CheckboxOutlineStyles
---@field box? CheckboxBoxStyles

---@class CheckboxOpts
---@field styles? CheckboxStyles
---@field align? "left" | "right"
---@field box_size? number  the box's side (design px)
---@field inset? number     the box's distance from the cell's edge
---@field gap? number       between the box and the word

local Checkbox = {}

---@type { default: CheckboxStyles, bare: CheckboxStyles }
Checkbox.styles = {
	default = {
		text = { neutral = { size = 14, color = COLOR.CTRL_TEXT, font = FONT, align = "left" } },
		backing = {
			neutral = { color = COLOR.CTRL_BG },
			hover = { color = COLOR.CTRL_BG_HOVER },
		},
		outline = { neutral = true },
		box = {
			neutral = { color = COLOR.CHECK_OFF },
			selected = { color = COLOR.CHECK_ON },
		},
	},

	bare = {
		backing = { neutral = { color = CLEAR }, hover = { color = { 20, 0, 0, 0 } } },
		box = {
			neutral = { color = COLOR.CHECK_OFF },
			selected = { color = COLOR.CHECK_ON },
		},
		outline = { neutral = false, hover = false },
	},
}

local DEFAULT_STYLES = Checkbox.styles.default
local EMPTY = {}

local _box_backing = {}
local _box_opts = { shape = "square", backing = _box_backing }
local _text = { pad = { h = 0 } }
local _text_opts = { text = _text }

function Checkbox.draw(d, ctrl, parts, z, opts)
	opts = opts or EMPTY
	local cell = parts.box
	local on = ctrl.get() and true or false
	local hovered, pressed = Field.test(d, ctrl, ctrl, cell.x, cell.y, cell.w, cell.h, z)

	local styles = opts.styles
	---@type CheckboxStateName
	local state_name = hovered and "hover" or "neutral"
	local backing = Field.style(styles, DEFAULT_STYLES, "backing", state_name, "color")

	z = Field.box(
		d,
		cell.x,
		cell.y,
		z,
		cell.w,
		cell.h,
		backing,
		Field.style_part(styles, DEFAULT_STYLES, "outline", state_name)
	)

	local inset = opts.inset or INSET
	local gap = opts.gap or GAP
	local side = opts.box_size or (cell.h - inset * 2)
	local box_y = cell.y + (cell.h - side) / 2
	local box_x, label_x, label_w
	if opts.align == "right" then
		box_x = cell.x + cell.w - inset - side
		label_x = cell.x + inset
		label_w = box_x - gap - label_x
	else
		box_x = cell.x + inset
		label_x = box_x + side + gap
		label_w = cell.x + cell.w - label_x
	end

	local box_state = on and "selected" or "neutral"
	_box_backing.color = Field.style(styles, DEFAULT_STYLES, "box", box_state, "color")
	_box_backing.material = Field.style(styles, DEFAULT_STYLES, "box", box_state, "material")
	_box_backing.uv = Field.style(styles, DEFAULT_STYLES, "box", box_state, "uv")
	_box_backing.offsets = Field.style(styles, DEFAULT_STYLES, "box", box_state, "offsets")
	Field.draw(d, box_x, box_y, z + 1, side, side, _box_opts)

	if on then
		local check_size = side * CHECK_SCALE
		local check_y = box_y - side * CHECK_NUDGE_Y
		d:text(CHECK_GLYPH, check_size, box_x - 0.5, check_y, z + 3, check_size, check_size, { 255, 100, 100, 100 })
	end

	local unset = ctrl.unset_text
	if unset and ctrl.get() == nil then
		_text.value = unset
	else
		_text.value = on and (ctrl.on_text or "On") or (ctrl.off_text or "Off")
	end
	_text.size = Field.style(styles, DEFAULT_STYLES, "text", state_name, "size")
	_text.color = Field.style(styles, DEFAULT_STYLES, "text", state_name, "color")
	_text.font = Field.style(styles, DEFAULT_STYLES, "text", state_name, "font")
	_text.align = Field.style(styles, DEFAULT_STYLES, "text", state_name, "align")
	_text.offsets = Field.style(styles, DEFAULT_STYLES, "text", state_name, "offsets")
	Field.draw(d, label_x, cell.y, z + 1, label_w, cell.h, _text_opts)

	return pressed, hovered
end

mod.hud_studio_checkbox_component = Checkbox

return Checkbox
