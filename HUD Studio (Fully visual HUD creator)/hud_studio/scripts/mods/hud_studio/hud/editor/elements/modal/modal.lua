
local mod = get_mod("hud_studio")

if mod.hud_studio_modal then
	return mod.hud_studio_modal
end

local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Form = mod:core(mod.hud_studio_form, "hud/editor/forms/form")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local PropertyForm = mod:core(mod.hud_studio_property_form, "hud/editor/forms/property_form")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Table = mod:core(mod.hud_studio_table_component, "hud/editor/elements/table/table")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local FADE_SECONDS = 0.125
local WIDTH = 380

local PLATE_PAD = 14
local COMMIT_H = 28
local SCRIM = { 140, 0, 0, 0 }

local INERT_LIFT = 30

local SIDE_GAP = 16
local SIDE_LABEL_H = 20
local SIDE_LABEL_SIZE = 12
local SIDE_LABEL_COLOR = { 255, 255, 255, 255 }
local SIDE_MIN_LINES = 3
local SIDE_MAX_LINES = 14
local SIDE_WHEEL_LINES = 3

---@type ButtonOpts
local COMMIT_OPTS = {
	styles = { text = { neutral = { size = 13 } }, outline = { neutral = true } },
}
local PLATE_OPTS = { full = true }

local NO_FOLDS = {}

---@class ModalSpec
---@field rows table[]                       the form's rows
---@field commit_text string|fun(): string|nil  the commit button's face; unused with commit_on_close
---@field can_commit (fun(): boolean)|nil    false disables the commit button (or, with commit_on_close, the close)
---@field on_commit fun(): boolean|nil       runs the dialog's job; false keeps it open
---@field commit_on_close boolean|nil        no commit button: closing commits, and stays up while it can't
---@field width number|nil
---@field focus FormControl|nil             a plain text control to focus as the dialog opens
---@field side ModalSide|nil                 a column right of the form

---@class ModalSide
---@field label string        the caption over the table
---@field width number
---@field model TableModel

---@class ModalState
---@field scrim table                 the scrim's press id
---@field plate Rect                  the plate's rect, and its press id: one table, so a press on it is seen a frame later
---@field spec ModalSpec|nil          nil while no dialog is up
---@field sections FormSection[]|nil  the spec's rows plus the commit button, built once per open
---@field opts table|nil              the Form.layout opts
---@field lay table|nil               this frame's layout: a Form.layout result
---@field side_lay TableLayout|nil    this frame's side table layout
---@field side_label Rect             the side column's caption
---@field ui_renderer table|nil       for the layout's text measuring
---@field opened_at number|nil
---@field closing_at number|nil       set while it fades out
---@field closing_from number|nil     how opaque it was when the fade out began
---@field request "commit"|"cancel"|nil  what this frame's draw was asked for

local Modal = {}

---@return ModalState
function Modal.new()
	return { scrim = {}, plate = { x = 0, y = 0, w = 0, h = 0 }, side_label = { x = 0, y = 0, w = 0, h = 0 } }
end

---@param state ModalState
function Modal.dismiss(state)
	state.spec, state.sections, state.opts, state.lay, state.side_lay = nil, nil, nil, nil, nil
	state.opened_at, state.closing_at, state.closing_from, state.request = nil, nil, nil, nil
end

---@param state ModalState
---@return boolean
function Modal.visible(state)
	return state.spec ~= nil
end

---@param state ModalState
---@return boolean
function Modal.is_open(state)
	return state.spec ~= nil and state.closing_at == nil
end

---@param state ModalState
---@param t number
---@return number alpha  0..1
local function alpha_at(state, t)
	if state.closing_at then
		return state.closing_from * (1 - math.min(1, (t - state.closing_at) / FADE_SECONDS))
	end
	return math.min(1, (t - state.opened_at) / FADE_SECONDS)
end

---@param state ModalState
---@param spec ModalSpec
---@param t number  the frame clock, seconds
function Modal.open(state, spec, t)
	Modal.dismiss(state)
	state.spec = spec
	state.opened_at = t

	local rows = {}
	for i = 1, #spec.rows do
		rows[i] = spec.rows[i]
	end
	if not spec.commit_on_close then
		rows[#rows + 1] = Control.button({
			height = COMMIT_H,
			button_opts = COMMIT_OPTS,
			text = spec.commit_text,
			disabled = function()
				return spec.can_commit ~= nil and not spec.can_commit()
			end,
			on_click = function()
				state.request = "commit"
			end,
		})
	end
	state.sections = { { key = "modal", flat = true, pad_top = PLATE_PAD, rows = rows } }
	state.opts = PropertyForm.measure_opts(state)
	state.opts.label_column = true
	if spec.focus then
		TextInput.focus(spec.focus)
	end
end

---@param state ModalState
---@param t number
local function fade_out(state, t)
	Popups.dismiss()
	state.closing_from = alpha_at(state, t)
	state.closing_at = t
end

---@param spec ModalSpec
---@return boolean
local function run_commit(spec)

	TextEdit.commit()
	if spec.can_commit and not spec.can_commit() then
		return false
	end
	return spec.on_commit() ~= false
end

---@param state ModalState
---@param t number
---@param discard boolean?  close without the job (a commit_on_close dialog's Delete)
function Modal.close(state, t, discard)
	if not Modal.is_open(state) then
		return
	end
	if state.spec.commit_on_close and not discard then
		if not run_commit(state.spec) then
			return
		end
	else
		TextEdit.commit()
	end
	fade_out(state, t)
end

---@param state ModalState
---@param t number
function Modal.commit(state, t)
	if Modal.is_open(state) and run_commit(state.spec) then
		fade_out(state, t)
	end
end

---@param form table  a Form.layout result
---@param top number
---@return number
local function bottom_of(form, top)
	local bottom = top
	for i = 1, #form.items do
		local box = form.items[i].ctrl_rect
		if box then
			bottom = math.max(bottom, box.y + box.h)
		end
	end
	return bottom
end

---@param state ModalState
---@param screen_w number  design px
---@param screen_h number
---@param ui_renderer table|nil
function Modal.layout(state, screen_w, screen_h, ui_renderer)
	local spec = state.spec
	if not spec then
		return
	end
	state.ui_renderer = ui_renderer
	local width = spec.width or WIDTH
	local side = spec.side
	local plate_w = side and width + SIDE_GAP + side.width or width
	local x = math.floor((screen_w - plate_w) * 0.5)

	local height = bottom_of(Form.layout(state.sections, NO_FOLDS, x, 0, width, state.opts), 0) + PLATE_PAD
	local table_top = PLATE_PAD + SIDE_LABEL_H
	if side then

		local probe = Table.prepare(side.model, nil, 0, 0, side.width, (SIDE_MAX_LINES + 1) * Table.ROW_H, ui_renderer)
		local lines = math.max(SIDE_MIN_LINES, math.min(SIDE_MAX_LINES, probe.line_count))
		height = math.max(height, table_top + (lines + 1) * Table.ROW_H + PLATE_PAD)
	end
	local y = math.floor((screen_h - height) * 0.5)
	local lay = Form.layout(state.sections, NO_FOLDS, x, y, width, state.opts)
	local plate = state.plate
	plate.x, plate.y, plate.w, plate.h = x, y, plate_w, height
	state.lay = lay
	if side then
		local side_x = x + width + SIDE_GAP
		local label = state.side_label
		label.x, label.y, label.w, label.h = side_x, y + PLATE_PAD, side.width, SIDE_LABEL_H
		state.side_lay = Table.prepare(side.model, nil, side_x, y + table_top, side.width, height - table_top - PLATE_PAD, ui_renderer)
	end
end

---@param d Draw
---@param state ModalState
---@param z number
---@param ctx FieldCtx
---@param screen_w number
---@param screen_h number
---@return "commit"|"cancel"|nil request
function Modal.draw(d, state, z, ctx, screen_w, screen_h)
	local lay = state.lay
	if not (state.spec and lay) then
		return nil
	end
	local alpha = alpha_at(state, d.t)
	local closing = state.closing_at ~= nil
	if closing and alpha <= 0 then
		Modal.dismiss(state)
		return nil
	end

	local scrim = state.scrim
	local scrim_z = closing and z + INERT_LIFT or z
	CursorState.claim(d, scrim, true, scrim_z)
	Scroll.claim(d, scrim, 0, 0, screen_w, screen_h, scrim_z)

	local full_alpha = d:alpha()
	d:set_alpha(full_alpha * alpha)
	d:rect(0, 0, z, screen_w, screen_h, SCRIM)
	local plate = state.plate
	PanelBody.draw(d, plate, plate.h, z + 1, PLATE_OPTS)
	Kinds.draw_form(d, lay, z + 2, ctx)
	local side = state.spec.side
	if side and state.side_lay then
		local label = state.side_label
		d:text_left(side.label, SIDE_LABEL_SIZE, label.x, label.y, z + 2, label.w, label.h, SIDE_LABEL_COLOR, TextMetrics.FONT)

		Scroll.wheel(d, side.model.view, state.side_lay.max_scroll, SIDE_WHEEL_LINES)
		Table.draw(d, state.side_lay, z + 2)
	end
	d:set_alpha(full_alpha)

	if not closing and d.left_pressed then
		if d.hot_id_prev == scrim then
			state.request = "cancel"
		elseif d.hot_id_prev == plate then

			TextEdit.commit()
		end
	end
	local request = state.request
	state.request = nil
	return request
end

mod.hud_studio_modal = Modal

return Modal
