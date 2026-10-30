
local mod = get_mod("hud_studio")

if mod.hud_studio_toggles_component then
	return mod.hud_studio_toggles_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")

local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")

local COLOR = C.COLOR
local FONT = mod.dl.fonts.validated("proxima_nova_medium")
local LABEL_SIZE = 12
local TEXT_SIZE = 11
local CELL_GAP = 3

local CELL_PAD = 5

local CELL_CHAR_W = 7
local CELL_PAD_CHARS = 2

local BAND = {}

---@type ButtonStyles
local OFF_STYLES = {
	text = {
		neutral = { size = TEXT_SIZE, color = { 255, 185, 185, 185 } },
		hover = { color = COLOR.CTRL_TEXT },
	},
	backing = {
		neutral = { color = { 0, 0, 0, 0 } },
		hover = { color = { 255, 56, 56, 56 } },
	},
	outline = { neutral = false },
}

---@type ButtonStyles
local ON_STYLES = {
	text = { neutral = { size = TEXT_SIZE } },
	backing = {
		neutral = { color = { 255, 63, 63, 63 } },
		hover = { color = { 255, 53, 53, 53 } },
	},
}

local OFF_OPTS = { styles = OFF_STYLES }
local ON_OPTS = { styles = ON_STYLES }

local Toggles = {}

Toggles.H = 16
Toggles.OFF_STYLES = OFF_STYLES
Toggles.ON_STYLES = ON_STYLES

---@param text string
---@return integer
local function char_count(text)
	local _, count = string.gsub(text or "", "[^\128-\191]", "")
	return count
end

local measured_w = setmetatable({}, { __mode = "k" })

---@param option ChecklistOption
---@param text_width (fun(text: string, size: number):number|nil)|nil
---@return number
local function cell_width(option, text_width)
	local cell_w = measured_w[option]
	if cell_w then
		return cell_w
	end
	local text_w = text_width and text_width(option.text, TEXT_SIZE)
	if not text_w then
		return (char_count(option.text) + CELL_PAD_CHARS) * CELL_CHAR_W
	end
	cell_w = math.ceil(text_w) + CELL_PAD * 2
	measured_w[option] = cell_w
	return cell_w
end

---@param x number
---@param y number
---@param w number
---@param h number
---@param ctrl FormControl
---@param text_width (fun(text: string, size: number):number|nil)|nil  the host's measure (Form's opts.text_width)
---@return TogglesParts
function Toggles.parts(x, y, w, h, ctrl, text_width)
	local items = ctrl.items or {}
	local band = Band.reset(BAND, x, w, 0, CELL_GAP)
	local out = {}
	for i = #items, 1, -1 do
		local option = items[i]

		if not option.legacy or ctrl.is_on(option.value) then
			local cell_w = cell_width(option, text_width)
			out[#out + 1] = {
				value = option.value,
				option = option,
				box = { x = Band.right(band, cell_w), y = y, w = cell_w, h = h },
			}
		end
	end
	local label_x, label_w = Band.rest(band)

	return {
		items = out,
		label_rect = { x = label_x, y = y, w = label_w, h = h },
	}
end

function Toggles.draw(d, ctrl, parts, z)
	local label = parts.label_rect
	d:text_left(ctrl.left_label or "", LABEL_SIZE, label.x, label.y, z + 1, label.w, label.h, COLOR.CTRL_TEXT, FONT)

	local live = d.left_pressed and not Field.disabled(ctrl)
	local pressed_value = nil
	for i = 1, #parts.items do
		local item = parts.items[i]
		local box = item.box
		local option = item.option
		local opts = ctrl.is_on(item.value) and ON_OPTS or OFF_OPTS

		opts.tooltip = option.tooltip or ctrl.tooltip

		local _, mousedown = Button.draw(d, option, box.x, box.y, z, box.w, box.h, option.text, opts)
		if mousedown and live then
			pressed_value = item.value
		end
	end
	return pressed_value
end

mod.hud_studio_toggles_component = Toggles

return Toggles
