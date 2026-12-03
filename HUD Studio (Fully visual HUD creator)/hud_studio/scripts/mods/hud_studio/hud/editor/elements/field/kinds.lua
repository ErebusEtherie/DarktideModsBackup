
local mod = get_mod("hud_studio")

if mod.hud_studio_field_kinds then
	return mod.hud_studio_field_kinds
end

local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Label = mod:core(mod.hud_studio_label_component, "hud/editor/elements/field/label")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Numeric = mod:core(mod.hud_studio_numeric_component, "hud/editor/elements/field/numeric")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local Checkbox = mod:core(mod.hud_studio_checkbox_component, "hud/editor/elements/field/checkbox")
local Checklist = mod:core(mod.hud_studio_checklist_component, "hud/editor/elements/field/checklist")
local Toggles = mod:core(mod.hud_studio_toggles_component, "hud/editor/elements/field/toggles")
local Rgba = mod:core(mod.hud_studio_rgba_component, "hud/editor/elements/field/rgba")
local ColorSwatch = mod:core(mod.hud_studio_color_swatch_component, "hud/editor/elements/field/color_swatch")
local ImageArea = mod:core(mod.hud_studio_image_area_component, "hud/editor/elements/field/image_area")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local SidePanel = mod:core(mod.hud_studio_side_panel_component, "hud/editor/elements/panel/side_panel")
local ColorPickerController =
	mod:core(mod.hud_studio_color_picker_controller, "hud/editor/elements/color_picker/color_picker_controller")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local ThresholdBar =
	mod:core(mod.hud_studio_threshold_bar_component, "hud/editor/elements/threshold_designer/threshold_bar")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")
local TimingBlock = mod:core(mod.hud_studio_timing_block_component, "hud/editor/elements/field/timing_block")
local EventCard = mod:core(mod.hud_studio_event_card_component, "hud/editor/elements/field/event_card")
local VariableCard = mod:core(mod.hud_studio_variable_card_component, "hud/editor/elements/field/variable_card")
local Clipboard = mod.dl.clipboard
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local LegacyLeaves = mod:core(mod.hud_studio_legacy_leaves, "sources/legacy_leaves")
local History = mod:core(mod.hud_studio_history, "document/history")

---@alias FieldCtrlAction fun(ctrl: FormControl)
---@alias FieldValueAction fun(ctrl: FormControl, value: any)
---@alias FieldTextboxPress fun(ctrl: FormControl, box: Rect, is_numeric: boolean)
---@alias FieldStepArm fun(ctrl: FormControl, direction: integer)
---@alias FieldKindDraw fun(d: Draw, item: FormItem, z: number, ctx: FieldCtx)
---@alias FieldKindParts fun(x: number, y: number, w: number, h: number, ctrl: FormControl): table
---@alias FieldKindClipboard fun(ctx: FieldCtx, ctrl: FormControl)

---@class FieldCtx

---@field edit FieldValueAction

---@field toggle FieldValueAction

---@field press_button FieldCtrlAction

---@field press_textbox FieldTextboxPress

---@field arm_numstep FieldStepArm

---@field wheel_numstep FieldStepArm

---@field arm_colorpick fun(ctrl: FormControl, region: string, box: Rect): ColorPickDrag

---@field open_thresholds FieldCtrlAction
---@field open_conditions FieldCtrlAction
---@field copy_conditions FieldCtrlAction
---@field paste_conditions FieldCtrlAction

---@class FieldKind
---@field draw FieldKindDraw

---@field parts FieldKindParts|nil

---@field own_tooltip boolean|nil

---@field static boolean|nil

---@field height number|(fun(ctrl: FormControl): number)|nil

---@field partial boolean|nil

---@field copy FieldKindClipboard|nil
---@field paste FieldKindClipboard|nil

---@field can_paste (fun(): boolean)|nil

local Kinds = {}

---@return FieldBoxParts
local function box_parts(x, y, w, h)
	return { box = { x = x, y = y, w = w, h = h } }
end

---@param item FormItem
---@return string
local function button_id(item)
	return "field_btn/" .. tostring(item.ctrl.field or item.key or "?")
end

---@param ctrl FormControl
---@param ctx FieldCtx
local function cycle_field(ctrl, ctx)
	local options = type(ctrl.options) == "function" and ctrl.options() or ctrl.options
	if not options or #options == 0 then
		return
	end
	local current = ctrl.get()
	local next_index = 1
	for i = 1, #options do
		if options[i].value == current then
			next_index = i % #options + 1
			break
		end
	end
	TextEdit.commit()
	ctx.edit(ctrl, options[next_index].value)
end

---@type ButtonOpts
local BUTTON_OPTS = {}
local NO_OPTS = {}

local FORM_STYLES = Button.styles.form

local GLYPH_GAP = 4

local GLYPH_FACE = ""
local GLYPH_OPTS = {
	styles = FORM_STYLES,
	tooltip = { id = "glyph_picker_open_tooltip" },
	icon = EditorIcons.draw_glyph_board_icon,
}

local GLYPH_CORNER_SIZE = 22
local GLYPH_CORNER_INSET = 2
local GLYPH_CORNER_OPTS = {
	styles = {
		backing = { neutral = { color = PanelBody.COLOR.BODY } },
		outline = { neutral = true },
	},
	tooltip = GLYPH_OPTS.tooltip,
	icon = GLYPH_OPTS.icon,
}

---@return Rect
local function glyph_corner(x, y, w, h)
	local edge = GLYPH_CORNER_SIZE + GLYPH_CORNER_INSET
	return { x = x + w - edge, y = y + h - edge, w = GLYPH_CORNER_SIZE, h = GLYPH_CORNER_SIZE }
end

local DICTIONARY_W = 72
local DICTIONARY_FACE = mod:localize("dictionary_search_button") .. " " .. mod.dl.icons.icons.magnifying_glass
local DICTIONARY_TINT = { 255, 220, 145, 75 }
local DICTIONARY_OPTS = {
	styles = { text = { neutral = { color = DICTIONARY_TINT } }, outline = FORM_STYLES.outline },
	tooltip = { id = "dictionary_open_tooltip" },
}

local SIDE_PANEL_OPTS = {
	styles = DICTIONARY_OPTS.styles,
	tooltip = { id = "side_panel_open_tooltip" },
}

local GLYPH_IDS = setmetatable({}, { __mode = "k" })

---@param ctrl FormControl
---@return string
local function glyph_id(ctrl)
	local id = GLYPH_IDS[ctrl]
	if not id then
		id = tostring(ctrl.token or ctrl) .. "/glyph_picker"
		GLYPH_IDS[ctrl] = id
	end
	return id
end

---@param d Draw
---@param ctrl FormControl
---@param glyph Rect
---@param z number
---@param opts table  DICTIONARY_OPTS / SIDE_PANEL_OPTS
---@return boolean
local function search_button_pressed(d, ctrl, glyph, z, opts)
	opts.disabled = ctrl.disabled
	local _, mousedown = Button.draw(d, glyph_id(ctrl), glyph.x, glyph.y, z, glyph.w, glyph.h, DICTIONARY_FACE, opts)
	return mousedown and d.left_pressed or false
end

local function draw_dictionary_button(d, ctrl, glyph, z)
	if search_button_pressed(d, ctrl, glyph, z, DICTIONARY_OPTS) then
		local dictionary = ctrl.dictionary

		dictionary.owner = ctrl.owner
		Popups.toggle_dropdown(dictionary)
	end
end

local RULE_COLOR = { 255, 108, 108, 108 } 
local RULE_H = 1

local THRESHOLDS_OPTS = { tooltip = { id = "thresholds_open_tooltip" }, styles = FORM_STYLES }
local CONDITIONS_OPTS = { tooltip = { id = "cb_open_tooltip" }, styles = FORM_STYLES }
local DISABLED_ALPHA = 0.5

local member_faded = false

local window_top, window_bottom, window_foot = nil, nil, nil

---@param member FormItem
---@return boolean
local function member_shown(member)
	return PropertyCard.shown(member.unit, window_top, window_bottom)
end

---@param d Draw
---@param ctrl FormControl
---@return number? full_alpha
local function fade_if_disabled(d, ctrl)
	if member_faded or not Field.disabled(ctrl) then
		return nil
	end
	local full_alpha = d:alpha()
	d:set_alpha(full_alpha * DISABLED_ALPHA)
	return full_alpha
end

---@type ThresholdBarOpts
local THRESHOLD_BAR_OPTS = {}

---@type PropertyCardParts
local function member_parts(member, x, y, w, h)
	return Kinds.parts(member.kind, x, y, w, h, member)
end

---@type table<FormRowKind, FieldKind>
local KINDS = {
	readonly = {
		static = true,
		draw = function(d, item, z)
			Label.readonly(d, item.ctrl_rect, item.ctrl.value() or "", z + 1)
		end,
	},

	note = {
		static = true,
		draw = function(d, item, z)
			local text, error = Label.note_text(item.ctrl)
			Label.note(d, item.ctrl_rect, text, z + 1, item.note_lines, item.ctrl.help, error)
		end,
	},

	text = {

		---@return TextBoxParts
		parts = function(x, y, w, h, ctrl)
			local parts = box_parts(x, y, w, h)
			local opts = ctrl and ctrl.input_opts
			local dictionary = ctrl and ctrl.dictionary
			local button_w = nil
			local has_dictionary = dictionary and #Dropdown.options(dictionary) > 0
			if has_dictionary or (ctrl and ctrl.side_panel and ctrl.side_panel()) then
				button_w = DICTIONARY_W
			elseif opts and opts.glyph_picker and ctrl.multiline then
				parts.glyph = glyph_corner(x, y, w, h)
			elseif opts and opts.glyph_picker then
				button_w = h
			end
			if button_w then
				parts.glyph = { x = x + w - button_w, y = y, w = button_w, h = h }
				parts.glyph_box = { x = x, y = y, w = w - button_w - GLYPH_GAP, h = h }
			end
			return parts
		end,
		draw = function(d, item, z, ctx)

			local ctrl, parts = item.ctrl, item.parts
			local box = parts.box
			local focused = TextEdit.is_focused(ctrl.token)
			local glyph = parts.glyph
			local side_spec = glyph and ctrl.side_panel and ctrl.side_panel()
			if glyph and ctrl.dictionary then
				box = parts.glyph_box
				draw_dictionary_button(d, ctrl, glyph, z)
			elseif side_spec then
				box = parts.glyph_box
				if search_button_pressed(d, ctrl, glyph, z, SIDE_PANEL_OPTS) then
					SidePanel.toggle(side_spec)
				end
			elseif glyph then
				local id = glyph_id(ctrl)

				if
					ctrl.input_opts.glyph_picker ~= "focus"
					or focused
					or Popups.glyphs_open(ctrl)
					or d.hot_id_prev == id
				then

					local corner = parts.glyph_box == nil
					box = parts.glyph_box or box
					local glyph_opts = corner and GLYPH_CORNER_OPTS or GLYPH_OPTS
					local glyph_z = corner and z + 4 or z
					glyph_opts.disabled = ctrl.disabled
					local _, mousedown =
						Button.draw(d, id, glyph.x, glyph.y, glyph_z, glyph.w, glyph.h, GLYPH_FACE, glyph_opts)
					if mousedown and d.left_pressed then
						Popups.toggle_glyphs(ctrl)
					end
				end
			end
			local full_alpha = fade_if_disabled(d, ctrl)
			local pressed, _, input = TextInput.draw(d, ctrl, box, focused, z, ctrl.input_opts)
			if full_alpha then
				d:set_alpha(full_alpha)
			end
			if pressed then
				ctx.press_textbox(ctrl, input, false)
			end
		end,
		copy = function(ctx, ctrl, quiet)
			Clipboard.copy(tostring(ctrl.get() or ""), not quiet and "generic" or nil)
		end,
		paste = function(ctx, ctrl)
			local text = Clipboard.paste()
			if text == "" then
				return
			end
			if not ctrl.multiline then
				text = text:gsub("[\r\n]+", " ")
			end
			ctx.edit(ctrl, TextEdit.clip(text, ctrl.input_opts and ctrl.input_opts.max_length))
		end,
	},

	numeric = {
		parts = Numeric.parts,
		draw = function(d, item, z, ctx)
			local ctrl = item.ctrl
			local full_alpha = fade_if_disabled(d, ctrl)
			local focused = TextEdit.is_focused(ctrl.token)
			local zone, input = Numeric.draw(d, ctrl, item.parts, focused, z)
			if full_alpha then
				d:set_alpha(full_alpha)
			end
			local wheel = focused and Numeric.wheel_steps(d, ctrl) or 0
			if wheel ~= 0 then
				ctx.wheel_numstep(ctrl, wheel)
			end
			if zone == "minus" then
				ctx.arm_numstep(ctrl, -1)
			elseif zone == "plus" then
				ctx.arm_numstep(ctrl, 1)
			elseif zone == "value" then
				ctx.press_textbox(ctrl, input, true)
			end
		end,
		copy = function(ctx, ctrl, quiet)
			Clipboard.copy(Numeric.text(ctrl), not quiet and "generic" or nil)
		end,

		paste = function(ctx, ctrl)
			local value = Numeric.parse(ctrl, Clipboard.paste())
			if value then
				ctx.edit(ctrl, value)
			end
		end,
	},

	dropdown = {
		own_tooltip = true,
		parts = Dropdown.parts,
		draw = function(d, item, z, ctx)
			local ctrl = item.ctrl
			local open = Popups.dropdown_open(ctrl)
			local full_alpha = fade_if_disabled(d, ctrl)

			local pressed, hovered = Dropdown.draw(d, ctrl, item.parts, open, z, item.dropdown_opts)
			if full_alpha then
				d:set_alpha(full_alpha)
			end
			if pressed then
				Popups.toggle_dropdown(ctrl)
			end
			if hovered and not open and ctrl.tooltip then
				Tooltip.draw(d, ctrl.tooltip, full_alpha ~= nil)
			end
		end,
	},

	checkbox = {
		own_tooltip = true,
		parts = box_parts,
		draw = function(d, item, z, ctx)
			local ctrl = item.ctrl
			local full_alpha = fade_if_disabled(d, ctrl)
			local pressed, hovered = Checkbox.draw(d, ctrl, item.parts, z, ctrl.checkbox_opts)
			if full_alpha then
				d:set_alpha(full_alpha)
			end
			if pressed then
				ctx.edit(ctrl, not (ctrl.get() and true or false))
			end

			if hovered and ctrl.tooltip then
				Tooltip.draw(d, ctrl.tooltip, Field.disabled(ctrl))
			end
		end,
	},

	rule = {
		static = true,
		height = RULE_H,
		draw = function(d, item, z)
			local box = item.ctrl_rect
			d:rect(box.x, box.y + (box.h - 1) / 2, z, box.w, 1, RULE_COLOR)
		end,
	},

	checklist = {
		draw = function(d, item, z, ctx)
			local pressed_value = Checklist.draw(d, item.ctrl, item.parts, z)
			if pressed_value ~= nil then
				ctx.toggle(item.ctrl, pressed_value)
			end
		end,
	},

	toggles = {
		own_tooltip = true,
		parts = Toggles.parts,
		draw = function(d, item, z, ctx)
			local pressed_value = Toggles.draw(d, item.ctrl, item.parts, z)
			if pressed_value ~= nil then
				ctx.toggle(item.ctrl, pressed_value)
			end
		end,
		height = Toggles.H,
	},

	rgba = {
		own_tooltip = true,
		parts = Rgba.parts,
		draw = function(d, item, z, ctx)
			local ctrl = item.ctrl
			local full_alpha = fade_if_disabled(d, ctrl)
			local zone, channel, input = Rgba.draw(d, ctrl, item.parts, z, full_alpha)
			if full_alpha then
				d:set_alpha(full_alpha)
			end

			if zone == "swatch" and not ctrl.inline_picker then
				Popups.toggle_colorpicker(ctrl)
			elseif zone == "channel" then
				if not ctrl.inline_picker then
					Popups.open_colorpicker(ctrl)
				end
				ctx.press_textbox(channel, input, true)
			end
		end,

		copy = function(ctx, ctrl, quiet)
			ColorPickerController.copy(ctrl, quiet)
		end,
		paste = function(ctx, ctrl)
			ColorPickerController.paste(ctx, ctrl)
		end,
	},

	color_swatch = {
		parts = ColorSwatch.parts,
		draw = function(d, item, z)
			local ctrl, box = item.ctrl, item.parts.box
			ColorSwatch.draw(d, box, ctrl.get(), z)
			CursorState.test(d, ctrl, box.x, box.y, box.w, box.h, z)
		end,
	},

	image_area = {
		own_tooltip = true,
		parts = box_parts,
		draw = function(d, item, z)
			ImageArea.draw_control(d, item.ctrl, item.parts.box, z)
		end,
	},

	button = {
		own_tooltip = true,
		parts = box_parts,
		draw = function(d, item, z, ctx)
			local ctrl, box = item.ctrl, item.parts.box

			local opts = BUTTON_OPTS
			for opt_key in pairs(opts) do
				opts[opt_key] = nil
			end

			local ctrl_opts = ctrl.button_opts
			if type(ctrl_opts) == "function" then
				ctrl_opts = ctrl_opts()
			end
			for opt_key, value in pairs(ctrl_opts or NO_OPTS) do
				opts[opt_key] = value
			end
			for opt_key, value in pairs(item.button_opts or NO_OPTS) do
				opts[opt_key] = value
			end

			opts.disabled = ctrl.disabled
			opts.tooltip = opts.tooltip or ctrl.tooltip
			opts.styles = opts.styles or FORM_STYLES

			local id = button_id(item) .. "/" .. tostring(ctrl.action or "")

			local _, mousedown = Button.draw(d, id, box.x, box.y, z, box.w, box.h, ctrl.text or "...", opts)
			if mousedown and d.left_pressed then
				if ctrl.action == "cycle_field" then
					cycle_field(ctrl, ctx)
				else
					ctx.press_button(ctrl)
				end
			end
		end,
	},

	thresholds = {
		own_tooltip = true,
		parts = box_parts,
		draw = function(d, item, z, ctx)
			local ctrl, box = item.ctrl, item.parts.box
			local id = button_id(item) .. "/thresholds"
			local spec = ctrl.td_spec and ctrl.td_spec()
			local pressed
			if spec and Thresholds.payload(spec).bar_style ~= "color" then
				local count = spec.list and #spec.list or 0
				local text = mod:localize("td_open_text_no_bands")
				if count == 1 then
					text = mod:localize("td_open_text_band")
				elseif count > 1 then
					text = mod:localize("td_open_text_bands", count)
				end
				local _, mousedown = Button.draw(d, id, box.x, box.y, z, box.w, box.h, text, THRESHOLDS_OPTS)

				pressed = mousedown and d.left_pressed and not Field.disabled(ctrl)
			else

				local behaviour = spec and Thresholds.behaviour(spec)
				THRESHOLD_BAR_OPTS.gradient = behaviour == "gradient"
				THRESHOLD_BAR_OPTS.smooth = behaviour == "smooth"
				ThresholdBar.draw(d, ctrl.get(), box, z, ctrl.band_scale and ctrl.band_scale(), THRESHOLD_BAR_OPTS)
				local hovered
				hovered, pressed = Field.test(d, ctrl, id, box.x, box.y, box.w, box.h, z)
				if hovered then
					Tooltip.draw(d, THRESHOLDS_OPTS.tooltip)
				end
			end
			if pressed then
				ctx.open_thresholds(ctrl)
			end
		end,
	},

	conditions = {
		own_tooltip = true,
		parts = box_parts,
		draw = function(d, item, z, ctx)
			local ctrl, parts = item.ctrl, item.parts
			local spec = ctrl.get()
			local count = (spec and spec.rows) and #spec.rows or 0
			local text = mod:localize("cb_open_text_no_conditions")
			if count == 1 then
				text = mod:localize("cb_open_text_condition")
			elseif count > 1 then
				text = mod:localize("cb_open_text_conditions", count)
			end

			local id = button_id(item)

			local live = d.left_pressed and not Field.disabled(ctrl)
			local box = parts.box
			local _, mousedown = Button.draw(d, id, box.x, box.y, z, box.w, box.h, text, CONDITIONS_OPTS)
			if mousedown and live then
				ctx.open_conditions(ctrl)
			end
		end,

		copy = function(ctx, ctrl)
			ctx.copy_conditions(ctrl)
		end,
		paste = function(ctx, ctrl)
			ctx.paste_conditions(ctrl)
		end,

		can_paste = function()
			local Builder = mod.hud_studio_condition_builder_controller
			return Builder ~= nil and Builder.has_stash()
		end,
	},

	timing = {
		parts = TimingBlock.parts,
		height = TimingBlock.HEIGHT,
		draw = function(d, item, z, ctx)
			local parts = item.parts
			local owner = item.ctrl.owner
			local member_z = TimingBlock.draw_frame(d, item.ctrl, parts, z)

			local clipboard = item.ctrl.clipboard
			parts.ease.ctrl.owner = owner
			parts.ease.clipboard = clipboard
			Kinds.draw(d, parts.ease, member_z, ctx)
			for i = 1, #parts.columns do
				local column = parts.columns[i]
				column.ctrl.owner = owner
				column.clipboard = clipboard
				Kinds.draw(d, column, member_z, ctx)
			end
		end,
	},

	event_card = {
		partial = true,
		parts = function(x, y, w, h, ctrl)
			return EventCard.parts(x, y, w, h, ctrl, member_parts)
		end,
		height = EventCard.height,
		draw = function(d, item, z, ctx)
			local parts = item.parts
			local owner = item.ctrl.owner
			local member_z, full_alpha =
				EventCard.draw_frame(d, item.ctrl, parts, z, window_top, window_bottom, window_foot)
			for i = 1, #parts.members do

				if full_alpha and i == parts.bar_first then
					d:set_alpha(full_alpha)
				end
				local member = parts.members[i]
				member.ctrl.owner = owner
				if member_shown(member) then

					local faded_from = nil
					if member.ctrl.kind ~= "button" and Field.disabled(member.ctrl) then
						faded_from = d:alpha()
						d:set_alpha(faded_from * EventCard.OFF_ALPHA)
					end
					member_faded = faded_from ~= nil
					Kinds.draw(d, member, member_z, ctx)
					member_faded = false
					if faded_from then
						d:set_alpha(faded_from)
					end
				end
			end
		end,
	},

	variable_card = {
		partial = true,
		parts = function(x, y, w, h, ctrl)
			return VariableCard.parts(x, y, w, h, ctrl, member_parts)
		end,
		height = VariableCard.height,
		draw = function(d, item, z, ctx)
			local parts = item.parts
			local owner = item.ctrl.owner

			item.ctrl.branch_middles = parts.middles
			VariableCard.draw_lines(d, item.ctrl, parts, z, window_top, window_foot)
			if PropertyCard.shown(parts.head_unit, window_top, window_bottom) then
				VariableCard.draw_chip(d, item.ctrl, parts, z)
			end
			for i = 1, #parts.members do
				local member = parts.members[i]
				member.ctrl.owner = owner
				if member_shown(member) then
					Kinds.draw(d, member, z, ctx)
				end
			end
		end,
	},

	variable_slot = {
		parts = function(x, y, w, h, ctrl)
			return VariableCard.slot_parts(x, y, w, h, ctrl, member_parts)
		end,
		height = VariableCard.SLOT_HEIGHT,
		draw = function(d, item, z, ctx)
			local parts = item.parts
			local slot = item.ctrl
			local type_item = parts.members[1]
			local type_ctrl = type_item.ctrl

			CursorState.claim(d, slot, d:in_rect(item.x, item.y, item.w, item.h), z)
			local row = slot.clipboard
			if row and d.hot_id == slot and d.hot_id_prev == slot then
				row.owner = slot.owner
				d.hot_row = row
			end
			VariableCard.draw_slot(d, slot, parts, z)
			type_ctrl.owner = slot.owner
			if not (type_ctrl.hidden and type_ctrl.hidden()) then
				Kinds.draw(d, type_item, z, ctx)
			end
		end,
	},
}

---@param kind string
---@return boolean
function Kinds.has(kind)
	return KINDS[kind] ~= nil
end

---@param kind FormRowKind
---@param ctrl FormControl
---@param text_width (fun(text: string, size: number):number|nil)|nil  the host's measure, for a kind sized to its text
---@return table|nil parts
function Kinds.parts(kind, x, y, w, h, ctrl, text_width)
	local field_kind = KINDS[kind]
	if field_kind and field_kind.parts then
		return field_kind.parts(x, y, w, h, ctrl, text_width)
	end
	return nil
end

---@param kind FormRowKind
---@param ctrl FormControl|nil
---@return number|nil
function Kinds.height(kind, ctrl)
	local field_kind = KINDS[kind]
	local height = field_kind and field_kind.height
	if type(height) == "function" then
		return ctrl and height(ctrl) or nil
	end
	return height
end

---@param d Draw
---@param ctrl FormControl  kept between frames: the open board is keyed by it
---@param box Rect
---@param z number
function Kinds.draw_corner_glyph(d, ctrl, box, z)
	local item = ctrl.corner_item
	if not item then
		item = { ctrl = ctrl, parts = {} }
		ctrl.corner_item = item
	end
	local glyph = glyph_corner(box.x, box.y, box.w, box.h)
	item.parts.box, item.parts.glyph = box, glyph
	local _, mousedown =
		Button.draw(d, glyph_id(ctrl), glyph.x, glyph.y, z + 4, glyph.w, glyph.h, GLYPH_FACE, GLYPH_CORNER_OPTS)
	if mousedown and d.left_pressed then
		Popups.toggle_glyphs(ctrl)
	end
	Popups.track(item)
end

---@param d Draw
---@param ctrl FormControl  kept between frames: the open list is keyed by it
---@param box Rect
---@param z number
---@param opts DropdownOpts?  the trigger's styles, and the open list's
function Kinds.draw_dropdown(d, ctrl, box, z, opts)
	local item = ctrl.dropdown_item
	if not item then
		item = { ctrl = ctrl }
		ctrl.dropdown_item = item
	end
	item.popup_opts = opts
	item.parts = Dropdown.parts(box.x, box.y, box.w, box.h)
	if Dropdown.draw(d, ctrl, item.parts, Popups.dropdown_open(ctrl), z, opts) then
		Popups.toggle_dropdown(ctrl)
	end
	Popups.track(item)
end

---@param d Draw
---@param item FormItem
---@param z number
---@param ctx FieldCtx
function Kinds.draw(d, item, z, ctx)
	if item.label_rect.h > 0 and (item.label or item.hint) then
		local hint = item.hint

		if hint == true then
			hint = TextInput.count_hint(item.ctrl)
		end
		Label.field(d, item.label_rect, item.label, z + 1, hint, item.label_right)
	end
	local ctrl = item.ctrl
	local field_kind = KINDS[ctrl.kind]
	if field_kind then
		local hot_before = d.hot_id
		field_kind.draw(d, item, z, ctx)

		local hovered = d.hot_id ~= hot_before and d.hot_id == d.hot_id_prev
		if hovered and ctrl.tooltip and not field_kind.own_tooltip then
			Tooltip.draw(d, ctrl.tooltip, Field.disabled(ctrl))
		end

		if hovered and field_kind.copy then
			d.hot_ctrl = ctrl
		end

		local row = item.unit and item.unit.clipboard or item.clipboard
		if hovered and row then
			row.owner = ctrl.owner
			d.hot_row = row
		end

		Popups.track(item)
	end
end

---@param ctx FieldCtx
---@param ctrl FormControl
---@param quiet boolean?  no "copied" toast: the caller shows its own
function Kinds.copy(ctx, ctrl, quiet)
	KINDS[ctrl.kind].copy(ctx, ctrl, quiet)
end

---@param ctx FieldCtx
---@param ctrl FormControl
function Kinds.paste(ctx, ctrl)
	KINDS[ctrl.kind].paste(ctx, ctrl)
end

---@param ctrl FormControl
---@return boolean
function Kinds.can_paste(ctrl)
	local can_paste = KINDS[ctrl.kind].can_paste
	return not Field.disabled(ctrl) and (can_paste == nil or can_paste())
end

---@param row RowClipboard
---@return string
local function row_label(row)
	return row.label and row.label() or row.name
end

---@param row RowClipboard
---@return string|nil
function Kinds.copy_row_label(row)
	return row.get() ~= nil and row_label(row) or nil
end

---@param row RowClipboard
function Kinds.copy_row(row)
	local label = row_label(row)
	local value = row.get()

	local record = type(value) == "table" and value.record
	if type(record) == "table" and record.kind == "source" and record.source and record.field then
		local source = Registry.get(record.source)
		local shape = source and DataTypes.shape_at(source.fields, record.field)
		local options = DataTypes.is_leaf(shape) and DataTypes.intern_options(shape, record.options)
		Clipboard.copy(LegacyLeaves.suggestion("sources." .. record.source,
			{ field = record.field, options = options or nil }))

	elseif row.shape == "variable" and type(value) == "table" and type(value.id) == "string" then
		Clipboard.copy(value.id)

	elseif row.shape == "variable_script" and type(value) == "string" then
		Clipboard.copy(value)
	end
	mod.hud_studio_row_stash = {
		shape = row.shape,
		label = label,
		value = History.copy(value),
		system_text = Clipboard.paste(),
	}
	Clipboard.notify_copied(label)
end

---@param row RowClipboard
---@return string|nil
function Kinds.paste_row_label(row)
	return Kinds.can_paste_row(row) and mod.hud_studio_row_stash.label or nil
end

---@param row RowClipboard
---@return any|nil
local function stash_for(row)
	local stash = mod.hud_studio_row_stash
	if not stash or Field.disabled(row) then
		return nil
	end
	local value = History.copy(stash.value)
	if row.import then
		value = row.import(stash.shape, value)
	elseif stash.shape ~= row.shape then
		return nil
	end
	if value == nil or (row.accepts and not row.accepts(value)) then
		return nil
	end
	return value
end

---@param row RowClipboard
---@return boolean
function Kinds.can_paste_row(row)
	return stash_for(row) ~= nil
end

---@param ctx FieldCtx
---@param row RowClipboard
function Kinds.paste_row(ctx, row)
	local value = stash_for(row)
	if value ~= nil then

		local statics = type(value) == "table" and value.statics
		for i, held in pairs(statics and row.get().statics or {}) do
			if statics[i] == nil then
				statics[i] = History.copy(held)
			end
		end
		ctx.edit(row, value)
	end
end

---@param ctx FieldCtx
---@param ctrl FormControl|nil
---@param row RowClipboard|nil
---@return boolean copied
function Kinds.copy_hovered(ctx, ctrl, row)
	if row and Kinds.copy_row_label(row) then

		if ctrl and not KINDS[ctrl.kind].can_paste then
			Kinds.copy(ctx, ctrl, true)
		end
		Kinds.copy_row(row)
		return true
	end
	if ctrl then
		Kinds.copy(ctx, ctrl)
		return true
	end
	return false
end

---@param ctx FieldCtx
---@param ctrl FormControl|nil
---@param row RowClipboard|nil
---@return boolean pasted
function Kinds.paste_hovered(ctx, ctrl, row)

	local stash = mod.hud_studio_row_stash
	local copied_since = ctrl and not KINDS[ctrl.kind].can_paste and stash and Clipboard.paste() ~= stash.system_text
	if row and not copied_since and Kinds.can_paste_row(row) then
		Kinds.paste_row(ctx, row)
		return true
	end
	if ctrl and Kinds.can_paste(ctrl) then
		Kinds.paste(ctx, ctrl)
		return true
	end
	return false
end

---@param d Draw
---@param item FormItem
---@param z number
---@param ctx FieldCtx
---@param on_header fun(key: string)|nil
local function draw_item(d, item, z, ctx, on_header)
	local item_type = item.t
	if item_type == "header" then

		if item.inert then
			Label.section_header(d, item, false, z)
		else
			local hovered, _, _, pressed =
				CursorState.test(d, "form_header/" .. item.key, item.x, item.y, item.w, item.h, z)
			Label.section_header(d, item, hovered, z)
			if pressed and on_header then
				on_header(item.key)
			end
		end
	elseif item_type == "grouplabel" then

		Label.group(d, item.x, item.y, item.w, item.text, z + 1, item.center_h, item.right)
	elseif item_type == "rect" then

		local rect_z = z + (item.z or 0)
		if item.material then
			d:texture(item.material, item.x, item.y, rect_z, item.w, item.h, item.color, item.uv, nil, true)
		else
			d:rect(item.x, item.y, rect_z, item.w, item.h, item.color)
		end
	else

		Kinds.draw(d, item, item.on_header and (z + 6) or (z + 1 + (item.z or 0)), ctx)
	end
end

---@param d Draw
---@param form table  { items, scroll_first }
---@param z number
---@param ctx FieldCtx
---@param on_header fun(key: string)|nil  a section header was pressed (absent: headers are inert)
---@param top number|nil
---@param bottom number|nil
---@param foot number|nil  default: `bottom`
function Kinds.draw_form(d, form, z, ctx, on_header, top, bottom, foot)
	local items = form.items
	local scroll_first = top and form.scroll_first or (#items + 1)
	window_top, window_bottom, window_foot = top, bottom, foot or bottom
	for i = 1, #items do
		local item = items[i]
		if i < scroll_first or Kinds.in_window(item, top, bottom) then
			draw_item(d, item, z, ctx, on_header)
		end
	end
	window_top, window_bottom, window_foot = nil, nil, nil
end

---@param item table
---@param top number
---@param bottom number
---@return boolean
function Kinds.in_window(item, top, bottom)

	local box = item.unit or item
	local field_kind = item.ctrl and KINDS[item.ctrl.kind]
	if field_kind and field_kind.partial then
		return box.y < bottom and box.y + box.h > top
	end

	return box.y >= top and (box.y + box.h <= bottom or (box.h > bottom - top and box.y < bottom))
end

---@param item table
---@param top number
---@param bottom number
---@return number|nil
function Kinds.shown_bottom(item, top, bottom)
	if not Kinds.in_window(item, top, bottom) then
		return nil
	end
	local box = item.unit or item
	local box_bottom = box.y + box.h
	local field_kind = item.ctrl and KINDS[item.ctrl.kind]
	if box_bottom <= bottom or not (field_kind and field_kind.partial) then
		return box_bottom
	end
	local shown = nil
	local members = item.parts.members
	for i = 1, #members do
		local unit = members[i].unit
		if PropertyCard.shown(unit, top, bottom) and (not shown or unit.y + unit.h > shown) then
			shown = unit.y + unit.h
		end
	end
	return shown
end

mod.hud_studio_field_kinds = Kinds

return Kinds
