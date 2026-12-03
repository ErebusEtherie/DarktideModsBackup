
local mod = get_mod("hud_studio")

if mod.hud_studio_field_popups then
	return mod.hud_studio_field_popups
end

local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local DropdownController =mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local ColorPickerController =
	mod:core(mod.hud_studio_color_picker_controller, "hud/editor/elements/color_picker/color_picker_controller")
local GlyphPicker = mod:core(mod.hud_studio_glyph_picker, "hud/editor/elements/glyph_picker/glyph_picker")

local Popups = {}

local dropdown = nil

local picker = nil

local glyphs = nil

---@type FieldTextboxPress|nil
local field_press_textbox = nil

local dropdown_ctx = {
	close = function()
		dropdown = nil
	end,

	press_textbox = function(ctrl, box)
		if field_press_textbox then
			field_press_textbox(ctrl, box, false)
		end
	end,
}

local function dropdown_inputs(ctx)
	dropdown_ctx.state = dropdown
	dropdown_ctx.opts = dropdown and dropdown.opts or nil
	dropdown_ctx.edit = ctx.edit
	dropdown_ctx.press_button = ctx.press_button
	field_press_textbox = ctx.press_textbox
	return dropdown_ctx
end

local picker_ctx = {

	close = function()
		local channels = picker and picker.ctrl.channels
		for i = 1, channels and #channels or 0 do
			TextEdit.commit_if(channels[i].token)
		end
		picker = nil
	end,
}

local function picker_inputs(ctx)
	picker_ctx.state = picker
	picker_ctx.inline = nil
	picker_ctx.edit = ctx.edit
	picker_ctx.arm_drag = ctx.arm_colorpick
	return picker_ctx
end

local glyphs_ctx = {
	close = function()
		glyphs = nil
	end,
}

function Popups.inline_picker_inputs(ctx, state)
	local inputs = picker_inputs(ctx)
	inputs.state = state
	inputs.inline = true
	return inputs
end

function Popups.dropdown_open(ctrl)
	return dropdown ~= nil and dropdown.ctrl == ctrl
end

function Popups.toggle_dropdown(ctrl)
	if Popups.dropdown_open(ctrl) then
		dropdown = nil
		return
	end
	TextEdit.commit()
	picker = nil
	glyphs = nil
	dropdown = DropdownController.open_state(ctrl)
end

function Popups.toggle_colorpicker(ctrl)
	if picker and picker.ctrl == ctrl then
		picker = nil
		return
	end
	TextEdit.commit()
	dropdown = nil
	glyphs = nil
	picker = ColorPickerController.seed(ctrl)
end

function Popups.open_colorpicker(ctrl)
	if picker and picker.ctrl == ctrl then

		picker.shown = false
		return
	end
	dropdown = nil
	glyphs = nil
	picker = ColorPickerController.seed(ctrl)
end

function Popups.glyphs_open(ctrl)
	return glyphs ~= nil and glyphs.ctrl == ctrl
end

function Popups.toggle_glyphs(ctrl)
	if glyphs and glyphs.ctrl == ctrl then
		glyphs = nil
		return
	end
	TextEdit.commit()
	dropdown = nil
	picker = nil
	glyphs = { ctrl = ctrl }
end

function Popups.open_glyph_board(anchor, on_pick, current)
	TextEdit.commit()
	dropdown = nil
	picker = nil
	glyphs = { anchor = anchor, on_pick = on_pick, current = current }
end

function Popups.dismiss()
	dropdown = nil
	picker = nil
	glyphs = nil
end

function Popups.track(item)
	local ctrl = item.ctrl
	if dropdown and dropdown.ctrl == ctrl then
		dropdown.parts = item.parts

		dropdown.opts = item.popup_opts
		dropdown.seen = true
	end

	local dictionary = ctrl.dictionary
	if dropdown and dictionary and dropdown.ctrl == dictionary then
		local box = item.parts.box
		local wide = dropdown.wide_parts or { box = {} }
		dropdown.wide_parts = wide
		wide.box.x, wide.box.y, wide.box.h = box.x, box.y, box.h
		wide.box.w = box.w + (dictionary.popup_extra_w or 0)
		dropdown.parts = wide
		dropdown.seen = true
	end
	if picker and picker.ctrl == ctrl then
		picker.parts = item.parts
		picker.seen = true
	end
	if glyphs and glyphs.ctrl == ctrl then
		glyphs.parts = item.parts
		glyphs.seen = true
	end
end

function Popups.is_open()
	return dropdown ~= nil or picker ~= nil or glyphs ~= nil
end

function Popups.update(ctx, d)
	local inputs = dropdown_inputs(ctx)
	if dropdown then
		DropdownController.handle_scroll(inputs, d)
	end
	DropdownController.update(inputs)
	GlyphPicker.update(glyphs)
end

function Popups.draw(d, ctx, z)
	if dropdown then
		if dropdown.seen then
			dropdown.seen = false
			DropdownController.draw_popup(d, dropdown_inputs(ctx), z)
		else
			dropdown = nil
		end
	end
	if picker then
		if picker.seen then
			picker.seen = false
			ColorPickerController.draw_popup(d, picker_inputs(ctx), z)
		else
			picker = nil
		end
	end
	if glyphs then

		if glyphs.seen or glyphs.anchor then
			glyphs.seen = false
			glyphs_ctx.state = glyphs
			glyphs_ctx.edit = ctx.edit
			glyphs_ctx.press_textbox = ctx.press_textbox
			GlyphPicker.draw_popup(d, glyphs_ctx, z)
		else
			glyphs = nil
		end
	end
end

function Popups.apply_colorpick(drag, cx, cy)

	ColorPickerController.apply(drag.inline_state or picker, drag, cx, cy)
end

mod.hud_studio_field_popups = Popups

return Popups
