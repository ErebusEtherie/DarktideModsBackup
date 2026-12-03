---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_profiler_panel then
	return mod.hud_studio_profiler_panel
end

local Profiler = mod:core(mod.hud_studio_profiler, "hud/editor/profiler")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Table = mod:core(mod.hud_studio_table_component, "hud/editor/elements/table/table")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local DropdownController = mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local PAD = PanelHeader.PAD
local LINE_H = 20

local HEADLINE_GAP = 8
local TEXT_SIZE = 13
local BTN_H = 24
local BTN_GAP = 6
local RUN_W = 90
local RUNS_W = 200
local ACTION_W = 70
local NAME_MAX_LENGTH = 64

local RUNS_SEARCH_TOKEN = "hud_studio_profiler_runs_search"
local NAME_TOKEN = "hud_studio_profiler_run_name"

local POPUP_Z_OFFSET = 20
local TABLE_LINES = 18
local WHEEL_LINES = 3

local NUMBER_W = 44
local BAR_INSET = 4

local CLOSED_BAR_H = 6
local CLOSED_SEGMENT_GAP = 4

local COLOR = {
	TEXT = C.COLOR.ROW_TEXT,
	NOTE = C.COLOR.ROW_TEXT, 
	WARN = C.COLOR.FORCE_HIDDEN,
	BAR = { 255, 120, 180, 255 },
	BAR_TRACK = { 255, 60, 62, 70 },
	CLOSED_BG = { 220, 30, 32, 38 },
}

local BAND = {}

local LINES, LINE_COLORS = {}, {}

---@class ProfilerPanelState
---@field result ProfileResult|nil       the result the models were built from
---@field models table<string, TableModel>  by category key
---@field category string                  the shown category (a Profiler.CATEGORIES key)
---@field category_ctrl FormControl        the category dropdown's control record
---@field menu table|nil                   the open category popup's state; nil = closed
---@field menu_ctx table                   its DropdownController ctx
---@field note_lines string[]|nil          the note before any run, wrapped once
---@field runs_ctrl FormControl            the saved runs dropdown's control record
---@field runs_menu table|nil              its open popup's state; nil = closed
---@field runs_ctx table                   its DropdownController ctx
---@field run_options FormOption[]|nil     the saved runs as rows; nil = list the folder again
---@field name string                      the name box's text
---@field name_ctrl FormControl            the name box's control record
---@field named_result ProfileResult|nil   the result `name` was seeded from

local ProfilerPanel = {}

---@return ProfilerPanelState
function ProfilerPanel.open()
	---@type ProfilerPanelState
	local state = { models = {}, category = "blocks", name = "" }
	local options = {}
	for i, key in ipairs(Profiler.CATEGORIES) do
		options[i] = { text = mod:localize("profiler_category_" .. key), value = key }
	end

	state.category_ctrl = Control.dropdown({
		options = options,
		get = function()
			return state.category
		end,
		set = function(value)
			state.category = value
		end,
	})
	state.menu_ctx = {
		close = function()
			state.menu = nil
		end,

		edit = function(ctrl, value)
			ctrl.set(value)
		end,
	}

	local runs_label = mod:localize("profiler_saved_runs")
	state.runs_ctrl = Control.dropdown({
		searchable = true,
		options = function()
			return state.run_options
		end,
		get = function()
			local result = Profiler.result()
			return result and result.name or runs_label
		end,
		set = function(name)
			if not Profiler.load(name) then
				mod:notify("%s", mod:localize("profiler_load_failed", name))
			end
		end,
	})
	state.runs_ctx = {
		search_token = RUNS_SEARCH_TOKEN,
		close = function()
			state.runs_menu = nil
		end,
		edit = state.menu_ctx.edit,
	}
	state.name_ctrl = Control.text({
		plain = true,
		token = NAME_TOKEN,
		input_opts = { placeholder = mod:localize("profiler_name_placeholder"), max_length = NAME_MAX_LENGTH },
		get = function()
			return state.name
		end,
		set = function(text)
			state.name = text
		end,
	})
	return state
end

---@return FormOption[]
local function run_options()
	local runs = Profiler.saved_runs()
	local options = {}
	for i, run in ipairs(runs) do
		options[i] = { value = run.name, text = run.name, display = run.date and run.name .. "\n" .. run.date }
	end
	return options
end

---@param state ProfilerPanelState
local function save(state)
	TextEdit.commit_if(NAME_TOKEN)
	local saved, exists = Profiler.save(state.name)
	if saved then
		state.name, state.run_options = saved, nil
		mod:notify("%s", mod:localize("profiler_saved", saved))
	elseif exists then
		mod:notify("%s", mod:localize("profiler_save_exists", state.name))
	else
		mod:notify("%s", mod:localize("profiler_save_failed"))
	end
end

---@param state ProfilerPanelState
---@param name string
---@return ModalSpec
local function delete_modal(state, name)
	local question = mod:localize("profiler_delete_confirm", name)
	return {
		rows = {
			Control.note({
				wrap = true,
				value = function()
					return question
				end,
			}),
		},
		commit_text = mod:localize("profiler_delete"),
		on_commit = function()
			state.run_options = nil
			if not Profiler.delete(name) then
				mod:notify("%s", mod:localize("profiler_delete_failed", name))
			end
		end,
	}
end

---@param share number|nil
---@param text string
---@return fun(d: Draw, x: number, y: number, w: number, h: number, z: number)
local function cost_cell(share, text)
	return function(d, x, y, w, h, z)

		if share then
			local track_w = w - NUMBER_W
			d:rect(x, y + BAR_INSET, z, track_w, h - BAR_INSET * 2, COLOR.BAR_TRACK)
			d:rect(x, y + BAR_INSET, z + 1, math.max(1, track_w * share), h - BAR_INSET * 2, COLOR.BAR)
		end
		d:text_right(text, 12, x, y, z + 1, w, h, COLOR.NOTE, TextMetrics.FONT)
	end
end

---@param rows ProfileRow[]
---@param max_ms number
---@param grouped boolean  lead with the group column, named on each group's first row only
---@return TableRow[]
local function table_rows(rows, max_ms, grouped)
	local out = {}
	for i = 1, #rows do
		local row = rows[i]
		local cells = { row.label, { slot_draw = cost_cell(row.ms and row.ms / max_ms, Profiler.value_text(row)) } }
		if grouped then
			local previous = rows[i - 1]
			table.insert(cells, 1, (previous and previous.group == row.group) and "" or row.group or "")
		end
		out[i] = {
			key = row.key,
			cells = cells,
			tooltip = row.tooltip and { id = row.tooltip },
			children = row.children and table_rows(row.children, max_ms, grouped),
		}
	end
	return out
end

---@param state ProfilerPanelState
---@param result ProfileResult
---@param key string
---@return TableModel
local function model_for(state, result, key)
	if state.result ~= result then
		state.result = result
		state.models = {}
	end
	local model = state.models[key]
	if not model then
		local rows = result.categories[key] or {}
		local max_ms, grouped = 0, false
		for i = 1, #rows do
			max_ms = math.max(max_ms, rows[i].ms or 0)
			grouped = grouped or rows[i].group ~= nil
		end
		local columns = {
			{ label = mod:localize("profiler_col_name"), weight = 3 },
			{ label = mod:localize("profiler_unit_" .. key), weight = 2 },
		}
		if grouped then
			table.insert(columns, 1, { label = mod:localize("profiler_col_group"), weight = 1 })
		end
		model = {
			id = "profiler_" .. key,
			columns = columns,
			rows = table_rows(rows, max_ms > 0 and max_ms or 1, grouped),
			empty_text = mod:localize("profiler_no_rows"),
			view = { scroll = 0, open = {} },
		}
		state.models[key] = model
	end
	return model
end

---@param d Draw
---@param text string
local function line(d, text, x, y, z, w, color)
	d:text_left(text, TEXT_SIZE, x, y, z, w, LINE_H, color, TextMetrics.FONT)
end

---@param ui_renderer UIRenderer
---@param w number
---@return string[]
local function empty_note_lines(ui_renderer, w)
	local lines = {}
	for hard_line in (mod:localize("profiler_empty") .. "\n"):gmatch("(.-)\n") do
		for _, wrapped in ipairs(TextMetrics.wrap_words(ui_renderer, hard_line, w)) do
			lines[#lines + 1] = wrapped
		end
	end
	return lines
end

---@class ProfilerPanelCtx
---@field on_close_panel fun()
---@field on_run fun()
---@field on_copy fun()
---@field open_modal fun(spec: ModalSpec)
---@field press_textbox fun(ctrl: FormControl, box: Rect, cx: number, cy: number, is_numeric: boolean)

---@param d Draw
---@param state ProfilerPanelState
---@param panel table   { x, y, w }
---@param z number
---@param dragging boolean
---@param ctx ProfilerPanelCtx
function ProfilerPanel.draw(d, state, panel, z, dragging, ctx)
	local result = Profiler.result()
	local run_error = Profiler.run_error()
	local x, w = panel.x + PAD, panel.w - PAD * 2

	if state.named_result ~= result then
		state.named_result, state.name = result, result and result.name or ""
	end
	state.run_options = state.run_options or run_options()
	state.runs_ctx.state, state.runs_ctx.press_textbox = state.runs_menu, ctx.press_textbox
	DropdownController.update(state.runs_ctx)

	local count = 0
	local function add(text, color)
		if text then
			count = count + 1
			LINES[count], LINE_COLORS[count] = text, color
		end
	end
	if result then
		add(Profiler.headline(result), COLOR.TEXT)
		add(Profiler.frame_line(result), COLOR.NOTE)
		add(Profiler.canvas_line(result), COLOR.NOTE)
		add(Profiler.overhead_line(result), COLOR.NOTE)
		add(Profiler.providers_line(result), COLOR.WARN)
	else

		add(run_error, COLOR.TEXT)
		state.note_lines = state.note_lines or empty_note_lines(d.ui_renderer, w)
		for i = 1, #state.note_lines do
			add(state.note_lines[i], COLOR.NOTE)
		end
	end

	local top = panel.y + PanelHeader.TITLE_H + PAD
	local headline_gap = (result or run_error) and HEADLINE_GAP or 0
	local buttons_y = top + count * LINE_H + headline_gap + PAD

	local name_y = buttons_y + BTN_H + BTN_GAP
	local category_y = name_y + BTN_H + BTN_GAP
	local table_y = (result and category_y or buttons_y) + BTN_H + PAD
	local table_h = result and (TABLE_LINES + 1) * Table.ROW_H or 0
	local height = table_y + table_h - panel.y + (result and PAD or 0)

	PanelBody.draw(d, panel, height, z)
	PanelHeader.draw(d, panel, z, dragging, { close = { on_close_panel = ctx.on_close_panel } })

	local body_z = z + 1
	for i = 1, count do
		local line_y = top + (i - 1) * LINE_H + (i > 1 and headline_gap or 0)
		line(d, LINES[i], x, line_y, body_z + 1, w, LINE_COLORS[i])
	end

	local band = Band.reset(BAND, panel.x, panel.w, PAD, BTN_GAP)
	local run_label = mod:localize(result and "profiler_rerun" or "profiler_run")
	local run_x = Band.left(band, RUN_W)
	Button.draw(d, "profiler_run", run_x, buttons_y, body_z, RUN_W, BTN_H, run_label, {
		on_click = function()
			state.menu, state.runs_menu = nil, nil
			ctx.on_run()
		end,
	})
	if #state.run_options > 0 then
		local runs_parts = Dropdown.parts(Band.right(band, RUNS_W), buttons_y, RUNS_W, BTN_H)
		if Dropdown.draw(d, state.runs_ctrl, runs_parts, state.runs_menu ~= nil, body_z) then
			state.run_options = run_options()
			state.menu = nil
			state.runs_menu = not state.runs_menu and DropdownController.open_state(state.runs_ctrl, RUNS_SEARCH_TOKEN)
				or nil
		end
		state.runs_ctx.state, state.runs_ctx.box = state.runs_menu, runs_parts.box
		DropdownController.handle_scroll(state.runs_ctx, d)
	end
	if result then
		band = Band.reset(BAND, panel.x, panel.w, PAD, BTN_GAP)
		local copy_x = Band.right(band, ACTION_W)
		local save_x = Band.right(band, ACTION_W)
		Button.draw(d, "profiler_save", save_x, name_y, body_z, ACTION_W, BTN_H, mod:localize("profiler_save"), {
			on_click = function()
				save(state)
			end,
		})
		Button.draw(d, "profiler_copy", copy_x, name_y, body_z, ACTION_W, BTN_H, mod:localize("profiler_copy"), {
			on_click = ctx.on_copy,
		})
		if result.name then
			local delete_label = mod:localize("profiler_delete")
			Button.draw(
				d,
				"profiler_delete",
				Band.right(band, ACTION_W),
				name_y,
				body_z,
				ACTION_W,
				BTN_H,
				delete_label,
				{
					on_click = function()
						ctx.open_modal(delete_modal(state, result.name))
					end,
				}
			)
		end

		local name_x, name_w = Band.rest(band)
		local name_box = { x = name_x, y = name_y, w = name_w, h = BTN_H }
		local name_ctrl = state.name_ctrl
		local name_pressed, _, name_input =
			TextInput.draw(d, name_ctrl, name_box, TextEdit.is_focused(NAME_TOKEN), body_z, name_ctrl.input_opts)
		if name_pressed then
			ctx.press_textbox(name_ctrl, name_input, d.cx, d.cy, false)
		end

		local parts = Dropdown.parts(x, category_y, w, BTN_H)
		if Dropdown.draw(d, state.category_ctrl, parts, state.menu ~= nil, body_z) then
			state.menu = not state.menu and DropdownController.open_state(state.category_ctrl) or nil
		end
		state.menu_ctx.state, state.menu_ctx.box = state.menu, parts.box
		DropdownController.handle_scroll(state.menu_ctx, d)
		DropdownController.draw_popup(d, state.menu_ctx, z + POPUP_Z_OFFSET)

		local model = model_for(state, result, state.category)
		local lay = Table.prepare(model, nil, x, table_y, w, table_h, d.ui_renderer)

		Scroll.wheel(d, model.view, lay.max_scroll, WHEEL_LINES)
		Table.draw(d, lay, body_z + 1)
	end

	DropdownController.draw_popup(d, state.runs_ctx, z + POPUP_Z_OFFSET)
end

---@param d Draw
---@param panel table   { x, y, w }
---@param z number
function ProfilerPanel.draw_closed(d, panel, z)
	if not Profiler.running() then
		return
	end
	local done, total, waiting = Profiler.progress()
	local text = waiting and mod:localize("profiler_waiting")
		or mod:localize("profiler_running", math.floor(done), total)
	local height = PAD + LINE_H + CLOSED_BAR_H + PAD
	d:rect(panel.x, panel.y, z, panel.w, height, COLOR.CLOSED_BG)
	line(d, text, panel.x + PAD, panel.y + PAD, z + 1, panel.w - PAD * 2, COLOR.TEXT)

	local seg_w = (panel.w - PAD * 2 - CLOSED_SEGMENT_GAP * (total - 1)) / total
	local bar_y = panel.y + PAD + LINE_H
	for i = 1, total do
		local seg_x = panel.x + PAD + (i - 1) * (seg_w + CLOSED_SEGMENT_GAP)
		local fill = math.min(1, math.max(0, done - (i - 1)))
		d:rect(seg_x, bar_y, z + 1, seg_w, CLOSED_BAR_H, COLOR.BAR_TRACK)
		if fill > 0 then
			d:rect(seg_x, bar_y, z + 2, math.max(1, seg_w * fill), CLOSED_BAR_H, COLOR.BAR)
		end
	end
end

mod.hud_studio_profiler_panel = ProfilerPanel

return ProfilerPanel
