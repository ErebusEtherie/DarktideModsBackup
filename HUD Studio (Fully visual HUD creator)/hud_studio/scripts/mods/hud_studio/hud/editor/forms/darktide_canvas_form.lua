---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_darktide_canvas_form then
	return mod.hud_studio_darktide_canvas_form
end

local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

---@class DarktideSwatch
---@field id string          keys canvas.vanilla and the swatch's draw
---@field label string
---@field ctrl FormControl   the show / hide toggle

---@class DarktideZone
---@field id string
---@field label string
---@field rect number[]                  { x, y, w, h } as fractions of the screen
---@field caption string                 the short name drawn on the map
---@field caption_place "above"|"inside"
---@field ctrl FormControl|nil           a toggle zone's control
---@field swatches DarktideSwatch[]|nil  a group zone's members
---@field offset string|nil              a moved element: the canvas field holding its { x, y }
---@field box Rect|nil                   this frame's rect (set by darktide_map)
---@field options DropdownGridOption[]|nil  a group's grid options (set by darktide_map)

local ZONES = {
	{ id = "player_4", rect = { 0.02, 0.57, 0.18, 0.07 }, caption = "inside" },
	{ id = "player_3", rect = { 0.02, 0.66, 0.18, 0.07 }, caption = "inside" },
	{ id = "player_2", rect = { 0.02, 0.75, 0.18, 0.07 }, caption = "inside" },
	{ id = "player_1", rect = { 0.02, 0.84, 0.22, 0.11 }, caption = "inside" },
	{
		id = "crosshair",
		rect = { 0.45, 0.30, 0.10, 0.18 },
		caption = "above",
		swatches = { "weapon_charge_up", "weapon_heat", "weapon_special_charges", "force_greatsword_charge" },
	},
	{ id = "dodge_stamina", rect = { 0.415, 0.64, 0.17, 0.05 }, caption = "inside" },
	{ id = "peril", rect = { 0.459, 0.51, 0.08, 0.08 }, caption = "inside" },
	{ id = "subtitles", rect = { 0.29, 0.76, 0.45, 0.05 }, caption = "inside" },
	{ id = "move_buffs", rect = { 0.25, 0.9, 0.34, 0.05 }, caption = "above", offset = "buffs_offset" },
	{ id = "move_killfeed", rect = { 0.02, 0.08, 0.17, 0.12 }, caption = "above", offset = "killfeed_offset" },
	{ id = "move_chat", rect = { 0.03, 0.32, 0.26, 0.22 }, caption = "inside", offset = "chat_offset" },
	{ id = "move_objectives", rect = { 0.80, 0.08, 0.17, 0.12 }, caption = "above", offset = "objectives_offset" },
	{
		id = "move_objective_popup",
		rect = { 0.39, 0.17, 0.22, 0.05 },
		caption = "above",
		offset = "objective_popup_offset",
	},
	{ id = "equipment", rect = { 0.83, 0.75, 0.15, 0.2 }, caption = "inside" },
	{ id = "ability", rect = { 0.75, 0.84, 0.07, 0.11 }, caption = "inside" },
}

local OFFSET_LIMIT = 2000

local DarktideCanvasForm = {}

local function is_shown(canvas, id)
	local set = canvas.vanilla
	return not (set and set[id] == false)
end

---@param canvas CanvasData
---@param id string
---@return FormControl
local function toggle(canvas, id)
	return Control.checkbox({
		label = mod:localize("dt_canvas_" .. id),
		get = function()
			return is_shown(canvas, id)
		end,
		set = function(on)
			canvas.vanilla = canvas.vanilla or {}

			if on then
				canvas.vanilla[id] = nil
			else
				canvas.vanilla[id] = false
			end

			mod.hud_studio_vanilla_hud.sync()
		end,
	})
end

---@param canvas CanvasData
---@return DarktideZone[]
function DarktideCanvasForm.zones(canvas)
	local zones = {}
	for i = 1, #ZONES do
		local spec = ZONES[i]
		---@type DarktideZone
		local zone = {
			id = spec.id,
			label = mod:localize("dt_canvas_" .. spec.id),
			rect = spec.rect,
			caption = mod:localize("dt_canvas_" .. spec.id .. "_caption"),
			caption_place = spec.caption,
			offset = spec.offset,
		}
		if spec.swatches then
			zone.swatches = {}
			for swatch_index = 1, #spec.swatches do
				local ctrl = toggle(canvas, spec.swatches[swatch_index])
				zone.swatches[swatch_index] = { id = spec.swatches[swatch_index], label = ctrl.label, ctrl = ctrl }
			end
		elseif not spec.offset then
			zone.ctrl = toggle(canvas, spec.id)
		end
		zones[i] = zone
	end
	return zones
end

---@param canvas CanvasData
---@param field string  a zone's `offset`
---@return boolean
function DarktideCanvasForm.moved(canvas, field)
	local offset = canvas[field]
	return offset ~= nil and ((offset[1] or 0) ~= 0 or (offset[2] or 0) ~= 0)
end

local function offset_number(canvas, field, index, label)
	local ctrl = Rows.number(Rows.sub_handle(Rows.handle(canvas), field, { 0, 0 }), index, {
		label = label,
		token = "canvas/" .. field .. "." .. index,
		step = 1,
		min = -OFFSET_LIMIT,
		max = OFFSET_LIMIT,
		decimals = 0,
	})
	local write = ctrl.set
	ctrl.set = function(value)
		write(value)
		if not DarktideCanvasForm.moved(canvas, field) then
			canvas[field] = nil
		end

		mod.hud_studio_vanilla_hud.sync()
	end
	return ctrl
end

---@param canvas CanvasData
---@param field string|nil  a zone's `offset`; the buff row's by default
---@return FormSection[]
function DarktideCanvasForm.build(canvas, field)
	field = field or "buffs_offset"
	return {
		{
			key = "darktide",
			flat = true,
			rows = { { offset_number(canvas, field, 1, "X"), offset_number(canvas, field, 2, "Y") } },
		},
	}
end

---@alias DarktideZoneState "on"|"partial"|"off"|"moved"

---@param zone DarktideZone
---@param canvas CanvasData
---@return DarktideZoneState
function DarktideCanvasForm.zone_state(zone, canvas)
	if zone.offset then
		return DarktideCanvasForm.moved(canvas, zone.offset) and "moved" or "on"
	end
	if zone.ctrl then
		return zone.ctrl.get() and "on" or "off"
	end
	local shown = 0
	for i = 1, #zone.swatches do
		if zone.swatches[i].ctrl.get() then
			shown = shown + 1
		end
	end
	return (shown == #zone.swatches and "on") or (shown == 0 and "off") or "partial"
end

mod.hud_studio_darktide_canvas_form = DarktideCanvasForm

return DarktideCanvasForm
