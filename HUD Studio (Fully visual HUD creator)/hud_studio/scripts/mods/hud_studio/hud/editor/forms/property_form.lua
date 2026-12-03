
local mod = get_mod("hud_studio")

if mod.hud_studio_property_form then
	return mod.hud_studio_property_form
end

local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Form = mod:core(mod.hud_studio_form, "hud/editor/forms/form")
local FieldEdit = mod:core(mod.hud_studio_field_edit, "hud/editor/forms/field_edit")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Label = mod:core(mod.hud_studio_label_component, "hud/editor/elements/field/label")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")

local PANEL = Constants.PANEL

local WHEEL_STEP = 60
local SCROLLBAR_W = 3
local SCROLLBAR_MIN_THUMB_H = 20

local CLOSED_KEY = "__hs_closed_sections"

local CLOSED_SEED = { "script", "tools", "transitions", "visibility" }

---@return table<string, boolean>
local function load_open()
	local open = {}
	local stored = mod:get(CLOSED_KEY)
	if type(stored) ~= "string" then
		for i = 1, #CLOSED_SEED do
			open[CLOSED_SEED[i]] = false
		end
		return open
	end
	for key in stored:gmatch("[^,]+") do
		open[key] = false
	end
	return open
end

---@param open table<string, boolean>
local function store_open(open)
	local keys = {}
	for key, is_open in pairs(open) do
		if not is_open then
			keys[#keys + 1] = key
		end
	end

	table.sort(keys)
	mod:set(CLOSED_KEY, table.concat(keys, ","))
end

---@class PropertyFormState
---@field open table<string, boolean>   section key -> expanded (absent = open); persisted
---@field tabs table<string, string>    FormTabs.group -> selected tab key; session-only
---@field sections FormSection[]|nil    the built form, cached until its identity changes
---@field built_for table|nil           the object the sections were built for
---@field mode string|nil               disambiguates two forms over one object
---@field owner Block|false|nil         where the form's edits are saved (see FieldEdit.stamp)
---@field form table|nil                this frame's layout { items, height }; nil = nothing to show
---@field on_header fun(key: string)   a section header was pressed: fold / unfold it
---@field ui_renderer table|nil         for the layout's text measuring; nil before the first draw
---@field layout_opts table             the Form.layout opts, built once
---@field view ScrollView               the body's scroll, in px
---@field view_for table|nil            the object the scroll position belongs to
---@field view_mode string|nil
---@field body_h number                 the body's height on the panel: the content's, capped, then snapped to the last row shown
---@field max_scroll number             0 when the content fits
---@field window Rect                   the scrolled area on the panel: under the tab strip, down to the panel's foot
---@field cull_bottom number|nil        the capped foot scrolled items are culled against (at or below the window's)
---@field laid table                    what the last layout was laid out from (see PropertyForm.layout)
---@field laid_frame integer|nil        the frame of that layout; nil = lay out again whatever the frame

local PropertyForm = {}

---@return boolean
function PropertyForm.label_column_on()
	return mod:get("editor_compact_properties_panel") == false
end

local function dismiss()
	TextEdit.commit()
	Popups.dismiss()
end

---@param holder { ui_renderer: table|nil }
---@return table
function PropertyForm.measure_opts(holder)
	return {

		text_rows = function(ctrl, content_w)
			if not holder.ui_renderer then
				return 1
			end
			return #TextMetrics.multiline_rows(holder.ui_renderer, ctrl, content_w)
		end,

		note_lines = function(ctrl, content_w)
			if not holder.ui_renderer then
				return nil
			end

			local fit_w = ctrl.help and content_w * TextMetrics.CONTROL_FONT_SIZE / PANEL.HELP_NOTE_SIZE or content_w
			return TextMetrics.wrap_words(holder.ui_renderer, (Label.note_text(ctrl)), fit_w)
		end,

		text_width = function(text, size)
			if not holder.ui_renderer then
				return nil
			end
			local plain = mod.dl.str.strip_rich_text(text)
			return TextMetrics.measure(holder.ui_renderer, plain) * size / TextMetrics.CONTROL_FONT_SIZE
		end,
	}
end

---@return PropertyFormState
function PropertyForm.new()
	---@type PropertyFormState
	local state = {
		open = load_open(),
		tabs = {},
		view = { scroll = 0, accum = 0 },
		body_h = 0,
		max_scroll = 0,
		window = { x = 0, y = 0, w = 0, h = 0 },
		laid = {},
	}

	state.on_header = function(key)
		dismiss()
		local open = state.open[key]
		if open == nil then
			open = true
		end
		state.open[key] = not open
		state.laid_frame = nil
		store_open(state.open)
	end
	state.layout_opts = PropertyForm.measure_opts(state)
	state.layout_opts.tab_state = state.tabs
	return state
end

---@param state PropertyFormState
function PropertyForm.invalidate(state)
	state.form = nil
	state.sections = nil
	state.built_for = nil
	state.mode = nil
	state.owner = nil
	state.laid_frame = nil
end

---@param state PropertyFormState
---@param identity table
---@param mode string|nil
---@return boolean
function PropertyForm.stale(state, identity, mode)
	return state.built_for ~= identity or state.mode ~= mode
end

---@param state PropertyFormState
function PropertyForm.rebuild_next(state)
	state.built_for = nil
end

---@param state PropertyFormState
---@param identity table
---@param mode string|nil
---@param sections FormSection[]
---@param owner Block|false  the block the form edits; false = the canvas file
function PropertyForm.set_sections(state, identity, mode, sections, owner)
	state.sections = sections
	state.built_for = identity
	state.mode = mode
	state.owner = owner
	state.laid_frame = nil

	for i = 1, #sections do
		local section = sections[i]
		if section.action then
			section.action.section = section.key
		end
	end

	if state.view_for ~= identity or state.view_mode ~= mode then
		state.view_for, state.view_mode = identity, mode
		state.view.scroll, state.view.accum = 0, 0
	end
end

---@param state PropertyFormState
---@param panel table
---@param ui_renderer table|nil
---@param max_body_h number|nil  the tallest the body may be; past it the form scrolls (nil = no cap)
---@param frame integer|nil      the editor's frame counter; nil = always lay out
function PropertyForm.layout(state, panel, ui_renderer, max_body_h, frame)
	state.ui_renderer = ui_renderer
	local opts = state.layout_opts
	local label_column = PropertyForm.label_column_on()
	local view = state.view
	local laid = state.laid
	if
		frame
		and state.laid_frame == frame
		and state.form
		and laid.x == panel.x
		and laid.y == panel.y
		and laid.w == panel.w
		and laid.max_body_h == max_body_h
		and laid.scroll == view.scroll
		and laid.label_column == label_column
	then
		return
	end
	opts.label_column = label_column
	local top = panel.y + PANEL.TITLE_H
	opts.scroll = view.scroll
	local form = Form.layout(state.sections, state.open, panel.x, top, panel.w, opts)

	local body_h = math.max(PANEL.MIN_H, form.height)
	if max_body_h and body_h > max_body_h then
		body_h = max_body_h
	end
	local max_scroll = Scroll.max(form.height, body_h)

	if Scroll.clamp(view, max_scroll) ~= opts.scroll then
		opts.scroll = view.scroll
		form = Form.layout(state.sections, state.open, panel.x, top, panel.w, opts)
	end
	state.max_scroll = max_scroll

	local window = state.window
	local fixed_h = form.fixed_h or 0
	window.x, window.y, window.w = panel.x, top + fixed_h, panel.w
	window.h = PANEL.PAD + body_h + PANEL.PAD - fixed_h

	local cull_top, cull_bottom = window.y, window.y + window.h
	state.cull_bottom = cull_bottom

	if max_scroll > 0 then
		local items = form.items
		local content_bottom, shown_bottom = cull_top, cull_top
		for i = form.scroll_first, #items do
			local item = items[i]
			local box = item.unit or item
			content_bottom = math.max(content_bottom, box.y + box.h)
			local item_shown = Kinds.shown_bottom(item, cull_top, cull_bottom)
			if item_shown then
				shown_bottom = math.max(shown_bottom, item_shown)
			end
		end
		local snapped_h = math.max(PANEL.MIN_H, shown_bottom + form.height - view.scroll - content_bottom)
		if snapped_h < body_h then
			window.h = window.h - (body_h - snapped_h)
			body_h = snapped_h
		end
	end
	state.body_h = body_h

	FieldEdit.stamp(form, state.owner)
	state.form = form

	state.laid_frame = frame
	laid.x, laid.y, laid.w = panel.x, panel.y, panel.w
	laid.max_body_h, laid.scroll, laid.label_column = max_body_h, view.scroll, label_column
end

---@param state PropertyFormState
---@param ctrl FormControl
---@param value any  what was written
function PropertyForm.after_edit(state, ctrl, value)
	local key = ctrl.section
	if not (key and ctrl.unfolds and ctrl.unfolds(value)) then
		return
	end
	if state.open[key] == false then
		state.open[key] = true
		store_open(state.open)
	end
end

function PropertyForm.press_background()
	dismiss()
end

---@param state PropertyFormState
---@param ctrl FormControl
function PropertyForm.select_tab(state, ctrl)
	dismiss()
	state.tabs[ctrl.tab_group] = ctrl.tab
	state.laid_frame = nil
	state.view.scroll, state.view.accum = 0, 0
end

---@param d Draw
---@param state PropertyFormState
---@param z number
---@param ctx FieldCtx
function PropertyForm.draw(d, state, z, ctx)
	local form = state.form
	if not form then
		return
	end
	local max_scroll = state.max_scroll
	if max_scroll <= 0 then
		Kinds.draw_form(d, form, z, ctx, state.on_header)
		return
	end

	local view, window = state.view, state.window
	Scroll.claim(d, view, window.x, window.y, window.w, window.h, z)

	if Scroll.wheel(d, view, max_scroll, WHEEL_STEP) then
		dismiss()
	end
	Kinds.draw_form(d, form, z, ctx, state.on_header, window.y, state.cull_bottom, window.y + window.h)

	Scroll.draw_bar(
		d,
		window.x + window.w - SCROLLBAR_W,
		window.y - 6,
		SCROLLBAR_W,
		window.h + 6,
		z + 7,
		z + 8,
		form.height - max_scroll,
		form.height,
		view.scroll,
		max_scroll,
		SCROLLBAR_MIN_THUMB_H
	)
end

mod.hud_studio_property_form = PropertyForm

return PropertyForm
