
local mod = get_mod("hud_studio")

if mod.hud_studio_darktide_swatch_draws then
	return mod.hud_studio_darktide_swatch_draws
end

local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local ProgressBar = mod:core(mod.hud_studio_nodes_progress_bar, "blocks/node_types/progress_bar")

local COLOR_SHOWN = { 255, 232, 232, 232 }
local COLOR_HIDDEN = { 255, 110, 110, 110 }
local BAR_BG_COLOR = { 255, 25, 25, 25 }
local BAR_COLOR = ProgressBar.default_color()

local BAR_REST_FRACTION = 0.6
local BAR_FILL_SECONDS = 1
local BAR_PAUSE_SECONDS = 0.2

local BAR_HOVER_STALE_SECONDS = 0.1

local BAR_SEGMENT_GAP = 30

---@param slot_state DropdownGridSlotState
---@return argb_table
local function color(slot_state)
	return slot_state.selected and COLOR_SHOWN or COLOR_HIDDEN
end

local BAR_VALUES = { current = BAR_REST_FRACTION, max = 1 }

local hovered_bars = nil
local hover_started = 0
local hover_last_seen = 0

---@param d Draw
---@param list SwatchBar[]
---@param hovered boolean
---@return number fraction
local function fill_fraction(d, list, hovered)
	if not hovered then
		return BAR_REST_FRACTION
	end
	local now = d.t or 0
	if hovered_bars ~= list or now - hover_last_seen > BAR_HOVER_STALE_SECONDS then
		hovered_bars, hover_started = list, now
	end
	hover_last_seen = now
	local cycle = (now - hover_started) % (BAR_FILL_SECONDS + BAR_PAUSE_SECONDS)
	return math.min(cycle, BAR_FILL_SECONDS) / BAR_FILL_SECONDS
end

---@class SwatchBar
---@field style table   the progress bar style drawn
---@field box number[]  { x, y, w, h } as fractions of the swatch

---@param shape string        "straight" | "curved" | "ring"
---@param orientation string
---@param extra table|nil     further bar style
---@param box number[]|nil    the whole swatch when omitted
---@return SwatchBar
local function bar(shape, orientation, extra, box)
	local style = {
		shape = shape,
		orientation = orientation,
		bg_color = BAR_BG_COLOR,
		segment_gap = BAR_SEGMENT_GAP,
		size = { 0, 0 },
	}
	for key, value in pairs(extra or {}) do
		style[key] = value
	end
	return { style = style, box = box or { 0, 0, 1, 1 } }
end

---@param list SwatchBar[]
---@return DropdownGridSlotDrawCallback
local function bars(list)
	return function(x, y, z, w, h, slot_state)
		local d = slot_state.draw
		BAR_VALUES.current = fill_fraction(d, list, slot_state.hovered)
		for i = 1, #list do
			local style, box = list[i].style, list[i].box
			local material = ProgressBar.implicit_material(BAR_VALUES, style)
			if not material or MaterialDeps.ready_to_draw(material) then
				style.color = slot_state.selected and BAR_COLOR or COLOR_HIDDEN
				style.size[1], style.size[2] = w * box[3], h * box[4]
				ProgressBar.draw(d.ui_renderer, x + w * box[1], y + h * box[2], z, 1, BAR_VALUES, style)
			end
		end
	end
end

---@type table<string, DropdownGridSlotDrawCallback>
local DRAWS = {}

local RIGHT_ARC_BOX = { 0.25, 0, 0.5, 1 }

DRAWS.weapon_charge_up = bars({ bar("ring", "ring_right", nil, RIGHT_ARC_BOX) })

local COUNTER_OVERDRAW = 3

---@param orientation string
---@param segments integer
---@param box number[]|nil
---@return DropdownGridSlotDrawCallback
local function counter(orientation, segments, box)

	local arc = bar("curved", orientation, {
		segments = segments,
		outline_thickness = 0,
		outline_color = { 0, 255, 255, 255 },
	}, box)
	local list = {}
	for i = 1, COUNTER_OVERDRAW do
		list[i] = arc
	end
	return bars(list)
end

DRAWS.weapon_heat = counter("curved_bottom_right", 1)
DRAWS.weapon_special_charges = counter("semicircle_right", 6, RIGHT_ARC_BOX)
DRAWS.force_greatsword_charge = counter("semicircle_right", 2, RIGHT_ARC_BOX)

local SwatchDraws = {}

---@param id string
---@param label string
---@return DropdownGridSlotDrawCallback
function SwatchDraws.get(id, label)
	return DRAWS[id]
		or function(x, y, z, w, h, slot_state)
			slot_state.draw:text_center_fit(label, 12, x, y, z, w, h, color(slot_state))
		end
end

mod.hud_studio_darktide_swatch_draws = SwatchDraws

return SwatchDraws
