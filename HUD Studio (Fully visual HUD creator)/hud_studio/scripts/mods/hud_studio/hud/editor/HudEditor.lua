

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")

local Session = mod:core(mod.hud_studio_session, "document/session")
local LibraryInsert = mod:core(mod.hud_studio_library_insert, "document/library_insert")
local Commands = mod:core(mod.hud_studio_commands, "document/commands")
local History = mod:core(mod.hud_studio_history, "document/history")

local BlockRebindForm = mod:core(mod.hud_studio_block_rebind_form, "hud/editor/forms/block_rebind_form")
local BlockSaveForm = mod:core(mod.hud_studio_block_save_form, "hud/editor/forms/block_save_form")
local FolderForm = mod:core(mod.hud_studio_folder_form, "hud/editor/forms/folder_form")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local EditorInput = mod:core(mod.hud_studio_editor_input, "hooks/editor_input")
local BrowserLoader = mod:core(mod.hud_studio_browser_loader, "assets/browser_loader")
local BlockLibraryLayout =
	mod:core(mod.hud_studio_block_library_layout, "hud/editor/elements/block_library/block_library_layout")
local LibraryController =
	mod:core(mod.hud_studio_block_library_controller, "hud/editor/elements/block_library/block_library_controller")
local BrowserData = mod:core(mod.hud_studio_material_categories, "assets/material_categories")
local Constants = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local DrawCalls = mod:core(mod.hud_studio_draw_calls, "hud/editor/elements/draw_calls")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local EditorCanvas = mod:core(mod.hud_studio_editor_canvas_component, "hud/editor/elements/canvas/editor_canvas")
local GuidesDraw = mod:core(mod.hud_studio_guides_draw, "hud/editor/elements/guides/guides")
local Guides = mod:core(mod.hud_studio_guides, "document/guides")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local BlocksPanel = mod:core(mod.hud_studio_blocks_panel_component, "hud/editor/elements/blocks_panel/blocks_panel")
local RowRename = mod:core(mod.hud_studio_row_rename_component, "hud/editor/elements/blocks_panel/row_rename")
local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local TreePress = mod:core(mod.hud_studio_tree_press, "hud/editor/input/tree_press")
local PropertyPanel =
	mod:core(mod.hud_studio_property_panel_component, "hud/editor/elements/property_panel/property_panel")
local BlocksSideToolbar =
	mod:core(mod.hud_studio_blocks_side_toolbar_component, "hud/editor/elements/blocks_panel/blocks_panel_side_toolbar")
local MaterialBrowserController = mod:core(
	mod.hud_studio_material_browser_controller,
	"hud/editor/elements/material_browser/material_browser_controller"
)
local ThresholdDesignerController = mod:core(
	mod.hud_studio_threshold_designer_controller,
	"hud/editor/elements/threshold_designer/threshold_designer_controller"
)
local ConditionBuilderController = mod:core(
	mod.hud_studio_condition_builder_controller,
	"hud/editor/elements/condition_builder/condition_builder_controller"
)
local TextChainController =
	mod:core(mod.hud_studio_text_chain_controller, "hud/editor/elements/text_chain/text_chain_controller")
local IdeController = mod:core(mod.hud_studio_ide_controller, "hud/editor/elements/ide/ide_controller")
local FunctionForm = mod:core(mod.hud_studio_function_form, "hud/editor/forms/function_form")
local IdeFunction = mod:core(mod.hud_studio_ide_function_component, "hud/editor/elements/ide/ide_function")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local IdeAutocompletePopup =
	mod:core(mod.hud_studio_ide_autocomplete_popup_component, "hud/editor/elements/ide/ide_autocomplete_popup")
local HelpController = mod:core(mod.hud_studio_help_controller, "hud/editor/elements/help/help_controller")
local Profiler = mod:core(mod.hud_studio_profiler, "hud/editor/profiler")
local ProfilerPanel = mod:core(mod.hud_studio_profiler_panel, "hud/editor/elements/profiler/profiler_panel")
local CaptureMode = mod:core(mod.hud_studio_capture_mode, "hud/editor/elements/capture/capture_mode")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local ScriptTabsController =
	mod:core(mod.hud_studio_ide_script_tabs_controller, "hud/editor/elements/ide/ide_script_tabs_controller")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Numeric = mod:core(mod.hud_studio_numeric_component, "hud/editor/elements/field/numeric")
local Popups = mod:core(mod.hud_studio_field_popups, "hud/editor/elements/field/popups")
local ContextMenu = mod:core(mod.hud_studio_context_menu, "hud/editor/elements/context_menu/context_menu_panel")
local DropdownController = mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local FieldEdit = mod:core(mod.hud_studio_field_edit, "hud/editor/forms/field_edit")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")

local PropertyForm = mod:core(mod.hud_studio_property_form, "hud/editor/forms/property_form")
local Modal = mod:core(mod.hud_studio_modal, "hud/editor/elements/modal/modal")
local SidePanel = mod:core(mod.hud_studio_side_panel_component, "hud/editor/elements/panel/side_panel")
local ImportExportForm = mod:core(mod.hud_studio_import_export_form, "hud/editor/forms/import_export_form")
local ProfileForm = mod:core(mod.hud_studio_profile_form, "hud/editor/forms/profile_form")
local Store = mod:core(mod.hud_studio_store, "document/store")
local DarktideMap = mod:core(mod.hud_studio_darktide_map, "hud/editor/elements/darktide_map/darktide_map")
local ContextMenuController =
	mod:core(mod.hud_studio_context_menu_controller, "hud/editor/elements/context_menu/context_menu_controller")
local BlocksTree = mod:core(mod.hud_studio_blocks_tree, "hud/editor/models/blocks_tree")

local DragController = mod:core(mod.hud_studio_drag_controller, "hud/editor/input/drag_controller")
local KeyboardNav = mod:core(mod.hud_studio_keyboard_nav, "hud/editor/input/keyboard_nav")
local MultiSelect = mod:core(mod.hud_studio_multi_select, "hud/editor/models/multi_select")
local Selection = mod:core(mod.hud_studio_selection, "hud/editor/models/selection")

local PANEL = Constants.PANEL

---@class FloatPanelSpec
---@field id string
---@field title string     loc key
---@field x number         where it first opens, design px from the screen top-left
---@field y number
---@field width number
---@field designer boolean|nil
---@field is_open fun(self: HudEditor): boolean
---@field close (fun(self: HudEditor))|nil  nil = Escape and going inert leave it open
---@field layout (fun(self: HudEditor))|nil  this frame's layout, kept on the element
---@field scroll (fun(self: HudEditor): boolean)|nil  applies the wheel; true = moved, lay out again
---@field draw fun(self: HudEditor, d: Draw, z: number)
---@field persist boolean|nil  outlives the editor: going inert leaves it open, and draw_closed runs while closed
---@field draw_closed (fun(self: HudEditor, d: Draw, z: number))|nil

---@type FloatPanelSpec[]
local FLOATS = {
	{
		id = "darktide",
		title = "dt_canvas_title",
		x = 420,
		y = 200,
		width = DarktideMap.WIDTH,
		is_open = function(self)
			return self._dt.open
		end,
		draw = function(self, d, z)
			local panel = self._floats.darktide
			DarktideMap.draw(d, self._dt, panel, z, PanelHeader.dragging(d, panel), self._field_ctx)
		end,
	},
	{
		id = "threshold",
		title = "panel_threshold_title",
		x = 470,
		y = 200,
		width = PANEL.THRESHOLD_WIDTH,
		designer = true,
		is_open = function(self)
			return self._td ~= nil
		end,
		close = function(self)
			self:_close_td()
		end,
		layout = function(self)
			self._td_lay = ThresholdDesignerController.layout(self:_td_ctx())
		end,
		draw = function(self, d, z)
			ThresholdDesignerController.draw(d, self:_td_ctx(), z)
		end,
	},
	{
		id = "text_chain",
		title = "panel_text_chain_title",
		x = 520,
		y = 240,
		width = PANEL.TEXT_CHAIN_WIDTH,
		designer = true,
		is_open = function(self)
			return self._tc ~= nil
		end,
		close = function(self)
			self:_close_tc()
		end,
		layout = function(self)
			self._tc_lay = TextChainController.layout(self:_tc_ctx())
		end,
		draw = function(self, d, z)
			TextChainController.draw(d, self:_tc_ctx(), z)
		end,
	},
	{
		id = "condition",
		title = "panel_condition_title",
		x = 400,
		y = 200,
		width = PANEL.CONDITION_WIDTH,
		designer = true,
		is_open = function(self)
			return self._cb ~= nil
		end,
		close = function(self)
			self:_close_cb()
		end,
		layout = function(self)
			self._cb_lay = ConditionBuilderController.layout(self:_cb_ctx())
		end,
		draw = function(self, d, z)
			ConditionBuilderController.draw(d, self:_cb_ctx(), z)
		end,
	},
	{
		id = "browser",
		title = "panel_texture_browser_title",
		x = 500,
		y = 150,
		width = PANEL.BROWSER_WIDTH,
		is_open = function(self)
			return self._browser ~= nil
		end,
		close = function(self)
			self:_close_browser()
		end,
		layout = function(self)
			self._browser_lay = (self._browser and MaterialBrowserController.layout(self:_browser_ctx())) or nil
		end,
		scroll = function(self)
			return self._browser ~= nil and MaterialBrowserController.handle_scroll(self:_browser_ctx(), self._d)
		end,
		draw = function(self, d, z)
			MaterialBrowserController.draw(d, self:_browser_ctx(), z)
		end,
	},
	{
		id = "library",
		title = "panel_library_title",
		x = 420,
		y = 160,

		width = BlockLibraryLayout.WIDTH,
		is_open = function(self)
			return self._library ~= nil
		end,
		close = function(self)
			self:_close_library()
		end,
		layout = function(self)
			self._library_lay = (self._library and LibraryController.layout(self:_library_ctx())) or nil
		end,
		scroll = function(self)
			return self._library ~= nil and LibraryController.handle_scroll(self:_library_ctx(), self._d)
		end,
		draw = function(self, d, z)
			LibraryController.draw(d, self:_library_ctx(), z)
		end,
	},
	{
		id = "ide",
		title = "panel_ide_title",
		x = 470,
		y = 200,
		width = PANEL.IDE_WIDTH,
		is_open = function(self)
			return self._ide ~= nil
		end,
		close = function(self)
			self:_close_ide()
		end,
		layout = function(self)
			self:_sync_ide_layout()
		end,
		scroll = function(self)
			return self._ide_lay ~= nil and IdeController.handle_scroll(self:_ide_ctx(), self._d)
		end,
		draw = function(self, d, z)
			local dragging = PanelHeader.dragging(d, self._floats.ide)
			IdeController.draw(d, self:_ide_ctx(), self._ide_lay, dragging, z)
		end,
	},
	{
		id = "help",
		title = "panel_help_title",
		x = 440,
		y = 180,
		width = PANEL.HELP_WIDTH,
		is_open = function(self)
			return self._help ~= nil
		end,
		close = function(self)
			self:_close_help()
		end,
		layout = function(self)
			self._help_lay = HelpController.layout(self:_help_ctx())
		end,
		scroll = function(self)
			return self._help ~= nil and HelpController.handle_scroll(self:_help_ctx(), self._d)
		end,
		draw = function(self, d, z)
			HelpController.draw(d, self:_help_ctx(), z)
		end,
	},
	{
		id = "profiler",
		title = "panel_profiler_title",
		x = 460,
		y = 160,
		width = PANEL.PROFILER_WIDTH,

		persist = true,
		is_open = function(self)
			return self._prof ~= nil
		end,
		close = function(self)
			self:_close_profiler()
		end,
		draw = function(self, d, z)

			if not self._prof then
				return
			end
			local panel = self._floats.profiler
			ProfilerPanel.draw(d, self._prof, panel, z, PanelHeader.dragging(d, panel), self:_profiler_ctx())
		end,
		draw_closed = function(self, d, z)
			ProfilerPanel.draw_closed(d, self._floats.profiler, z)
		end,
	},
}

---@type table<string, FloatPanelSpec>
local FLOAT_BY_ID = {}
for i = 1, #FLOATS do
	FLOAT_BY_ID[FLOATS[i].id] = FLOATS[i]
end
local Z = Constants.Z

local DIM_EDITOR_ALPHA = 0.05

local function panel_pos_key(id, axis)
	return "__hs_panel_pos_" .. id .. "_" .. axis
end

---@return table
local function new_pos(id, default_x, default_y)
	local x = mod:get(panel_pos_key(id, "x"))
	local y = mod:get(panel_pos_key(id, "y"))
	return {
		x = type(x) == "number" and x or default_x,
		y = type(y) == "number" and y or default_y,
	}
end

local crash_the_game = false

local _debug_block_tab
for _, tab in ipairs({ "properties", "details", "variables", "events", "tools" }) do
	if mod:get("debug_auto_open_tab_" .. tab) then
		_debug_block_tab = tab
		break
	end
end

local _debug_conditions = mod:get("debug_auto_open_conditions_node") and "node"
	or mod:get("debug_auto_open_conditions_block") and "block"
	or nil

local _debug_panel_opened, _debug_panel_ran =
	{
		_debug_open_tab = not _debug_block_tab,
		_open_browser = not mod:get("debug_auto_open_browser"),
		_open_library = not mod:get("debug_auto_open_library"),
		_open_help = not mod:get("debug_auto_open_help"),
		_debug_open_ide = not mod:get("debug_auto_open_ide"),
		_toggle_darktide = not mod:get("debug_auto_open_dt_canvas"),

		_select_first_block = mod:get("debug_auto_open_threshold") or _debug_conditions or not (mod:get("debug_auto_open_first_block") or mod:get("debug_auto_open_first_node")),

		_debug_open_threshold = not mod:get("debug_auto_open_threshold"),
		_debug_open_conditions = not _debug_conditions,
	}, mod:get("debug_auto_open_editor") == false and true or false

local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")

local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local block_bounds = Geometry.block_bounds

local to_canvas = EditorCanvas.to_canvas

---@class EditorPanel
---@field id string
---@field title string
---@field x number
---@field y number
---@field w number

---@class EditorPanelPosition
---@field x number
---@field y number

---@class HudEditor
---@field _d Draw
---@field _panels EditorPanel[]            the two docked panels, in stack order
---@field _floats table<string, EditorPanel>  the floating panels, by FloatPanelSpec.id
---@field _float_panels EditorPanel[]      the same records as a list
---@field _panel_order string[]            every panel id, bottom to top
---@field _ide IdeTarget
---@field _tree BlocksTree
---@field _selection SelectionState
---@field _canvas EditorCanvasState
---@field _drag Drag | nil
---@field _cursor_pushed boolean | nil
---@field _panel_pos table<string, EditorPanelPosition> | nil  by panel id; survives reloads
---@field _ui_renderer table | nil         this frame's renderer, for text measuring in input
---@field _property PropertyPanelState
---@field _dt DarktideMapState
local HudEditor = class("HudEditor", "HudElementBase")

HudEditor.init = function(self, parent, draw_layer, start_scale)
	HudEditor.super.init(self, parent, draw_layer, start_scale, {

		scenegraph_definition = {
			screen = UIWorkspaceSettings.screen,
		},
		widget_definitions = {
			editor = UIWidget.create_definition({
				{
					pass_type = "logic",
					style_id = "editor",
					value = function(...)
						self:_draw(...)
					end,
					style = {
						horizontal_alignment = "left",
						vertical_alignment = "top",
						offset = { 0, 0, 1 },
					},
				},
			}, "screen"),
		},
	})

	local pos = mod:persistent_table("editor_panel_pos")
	pos.blocks = pos.blocks or new_pos("blocks", 40, 140)
	pos.property = pos.property or new_pos("property", 40, 440)
	self._panel_pos = pos
	self._panels = {
		{
			id = "blocks",
			title = mod:localize("panel_blocks_title"),
			x = pos.blocks.x,
			y = pos.blocks.y,
			w = PANEL.BLOCKS_WIDTH,
		},
		{
			id = "property",
			title = mod:localize("panel_properties_title"),
			x = pos.property.x,
			y = pos.property.y,
			w = PANEL.DESIGNER_WIDTH,
		},
	}

	self._panel_order = { "blocks", "property" }

	self._floats = {}
	self._float_panels = {}
	for i = 1, #FLOATS do
		local spec = FLOATS[i]
		local id = spec.id
		pos[id] = pos[id] or new_pos(id, spec.x, spec.y)
		local panel = { id = id, title = mod:localize(spec.title), x = pos[id].x, y = pos[id].y, w = spec.width }
		self._floats[id] = panel
		self._float_panels[i] = panel
		self._panel_order[#self._panel_order + 1] = id
	end
	---@type PanelDragCtx
	self._panel_drag_ctx = {
		on_press = function(panel)
			self:_raise_panel(panel.id)
		end,
		on_drag = function(panel)
			self:_save_panel_pos(panel)
		end,
		on_release = function(panel)
			self:_store_panel_pos(panel)
		end,
	}

	---@type MaterialBrowserCategory[]
	self._browser_cats = {}
	local category_ids = BrowserData.categories or {}
	for i = 1, #category_ids do
		local id = category_ids[i]
		self._browser_cats[i] =
			MaterialBrowserController.build_cat(id, BrowserData.categorised_materials[id] or {}, "materials")
	end
	local TextureData = mod:core(mod.hud_studio_texture_categories, "assets/texture_categories")
	for i = 1, #TextureData.categories do
		local id = TextureData.categories[i]
		self._browser_cats[#self._browser_cats + 1] =
			MaterialBrowserController.build_cat(id, TextureData.categorised_textures[id] or {}, "textures", true)
	end

	self._tree = BlocksTree.new(function()
		return self:_blocks_panel()
	end)

	self._selection = Selection.new(function(bi, ni, changed)
		self:_before_select(bi, ni, changed)
	end, function()
		self:_after_select()
	end)
	self._rename = RowRename.new()

	self._canvas = EditorCanvas.new()
	self._ui_renderer = nil
	self._drag = nil

	self._property = PropertyPanel.new(function(ctrl)
		self:_defer(self._press_button, self, ctrl)
	end)

	self._modal = Modal.new()

	self._dt = DarktideMap.new(function()
		self:_defer(self._toggle_darktide, self)
	end)

	self._ide = nil
	self._ide_lay = nil

	if mod:get("ide_bottom_tab") == "docs" then
		mod:set("ide_bottom_tab", "scope")
	end

	self._ide_scripts_view = { scroll = 0, accum = 0 }

	self._ide_complete = IdeAutocompletePopup.new()
	self._ide_complete_nav = function(key)
		return IdeAutocompletePopup.nav(self._ide_complete, key)
	end

	self._press_textbox_bound = function(ctrl, box, cx, cy, is_numeric)
		return self:_press_textbox(ctrl, box, cx, cy, is_numeric)
	end

	---@type FieldEditHost
	self._field_host = {

		save = function(block, recompile)
			if not block then
				self:_save_canvas()
				return
			end
			if recompile then
				block:recompile()
			end
			self:_save(Session.index_of(block))
		end,

		owner = function()
			if self._selection.sel_folder then
				return nil
			end
			return self._selection.sel_block and Session.block_at(self._selection.sel_block) or nil
		end,
		commit = function(recompile)
			self:_commit_edit(recompile)
		end,
	}

	self._field_edit = function(ctrl, value)
		FieldEdit.set(self._field_host, ctrl, value)

		PropertyForm.after_edit(self._property.form, ctrl, value)
	end

	---@type MaterialBrowserState?
	self._browser = nil
	---@type BrowserLayout?
	self._browser_lay = nil

	self._td = nil
	self._td_lay = nil

	self._td_ctrls = { node = nil, field = nil, pct = {}, value = {} }

	self._cb = nil
	self._cb_lay = nil

	self._cb_ctrls = {}

	self._tc = nil
	self._tc_lay = nil

	self._tc_ctrls = {}

	---@type FieldCtx
	self._field_ctx = {
		edit = self._field_edit,
		toggle = function(ctrl, value)
			FieldEdit.toggle(self._field_host, ctrl, value)
		end,
		press_button = function(ctrl)
			self:_press_button(ctrl)
		end,
		press_textbox = function(ctrl, box, is_numeric)
			self:_press_textbox(ctrl, box, self._d.cx, self._d.cy, is_numeric)
		end,
		arm_numstep = function(ctrl, direction)
			self:_arm_numstep(ctrl, direction)
		end,
		wheel_numstep = function(ctrl, direction)
			self:_wheel_numstep(ctrl, direction)
		end,
		arm_colorpick = function(ctrl, region, box)
			self._drag = DragController.colorpick(ctrl, region, box)
			return self._drag
		end,
		open_thresholds = function(ctrl)
			self:_open_td(ctrl)
		end,
		open_conditions = function(ctrl)
			self:_open_cb(ctrl.cb_node, ctrl.cb_spec and {
				spec_get = ctrl.cb_spec,
				threshold_slot = ctrl.cb_threshold_slot,
				field = ctrl.field,
				event = ctrl.cb_event,
				variable = ctrl.cb_variable,
				case = ctrl.cb_case,
			} or nil)
		end,
		copy_conditions = function(ctrl)
			self:_copy_conditions(ctrl)
		end,
		paste_conditions = function(ctrl)
			self:_paste_conditions(ctrl)
		end,
	}

	---@type BlockLibraryState?
	self._library = nil
	---@type LibraryLayout?
	self._library_lay = nil

	---@type HelpState?
	self._help = nil
	---@type HelpLayoutRects?
	self._help_lay = nil

	self._deferred = {}

	self._ctx_cache = {}
end

---@param name string
---@param build fun(self: HudEditor): table
---@return table
HudEditor._cached_ctx = function(self, name, build)
	local ctx = self._ctx_cache[name]
	if not ctx then
		ctx = build(self)
		self._ctx_cache[name] = ctx
	end
	return ctx
end

---@param fn function
---@param a any
---@param b any
HudEditor._defer = function(self, fn, a, b)
	local deferred = self._deferred
	deferred[#deferred + 1] = fn

	deferred[#deferred + 1] = a == nil and false or a
	deferred[#deferred + 1] = b == nil and false or b
end

HudEditor._run_deferred = function(self)
	local deferred = self._deferred
	if #deferred == 0 then
		return
	end

	self._deferred = {}
	for i = 1, #deferred, 3 do
		deferred[i](deferred[i + 1] or nil, deferred[i + 2] or nil)
	end
end

HudEditor.destroy = function(self, ui_renderer)

	BrowserLoader.release_all()

	Profiler.stop()
	Session.set_force_visible(nil, nil)
	self:_pop_cursor()
	HudEditor.super.destroy(self, ui_renderer)
end

---@return boolean
function HudEditor.edit_mode()
	return mod.hud_studio_editor_active == true
end

---@return boolean
HudEditor.using_input = function(self)
	return self.edit_mode()
end

HudEditor._push_cursor = function(self)
	if self._cursor_pushed then
		return
	end
	Managers.input:push_cursor(self.__class_name)
	self._cursor_pushed = true
end

HudEditor._pop_cursor = function(self)
	if not self._cursor_pushed then
		return
	end
	Managers.input:pop_cursor(self.__class_name)
	self._cursor_pushed = nil
end

HudEditor._dismiss_popups = function(self)
	TextEdit.commit()
	Popups.dismiss()
end

HudEditor._save = function(self, bi, what)
	Commands.save(bi, what)
end

HudEditor._save_canvas = function(self, what)
	Commands.save_canvas(what)
end

HudEditor._clear_hover = function(self)
	self._canvas.hover_block = nil
	self._canvas.hover_node = nil
	self._canvas.hover_guide = nil
	self._tree.hover_row = nil
end

HudEditor._clear_frame_hover = function(self)
	self._canvas.hover_block = nil
	self._canvas.hover_node = nil
	self._canvas.hover_guide = nil
end

HudEditor._new_folder = function(self)
	local name = "New Group"
	local n = 2
	while Session.folder_exists(name) do
		name = "New Group " .. n
		n = n + 1
	end
	local ok, reason = Session.folder_create(name)
	if not ok then
		mod.dl.log.error("failed to create group: %s", tostring(reason))
		return
	end

	Selection.select_folder(self._selection, name)
	RowRename.begin_folder(self._rename, self._tree, name)
end

---@return table blocks_panel
HudEditor._blocks_panel = function(self)
	local panels = self._panels
	for i = 1, #panels do
		if panels[i].id == "blocks" then
			return panels[i]
		end
	end
	return panels[1]
end

---@return table property_panel
HudEditor._property_panel = function(self)
	local panels = self._panels
	for i = 1, #panels do
		if panels[i].id == "property" then

			panels[i].w = PropertyPanel.width()
			return panels[i]
		end
	end
	return panels[#panels]
end

HudEditor._store_panel_pos = function(self, panel)
	mod:set(panel_pos_key(panel.id, "x"), panel.x)
	mod:set(panel_pos_key(panel.id, "y"), panel.y)
end

---@param on boolean
HudEditor._set_hide_hidden = function(self, on)
	Session.canvas().hide_hidden_in_editor = on or nil
	self:_save_canvas("hide hidden blocks")
end

---@param on boolean
HudEditor._set_show_raw_row_names = function(self, on)
	Session.canvas().show_raw_row_names = on or nil
	self:_save_canvas("show raw row names")
end

HudEditor._save_panel_pos = function(self, panel)
	local slot = self._panel_pos and self._panel_pos[panel.id]
	if slot then
		slot.x = panel.x
		slot.y = panel.y
	end
end

HudEditor._invalidate_form = function(self)
	PropertyPanel.invalidate(self._property)
end

HudEditor._layout_property = function(self)

	local selection = self._selection
	if selection.sel_folder and not Session.folder_exists(selection.sel_folder.name) then
		selection.sel_folder = nil
	end
	PropertyPanel.layout(self._property, selection, self:_property_panel(), self._ui_renderer, self._frame)
end

---@param panel table
---@return number height
HudEditor._panel_height = function(self, panel)
	if panel.id == "blocks" then
		local rows = BlocksTree.current_rows(self._tree)
		return BlocksPanel.height(panel, #rows)
	end
	return PropertyPanel.height(self._property)
end

---@param id string
---@return number
HudEditor._panel_z = function(self, id)
	local order = self._panel_order
	for i = 1, #order do
		if order[i] == id then
			return Z.PANEL_BASE + i * Z.PANEL_STEP
		end
	end
	return Z.PANEL_BASE
end

---@param id string
HudEditor._raise_panel = function(self, id)
	local order = self._panel_order
	for i = 1, #order - 1 do
		if order[i] == id then
			local moved = table.remove(order, i)
			order[#order + 1] = moved
			break
		end
	end
	local panels = self._panels
	for i = 1, #panels - 1 do
		if panels[i].id == id then
			local panel = table.remove(panels, i)
			panels[#panels + 1] = panel
			return
		end
	end
end

HudEditor._commit_edit = function(self, recompile)

	if self._selection.sel_folder then
		self:_save_canvas()
		return
	end
	if not self._selection.sel_block then
		return
	end
	if recompile then
		local block = Session.block_at(self._selection.sel_block)
		if block then
			block:recompile()
		end
	end
	self:_save(self._selection.sel_block)
end

HudEditor._after_history = function(self)
	self:_dismiss_popups()
	self:_end_drag()
	self._ctxmenu = nil
	self:_invalidate_form()

	local count = Session.count()
	if self._selection.sel_block and self._selection.sel_block > count then
		Selection.set(self._selection, count > 0 and count or nil, nil)
	end
end

---@param bi integer
---@param ni integer|nil
HudEditor._open_visibility_code = function(self, bi, ni)
	if ni then
		Selection.set(self._selection, bi, ni)
		Selection.enter_edit(self._selection, bi)
		self:_open_ide({ ide_field = Visibility.FIELD })
	else
		self._selection.edit_block = nil
		Selection.set(self._selection, bi, nil)
		self:_open_ide({ ide_block_visible = true })
	end
end

---@param row integer  the flat row index
HudEditor._tree_row_press = function(self, row)

	local pressed_row = self._tree.rows[row]

	self._tree_clicking = true
	local drag = TreePress.row(self._tree, self._selection, self._rename, row, self._t or 0)
	self._tree_clicking = nil
	if drag then
		self._drag = drag
	end

	if pressed_row and (pressed_row.kind == "block" or pressed_row.kind == "node") then
		self:_raise_panel("property")

		self._property.clear_blocks = true
	end
end

HudEditor._reveal_selection = function(self)
	local bi = self._selection.sel_block
	if not (bi and self._tree.rows) then
		return
	end

	local dirty = false
	local sel_block = Session.block_at(bi)
	local folder = Session.folder_of(sel_block)
	if folder and self._tree.collapsed_folders[folder] then
		self._tree.collapsed_folders[folder] = nil
		BlocksTree.store_collapsed_folders(self._tree)
		dirty = true
	end

	local block = self._selection.sel_node and sel_block or nil
	if block and self._tree.collapsed[block] then
		self._tree.collapsed[block] = nil
		BlocksTree.store_collapsed(self._tree)
		dirty = true
	end

	if dirty then
		BlocksTree.rebuild(self._tree)
	end
	local flat = BlocksTree.selected_row(self._tree, self._selection)
	if flat then
		self:_reveal_row(flat)
	end
end

---@param flat integer
HudEditor._reveal_row = function(self, flat)
	local row_count = #self._tree.rows
	local panel = self:_blocks_panel()
	local reveal = self._tree_clicking and Scroll.reveal or Scroll.centre
	reveal(
		self._tree,
		flat - 1,
		flat,
		BlocksPanel.visible_rows(panel, row_count),
		BlocksPanel.max_scroll(panel, row_count)
	)
end

---@param bi integer|nil
---@param ni integer|nil
---@param changed boolean  the block / node pair differs
HudEditor._before_select = function(self, bi, ni, changed)

	self._stepping_up = bi ~= nil and ni == nil and bi == self._selection.sel_block

	if bi then
		PropertyPanel.arm_dodge(self._property)
	end
	if changed then
		self:_dismiss_popups()

		if self._browser then
			self:_close_browser()
		end

		if self._cb then
			self:_close_cb()
		end

		if self._tc then
			self:_close_tc()
		end
	end
end

HudEditor._after_select = function(self)

	self._canvas.deselect_armed = nil
	self._canvas.clear_armed = nil

	local sel = self._selection
	if sel.sel_node then
		local block = Session.block_at(sel.sel_block)
		self._tab_node = block and block.nodes[sel.sel_node]
	end

	if self._td and not ThresholdDesignerController.open_spec(self:_td_ctx()) then
		self:_close_td()
	else
		self._td_lay = nil
	end
	if not self._stepping_up then
		self:_reveal_selection()
	end

	self:_raise_panel("property")
end

HudEditor._step_out_of_edit = function(self)
	if not self._selection.edit_block then
		return
	end
	local had_node = self._selection.sel_node ~= nil

	if not had_node and mod:get("editor_single_click_deselect") then
		Selection.clear(self._selection)
		return
	end
	Selection.set(self._selection, self._selection.edit_block, nil)
	self._selection.edit_block = nil

	self._canvas.clear_armed = not had_node or nil
end

---@param scope "block"|"folder"|"canvas"
---@param bi integer | nil
---@param folder string | nil
---@param with_locked boolean | nil
HudEditor._select_all = function(self, scope, bi, folder, with_locked)
	local members = {}
	if scope == "block" then
		local block = bi and Session.block_at(bi)
		local nodes = block and block.nodes or {}
		for ni = 1, #nodes do
			if (with_locked or not nodes[ni].locked) and not Geometry.node_pinned(nodes[ni]) then
				members[#members + 1] = { block = block, node = nodes[ni], bi = bi, ni = ni }
			end
		end
	else
		local blocks = Session.blocks()
		for i = 1, #blocks do
			local block = blocks[i]

			local wanted
			if scope == "folder" then
				wanted = Session.folder_of(block) == folder
			else
				wanted = self:_block_on_canvas(block) and not Geometry.block_locked(block)
			end
			if wanted and not block.locked then
				members[#members + 1] = { block = block, bi = i }
			end
		end
	end
	if #members == 0 then
		return
	end
	Selection.select_members(self._selection, members, scope == "block" and bi or nil)
end

HudEditor._select_all_here = function(self)
	local selection = self._selection
	local grouping = selection.sel_node
		and ContextMenuController.grouping_for(selection, { bi = selection.sel_block, ni = selection.sel_node })
	if grouping and grouping.run_first and not grouping.whole then
		self:_select_node_run(selection.sel_block, grouping.run_first, grouping.run_last)
		return
	end
	local edit_bi = selection.edit_block
	if edit_bi then
		local nodes = Session.block_at(edit_bi).nodes
		local all_unlocked = selection.sel_block == edit_bi and selection.sel_node ~= nil
		for ni = 1, #nodes do
			local node = nodes[ni]
			if all_unlocked and not node.locked and not Geometry.node_pinned(node) then
				all_unlocked = Selection.contains(selection, edit_bi, ni)
			end
		end
		self:_select_all("block", edit_bi, nil, all_unlocked)
		return
	end
	local folder = self._selection.sel_folder and self._selection.sel_folder.name
		or (self._selection.sel_block and Session.folder_of(Session.block_at(self._selection.sel_block)))
	if folder then
		self:_select_all("folder", nil, folder)
	else
		self:_select_all("canvas")
	end
end

HudEditor._toggle_darktide = function(self)
	self:_dismiss_popups()
	DarktideMap.toggle(self._dt)
	if self._dt.open then
		self:_raise_panel("darktide")
	end
end

HudEditor._select_first_block = function(self)
	local blocks = Session.blocks()
	for bi = 1, #blocks do
		local block = blocks[bi]
		if not Session.is_trashed(block) then
			local ni = mod:get("debug_auto_open_first_node") and block.nodes[1] and 1 or nil
			Selection.set(self._selection, bi, ni)
			Selection.enter_edit(self._selection, bi)
			return
		end
	end
end

HudEditor._debug_open_threshold = function(self)
	local blocks = Session.blocks()
	for bi = 1, #blocks do
		local block = blocks[bi]
		if not Session.is_trashed(block) then
			for ni = 1, #block.nodes do
				local node = block.nodes[ni]
				for field, binding in pairs(node.callbacks and node.callbacks.value or {}) do
					if type(binding) == "table" and binding.kind == "thresholds" and binding.thresholds then
						Selection.set(self._selection, bi, ni)
						Selection.enter_edit(self._selection, bi)
						self:_open_td({ field = field })
						return
					end
				end
			end
		end
	end
	self:_select_first_block()
end

HudEditor._debug_open_conditions = function(self)
	local blocks = Session.blocks()
	for bi = 1, #blocks do
		local block = blocks[bi]
		if not Session.is_trashed(block) then
			if _debug_conditions == "block" then
				if Visibility.block_conditions(block) then
					Selection.set(self._selection, bi, nil)
					Selection.enter_edit(self._selection, bi)
					self:_open_cb(nil)
					return
				end
			else
				for ni = 1, #block.nodes do
					local node = block.nodes[ni]
					if Visibility.node_conditions(node) then
						Selection.set(self._selection, bi, ni)
						Selection.enter_edit(self._selection, bi)
						self:_open_cb(node)
						return
					end
				end
			end
		end
	end
	self:_select_first_block()
end

HudEditor._debug_open_ide = function(self)
	self:_select_first_block()
	if self._selection.sel_block then
		self:_open_ide({ ide_block_script = true })
	end
end

HudEditor._debug_open_tab = function(self)
	self._property.form.tabs.block = _debug_block_tab
end

---@param block Block?
---@return boolean
HudEditor._block_on_canvas = function(self, block)
	if Session.is_trashed(block) then
		return false
	end
	return not (Session.hides_hidden_blocks() and Session.is_hidden(block))
end

HudEditor._delete_selected_node = function(self)
	local bi, ni = self._selection.sel_block, self._selection.sel_node
	if not bi or not ni then
		return
	end
	local block = Session.block_at(bi)
	if not block or not block.nodes or not block.nodes[ni] then
		return
	end

	self:_dismiss_popups()
	if not Commands.delete_node(bi, ni) then
		return
	end

	self._selection.sel_node = nil
	self:_invalidate_form()
end

---@param place_x number|nil
---@param place_y number|nil
---@param folder string|nil
HudEditor._add_block = function(self, place_x, place_y, folder)
	folder = folder or (self._selection.sel_folder and self._selection.sel_folder.name)
	self:_dismiss_popups()
	local index = Commands.add_block(place_x, place_y, folder)
	if not index then
		return
	end
	self._selection.edit_block = nil
	Selection.set(self._selection, index, nil)
end

HudEditor._add_node = function(self, bi, ntype, place_x, place_y)
	self:_dismiss_popups()
	local ni = Commands.add_node(bi, ntype, place_x, place_y)
	if not ni then
		return
	end
	Selection.set(self._selection, bi, ni)
	Selection.enter_edit(self._selection, bi)
	self:_invalidate_form()
end

HudEditor._delete_block = function(self)
	local bi = self._selection.sel_block
	if not bi or self._selection.sel_node then
		return
	end
	local block = Session.block_at(bi)
	if not block then
		return
	end
	self:_dismiss_popups()

	if Session.is_group_member(block) and not Session.is_trashed(block) then
		Commands.delete_block(bi)
		return
	end
	self._selection.edit_block = nil
	self:_invalidate_form()
	Selection.set(self._selection, nil, nil)
	Commands.delete_block(bi)
end

---@param bi integer
HudEditor._restore_block = function(self, bi)
	local block = bi and Session.block_at(bi)
	if not block or not Session.is_trashed(block) then
		return
	end
	TextEdit.commit()
	local new_i, reason = Session.restore_block(bi)
	if not new_i then
		mod.dl.log.error("failed to restore block: %s", tostring(reason))
		return
	end
	self._selection.edit_block = nil
	Selection.set(self._selection, new_i, nil)
end

HudEditor._rebind_sources = function(self)
	local block, from, to, code = BlockRebindForm.pending()
	if not (block and self._selection.sel_block) or Session.block_at(self._selection.sel_block) ~= block then
		return
	end
	if not Commands.rebind(block, from, to, code) then
		return
	end
	BlockRebindForm.clear()

	PropertyForm.rebuild_next(self._property.form)
end

HudEditor._cleanup_bindings = function(self)
	local block = BlockRebindForm.pending()
	if not (block and self._selection.sel_block) or Session.block_at(self._selection.sel_block) ~= block then
		return
	end
	if Commands.cleanup_bindings(block) then

		PropertyForm.rebuild_next(self._property.form)
	end
end

HudEditor._save_to_library = function(self)

	TextEdit.commit()
	local block, name = BlockSaveForm.pending_save()
	if
		not (block and self._selection.sel_block)
		or Session.block_at(self._selection.sel_block) ~= block
		or name == ""
	then
		return
	end

	self:_save_block_to_library(self._selection.sel_block, name)
end

HudEditor._quick_save_library = function(self)
	TextEdit.commit()
	local block = self._property.form_block
	if not (block and self._selection.sel_block) or Session.block_at(self._selection.sel_block) ~= block then
		return
	end
	local name = BlockSaveForm.quick_save_name(block)
	if name == "" then
		return
	end
	self:_save_block_to_library(self._selection.sel_block, name)
end

HudEditor._show_in_library = function(self)
	local record = self._property.form_block or self._property.form_group
	local entry_id = record and BlockSaveForm.saved_entry_id(record)
	if not entry_id then
		return
	end
	self:_open_library(entry_id)

	if self._library.selected == entry_id then
		LibraryController.toggle_edit(self:_library_ctx())
	end
end

---@param bi integer
---@param name string?
HudEditor._save_block_to_library = function(self, bi, name)
	local saved_name, entry_id = Commands.save_block_to_library(bi, name)
	if saved_name then
		self:_show_saved_in_library(entry_id)
	end
end

---@param entry_id string?
HudEditor._show_saved_in_library = function(self, entry_id)
	if self._library or mod:get("editor_open_library_on_save") then
		self:_open_library(entry_id)
	end
end

HudEditor._save_folder_to_library_form = function(self)

	TextEdit.commit()
	local folder, name = FolderForm.pending_library_save()
	if not folder or name == "" or folder ~= (self._selection.sel_folder and self._selection.sel_folder.name) then
		return
	end

	self:_save_folder_to_library(folder, name)
end

HudEditor._quick_save_folder = function(self)
	TextEdit.commit()
	local folder = self._selection.sel_folder
	if folder and self._property.form_group then
		self:_save_folder_to_library(folder.name)
	end
end

---@param folder string
---@param name string?   on-disk name (default: the one it last saved under, else the folder's own)
HudEditor._save_folder_to_library = function(self, folder, name)
	local saved_name, entry_id = Commands.save_folder_to_library(folder, name)
	if saved_name then
		self:_show_saved_in_library(entry_id)
	end
end

HudEditor._delete_selection = function(self)

	History.begin()
	self:_delete_selection_now()
	History.commit()
end

HudEditor._delete_selection_now = function(self)
	if self._selection.multi.extra then
		self:_delete_multi()
	elseif self._selection.sel_node then
		self:_delete_selected_node()
		local bi = self._selection.sel_block
		Selection.set(self._selection, bi, nil)
		Selection.enter_edit(self._selection, bi)
	elseif self._selection.sel_block then
		self:_delete_block()
	elseif self._selection.sel_folder then
		self:_delete_folder(self._selection.sel_folder.name)
	end
end

---@param name string
HudEditor._delete_folder = function(self, name)
	self:_dismiss_popups()
	local ok, reason = Session.folder_remove(name)
	if not ok then
		mod.dl.log.error("failed to delete group: %s", tostring(reason))
		return
	end

	if self._selection.sel_folder and self._selection.sel_folder.name == name then
		Selection.clear(self._selection)
	end
end

HudEditor._delete_multi = function(self)
	local anchor_block, anchor_node = Selection.anchor(self._selection)
	local members = Selection.members(self._selection)
	self:_dismiss_popups()
	self:_invalidate_form()
	if anchor_node then
		Selection.set(self._selection, self._selection.sel_block, nil)
		if Session.is_mod_block(anchor_block) then
			return
		end
		Commands.delete_nodes(members)
		Selection.enter_edit(self._selection, Session.index_of(anchor_block))
		return
	end
	self._selection.edit_block = nil
	Selection.set(self._selection, nil, nil)
	Commands.delete_blocks(members)
end

---@param selection SelectionState
---@return integer[]|nil
local function selected_node_indices(selection)
	if not selection.sel_node then
		return nil
	end
	local members = Selection.members(selection)
	local indices = {}
	for i = 1, #members do
		indices[i] = members[i].ni
	end
	table.sort(indices)
	return indices
end

HudEditor._copy_selection = function(self)
	local bi, ni = self._selection.sel_block, self._selection.sel_node
	local folder = self._selection.sel_folder and self._selection.sel_folder.name
	if not bi and not folder then
		return
	end
	self:_dismiss_popups()
	if ni and self._selection.multi.extra then
		self:_duplicate_nodes(bi, selected_node_indices(self._selection))
	elseif ni then
		self:_duplicate_node(bi, ni)
	elseif bi then
		self:_duplicate_block(bi)
	else
		self:_duplicate_folder(folder)
	end
end

HudEditor._duplicate_block = function(self, bi)
	self._selection.edit_block = nil
	local src = Session.block_at(bi)
	if Session.is_group_member(src) and not Session.is_trashed(src) then
		self:_duplicate_folder(Session.folder_of(src))
		return
	end
	local replace = Session.is_mod_block(src) and not Session.is_trashed(src)
	History.begin()
	local idx, reason = Session.duplicate_block(bi, replace)
	local copy = idx and Session.block_at(idx)
	if copy and replace then
		local ok, why = Session.trash_block(Session.index_of(src))
		if not ok then
			mod.dl.log.error("failed to trash the duplicated mod block: %s", tostring(why))
		end
		idx = Session.index_of(copy)
	end
	History.commit()
	if not idx then
		mod.dl.log.error("failed to duplicate block: %s", tostring(reason))
		return
	end
	self:_invalidate_form()

	Selection.set(self._selection, idx, nil)
end

---@param name string
HudEditor._duplicate_folder = function(self, name)
	local replace = Session.is_mod_group(name)
	History.begin()
	local folder, reason = Session.folder_duplicate(name, replace)
	if folder and replace then
		local ok, why = Session.folder_remove(name)
		if not ok then
			mod.dl.log.error("failed to delete the duplicated group: %s", tostring(why))
		end
	end
	History.commit()
	if not folder then
		mod.dl.log.error("failed to duplicate group: %s", tostring(reason))
		return
	end
	Selection.select_folder(self._selection, folder)
end

---@type { nodes: Node[]|nil, variables: table[]|nil, data: BlockData|nil, functions: FunctionCarrySource }|nil
local block_clipboard = nil

---@return boolean copied
HudEditor._clipboard_copy = function(self)
	local owner = self._d.hot_owner_prev
	if owner == "blocks" then
		local fpos, rows, top = BlocksTree.row_pos(self._tree, self._d.cy)
		if self._d.cy < top or not rows[math.floor(fpos) + 1] then
			return false
		end
	elseif owner ~= nil then
		return false
	end
	local bi = self._selection.sel_block
	local block = bi and Session.block_at(bi)
	local indices = selected_node_indices(self._selection)
	if not block or (indices and #indices == 0) then
		return false
	end
	local data = Session.block_data(bi)
	if indices then
		local nodes = {}
		for i = 1, #indices do
			nodes[i] = History.copy(block.nodes[indices[i]])
		end
		block_clipboard = {
			nodes = nodes,
			variables = History.copy(block.variables),
			functions = WorkspaceFunctions.snapshot(data, nodes),
		}
		if #nodes > 1 then
			mod:notify(mod:localize("clipboard_copied_nodes", #nodes))
		else
			mod:notify(mod:localize("clipboard_copied_node"))
		end
	else
		block_clipboard = { data = Session.copy_block_data(bi), functions = WorkspaceFunctions.snapshot(data) }
		mod:notify(mod:localize("clipboard_copied_block"))
	end
	return true
end

---@param block Block
---@param first integer|nil
---@param last integer|nil
local function centre_on(block, first, last, x, y)
	local x0, y0, x1, y1
	if first then
		x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for ni = first, last do
			local nx0, ny0, nx1, ny1 = Geometry.node_bounds(block, block.nodes[ni], 0, 0, 1)
			x0, y0 = math.min(x0, nx0), math.min(y0, ny0)
			x1, y1 = math.max(x1, nx1), math.max(y1, ny1)
		end
	else
		x0, y0, x1, y1 = block_bounds(block, 0, 0, 1)
	end
	local dx, dy = x - (x0 + x1) * 0.5, y - (y0 + y1) * 0.5
	local function shift(offset, zoom)
		offset[1] = math.floor((offset[1] or 0) + dx / zoom + 0.5)
		offset[2] = math.floor((offset[2] or 0) + dy / zoom + 0.5)
	end
	if not first then
		shift(block.offset, 1)
		return
	end
	local zoom = Session.scale_of(block)
	for ni = first, last do
		local node = block.nodes[ni]
		node.offset = node.offset or { 0, 0 }
		shift(node.offset, zoom)
	end
end

---@param bi integer
---@param first integer
---@param last integer
HudEditor._select_node_run = function(self, bi, first, last)
	if first == last then
		Selection.set(self._selection, bi, first)
		Selection.enter_edit(self._selection, bi)
		return
	end
	local block = Session.block_at(bi)
	local members = {}
	for ni = first, last do
		members[#members + 1] = { block = block, node = block.nodes[ni], bi = bi, ni = ni }
	end
	Selection.select_members(self._selection, members, bi)
end

---@return boolean pasted
HudEditor._clipboard_paste = function(self)
	local clip = block_clipboard
	local d = self._d
	local owner = d.hot_owner_prev
	if not clip or (owner ~= nil and owner ~= "blocks") then
		return false
	end
	local target = owner == "blocks" and BlocksTree.paste_target(self._tree, d.cy, clip.nodes ~= nil)
	if owner == "blocks" and not target then
		return false
	end
	self:_dismiss_popups()

	local nodes = clip.nodes and History.copy(clip.nodes)
	local data = clip.data and History.copy(clip.data)
	local folder, at, bi, first, last
	if target then
		folder, at, bi = target.folder, target.at, target.bi
	elseif nodes then
		bi = self._selection.sel_block
	elseif not Session.is_trash_folder(data.folder) then
		folder = data.folder
	end
	if bi and Session.is_mod_block(Session.block_at(bi)) then
		bi = nil
	end

	History.begin()
	if bi then
		first, last = Commands.paste_nodes(bi, nodes, target and target.ni, clip.variables, clip.functions)
		bi = first and bi
	elseif nodes then
		bi = Commands.paste_nodes_as_block(nodes, History.copy(clip.variables), folder, at, clip.functions)
	else
		bi = Commands.paste_block(data, folder, at, clip.functions)
	end
	local block = bi and Session.block_at(bi)
	if block and not target then
		local screen_w, screen_h = HudScale.screen()
		local hud_scale = HudScale.pct()
		local dcx, dcy = screen_w * 0.5, screen_h * 0.5
		local x, y = to_canvas(d.cx, dcx, hud_scale) - dcx, to_canvas(d.cy, dcy, hud_scale) - dcy
		centre_on(block, first, last, x, y)
		Commands.save(bi)
	end
	History.commit()
	if not block then
		return true
	end

	self:_invalidate_form()
	if first then
		self:_select_node_run(bi, first, last)
	else
		self._selection.edit_block = nil
		Selection.set(self._selection, bi, nil)
	end
	return true
end

HudEditor._duplicate_to_edit = function(self)
	self:_duplicate_block(self._selection.sel_block)
end

HudEditor._duplicate_node = function(self, bi, ni)
	local new_ni, reason = Session.duplicate_node(bi, ni)
	if not new_ni then
		mod.dl.log.error("failed to duplicate node: %s", tostring(reason))
		return
	end
	Selection.set(self._selection, bi, new_ni)
	Selection.enter_edit(self._selection, bi)
	self:_invalidate_form()
end

---@param bi integer
---@param indices integer[]
HudEditor._duplicate_nodes = function(self, bi, indices)
	local block = Session.block_at(bi)
	if not block or Session.is_mod_block(block) or #indices == 0 then
		return
	end
	History.begin()
	local first, last =
		Commands.paste_nodes(bi, Session.node_copies(bi, indices), indices[#indices] + 1, block.variables)
	History.commit()
	if first then
		self:_select_node_run(bi, first, last)
		self:_invalidate_form()
	end
end

---@param where "front"|"back"|"forward"|"backward"
HudEditor._move_selection = function(self, where)
	self:_dismiss_popups()

	if self._selection.sel_node then
		local new_ni = Commands.move_node(self._selection.sel_block, self._selection.sel_node, where)
		if new_ni then
			self._selection.sel_node = new_ni
			self:_invalidate_form()
		end
	elseif self._selection.sel_block then
		self._selection.sel_block = Commands.move_block(self._selection.sel_block, where) or self._selection.sel_block
	end
end

---@alias ContextMenuAction fun(self: HudEditor, menu: table, id: string): boolean|nil
---@type table<string, ContextMenuAction>
local CONTEXT_MENU_ACTIONS = {}

CONTEXT_MENU_ACTIONS.add_block = function(self, menu)
	self:_add_block(menu.place_x, menu.place_y, menu.folder)
end

---@param change fun(value: GuidesSetting)
local function edit_guides(change)
	local value = Guides.copy()
	change(value)
	Guides.commit(Guides.copy(), value)
end

CONTEXT_MENU_ACTIONS.add_guide_h = function(_, menu)
	edit_guides(function(value)
		Guides.add(value, "h", menu.guide_y)
	end)
end

CONTEXT_MENU_ACTIONS.add_guide_v = function(_, menu)
	edit_guides(function(value)
		Guides.add(value, "v", menu.guide_x)
	end)
end

CONTEXT_MENU_ACTIONS.remove_guide = function(_, menu)
	edit_guides(function(value)
		local _, index = Guides.find(value, menu.guide_axis, menu.guide_id)
		if index then
			table.remove(value[menu.guide_axis], index)
		end
	end)
end

CONTEXT_MENU_ACTIONS.rename_folder = function(self, menu)
	RowRename.begin_folder(self._rename, self._tree, menu.folder)
end

CONTEXT_MENU_ACTIONS.save_folder_to_library = function(self, menu)
	self:_save_folder_to_library(menu.folder)
end

CONTEXT_MENU_ACTIONS.delete_folder = function(self, menu)
	self:_delete_folder(menu.folder)
end

CONTEXT_MENU_ACTIONS.reset_mod = function(_, menu)
	local block = menu.scope == "folder" and LibraryInsert.group_member(menu.folder) or Session.block_at(menu.bi)
	TextEdit.commit()
	if LibraryInsert.reset(block) == 0 then
		mod:notify("hud_studio: reset failed - see the mod log")
	end
end

CONTEXT_MENU_ACTIONS.empty_trash = function()
	local removed = Session.empty_trash()
	if removed > 0 then
		mod:notify("hud_studio: deleted %d block(s) permanently", removed)
	end
end

CONTEXT_MENU_ACTIONS.restore_block = function(self, menu)
	self:_restore_block(menu.bi)
end

CONTEXT_MENU_ACTIONS.restore_blocks = function(self)
	local members = Selection.members(self._selection)
	local restored = {}
	TextEdit.commit()
	History.begin()
	for i = 1, #members do
		local block = members[i].block
		local new_i, reason = Session.restore_block(Session.index_of(block))
		if new_i then
			restored[#restored + 1] = { block = block }
		else
			mod.dl.log.error("failed to restore block: %s", tostring(reason))
		end
	end
	History.commit()
	if #restored == 0 then
		return
	end

	for i = 1, #restored do
		restored[i].bi = Session.index_of(restored[i].block)
	end
	Selection.select_members(self._selection, restored, nil)
end

CONTEXT_MENU_ACTIONS.restore_node = function(self, menu)
	local ni = Session.restore_node(menu.bi, menu.di)
	if ni then

		Selection.set(self._selection, menu.bi, ni)
		Selection.enter_edit(self._selection, menu.bi)
		self:_invalidate_form()
	end
end

CONTEXT_MENU_ACTIONS.empty_node_bin = function(_, menu)
	local removed, reason = Session.empty_node_bin(menu.bi)
	if reason then
		mod.dl.log.error("failed to empty deleted nodes: %s", tostring(reason))
	elseif removed > 0 then
		mod:notify("hud_studio: deleted %d node(s) permanently", removed)
	end
end

CONTEXT_MENU_ACTIONS.purge_node = function(_, menu)
	local ok, reason = Session.purge_node(menu.bi, menu.di)
	if not ok then
		mod.dl.log.error("failed to delete node: %s", tostring(reason))
	end
end

CONTEXT_MENU_ACTIONS.delete = function(self)
	self:_delete_selection()
end

CONTEXT_MENU_ACTIONS.duplicate = function(self)
	self:_copy_selection()
end

CONTEXT_MENU_ACTIONS.group_nodes = function(_, menu)
	Commands.group_nodes(menu.bi, menu.grouping.first, menu.grouping.last)
end

CONTEXT_MENU_ACTIONS.ungroup_nodes = function(_, menu)
	Commands.ungroup_nodes(menu.bi, menu.ni)
end

CONTEXT_MENU_ACTIONS.leave_group = function(_, menu)
	Commands.leave_group(menu.bi, menu.ni)
end

CONTEXT_MENU_ACTIONS.duplicate_nodes = function(self, menu)
	self:_duplicate_nodes(menu.bi, selected_node_indices(self._selection))
end

CONTEXT_MENU_ACTIONS.duplicate_group = function(self, menu)
	local indices = {}
	for ni = menu.grouping.run_first, menu.grouping.run_last do
		indices[#indices + 1] = ni
	end
	self:_duplicate_nodes(menu.bi, indices)
end

---@param bi integer
---@param indices integer[]
---@param locked boolean
HudEditor._set_nodes_locked = function(self, bi, indices, locked)
	Commands.set_nodes_locked(bi, indices, locked)
	if locked then
		Selection.set(self._selection, bi, nil)
	end
end

---@param indices integer[]
---@param locked boolean
HudEditor._set_blocks_locked = function(self, indices, locked)
	Commands.set_blocks_locked(indices, locked)
	if locked then
		Selection.clear(self._selection)
	end
end

CONTEXT_MENU_ACTIONS.lock_nodes = function(self, menu)
	self:_set_nodes_locked(menu.bi, menu.grouping.indices, not menu.grouping.unlock)
end

CONTEXT_MENU_ACTIONS.lock_block = function(self, menu)
	local block = Session.block_at(menu.bi)
	if block then
		self:_set_blocks_locked({ menu.bi }, not block.locked)
	end
end

HudEditor._toggle_blocks_locked = function(self)
	local members = Selection.members(self._selection)
	local indices, unlock = {}, true
	for i = 1, #members do
		indices[i] = members[i].bi
		unlock = unlock and members[i].block.locked == true
	end
	self:_set_blocks_locked(indices, not unlock)
end

CONTEXT_MENU_ACTIONS.lock_blocks = HudEditor._toggle_blocks_locked

---@param key "group"|"lock"
HudEditor._run_node_key = function(self, key)
	local selection = self._selection
	if not selection.sel_block then
		return
	end
	if not selection.sel_node then
		if key == "lock" then
			self:_toggle_blocks_locked()
		end
		return
	end
	local grouping =
		ContextMenuController.grouping_for(selection, { bi = selection.sel_block, ni = selection.sel_node })
	if not grouping then
		return
	end
	if key == "lock" then
		self:_set_nodes_locked(selection.sel_block, grouping.indices, not grouping.unlock)
	elseif grouping.first then
		Commands.group_nodes(selection.sel_block, grouping.first, grouping.last)
	elseif grouping.whole then
		Commands.ungroup_nodes(selection.sel_block, selection.sel_node)
	elseif grouping.edge then
		Commands.leave_group(selection.sel_block, selection.sel_node)
	end
end

CONTEXT_MENU_ACTIONS.save_to_library = function(self, menu)
	self:_save_block_to_library(menu.bi)
end

CONTEXT_MENU_ACTIONS.save_blocks_to_library = function(self)
	local members = Selection.members(self._selection)
	local last_entry
	for i = 1, #members do
		if not Session.is_trashed(members[i].block) then
			local saved_name, entry_id = Commands.save_block_to_library(members[i].bi)
			last_entry = saved_name and entry_id or last_entry
		end
	end
	if last_entry then
		self:_show_saved_in_library(last_entry)
	end
end

HudEditor._save_selection_to_library = function(self)
	local selection = self._selection
	if selection.sel_folder then
		self:_save_folder_to_library(selection.sel_folder.name)
	elseif selection.sel_node then
		self:_save_block_to_library(selection.sel_block)
	elseif selection.sel_block then
		CONTEXT_MENU_ACTIONS.save_blocks_to_library(self)
	end
end

CONTEXT_MENU_ACTIONS.field_copy = function(self, menu)
	Kinds.copy(self._field_ctx, menu.ctrl)
end

CONTEXT_MENU_ACTIONS.field_paste = function(self, menu)
	Kinds.paste(self._field_ctx, menu.ctrl)
end

CONTEXT_MENU_ACTIONS.row_copy = function(_, menu)
	Kinds.copy_row(menu.row)
end

CONTEXT_MENU_ACTIONS.row_copy_code = function(_, menu)
	local code = menu.row.code()
	if code then
		mod.dl.clipboard.copy(code, "generic")
	end
end

CONTEXT_MENU_ACTIONS.row_paste = function(self, menu)
	Kinds.paste_row(self._field_ctx, menu.row)
end

---@return boolean keep_open
local function refresh_visibility_rows(menu)
	ContextMenuController.refresh(menu)
	return true
end

CONTEXT_MENU_ACTIONS.visibility = function(self, menu)
	BlocksTree.toggle_folder_visible(self._tree, menu.folder, not menu.vis_on)
	return refresh_visibility_rows(menu)
end

local function set_eye(self, menu, id)
	local state = id:sub(5)
	if menu.members then
		local members = Selection.members(self._selection)
		History.begin()

		for i = 1, #members do
			Commands.set_eye_state(members[i].bi, members[i].ni, state)
		end
		History.commit()
	else
		Commands.set_eye_state(menu.bi, menu.scope == "node" and menu.ni or nil, state)
	end
	return refresh_visibility_rows(menu)
end
CONTEXT_MENU_ACTIONS.vis_auto = set_eye
CONTEXT_MENU_ACTIONS.vis_on = set_eye
CONTEXT_MENU_ACTIONS.vis_off = set_eye

CONTEXT_MENU_ACTIONS.vis_code = function(self, menu)
	self:_open_visibility_code(menu.bi, menu.scope == "node" and menu.ni or nil)
end

CONTEXT_MENU_ACTIONS.edit_script = function(self)
	self:_open_ide({ ide_block_script = true })
end

for _, where in ipairs({ "forward", "backward", "back", "front" }) do
	CONTEXT_MENU_ACTIONS["move_" .. where] = function(self, menu)
		self:_move_selection(where)
		menu.bi = self._selection.sel_block
		if menu.scope == "node" then
			menu.ni = self._selection.sel_node
		end
		return true
	end
end

local ADD_NODE_PREFIX = "add_node_"

local SCRIPT_PREFIX = "script_"

local PROFILE_PICK_PREFIX = mod:core(mod.hud_studio_context_menu_registry, "hud/editor/elements/context_menu/context_menu_registry").PROFILE_PICK_PREFIX

local ROW_COLOR_PREFIX = "row_color_"

---@class RowMarkTarget
---@field folder string|nil
---@field targets { bi: integer, ni: integer? }[]|nil

---@param target RowMarkTarget
---@param key "row_color"|"row_tag"
---@param value string|nil
local function set_row_mark(target, key, value)
	if target.folder then
		Session.set_folder_row_mark(target.folder, key, value)
	else
		Commands.set_row_mark(target.targets, key, value)
	end
end

---@return RowMarkTarget
local function menu_mark_target(menu)
	if menu.scope == "folder" then
		return { folder = menu.folder }
	end
	return { targets = menu.members or { { bi = menu.bi, ni = menu.scope == "node" and menu.ni or nil } } }
end

---@param target RowMarkTarget
---@param anchor Rect
---@param current string|nil
HudEditor._open_row_tag_picker = function(_, target, anchor, current)
	Popups.open_glyph_board(anchor, function(glyph)
		set_row_mark(target, "row_tag", glyph)
	end, current)
end

local function menu_row_tag(menu)
	if menu.scope == "folder" then
		local record = Session.folder_record(menu.folder)
		return record and record.row_tag
	end
	local block = Session.block_at(menu.bi)
	local target = block and (menu.scope == "node" and block.nodes[menu.ni] or block)
	return target and target.row_tag
end

CONTEXT_MENU_ACTIONS.row_tag_pick = function(self, menu)
	local anchor = { x = menu.x, y = menu.y, w = ContextMenu.WIDTH, h = 0 }
	self:_open_row_tag_picker(menu_mark_target(menu), anchor, menu_row_tag(menu))
end

CONTEXT_MENU_ACTIONS.row_tag_none = function(_, menu)
	set_row_mark(menu_mark_target(menu), "row_tag", nil)
end

HudEditor._ctxmenu_invoke = function(self, id)
	local menu = self._ctxmenu
	if not menu then
		return
	end
	local handler = CONTEXT_MENU_ACTIONS[id]
	if handler then
		return handler(self, menu, id)
	end
	if id:sub(1, #ADD_NODE_PREFIX) == ADD_NODE_PREFIX then
		self:_add_node(menu.bi, id:sub(#ADD_NODE_PREFIX + 1), menu.place_x, menu.place_y)
	elseif id:sub(1, #ROW_COLOR_PREFIX) == ROW_COLOR_PREFIX then
		local color = id:sub(#ROW_COLOR_PREFIX + 1)
		set_row_mark(menu_mark_target(menu), "row_color", color ~= "none" and color or nil)

		return true
	elseif id:sub(1, #PROFILE_PICK_PREFIX) == PROFILE_PICK_PREFIX then

		local profile_id = id:sub(#PROFILE_PICK_PREFIX + 1)
		self:_defer(self._switch_profile, self, profile_id ~= "" and profile_id or nil)
	elseif id:sub(1, #SCRIPT_PREFIX) == SCRIPT_PREFIX then
		local script = menu.scripts and menu.scripts[tonumber(id:sub(#SCRIPT_PREFIX + 1))]
		if script then
			self:_jump_ide(script.bi, script.ni, script.target)
		end
	end
end

local function build_ctxmenu_ctx(self)
	return {
		close = function()
			self._ctxmenu = nil
		end,
		invoke = function(id)
			return self:_ctxmenu_invoke(id)
		end,
	}
end

HudEditor._ctxmenu_ctx = function(self)
	local ctx = self:_cached_ctx("ctxmenu", build_ctxmenu_ctx)
	ctx.state = self._ctxmenu
	return ctx
end

---@return table|nil node, table|nil block
HudEditor._selected_node = function(self)
	local block = self._selection.sel_block and Session.block_at(self._selection.sel_block)
	local node = block and self._selection.sel_node and block.nodes[self._selection.sel_node]
	return node, block
end

---@type table<IdeScriptTabAction, string>
local SCRIPT_TAB_HANDLERS = {
	pick = "_ide_script_tab_pick_now",
	pin = "_ide_script_tab_pin_now",
	close = "_ide_script_tab_close_now",
}

local function build_ide_ctx(self)
	return {

		close = function()
			self:_defer(self._close_ide, self)
		end,

		on_pick_script = function(row)
			self:_defer(self._ide_pick_script_now, self, row)
		end,
		on_pin_script = function(row)
			self:_defer(self._ide_pin_script_now, self, row)
		end,
		on_pick_hit = function(hit)
			self:_defer(self._ide_pick_hit_now, self, hit)
		end,

		on_script_tab = function(tab, action)
			self:_defer(self[SCRIPT_TAB_HANDLERS[action]], self, tab)
		end,

		on_add_function = function(owner)
			self:_defer(self._ide_add_function_now, self, owner)
		end,
		on_edit_signature = function(target)
			self:_defer(self._ide_edit_signature_now, self, target)
		end,
		press_textbox = self._press_textbox_bound,
	}
end

---@return table
HudEditor._ide_ctx = function(self)
	local ctx = self:_cached_ctx("ide", build_ide_ctx)
	ctx.ide = self._ide
	ctx.panel = self._floats.ide
	ctx.scripts_view = self._ide_scripts_view
	ctx.complete = self._ide_complete
	ctx.sel_block = self._selection.sel_block
	ctx.sel_node = self._selection.sel_node
	ctx.ui_renderer = self._ui_renderer
	ctx.lay = self._ide_lay

	ctx.frame = self._frame
	return ctx
end

HudEditor._open_ide = function(self, ctrl)
	self:_dismiss_popups()
	self._ide = IdeController.open(self:_ide_ctx(), ctrl)
	self._ide_lay = nil
	self:_raise_panel("ide")
end

HudEditor._toggle_ide = function(self)
	if self._ide then
		return self:_close_ide()
	end
	local tab = ScriptTabsController.recent()
	if tab then
		return self:_jump_ide_tab(tab)
	end
	local rows = ScriptList.collect()
	for i = 1, #rows do
		if rows[i].kind == "script" then
			return self:_jump_ide(rows[i].bi, rows[i].ni, rows[i].target)
		end
	end
	self:_dismiss_popups()
	self._ide = IdeController.EMPTY
	self._ide_lay = nil
	self:_raise_panel("ide")
end

HudEditor._reseat_trashed_ide = function(self)
	if not self._ide or not Session.is_trashed(self._ide.block) then
		return
	end
	local rows = ScriptList.collect(self._frame)
	for i = 1, #rows do
		if rows[i].kind == "script" then
			return self:_jump_ide(rows[i].bi, rows[i].ni, rows[i].target)
		end
	end
	self:_close_ide()
end

---@return boolean
HudEditor._script_errors = function(self)
	return ScriptList.any_error(ScriptList.collect(self._frame))
end

HudEditor._sync_ide_layout = function(self)
	if not self._ide then
		self._ide_lay = nil
		return
	end
	self._ide_lay = IdeController.layout(self:_ide_ctx())
	if self._ide_lay then
		return
	end
	if not self._ide.workspace_function then
		return self:_dismiss_ide()
	end
	IdeAutocompletePopup.close(self._ide_complete)
	self._ide = IdeController.EMPTY
	self._ide_lay = IdeController.layout(self:_ide_ctx())

	local recent = ScriptTabsController.recent()
	if recent then
		self:_defer(self._jump_ide_tab, self, recent)
	end
end

---@param bi integer
---@param ni integer|nil
---@param target IdeTarget
HudEditor._jump_ide = function(self, bi, ni, target)

	if not target.workspace_function then

		Selection.set(self._selection, bi, ni)
		if ni then
			Selection.enter_edit(self._selection, bi)
		else
			self._selection.edit_block = nil
		end
	end
	self._ide = IdeController.open_target(self:_ide_ctx(), target)
	self._ide_lay = nil
	self:_raise_panel("ide")
end

---@param tab IdeScriptTab
HudEditor._jump_ide_tab = function(self, tab)
	local target = tab.target
	local bi = Session.index_of(target.block)
	local ni = target.node and select(2, Session.node_index(target.block, target.node)) or nil
	self:_jump_ide(bi, ni, target)
end

---@param tab IdeScriptTab
HudEditor._ide_script_tab_pick_now = function(self, tab)
	if not self._ide then
		return
	end
	if tab.target == self._ide then
		return ScriptList.reveal_open(self._ide_scripts_view)
	end

	TextEdit.commit()
	self:_jump_ide_tab(tab)
end

---@param tab IdeScriptTab
HudEditor._ide_script_tab_pin_now = function(self, tab)
	ScriptTabsController.pin(tab)
end

---@param tab IdeScriptTab
HudEditor._ide_script_tab_close_now = function(self, tab)
	local was_open = tab.target == self._ide
	local recent = ScriptTabsController.close(tab)
	if not was_open then
		return
	end
	TextEdit.commit()
	if not recent then
		self._ide = IdeController.EMPTY
		self._ide_lay = nil
		IdeAutocompletePopup.close(self._ide_complete)
		return
	end
	self:_jump_ide_tab(recent)
end

HudEditor._dismiss_ide = function(self)
	self._ide = nil
	self._ide_lay = nil
	IdeAutocompletePopup.close(self._ide_complete)
end

HudEditor._ide_pick_script_now = function(self, row)
	if not self._ide then
		return
	end
	TextEdit.commit()
	self:_jump_ide(row.bi, row.ni, row.target)
end

---@param hit IdeScriptSearchHit|IdeScriptSearchGroup
HudEditor._ide_pick_hit_now = function(self, hit)
	self:_ide_pick_script_now(hit.row)
	if not (self._ide and hit.line) then
		return
	end
	local ctx = self:_ide_ctx()
	local ctrl = hit.region == "setup" and IdeController.setup_ctrl(ctx) or IdeController.body_ctrl(ctx)
	if ctrl then
		TextInput.focus(ctrl, self._field_edit)
		TextEdit.caret_to_line(hit.line)

		local view = ScriptTabsController.view(self._ide)
		view.caret_row, view.centre_caret = nil, true
	end
end

HudEditor._ide_pin_script_now = function(self, row)
	if not self._ide then
		return
	end
	self:_ide_pick_script_now(row)
	ScriptTabsController.edited(self._ide)
end

---@param owner string  the function owner key ("" My Workspace, else the workspace's id)
HudEditor._ide_add_function_now = function(self, owner)
	self:_open_modal(FunctionForm.create_modal(owner, function(name)

		self:_defer(self._ide_open_function_now, self, { workspace_function = name, function_owner = owner })
	end))
end

---@param target IdeTarget  a function target
HudEditor._ide_open_function_now = function(self, target)
	self:_jump_ide(nil, nil, target)
end

---@param target IdeTarget  a function target
HudEditor._ide_edit_signature_now = function(self, target)
	local spec = FunctionForm.signature_modal(target, function(ok, reason, name)
		if not ok then
			mod:notify("workspace.%s: %s", target.workspace_function, tostring(reason))
		elseif name ~= target.workspace_function then

			local old_name, owner = target.workspace_function, target.function_owner
			ScriptTabsController.renamed(owner, old_name, name)
			local ide = self._ide
			if ide and ide.workspace_function == old_name and ide.function_owner == owner then
				ide.workspace_function = name
			end
			target.workspace_function = name
			self._ide_lay = nil
		end
	end, function()
		self:_defer(self._ide_delete_function_now, self, target)
	end)
	if spec then
		self:_open_modal(spec)
	end
end

---@param target IdeTarget  a function target
HudEditor._ide_delete_function_now = function(self, target)
	local ok, reason = IdeFunction.delete(target)
	if not ok then
		mod:notify("workspace.%s: %s", target.workspace_function, tostring(reason))
		return
	end

	self:_modal_request("discard")
end

HudEditor._close_ide = function(self)
	TextEdit.commit()
	self:_dismiss_ide()
end

local function build_browser_ctx(self)
	return {
		close = function()
			self:_close_browser()
		end,
		assign = function(material)
			self:_browser_assign(material)
		end,
		press_textbox = self._press_textbox_bound,
	}
end

---@return MaterialBrowserCtx
HudEditor._browser_ctx = function(self)
	local ctx = self:_cached_ctx("browser", build_browser_ctx)
	ctx.state = self._browser
	ctx.cats = self._browser_cats
	ctx.panel = self._floats.browser
	ctx.lay = self._browser_lay
	local carrier = self._browser_carrier
	ctx.current = carrier and carrier.get() or nil
	return ctx
end

---@param ctrl table?  the material field's control
HudEditor._open_browser = function(self, ctrl)
	self:_dismiss_popups()

	self._browser_carrier = ctrl and ctrl.browse or nil
	self._browser = MaterialBrowserController.open(self:_browser_ctx(), self:_browser_ctx().current)
	self._browser_lay = nil
	self:_raise_panel("browser")
end

HudEditor._close_browser = function(self)
	MaterialBrowserController.close(self:_browser_ctx())
	self._browser = nil
	self._browser_lay = nil
	self._browser_carrier = nil
end

---@param material string
HudEditor._browser_assign = function(self, material)
	if self._browser_carrier then
		TextEdit.commit()
		self._field_edit(self._browser_carrier, material)
	end
end

local function build_library_ctx(self)
	return {
		press_textbox = self._press_textbox_bound,
		defer = function(fn, a, b)
			self:_defer(fn, a, b)
		end,

		close = function()
			self:_defer(self._close_library, self)
		end,
		reveal = function(index)
			self:_library_added(index)
		end,

		open_modal = function(spec)
			self:_defer(self._open_modal, self, spec)
		end,
		close_modal = function()
			self:_modal_request("cancel")
		end,
		start_capture = function(capture)
			self:_start_capture(capture)
		end,

		start_drag = function(drag)
			if not self._drag then
				self._drag = drag
			end
		end,
	}
end

---@return BlockLibraryCtx
HudEditor._library_ctx = function(self)
	local ctx = self:_cached_ctx("library", build_library_ctx)
	ctx.state = self._library
	ctx.panel = self._floats.library

	ctx.ui = self._ui_renderer
	ctx.lay = self._library_lay
	return ctx
end

---@param focus string?
HudEditor._open_library = function(self, focus)
	self:_dismiss_popups()
	self._library = LibraryController.open(type(focus) == "string" and focus or nil)
	self._library_lay = nil
	self:_raise_panel("library")
end

---@param capture LibraryCapture
HudEditor._start_capture = function(self, capture)
	self:_dismiss_popups()
	self:_clear_hover()
	self._capture = CaptureMode.start(capture)
end

HudEditor._end_capture = function(self)
	if self._capture then
		self._capture = nil
		CaptureMode.stop()
	end
end

HudEditor._close_library = function(self)
	LibraryController.close(self:_library_ctx())
	self._library = nil
	self._library_lay = nil
end

local function build_help_ctx(self)
	return {

		close = function()
			self:_defer(self._close_help, self)
		end,
		press_textbox = self._press_textbox_bound,
	}
end

---@return HelpCtx
HudEditor._help_ctx = function(self)
	local ctx = self:_cached_ctx("help", build_help_ctx)
	ctx.state = self._help
	ctx.panel = self._floats.help

	ctx.ui = self._ui_renderer
	ctx.lay = self._help_lay
	return ctx
end

---@param target string?
HudEditor._open_help = function(self, target)
	self:_dismiss_popups()
	self._help = self._help or HelpController.open()
	if target then
		HelpController.open_at(self._help, target)
	end
	self:_raise_panel("help")
end

HudEditor._close_help = function(self)
	HelpController.close()
	self._help = nil
	self._help_lay = nil
end

local function build_profiler_ctx(self)
	return {

		on_close_panel = function()
			self:_defer(self._close_profiler, self)
		end,
		on_run = function()
			self:_defer(self._run_profiler, self)
		end,
		on_copy = function()
			mod.dl.clipboard.copy(Profiler.result_text(), "generic")
		end,
		open_modal = function(spec)
			self:_defer(self._open_modal, self, spec)
		end,
		press_textbox = self._press_textbox_bound,
	}
end

---@return ProfilerPanelCtx
HudEditor._profiler_ctx = function(self)
	return self:_cached_ctx("profiler", build_profiler_ctx)
end

HudEditor._open_profiler = function(self)
	self:_dismiss_popups()
	self._prof = self._prof or ProfilerPanel.open()
	self:_raise_panel("profiler")
end

HudEditor._close_profiler = function(self)
	Profiler.clear()
	self._prof = nil
end

HudEditor._run_profiler = function(self)
	mod:toggle_editor(true)

	if mod.hud_studio_editor_active then
		mod:notify(mod:localize("profiler_cannot_close"))
		return
	end
	Profiler.start()
end

---@param index integer
HudEditor._library_added = function(self, index)
	self._selection.sel_block = index
	self._selection.sel_node = nil

	local block = Session.block_at(index)
	if block then
		self._tree.collapsed_seeded[block] = true
		self._tree.collapsed[block] = true
		BlocksTree.store_collapsed(self._tree)
	end
	BlocksTree.rebuild(self._tree)
	self:_reveal_selection()
end

HudEditor._blocks_handle_scroll = function(self)
	local max_scroll = BlocksPanel.max_scroll(self:_blocks_panel(), #BlocksTree.current_rows(self._tree))
	Scroll.wheel(self._d, self._tree, max_scroll, 3)
	Scroll.clamp(self._tree, max_scroll)
end

local function build_cb_ctx(self)
	return {
		field_ctx = self._field_ctx,

		commit = function()
			self:_commit_edit(true)
		end,

		on_close_panel = function()
			self:_defer(self._close_cb, self)
		end,

		on_grip_press = function(i)
			self:_defer(self._arm_cb_reorder, self, i)
		end,
	}
end

---@return CbCtx
HudEditor._cb_ctx = function(self)
	local ctx = self:_cached_ctx("condition", build_cb_ctx)
	local _, block = self:_selected_node()
	ctx.state = self._cb
	ctx.panel = self._floats.condition
	ctx.lay = self._cb_lay
	ctx.ctrls = self._cb_ctrls
	ctx.block = block
	ctx.now = self._t
	local drag = self._drag
	ctx.drag = drag and drag.kind == "reorder_condition" and drag or nil
	return ctx
end

---@param i integer
HudEditor._arm_cb_reorder = function(self, i)
	if not self._cb or self._drag then
		return
	end
	TextEdit.commit()
	local ctx = self:_cb_ctx()
	local spec = ConditionBuilderController.reorder_arm(ctx, i)
	if spec then
		self._drag = DragController.reorder_condition(ctx.block, spec, i)
	end
end

---@param node Node|nil
---@param target { spec_get: fun(): table|nil, threshold_slot: string, field: string }|nil
HudEditor._open_cb = function(self, node, target)
	TextEdit.commit()
	self._cb = ConditionBuilderController.open(self:_cb_ctx(), node, target)
	Popups.dismiss()
	self._cb_lay = nil
	self:_raise_panel("condition")
end

HudEditor._close_cb = function(self)
	TextEdit.commit()
	if self._cb then
		ConditionBuilderController.close(self:_cb_ctx())
	end
	self._cb = nil
	self._cb_lay = nil
end

HudEditor._cb_row_action = function(self, ctrl)
	if not self._cb then
		return
	end
	TextEdit.commit()
	ConditionBuilderController.row_action(self:_cb_ctx(), ctrl)
end

HudEditor._copy_conditions = function(self, ctrl)
	TextEdit.commit()
	ConditionBuilderController.copy_field(self:_cb_ctx(), ctrl)
end

HudEditor._paste_conditions = function(self, ctrl)
	TextEdit.commit()
	ConditionBuilderController.paste_field(self:_cb_ctx(), ctrl)
end

local function build_tc_ctx(self)
	return {
		field_ctx = self._field_ctx,

		commit = function()
			self:_commit_edit(true)
		end,

		on_close_panel = function()
			self:_defer(self._close_tc, self)
		end,
		on_select = function(slot)
			self:_defer(self._tc_select, self, slot)
		end,
		on_add = function()
			self:_defer(self._tc_add, self)
		end,
		on_remove = function()
			self:_defer(self._tc_remove, self)
		end,
		on_move = function(direction)
			self:_defer(self._tc_move, self, direction)
		end,
	}
end

---@return TcCtx
HudEditor._tc_ctx = function(self)
	local ctx = self:_cached_ctx("text_chain", build_tc_ctx)
	ctx.state = self._tc
	ctx.panel = self._floats.text_chain
	ctx.lay = self._tc_lay
	ctx.ctrls = self._tc_ctrls
	ctx.node, ctx.block = self:_selected_node()
	ctx.ui = self._ui_renderer
	return ctx
end

HudEditor._open_tc = function(self)
	TextEdit.commit()
	local state = TextChainController.open(self:_tc_ctx())
	if not state then
		return
	end
	self:_dismiss_popups()
	self._tc = state
	self._tc_lay = nil
	self:_raise_panel("text_chain")
end

HudEditor._close_tc = function(self)
	TextEdit.commit()

	if self._cb and self._cb.target and self._tc and self._cb.node == self._tc.node then
		self:_close_cb()
	end
	self._tc = nil
	self._tc_lay = nil
end

---@param edit fun(ctx: TcCtx, arg: any)
local function tc_edit(self, edit, arg)
	if not self._tc then
		return
	end
	TextEdit.commit()
	self:_dismiss_popups()
	edit(self:_tc_ctx(), arg)
end

---@param slot integer
HudEditor._tc_select = function(self, slot)
	tc_edit(self, TextChainController.select, slot)
end

HudEditor._tc_add = function(self)
	tc_edit(self, TextChainController.add)
end

HudEditor._tc_remove = function(self)
	tc_edit(self, TextChainController.remove)
end

---@param direction integer
HudEditor._tc_move = function(self, direction)
	tc_edit(self, TextChainController.move, direction)
end

local function build_td_ctx(self)
	return {
		field_ctx = self._field_ctx,

		on_close_panel = function()
			self:_defer(self._close_td, self)
		end,
	}
end

---@return TdCtx
HudEditor._td_ctx = function(self)
	local ctx = self:_cached_ctx("threshold", build_td_ctx)
	ctx.state = self._td
	ctx.panel = self._floats.threshold
	ctx.lay = self._td_lay
	ctx.ctrls = self._td_ctrls
	ctx.node, ctx.block = self:_selected_node()
	return ctx
end

HudEditor._open_td = function(self, ctrl)
	local state = ThresholdDesignerController.open(self:_td_ctx(), ctrl)
	if not state then
		return
	end
	self:_dismiss_popups()
	self._td = state
	self._td_lay = nil
	self:_raise_panel("threshold")
end

HudEditor._close_td = function(self)
	TextEdit.commit()
	self._td = nil
	self._td_lay = nil
end

HudEditor._press_textbox = function(self, ctrl, box, cx, cy, is_numeric)
	local press = is_numeric and Numeric.press or TextInput.press
	local armed, word = press(self._ui_renderer, ctrl, box, cx, cy, self._t or 0, self._field_edit)
	self._drag = armed and DragController.textsel(box, ctrl.multiline, word) or nil
end

HudEditor._numeric_apply = function(self, ctrl, dir)
	local v, stepped = Numeric.stepped(ctrl, dir)

	FieldEdit.record(self._field_host, ctrl, v, stepped)
	ctrl.set(stepped)
end

HudEditor._numeric_step = function(self, ctrl, dir)
	TextEdit.commit()
	self:_numeric_apply(ctrl, dir)
	FieldEdit.commit(self._field_host, ctrl, false)
end

HudEditor._arm_numstep = function(self, ctrl, dir)
	self:_numeric_step(ctrl, dir)
	self._drag = DragController.numstep(ctrl, dir, self._t or 0)
end

HudEditor._wheel_numstep = function(self, ctrl, dir)
	self:_numeric_step(ctrl, dir)
	Numeric.focus(ctrl, self._field_edit)
	TextEdit.select_all()
end

---@param ctrl FormControl
HudEditor._open_field_menu = function(self, ctrl)
	Popups.toggle_dropdown(ctrl)
end

local BUTTON_ACTIONS = {
	delete_node = "_delete_selected_node",
	open_ide = "_open_ide",
	delete_block = "_delete_block",
	open_texture_browser = "_open_browser",
	new_folder = "_new_folder",
	rebind_sources = "_rebind_sources",
	cleanup_bindings = "_cleanup_bindings",
	save_to_library = "_save_to_library",
	save_folder_to_library_form = "_save_folder_to_library_form",
	duplicate_to_edit = "_duplicate_to_edit",
	open_menu = "_open_field_menu",
	open_text_chain = "_open_tc",
	select_form_tab = "_select_form_tab",
	quick_save_library = "_quick_save_library",
	show_in_library = "_show_in_library",
	quick_save_folder = "_quick_save_folder",
	apply_field = "_apply_field",
	reorder_list = "_arm_reorder_list",
}

---@param ctrl FormControl
HudEditor._apply_field = function(self, ctrl)
	TextEdit.commit()
	self._field_edit(ctrl, ctrl.press_value())
end

HudEditor._press_button = function(self, ctrl)
	local handler = BUTTON_ACTIONS[ctrl.action]
	if handler then
		self[handler](self, ctrl)
	elseif type(ctrl.on_click) == "function" then
		ctrl.on_click()
	elseif
		ctrl.cb_toggle_join
		or ctrl.cb_expand
		or ctrl.cb_remove
		or ctrl.cb_negate
		or ctrl.cb_copy_code
		or ctrl.cb_copy
		or ctrl.cb_paste
	then
		self:_defer(self._cb_row_action, self, ctrl)
	end
end

HudEditor._arm_reorder_list = function(self, ctrl)
	TextEdit.commit()
	self._drag = DragController.reorder_list(ctrl)
end

HudEditor._select_form_tab = function(self, ctrl)
	PropertyForm.select_tab(self._property.form, ctrl)
end

HudEditor._end_drag = function(self)
	local drag = self._drag
	if not drag then
		return
	end
	DragController.release(self:_drag_ctx(), drag)
	self._drag = nil
	self._tree.autoscroll_at = nil
end

---@return boolean cancelled
HudEditor._cancel_drag = function(self)
	local drag = self._drag
	if not drag or not DragController.cancel(self:_drag_ctx(), drag) then
		return false
	end
	self._drag = nil
	self._tree.autoscroll_at = nil
	return true
end

---@param pass fun(tree: BlocksTree, ctx: ReorderCtx, drag: ReorderDrag, cy: number)
---@param drag ReorderDrag
---@param cy number
HudEditor._run_reorder = function(self, pass, drag, cy)
	local ctx = {
		sel_block = self._selection.sel_block,
		sel_node = self._selection.sel_node,
		edit_block = self._selection.edit_block,
	}
	pass(self._tree, ctx, drag, cy)
	self._selection.sel_block = ctx.sel_block
	self._selection.sel_node = ctx.sel_node
	self._selection.edit_block = ctx.edit_block
end

local function build_keynav_ctx(self)
	return {
		sel = {},
		save = function(bi)
			self:_save(bi)
		end,
	}
end

---@return KeyNavCtx
HudEditor._keynav_ctx = function(self)
	local ctx = self:_cached_ctx("keynav", build_keynav_ctx)
	local selection = self._selection
	ctx.now = self._t or 0
	ctx.sel.block = selection.sel_block
	ctx.sel.node = selection.sel_node

	local anchor_block, anchor_node = Selection.anchor(selection)
	ctx.peers = Selection.peers(selection, anchor_node or anchor_block, KeyboardNav.shift_held())
	return ctx
end

local function build_drag_ctx(self)
	return {
		tree = self._tree,
		ctrl_held = KeyboardNav.ctrl_held,
		shift_held = KeyboardNav.shift_held,
		alt_held = KeyboardNav.alt_held,

		save = function(bi, what)
			self:_save(bi, what)
		end,
		save_canvas = function()
			self:_save_canvas("folder position")
		end,
		open_guides = function()
			self:_open_guides()
		end,
		commit_field = function(ctrl)
			FieldEdit.commit(self._field_host, ctrl, false)
		end,
		record_field = function(ctrl, before, after)
			FieldEdit.record(self._field_host, ctrl, before, after)
		end,
		commit_rebind = function(ctrl)
			FieldEdit.commit(self._field_host, ctrl, true)
		end,
		enter_edit_block = function(bi)

			if MultiSelect.is_multi(self._selection.multi) then
				Selection.set(self._selection, bi, nil)
			end
			Selection.enter_edit(self._selection, bi)
		end,
		collapse_multi = function(block, node, row_click)
			local selection = self._selection
			local bi, ni = Session.index_of(block), nil
			if node then
				bi, ni = Session.node_index(block, node)
			end
			if not bi or not MultiSelect.is_multi(selection.multi) then
				return
			end

			local solo = selection.solo

			self._tree_clicking = row_click or nil
			Selection.set(selection, bi, ni)
			self._tree_clicking = nil
			selection.solo = solo
		end,
		step_out_of_edit = function()
			self:_step_out_of_edit()
		end,
		run_reorder = function(pass, drag, cy)
			self:_run_reorder(pass, drag, cy)
		end,
		condition_reorder = function(drag, cy)
			ConditionBuilderController.reorder_update(self:_cb_ctx(), drag, cy)
		end,
		condition_reorder_release = function(drag)
			ConditionBuilderController.reorder_release(self:_cb_ctx(), drag)
		end,
		numeric_apply = function(ctrl, dir)
			self:_numeric_apply(ctrl, dir)
		end,
		block_on_canvas = function(block)
			return self:_block_on_canvas(block)
		end,
		select_members = function(members, bi)
			Selection.select_members(self._selection, members, bi)
		end,
		clone = function(drag)
			return self:_drag_clone(drag)
		end,
		unclone = function(drag)
			self:_drag_unclone(drag)
		end,
	}
end

---@param drag BlockDrag|NodeDrag
---@return boolean cloned
HudEditor._drag_clone = function(self, drag)
	History.begin()
	local source = { block = drag.block or Session.block_at(drag.index), node = drag.node }
	if drag.kind == "block" then
		local idx, reason = Session.duplicate_block(drag.index, true)
		if not idx then
			History.commit()
			mod.dl.log.error("failed to clone block: %s", tostring(reason))
			return false
		end
		drag.index = idx
		Selection.set(self._selection, idx, nil)
	else
		local bi, ni = Session.node_index(drag.block, drag.node)
		local new_ni, reason = Session.duplicate_node(bi, ni)
		if not new_ni then
			History.commit()
			mod.dl.log.error("failed to clone node: %s", tostring(reason))
			return false
		end
		drag.bi, drag.node = bi, drag.block.nodes[new_ni]
		Selection.set(self._selection, bi, new_ni)
		Selection.enter_edit(self._selection, bi)
	end
	drag.cloned = source
	self:_invalidate_form()
	return true
end

---@param drag BlockDrag|NodeDrag
HudEditor._drag_unclone = function(self, drag)
	History.commit()
	History.undo()
	local source = drag.cloned
	if source.node then
		Selection.set(self._selection, Session.node_index(source.block, source.node))
	else
		Selection.set(self._selection, Session.index_of(source.block), nil)
	end
	self:_invalidate_form()
end

---@return DragCtx
HudEditor._drag_ctx = function(self)
	local ctx = self:_cached_ctx("drag", build_drag_ctx)
	ctx.now = self._t or 0
	ctx.ui_renderer = self._ui_renderer
	return ctx
end

HudEditor._update_interaction = function(self)
	BlocksTree.rebuild(self._tree)
	self:_layout_property()

	local d = self._d
	if not d.has_cursor then

		self._property.dodge = nil
		self:_end_drag()
		self:_clear_hover()
		return
	end

	local screen_w, screen_h = HudScale.screen()
	local dcx = screen_w * 0.5
	local dcy = screen_h * 0.5
	local cx = d.cx
	local cy = d.cy

	if self._property.clear_target then
		self._property.dodge = nil
		self:_clear_target(cx, cy, dcx, dcy)
	end

	if self._property.dodge then
		local panel = self:_property_panel()
		if PropertyPanel.dodge_cursor(self._property, panel, cx, cy) then
			self:_store_panel_pos(panel)
		end
	end

	if self._property.clear_blocks then
		local panel = self:_property_panel()
		local blocks = self:_blocks_panel()
		if PropertyPanel.clear_panel(self._property, panel, blocks, self:_panel_height(blocks)) then
			self:_store_panel_pos(panel)
		end
	end

	local hud_scale = HudScale.pct()
	local ccx = to_canvas(cx, dcx, hud_scale)
	local ccy = to_canvas(cy, dcy, hud_scale)

	if self._drag then
		self:_clear_hover()
		if d.left_held then
			DragController.update(self:_drag_ctx(), self._drag, cx, cy, ccx, ccy, dcx, dcy)
		else
			self:_end_drag()
		end
		return
	end

	self:_clear_frame_hover()
	local pressed = d.left_pressed
	if self:_chrome_interact(pressed, cx, cy) then
		return
	end
	self._drag = EditorCanvas.interact(d, self._canvas, self._selection)

	local hit_kind = EditorCanvas.hit(d)
	if pressed and hit_kind and hit_kind ~= "empty" and hit_kind ~= "guide" then
		self:_raise_panel("property")

		self._property.clear_target = true
	end
end

HudEditor._clear_target = function(self, cx, cy, dcx, dcy)
	local sel = self._selection
	local block = sel.sel_block and Session.block_at(sel.sel_block)
	if not block then
		self._property.clear_target = nil
		return
	end
	local node = sel.sel_node and block.nodes[sel.sel_node]
	local scale = HudScale.pct()
	local x0, y0, x1, y1
	if node then
		x0, y0, x1, y1 = Geometry.node_bounds(block, node, dcx, dcy, scale)
	else
		x0, y0, x1, y1 = block_bounds(block, dcx, dcy, scale)
	end
	local blocks = self:_blocks_panel()
	local blocks_rect = { blocks.x, blocks.y, blocks.x + blocks.w, blocks.y + self:_panel_height(blocks) }
	local panel = self:_property_panel()
	if PropertyPanel.clear_target(self._property, panel, { x0, y0, x1, y1 }, cx, cy, blocks_rect) then
		self:_store_panel_pos(panel)
	end
end

---@param owner string  the floating panel's claim owner
HudEditor._commit_focus_on_float_press = function(self, owner)
	local pressed_id = self._d.hot_id_prev
	if FLOAT_BY_ID[owner].designer then

		if pressed_id == self._floats[owner] then
			TextEdit.commit()
		end
	elseif not TextEdit.is_focused(pressed_id) and not IdeAutocompletePopup.owns(pressed_id) then

		TextEdit.commit()
	end
end

---@param pressed boolean
---@param cx number  the cursor, design px
---@param cy number
---@return boolean consumed  the canvas gets nothing this frame
HudEditor._chrome_interact = function(self, pressed, cx, cy)
	local d = self._d

	local owner = d.hot_owner_prev

	if owner == "popup" or (pressed and Popups.is_open()) then
		return true
	end

	if Modal.visible(self._modal) then
		return true
	end

	local dt_zone = DarktideMap.expanded(self._dt)
	if dt_zone then
		if owner == "darktide_popup" then
			return true
		end
		if pressed and d.hot_id_prev ~= dt_zone then
			self:_dismiss_popups()
			DarktideMap.collapse(self._dt)
			return true
		end
	end

	local field_ctrl, field_row = d.hot_ctrl_prev, d.hot_row_prev
	if d.right_pressed and (field_ctrl or field_row) then
		self:_dismiss_popups()
		self._ctxmenu = ContextMenuController.open_field({
			ctrl = field_ctrl,
			can_paste = field_ctrl ~= nil and Kinds.can_paste(field_ctrl),
			row = field_row,
			copy_row_label = field_row and Kinds.copy_row_label(field_row),
			paste_row_label = field_row and Kinds.paste_row_label(field_row),
		}, cx, cy)
		return true
	end

	if FLOAT_BY_ID[owner] then
		if pressed then
			self:_raise_panel(owner)

			self._ctxmenu = nil
		end
		if pressed then
			self:_commit_focus_on_float_press(owner)
		end
		return true
	end

	if RowRename.active(self._rename) then

		if d.hot_id_prev == RowRename.TOKEN or Row.is_glyph_id(d.hot_id_prev) then
			return true
		end
		if pressed then
			TextEdit.commit()
		end
	end

	if d.right_pressed then
		if owner ~= "menu" then

			self._tree_clicking = owner == "blocks" or nil
			self._ctxmenu = ContextMenuController.open(d, self._tree, self._selection, cx, cy)
			self._tree_clicking = nil
		end
		return true
	end

	if self._ctxmenu then
		if pressed and owner ~= "menu" then
			self._ctxmenu = nil
		end
		return true
	end

	if owner == "blocks" or owner == "property" then
		if pressed then
			self:_raise_panel(owner)
		end

		if owner == "property" then
			PropertyPanel.press(d, self:_property_panel(), pressed)
		end
		return true
	end

	return false
end

HudEditor._publish_force_visible = function(self)
	if not self.edit_mode() then
		Session.set_force_visible(nil, nil, nil, nil)
		return
	end
	EditorCanvas.publish_force_visible(self._canvas, self._selection, self._tree)
end

HudEditor.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	if crash_the_game then
		local bar = 1
		foo = bar.baz
	end

	self._frame = (self._frame or 0) + 1

	EditorInput.sync()
	self:_publish_force_visible()

	HudEditor.super.update(self, dt, t, ui_renderer, render_settings, input_service)

	self._ui_renderer = ui_renderer
	self._d = DrawCalls.setup(ui_renderer)
	self._t = t

	History.set_time(t)

	if not self.edit_mode() then
		self:_go_inert()
		self:_pop_cursor()
		self._side_toolbar_checked = false
		return
	end

	self:_push_cursor()

	if self:_real_view_up() then
		self:_go_inert()
		return
	end

	local view_input = Managers.input:get_input_service("View")

	self._d:set_pointer(view_input, t)

	if self._capture then
		if view_input and view_input:get("back") then
			self:_end_capture()
		end
		return
	end

	self:_layout_floating_panels()

	local sidebar_key = self._ide and not Modal.visible(self._modal) and KeyboardNav.sidebar_key()
	if sidebar_key then
		IdeController.show_sidebar(self:_ide_ctx(), sidebar_key)
	end

	local field_ate_escape = false
	if TextEdit.any_focused() then

		local ended = TextEdit.update(self._ide_complete_nav, t)
		field_ate_escape = ended == "cancel"
	end

	RowRename.update(self._rename)

	if view_input and view_input:get("back") and self:_help_on_top()
		and Mouse.pressed(Mouse.button_index("extra_1")) then
		HelpController.go_back(self._help)
		return
	end
	if self._help and Mouse.pressed(Mouse.button_index("extra_2")) and self:_help_on_top() then
		HelpController.go_forward(self._help)
	end

	if not field_ate_escape and not TextEdit.any_focused() and view_input and view_input:get("back") then
		self:_escape()
		return
	end

	if not self._drag then
		History.resume_all()
	end

	local list_has_keys = DropdownController.take_key_claim()
	if not TextEdit.any_focused() and not self._drag and not Modal.visible(self._modal) and not list_has_keys then
		if self:_run_shortcut() then
			return
		end
		KeyboardNav.update(self:_keynav_ctx())
	else

		KeyboardNav.release(self:_keynav_ctx())
	end

	History.begin()
	self:_update_interaction()
	History.commit()

	self:_run_debug()
end

HudEditor._go_inert = function(self)
	self:_end_capture()
	self:_end_drag()
	self:_clear_edit_state()
	self:_clear_hover()
end

HudEditor.set_visible = function(self, visible, ui_renderer, use_retained_mode)
	HudEditor.super.set_visible(self, visible, ui_renderer, use_retained_mode)
	if not visible then
		self:_go_inert()
		EditorInput.sync()
	end
end

---@return boolean
HudEditor._real_view_up = function(self)
	mod.hud_studio_editor_self_query = true
	local real_view_up = Managers.ui:using_input(true)
	mod.hud_studio_editor_self_query = false
	return real_view_up
end

HudEditor._layout_floating_panels = function(self)

	self:_reseat_trashed_ide()

	for i = 1, #FLOATS do
		local spec = FLOATS[i]
		if spec.layout then
			spec.layout(self)
			if spec.scroll and spec.scroll(self) then
				spec.layout(self)
			end
		end
	end

	if self._tc and not self._tc_lay then
		self:_close_tc()
	end

	Popups.update(self._field_ctx, self._d)

	self:_blocks_handle_scroll()
end

---@return boolean closed
HudEditor._close_top_float = function(self)
	local order = self._panel_order
	for i = #order, 1, -1 do
		local spec = FLOAT_BY_ID[order[i]]
		if spec and spec.close and spec.is_open(self) then
			spec.close(self)
			return true
		end
	end
	return false
end

---@return boolean
HudEditor._help_on_top = function(self)
	if not self._help or self._ctxmenu or Popups.is_open() or Modal.visible(self._modal) then
		return false
	end
	local order = self._panel_order
	for i = #order, 1, -1 do
		local spec = FLOAT_BY_ID[order[i]]
		if spec and spec.is_open(self) then
			return order[i] == "help"
		end
	end
	return false
end

HudEditor._escape = function(self)

	if self:_cancel_drag() then
		return
	end
	self:_end_drag()

	if self._ctxmenu then
		self._ctxmenu = nil
	elseif Popups.is_open() then
		self:_dismiss_popups()
	elseif Modal.visible(self._modal) then
		Modal.close(self._modal, self._t or 0)
	elseif SidePanel.is_open() then
		SidePanel.close()
	elseif not self:_close_top_float() then
		if self._selection.edit_block then
			Selection.clear(self._selection)
		else
			mod.hud_studio_editor_active = false
			self:_pop_cursor()
		end
	end
end

---@return boolean consumed  a shortcut ran; the rest of the frame's input is skipped
HudEditor._run_shortcut = function(self)
	local key = KeyboardNav.history_key()
	if key then

		KeyboardNav.release(self:_keynav_ctx())

		local undoing = key == "undo"
		local applied = undoing and History.undo() or (not undoing and History.redo())
		if applied then
			mod:notify(mod:localize(undoing and "history_undo" or "history_redo"))
		else
			mod:notify(mod:localize(undoing and "history_nothing_undo" or "history_nothing_redo"))
		end
		self:_after_history()
		return true
	end

	if KeyboardNav.delete_pressed() then
		self:_delete_selection()
		return true
	end

	if KeyboardNav.select_all_pressed() then
		self:_select_all_here()
		return true
	end

	if KeyboardNav.duplicate_pressed() then
		self:_copy_selection()
		return true
	end

	local node_key = KeyboardNav.node_key()
	if node_key then
		self:_run_node_key(node_key)
		return true
	end

	local clipboard_key = KeyboardNav.clipboard_key()
	if clipboard_key then
		local hovered = clipboard_key == "copy" and Kinds.copy_hovered or Kinds.paste_hovered
		if hovered(self._field_ctx, self._d.hot_ctrl_prev, self._d.hot_row_prev) then
			return true
		end
		if clipboard_key == "copy" then
			return self:_clipboard_copy()
		end
		return self:_clipboard_paste()
	end

	if KeyboardNav.save_pressed() then
		self:_save_selection_to_library()
		return true
	end

	local direction, skip = KeyboardNav.tree_step(self._t or 0)
	if direction then

		self._tree_clicking = true
		local flat = TreePress.step(self._tree, self._selection, direction, skip)
		if flat then
			self:_reveal_row(flat)
		end
		self._tree_clicking = nil
		return true
	end

	local fold = KeyboardNav.fold_key()
	if fold then
		TreePress.fold(self._tree, self._selection, fold == "collapse")
		return true
	end

	if KeyboardNav.tab_pressed() then
		self:_tab_node_block()
		return true
	end

	return false
end

HudEditor._tab_node_block = function(self)
	local sel = self._selection
	local bi = sel.sel_block
	if not bi then
		return
	end
	if sel.sel_node then
		sel.edit_block = nil
		Selection.set(sel, bi, nil)
		return
	end
	local block = Session.block_at(bi)
	local nodes = block and block.nodes or {}
	for ni = 1, #nodes do
		if nodes[ni] == self._tab_node then
			Selection.set(sel, bi, ni)
			Selection.enter_edit(sel, bi)
			return
		end
	end
end

HudEditor._run_debug = function(self)
	if _debug_panel_ran then
		return
	end
	for func_name, opened in pairs(_debug_panel_opened) do
		if not opened then
			_debug_panel_opened[func_name] = true
			self[func_name](self)
		end
	end
	_debug_panel_ran = true
end

---@param close_all boolean?  close every float whatever editor_keep_panels_open says (a profile switch)
HudEditor._clear_edit_state = function(self, close_all)
	TextEdit.cancel()
	Popups.dismiss()
	Modal.dismiss(self._modal)
	SidePanel.close()
	self._ctxmenu = nil

	KeyboardNav.release(self:_keynav_ctx())

	local keep_open = not close_all and mod:get("editor_keep_panels_open")
	for i = 1, #FLOATS do
		local spec = FLOATS[i]
		if spec.close and not spec.persist and spec.is_open(self) and (not keep_open or spec.id == "browser") then
			spec.close(self)
		end
	end

	if self._cb then
		ConditionBuilderController.close(self:_cb_ctx())
	end
end

---@param id string|false|nil  nil or false (how _defer forwards a nil): Default
---@return boolean ok
HudEditor._switch_profile = function(self, id)
	id = id or nil

	if id == Store.active_profile() then
		return true
	end
	TextEdit.commit()
	self:_end_drag()
	self:_clear_edit_state(true)
	self._rename.target = nil
	Selection.clear(self._selection)
	ScriptTabsController.reset()
	local ok, result = Session.switch_profile(id)
	if not ok then
		mod.dl.log.error("profile switch failed: %s", tostring(result))
		mod:notify(mod:localize("profile_switch_failed"))
	elseif result > 0 then
		mod:notify(mod:localize("profile_switch_updated", result))
	end
	return ok
end

---@param at { x: number, y: number }
HudEditor._open_profile_menu = function(self, at)
	self:_dismiss_popups()
	self._ctxmenu = ContextMenuController.open_profiles(Store.list_profiles(), Store.active_profile(), at.x, at.y)
end

---@param id string|false|nil
HudEditor._open_profile_form = function(self, id)
	local profile = id and Store.profile(id) or nil
	self:_open_modal(ProfileForm.modal(profile, {
		save = function(label, archetype, copy)
			if profile then
				return Store.update_profile(profile.id, label, archetype)
			end
			local ok, result = Store.create_profile(label, archetype, copy)
			if ok then
				self:_defer(self._switch_profile, self, result)
			end
			return ok, result
		end,
		duplicate = profile and function()
			local ok, result = Store.create_profile(mod:localize("profile_copy_label", profile.label), nil, true)
			if ok then
				self:_defer(self._switch_profile, self, result)
			else
				mod:notify(mod:localize("profile_form_failed", tostring(result)))
			end
		end,
		remove = profile and function()
			self:_defer(function()
				if self:_switch_profile(nil) then
					local ok, why = Store.hide_profile(profile.id)
					if not ok then
						mod:notify(mod:localize("profile_form_failed", tostring(why)))
					end
				end
			end)
		end,
		block_count = profile and Store.profile_block_count(profile.id),
	}))
end

CONTEXT_MENU_ACTIONS.profile_new = function(self)
	self:_defer(self._open_profile_form, self, nil)
end

CONTEXT_MENU_ACTIONS.profile_edit = function(self)
	self:_defer(self._open_profile_form, self, Store.active_profile())
end

local function build_canvas_ctx(self)
	return {
		on_canvas = function(block)
			return self:_block_on_canvas(block)
		end,
	}
end

HudEditor._canvas_ctx = function(self)
	local ctx = self:_cached_ctx("canvas", build_canvas_ctx)
	local selection = self._selection
	local sel_block, sel_node = selection.sel_block, selection.sel_node
	local sel_extra, sel_armed = selection.multi.extra, selection.multi.armed

	local drag = self._drag
	local box = drag and drag.kind == "box_select" and drag.active and drag or nil
	if box then
		local first = box.hits[1]
		sel_block = first and first.bi or box.bi
		sel_node = first and first.ni
		sel_extra = box.hits
		sel_armed = first ~= nil
	end
	local tree = self._tree
	ctx.sel_block = sel_block
	ctx.sel_node = sel_node
	ctx.sel_extra = sel_extra
	ctx.sel_armed = sel_armed
	ctx.sel_solo = selection.solo
	ctx.box_select = box
	ctx.edit_block = selection.edit_block
	ctx.hover_block = self._canvas.hover_block
	ctx.hover_node = self._canvas.hover_node
	ctx.hover_row = tree.hover_row and tree.rows and tree.rows[tree.hover_row] or nil
	return ctx
end

---@param spec ModalSpec
HudEditor._open_modal = function(self, spec)
	self:_dismiss_popups()
	TextEdit.commit()
	self._ctxmenu = nil
	Modal.open(self._modal, spec, self._t or 0)
end

HudEditor._open_import_export = function(self)
	self:_open_modal(ImportExportForm.modal({
		now = function()
			return self._t or 0
		end,
		defer = function(fn)
			self:_defer(fn)
		end,
		reveal = function(index)
			self:_library_added(index)
		end,
	}))
end

---@param request "commit"|"cancel"|"discard"  discard closes without a commit_on_close dialog's save
HudEditor._modal_request = function(self, request)
	if request == "commit" then
		Modal.commit(self._modal, self._t or 0)
	else
		Modal.close(self._modal, self._t or 0, request == "discard")
	end
end

HudEditor._toggle_guides = function(self)
	self:_dismiss_popups()
	TextEdit.commit()
	local selection = self._selection
	local open = selection.sel_guides
	Selection.clear(selection)
	selection.sel_guides = not open or nil
end

HudEditor._open_guides = function(self)
	self:_dismiss_popups()
	TextEdit.commit()
	local selection = self._selection
	if not selection.sel_guides then
		Selection.clear(selection)
		selection.sel_guides = true
	end
	self:_raise_panel("property")
end

HudEditor._draw_panel = function(self, panel, z)
	local dragging_this = PanelHeader.dragging(self._d, panel)
	if panel.id == "blocks" then
		self:_draw_blocks_panel(panel, z, dragging_this)
	else
		PropertyPanel.draw(self._d, self._property, panel, z, dragging_this, self._field_ctx)
	end
end

local function build_blocks_panel_ctx(self)
	local tree = self._tree
	return {
		in_selection = function(bi, ni)
			return Selection.contains(self._selection, bi, ni)
		end,
		is_hidden = Session.is_hidden,
		is_collapsed = function(block)
			return BlocksTree.is_collapsed(tree, block)
		end,
		is_folder_collapsed = function(name)
			return BlocksTree.folder_collapsed(tree, name)
		end,
		on_toggle_folder = function(name, next_on)
			BlocksTree.toggle_folder_visible(tree, name, next_on)
		end,
		is_bin_open = function(block)
			return BlocksTree.bin_open(tree, block)
		end,
		on_toggle_dt_canvas = function()
			self:_toggle_darktide()
		end,
		on_toggle_visible = Commands.set_shown,
		on_set_visible_state = Commands.set_eye_state,
		on_ungroup_nodes = Commands.ungroup_nodes,
		on_unlock = function(bi, ni)
			if ni then
				Commands.set_nodes_locked(bi, { ni }, false)
			else
				Commands.set_blocks_locked({ bi }, false)
			end
		end,

		on_tag_press = function(tag, slot)
			local target = tag.folder and { folder = tag.folder }
				or { targets = { { bi = tag.block_index, ni = tag.node_index } } }
			self:_open_row_tag_picker(target, slot, tag.text)
		end,
		on_copy = function()
			self:_copy_selection()
		end,
		on_delete = function()
			self:_delete_selection()
		end,
		on_add_folder = function()
			self:_new_folder()
		end,
		on_add_block = function()
			self:_add_block()
		end,
		on_add_node = function(bi, which)
			self:_add_node(bi, which)
		end,
		on_toggle_grid = function()
			self:_toggle_guides()
		end,
		on_collapse_all = function()
			BlocksTree.toggle_collapse_all(tree)
		end,
		on_open_ide = function()
			self:_toggle_ide()
		end,
		on_open_library = function()
			self:_open_library()
		end,
		on_open_help = function()
			self:_open_help()
		end,
		on_open_profiler = function()
			self:_open_profiler()
		end,
		on_open_profiles = function(x, y)
			self:_defer(self._open_profile_menu, self, { x = x, y = y })
		end,
		on_hide_hidden = function(on)
			self:_set_hide_hidden(on)
		end,
		on_toggle_raw_row_names = function(on)
			self:_set_show_raw_row_names(on)
		end,
		on_open_import_export = function()
			self:_open_import_export()
		end,
	}
end

HudEditor._blocks_panel_ctx = function(self)
	local ctx = self:_cached_ctx("blocks_panel", build_blocks_panel_ctx)
	local selection = self._selection
	local tree = self._tree
	ctx.rows = BlocksTree.current_rows(tree)
	ctx.blocks = Session.blocks()
	ctx.dt_canvas_open = self._dt.open
	ctx.sel_folder = selection.sel_folder and selection.sel_folder.name or nil
	ctx.sel_block = selection.sel_block
	ctx.sel_node = selection.sel_node
	ctx.no_hover = self._drag ~= nil
	ctx.scroll_view = tree
	ctx.rename_row = RowRename.flat_row(self._rename, tree)

	ctx.hide_hidden = Session.hides_hidden_blocks()
	local profile = Store.profile(Store.active_profile())
	ctx.profile_label = profile and profile.label or mod:localize("profile_default_label")
	ctx.show_raw_row_names = Session.shows_raw_row_names()
	ctx.all_collapsed = BlocksTree.all_collapsed(tree)
	ctx.script_errors = self:_script_errors()
	return ctx
end

HudEditor._draw_blocks_panel = function(self, panel, z, dragging_this)
	local h = self:_panel_height(panel)
	local ctx = self:_blocks_panel_ctx()

	if not self._side_toolbar_checked then
		self._side_toolbar_checked = true
		if ctx.script_errors then
			BlocksSideToolbar.unfold()
		end
	end
	local hover_row, pressed_row, pressed_caret = BlocksPanel.draw(self._d, panel, z, h, dragging_this, ctx)

	self._tree.hover_row = hover_row
	if pressed_row then
		self:_defer(self._tree_row_press, self, pressed_row)
	end
	if pressed_caret then
		self:_defer(BlocksTree.toggle_row_collapsed, self._tree, pressed_caret)
	end

	RowRename.draw(self._d, self._rename, self._tree, panel, z + 8, self._press_textbox_bound)
end

local Z_TAG_W, Z_TAG_H = 110, 18
local Z_TAG_TEXT_SIZE = 12
local Z_TAG_TEXT_PAD = 4
local Z_TAG_FILL = { 220, 0, 0, 0 }
local Z_TAG_TEXT = { 255, 255, 220, 0 }

local function draw_z_tag(d, rect, name, panel_z, tag_z)
	local y = math.max(0, rect.y - Z_TAG_H)
	d:rect(rect.x, y, tag_z, Z_TAG_W, Z_TAG_H, Z_TAG_FILL)
	d:text_left(name .. " " .. panel_z, Z_TAG_TEXT_SIZE, rect.x + Z_TAG_TEXT_PAD, y, tag_z + 1, Z_TAG_W - Z_TAG_TEXT_PAD, Z_TAG_H, Z_TAG_TEXT)
end

HudEditor._draw_z_tags = function(self, z_base)
	local d = self._d
	local tag_z = z_base + Z.TOOLTIP
	local panels = self._panels
	for i = 1, #panels do
		local panel = panels[i]
		if panel.id == "blocks" or PropertyPanel.visible(self._property) then
			draw_z_tag(d, panel, panel.id, z_base + self:_panel_z(panel.id), tag_z)
		end
	end
	for i = 1, #FLOATS do
		local spec = FLOATS[i]
		if spec.is_open(self) then
			draw_z_tag(d, self._floats[spec.id], spec.id, z_base + self:_panel_z(spec.id), tag_z)
		end
	end
	if Modal.visible(self._modal) then
		draw_z_tag(d, self._modal.plate, "modal", z_base + Z.MODAL, tag_z)
	end
end

HudEditor._draw = function(self, pass, ui_renderer, ui_style, ui_content, position, size)
	if not self.edit_mode() then

		if self._d and Profiler.running() then
			local z_base = (position and position[3]) or 1
			for i = 1, #FLOATS do
				local spec = FLOATS[i]
				if spec.draw_closed and spec.is_open(self) then
					spec.draw_closed(self, self._d, z_base + self:_panel_z(spec.id))
				end
			end
		end
		return
	end

	if self._capture then
		if CaptureMode.draw(self._d, self._capture, ((position and position[3]) or 1) + Z.POPPER) then
			self:_end_capture()
		end
		self:_run_deferred()
		return
	end

	local panels = self._panels
	for i = 1, #panels do
		PanelHeader.drag(self._d, panels[i], self._panel_drag_ctx)
	end
	for i = 1, #self._float_panels do
		PanelHeader.drag(self._d, self._float_panels[i], self._panel_drag_ctx)
	end

	BlocksTree.rebuild(self._tree)
	self:_layout_property()
	for i = 1, #FLOATS do
		if FLOATS[i].layout then
			FLOATS[i].layout(self)
		end
	end
	DarktideMap.layout(self._dt, Session.canvas(), self._floats.darktide)

	local screen_w, screen_h = HudScale.screen()
	local dcx = screen_w * 0.5
	local dcy = screen_h * 0.5
	local z_base = (position and position[3]) or 1
	Modal.layout(self._modal, screen_w, screen_h, self._ui_renderer)

	local hud_scale = HudScale.pct()

	local drag = self._drag
	local hot_guide = drag and drag.kind == "guide" and drag or self._canvas.hover_guide
	GuidesDraw.draw(
		self._d,
		Guides.get(),
		math.floor(screen_w),
		math.floor(screen_h),
		z_base + Z.GUIDES,
		z_base + Z.GUIDE_PLATES,
		hot_guide,
		drag and drag.snap_h,
		drag and drag.snap_v
	)

	EditorCanvas.draw(self._d, self:_canvas_ctx(), dcx, dcy, z_base + Z.CANVAS, hud_scale)

	local d = self._d

	local dimmed = not TextEdit.any_focused() and KeyboardNav.xray_mode_held()
	d:set_dim(dimmed and DIM_EDITOR_ALPHA or 1)
	d.pointer_off = dimmed
	for i = 1, #panels do
		d.claim_owner = panels[i].id
		self:_draw_panel(panels[i], z_base + self:_panel_z(panels[i].id))
	end
	for i = 1, #FLOATS do
		local spec = FLOATS[i]
		d.claim_owner = spec.id
		spec.draw(self, d, z_base + self:_panel_z(spec.id))
	end

	d.claim_owner = "modal"
	local modal_request = Modal.draw(d, self._modal, z_base + Z.MODAL, self._field_ctx, screen_w, screen_h)
	if modal_request then
		self:_defer(self._modal_request, self, modal_request)
	end

	d.claim_owner = "darktide_popup"
	DarktideMap.draw_popup(d, self._dt, z_base + Z.POPPER, self._field_ctx)
	d.claim_owner = nil
	Popups.draw(self._d, self._field_ctx, z_base + Z.POPPER)

	d:set_dim(1)
	d.pointer_off = nil

	d.claim_owner = "menu"
	ContextMenuController.draw_popup(self._d, self:_ctxmenu_ctx(), z_base + Z.POPPER)
	d.claim_owner = nil

	if mod:get("debug_show_panel_z") then
		self:_draw_z_tags(z_base)
	end

	self:_run_deferred()
end

if mod:get("debug") then
	mod.crash_the_game = function(p)
		if not p then
			return
		end
		crash_the_game = true
	end
end

return HudEditor
