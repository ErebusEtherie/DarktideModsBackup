
local mod = get_mod("hud_studio")

if mod.hud_studio_darktide_map then
	return mod.hud_studio_darktide_map
end

local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local DropdownGrid = mod:core(mod.hud_studio_dropdown_grid_component, "hud/editor/elements/field/dropdown_grid")
local GridPlate = mod:core(mod.hud_studio_grid_plate, "hud/editor/elements/grid_plate/grid_plate")
local DarktideCanvasForm = mod:core(mod.hud_studio_darktide_canvas_form, "hud/editor/forms/darktide_canvas_form")
local SwatchDraws = mod:core(mod.hud_studio_darktide_swatch_draws, "hud/editor/elements/darktide_map/swatch_draws")

local PANEL = Constants.PANEL

local WIDTH = 640
local MAP_W = WIDTH - PANEL.PAD * 2
local MAP_H = math.floor(MAP_W * 9 / 16)

local POPUP_GAP = 2 
local SWATCH_COLUMNS = 4

local MAP_COLOR = { 255, 34, 34, 34 }
local MAP_OUTLINE = { 255, 62, 62, 62 }
local EXPANDED_OUTLINE = { 255, 175, 175, 255 }
local CARET_COLOR = { 255, 20, 20, 20 }

local CAPTION_SIZE = 11
local CAPTION_H = 12

local CAPTION_OVERHANG = 60
local CAPTION_ABOVE_COLOR = { 255, 170, 170, 170 }
local CAPTION_ON_LIT = { 255, 24, 24, 24 }
local CAPTION_ON_DARK = { 255, 150, 150, 150 }

---@type table<DarktideZoneState, { neutral: argb_table, hover: argb_table, outline: argb_table }>
local ZONE_COLORS = {
	on = { neutral = { 255, 150, 150, 150 }, hover = { 255, 175, 175, 175 }, outline = { 255, 200, 200, 200 } },
	partial = { neutral = { 255, 95, 95, 95 }, hover = { 255, 120, 120, 120 }, outline = { 255, 200, 200, 200 } },
	off = { neutral = { 255, 44, 44, 44 }, hover = { 255, 66, 66, 66 }, outline = { 255, 95, 95, 95 } },
	moved = { neutral = { 255, 110, 140, 200 }, hover = { 255, 135, 165, 225 }, outline = { 255, 200, 215, 255 } },
}

---@class DarktideMapState
---@field open boolean                  the panel is showing
---@field header table                  the PanelHeader opts: the close button
---@field canvas CanvasData|nil         what `zones` was built over
---@field zones DarktideZone[]|nil      cached per canvas
---@field expanded DarktideZone|nil     the zone whose popup is unfolded
---@field plate GridPlateState          a moved element's X / Y plate

local DarktideMap = {}

DarktideMap.WIDTH = WIDTH

---@param on_close fun()
---@return DarktideMapState
function DarktideMap.new(on_close)
	return {
		open = false,
		header = { close = { on_close_panel = on_close } },
		plate = GridPlate.new(),
	}
end

---@param state DarktideMapState
function DarktideMap.collapse(state)
	state.expanded = nil
	GridPlate.close(state.plate)
end

---@param state DarktideMapState
function DarktideMap.toggle(state)
	state.open = not state.open
	DarktideMap.collapse(state)
end

---@param state DarktideMapState
---@return DarktideZone|nil
function DarktideMap.expanded(state)
	return state.open and state.expanded or nil
end

---@return number
function DarktideMap.height()
	return PANEL.TITLE_H + PANEL.PAD + MAP_H + PANEL.PAD
end

---@type DropdownGridOpts
local GRID_OPTS = {
	columns = SWATCH_COLUMNS,
	selected = function(slot_state)
		return slot_state.option.value.ctrl.get() and true or false
	end,
}

---@param canvas CanvasData
---@return DarktideZone[]
local function build_zones(canvas)
	local zones = DarktideCanvasForm.zones(canvas)
	for i = 1, #zones do
		local zone = zones[i]
		zone.box = { x = 0, y = 0, w = 0, h = 0 }

		if zone.ctrl then
			zone.ctrl.owner = false
		end
		if zone.swatches then
			zone.options = {}
			for swatch_index = 1, #zone.swatches do
				local swatch = zone.swatches[swatch_index]
				swatch.ctrl.owner = false
				zone.options[swatch_index] = {
					value = swatch,
					text = swatch.label,
					slot_draw = SwatchDraws.get(swatch.id, swatch.label),
				}
			end
		end
	end
	return zones
end

---@param state DarktideMapState
---@param canvas CanvasData
---@param panel EditorPanel
function DarktideMap.layout(state, canvas, panel)
	if not state.open then
		return
	end
	if state.canvas ~= canvas then
		state.canvas = canvas
		state.zones = build_zones(canvas)
		DarktideMap.collapse(state)
	end

	local map_x, map_y = panel.x + PANEL.PAD, panel.y + PANEL.TITLE_H + PANEL.PAD
	local zones = state.zones
	for i = 1, #zones do
		local rect, box = zones[i].rect, zones[i].box
		box.x = map_x + math.floor(rect[1] * MAP_W)
		box.y = map_y + math.floor(rect[2] * MAP_H)
		box.w = math.floor(rect[3] * MAP_W)
		box.h = math.floor(rect[4] * MAP_H)
	end

	local expanded = state.expanded
	if expanded and expanded.offset then
		local box = expanded.box
		GridPlate.layout(state.plate, canvas, box.x, box.y + box.h + POPUP_GAP, DarktideCanvasForm.build)
	end
end

---@param state DarktideMapState
---@param zone DarktideZone
---@param field_ctx FieldCtx
local function press_zone(state, zone, field_ctx)
	if zone.ctrl then
		field_ctx.edit(zone.ctrl, not zone.ctrl.get())
		return
	end
	local unfold = state.expanded ~= zone
	DarktideMap.collapse(state)
	if unfold then
		state.expanded = zone
		if zone.offset then

			state.plate.open = zone.offset
		else

			DropdownGrid.forget(zone)
		end
	end
end

---@param d Draw
---@param state DarktideMapState
---@param panel EditorPanel
---@param z number
---@param dragging boolean
---@param field_ctx FieldCtx
function DarktideMap.draw(d, state, panel, z, dragging, field_ctx)
	if not state.open or not state.zones then
		return
	end
	PanelBody.draw(d, panel, DarktideMap.height(), z)
	PanelHeader.draw(d, panel, z, dragging, state.header)

	local map_x, map_y = panel.x + PANEL.PAD, panel.y + PANEL.TITLE_H + PANEL.PAD
	d:rect(map_x, map_y, z + 1, MAP_W, MAP_H, MAP_COLOR)
	d:outline(map_x, map_y, z + 2, MAP_W, MAP_H, MAP_OUTLINE)

	local zones = state.zones
	for i = 1, #zones do
		local zone = zones[i]
		local box = zone.box
		local hovered, _, _, pressed = CursorState.test(d, zone, box.x, box.y, box.w, box.h, z + 3)
		local zone_state = DarktideCanvasForm.zone_state(zone, state.canvas)
		local colors = ZONE_COLORS[zone_state]
		local is_expanded = state.expanded == zone

		d:rect(box.x, box.y, z + 3, box.w, box.h, hovered and colors.hover or colors.neutral)
		d:outline(
			box.x,
			box.y,
			z + 5,
			box.w,
			box.h,
			is_expanded and EXPANDED_OUTLINE or colors.outline,
			is_expanded and "thick" or "thin"
		)
		if zone.caption_place == "above" then
			d:text_center(
				zone.caption,
				CAPTION_SIZE,
				box.x - CAPTION_OVERHANG,
				box.y - CAPTION_H - 1,
				z + 4,
				box.w + CAPTION_OVERHANG * 2,
				CAPTION_H,
				CAPTION_ABOVE_COLOR
			)
		else
			local ink = zone_state == "off" and CAPTION_ON_DARK or CAPTION_ON_LIT
			d:text_center_fit(zone.caption, CAPTION_SIZE, box.x, box.y, z + 4, box.w, box.h, ink, nil, nil, 4)
		end

		if not zone.ctrl then
			d:caret(box.x + box.w * 0.5 - 12, box.y + box.h * 0.5 - 12, z + 4, is_expanded, CARET_COLOR)
		end

		if hovered and not is_expanded then
			local is_on = nil
			if zone.ctrl then
				is_on = zone.ctrl.get() and true or false
			end
			Tooltip.draw(d, Tooltip.loc("dt_canvas_" .. zone.id, is_on))
		end
		if pressed then
			press_zone(state, zone, field_ctx)
		end
	end
end

---@param d Draw
---@param state DarktideMapState
---@param z number
---@param field_ctx FieldCtx
function DarktideMap.draw_popup(d, state, z, field_ctx)
	local zone = DarktideMap.expanded(state)
	if not zone then
		return
	end
	if zone.offset then
		GridPlate.draw(d, state.plate, z, field_ctx)
		return
	end
	local box = zone.box
	local clicked, swatch = DropdownGrid.draw(d, zone, box.x, box.y + box.h + POPUP_GAP, z, zone.options, GRID_OPTS)
	if clicked then
		field_ctx.edit(swatch.ctrl, not swatch.ctrl.get())
	end
end

mod.hud_studio_darktide_map = DarktideMap

return DarktideMap
