
local mod = get_mod("hud_studio")

if mod.hud_studio_numeric_component then
	return mod.hud_studio_numeric_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Caret = mod:core(mod.hud_studio_caret_component, "hud/editor/elements/field/caret")
local Format = mod:core(mod.hud_studio_editor_format, "hud/editor/format")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")

local COLOR = C.COLOR
local STEP_W = C.PANEL.STEP_W
local FONT = mod.dl.fonts.validated("proxima_nova_medium")
local CONTROL_SIZE = 14

local Numeric = {}

Numeric.STEP_W = STEP_W

function Numeric.parts(x, y, w, h, ctrl)
	if ctrl and ctrl.no_buttons then
		return { value = { x = x, y = y, w = w, h = h } }
	end
	local bw = STEP_W
	return {
		minus = { x = x, y = y, w = bw, h = h },
		plus = { x = x + w - bw, y = y, w = bw, h = h },
		value = { x = x + bw, y = y, w = w - bw * 2, h = h },
	}
end

local cap_ids = setmetatable({}, { __mode = "k" })

local wheel_views = setmetatable({}, { __mode = "k" })

---@param ctrl FormControl
---@param value number
---@return string
local function display_text(ctrl, value)
	return Format.number(value, math.max(ctrl.decimals or 0, Format.MAX_DECIMALS))
end

---@param ctrl FormControl
---@return string
function Numeric.text(ctrl)
	return display_text(ctrl, tonumber(ctrl.get()) or 0)
end

function Numeric.draw(d, ctrl, parts, focused, z)
	local minus, plus, box = parts.minus, parts.plus, parts.value

	local value_hovered, value_pressed = Field.test(d, ctrl, ctrl, box.x, box.y, box.w, box.h, z)
	local hovered, pressed_zone = value_hovered, value_pressed and "value" or nil ---@type boolean, NumericZone|nil
	if minus then
		local ids = cap_ids[ctrl]
		if not ids then
			ids = { minus = {}, plus = {} }
			cap_ids[ctrl] = ids
		end
		local minus_hovered, minus_pressed = Field.test(d, ctrl, ids.minus, minus.x, minus.y, minus.w, minus.h, z)
		local plus_hovered, plus_pressed = Field.test(d, ctrl, ids.plus, plus.x, plus.y, plus.w, plus.h, z)
		hovered = hovered or minus_hovered or plus_hovered
		pressed_zone = (minus_pressed and "minus") or (plus_pressed and "plus") or pressed_zone
	end

	local left = minus or box
	local sum_w = minus and minus.w + plus.w + box.w or box.w
	local backing = (focused or hovered) and COLOR.CTRL_BG_HOVER or COLOR.CTRL_BG

	if focused then
		local view = wheel_views[ctrl]
		if not view then
			view = {}
			wheel_views[ctrl] = view
		end
		Scroll.claim(d, view, left.x, left.y, sum_w, left.h, z)
	end
	z = Field.box(d, left.x, left.y, z, sum_w, left.h, backing, true)

	if minus then
		if not Field.controls_round() then
			d:rect(minus.x, minus.y, z + 1, minus.w, minus.h, COLOR.STEP_BG)
			d:rect(plus.x, plus.y, z + 1, plus.w, plus.h, COLOR.STEP_BG)
		end
		d:text_center("-", CONTROL_SIZE, minus.x, minus.y, z + 2, minus.w, minus.h, COLOR.STEP_TEXT, FONT)
		d:text_center("+", CONTROL_SIZE, plus.x, plus.y, z + 2, plus.w, plus.h, COLOR.STEP_TEXT, FONT)
	end

	box = TextInput.affixes(d, ctrl, box, z, true)

	if focused then

		Caret.selection_and_caret(d, box, box.x + 4, z)
		d:text_left(TextEdit.text(), CONTROL_SIZE, box.x + 4, box.y, z + 1, box.w - 8, box.h, COLOR.CTRL_TEXT, FONT)
	else

		local text = display_text(ctrl, ctrl.get() or 0)
		if ctrl.unit then
			text = text .. ctrl.unit
		end
		d:text_center_fit(text, CONTROL_SIZE, box.x, box.y, z + 1, box.w, box.h, COLOR.CTRL_TEXT, FONT)
	end

	return pressed_zone, box
end

function Numeric.wheel_steps(d, ctrl)
	local view = wheel_views[ctrl]
	return view and Scroll.notches(d, view, 1) or 0
end

local function round_dec(v, decimals)
	return tonumber(string.format("%." .. (decimals or 0) .. "f", v)) or v
end

local function conform(ctrl, value)

	return round_dec(math.clamp(value, ctrl.min or -math.huge, ctrl.max or math.huge), ctrl.decimals)
end

function Numeric.stepped(ctrl, direction)
	local before = tonumber(ctrl.get()) or 0
	return before, conform(ctrl, before + direction * (ctrl.step or 1))
end

function Numeric.focus(ctrl, edit)
	if TextEdit.is_focused(ctrl.token) then
		return
	end
	TextEdit.commit()
	local current = tonumber(ctrl.get()) or 0

	local opts = ctrl.tab_next
		and {
			on_tab = function(direction)
				Numeric.focus(direction > 0 and ctrl.tab_next or ctrl.tab_prev, edit)
				TextEdit.select_all()
			end,
		}
	TextEdit.focus(ctrl.token, display_text(ctrl, current), function(text)
		local typed = Numeric.parse(ctrl, text)
		if typed then
			edit(ctrl, typed)
		end
	end, opts)
end

function Numeric.parse(ctrl, text)
	if not string.find(text, ".", 1, true) then
		text = string.gsub(text, ",([^,]*)$", ".%1")
	end
	local typed = tonumber(text)
	return typed and conform(ctrl, typed)
end

function Numeric.press(ui_renderer, ctrl, box, cx, cy, now, edit)
	local was_focused = TextEdit.is_focused(ctrl.token)
	Numeric.focus(ctrl, edit)
	if not was_focused then
		TextEdit.select_all()
		TextInput.note_click(ctrl.token, cx, cy, now)
		return false, nil
	end
	return TextInput.place_caret(ui_renderer, ctrl, box, cx, cy, now)
end

mod.hud_studio_numeric_component = Numeric

return Numeric
