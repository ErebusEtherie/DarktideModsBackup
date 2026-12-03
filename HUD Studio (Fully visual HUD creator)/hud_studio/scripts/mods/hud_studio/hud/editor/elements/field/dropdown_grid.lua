
local mod = get_mod("hud_studio")

if mod.hud_studio_dropdown_grid_component then
	return mod.hud_studio_dropdown_grid_component
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Field = mod:core(mod.hud_studio_field_component, "hud/editor/elements/field/field")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")

---@class DropdownGridBackingStyles
---@field neutral? FieldBackingOpts
---@field hover? FieldBackingOpts
---@field active? FieldBackingOpts
---@field disabled? FieldBackingOpts

---@class DropdownGridOutlineStyles
---@field neutral? FieldOutlineOpts
---@field hover? FieldOutlineOpts
---@field active? FieldOutlineOpts
---@field disabled? FieldOutlineOpts

---@class DropdownGridCardStyles
---@field backing? DropdownGridBackingStyles
---@field outline? DropdownGridOutlineStyles

---@class DropdownGridStyles
---@field backing? DropdownGridBackingStyles
---@field outline? DropdownGridOutlineStyles

local eval = function(something, ...)
	if type(something) == "function" then
		return something(...)
	end
	return something
end

local palette = mod.dl.component_color.new({ 255, 60, 60, 60 }, { 255, 232, 232, 232 })

local EMPTY_MARK_COLOR = palette.text.disabled

local PAD = 4
local GAP = 3
local SLOT_INSET = 3
local SCROLLBAR_W = 3
local DEFAULT_COLUMNS = 5
local DEFAULT_VISIBLE_ROWS = 7
local DEFAULT_SLOT_SIZE = 44

local DropdownGrid = {}

---@type { default: DropdownGridStyles, selected: DropdownGridStyles }
DropdownGrid.styles = {
	default = {
		backing = {
			neutral = { color = palette.backing.neutral },
			hover = { color = palette.backing.hover },
			active = { color = palette.backing.active },
			disabled = { color = palette.backing.disabled },
		},
		outline = { neutral = { color = palette.backing:lighten(0.06) } },
	},
	selected = {
		backing = {
			neutral = { color = palette.backing:lighten(0.12) },
			hover = { color = palette.backing.hover },
			active = { color = palette.backing.active },
			disabled = { color = palette.backing.disabled },
		},
		outline = { neutral = { color = { 255, 175, 175, 255 } } },
	},
}

local DEFAULT_STYLES = DropdownGrid.styles.default
local SELECTED_STYLES = DropdownGrid.styles.selected

local views = setmetatable({}, { __mode = "k" })

local slot_ids_by_grid = setmetatable({}, { __mode = "k" })

local LAYOUT = {}

local CARD = { x = 0, y = 0, w = 0 }
local CARD_OPTS = { full = true, shadow_alpha = 20 }

local SLOT_STATE = {}

local TRIGGER_STATE = {
	index = 0,
	disabled = false,
	hovered = false,
	clicked = false,
	held = false,
	mousedown = false,
	selected = true,
}

function DropdownGrid.layout(count, opts, scroll)
	opts = opts or {}
	local columns = math.max(1, eval(opts.columns) or DEFAULT_COLUMNS)
	local slot_size = eval(opts.slot_size) or DEFAULT_SLOT_SIZE
	local rows = math.ceil(count / columns)
	local visible_rows = math.max(1, math.min(rows, eval(opts.visible_rows) or DEFAULT_VISIBLE_ROWS))
	local max_scroll = Scroll.max(rows, visible_rows)
	scroll = math.max(0, math.min(scroll or 0, max_scroll))

	local layout = LAYOUT
	layout.columns = columns
	layout.slot_size = slot_size
	layout.visible_rows = visible_rows
	layout.max_scroll = max_scroll
	layout.w = PAD * 2 + columns * slot_size + (columns - 1) * GAP + (max_scroll > 0 and SCROLLBAR_W + PAD or 0)
	layout.h = PAD * 2 + visible_rows * slot_size + (visible_rows - 1) * GAP
	layout.first = scroll * columns + 1
	layout.last = math.min(count, (scroll + visible_rows) * columns)
	return layout
end

function DropdownGrid.slot_position(layout, x, y, index)
	local offset = index - layout.first
	local column = offset % layout.columns
	local row = math.floor(offset / layout.columns)
	return x + PAD + column * (layout.slot_size + GAP), y + PAD + row * (layout.slot_size + GAP)
end

function DropdownGrid.draw_slot(d, slot_draw, x, y, z, w, h, slot_state)
	if type(slot_draw) == "function" then
		if not slot_state then
			slot_state = TRIGGER_STATE
			slot_state.draw = d
		end
		slot_draw(x, y, z, w, h, slot_state)
	elseif type(slot_draw) == "string" then

		local base = CompositeMaterial.base(slot_draw)
		if base then
			MaterialDeps.require(base)
			if MaterialDeps.ready_to_draw(base) then
				d:texture(CompositeMaterial.drawable(slot_draw, d.ui_renderer), x, y, z, w, h)
			end
		end
	else
		local mark_w = math.min(w, h) * 0.8
		d:rect(x + (w - mark_w) * 0.5, y + h * 0.5 - 1, z, mark_w, 2, EMPTY_MARK_COLOR, -45)
	end
end

function DropdownGrid.forget(id)
	views[id] = nil
end

local function slot_id(grid_id, index)
	local ids = slot_ids_by_grid[grid_id]
	if not ids then
		ids = {}
		slot_ids_by_grid[grid_id] = ids
	end
	local id = ids[index]
	if not id then
		id = { grid = grid_id, index = index }
		ids[index] = id
	end
	return id
end

local function open_view(options, current, columns, visible_rows, max_scroll)
	local view = { scroll = 0, accum = 0 }
	for index = 1, #options do
		if not options[index].is_spacer and not options[index].action and options[index].value == current then
			view.scroll = math.floor((index - 1) / columns) - math.floor(visible_rows / 2)
			break
		end
	end
	Scroll.clamp(view, max_scroll)
	return view
end

local function draw_slot_cell(d, id, index, option, current, slot_x, slot_y, z, size, opts)
	local hovered, clicked, held, mousedown, which = CursorState.test(d, id, slot_x, slot_y, size, size, z, "either")
	local state = SLOT_STATE
	state.draw = d
	state.index = index
	state.option = option
	state.hovered = hovered
	state.clicked = clicked
	state.held = held
	state.mousedown = mousedown
	state.which = which
	state.disabled = false
	state.current_fill_color = nil

	local selected = eval(opts.selected, state)
	if selected == nil then
		selected = not option.action and option.value == current
	end
	state.selected = selected and true or false

	local disabled = (eval(opts.disabled, state) or option.disabled) and true or false
	state.disabled = disabled

	if hovered then
		Tooltip.draw(d, eval(opts.tooltip, state) or option.text)
	end

	if disabled then
		hovered, clicked, held, mousedown, which = false, false, false, false, nil
		state.hovered, state.clicked, state.held, state.mousedown, state.which = false, false, false, false, nil
	end

	local styles, presets = opts.styles, DEFAULT_STYLES
	if state.selected then
		styles, presets = opts.selected_styles, SELECTED_STYLES
	end
	---@type DropdownGridStateName
	local state_name = disabled and "disabled" or (held and hovered and "active") or (hovered and "hover") or "neutral"

	local fill = Field.style(styles, presets, "backing", state_name, "color")
	state.current_fill_color = fill

	local border = Field.style(styles, presets, "outline", state_name, "color")

	if hovered and opts.on_hover then
		opts.on_hover(state)
	end
	if mousedown and which == "left" and opts.on_mousedown then
		opts.on_mousedown(state)
	end
	if clicked and which == "left" and opts.on_click then
		opts.on_click(state)
	end
	if clicked and which == "right" and opts.on_right_click then
		opts.on_right_click(state)
	end

	d:rect(slot_x, slot_y, z, size, size, fill)
	local inner = size - SLOT_INSET * 2
	DropdownGrid.draw_slot(d, option.slot_draw, slot_x + SLOT_INSET, slot_y + SLOT_INSET, z + 1, inner, inner, state)
	d:outline(slot_x, slot_y, z + 2, size, size, border, state.selected and "thick" or "thin")

	return clicked and which == "left"
end

function DropdownGrid.draw(d, id, x, y, z, options, opts)
	opts = opts or {}
	local count = #options
	local current = eval(opts.value)

	local layout = DropdownGrid.layout(count, opts)
	local view = views[id]
	if not view then
		view = open_view(options, current, layout.columns, layout.visible_rows, layout.max_scroll)
		views[id] = view
	end

	CARD.x, CARD.y, CARD.w = x, y, layout.w
	local card_styles = opts.card_styles
	local card_backing = card_styles and card_styles.backing and card_styles.backing.neutral
	local card_outline = card_styles and card_styles.outline and card_styles.outline.neutral
	CARD_OPTS.color = card_backing and card_backing.color or nil
	PanelBody.draw(d, CARD, layout.h, z, CARD_OPTS)
	Scroll.claim(d, view, x, y, layout.w, layout.h, z + 1)
	Scroll.wheel(d, view, layout.max_scroll, 1)
	layout = DropdownGrid.layout(count, opts, Scroll.clamp(view, layout.max_scroll))

	local clicked_value, clicked_option
	local any_clicked = false
	for index = layout.first, layout.last do
		local option = options[index]

		if not option.is_spacer then
			local slot_x, slot_y = DropdownGrid.slot_position(layout, x, y, index)
			local cell_clicked = draw_slot_cell(
				d,
				slot_id(id, index),
				index,
				option,
				current,
				slot_x,
				slot_y,
				z + 1,
				layout.slot_size,
				opts
			)
			if cell_clicked then
				any_clicked = true
				clicked_value = option.value
				clicked_option = option
			end
		end
	end

	if layout.max_scroll > 0 then
		local track_x = x + layout.w - PAD - SCROLLBAR_W
		local track_y = y + PAD
		local track_h = layout.h - PAD * 2
		local rows = math.ceil(count / layout.columns)
		Scroll.draw_bar(
			d,
			track_x,
			track_y,
			SCROLLBAR_W,
			track_h,
			z + 1,
			z + 2,
			layout.visible_rows,
			rows,
			view.scroll,
			layout.max_scroll,
			layout.slot_size
		)
	end

	d:outline(x, y, z + 6, layout.w, layout.h, card_outline and card_outline.color)

	return any_clicked, clicked_value, clicked_option
end

mod.hud_studio_dropdown_grid_component = DropdownGrid

return DropdownGrid
