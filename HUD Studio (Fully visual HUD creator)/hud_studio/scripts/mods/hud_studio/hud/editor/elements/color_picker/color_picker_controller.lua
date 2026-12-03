
local mod = get_mod("hud_studio")

if mod.hud_studio_color_picker_controller then
	return mod.hud_studio_color_picker_controller
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local ColorPicker = mod:core(mod.hud_studio_color_picker, "hud/editor/elements/color_picker/color_picker")
local Clipboard = mod.dl.clipboard
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")

---@class ColorPickerState
---@field ctrl table
---@field h number
---@field s number
---@field l number
---@field a number
---@field saved_index integer|nil
---@field parts RgbaParts|nil  the trigger's parts, stamped each frame it draws
---@field held number[]  the control's colour as the picker last read or wrote it
---@field cells table|nil  the gradient cells' cache (see ColorPicker.build_cells)

---@class ColorPickerCtx
---@field state ColorPickerState|nil  nil = closed
---@field close fun()
---@field edit fun(ctrl: table, value: any)  an undoable, saved write
---@field arm_drag fun(ctrl: table, region: string, box: table): table
---@field inline boolean|nil  the state is a host's own, not the popup's

local COLOR = C.COLOR

local CELL_OPTS = { sl = 24, slider = 44 }

local PALETTE = {
	saved_slot_sel_outline = { 255, 255, 255, 255 },
	saved_slot = { 255, 120, 120, 120 },
}

local function in_rect(px, py, r)
	return r and px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

local ColorPickerController = {}

---@param parts RgbaParts
---@return table box { x, y, w, h }
function ColorPickerController.box(parts)
	local sw = parts.swatch
	local y = sw.y + sw.h + 2
	local _, screen_h = HudScale.screen()
	local above = sw.y - 2 - ColorPicker.HEIGHT
	if y + ColorPicker.HEIGHT > screen_h and above >= 0 then
		y = above
	end
	return { x = sw.x, y = y, w = ColorPicker.WIDTH, h = ColorPicker.HEIGHT }
end

---@param state ColorPickerState
local function note(state, color)
	local held = state.held
	held[1], held[2], held[3], held[4] = color[1], color[2], color[3], color[4]
end

---@return integer|nil
local function saved_index_of(color)
	local list = ColorPickerController.saved()
	for i = 1, #list do
		local c = list[i]
		if c[1] == color[1] and c[2] == color[2] and c[3] == color[3] and c[4] == color[4] then
			return i
		end
	end
end

---@return ColorPickerState
function ColorPickerController.seed(ctrl)
	local color = ctrl.get()
	local h, s, l, a = mod.dl.colors.argb_to_hsla(color)
	local state = { ctrl = ctrl, h = h, s = s, l = l, a = a, held = {} }
	if color then
		note(state, color)
		state.saved_index = saved_index_of(color)
	end
	return state
end

---@param state ColorPickerState
function ColorPickerController.sync(state)
	local color, held = state.ctrl.get(), state.held
	if not color then
		return
	end
	if color[1] == held[1] and color[2] == held[2] and color[3] == held[3] and color[4] == held[4] then
		return
	end
	state.h, state.s, state.l, state.a = mod.dl.colors.argb_to_hsla(color)
	state.saved_index = saved_index_of(color)
	note(state, color)
end

local SAVED_KEY = "__hs_saved_colors"

local saved_cache = nil

---@return table[]
function ColorPickerController.saved()
	if saved_cache then
		return saved_cache
	end
	local list = {}
	local stored = mod:get(SAVED_KEY)
	if type(stored) == "string" then
		for entry in stored:gmatch("[^;]+") do
			local bytes = {}
			for n in entry:gmatch("%d+") do
				bytes[#bytes + 1] = math.min(tonumber(n), 255)
			end
			if #bytes == 4 then
				list[#list + 1] = bytes
			end
		end
	end
	saved_cache = list
	return list
end

local function store_saved(list)
	local entries = {}
	for i = 1, #list do
		local c = list[i]
		entries[i] = string.format("%d,%d,%d,%d", c[1], c[2], c[3], c[4])
	end
	saved_cache = list
	mod:set(SAVED_KEY, table.concat(entries, ";"))
end

function ColorPickerController.save_color(state, box)
	if not state then
		return
	end
	local lay = ColorPicker.layout(box.x, box.y, box.w, box.h)
	local list = ColorPickerController.saved()
	local color = mod.dl.colors.hsla_to_argb(state.h, state.s, state.l, state.a)
	local existing = saved_index_of(color)
	if existing then
		state.saved_index = existing
		return
	end
	if #list >= ColorPicker.saved_capacity(lay.saved) then
		mod:notify(mod:localize("cp_saved_full"))
		return
	end
	list[#list + 1] = color
	store_saved(list)
	state.saved_index = #list
end

function ColorPickerController.delete_color(state)
	local index = state and state.saved_index
	if not index then
		return
	end
	local list = ColorPickerController.saved()
	if list[index] then
		table.remove(list, index)
		store_saved(list)
	end
	state.saved_index = nil
end

---@return table|nil color
function ColorPickerController.pick_saved(state, index)
	local color = ColorPickerController.saved()[index]
	if not color or not state then
		return nil
	end
	state.h, state.s, state.l, state.a = mod.dl.colors.argb_to_hsla(color)
	state.saved_index = index
	note(state, color)

	return { color[1], color[2], color[3], color[4] }
end

---@return string|nil region, integer|nil index
function ColorPickerController.press_region(box, cx, cy)
	local lay = ColorPicker.layout(box.x, box.y, box.w, box.h)
	if in_rect(cx, cy, lay.hue) then
		return "hue"
	elseif in_rect(cx, cy, lay.alpha) then
		return "alpha"
	elseif in_rect(cx, cy, lay.sl) then
		return "sl"
	elseif in_rect(cx, cy, lay.button) then
		return "button"
	elseif in_rect(cx, cy, lay.saved) then
		local index = ColorPicker.saved_hit(lay.saved, cx, cy, #ColorPickerController.saved())
		return index and "saved" or nil, index
	end
	return nil
end

function ColorPickerController.apply(state, drag, cx, cy)
	if not state then
		return
	end

	state.saved_index = nil
	local lay = ColorPicker.layout(drag.box.x, drag.box.y, drag.box.w, drag.box.h)
	if drag.region == "hue" then
		state.h = ColorPicker.pos_to_hue(lay.hue, cy)
	elseif drag.region == "alpha" then
		state.a = ColorPicker.pos_to_alpha(lay.alpha, cy)
	else
		state.s, state.l = ColorPicker.pos_to_sl(lay.sl, cx, cy)
	end
	local color = mod.dl.colors.hsla_to_argb(state.h, state.s, state.l, state.a)
	note(state, color)
	drag.ctrl.set(color)
end

local function press(ctx, box, cx, cy)
	local state = ctx.state
	local region, index = ColorPickerController.press_region(box, cx, cy)
	if not region then
		return
	end
	if region == "saved" then
		local color = ColorPickerController.pick_saved(state, index)
		if color then
			ctx.edit(state.ctrl, color)
		end
		return
	end
	if region == "button" then
		if state.saved_index then
			ColorPickerController.delete_color(state)
		else
			ColorPickerController.save_color(state, box)
		end
		return
	end
	local drag = ctx.arm_drag(state.ctrl, region, box)
	if ctx.inline then

		drag.inline_state = state
	end
	ColorPickerController.apply(state, drag, cx, cy)
end

---@param quiet boolean?  no "copied" toast: the caller shows its own
function ColorPickerController.copy(ctrl, quiet)
	local color = ctrl.get()
	if not color then
		return
	end
	local text = string.format("{ %d, %d, %d, %d }", color[1] or 0, color[2] or 0, color[3] or 0, color[4] or 0)
	Clipboard.copy(text, not quiet and "generic" or nil)
end

function ColorPickerController.paste(ctx, ctrl)
	local text = Clipboard.paste()
	if text == "" then
		return
	end

	local bytes = {}
	for n in string.gmatch(text, "%-?%d+") do
		bytes[#bytes + 1] = tonumber(n)
		if #bytes > 4 then
			break 
		end
	end

	if #bytes ~= 4 then
		mod:notify(mod:localize("cp_clipboard_not_colour"))
		return
	end
	for i = 1, 4 do
		if bytes[i] < 0 or bytes[i] > 255 then
			mod:notify(mod:localize("cp_values_out_of_range"))
			return
		end
	end

	ctx.edit(ctrl, bytes)
	mod:notify(mod:localize("cp_pasted", bytes[1], bytes[2], bytes[3], bytes[4]))
end

local function draw_knob(d, x, y, z)
	local r = ColorPicker.PICKER_KNOB
	d:outline(x - r, y - r, z, r * 2, r * 2, COLOR.CTRL_BORDER)
	d:outline(x - r + 1, y - r + 1, z + 1, r * 2 - 2, r * 2 - 2, COLOR.TITLE_TEXT)
end

---@param d Draw
---@param box_hovered boolean
local function draw_saved(d, lay, state, z, box_hovered)
	local list = ColorPickerController.saved()
	local capacity = ColorPicker.saved_capacity(lay.saved)
	for i = 1, capacity do
		local slot = ColorPicker.saved_slot(lay.saved, i)
		local color = list[i]

		if color then
			d:rect_rounded(slot.x, slot.y, z + 1, slot.w, slot.h, color)
		else
			d:rect_rounded(slot.x, slot.y, z, slot.w, slot.h, color or PALETTE.saved_slot)
		end
		if state.saved_index == i then
			d:outline(slot.x, slot.y, z + 3, slot.w, slot.h, PALETTE.saved_slot_sel_outline, "round")
		end
	end

	local btn = lay.button
	local hovered = box_hovered and d:in_rect(btn.x, btn.y, btn.w, btn.h)
	d:rect(btn.x, btn.y, z, btn.w, btn.h, hovered and COLOR.STEP_BG_HOVER or COLOR.STEP_BG)
	d:outline(btn.x, btn.y, z + 1, btn.w, btn.h, COLOR.CTRL_BORDER)
	local label = state.saved_index and mod:localize("cp_delete_colour") or mod:localize("cp_save_colour")
	d:text_center(label, 12, btn.x, btn.y, z + 2, btn.w, btn.h, COLOR.STEP_TEXT)
end

---@param d Draw
---@param ctx ColorPickerCtx
---@param box table  { x, y, w, h }
---@param id string?  the box's press id; a second picker on screen needs its own
---@return boolean pressed  the box took a press this frame
function ColorPickerController.draw_body(d, ctx, box, z, id)
	local state = ctx.state
	ColorPickerController.sync(state)
	local lay = ColorPicker.layout(box.x, box.y, box.w, box.h)
	local box_hovered, _, _, pressed = CursorState.test(d, id or "color_picker", box.x, box.y, box.w, box.h, z)

	state.cells = state.cells or {}
	CELL_OPTS.cache = state.cells
	local cells = ColorPicker.build_cells(lay, state.h, state.s, state.l, state.a, CELL_OPTS)
	for i = 1, #cells.sl do
		local c = cells.sl[i]
		d:rect(c.x, c.y, z + 1, c.w, c.h, c.color)
	end
	for i = 1, #cells.hue do
		local c = cells.hue[i]
		d:rect(c.x, c.y, z + 1, c.w, c.h, c.color)
	end
	d:rect(lay.alpha.x, lay.alpha.y, z + 1, lay.alpha.w, lay.alpha.h, COLOR.CTRL_TEXT_MUTED)
	for i = 1, #cells.alpha do
		local c = cells.alpha[i]
		d:rect(c.x, c.y, z + 2, c.w, c.h, c.color)
	end

	d:outline(lay.sl.x, lay.sl.y, z + 3, lay.sl.w, lay.sl.h, COLOR.CTRL_BORDER)
	d:outline(lay.hue.x, lay.hue.y, z + 3, lay.hue.w, lay.hue.h, COLOR.CTRL_BORDER)
	d:outline(lay.alpha.x, lay.alpha.y, z + 3, lay.alpha.w, lay.alpha.h, COLOR.CTRL_BORDER)

	draw_knob(d, cells.knobs.sl.x, cells.knobs.sl.y, z + 4)
	draw_knob(d, cells.knobs.hue.x, cells.knobs.hue.y, z + 4)
	draw_knob(d, cells.knobs.alpha.x, cells.knobs.alpha.y, z + 4)

	draw_saved(d, lay, state, z + 1, box_hovered)

	if pressed then

		TextEdit.commit()
		ColorPickerController.sync(state)
		press(ctx, box, d.cx, d.cy)
	end
	return pressed
end

---@param d Draw
function ColorPickerController.draw_popup(d, ctx, z)
	local state = ctx.state
	if not (state and state.parts) then
		return
	end
	local box = ColorPickerController.box(state.parts)

	local owner = d.claim_owner
	d.claim_owner = "popup"
	PanelBody.draw(d, box, box.h, z, {
		full = true,
	})
	local pressed = ColorPickerController.draw_body(d, ctx, box, z)

	local on_box = d.hot_owner == "popup" or d.hot_owner_prev == "popup"
	d.claim_owner = owner

	d:outline(box.x, box.y, z + 5, box.w, box.h)

	if not pressed and state.shown and d.left_pressed and not on_box then
		ctx.close()
	end
	state.shown = true
end

mod.hud_studio_color_picker_controller = ColorPickerController

return ColorPickerController
