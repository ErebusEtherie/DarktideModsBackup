
local mod = get_mod("hud_studio")

if mod.hud_studio_image_area_component then
	return mod.hud_studio_image_area_component
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local CloseButton = mod:core(mod.hud_studio_close_button_component, "hud/editor/elements/button/close_button")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local PAD = 4 
local PLUS_SIZE = 32
local PLUS_THICKNESS = 4 
local CAPTION_H = 20
local CAPTION_GAP = 6 
local CAPTION_FONT_SIZE = 13
local REMOVE_SIZE = 18
local REMOVE_INSET = 4

local COLOR = {
	HOVER = { 25, 0, 0, 0 }, 
	DIM = { 140, 0, 0, 0 }, 
	PLUS = C.COLOR.ROW_TEXT,
	CAPTION = C.COLOR.NOTE_TEXT,
}

local ImageArea = {}

local function draw_plus(d, cx, cy, z, color)
	local half, bar = PLUS_SIZE / 2, PLUS_THICKNESS / 2
	d:rect(cx - bar, cy - half, z, PLUS_THICKNESS, PLUS_SIZE, color)
	d:rect(cx - half, cy - bar, z, PLUS_SIZE, PLUS_THICKNESS, color)
end

function ImageArea.draw(d, id, rect, z, opts)
	local x, y, w, h = rect.x, rect.y, rect.w, rect.h
	local material = opts.image and CompositeMaterial.drawable(opts.image, d.ui_renderer)
	local image_w, image_h = opts.image_w, opts.image_h
	local has_image = material ~= nil and image_w and image_h and image_w > 0 and image_h > 0

	local hovered, clicked = CursorState.test(d, id, x, y, w, h, z)
	if hovered then
		d:rect(x, y, z, w, h, COLOR.HOVER)
	end

	local cx, cy = x + math.floor(w / 2), y + math.floor(h / 2)
	if has_image then
		local scale = math.min((w - PAD * 2) / image_w, (h - PAD * 2) / image_h)
		local fit_w, fit_h = math.floor(image_w * scale), math.floor(image_h * scale)
		local image_x, image_y = cx - math.floor(fit_w / 2), cy - math.floor(fit_h / 2)
		d:texture(material, image_x, image_y, z + 1, fit_w, fit_h)
		if hovered then
			d:rect(image_x, image_y, z + 2, fit_w, fit_h, COLOR.DIM)
			draw_plus(d, cx, cy, z + 3, COLOR.PLUS)
		end
	else

		local plus_cy = cy - math.floor((CAPTION_GAP + CAPTION_H) / 2)
		draw_plus(d, cx, plus_cy, z + 3, COLOR.PLUS)
		if opts.caption then
			local caption_y = plus_cy + PLUS_SIZE / 2 + CAPTION_GAP
			d:text_center(opts.caption, CAPTION_FONT_SIZE, x, caption_y, z + 3, w, CAPTION_H, COLOR.CAPTION)
		end
	end
	d:outline(x, y, z + 4, w, h, nil, "round")

	if has_image and opts.on_remove then
		local remove = ImageArea.remove_rect(rect)
		CloseButton.draw(d, remove, z + 5, { id = id, tooltip = opts.remove_tooltip, on_click = opts.on_remove })
	end

	if hovered and opts.tooltip then
		Tooltip.draw(d, opts.tooltip)
	end
	if clicked and opts.on_click then
		opts.on_click()
	end
end

local CONTROL_OPTS = {}

function ImageArea.draw_control(d, ctrl, box, z)
	local opts = CONTROL_OPTS
	opts.image, opts.image_w, opts.image_h = ctrl.get()
	opts.caption = ctrl.text
	opts.tooltip = ctrl.tooltip
	opts.remove_tooltip = ctrl.remove_tooltip
	opts.on_click = ctrl.on_click
	opts.on_remove = ctrl.on_remove
	ImageArea.draw(d, ctrl.token, box, z, opts)
end

local REMOVE_RECT = { x = 0, y = 0, w = REMOVE_SIZE, h = REMOVE_SIZE }

function ImageArea.remove_rect(rect)
	REMOVE_RECT.x = rect.x + rect.w - REMOVE_SIZE - REMOVE_INSET
	REMOVE_RECT.y = rect.y + REMOVE_INSET
	return REMOVE_RECT
end

mod.hud_studio_image_area_component = ImageArea

return ImageArea
