
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_layout_component then
	return mod.hud_studio_ide_layout_component
end

local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local FuncDesc = mod:core(mod.hud_studio_ide_func_desc_component, "hud/editor/elements/ide/ide_func_desc")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local IdeSidebar = mod:core(mod.hud_studio_ide_sidebar_component, "hud/editor/elements/ide/ide_sidebar")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local LegacyLeaves = mod:core(mod.hud_studio_legacy_leaves, "sources/legacy_leaves")
local Store = mod:core(mod.hud_studio_store, "document/store")
local IdeFunction = mod:core(mod.hud_studio_ide_function_component, "hud/editor/elements/ide/ide_function")
local IdeTabs = mod:core(mod.hud_studio_ide_tabs_component, "hud/editor/elements/ide/ide_tabs")
local ScriptTabsController =
	mod:core(mod.hud_studio_ide_script_tabs_controller, "hud/editor/elements/ide/ide_script_tabs_controller")
local ScriptTabsLayout =
	mod:core(mod.hud_studio_ide_script_tabs_layout, "hud/editor/elements/ide/ide_script_tabs_layout")

local PANEL = Constants.PANEL
local node_label = NodeRow.label
local rect, set, trim = Singleton.rect, Singleton.set, Singleton.trim

local DEFAULT_SCOPE = { "t", "dt", "state", "block", "became_visible", "gamemode" }

local ERROR_LABEL = "ERROR: "
local WARNING_LABEL = "WARNING: "
local DYNAMIC_CALL_WARNING = "dynamic workspace function call (workspace[...]): not tracked for moves"

local SHARED_READ_WARNINGS = {}
for _, name in ipairs(WorkspaceFunctions.CALLER_ONLY) do
	SHARED_READ_WARNINGS[name] = "shared functions can't read `"
		.. name
		.. "` (it raises when called): pass what you need as arguments"
end
local LINE_H = 18 
local BLOCK_GAP = 4 
local BODY_MIN_ROWS = 24 
local BODY_TEXT_INSET = 4 
local BODY_TUCK_TOP = 2 
local BODY_TUCK_BOTTOM = 6 
local GUTTER_W = 20 
local GUTTER_GAP = 6 
local GUTTER_INSET = 4 
local CODE_INDENT = 12 
local BODY_INDENT = 16 
local FOOT_H = 14 
local EMPTY_H = BODY_MIN_ROWS * PANEL.MULTILINE_LINE_H 
local SCREEN_MARGIN = 8 
local MIN_WINDOW_H = 8 * PANEL.MULTILINE_LINE_H 
local SETUP_MIN_ROWS = 4 
local SETUP_HEAD = "-- Locals here are per-block, never shared"
local EDIT_FUNCTION = "--- [EDIT FUNCTION]"

---@class IdeErrorRect : Rect
---@field lines string[]     the report: one line, cut short if it runs long
---@field line integer|nil   the body line it points at
---@field warning boolean     a warning, not an error (no line, the warning colour)
---@field strip Rect         the pinned line's backing, across the whole column

---@class IdeLayoutRects
---@field empty boolean
---@field blank Rect      the placeholder's box right of the script index, while `empty`
---@field frame Rect      the whole panel, title bar included
---@field title Rect
---@field title_text string
---@field scripts table   the sidebar: the script index or the script search (see IdeSidebar.prepare)
---@field script_tabs IdeScriptTabsLayout  the open scripts' tab row and breadcrumb
---@field tabs IdeTabsLayout  the bottom strip
---@field desc FuncDescLayout|nil  the blurb; nil on a rendererless pass
---@field scope string[]  the body's parameters
---@field rv string|nil   the local the scaffold declares and returns; nil for the block script
---@field node_type table|nil
---@field error IdeErrorRect|nil  the open binding's compile / runtime error
---@field sig Rect        `function x_func(...)`
---@field sig_text string
---@field declare Rect    `local x = nil`
---@field declare_text string
---@field gutter Rect     the line numbers, beside the body
---@field body Rect       the editable box
---@field body_token string|nil
---@field line_rows integer[]|nil  the visual row each line number sits on
---@field error_rows { first: integer, count: integer }|nil  the rows the erroring line spans
---@field ret Rect        `return x`
---@field ret_text string
---@field end_line Rect   `end`
---@field scaffold Rect   everything around the body that presses as the body does
---@field window Rect     what shows of the stack from the blurb down to `end`
---@field view ScrollView|nil  the open tab's scroll, in lines
---@field scroll integer
---@field max_scroll integer
---@field line_count integer  the stack's lines, for the scrollbar
---@field functions WorkspaceFunctionRecord[]  the owner's workspace functions, for the docs tree and autocomplete
---@field setup IdeSetupRects|nil  a workspace function's one-time section and header; nil otherwise

---@class IdeSetupRects
---@field head Rect          the comment line over the one-time box
---@field head_text string
---@field gutter Rect        the one-time box's line numbers
---@field body Rect          the one-time box
---@field token string|nil
---@field line_rows integer[]|nil
---@field error_rows { first: integer, count: integer }|nil
---@field notes Rect[]       the generated annotation lines
---@field note_texts string[]
---@field header Rect        the annotation lines: pressed, they edit the signature

local IdeLayout = {}

---@type IdeLayoutRects
local L = {
	empty = false,
	blank = rect(),
	frame = rect(),
	title = rect(),
	sig = rect(),
	declare = rect(),
	gutter = rect(),
	body = rect(),
	ret = rect(),
	end_line = rect(),
	scaffold = rect(),
	window = rect(),
	scroll = 0,
	max_scroll = 0,
	line_count = 0,
}

---@type IdeErrorRect
local ERROR = rect()
ERROR.lines = {}
local ERROR_STRIP = rect()
local ERROR_ROWS = { first = 0, count = 0 }

---@type IdeSetupRects
local SETUP = {
	head = rect(),
	head_text = SETUP_HEAD,
	gutter = rect(),
	body = rect(),
	notes = {},
	note_texts = {},
	header = rect(),
}
local SETUP_ERROR_ROWS = { first = 0, count = 0 }

local _scope_record, _scope = nil, nil

---@param record WorkspaceFunctionRecord
---@return string[]
local function function_scope(record)
	if record ~= _scope_record then
		_scope_record, _scope = record, IdeFunction.scope(record)
	end
	return _scope
end

---@param out { first: integer, count: integer }
---@param starts integer[]|nil  each line's first row
---@param row_count integer
---@param line integer|nil
---@return { first: integer, count: integer }|nil
local function error_span(out, starts, row_count, line)
	local first = line and starts and starts[line]
	if not first then
		return nil
	end
	out.first = first
	out.count = (starts[line + 1] or row_count + 1) - first
	return out
end

local BAND = {}

local TOPS, BOTTOMS = {}, {}

---@param count integer
---@param top number
---@param h number
---@return integer count
local function add_line(count, top, h)
	count = count + 1
	TOPS[count], BOTTOMS[count] = top, top + h
	return count
end

---@param scroll integer
---@return number
local function scrolled_by(scroll)
	return TOPS[scroll + 1] - TOPS[1]
end

local TABS_MODEL, DESC_MODEL, SCRIPTS_MODEL, SCRIPT_TABS_MODEL = {}, {}, {}, {}

---@param target IdeTarget
---@param desc IdeTargetDesc
---@param node_type table|nil
---@return string[]
local function scope_of(target, desc, node_type)
	if desc.block_level then
		return Visibility.BLOCK_SCOPE
	end
	local callbacks = node_type and node_type.callbacks
	local binding = callbacks and (target.style and callbacks.style or callbacks.value)
	return binding and binding.scope or DEFAULT_SCOPE
end

---@param ctx IdeCtx
---@return IdeLayoutRects
local function layout_empty(ctx)
	local panel = ctx.panel
	set(L.title, panel.x, panel.y, panel.w, PANEL.TITLE_H)
	local band = Band.reset(BAND, panel.x, panel.w, 0, 0)
	local scripts_x = Band.left(band, IdeSidebar.WIDTH)
	local column_x, column_w = Band.rest(band)
	local top = panel.y + PANEL.TITLE_H
	set(L.blank, column_x, top, column_w, EMPTY_H)
	set(L.frame, panel.x, panel.y, panel.w, PANEL.TITLE_H + EMPTY_H)

	local scripts_model = SCRIPTS_MODEL
	scripts_model.rows, scripts_model.view, scripts_model.ide = ScriptList.collect(ctx.frame), ctx.scripts_view, ctx.ide
	scripts_model.ui_renderer = ctx.ui_renderer
	L.scripts = IdeSidebar.prepare(scripts_model, scripts_x, top, EMPTY_H)

	L.empty = true
	L.title_text = ""
	L.tabs, L.script_tabs, L.desc, L.error = nil, nil, nil, nil, nil
	L.body_token, L.line_rows, L.error_rows = nil, nil, nil
	L.view, L.scroll, L.max_scroll, L.line_count = nil, 0, 0, 0
	L.setup, L.functions = nil, nil
	return L
end

---@param ide IdeTarget
---@param block Block|nil
---@return WorkspaceFunctionRecord[]
local function owner_functions(ide, block)
	if ide.workspace_function then
		return Store.list_functions(IdeTarget.function_workspace(ide))
	end
	return (WorkspaceFunctions.owner_of(block))
end

---@param ctrl table|nil
---@return boolean
local function lines_moved(ctrl)
	if not (ctrl and TextEdit.is_focused(ctrl.token)) then
		return false
	end
	local _, live_breaks = TextEdit.text():gsub("\n", "")
	local _, saved_breaks = tostring(ctrl.get() or ""):gsub("\n", "")
	return live_breaks ~= saved_breaks
end

---@return string|nil message
---@return boolean warning
---@return IdeFunctionRegion|nil region  the box `line` is in
---@return integer|nil line
local function report(ide, desc, block, node, record, ctrl, setup_ctrl)
	if lines_moved(ctrl) or lines_moved(setup_ctrl) then
		return nil, false, nil, nil
	end
	if record and ide.workspace_function then
		local setup_text, body_text = record.setup or "", record.body or ""
		local message, region, line = IdeFunction.problem(ide, record)

		local thrash = not message and IdeFunction.thrash_warning(ide, record)
		if thrash then
			return thrash, true, nil, nil
		end
		local denied = not message
			and record.shared
			and (WorkspaceFunctions.caller_only_read(setup_text) or WorkspaceFunctions.caller_only_read(body_text))
		if denied then
			return SHARED_READ_WARNINGS[denied], true, nil, nil
		end
		if
			not message and (WorkspaceFunctions.dynamic_call(setup_text) or WorkspaceFunctions.dynamic_call(body_text))
		then
			return DYNAMIC_CALL_WARNING, true, nil, nil
		end
		local legacy = not message and (LegacyLeaves.warning(setup_text) or LegacyLeaves.warning(body_text))
		if legacy then
			return legacy, true, nil, nil
		end
		return message, false, region, line
	end
	local error_text = block.binding_error and block:binding_error(node, desc.error_key)
	if not error_text then
		local rec = IdeTarget.record(ide)
		if rec ~= nil and WorkspaceFunctions.dynamic_call(rec.body) then
			return DYNAMIC_CALL_WARNING, true, nil, nil
		end

		local legacy = rec ~= nil and LegacyLeaves.warning(rec.body)
		if legacy then
			return legacy, true, nil, nil
		end
		return nil, false, nil, nil
	end

	local is_block_script = desc.block_level and desc.carrier == "script"
	local line, message = IdeTarget.split_error(error_text, is_block_script and 0 or 1)
	return message, false, line and "body" or nil, line
end

---@param owner string  the function's owner key
---@param setup_line integer|nil  the one-time line the report points at
---@return number y
---@return integer line_count
---@return integer setup_first  the stack line of the box's first row
local function layout_setup(
	owner,
	record,
	setup_ctrl,
	wrapped,
	starts,
	setup_line,
	x,
	w,
	gutter_x,
	gutter_w,
	y,
	line_count
)
	local setup = SETUP
	setup.head_text = record.shared and IdeFunction.shared_head(owner, record) or SETUP_HEAD
	set(setup.head, x, y, w, LINE_H)
	line_count = add_line(line_count, y, LINE_H)
	y = y + LINE_H
	local rows = math.max(SETUP_MIN_ROWS, wrapped and #wrapped or 0)
	local setup_h = rows * PANEL.MULTILINE_LINE_H + PANEL.MULTILINE_PAD * 2
	set(setup.gutter, gutter_x, y, gutter_w, setup_h)
	set(setup.body, x, y, w, setup_h)
	local setup_first = line_count + 1
	for row = 1, rows do
		line_count =
			add_line(line_count, y + PANEL.MULTILINE_PAD + (row - 1) * PANEL.MULTILINE_LINE_H, PANEL.MULTILINE_LINE_H)
	end
	y = y + setup_h + BLOCK_GAP
	setup.token = setup_ctrl and setup_ctrl.token
	setup.line_rows = starts

	setup.error_rows = error_span(SETUP_ERROR_ROWS, starts, wrapped and #wrapped or 0, setup_line)
	local notes = IdeFunction.annotations(record)

	table.insert(notes, 1, EDIT_FUNCTION)
	local header_y = y
	for i = 1, #notes do
		setup.note_texts[i] = notes[i]
		set(Singleton.at(setup.notes, i), x, y, w, LINE_H)
		line_count = add_line(line_count, y, LINE_H)
		y = y + LINE_H
	end
	trim(setup.notes, #notes)
	trim(setup.note_texts, #notes)

	set(setup.header, x, header_y, w, y - header_y)
	return y, line_count, setup_first
end

---@param ctx IdeCtx
---@param ctrl table|nil  the body's text control (see IdeController.body_ctrl)
---@param setup_ctrl table|nil  a workspace function's one-time box (see IdeController.setup_ctrl)
---@return IdeLayoutRects|nil  nil when nothing is open or the anchor has left the document
function IdeLayout.layout(ctx, ctrl, setup_ctrl)
	local ide = ctx.ide
	if not ide then
		return nil
	end
	if ide.empty then
		return layout_empty(ctx)
	end
	local node, block = IdeTarget.anchor(ide)

	local desc = IdeTarget.describe(ide)

	local record = desc.workspace_function and IdeTarget.record(ide)
	local is_function = record ~= nil

	if desc.workspace_function then
		if not record then
			return nil
		end
	elseif not (desc.block_level and block or node) then
		return nil
	end

	local is_block_script = desc.block_level and desc.carrier == "script"
	local node_type = node and NodeTypes.get(node.type)
	local scope = is_function and function_scope(record) or scope_of(ide, desc, node_type)
	local functions = owner_functions(ide, block)

	local panel = ctx.panel
	local ui_renderer = ctx.ui_renderer
	local pad = PANEL.PAD

	set(L.title, panel.x, panel.y, panel.w, PANEL.TITLE_H)

	local band = Band.reset(BAND, panel.x, panel.w, 0, 0)
	local scripts_x = Band.left(band, IdeSidebar.WIDTH)
	local column_x, column_w = Band.rest(band)

	local code_w = column_w - GUTTER_INSET - CODE_INDENT - pad
	local gutter_w = GUTTER_W
	local wrapped, _, starts = nil, nil, nil

	local setup_wrapped, setup_starts = nil, nil
	if ctrl and ui_renderer then
		wrapped, _, starts =
			TextMetrics.multiline_rows(ui_renderer, ctrl, code_w - gutter_w - BODY_INDENT - BODY_TEXT_INSET * 2)
		if setup_ctrl then
			setup_wrapped, _, setup_starts =
				TextMetrics.multiline_rows(ui_renderer, setup_ctrl, code_w - gutter_w - BODY_TEXT_INSET * 2)
		end

		local digits = string.rep("0", #tostring(math.max(#starts, setup_starts and #setup_starts or 0)))
		local number_font, number_size = TextMetrics.code_face()
		local needed_w = math.ceil(TextMetrics.measure(ui_renderer, digits, false, number_size, number_font))
			+ GUTTER_GAP

		if #digits > 2 and needed_w > gutter_w then
			gutter_w = needed_w
			wrapped, _, starts =
				TextMetrics.multiline_rows(ui_renderer, ctrl, code_w - gutter_w - BODY_INDENT - BODY_TEXT_INSET * 2)
			if setup_ctrl then
				setup_wrapped, _, setup_starts =
					TextMetrics.multiline_rows(ui_renderer, setup_ctrl, code_w - gutter_w - BODY_TEXT_INSET * 2)
			end
		end
	end
	band = Band.reset(BAND, column_x + GUTTER_INSET, column_w - GUTTER_INSET - pad, 0, 0)
	local gutter_x = Band.left(band, gutter_w, CODE_INDENT)
	local x, w = Band.rest(band)

	local tabs_model = SCRIPT_TABS_MODEL
	tabs_model.tabs, tabs_model.ide = ScriptTabsController.tabs(ctx.frame), ide
	tabs_model.block, tabs_model.node, tabs_model.segments = block, node, desc.segments
	local script_tabs = ScriptTabsLayout.prepare(tabs_model, column_x, panel.y + PANEL.TITLE_H, column_w, ui_renderer)
	local y = panel.y + PANEL.TITLE_H + script_tabs.h + pad

	local message, warning, region, line = report(ide, desc, block, node, record, ctrl, setup_ctrl)
	local err = nil
	if message and ui_renderer then

		local where = line and ((region == "setup" and "setup " or "") .. line .. ": ") or ""
		local wrapped = TextEdit.wrap_text(
			(warning and WARNING_LABEL or ERROR_LABEL) .. where .. message,
			TextMetrics.wrap_width(ui_renderer, w)
		)
		err = ERROR

		err.lines[1] = #wrapped > 1 and (wrapped[1] .. "...") or wrapped[1]
		trim(err.lines, 1)
		err.line = region == "body" and line or nil
		err.warning = warning
		set(err, x, y, w, LINE_H)
		set(ERROR_STRIP, column_x, y, column_w, LINE_H)
		err.strip = ERROR_STRIP
	end
	y = y + LINE_H

	local stack_top = y
	local line_count = 0

	local blurb = nil
	if ui_renderer and not is_function then
		local model = DESC_MODEL
		model.rv, model.target, model.node_type = desc.rv, desc, node_type
		model.block, model.node = block, node
		blurb = FuncDesc.prepare(model, x, y, w, ui_renderer)
		y = y + blurb.h + BLOCK_GAP
		local prose_line_h = blurb.text.h / #blurb.lines
		for i = 1, #blurb.lines do
			line_count = add_line(line_count, blurb.text.y + (i - 1) * prose_line_h, prose_line_h)
		end
		if blurb.ret_line then
			line_count = add_line(line_count, blurb.ret.y, blurb.ret.h)
		end
	end

	local setup, setup_first = nil, nil
	if is_function then
		local setup_line = region == "setup" and line or nil
		setup = SETUP
		y, line_count, setup_first = layout_setup(
			ide.function_owner,
			record,
			setup_ctrl,
			setup_wrapped,
			setup_starts,
			setup_line,
			x,
			w,
			gutter_x,
			gutter_w,
			y,
			line_count
		)
	end

	set(L.sig, x, y, w, LINE_H)
	line_count = add_line(line_count, y, LINE_H)

	local scaffold_y = is_function and L.sig.y or (blurb or L.sig).y
	y = y + LINE_H
	local declare_y = y

	if is_function then
		y = y - BODY_TUCK_TOP
	else
		line_count = add_line(line_count, y, LINE_H)
		y = y + LINE_H - BODY_TUCK_TOP
	end

	local rows = BODY_MIN_ROWS

	local line_rows, error_rows = starts, nil
	if wrapped then
		rows = math.max(rows, #wrapped)
		error_rows = error_span(ERROR_ROWS, starts, #wrapped, err and err.line)
	end

	local body_x, body_w = x + BODY_INDENT, w - BODY_INDENT
	local body_h = rows * PANEL.MULTILINE_LINE_H + PANEL.MULTILINE_PAD * 2
	set(L.gutter, gutter_x, y, gutter_w, body_h)
	set(L.body, body_x, y, body_w, body_h)
	set(L.declare, body_x + BODY_TEXT_INSET, declare_y, body_w - BODY_TEXT_INSET, is_function and 0 or LINE_H)

	local body_first = line_count + 1
	local rows_top = y + PANEL.MULTILINE_PAD
	for row = 1, rows do
		line_count = add_line(line_count, rows_top + (row - 1) * PANEL.MULTILINE_LINE_H, PANEL.MULTILINE_LINE_H)
	end
	y = y + body_h - BODY_TUCK_BOTTOM

	local ret_h = (is_block_script or is_function) and 0 or LINE_H
	set(L.ret, body_x + BODY_TEXT_INSET, y, body_w - BODY_TEXT_INSET, ret_h)
	if ret_h > 0 then
		line_count = add_line(line_count, y, ret_h)
	end
	y = y + ret_h

	set(L.end_line, x, y, w, LINE_H)
	line_count = add_line(line_count, y, LINE_H)
	y = y + FOOT_H + (pad - 3)

	local stack_h = y - stack_top
	local _, screen_h = HudScale.screen()
	local room = screen_h - SCREEN_MARGIN - stack_top - IdeTabs.height()
	local window_h = math.min(stack_h, math.max(MIN_WINDOW_H, room))

	local max_scroll = 0
	local overflow = stack_h - window_h
	if overflow > 0 then
		max_scroll = line_count - 1
		for line = 2, line_count do
			if TOPS[line] - TOPS[1] >= overflow then
				max_scroll = line - 1
				break
			end
		end
	end

	local view = ScriptTabsController.view(ide)
	local scroll = ui_renderer and Scroll.clamp(view, max_scroll) or math.min(view.scroll or 0, max_scroll)

	if ui_renderer then

		local max_before = view.max_scroll
		if max_before and max_before > 0 and scroll == max_before and max_scroll > max_before then
			scroll = max_scroll
			view.scroll = scroll
		end
		view.max_scroll = max_scroll
	end

	local in_body = ctrl ~= nil and TextEdit.is_focused(ctrl.token)
	local in_setup = not in_body and setup_ctrl ~= nil and TextEdit.is_focused(setup_ctrl.token)
	if not ui_renderer then

	elseif in_body or in_setup then
		local caret_row = TextEdit.caret_rc()
		local token = TextEdit.token()
		if caret_row ~= view.caret_row or token ~= view.caret_token then
			view.caret_row, view.caret_token = caret_row, token
			local line = math.min((in_body and body_first or setup_first) + caret_row - 1, line_count)

			if in_body and wrapped and caret_row >= #wrapped and #wrapped >= rows then
				line = line_count
			end

			if view.centre_caret then
				view.centre_caret = nil
				scroll = 0
				while scroll < max_scroll and TOPS[line] - scrolled_by(scroll) > stack_top + window_h / 2 do
					scroll = scroll + 1
				end
			elseif line - 1 < scroll then
				scroll = line - 1
			else
				while scroll < max_scroll and BOTTOMS[line] - scrolled_by(scroll) > stack_top + window_h do
					scroll = scroll + 1
				end
			end
			view.scroll, view.accum = scroll, 0
		end
	else
		view.caret_row, view.caret_token = nil, nil
	end

	local shift = scrolled_by(scroll)
	if setup then
		setup.head.y, setup.gutter.y, setup.body.y = setup.head.y - shift, setup.gutter.y - shift, setup.body.y - shift
		setup.header.y = setup.header.y - shift
		for i = 1, #setup.notes do
			setup.notes[i].y = setup.notes[i].y - shift
		end
	end
	if blurb then
		blurb.y, blurb.text.y, blurb.ret.y = blurb.y - shift, blurb.text.y - shift, blurb.ret.y - shift
	end
	L.sig.y, L.declare.y = L.sig.y - shift, L.declare.y - shift
	L.gutter.y, L.body.y = L.gutter.y - shift, L.body.y - shift
	L.ret.y, L.end_line.y = L.ret.y - shift, L.end_line.y - shift
	set(L.scaffold, gutter_x, scaffold_y - shift, x + w - gutter_x, y - scaffold_y)
	set(L.window, column_x, stack_top, column_w, window_h)
	y = stack_top + window_h

	local script_rows = ScriptList.collect(ctx.frame)
	local tabs_model = TABS_MODEL
	tabs_model.script_rows, tabs_model.scope, tabs_model.node_type = script_rows, scope, node_type
	tabs_model.functions = functions
	local tabs = IdeTabs.prepare(tabs_model, panel.x, y, panel.w, ui_renderer)

	local scripts_model = SCRIPTS_MODEL
	scripts_model.rows, scripts_model.view, scripts_model.ide = script_rows, ctx.scripts_view, ide
	scripts_model.ui_renderer = ui_renderer
	local scripts_y = panel.y + PANEL.TITLE_H
	L.scripts = IdeSidebar.prepare(scripts_model, scripts_x, scripts_y, y - scripts_y)

	y = y + tabs.h
	set(L.frame, panel.x, panel.y, panel.w, y - panel.y)

	local owner = block and block.name or IdeTarget.function_owner_label(ide)
	if node then
		owner = owner .. " → " .. node_label(node)
	end
	L.title_text = owner .. " → " .. desc.path

	local rv = desc.rv
	L.empty = false
	L.tabs = tabs
	L.script_tabs = script_tabs
	L.desc = blurb
	L.scope = scope
	L.rv = not (is_block_script or is_function) and rv or nil
	L.node_type = node_type
	L.error = err
	L.functions = functions
	L.setup = setup
	if is_function then
		L.sig_text, L.declare_text, L.ret_text = IdeFunction.declaration(record), "", ""
	else
		L.sig_text = "function " .. desc.fn .. "(" .. table.concat(scope, ", ") .. ")"
		L.declare_text = is_block_script and mod:localize("ide_block_script_declare") or ("local " .. rv .. " = nil")
		L.ret_text = is_block_script and "" or ("return " .. rv)
	end
	L.body_token = ctrl and ctrl.token
	L.line_rows = line_rows
	L.error_rows = error_rows
	L.view = view
	L.scroll = scroll
	L.max_scroll = max_scroll
	L.line_count = line_count

	return L
end

mod.hud_studio_ide_layout_component = IdeLayout

return IdeLayout
