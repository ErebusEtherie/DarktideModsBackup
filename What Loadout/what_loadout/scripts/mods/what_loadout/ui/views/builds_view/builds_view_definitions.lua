local mod = get_mod("what_loadout")

local UI = mod.what_loadout_load_module("what_common/ui")
local Theme = mod.what_loadout_load_module("what_common/theme")
local TextBox = mod.what_loadout_load_module("utilities/ui/text_box")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local Widgets = mod.what_loadout_load_module("ui/view_elements/dossier/widgets")
local Browser = mod.what_loadout_load_module("ui/views/builds_view/browser")

local TERMINAL_FRAME = Theme.ui_color("frame")
local PANEL_COLOR = Theme.ui_color("panel")

local ROWS = Browser.BUILDS_PER_PAGE
local ROW_HEIGHT = 92
local LIST_WIDTH = 700
local DETAIL_WIDTH = 760
local LIST_PANEL_HEIGHT = 790
local DETAIL_PANEL_HEIGHT = 790
local DETAIL_GRID_HEIGHT = 450
local DETAIL_CARD_WIDTH = Widgets.LOADOUT_CARD_WIDTH
local DETAIL_CARD_X = 25
local DETAIL_CARD_Y = 78
local DETAIL_NOTE_GAP = 25
local DETAIL_NOTE_X = DETAIL_CARD_X + DETAIL_CARD_WIDTH + DETAIL_NOTE_GAP
local DETAIL_NOTE_WIDTH = DETAIL_WIDTH - DETAIL_NOTE_X - 25
local DETAIL_NOTE_STATUS_Y = DETAIL_CARD_Y
local DETAIL_NOTE_LABEL_Y = DETAIL_CARD_Y + 34
local DETAIL_NOTE_INPUT_Y = DETAIL_NOTE_LABEL_Y + 34
local DETAIL_NOTE_BOTTOM = 110
local TALENT_WARNING_HEIGHT = 100
local DETAIL_NOTE_HEIGHT = DETAIL_PANEL_HEIGHT - DETAIL_NOTE_INPUT_Y - DETAIL_NOTE_BOTTOM
	- TALENT_WARNING_HEIGHT - 10

local scenegraph_definition = {
	screen = UIWorkspaceSettings.screen,
	title = {
		parent = "screen",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { 1640, 70 },
		position = { 0, 55, 20 },
	},
	help = {
		parent = "screen",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { 1640, 45 },
		position = { 0, 108, 20 },
	},
	list_panel = {
		parent = "screen",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { LIST_WIDTH, LIST_PANEL_HEIGHT },
		position = { -470, 185, 10 },
	},
	list_title = {
		parent = "list_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { LIST_WIDTH - 40, 55 },
		position = { 20, 15, 12 },
	},
	detail_panel = {
		parent = "screen",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { DETAIL_WIDTH, DETAIL_PANEL_HEIGHT },
		position = { 320, 185, 10 },
	},
	detail_title = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { DETAIL_WIDTH - 400, 50 },
		position = { 25, 20, 12 },
	},
	saved_date = {
		parent = "detail_panel",
		horizontal_alignment = "right",
		vertical_alignment = "top",
		size = { 350, 50 },
		position = { -25, 20, 12 },
	},
	library_note = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { DETAIL_NOTE_WIDTH, 34 },
		position = { DETAIL_NOTE_X, DETAIL_NOTE_STATUS_Y, 12 },
	},
	comment_label = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { DETAIL_NOTE_WIDTH, 34 },
		position = { DETAIL_NOTE_X, DETAIL_NOTE_LABEL_Y, 12 },
	},
	comment_input = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { DETAIL_NOTE_WIDTH, DETAIL_NOTE_HEIGHT },
		position = { DETAIL_NOTE_X, DETAIL_NOTE_INPUT_Y, 12 },
	},
	talent_warning = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { DETAIL_NOTE_WIDTH, TALENT_WARNING_HEIGHT },
		position = { DETAIL_NOTE_X, DETAIL_NOTE_INPUT_Y + DETAIL_NOTE_HEIGHT + 10, 12 },
	},
	detail_grid = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { DETAIL_CARD_WIDTH, DETAIL_GRID_HEIGHT },
		position = { DETAIL_CARD_X, DETAIL_CARD_Y, 12 },
	},
	previous_button = {
		parent = "list_panel",
		horizontal_alignment = "left",
		vertical_alignment = "bottom",
		size = { 205, 58 },
		position = { 20, -22, 12 },
	},
	next_button = {
		parent = "list_panel",
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		size = { 205, 58 },
		position = { 0, -22, 12 },
	},
	reload_button = {
		parent = "list_panel",
		horizontal_alignment = "right",
		vertical_alignment = "bottom",
		size = { 205, 58 },
		position = { -20, -22, 12 },
	},
	preview_button = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "bottom",
		size = { 185, 58 },
		position = { 25, -22, 12 },
	},
	apply_button = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "bottom",
		size = {180, 58},
		position = {220, -22, 12},
	},
	delete_button = {
		parent = "detail_panel",
		horizontal_alignment = "left",
		vertical_alignment = "bottom",
		size = { 160, 58 },
		position = { 410, -22, 12 },
	},
	close_button = {
		parent = "detail_panel",
		horizontal_alignment = "right",
		vertical_alignment = "bottom",
		size = { 155, 58 },
		position = { -25, -22, 12 },
	},
}

for i = 1, ROWS do
	scenegraph_definition["build_row_" .. i] = {
		parent = "list_panel",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		size = { LIST_WIDTH - 40, ROW_HEIGHT - 8 },
		position = { 20, 78 + (i - 1) * ROW_HEIGHT, 12 },
	}
end

local title_style = table.clone(UIFontSettings.header_1)
title_style.text_horizontal_alignment = "left"
title_style.text_vertical_alignment = "center"
title_style.text_color = Theme.ui_color("title")

local help_style = table.clone(UIFontSettings.body_small)
help_style.text_horizontal_alignment = "left"
help_style.text_vertical_alignment = "center"
help_style.text_color = Theme.ui_color("hint")
help_style.font_size = 16

local panel_title_style = table.clone(UIFontSettings.header_2)
panel_title_style.text_horizontal_alignment = "left"
panel_title_style.text_vertical_alignment = "center"
panel_title_style.text_color = Theme.ui_color("title")
panel_title_style.font_size = 20

local saved_style = table.clone(UIFontSettings.body_small)
saved_style.text_horizontal_alignment = "right"
saved_style.text_vertical_alignment = "center"
saved_style.text_color = Theme.ui_color("hint")
saved_style.font_size = 16

local label_style = table.clone(UIFontSettings.body_small)
label_style.text_horizontal_alignment = "left"
label_style.text_vertical_alignment = "center"
label_style.text_color = Theme.ui_color("hint")
label_style.font_size = 16

local library_note_style = table.clone(label_style)
library_note_style.text_color = Theme.ui_color("terminal_title")
library_note_style.font_size = 14

local talent_warning_style = table.clone(library_note_style)
talent_warning_style.text_color = Theme.ui_color("warning")
talent_warning_style.text_vertical_alignment = "top"

local row_title_style = table.clone(UIFontSettings.list_button)
row_title_style.offset = { 18, 8, 4 }
row_title_style.text_horizontal_alignment = "left"
row_title_style.text_vertical_alignment = "top"
row_title_style.font_size = 18

local row_subtitle_style = table.clone(UIFontSettings.list_button_second_row)
row_subtitle_style.offset = { 18, 42, 4 }
row_subtitle_style.text_horizontal_alignment = "left"
row_subtitle_style.text_vertical_alignment = "top"
row_subtitle_style.font_size = 15

local function comment_input_passes()
	return TextBox.passes(Theme.ui_color("text_selection"), Theme.ui_colors())
end

local function visible(content)
	return content.visible ~= false
end

local list_button_passes = {
	{
		pass_type = "hotspot",
		content_id = "hotspot",
		style_id = "hotspot",
		content = { use_is_focused = true },
		style = {
			on_hover_sound = UISoundEvents.default_mouse_hover,
			on_pressed_sound = UISoundEvents.default_click,
		},
		visibility_function = visible,
	},
	{
		pass_type = "rect",
		style_id = "background",
		style = { color = Theme.ui_color("list_ground"), offset = { 0, 0, 0 } },
		visibility_function = visible,
	},
	{
		pass_type = "texture",
		style_id = "selected_frame",
		value = "content/ui/materials/frames/frame_tile_2px",
		style = { color = Widgets.COLOR.accent, offset = { 0, 0, 2 }, scale_to_material = true },
		visibility_function = function(content)
			return visible(content) and content.hotspot.is_selected
		end,
	},
	{
		pass_type = "rect",
		style_id = "selected_rail",
		style = { color = Widgets.COLOR.accent, offset = { 2, 2, 3 }, size = { 4, ROW_HEIGHT - 12 } },
		visibility_function = function(content)
			return visible(content) and content.hotspot.is_selected
		end,
	},
	{
		pass_type = "texture",
		style_id = "highlight",
		value = "content/ui/materials/frames/hover",
		style = { color = Theme.ui_color("terminal_title"), offset = { 0, 0, 3 }, scale_to_material = true },
		visibility_function = function(content)
			return visible(content) and (content.hotspot.is_hover or content.hotspot.is_focused)
		end,
	},
	{
		pass_type = "text",
		style_id = "text",
		value_id = "text",
		value = "",
		style = row_title_style,
		visibility_function = visible,
	},
	{
		pass_type = "text",
		style_id = "text2",
		value_id = "text2",
		value = "",
		style = row_subtitle_style,
		visibility_function = visible,
	},
}

local function panel_definition(scenegraph_id, width, height)
	height = height or LIST_PANEL_HEIGHT
	local passes = UI.terminal_panel_passes(width, height, {
		panel_color = PANEL_COLOR, frame_color = TERMINAL_FRAME,
		backdrop_color = Theme.ui_color("backdrop"), gradient_color = Theme.ui_color("panel_gradient"),
	})
	passes[2].style_id = "wl_library_ground_" .. scenegraph_id
	passes[3].style_id = "wl_library_gradient_" .. scenegraph_id
	passes[4].style_id = "wl_library_frame_" .. scenegraph_id
	local ornaments = {
		{
			pass_type = "texture",
			style_id = "wl_library_event_top_" .. scenegraph_id,
			value = "content/ui/materials/dividers/horizontal_frame_big_upper",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = { width + 8, 32 },
				offset = { 0, -12, 6 },
				strict_lifetime = true,
			},
		},
		{
			pass_type = "texture",
			style_id = "wl_library_event_bottom_" .. scenegraph_id,
			value = "content/ui/materials/dividers/horizontal_frame_big_lower",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "bottom",
				size = { width + 8, 32 },
				offset = { 0, 12, 6 },
				strict_lifetime = true,
			},
		},
		{
			pass_type = "texture",
			style_id = "wl_library_event_skull_" .. scenegraph_id,
			value = "content/ui/materials/frames/end_of_round/reward_levelup_upper_skull_gray",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = { 288, 102 },
				offset = { 0, -55, 7 },
				strict_lifetime = true,
			},
		},
	}
	for _, pass in ipairs(ornaments) do passes[#passes + 1] = pass end
	return UIWidget.create_definition(passes, scenegraph_id)
end

-- The detail widget is replaced with the shared dossier renderer when a
-- build is selected. Keep only an invisible placeholder here; the old
-- hand-laid-out weapon/talent/curio card must not be a second renderer.
local empty_detail_passes = {
	Widgets.rect_pass("wl_empty_detail", 0, 0, 1, 1, Theme.ui_color("clear"), 0),
}

local widget_definitions = {
	background = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = Theme.ui_color("backdrop") } },
	}, "screen"),
	title = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = mod:localize("wl_library_title"), style = title_style },
	}, "title"),
	help = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = mod:localize("wl_library_help"), style = help_style },
	}, "help"),
	list_panel = panel_definition("list_panel", LIST_WIDTH, LIST_PANEL_HEIGHT),
	detail_panel = panel_definition("detail_panel", DETAIL_WIDTH, DETAIL_PANEL_HEIGHT),
	list_title = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = mod:localize("wl_library_list_title"), style = panel_title_style },
	}, "list_title"),
	detail_title = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = mod:localize("wl_library_detail_title"), style = panel_title_style },
	}, "detail_title"),
	saved_date = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = "", style = saved_style },
	}, "saved_date"),
	library_note = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = "", style = library_note_style },
	}, "library_note"),
	talent_warning = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = "", style = talent_warning_style },
	}, "talent_warning"),
	comment_label = UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", value = mod:localize("wl_library_description_label"), style = label_style },
	}, "comment_label"),
	comment_input = UIWidget.create_definition(comment_input_passes(), "comment_input", {
		input_text = "",
		placeholder_text = mod:localize("wl_library_note_placeholder"),
		max_length = 500,
		is_text_box = true,
	}),
	detail_grid = UIWidget.create_definition(empty_detail_passes, "detail_grid"),
	previous_button = UIWidget.create_definition(Widgets.primary_button_passes(), "previous_button", { original_text = mod:localize("wl_library_previous_page") }),
	next_button = UIWidget.create_definition(Widgets.primary_button_passes(), "next_button", { original_text = mod:localize("wl_library_next_page") }),
	reload_button = UIWidget.create_definition(Widgets.primary_button_passes(), "reload_button", { original_text = mod:localize("wl_library_reload") }),
	preview_button = UIWidget.create_definition(Widgets.primary_button_passes(), "preview_button", { original_text = mod:localize("wl_library_preview") }),
	apply_button = UIWidget.create_definition(Widgets.primary_button_passes(), "apply_button", {original_text = mod:localize("build_import_library_apply")}),
	delete_button = UIWidget.create_definition(Widgets.primary_button_passes(), "delete_button", { original_text = mod:localize("wl_library_delete") }),
	close_button = UIWidget.create_definition(Widgets.primary_button_passes(), "close_button", { original_text = mod:localize("wl_library_close") }),
}

for i = 1, ROWS do
	widget_definitions["build_row_" .. i] = UIWidget.create_definition(list_button_passes, "build_row_" .. i, {
		visible = false,
		text = "",
		text2 = "",
		index = nil,
	})
end

return {
	rows = ROWS,
	detail_grid_height = DETAIL_GRID_HEIGHT,
	empty_detail_passes = empty_detail_passes,
	scenegraph_definition = scenegraph_definition,
	widget_definitions = widget_definitions,
}
