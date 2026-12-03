
local mod = get_mod("hud_studio")

if mod.hud_studio_button_component then
	return mod.hud_studio_button_component
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local eval = function(something, state)
	if type(something) == "function" then
		return something(state)
	end
	return something
end

---@class ButtonTextStyles
---@field neutral? FieldTextOpts
---@field hover? FieldTextOpts
---@field active? FieldTextOpts
---@field disabled? FieldTextOpts

---@class ButtonBackingStyles
---@field neutral? FieldBackingOpts
---@field hover? FieldBackingOpts
---@field active? FieldBackingOpts
---@field disabled? FieldBackingOpts

---@class ButtonOutlineStyles
---@field neutral? FieldOutlineOpts | boolean
---@field hover? FieldOutlineOpts | boolean
---@field active? FieldOutlineOpts | boolean
---@field disabled? FieldOutlineOpts | boolean

---@class ButtonStyles
---@field text? ButtonTextStyles
---@field backing? ButtonBackingStyles
---@field outline? ButtonOutlineStyles

---@class ButtonOpts
---@field shape? "square" | "round"
---@field styles? ButtonStyles
---@field tooltip? ButtonCallback | string | TooltipSpec  literal text, or a loc family (Tooltip.loc)
---@field disabled? ButtonCallback | boolean
---@field has_error? ButtonCallback | boolean  overrides label color
---@field on_hover? ButtonCallback
---@field on_click? ButtonCallback
---@field on_mousedown? ButtonCallback
---@field on_right_click? ButtonCallback
---@field on_right_mousedown? ButtonCallback
---@field icon? EditorIconDraw
---@field slot_draw? ButtonSlotDrawCallback

local plt = Constants.COLOR.CTRL_PALETTE
local ERROR_TEXT = plt.text.error

local Button = {}

---@type { default: ButtonStyles, form: ButtonStyles, selected: ButtonStyles, quiet: ButtonStyles }
Button.styles = {
	default = {
		text = {
			neutral = {
				color = plt.text.neutral,
				size = 12,
				align = "center_fit",
				font = mod.dl.fonts.validated("proxima_nova_bold"),
			},
			disabled = { color = plt.text.disabled },
		},
		backing = {
			neutral = { color = plt.backing.neutral },
			hover = { color = plt.backing.hover },
			active = { color = plt.backing.active },
			disabled = { color = plt.backing.disabled },
		},
		outline = { neutral = false },
	},

	form = {
		outline = { neutral = true },
	},

	quiet = {
		backing = {
			neutral = { color = { 0, 0, 0, 0 } },
			hover = { color = { 255, 74, 74, 74 } },
			active = { color = { 255, 66, 66, 66 } },
			disabled = { color = { 0, 0, 0, 0 } },
		},
	},

	selected = {
		backing = {
			neutral = { color = plt.backing.active },
			hover = { color = plt.backing.active },
		},
	},
}

local DEFAULT = Button.styles.default

Button.tweak = Field.tweak

local STATE = {}

local FIELD = { backing = {}, text = {} }

local function fill_state(hovered, clicked, held, mousedown, which)
	STATE.hovered = hovered
	STATE.clicked = clicked
	STATE.held = held
	STATE.mousedown = mousedown
	STATE.which = which
	STATE.disabled = false
	STATE.current_fill_color = nil
	STATE.current_text_color = nil
	return STATE
end

local function leaf(styles, part, state_name, key)
	local part_styles = styles and styles[part]
	local style = part_styles and part_styles[state_name]
	if style then
		return style[key]
	end
end

local function resolve(styles, part, state_name, key)
	return Field.style(styles, DEFAULT, part, state_name, key)
end

local NO_OPTS = {}

---@param d Draw
---@param id any
---@param x number
---@param y number
---@param z number
---@param w number
---@param h number
---@param label ButtonCallback | string
---@param opts? ButtonOpts
---@return boolean clicked
---@return boolean pressed
function Button.draw(d, id, x, y, z, w, h, label, opts)
	opts = opts or NO_OPTS

	local hovered, clicked, held, mousedown, which = CursorState.test(d, id, x, y, w, h, z, "either")
	local state = fill_state(hovered, clicked, held, mousedown, which)
	local disabled = eval(opts.disabled, state) and true or false
	state.disabled = disabled

	if hovered and opts.tooltip then
		Tooltip.draw(d, eval(opts.tooltip, state), disabled, eval(opts.has_error, state) and true or false)
	end

	if disabled then
		hovered, clicked, held, mousedown, which = false, false, false, false, nil
		state.hovered, state.clicked, state.held, state.mousedown, state.which = false, false, false, false, nil
	end

	local styles = opts.styles
	---@type ButtonStateName
	local state_name = disabled and "disabled" or (held and hovered and "active") or (hovered and "hover") or "neutral"

	local fill = resolve(styles, "backing", state_name, "color")
	state.current_fill_color = fill

	local text_color = eval(opts.has_error, state) and ERROR_TEXT
		or (state_name == "active" and leaf(styles, "text", "active", "color") == nil and leaf(
			styles,
			"text",
			"hover",
			"color"
		))
		or resolve(styles, "text", state_name, "color")
	state.current_text_color = text_color

	if hovered and opts.on_hover then
		opts.on_hover(state)
	end

	if mousedown and which == "left" and opts.on_mousedown then
		opts.on_mousedown(state)
	end

	if mousedown and which == "right" and opts.on_right_mousedown then
		opts.on_right_mousedown(state)
	end

	if clicked and which == "left" and opts.on_click then
		opts.on_click(state)
	end

	if clicked and which == "right" and opts.on_right_click then
		opts.on_right_click(state)
	end

	local field = FIELD
	field.shape = opts.shape or "round"

	field.outline = Field.style_part(styles, DEFAULT, "outline", state_name)

	local backing = field.backing
	backing.color = fill
	backing.material = resolve(styles, "backing", state_name, "material")
	backing.uv = resolve(styles, "backing", state_name, "uv")
	backing.offsets = resolve(styles, "backing", state_name, "offsets")

	local text = field.text
	text.value = eval(label, state)
	text.color = text_color
	text.align = resolve(styles, "text", state_name, "align")
	text.size = resolve(styles, "text", state_name, "size")
	text.font = resolve(styles, "text", state_name, "font")
	text.offsets = resolve(styles, "text", state_name, "offsets")
	text.pad = resolve(styles, "text", state_name, "pad")

	z = Field.draw(d, x, y, z, w, h, field)

	if opts.icon then
		opts.icon(d, x, y, z, w, h, state.current_text_color, state.current_fill_color)
	end

	if opts.slot_draw then
		opts.slot_draw(x, y, z, state, d)
	end

	return clicked, mousedown
end

mod.hud_studio_button_component = Button

return Button
